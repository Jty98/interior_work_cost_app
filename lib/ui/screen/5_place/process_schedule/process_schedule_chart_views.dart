import 'package:flutter/material.dart';
import 'package:w0001/domain/process_schedule/process_schedule_models.dart';
import 'package:w0001/util/responsive_layout.dart';

import 'process_schedule_dim.dart';
import 'process_schedule_grid_widgets.dart';

/// 스크롤 동기화된 헤더 고정 공정표.
/// 표 영역 상단 [Listener]가 탭·롱프레스·드래그(연속 칠하기)를 처리합니다.
class ProcessScheduleStickyScrollChart extends StatelessWidget {
  const ProcessScheduleStickyScrollChart({
    super.key,
    required this.cs,
    required this.data,
    required this.dates,
    required this.labelCentersByRow,
    required this.hHeader,
    required this.hBody,
    required this.vLeft,
    required this.vBody,
    required this.brushScrollLock,
    this.readOnly = false,
    this.onDateHeaderTap,
    this.onAddProcess,
    this.onTaskNameChanged,
    required this.onStickyPointerDown,
    required this.onStickyPointerMove,
    required this.onStickyPointerUp,
    required this.onStickyPointerCancel,
  });

  final ColorScheme cs;
  final ProcessScheduleData data;
  final List<DateTime> dates;
  final List<Set<int>> labelCentersByRow;

  final ScrollController hHeader;
  final ScrollController hBody;
  final ScrollController vLeft;
  final ScrollController vBody;

  final bool brushScrollLock;
  final bool readOnly;

  /// 관리자: 날짜 헤더 탭 시 (예: 인력 투입 화면으로).
  final void Function(DateTime day)? onDateHeaderTap;

  /// 공정 목록 하단 [+] — null이면 숨김.
  final VoidCallback? onAddProcess;

  final void Function(int taskIndex, String name)? onTaskNameChanged;

  final void Function(PointerDownEvent e) onStickyPointerDown;
  final void Function(PointerMoveEvent e) onStickyPointerMove;
  final void Function(PointerUpEvent e) onStickyPointerUp;
  final VoidCallback onStickyPointerCancel;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final cellW = ProcessScheduleChartDim.cellW(context);
    final cellH = ProcessScheduleChartDim.cellH(context);
    final addFooterH = ProcessScheduleChartDim.addProcessFooterH(
      context,
      visible: onAddProcess != null,
    );
    final tableBody = SizedBox(
      width: d.dayCount * cellW,
      height: d.tasks.length * cellH + addFooterH,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: d.dayCount * cellW,
          height: d.tasks.length * cellH,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Table(
                defaultColumnWidth: FixedColumnWidth(cellW),
                border: TableBorder.all(
                  color: cs.outlineVariant.withValues(alpha: 0.35),
                  width: 0.5,
                ),
                children: [
                  for (var ti = 0; ti < d.tasks.length; ti++)
                    TableRow(
                      children: [
                        for (var di = 0; di < d.dayCount; di++)
                          scheduleGridCell(
                            context: context,
                            data: d,
                            taskIndex: ti,
                            dayIndex: di,
                            labelCenterDays: labelCentersByRow[ti],
                            gesturesHandledAbove: true,
                          ),
                      ],
                    ),
                ],
              ),
              if (!readOnly)
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: onStickyPointerDown,
                    onPointerMove: onStickyPointerMove,
                    onPointerUp: onStickyPointerUp,
                    onPointerCancel: (_) => onStickyPointerCancel(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: ProcessScheduleChartDim.headerH(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cornerHeader(context, cs),
              Expanded(
                child: ListView.builder(
                  controller: hHeader,
                  padding: EdgeInsets.zero,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  itemCount: dates.length,
                  itemBuilder: (ctx, i) => SizedBox(
                    height: ProcessScheduleChartDim.headerH(context),
                    child: dateHeaderCell(
                      context,
                      dates[i],
                      onTap: onDateHeaderTap == null
                          ? null
                          : () => onDateHeaderTap!(dates[i]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: ProcessScheduleChartDim.leftColW(context),
                child: Stack(
                  children: [
                    ListView.builder(
                      controller: vLeft,
                      padding: EdgeInsets.only(bottom: addFooterH),
                      physics: const ClampingScrollPhysics(),
                      itemCount: d.tasks.length,
                      itemExtent: cellH,
                      itemBuilder: (ctx, i) => onTaskNameChanged == null
                          ? taskLabelCell(context, d.tasks[i])
                          : EditableTaskLabelCell(
                              row: d.tasks[i],
                              readOnly: readOnly,
                              onNameCommitted: (name) =>
                                  onTaskNameChanged!(i, name),
                            ),
                    ),
                    if (onAddProcess != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _ProcessListAddButton(
                          onPressed: onAddProcess!,
                          colorScheme: cs,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Scrollbar(
                  controller: vBody,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: vBody,
                    physics: brushScrollLock
                        ? const NeverScrollableScrollPhysics()
                        : const ClampingScrollPhysics(),
                    child: Scrollbar(
                      controller: hBody,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: hBody,
                        scrollDirection: Axis.horizontal,
                        physics: brushScrollLock
                            ? const NeverScrollableScrollPhysics()
                            : const ClampingScrollPhysics(),
                        child: tableBody,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProcessListAddButton extends StatelessWidget {
  const _ProcessListAddButton({
    required this.onPressed,
    required this.colorScheme,
  });

  final VoidCallback onPressed;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final cellH = ProcessScheduleChartDim.cellH(context);
    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.92),
      child: InkWell(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
          ),
          child: SizedBox(
            height: cellH,
            child: Center(
              child: Icon(
                Icons.add_rounded,
                color: colorScheme.primary,
                size: context.rsi(26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

double chartContentW(BuildContext context, ProcessScheduleData d) =>
    ProcessScheduleChartDim.leftColW(context) +
    d.dayCount * ProcessScheduleChartDim.cellW(context);

double chartContentH(BuildContext context, ProcessScheduleData d) =>
    ProcessScheduleChartDim.headerH(context) +
    d.tasks.length * ProcessScheduleChartDim.cellH(context);

/// InteractiveViewer 안에 들어가는 고정 크기 표 — 셀 탭만 지원.
class ProcessScheduleOverviewChart extends StatelessWidget {
  const ProcessScheduleOverviewChart({
    super.key,
    required this.cs,
    required this.data,
    required this.dates,
    required this.labelCentersByRow,
    required this.onCellTap,
    this.onDateHeaderTap,
    this.readOnly = false,
    this.onAddProcess,
    this.onTaskNameChanged,
  });

  final ColorScheme cs;
  final ProcessScheduleData data;
  final List<DateTime> dates;
  final List<Set<int>> labelCentersByRow;

  final void Function(int taskIndex, int dayIndex) onCellTap;
  final void Function(DateTime day)? onDateHeaderTap;
  final bool readOnly;
  final VoidCallback? onAddProcess;
  final void Function(int taskIndex, String name)? onTaskNameChanged;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final cellW = ProcessScheduleChartDim.cellW(context);
    final cellH = ProcessScheduleChartDim.cellH(context);
    final addFooterH = ProcessScheduleChartDim.addProcessFooterH(
      context,
      visible: onAddProcess != null,
    );
    return SizedBox(
      width: chartContentW(context, d),
      height: chartContentH(context, d) + addFooterH,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: ProcessScheduleChartDim.headerH(context),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cornerHeader(context, cs),
                for (var i = 0; i < dates.length; i++)
                  SizedBox(
                    height: ProcessScheduleChartDim.headerH(context),
                    child: dateHeaderCell(
                      context,
                      dates[i],
                      onTap: onDateHeaderTap == null
                          ? null
                          : () => onDateHeaderTap!(dates[i]),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: ProcessScheduleChartDim.leftColW(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var ti = 0; ti < d.tasks.length; ti++)
                      SizedBox(
                        height: cellH,
                        width: ProcessScheduleChartDim.leftColW(context),
                        child: onTaskNameChanged == null
                            ? taskLabelCell(context, d.tasks[ti])
                            : EditableTaskLabelCell(
                                row: d.tasks[ti],
                                readOnly: readOnly,
                                onNameCommitted: (name) =>
                                    onTaskNameChanged!(ti, name),
                              ),
                      ),
                    if (onAddProcess != null) ...[
                      SizedBox(
                        height: ProcessScheduleChartDim.addProcessGap(context),
                      ),
                      _ProcessListAddButton(
                        onPressed: onAddProcess!,
                        colorScheme: cs,
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                width: d.dayCount * cellW,
                height: d.tasks.length * cellH,
                child: Table(
                  defaultColumnWidth: FixedColumnWidth(cellW),
                  border: TableBorder.all(
                    color: cs.outlineVariant.withValues(alpha: 0.35),
                    width: 0.5,
                  ),
                  children: [
                    for (var ti = 0; ti < d.tasks.length; ti++)
                      TableRow(
                        children: [
                          for (var di = 0; di < d.dayCount; di++)
                            scheduleGridCell(
                              context: context,
                              data: d,
                              taskIndex: ti,
                              dayIndex: di,
                              labelCenterDays: labelCentersByRow[ti],
                              gesturesHandledAbove: false,
                              onTapInCell: () => onCellTap(ti, di),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
