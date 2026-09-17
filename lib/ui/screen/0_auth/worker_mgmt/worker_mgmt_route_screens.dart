import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w0001/data/mappers/remote_mappers.dart';
import 'package:w0001/data/model/human_model.dart';
import 'package:w0001/data/model/remote/super_admin_dtos.dart';
import 'package:w0001/domain/use_case/super_admin_remote_use_case.dart';
import 'package:w0001/presentation/viewmodel/super_admin_remote_providers.dart';
import 'package:w0001/presentation/viewmodel/worker_mgmt_view_model.dart';
import 'package:w0001/theme/app_colors.dart';
import 'package:w0001/theme/app_theme_colors.dart';
import 'package:w0001/theme/app_section_card.dart';
import 'package:w0001/ui/screen/0_auth/worker_mgmt/worker_mgmt_hid_content.dart';
import 'package:w0001/ui/widget/app_refresh_indicator.dart';
import 'package:w0001/ui/widget/human_member_type_badge.dart';
import 'package:w0001/ui/widget/human_quick_facts.dart';
import 'package:w0001/ui/widget/human_picker/human_search_pick_sheet.dart';
import 'package:w0001/ui/widget/paged_list_footer.dart';
import 'package:w0001/util/worker_mgmt_messages.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:w0001/util/responsive_layout.dart';
import 'package:w0001/ui/widget/app_text_field.dart';

/// 인력 목록에서 작업자 hid를 고른 뒤 메모·평가 화면으로 이동하는 허브.
class WorkerMgmtMemosHubScreen extends ConsumerStatefulWidget {
  const WorkerMgmtMemosHubScreen({super.key});

  @override
  ConsumerState<WorkerMgmtMemosHubScreen> createState() =>
      _WorkerMgmtMemosHubScreenState();
}

class _WorkerMgmtMemosHubScreenState
    extends ConsumerState<WorkerMgmtMemosHubScreen> {
  final _search = TextEditingController();
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController()..addListener(_onScroll);
    _search.addListener(_onSearchChanged);
  }

  void _onScroll() {
    onPagedScrollNearEnd(
      _scroll,
      onLoadMore: () =>
          ref.read(workerMgmtHumanDirectoryProvider.notifier).loadMore(),
    );
  }

  void _onSearchChanged() {
    ref
        .read(workerMgmtHumanDirectoryProvider.notifier)
        .setSearchQuery(_search.text);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reloadHumans() => ref
      .read(workerMgmtHumanDirectoryProvider.notifier)
      .reload(blocking: false);

  @override
  Widget build(BuildContext context) {
    final dir = ref.watch(workerMgmtHumanDirectoryProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final humans = dir.humans;
    final hasSearch = dir.searchQuery.trim().isNotEmpty;

    final blockingLoading =
        dir.initialLoading && dir.humans.isEmpty && dir.error == null;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('작업자 평가/메모'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.rsi(20),
              context.rsi(8),
              context.rsi(20),
              context.rsi(12),
            ),
            child: AppTextField(
              controller: _search,
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: cs.onSurfaceVariant,
                ),
                hintText: '이름으로 검색',
                filled: true,
                fillColor: cs.appMutedFill,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: context.rsi(18),
                  vertical: context.rsi(14),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: blockingLoading
                ? Skeletonizer(
                    enabled: true,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        context.rsi(20),
                        context.rsi(4),
                        context.rsi(20),
                        context.rsi(28),
                      ),
                      itemCount: 7,
                      itemBuilder: (context, i) => Padding(
                        padding: EdgeInsets.only(bottom: context.rsi(12)),
                        child: Material(
                          color: cs.surface,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: cs.outlineVariant.withValues(alpha: 0.55),
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: cs.primaryContainer,
                              foregroundColor: cs.onPrimaryContainer,
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            title: Text('작업자 이름 ${i + 1}'),
                            subtitle: const Text('메모·평가 요약'),
                          ),
                        ),
                      ),
                    ),
                  )
                : dir.error != null && humans.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(context.rsi(28)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cloud_off_outlined,
                                size: context.rs(44),
                                color: cs.outline,
                              ),
                              SizedBox(height: context.rsi(12)),
                              Text(
                                workerMgmtUserMessage(dir.error!),
                                textAlign: TextAlign.center,
                                style: tt.bodyMedium,
                              ),
                              SizedBox(height: context.rsi(16)),
                              FilledButton.tonalIcon(
                                onPressed:
                                    dir.refreshing ? null : _reloadHumans,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('다시 시도'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : AppRefreshIndicator(
                        onRefresh: _reloadHumans,
                        color: cs.primary,
                        child: humans.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: MediaQuery.sizeOf(context).height *
                                        0.25,
                                  ),
                                  Icon(
                                    Icons.people_outline_rounded,
                                    size: context.rs(48),
                                    color: cs.outline,
                                  ),
                                  SizedBox(height: context.rsi(12)),
                                  Center(
                                    child: Text(
                                      hasSearch
                                          ? '조건에 맞는 인력이 없습니다.'
                                          : '등록된 인력이 없습니다.',
                                      style: tt.bodyLarge?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                controller: _scroll,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  context.rsi(20),
                                  context.rsi(4),
                                  context.rsi(20),
                                  context.rsi(28),
                                ),
                                itemCount: humans.length + 1,
                                itemBuilder: (context, i) {
                                  if (i >= humans.length) {
                                    return PagedListFooter(
                                      isLoading: dir.isLoadingMore,
                                      hasMore: dir.hasMore && !dir.fullyLoaded,
                                    );
                                  }
                                  final h = humans[i];
                                  final model = humanReadToModel(h);
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: context.rsi(12),
                                    ),
                                    child: Material(
                                      color: cs.surface,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: BorderSide(
                                          color: cs.outlineVariant
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (ctx) =>
                                                  WorkerMgmtWorkerDetailScreen(
                                                workerHid: h.hid,
                                                initialName: h.hname,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            context.rsi(14),
                                            context.rsi(12),
                                            context.rsi(10),
                                            context.rsi(12),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    HumanNamedMemberLabel(
                                                      name: h.hname,
                                                      isMember:
                                                          humanIsLinkedAppMember(
                                                        model,
                                                      ),
                                                      nameStyle: tt.titleSmall
                                                          ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      height: context.rsi(6),
                                                    ),
                                                    HumanQuickFacts(
                                                      human: model,
                                                      compact: true,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                color: cs.onSurfaceVariant
                                                    .withValues(alpha: 0.7),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

/// 단일 작업자 hid에 대한 메모·트러블 편집 (전체 화면).
class WorkerMgmtWorkerDetailScreen extends ConsumerStatefulWidget {
  const WorkerMgmtWorkerDetailScreen({
    super.key,
    required this.workerHid,
    this.initialName = '',
  });

  final int workerHid;
  final String initialName;

  @override
  ConsumerState<WorkerMgmtWorkerDetailScreen> createState() =>
      _WorkerMgmtWorkerDetailScreenState();
}

class _WorkerMgmtWorkerDetailScreenState
    extends ConsumerState<WorkerMgmtWorkerDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(workerMgmtHumanDirectoryProvider.notifier)
          .loadAllHumans(blocking: false);
    });
  }

  Future<void> _refreshAll() async {
    await ref
        .read(workerMgmtHumanDirectoryProvider.notifier)
        .loadAllHumans(blocking: false);
    await ref
        .read(workerMgmtHidVmProvider(widget.workerHid).notifier)
        .reload(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final dir = ref.watch(workerMgmtHumanDirectoryProvider);
    HumanRead? humanRead;
    for (final h in dir.humans) {
      if (h.hid == widget.workerHid) {
        humanRead = h;
        break;
      }
    }
    final human = humanRead == null ? null : humanReadToModel(humanRead);
    final displayName = widget.initialName.trim().isNotEmpty
        ? widget.initialName.trim()
        : (human != null && human.hname.trim().isNotEmpty
            ? human.hname.trim()
            : '작업자');

    return Scaffold(
      appBar: AppBar(
        title: const Text('메모 · 평가'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AppRefreshIndicator(
              color: cs.primary,
              onRefresh: _refreshAll,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  context.rsi(20),
                  context.rsi(8),
                  context.rsi(20),
                  context.rsi(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppInsetCard(
                      padding: EdgeInsets.fromLTRB(
                        context.rsi(22),
                        context.rsi(22),
                        context.rsi(22),
                        context.rsi(24),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: context.rs(28),
                            backgroundColor:
                                cs.primaryContainer.withValues(alpha: 0.45),
                            foregroundColor: cs.onPrimaryContainer,
                            child: Text(
                              displayName.runes.isEmpty
                                  ? '?'
                                  : String.fromCharCode(
                                      displayName.runes.first,
                                    ),
                              style: tt.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: tt.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: cs.onSurface,
                                  ),
                                ),
                                if (human != null) ...[
                                  const SizedBox(height: 6),
                                  HumanMemberTypeBadge(
                                    isMember: humanIsLinkedAppMember(human),
                                    compact: true,
                                  ),
                                  const SizedBox(height: 8),
                                  HumanQuickFacts(human: human, compact: true),
                                ] else ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '관리 메모 · 평가 · 트러블 인력',
                                    style: tt.bodySmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    WorkerMgmtHidContent(
                      workerHid: widget.workerHid,
                      displayName: displayName,
                      embedInScrollView: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 트러블 페어 전체 목록·추가.
class WorkerMgmtTroublesHubScreen extends ConsumerStatefulWidget {
  const WorkerMgmtTroublesHubScreen({super.key});

  @override
  ConsumerState<WorkerMgmtTroublesHubScreen> createState() =>
      _WorkerMgmtTroublesHubScreenState();
}

class _WorkerMgmtTroublesHubScreenState
    extends ConsumerState<WorkerMgmtTroublesHubScreen> {
  late final ScrollController _scroll;
  SuperAdminRemoteUseCase get _uc => ref.read(superAdminRemoteUseCaseProvider);

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController()..addListener(_onScroll);
    Future.microtask(() {
      ref
          .read(workerMgmtHumanDirectoryProvider.notifier)
          .loadAllHumans(blocking: false);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    onPagedScrollNearEnd(
      _scroll,
      onLoadMore: () =>
          ref.read(workerMgmtConflictsHubProvider.notifier).loadMore(),
    );
  }

  String _hname(int hid, WorkerMgmtConflictsHubState hub) {
    final resolved = hub.nameByHid[hid];
    if (resolved != null && resolved.isNotEmpty) return resolved;
    final cached =
        ref.read(workerMgmtHumanDirectoryProvider.notifier).humanByHid(hid);
    if (cached != null && cached.hname.isNotEmpty) return cached.hname;
    return hub.initialLoading || hub.refreshing ? '…' : '이름 없음';
  }

  bool? _isMember(int hid) {
    final cached =
        ref.read(workerMgmtHumanDirectoryProvider.notifier).humanByHid(hid);
    if (cached == null) return null;
    return humanIsLinkedAppMember(humanReadToModel(cached));
  }

  Future<void> _reloadConflicts() =>
      ref.read(workerMgmtConflictsHubProvider.notifier).reload(silent: false);

  Future<void> _openAddDialog() async {
    final aHid = await showHumanHidServerSearchPickSheet(
      context: context,
      ref: ref,
      title: '작업자 A 선택',
    );
    if (aHid == null || !mounted) return;

    final bHid = await showHumanHidServerSearchPickSheet(
      context: context,
      ref: ref,
      title: '작업자 B 선택',
      excludeHid: aHid,
    );
    if (bHid == null || !mounted) return;

    final noteCtrl = TextEditingController();
    var severity = 2;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: const Text('트러블 페어 등록'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '작업자 A · B를 선택했습니다. 심각도와 비고를 입력해 주세요.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Text('심각도', style: Theme.of(ctx).textTheme.labelLarge),
                  Slider(
                    value: severity.toDouble(),
                    min: 1,
                    max: 3,
                    divisions: 2,
                    label: '$severity',
                    onChanged: (v) => setLocal(() => severity = v.round()),
                  ),
                  AppTextField(
                    controller: noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: '비고',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('저장'),
              ),
            ],
          );
        },
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => noteCtrl.dispose());

    if (ok != true || !mounted) return;

    try {
      await _uc.workerMgmtConflictUpsert(
        workerAHid: aHid,
        workerBHid: bHid,
        severity: severity,
        note: noteCtrl.text.trim(),
        active: true,
      );
      await ref
          .read(workerMgmtConflictsHubProvider.notifier)
          .reload(silent: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('저장했습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(workerMgmtUserMessage(e))),
        );
      }
    }
  }

  Future<void> _deleteConflict(WorkerMgmtConflictRead c) async {
    final pid = c.pairId;
    if (pid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('삭제할 페어 번호가 없습니다.')),
        );
      }
      return;
    }
    final hub = ref.read(workerMgmtConflictsHubProvider);
    final left = _hname(c.workerAHid, hub);
    final right = _hname(c.workerBHid, hub);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('트러블 페어 삭제'),
        content: Text(
          '「$left」·「$right」 페어를 삭제할까요?\n삭제 후에는 두 작업자를 같은 현장에 함께 투입할 수 있습니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _uc.workerMgmtConflictDelete(pid);
      ref.invalidate(workerMgmtHidVmProvider(c.workerAHid));
      ref.invalidate(workerMgmtHidVmProvider(c.workerBHid));
      await ref
          .read(workerMgmtConflictsHubProvider.notifier)
          .reload(silent: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('삭제했습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(workerMgmtUserMessage(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final hub = ref.watch(workerMgmtConflictsHubProvider);
    ref.watch(workerMgmtHumanDirectoryProvider);

    final blockingHub =
        hub.initialLoading && hub.conflicts.isEmpty && hub.error == null;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('트러블 페어 관리'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: hub.refreshing ? null : _openAddDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('페어 등록'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.rsi(20),
              context.rsi(12),
              context.rsi(20),
              context.rsi(8),
            ),
            child: Text(
              '같은 조합을 다시 저장하면 서버에서 이어서 갱신됩니다. 회원/비회원은 이름 옆 배지로 구분됩니다.',
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
          Expanded(
            child: blockingHub
                ? Skeletonizer(
                    enabled: true,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        context.rsi(20),
                        context.rsi(4),
                        context.rsi(20),
                        context.rsi(28),
                      ),
                      itemCount: 6,
                      itemBuilder: (_, i) => Padding(
                        padding: EdgeInsets.only(bottom: context.rsi(12)),
                        child: Material(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          child: const ListTile(
                            title: Text('트러블 페어'),
                            subtitle: Text('인력 A · 인력 B'),
                          ),
                        ),
                      ),
                    ),
                  )
                : hub.error != null && hub.conflicts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(context.rsi(28)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cloud_off_outlined,
                                size: context.rs(44),
                                color: cs.outline,
                              ),
                              SizedBox(height: context.rsi(12)),
                              Text(
                                workerMgmtUserMessage(hub.error!),
                                textAlign: TextAlign.center,
                                style: tt.bodyMedium,
                              ),
                              SizedBox(height: context.rsi(16)),
                              FilledButton.tonalIcon(
                                onPressed:
                                    hub.refreshing ? null : _reloadConflicts,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('다시 시도'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : AppRefreshIndicator(
                        color: cs.primary,
                        onRefresh: _reloadConflicts,
                        child: hub.conflicts.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height:
                                        MediaQuery.sizeOf(context).height * 0.2,
                                  ),
                                  Icon(
                                    Icons.handshake_outlined,
                                    size: context.rs(48),
                                    color: cs.outline,
                                  ),
                                  SizedBox(height: context.rsi(12)),
                                  Center(
                                    child: Text(
                                      '등록된 트러블 페어가 없습니다.',
                                      style: tt.bodyLarge?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                controller: _scroll,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  context.rsi(20),
                                  context.rsi(4),
                                  context.rsi(20),
                                  context.rsi(100),
                                ),
                                itemCount: hub.conflicts.length + 1,
                                itemBuilder: (context, i) {
                                  if (i >= hub.conflicts.length) {
                                    return PagedListFooter(
                                      isLoading: hub.isLoadingMore,
                                      hasMore: hub.hasMore,
                                    );
                                  }
                                  final c = hub.conflicts[i];
                                  final left = _hname(c.workerAHid, hub);
                                  final right = _hname(c.workerBHid, hub);
                                  return Padding(
                                    padding: EdgeInsets.only(
                                        bottom: context.rsi(12)),
                                    child: AppInsetCard(
                                      padding: EdgeInsets.all(context.rsi(16)),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    HumanNamedMemberLabel(
                                                      name: left,
                                                      isMember: _isMember(
                                                        c.workerAHid,
                                                      ),
                                                      nameStyle: tt.titleSmall
                                                          ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      height: context.rsi(6),
                                                    ),
                                                    HumanNamedMemberLabel(
                                                      name: right,
                                                      isMember: _isMember(
                                                        c.workerBHid,
                                                      ),
                                                      nameStyle: tt.titleSmall
                                                          ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (c.pairId != null)
                                                IconButton(
                                                  tooltip: '페어 삭제',
                                                  icon: Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: cs.error,
                                                  ),
                                                  onPressed: () =>
                                                      _deleteConflict(c),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Text(
                                                '심각도',
                                                style: tt.labelMedium?.copyWith(
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              _TroubleSeverityDots(
                                                severity: c.severity,
                                              ),
                                            ],
                                          ),
                                          if (c.note.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              c.note,
                                              style: tt.bodySmall?.copyWith(
                                                color: cs.onSurfaceVariant,
                                                height: 1.35,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

/// 심각도 1~3: 회색 원 3개 중 앞에서부터 [ColorScheme.error]로 채움 (0이면 전부 회색).
class _TroubleSeverityDots extends StatelessWidget {
  const _TroubleSeverityDots({required this.severity});

  final int severity;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final level = severity.clamp(0, 3);
    final empty = cs.outline.withValues(alpha: 0.42);
    final filled = cs.error;

    return Tooltip(
      message: '심각도 $severity / 3',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          return Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 7),
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < level ? filled : empty,
              ),
            ),
          );
        }),
      ),
    );
  }
}
