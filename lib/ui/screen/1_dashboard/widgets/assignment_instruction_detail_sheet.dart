import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w0001/access/user_role_capabilities.dart';
import 'package:w0001/data/datasources/local/work_instruction_place_storage.dart';
import 'package:w0001/data/datasources/remote/http_client.dart';
import 'package:w0001/data/model/auth_models.dart';
import 'package:w0001/data/model/place_info_model.dart';
import 'package:w0001/data/model/remote/super_admin_dtos.dart';
import 'package:w0001/data/model/worker_announcement_models.dart';
import 'package:w0001/data/model/worker_dashboard_models.dart';
import 'package:w0001/presentation/viewmodel/auth_providers.dart';
import 'package:w0001/presentation/viewmodel/dashboard_remote_providers.dart';
import 'package:w0001/presentation/viewmodel/place_list_view_model.dart';
import 'package:w0001/presentation/viewmodel/super_admin_remote_providers.dart';
import 'package:w0001/presentation/viewmodel/worker_personal_dashboard_notifier.dart';
import 'package:w0001/presentation/viewmodel/worker_supply_map_providers.dart';
import 'package:w0001/theme/app_theme_colors.dart';
import 'package:w0001/theme/app_section_card.dart';
import 'package:w0001/ui/screen/1_dashboard/widgets/schedule_memo_editor_shared.dart';
import 'package:w0001/ui/screen/2_work_instruction/work_instruction_overall_view.dart';
import 'package:w0001/ui/screen/5_place/widgets/place_work_instruction_editor_sheet.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_blocks_display.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_quill_codec.dart';
import 'package:w0001/ui/widget/map_route_action_buttons.dart';
import 'package:w0001/util/work_instruction_blocks_resolve.dart';
import 'package:w0001/util/worker_api_user_messages.dart';
import 'package:w0001/util/map_navigation_launcher.dart';
import 'package:w0001/util/responsive_layout.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 내 일정 배정 상세·현장 작업 내용 상세에서 동일하게 사용하는 리치 블록 해석.
List<WorkerAnnouncementBlock> assignmentInstructionRichBlocks(
  ScheduleMemoRead m,
) {
  return resolveAssignmentInstructionBlocks(
    instructionBlocks: m.instructionBlocks,
    memoFallback: m.memo,
  );
}

bool assignmentInstructionHasPlainMemo(String memo) {
  final t = memo.trim();
  if (t.isEmpty) return false;
  return !WorkerAnnouncementQuillCodec.isQuillEnvelopeText(t);
}

bool assignmentInstructionPlainMemoVisible({
  required bool isAssignment,
  required String memo,
  required List<WorkerAnnouncementBlock> rich,
}) {
  if (!assignmentInstructionHasPlainMemo(memo)) return false;
  if (isAssignment && rich.isNotEmpty) return false;
  return true;
}

/// 작업지시 바텀시트 안 Quill 읽기 영역 높이 — 화면 전체 비율 대신 시트에 맞춤.
double assignmentInstructionSheetQuillHeight(BuildContext context) {
  final h = MediaQuery.sizeOf(context).height;
  final top = MediaQuery.paddingOf(context).top;
  final bottom = MediaQuery.paddingOf(context).bottom;
  // 시트 헤더·동료 스트립·카드 등 대략 차지하는 높이.
  const headerReserve = 180.0;
  final avail = h - top - bottom - headerReserve;
  return avail.clamp(200.0, h * 0.52);
}

const _assignmentWeekdayKo = ['월', '화', '수', '목', '금', '토', '일'];

String assignmentInstructionDateLabel(DateTime day) {
  final weekday = _assignmentWeekdayKo[day.weekday - 1];
  return '${day.year}년 ${day.month}월 ${day.day}일 ($weekday)';
}

String assignmentInstructionDateLabelFromIso(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return t;
  final iso = t.length >= 10 ? t.substring(0, 10) : t;
  final dt = DateTime.tryParse(iso);
  if (dt == null) return t;
  return assignmentInstructionDateLabel(
    DateTime(dt.year, dt.month, dt.day),
  );
}

/// 현장 투입·내 일정 배정 바텀시트 공통 상단 — 현장명 · 역할 · 날짜.
class AssignmentInstructionSheetHeader extends ConsumerWidget {
  const AssignmentInstructionSheetHeader({
    super.key,
    required this.placeName,
    required this.dateLabel,
    this.workrole = '',
    this.placeAddress = '',
    this.compact = false,
  });

  final String placeName;
  final String dateLabel;
  final String workrole;
  final String placeAddress;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final pname = placeName.trim().isEmpty ? '현장' : placeName.trim();
    final role = workrole.trim();
    final address = placeAddress.trim();
    final query = navigablePlaceAddress(address);
    final iconSize = compact ? 32.0 : 44.0;
    final iconInner = compact ? 18.0 : 24.0;

    return AppInsetCard(
      padding: ResponsiveLayout.symmetric(
        context,
        horizontal: compact ? 12 : 16,
        vertical: compact ? 8 : 14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: context.rs(iconSize),
            height: context.rs(iconSize),
            alignment: Alignment.center,
            decoration: AppSectionCardStyles.iconBadgeDecoration(context, cs),
            child: Icon(
              Icons.apartment_rounded,
              color: cs.primary,
              size: context.rsi(iconInner),
            ),
          ),
          rsH(context, compact ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pname,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: cs.onSurface,
                    fontSize: compact ? context.rs(14) : null,
                  ),
                ),
                if (role.isNotEmpty || dateLabel.trim().isNotEmpty) ...[
                  rsV(context, compact ? 2 : 4),
                  Text(
                    [
                      if (role.isNotEmpty) '공정 · $role',
                      if (dateLabel.trim().isNotEmpty) dateLabel.trim(),
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (address.isNotEmpty) ...[
                  rsV(context, compact ? 6 : 8),
                  Container(
                    padding: ResponsiveLayout.only(
                      context,
                      left: compact ? 8 : 10,
                      top: compact ? 6 : 8,
                      right: compact ? 8 : 10,
                      bottom: compact ? 6 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: context.rsi(compact ? 14 : 15),
                              color: cs.primary,
                            ),
                            rsH(context, 6),
                            Expanded(
                              child: Text(
                                address,
                                maxLines: compact ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurface,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        rsV(context, compact ? 5 : 7),
                        MapRouteActionButtons(
                          compact: true,
                          onCopyAddress: () async {
                            await Clipboard.setData(
                              ClipboardData(text: address),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('현장 주소를 복사했습니다.'),
                              ),
                            );
                          },
                          onKakao: () async {
                            if (query.isEmpty) return;
                            final kakaoLocal =
                                ref.read(kakaoLocalMapApiProvider);
                            final resolved = await kakaoLocal.resolveBestMatch(
                              address: query,
                            );
                            if (resolved != null) {
                              await MapNavigationLauncher.openKakaoNaviRoute(
                                destinationName: query,
                                latitude: resolved.latitude,
                                longitude: resolved.longitude,
                              );
                              return;
                            }
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('경로 좌표를 찾지 못해 카카오내비 안내를 시작할 수 없습니다.'),
                              ),
                            );
                          },
                          onTmap: () async {
                            if (query.isEmpty) return;
                            await MapNavigationLauncher.openTmapSearch(query);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget assignmentInstructionTaskLine(
  BuildContext context,
  String tasktimeRaw,
) {
  final t = tasktimeRaw.trim();
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;
  final asClock = parseScheduleMemoTaskTime(t);
  final label = asClock != null ? '시각 $t' : t;
  return Text(
    label,
    style: (asClock != null ? tt.titleMedium : tt.bodySmall)?.copyWith(
      fontWeight: asClock != null ? FontWeight.w900 : FontWeight.w600,
      height: asClock != null ? 1.05 : 1.35,
      color: asClock != null ? cs.primary : cs.onSurface,
    ),
  );
}

/// 가로 스크롤 인원 칩 — 고정 너비·말줄임으로 영역 밖으로 튀어나오지 않음.
class AssignmentPeerHorizontalStrip extends StatelessWidget {
  const AssignmentPeerHorizontalStrip({
    super.key,
    required this.sectionTitle,
    required this.loading,
    this.errorLine,
    required this.entries,
    this.compact = false,
  });

  final String sectionTitle;
  final bool loading;
  final String? errorLine;
  final List<AssignmentPeerChipData> entries;
  final bool compact;

  static double _rowHeight(BuildContext context, {required bool compact}) =>
      context.rs(compact ? 72 : 118);
  static double _chipWidth(BuildContext context, {required bool compact}) =>
      context.rs(compact ? 148 : 168);

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final rowHeight = _rowHeight(context, compact: compact);
    final chipWidth = _chipWidth(context, compact: compact);
    final badgeSize = compact ? 28.0 : 36.0;

    return AppInsetCard(
      padding: ResponsiveLayout.only(
        context,
        left: compact ? 10 : 14,
        top: compact ? 8 : 14,
        right: compact ? 10 : 14,
        bottom: compact ? 8 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: context.rs(badgeSize),
                height: context.rs(badgeSize),
                alignment: Alignment.center,
                decoration:
                    AppSectionCardStyles.iconBadgeDecoration(context, cs),
                child: Icon(
                  Icons.groups_2_outlined,
                  size: context.rsi(compact ? 15 : 18),
                  color: cs.primary,
                ),
              ),
              rsH(context, compact ? 8 : 10),
              Expanded(
                child: Text(
                  sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    fontSize: compact ? context.rs(13) : null,
                  ),
                ),
              ),
              if (!loading)
                Container(
                  padding: ResponsiveLayout.symmetric(
                    context,
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cs.appIconBadge,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: cs.appBorder),
                  ),
                  child: Text(
                    errorLine != null ? '!' : '${entries.length}명',
                    style: tt.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ),
            ],
          ),
          rsV(context, compact ? 8 : 12),
          if (loading)
            SizedBox(
              height: rowHeight,
              child: Skeletonizer(
                enabled: true,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.hardEdge,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: 4,
                  separatorBuilder: (_, __) => rsH(context, compact ? 8 : 10),
                  itemBuilder: (ctx, i) {
                    return SizedBox(
                      width: chipWidth,
                      child: AppInsetTile(
                        padding: ResponsiveLayout.all(ctx, compact ? 8 : 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '작업자',
                              style: tt.bodySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            rsV(ctx, compact ? 4 : 6),
                            Text(
                              '역할 · 세부',
                              style: tt.bodySmall?.copyWith(height: 1.25),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            )
          else if (errorLine != null)
            Text(
              errorLine!,
              style: tt.bodyMedium?.copyWith(
                color: cs.error,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            )
          else if (entries.isEmpty)
            Text(
              '표시할 다른 인력이 없습니다.',
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            )
          else
            SizedBox(
              height: rowHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.hardEdge,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: entries.length,
                separatorBuilder: (_, __) => rsH(context, compact ? 8 : 10),
                itemBuilder: (ctx, i) {
                  final e = entries[i];
                  return Tooltip(
                    message: e.tooltip,
                    waitDuration: const Duration(milliseconds: 520),
                    child: SizedBox(
                      width: chipWidth,
                      child: AppInsetTile(
                        padding: ResponsiveLayout.all(ctx, compact ? 8 : 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: context.rs(compact ? 11 : 14),
                                  backgroundColor: cs.appIconBadge,
                                  child: Icon(
                                    Icons.person_outline,
                                    size: context.rsi(compact ? 13 : 16),
                                    color: cs.primary,
                                  ),
                                ),
                                rsH(ctx, compact ? 6 : 8),
                                Expanded(
                                  child: Text(
                                    e.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                      fontSize: compact ? context.rs(13) : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            rsV(ctx, compact ? 4 : 8),
                            Text(
                              e.roleLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class AssignmentPeerChipData {
  const AssignmentPeerChipData({
    required this.name,
    required this.roleLine,
    required this.tooltip,
  });

  final String name;
  final String roleLine;
  final String tooltip;
}

/// 배정 · 현장 행 공통 — 작업 내용(상단 현장·역할·날짜는 [AssignmentInstructionSheetHeader]).
class AssignmentInstructionDetailCard extends StatelessWidget {
  const AssignmentInstructionDetailCard({
    super.key,
    required this.richBlocks,
    required this.memoPlain,
    required this.isAssignment,
    required this.tasktime,
    this.workrole,
    this.slotLabelAboveWork,
    this.title = '작업 내용',
    this.icon = Icons.assignment_outlined,
    this.quillViewportHeight,
    this.quillViewportHeightFactor,
    this.shrinkWrap = false,
  });

  final List<WorkerAnnouncementBlock> richBlocks;
  final String memoPlain;
  final bool isAssignment;
  final String tasktime;
  final String? workrole;

  /// 여러 카드 묶음일 때 등 (선택).
  final String? slotLabelAboveWork;
  final String title;
  final IconData icon;

  /// 바텀시트 등 좁은 영역 — null이면 [WorkerAnnouncementBlocksDisplay] 기본(화면 비율).
  final double? quillViewportHeight;
  final double? quillViewportHeightFactor;
  final bool shrinkWrap;

  factory AssignmentInstructionDetailCard.fromScheduleMemo(
    ScheduleMemoRead m, {
    String? title,
    IconData? icon,
    double? quillViewportHeight,
    double? quillViewportHeightFactor,
    bool shrinkWrap = false,
  }) {
    final role = m.isAssignment ? m.workrole.trim() : '';
    final isProcess = role.isNotEmpty;
    return AssignmentInstructionDetailCard(
      richBlocks: assignmentInstructionRichBlocks(m),
      memoPlain: m.memo,
      isAssignment: m.isAssignment,
      tasktime: m.tasktime.trim(),
      workrole: isProcess ? role : null,
      title: title ?? (isProcess ? '공정별 작업내용' : '일자별 작업내용'),
      icon: icon ??
          (isProcess
              ? Icons.view_timeline_rounded
              : Icons.calendar_today_outlined),
      quillViewportHeight: quillViewportHeight,
      quillViewportHeightFactor: quillViewportHeightFactor,
      shrinkWrap: shrinkWrap,
    );
  }

  factory AssignmentInstructionDetailCard.fromPlaceWorkerRow({
    required List<WorkerAnnouncementBlock> instructionBlocks,
    String? workrole,
    String? slotLabelAboveWork,
    double? quillViewportHeight,
    double? quillViewportHeightFactor,
    bool shrinkWrap = false,
    String title = '작업 내용',
    IconData icon = Icons.assignment_outlined,
  }) {
    return AssignmentInstructionDetailCard(
      richBlocks: instructionBlocks,
      memoPlain: '',
      isAssignment: true,
      tasktime: '',
      workrole: workrole?.trim(),
      slotLabelAboveWork: slotLabelAboveWork,
      title: title,
      icon: icon,
      quillViewportHeight: quillViewportHeight,
      quillViewportHeightFactor: quillViewportHeightFactor,
      shrinkWrap: shrinkWrap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final rich = richBlocks;
    final plainVisible = assignmentInstructionPlainMemoVisible(
      isAssignment: isAssignment,
      memo: memoPlain,
      rich: rich,
    );
    final richEmpty = workInstructionBlocksLookEmpty(rich);
    final role = workrole?.trim() ?? '';
    final roleLabel = role.isEmpty ? null : '공정 · $role';

    return AppSectionCard(
      icon: icon,
      title: title,
      subtitle: slotLabelAboveWork,
      denseHeader: true,
      contentPadding: ResponsiveLayout.only(context,
          left: 12, top: 8, right: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (role.isNotEmpty) ...[
            AppInsetTile(
              padding: ResponsiveLayout.only(context,
                  left: 12, top: 10, right: 12, bottom: 10),
              child: Row(
                children: [
                  Icon(Icons.view_timeline_rounded,
                      color: cs.primary, size: context.rs(18)),
                  SizedBox(width: context.rsi(8)),
                  Expanded(
                    child: Text(
                      roleLabel!,
                      style: tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rsi(10)),
          ] else ...[
            AppInsetTile(
              padding: ResponsiveLayout.only(context,
                  left: 12, top: 10, right: 12, bottom: 10),
              child: Text(
                '공정 정보가 등록되지 않았습니다.',
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: context.rsi(10)),
          ],
          AppInsetTile(
            padding: ResponsiveLayout.only(context,
                left: 12, top: 10, right: 12, bottom: 10),
            child: richEmpty
                ? Text(
                    '등록된 작업 내용 본문이 없습니다.',
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                : WorkerAnnouncementBlocksDisplay(
                    blocks: rich,
                    shrinkWrap: shrinkWrap,
                    quillViewportHeight:
                        shrinkWrap ? null : quillViewportHeight,
                    quillViewportHeightFactor:
                        quillViewportHeightFactor ?? 0.52,
                  ),
          ),
          if (plainVisible) ...[
            const SizedBox(height: 12),
            Text(
              '메모',
              style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            SelectableText(memoPlain.trim(), style: tt.bodyLarge),
          ],
          if (tasktime.isNotEmpty) ...[
            const SizedBox(height: 12),
            assignmentInstructionTaskLine(context, tasktime),
          ],
        ],
      ),
    );
  }
}

bool _mightResolvePlacePidForMemo(ScheduleMemoRead m, UserRead me) {
  final p = m.placePid;
  if (p != null && p > 0) return true;
  if (me.role.canAccessDashboardPlacesInfo) {
    return m.title.trim().isNotEmpty;
  }
  return false;
}

Future<int?> _resolveScheduleMemoPlacePid(
  WidgetRef ref,
  ScheduleMemoRead m,
) async {
  final direct = m.placePid;
  if (direct != null && direct > 0) return direct;

  final me = ref.read(authSessionProvider).asData?.value;
  if (me == null || !me.role.canAccessDashboardPlacesInfo) return null;

  final t = m.title.trim();
  if (t.isEmpty) return null;

  try {
    final places = await ref.read(dashboardRemoteUseCaseProvider).placesInfo();
    for (final p in places) {
      final pid = p.pid;
      if (pid != null && pid > 0 && p.pname.trim() == t) {
        return pid;
      }
    }
  } catch (_) {}
  return null;
}

class WorkInstructionPersonalTarget {
  const WorkInstructionPersonalTarget({
    required this.id,
    required this.chipLabel,
    required this.blocks,
    this.memoPlain = '',
    this.workrole,
    this.tasktime = '',
    this.isAssignment = true,
    this.cardTitle = '내 지시',
    this.forceVisible = false,
  });

  final String id;
  final String chipLabel;
  final List<WorkerAnnouncementBlock> blocks;
  final String memoPlain;
  final String? workrole;
  final String tasktime;
  final bool isAssignment;
  final String cardTitle;
  final bool forceVisible;

  bool get hasContent {
    if (forceVisible) return true;
    if (overallWorkInstructionHasBody(blocks)) return true;
    return assignmentInstructionHasPlainMemo(memoPlain);
  }
}

class WorkInstructionLayeredSheetPane extends StatefulWidget {
  const WorkInstructionLayeredSheetPane({
    super.key,
    required this.overallBlocks,
    this.personalTargets = const [],
  });

  final List<WorkerAnnouncementBlock> overallBlocks;
  final List<WorkInstructionPersonalTarget> personalTargets;

  @override
  State<WorkInstructionLayeredSheetPane> createState() =>
      _WorkInstructionLayeredSheetPaneState();
}

class _WorkInstructionLayeredSheetPaneState
    extends State<WorkInstructionLayeredSheetPane> {
  String? _selectedPersonalId;

  List<WorkInstructionPersonalTarget> get _visiblePersonal =>
      widget.personalTargets.where((t) => t.hasContent).toList(growable: false);

  @override
  void initState() {
    super.initState();
    _selectedPersonalId =
        _visiblePersonal.isEmpty ? null : _visiblePersonal.first.id;
  }

  @override
  void didUpdateWidget(covariant WorkInstructionLayeredSheetPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final visible = _visiblePersonal;
    if (visible.isEmpty) {
      _selectedPersonalId = null;
      return;
    }
    if (_selectedPersonalId != null &&
        visible.any((t) => t.id == _selectedPersonalId)) {
      return;
    }
    _selectedPersonalId = visible.first.id;
  }

  WorkInstructionPersonalTarget? get _selectedPersonal {
    final id = _selectedPersonalId;
    if (id == null) return null;
    for (final t in _visiblePersonal) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final personal = _visiblePersonal;
    final overallSelected = _selectedPersonalId == null || personal.isEmpty;
    final selected = _selectedPersonal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (personal.isNotEmpty)
          ColoredBox(
            color: Theme.of(context).colorScheme.appInsetFill,
            child: WorkInstructionModeChipBar(
              overallSelected: overallSelected,
              personalOptions: [
                for (final t in personal)
                  WorkInstructionModeOption(id: t.id, label: t.chipLabel),
              ],
              selectedPersonalId: _selectedPersonalId,
              onSelectOverall: () {
                setState(() => _selectedPersonalId = null);
              },
              onSelectPersonal: (id) {
                setState(() => _selectedPersonalId = id);
              },
            ),
          ),
        Expanded(
          child: overallSelected || selected == null
              ? WorkInstructionOverallReader(blocks: widget.overallBlocks)
              : SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: AssignmentInstructionDetailCard(
                    richBlocks: selected.blocks,
                    memoPlain: selected.memoPlain,
                    isAssignment: selected.isAssignment,
                    tasktime: selected.tasktime,
                    workrole: selected.workrole,
                    title: selected.cardTitle,
                    icon: Icons.person_outline_rounded,
                    shrinkWrap: true,
                  ),
                ),
        ),
      ],
    );
  }
}

List<WorkerAnnouncementBlock> assignmentMemoPersonalBlocks(ScheduleMemoRead m) {
  return resolvePersonalInstructionBlocks(
    individual: m.individualInstructionBlocks,
    instructionBlocks: m.instructionBlocks,
    memoFallback: m.memo,
  );
}

void showAssignmentInstructionDetailSheet(
  BuildContext context,
  ScheduleMemoRead memo,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (sheetCtx) => _AssignmentScheduleMemoSheetBody(memo: memo),
  );
}

class _CoworkLoadResult {
  const _CoworkLoadResult({
    this.showBand = false,
    this.errorLine,
    this.peers = const [],
  });

  final bool showBand;
  final String? errorLine;
  final List<CoworkerOnSite> peers;
}

class _AssignmentScheduleMemoSheetBody extends ConsumerStatefulWidget {
  const _AssignmentScheduleMemoSheetBody({required this.memo});

  final ScheduleMemoRead memo;

  @override
  ConsumerState<_AssignmentScheduleMemoSheetBody> createState() =>
      _AssignmentScheduleMemoSheetBodyState();
}

class _AssignmentScheduleMemoSheetBodyState
    extends ConsumerState<_AssignmentScheduleMemoSheetBody> {
  late final Future<_CoworkLoadResult> _coworkFuture;
  late final Future<List<WorkerAnnouncementBlock>> _overallFuture;

  @override
  void initState() {
    super.initState();
    _coworkFuture = _loadCoworkers();
    _overallFuture = _loadOverall();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(placeListProvider.notifier).initialize();
    });
  }

  Future<List<WorkerAnnouncementBlock>> _loadOverall() async {
    final pid = await _resolveScheduleMemoPlacePid(ref, widget.memo);
    if (pid == null || pid <= 0) return const [];
    try {
      final bundle = await ref
          .read(superAdminRemoteUseCaseProvider)
          .placeWorkDayInstructionBundle(
            pid: pid,
            workdate: kPlaceOverallInstructionWorkdate,
          );
      if (bundle.siteInstructionBlocks.isNotEmpty) {
        return bundle.siteInstructionBlocks;
      }
    } catch (_) {}
    return WorkInstructionPlaceStorage.loadOverall(pid);
  }

  Future<_CoworkLoadResult> _loadCoworkers() async {
    final me = ref.read(authSessionProvider).asData?.value;
    if (me == null || !me.isWorker) {
      return const _CoworkLoadResult();
    }
    if (!_mightResolvePlacePidForMemo(widget.memo, me)) {
      return const _CoworkLoadResult();
    }
    final pid = await _resolveScheduleMemoPlacePid(ref, widget.memo);
    if (pid == null || pid <= 0) {
      return const _CoworkLoadResult();
    }
    final raw = widget.memo.taskdate.trim();
    final day = raw.length >= 10 ? raw.substring(0, 10) : raw;
    try {
      final api = ref.read(workerDashboardRemoteApiProvider);
      final list = await api.fetchCoworkers(pid, day);
      final others = excludeSelfFromCoworkers(
        list,
        workerHid: me.workerHid,
        viewerUname: me.uname,
      );
      return _CoworkLoadResult(showBand: true, peers: others);
    } on HttpClientException catch (e) {
      return _CoworkLoadResult(
        showBand: true,
        errorLine: workerDashboardFriendlyMessageKo(e) ?? '동료 목록을 불러오지 못했습니다.',
      );
    } catch (_) {
      return const _CoworkLoadResult(
        showBand: true,
        errorLine: '동료 목록을 불러오지 못했습니다.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final me = ref.watch(authSessionProvider).asData?.value;
    final placesState = ref.watch(placeListProvider);
    final byPid = <int, PlaceInfoModel>{
      for (final p in placesState.placeList)
        if ((p.pid ?? 0) > 0) p.pid!: p,
    };
    final memoPid = widget.memo.placePid;
    PlaceInfoModel? resolvedPlace;
    if (memoPid != null && memoPid > 0) {
      resolvedPlace = byPid[memoPid];
    } else {
      final targetName = widget.memo.title.trim();
      if (targetName.isNotEmpty) {
        for (final p in placesState.placeList) {
          if (p.pname.trim() == targetName) {
            resolvedPlace = p;
            break;
          }
        }
      }
    }
    final resolvedAddress = resolvedPlace?.paddress.trim() ?? '';

    return FutureBuilder<_CoworkLoadResult>(
      future: _coworkFuture,
      builder: (context, snap) {
        final loading = snap.connectionState != ConnectionState.done;
        final res = snap.data;
        final err = res?.errorLine;
        final peers = res?.peers ?? const <CoworkerOnSite>[];
        final showStrip =
            me?.isWorker == true && (loading || (res?.showBand ?? false));

        Widget? coworkerBand;
        if (showStrip) {
          coworkerBand = AssignmentPeerHorizontalStrip(
            sectionTitle: '같은 날 투입 동료',
            loading: loading && res == null,
            errorLine: err,
            compact: true,
            entries: [
              for (final c in peers)
                AssignmentPeerChipData(
                  name: c.workerName.trim().isEmpty
                      ? '이름 없음'
                      : c.workerName.trim(),
                  roleLine:
                      c.workrole.trim().isEmpty ? '역할 미지정' : c.workrole.trim(),
                  tooltip: '인력 번호 ${c.hid}',
                ),
            ],
          );
        }

        final header = AssignmentInstructionSheetHeader(
          placeName: widget.memo.title.trim().isEmpty
              ? '현장 배정'
              : widget.memo.title.trim(),
          workrole: widget.memo.isAssignment ? widget.memo.workrole : '',
          dateLabel:
              assignmentInstructionDateLabelFromIso(widget.memo.taskdate),
          placeAddress: resolvedAddress,
          compact: true,
        );

        return FutureBuilder<List<WorkerAnnouncementBlock>>(
          future: _overallFuture,
          builder: (context, overallSnap) {
            final overall =
                overallSnap.data ?? const <WorkerAnnouncementBlock>[];
            final sheetH = MediaQuery.sizeOf(context).height * 0.92;
            return SizedBox(
              height: sheetH,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  context.rsi(16),
                  context.rsi(2),
                  context.rsi(16),
                  context.rsi(12) + bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    rsV(context, 8),
                    if (coworkerBand != null) ...[
                      coworkerBand,
                      rsV(context, 8),
                    ],
                    Expanded(
                      child: WorkInstructionLayeredSheetPane(
                        overallBlocks: overall,
                        personalTargets: [
                          WorkInstructionPersonalTarget(
                            id: 'mine',
                            chipLabel: '내 지시',
                            blocks: assignmentMemoPersonalBlocks(widget.memo),
                            memoPlain: widget.memo.memo,
                            workrole: widget.memo.isAssignment
                                ? widget.memo.workrole
                                : null,
                            tasktime: widget.memo.tasktime,
                            isAssignment: widget.memo.isAssignment,
                            cardTitle: '내 지시',
                            forceVisible: widget.memo.isAssignment,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
