import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w0001/data/datasources/local/work_instruction_place_storage.dart';
import 'package:w0001/data/datasources/local/work_instruction_recent_storage.dart';
import 'package:w0001/data/model/bulk_workforce_assignment.dart';
import 'package:w0001/data/model/human_model.dart';
import 'package:w0001/data/model/place_info_model.dart';
import 'package:w0001/data/model/remote/super_admin_dtos.dart';
import 'package:w0001/data/model/worker_announcement_models.dart';
import 'package:w0001/domain/data_change_event.dart';
import 'package:w0001/domain/place_work_day_cross_place_conflict.dart';
import 'package:w0001/domain/process_schedule/process_schedule_editor.dart';
import 'package:w0001/domain/process_schedule/process_schedule_models.dart';
import 'package:w0001/domain/process_schedule/process_schedule_palette.dart';
import 'package:w0001/navigation/shell_back_navigation.dart';
import 'package:w0001/presentation/viewmodel/place_detail_view_model.dart'
    show workCostUseCaseProvider;
import 'package:w0001/presentation/viewmodel/place_list_view_model.dart';
import 'package:w0001/presentation/viewmodel/place_members_providers.dart';
import 'package:w0001/presentation/viewmodel/place_workforce_notifier.dart';
import 'package:w0001/presentation/viewmodel/super_admin_remote_providers.dart';
import 'package:w0001/presentation/viewmodel/work_instruction_place_storage_providers.dart';
import 'package:w0001/ui/screen/5_place/widgets/cross_place_workday_conflict_dialog.dart';
import 'package:w0001/ui/screen/5_place/widgets/place_work_instruction_editor_sheet.dart';
import 'package:w0001/ui/screen/5_place/workforce_bulk_assignment/assignment_logic.dart';
import 'package:w0001/ui/screen/5_place/workforce_bulk_assignment/post_save_sync.dart';
import 'package:w0001/ui/screen/announcements/work_instruction_process_section_embed.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_quill_codec.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_rich_quill.dart';
import 'package:w0001/ui/widget/hammer_loading_indicator.dart';
import 'package:w0001/ui/widget/image_upload_progress_dialog.dart';
import 'package:w0001/util/fetch_data.dart';
import 'package:w0001/util/funtions.dart';
import 'package:w0001/util/image_attachment/image_upload_result.dart';
import 'package:w0001/util/responsive_layout.dart';
import 'package:w0001/util/worker_skills_display.dart';

class WorkInstructionAssignResult {
  const WorkInstructionAssignResult({
    required this.workers,
    required this.workDate,
    this.endDate,
    this.taskName,
  });

  final List<HumanModel> workers;
  final DateTime workDate;
  final DateTime? endDate;
  final String? taskName;
}

/// 공정이 있으면 `철거 설명`, 없으면 `8월 25일 작업 설명`.
String workInstructionScopeLabel({
  required DateTime startDate,
  DateTime? endDate,
  String? processName,
}) {
  final name = processName?.trim() ?? '';
  if (name.isNotEmpty) return '$name 설명';
  final s = DateTime(startDate.year, startDate.month, startDate.day);
  final e =
      endDate == null ? s : DateTime(endDate.year, endDate.month, endDate.day);
  if (e.isAfter(s)) {
    return '${s.month}월 ${s.day}일 ~ ${e.month}월 ${e.day}일 작업 설명';
  }
  return '${s.month}월 ${s.day}일 작업 설명';
}

Future<WorkInstructionAssignResult?> showWorkInstructionComposePage({
  required BuildContext context,
  required PlaceInfoModel place,
  required DateTime startDate,
  required DateTime endDate,
  ProcessScheduleTask? task,
  List<HumanModel> workers = const [],
  List<HumanModel> sitePeople = const [],
  List<PlaceWorkDayRead> allWorkRows = const [],
  Set<String> blockedMemberUids = const {},
  bool instructionOnly = false,
  bool scopeSite = true,
  bool overallInstruction = false,
  List<DateTime> persistDates = const [],
  List<ProcessScheduleTask> processTasks = const [],
}) {
  return Navigator.of(context, rootNavigator: true)
      .push<WorkInstructionAssignResult>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => _WorkInstructionComposePage(
        place: place,
        startDate: DateTime(startDate.year, startDate.month, startDate.day),
        endDate: DateTime(endDate.year, endDate.month, endDate.day),
        task: task,
        workers: workers,
        sitePeople: sitePeople,
        allWorkRows: allWorkRows,
        blockedMemberUids: blockedMemberUids,
        instructionOnly: instructionOnly,
        scopeSite: scopeSite,
        overallInstruction: overallInstruction,
        persistDates: [
          for (final d in persistDates) DateTime(d.year, d.month, d.day),
        ],
        processTasks: processTasks,
      ),
    ),
  );
}

class _WorkInstructionComposePage extends ConsumerStatefulWidget {
  const _WorkInstructionComposePage({
    required this.place,
    required this.startDate,
    required this.endDate,
    this.task,
    this.workers = const [],
    this.sitePeople = const [],
    this.allWorkRows = const [],
    this.blockedMemberUids = const {},
    this.instructionOnly = false,
    this.scopeSite = true,
    this.overallInstruction = false,
    this.persistDates = const [],
    this.processTasks = const [],
  });

  final PlaceInfoModel place;
  final DateTime startDate;
  final DateTime endDate;
  final ProcessScheduleTask? task;
  final List<HumanModel> workers;
  final List<HumanModel> sitePeople;
  final List<PlaceWorkDayRead> allWorkRows;
  final Set<String> blockedMemberUids;
  final bool instructionOnly;
  final bool scopeSite;
  final bool overallInstruction;
  final List<DateTime> persistDates;
  final List<ProcessScheduleTask> processTasks;

  @override
  ConsumerState<_WorkInstructionComposePage> createState() =>
      _WorkInstructionComposePageState();
}

class _WorkInstructionComposePageState
    extends ConsumerState<_WorkInstructionComposePage> {
  final _editorFocus = FocusNode();
  final _quillScroll = ScrollController();
  final _recentStore = WorkInstructionRecentStorage();
  final _picker = WorkerAnnouncementRichQuill.picker();

  late QuillController _quillCtrl;
  late final QuillSimpleToolbarConfig _toolbarConfig;
  final _editorKey = GlobalKey<EditorState>();
  var _saving = false;
  var _uploading = false;
  var _loading = true;
  var _editing = false;
  var _dirty = false;
  var _baseline = '';
  List<PlaceWorkDayRead> _allWorkRows = const [];
  final _people = <int, HumanModel>{};

  int get _pid => widget.place.pid ?? 0;

  String get _workrole => widget.task?.name.trim() ?? '';

  List<DateTime> get _workDates {
    if (widget.persistDates.isNotEmpty) {
      final seen = <String>{};
      final out = <DateTime>[];
      for (final d in widget.persistDates) {
        final key = formatDateTimeToIsoDate(d);
        if (seen.add(key)) out.add(DateTime(d.year, d.month, d.day));
      }
      out.sort();
      return out;
    }
    final out = <DateTime>[];
    var d = widget.startDate;
    while (!d.isAfter(widget.endDate)) {
      out.add(d);
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return out;
  }

  String get _dateLabel {
    if (widget.overallInstruction) return widget.place.pname;
    return formatMonthDayRange(widget.startDate, widget.endDate);
  }

  List<ProcessScheduleTask> get _namedProcessTasks {
    final out = <ProcessScheduleTask>[];
    final seen = <String>{};
    for (final t in widget.processTasks) {
      final name = t.name.trim();
      if (name.isEmpty) continue;
      if (name == ProcessScheduleEditor.placeholderProcessTaskName) continue;
      if (!seen.add(name)) continue;
      out.add(t);
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    for (final h in [...widget.sitePeople, ...widget.workers]) {
      final hid = h.hid;
      if (hid == null || hid <= 0) continue;
      _people[hid] = h;
    }
    _allWorkRows = widget.allWorkRows;
    _quillCtrl = WorkerAnnouncementQuillCodec.createEditingController(
      document: Document(),
    );
    _toolbarConfig = WorkerAnnouncementRichQuill.toolbarConfig(
      onRequestPickImage: _onPickImages,
      afterToolbarButtonPressed: _editorFocus.requestFocus,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadExisting());
    });
  }

  @override
  void dispose() {
    _quillCtrl.removeListener(_onDocChanged);
    _quillCtrl.dispose();
    _editorFocus.dispose();
    _quillScroll.dispose();
    super.dispose();
  }

  String _docFingerprint(Document doc) => jsonEncode(doc.toDelta().toJson());

  void _onDocChanged() {
    if (!mounted) return;
    final dirty = _docFingerprint(_quillCtrl.document) != _baseline;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  void _armEditor({required bool startEditing}) {
    _baseline = _docFingerprint(_quillCtrl.document);
    _dirty = false;
    _editing = startEditing;
    _quillCtrl.readOnly = !startEditing;
    _quillCtrl.addListener(_onDocChanged);
  }

  void _startEdit() {
    if (_editing || _loading) return;
    setState(() {
      _editing = true;
      _quillCtrl.readOnly = false;
    });
    _editorFocus.requestFocus();
  }

  bool get _canSave {
    if (_saving || _uploading || !_editing || _loading) return false;
    if (widget.instructionOnly) return _dirty;
    return true;
  }

  Future<void> _tryClose() async {
    if (_saving || _uploading) return;
    if (_editing && _dirty) {
      final leave = await confirmDiscardWorkInstructionEdits(context);
      if (leave != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _loadExisting() async {
    try {
      var rows = _allWorkRows;
      if (!widget.overallInstruction && rows.isEmpty) {
        rows =
            await ref.read(superAdminRemoteUseCaseProvider).placeWorkDaysList();
      }
      List<WorkerAnnouncementBlock> existing = const [];
      if (widget.overallInstruction) {
        try {
          final bundle = await ref
              .read(superAdminRemoteUseCaseProvider)
              .placeWorkDayInstructionBundle(
                pid: _pid,
                workdate: kPlaceOverallInstructionWorkdate,
              );
          if (bundle.siteInstructionBlocks.isNotEmpty) {
            existing = bundle.siteInstructionBlocks;
          }
        } catch (_) {}
        if (existing.isEmpty) {
          existing = await WorkInstructionPlaceStorage.loadOverall(_pid);
        }
      } else if (_workrole.isNotEmpty && !widget.scopeSite) {
        existing = _processBlocksFromRows(rows, preferDay: widget.startDate);
        if (existing.isEmpty) {
          existing = await WorkInstructionPlaceStorage.loadProcess(
            _pid,
            _workrole,
          );
        }
        if (existing.isEmpty) {
          existing = await _processBlocksFromBundle();
        }
      } else {
        final dayKey = formatDateTimeToIsoDate(widget.startDate);
        for (final r in rows) {
          if (r.pid != _pid ||
              normalizePlaceWorkDateKey(r.workdate) != dayKey) {
            continue;
          }
          if (r.siteInstructionBlocks.isNotEmpty) {
            existing = r.siteInstructionBlocks;
            break;
          }
        }
      }
      if (!mounted) return;
      if (existing.isNotEmpty) {
        final nextDoc = WorkerAnnouncementQuillCodec.decodeToDocument(existing);
        final old = _quillCtrl;
        _quillCtrl = WorkerAnnouncementQuillCodec.createEditingController(
          document: nextDoc,
        );
        old.dispose();
      }
      final empty =
          WorkerAnnouncementQuillCodec.deltaLooksEmpty(_quillCtrl.document);
      _armEditor(startEditing: empty);
      setState(() {
        _allWorkRows = rows;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        _armEditor(startEditing: true);
        setState(() => _loading = false);
      }
    }
  }

  List<WorkerAnnouncementBlock> _processBlocksFromRows(
    List<PlaceWorkDayRead> rows, {
    DateTime? preferDay,
  }) {
    final preferKey =
        preferDay == null ? null : formatDateTimeToIsoDate(preferDay);
    List<WorkerAnnouncementBlock> any = const [];
    for (final r in rows) {
      if (r.pid != _pid || r.workrole.trim() != _workrole) continue;
      if (r.processInstructionBlocks.isEmpty) continue;
      if (preferKey != null &&
          normalizePlaceWorkDateKey(r.workdate) == preferKey) {
        return r.processInstructionBlocks;
      }
      if (any.isEmpty) any = r.processInstructionBlocks;
    }
    return any;
  }

  Future<List<WorkerAnnouncementBlock>> _processBlocksFromBundle() async {
    final uc = ref.read(superAdminRemoteUseCaseProvider);
    final dates = _workDates.isEmpty ? [widget.startDate] : _workDates;
    for (final day in dates.take(8)) {
      try {
        final bundle = await uc.placeWorkDayInstructionBundle(
          pid: _pid,
          workdate: formatDateTimeToIsoDate(day),
        );
        final blocks = bundle.processBlocksFor(_workrole);
        if (blocks.isNotEmpty) return blocks;
      } catch (_) {}
    }
    return const [];
  }

  void _insertProcessSection(ProcessScheduleTask task) {
    final name = task.name.trim();
    if (name.isEmpty) return;
    final existing = _offsetOfProcessSection(name);
    if (existing != null) {
      final after = (existing + 2).clamp(0, _quillCtrl.document.length);
      _quillCtrl.updateSelection(
        TextSelection.collapsed(offset: after),
        ChangeSource.local,
      );
      _editorFocus.requestFocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _editorKey.currentState?.bringIntoView(TextPosition(offset: after));
      });
      return;
    }
    final offset = WorkerAnnouncementRichQuill.safeInsertOffset(_quillCtrl);
    _quillCtrl.replaceText(
      offset,
      0,
      WorkInstructionProcessSectionEmbed.create(
        name: name,
        paletteIndex: task.paletteIndex,
      ),
      TextSelection.collapsed(offset: offset + 1),
    );
    final afterEmbed = (offset + 1).clamp(0, _quillCtrl.document.length);
    _quillCtrl.replaceText(
      afterEmbed,
      0,
      '\n',
      TextSelection.collapsed(offset: afterEmbed + 1),
    );
    _editorFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _editorKey.currentState
          ?.bringIntoView(TextPosition(offset: afterEmbed + 1));
    });
  }

  int? _offsetOfProcessSection(String name) {
    var offset = 0;
    for (final op in _quillCtrl.document.toDelta().operations) {
      final parsed = WorkInstructionProcessSectionEmbed.tryParseOpData(op.data);
      if (parsed != null && parsed.name == name) return offset;
      offset += op.length ?? 1;
    }
    return null;
  }

  Future<String?> _onPickImages(BuildContext context) {
    return WorkerAnnouncementRichQuill.galleryPickWorkflow(
      context: context,
      controller: _quillCtrl,
      picker: _picker,
      mounted: () => mounted,
      uploadingGuard: _uploading,
      setUploading: (v) {
        if (mounted) setState(() => _uploading = v);
      },
    );
  }

  void _insertMention(HumanModel h) {
    final t = '${h.hname}님';
    final offset = WorkerAnnouncementRichQuill.safeInsertOffset(_quillCtrl);
    _quillCtrl.replaceText(
      offset,
      0,
      '$t ',
      TextSelection.collapsed(offset: offset + t.length + 1),
    );
    _editorFocus.requestFocus();
  }

  String _chipLabel(HumanModel h) {
    final rank = resolveHumanSiteRank(h)?.trim() ?? '';
    final skill = humanListPrimarySpecialtyLabel(h)?.trim() ?? '';
    final role = rank.isNotEmpty ? rank : skill;
    if (role.isEmpty) return h.hname;
    return '${h.hname} · $role';
  }

  Future<List<Map<String, dynamic>>?> _instructionBlocks() async {
    if (WorkerAnnouncementQuillCodec.deltaLooksEmpty(_quillCtrl.document)) {
      return null;
    }
    var doc = _quillCtrl.document;
    if (WorkerAnnouncementQuillCodec.documentHasLocalImages(doc)) {
      if (!mounted) return null;
      doc = await runWithImageUploadProgressDialog<Document>(
        context: context,
        body: (setMessage) async {
          return WorkerAnnouncementQuillCodec.uploadLocalImagesInDocument(
            doc,
            category: ImageUploadCategory.placeImage,
            onProgress: (current, total) {
              setMessage('이미지 업로드 중… ($current/$total)');
            },
          );
        },
      );
    }
    final encoded = WorkerAnnouncementQuillCodec.blocksForApi(doc);
    if (workInstructionBlocksLookEmpty(encoded)) return null;
    final plain = doc.toPlainText().trim();
    if (plain.isNotEmpty) unawaited(_recentStore.remember(plain));
    return encoded.map((b) => b.toJson()).toList();
  }

  List<CrossPlaceWorkDayConflict> _conflictsFor(Iterable<int> hids) {
    final places = {
      for (final p in ref.read(placeListProvider).placeList)
        if (p.pid != null) p.pid!: p.pname,
    };
    final names = <int, String>{
      for (final h in [..._people.values, ...widget.workers])
        if (h.hid != null) h.hid!: h.hname,
    };
    final out = <CrossPlaceWorkDayConflict>[];
    final seen = <String>{};
    for (final day in _workDates) {
      final found = findCrossPlaceWorkDayConflicts(
        allRows: _allWorkRows,
        targetPid: _pid,
        workdateIso: formatDateTimeToIsoDate(day),
        hids: hids,
        placeNameByPid: places,
        humanNameByHid: names,
      );
      for (final c in found) {
        final key = '${formatDateTimeToIsoDate(day)}-${c.hid}';
        if (seen.add(key)) out.add(c);
      }
    }
    return out;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final workers = [
      for (final h in widget.workers)
        if (h.hid != null && h.hid! > 0) h,
    ];
    if (!widget.instructionOnly && workers.isEmpty) return;

    if (workers.isNotEmpty) {
      final conflicts = _conflictsFor([
        for (final h in workers)
          if (h.hid != null) h.hid!,
      ]);
      if (conflicts.isNotEmpty) {
        final choice = await showCrossPlaceWorkDayConflictDialog(
          context,
          workdateLabel: _dateLabel,
          currentPlaceName: widget.place.pname,
          conflicts: conflicts,
        );
        if (choice != CrossPlaceConflictChoice.proceedAll || !mounted) return;
      }
    }

    setState(() => _saving = true);
    try {
      final blocks = await _instructionBlocks();
      if (!mounted) return;
      if (widget.overallInstruction) {
        final encoded = <WorkerAnnouncementBlock>[
          if (blocks != null)
            for (final m in blocks) WorkerAnnouncementBlock.fromJson(m),
        ];
        await WorkInstructionPlaceStorage.saveOverall(_pid, encoded);
        try {
          await ref
              .read(superAdminRemoteUseCaseProvider)
              .placeWorkDaySiteInstructionUpsert(
                pid: _pid,
                workdate: kPlaceOverallInstructionWorkdate,
                blocks: encoded,
              );
        } catch (_) {}
        ref.invalidate(placeOverallWorkInstructionHasContentProvider(_pid));
        if (!mounted) return;
        Navigator.pop(
          context,
          WorkInstructionAssignResult(
            workers: const [],
            workDate: widget.startDate,
            taskName: null,
          ),
        );
        return;
      }
      final useProcess = !widget.scopeSite && _workrole.isNotEmpty;

      if (workers.isNotEmpty && !widget.instructionOnly) {
        final dayKeys = {
          for (final d in _workDates) formatDateTimeToIsoDate(d),
        };
        final existingRole = <int, String>{};
        final existingWage = <int, int>{};
        for (final r in _allWorkRows) {
          if (r.pid != _pid) continue;
          if (!dayKeys.contains(normalizePlaceWorkDateKey(r.workdate))) {
            continue;
          }
          if (r.workrole.trim().isNotEmpty) {
            existingRole.putIfAbsent(r.hid, () => r.workrole.trim());
          }
          existingWage.putIfAbsent(r.hid, () => r.dailywage);
        }
        final roles = <int, String>{
          for (final h in workers)
            if (h.hid != null)
              h.hid!: existingRole[h.hid] ??
                  (_workrole.isNotEmpty
                      ? _workrole
                      : (h.effectiveDefaultWorkRole.isNotEmpty
                          ? h.effectiveDefaultWorkRole
                          : '투입')),
        };
        final wages = <int, int>{
          for (final h in workers)
            if (h.hid != null) h.hid!: existingWage[h.hid] ?? h.hdailyWage,
        };
        final request = buildBulkWorkforceAssignmentRequest(
          startDate: widget.startDate,
          endDate: widget.endDate,
          selectedHumans: workers,
          humanWorkRoles: roles,
          humanWages: wages,
          fallbackWorkRole: _workrole,
          siteInstructionBlocks: useProcess ? null : blocks,
          processInstructionBlocks:
              useProcess && blocks != null ? {_workrole: blocks} : null,
        );
        final raw = await ref.read(placeUseCaseProvider).bulkAssignWorkforce(
              pid: _pid,
              requestBody: request.toJson(),
            );
        final response = BulkWorkforceAssignmentResponse.fromJson(raw);
        await runBulkAssignmentPostSaveSync(
          response: response,
          pid: _pid,
          startDate: widget.startDate,
          selectedHumans: workers,
          inviteAssignedWorkers: (pid, list) async {
            await ref
                .read(placeMembersUseCaseProvider)
                .inviteAssignedWorkersToPlace(pid, list);
          },
          ensureWorkCostForWorkDay: (wd) async {
            await ref
                .read(workCostUseCaseProvider)
                .ensureWorkCostForPlaceWorkDay(
                  pid: wd.pid,
                  hid: wd.hid,
                  dateKey: wd.workdate,
                  wprice: wd.dailywage,
                  wrole: wd.workrole,
                );
          },
          notifyWorkCostChanged: (pid, date) async {
            await FetchData.onDataChanged(
              DataChangeEvent(DataChangeKind.workCost, pid: pid, date: date),
              background: false,
            );
          },
          reloadWorkforce: () => ref
              .read(placeWorkforceProvider(_pid).notifier)
              .reload(silent: true),
          reloadProcessSchedule: () async {},
        );
      } else if (blocks != null) {
        final parsed = WorkerAnnouncementQuillCodec.decodeToDocument(
          [
            for (final m in blocks) WorkerAnnouncementBlock.fromJson(m),
          ],
        );
        final apiBlocks = WorkerAnnouncementQuillCodec.blocksForApi(parsed);
        if (useProcess) {
          await WorkInstructionPlaceStorage.saveProcess(
            _pid,
            _workrole,
            apiBlocks,
          );
          ref.invalidate(placeProcessWorkInstructionRolesProvider(_pid));
        }
        final uc = ref.read(superAdminRemoteUseCaseProvider);
        final dates = _workDates;
        const batch = 6;
        for (var i = 0; i < dates.length; i += batch) {
          final slice = dates.skip(i).take(batch);
          await Future.wait(
            [
              for (final day in slice)
                useProcess
                    ? uc.placeWorkDayProcessInstructionUpsert(
                        pid: _pid,
                        workdate: formatDateTimeToIsoDate(day),
                        workrole: _workrole,
                        blocks: apiBlocks,
                      )
                    : uc.placeWorkDaySiteInstructionUpsert(
                        pid: _pid,
                        workdate: formatDateTimeToIsoDate(day),
                        blocks: apiBlocks,
                      ),
            ],
          );
        }
      }

      if (!mounted) return;
      Navigator.pop(
        context,
        WorkInstructionAssignResult(
          workers: workers,
          workDate: widget.startDate,
          endDate: widget.endDate == widget.startDate ? null : widget.endDate,
          taskName: widget.task?.name,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = kb > 0;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final toolbarH =
        _editing ? context.rs(52) + (_uploading ? context.rsi(28) : 0) : 0.0;
    final chips = _people.values.toList()
      ..sort((a, b) => a.hname.compareTo(b.hname));
    final processTasks = _namedProcessTasks;
    final showProcessChips =
        widget.overallInstruction && processTasks.isNotEmpty;
    final chipStripH = (showProcessChips ? context.rs(48) : 0) +
        (chips.isNotEmpty ? context.rs(48) : 0);

    return BackButtonListener(
      onBackButtonPressed: () async {
        consumeDedupedBackEvent();
        await _tryClose();
        return true;
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          unawaited(_tryClose());
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          appBar: keyboardOpen
              ? null
              : AppBar(
                  titleSpacing: 0,
                  leading: IconButton(
                    onPressed: _tryClose,
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: '이전',
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.overallInstruction
                            ? '전체 작업지시'
                            : workInstructionScopeLabel(
                                startDate: widget.startDate,
                                endDate: widget.endDate,
                                processName: _workrole,
                              ),
                        style: tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        _dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    Padding(
                      padding: EdgeInsets.only(right: context.rsi(8)),
                      child: _editing
                          ? FilledButton(
                              onPressed: _canSave ? _save : null,
                              child: Text(
                                _saving
                                    ? '저장 중'
                                    : (widget.instructionOnly ? '저장' : '투입 완료'),
                              ),
                            )
                          : FilledButton.tonalIcon(
                              onPressed: _loading ? null : _startEdit,
                              icon: Icon(
                                Icons.edit_outlined,
                                size: context.rs(18),
                              ),
                              label: const Text('수정'),
                            ),
                    ),
                  ],
                ),
          body: SafeArea(
            top: keyboardOpen,
            bottom: false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (chipStripH > 0)
                      Material(
                        color: cs.surface,
                        elevation: keyboardOpen ? 1 : 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showProcessChips)
                              SizedBox(
                                height: context.rs(48),
                                child: ListView.separated(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.rsi(12),
                                    vertical: context.rsi(6),
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: processTasks.length,
                                  separatorBuilder: (context, index) =>
                                      SizedBox(width: context.rsi(6)),
                                  itemBuilder: (context, i) {
                                    final t = processTasks[i];
                                    final color = Color(
                                      ProcessSchedulePalette.argbAt(
                                        t.paletteIndex,
                                      ),
                                    );
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      avatar: Container(
                                        width: context.rs(12),
                                        height: context.rs(12),
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      label: Text(t.name.trim()),
                                      onPressed: _editing
                                          ? () => _insertProcessSection(t)
                                          : null,
                                    );
                                  },
                                ),
                              ),
                            if (chips.isNotEmpty)
                              SizedBox(
                                height: context.rs(48),
                                child: ListView.separated(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.rsi(12),
                                    vertical: context.rsi(6),
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: chips.length,
                                  separatorBuilder: (context, index) =>
                                      SizedBox(width: context.rsi(6)),
                                  itemBuilder: (context, i) {
                                    final h = chips[i];
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(_chipLabel(h)),
                                      onPressed: _editing
                                          ? () => _insertMention(h)
                                          : null,
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: context.rsi(12),
                          right: context.rsi(12),
                          top: context.rsi(8),
                          bottom: toolbarH + (keyboardOpen ? kb : 0),
                        ),
                        child: _loading
                            ? const Center(
                                child: HammerLoadingIndicator(size: 56))
                            : WorkerAnnouncementRichQuillDocumentEditor(
                                controller: _quillCtrl,
                                focusNode: _editorFocus,
                                scrollController: _quillScroll,
                                editorKey: _editorKey,
                                scrollBottomInset: keyboardOpen ? kb : 0,
                                placeholder: widget.overallInstruction
                                    ? '현장 전체 작업지시를 입력하세요. 위 공정 칩을 누르면 구간이 추가됩니다.'
                                    : '작업 내용을 입력하세요',
                                decorated: true,
                                fillParentHeight: true,
                                scrollable: true,
                                padding: EdgeInsets.fromLTRB(
                                  context.rsi(12),
                                  context.rsi(16),
                                  context.rsi(12),
                                  context.rsi(24),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                if (_editing)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: kb,
                    child: SafeArea(
                      top: false,
                      bottom: !keyboardOpen,
                      child: Material(
                        elevation: 6,
                        shadowColor: cs.shadow.withValues(alpha: 0.12),
                        color: cs.surface,
                        child: WorkerAnnouncementRichQuillToolbar(
                          controller: _quillCtrl,
                          variant: WorkerAnnouncementRichQuillToolbarVariant
                              .bottomSheetBar,
                          toolbarConfig: _toolbarConfig,
                          uploading: _uploading,
                        ),
                      ),
                    ),
                  ),
                if (_uploading)
                  ColoredBox(
                    color: Colors.black.withValues(alpha: 0.35),
                    child: Center(
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(context.rsi(20)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const HammerLoadingIndicator(size: 28),
                              SizedBox(height: context.rsi(12)),
                              Text(
                                '이미지 처리 중…',
                                style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
