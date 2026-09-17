import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:w0001/data/model/worker_announcement_models.dart';
import 'package:w0001/domain/process_schedule/process_schedule_palette.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_quill_codec.dart';
import 'package:w0001/util/responsive_layout.dart';

/// 전체 작업지시에서 공정 구간을 나누는 Quill 블록.
abstract final class WorkInstructionProcessSectionEmbed {
  WorkInstructionProcessSectionEmbed._();

  static const String type = 'w0001_process_section';

  static BlockEmbed create({
    required String name,
    int paletteIndex = 0,
  }) {
    return BlockEmbed(
      type,
      jsonEncode(<String, Object?>{
        'name': name.trim(),
        'paletteIndex': paletteIndex,
      }),
    );
  }

  static WorkInstructionProcessSectionData? tryParseEmbeddable(Embeddable e) {
    if (e.type != type) return null;
    return WorkInstructionProcessSectionData.tryParse(e.data);
  }

  static WorkInstructionProcessSectionData? tryParseOpData(Object? data) {
    if (data is Embeddable) {
      return tryParseEmbeddable(data);
    }
    if (data is! Map) return null;
    final raw = data[type];
    if (raw == null) return null;
    return WorkInstructionProcessSectionData.tryParse(raw);
  }

  static List<WorkInstructionProcessSectionData> sectionsFromDeltaOps(
    List<dynamic> ops,
  ) {
    final out = <WorkInstructionProcessSectionData>[];
    final seen = <String>{};
    for (final op in ops) {
      if (op is! Map) continue;
      final ins = op['insert'];
      final parsed = tryParseOpData(ins);
      if (parsed == null || !seen.add(parsed.name)) continue;
      out.add(parsed);
    }
    return out;
  }

  static List<WorkInstructionProcessSectionData> sectionsFromBlocks(
    List<WorkerAnnouncementBlock> blocks,
  ) {
    final ops = WorkerAnnouncementQuillCodec.decodeDeltaOps(blocks);
    if (ops == null) return const [];
    return sectionsFromDeltaOps(ops);
  }
}

final class WorkInstructionProcessSectionData {
  const WorkInstructionProcessSectionData({
    required this.name,
    required this.paletteIndex,
  });

  final String name;
  final int paletteIndex;

  static WorkInstructionProcessSectionData? tryParse(Object? raw) {
    try {
      Map<String, dynamic>? m;
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) m = Map<String, dynamic>.from(decoded);
      } else if (raw is Map) {
        m = Map<String, dynamic>.from(raw);
      }
      if (m == null) return null;
      final name = (m['name'] ?? '').toString().trim();
      if (name.isEmpty) return null;
      final palette = m['paletteIndex'];
      final idx = palette is int
          ? palette
          : int.tryParse(palette?.toString() ?? '') ?? 0;
      return WorkInstructionProcessSectionData(
        name: name,
        paletteIndex: idx,
      );
    } catch (_) {
      return null;
    }
  }
}

final class WorkInstructionProcessSectionEmbedBuilder extends EmbedBuilder {
  const WorkInstructionProcessSectionEmbedBuilder();

  @override
  String get key => WorkInstructionProcessSectionEmbed.type;

  @override
  bool get expanded => true;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final data = WorkInstructionProcessSectionEmbed.tryParseEmbeddable(
      embedContext.node.value,
    );
    if (data == null) return const SizedBox.shrink();
    return WorkInstructionProcessSectionBanner(data: data);
  }
}

class WorkInstructionProcessSectionBanner extends StatelessWidget {
  const WorkInstructionProcessSectionBanner({super.key, required this.data});

  final WorkInstructionProcessSectionData data;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final color = Color(ProcessSchedulePalette.argbAt(data.paletteIndex));
    return Padding(
      padding: EdgeInsets.only(
        top: context.rsi(14),
        bottom: context.rsi(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(context.rs(12)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.rsi(14),
                context.rsi(10),
                context.rsi(14),
                context.rsi(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '공정 설명',
                    style: tt.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: context.rsi(2)),
                  Text(
                    data.name,
                    style: tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.rsi(8)),
          Container(
            height: 1,
            color: color.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
