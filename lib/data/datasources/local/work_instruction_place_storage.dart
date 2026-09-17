import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:w0001/data/model/worker_announcement_models.dart';

/// 일자와 겹치지 않게 현장 전체 작업지시를 두는 고정 작업일.
const kPlaceOverallInstructionWorkdate = '1970-01-01';

/// 현장 단위로 남는 작업지시 — 일자와 무관.
class WorkInstructionPlaceStorage {
  static const _overallPrefix = 'work_instruction_overall_v1_';
  static const _processPrefix = 'work_instruction_process_v1_';

  static String _overallKey(int pid) => '$_overallPrefix$pid';

  static String _processKey(int pid) => '$_processPrefix$pid';

  static List<WorkerAnnouncementBlock> _blocksFromRaw(Object? raw) {
    if (raw is! List) return const [];
    final out = <WorkerAnnouncementBlock>[];
    for (final e in raw) {
      if (e is Map<String, dynamic>) {
        out.add(WorkerAnnouncementBlock.fromJson(e));
      } else if (e is Map) {
        out.add(
          WorkerAnnouncementBlock.fromJson(Map<String, dynamic>.from(e)),
        );
      }
    }
    return out;
  }

  static Future<List<WorkerAnnouncementBlock>> loadOverall(int pid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_overallKey(pid));
      if (raw == null || raw.isEmpty) return const [];
      return _blocksFromRaw(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveOverall(
    int pid,
    List<WorkerAnnouncementBlock> blocks,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (blocks.isEmpty) {
      await prefs.remove(_overallKey(pid));
      return;
    }
    await prefs.setString(
      _overallKey(pid),
      jsonEncode(blocks.map((b) => b.toJson()).toList()),
    );
  }

  static Future<Map<String, List<WorkerAnnouncementBlock>>> loadProcessMap(
    int pid,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_processKey(pid));
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final out = <String, List<WorkerAnnouncementBlock>>{};
      for (final e in decoded.entries) {
        final role = e.key.toString().trim();
        if (role.isEmpty) continue;
        out[role] = _blocksFromRaw(e.value);
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  static Future<List<WorkerAnnouncementBlock>> loadProcess(
    int pid,
    String workrole,
  ) async {
    final role = workrole.trim();
    if (role.isEmpty) return const [];
    final map = await loadProcessMap(pid);
    return map[role] ?? const [];
  }

  static Future<void> saveProcess(
    int pid,
    String workrole,
    List<WorkerAnnouncementBlock> blocks,
  ) async {
    final role = workrole.trim();
    if (role.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final map = Map<String, List<WorkerAnnouncementBlock>>.from(
      await loadProcessMap(pid),
    );
    if (blocks.isEmpty) {
      map.remove(role);
    } else {
      map[role] = blocks;
    }
    if (map.isEmpty) {
      await prefs.remove(_processKey(pid));
      return;
    }
    await prefs.setString(
      _processKey(pid),
      jsonEncode({
        for (final e in map.entries)
          e.key: e.value.map((b) => b.toJson()).toList(),
      }),
    );
  }

  static Future<Set<String>> processRolesWithContent(int pid) async {
    final map = await loadProcessMap(pid);
    return {
      for (final e in map.entries)
        if (e.value.isNotEmpty) e.key,
    };
  }
}
