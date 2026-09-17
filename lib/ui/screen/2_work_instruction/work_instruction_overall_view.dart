import 'package:flutter/material.dart';
import 'package:w0001/data/model/worker_announcement_models.dart';
import 'package:w0001/domain/process_schedule/process_schedule_palette.dart';
import 'package:w0001/theme/app_section_card.dart';
import 'package:w0001/theme/app_theme_colors.dart';
import 'package:w0001/ui/screen/5_place/widgets/place_work_instruction_editor_sheet.dart';
import 'package:w0001/ui/screen/announcements/work_instruction_process_section_embed.dart';
import 'package:w0001/ui/screen/announcements/worker_announcement_blocks_display.dart';
import 'package:w0001/util/responsive_layout.dart';

/// 전체 작업내용 읽기 — 공정 칩이 위에 고정되고, 누르면 해당 구간으로 이동한다.
/// 부모는 세로 높이가 정해져 있어야 한다.
class WorkInstructionOverallReader extends StatefulWidget {
  const WorkInstructionOverallReader({
    super.key,
    required this.blocks,
    this.title = '전체 작업내용',
  });

  final List<WorkerAnnouncementBlock> blocks;
  final String title;

  @override
  State<WorkInstructionOverallReader> createState() =>
      _WorkInstructionOverallReaderState();
}

class _WorkInstructionOverallReaderState
    extends State<WorkInstructionOverallReader> {
  final _sectionKeys = <String, GlobalKey>{};

  List<WorkInstructionProcessSectionData> get _sections =>
      WorkInstructionProcessSectionEmbed.sectionsFromBlocks(widget.blocks);

  GlobalKey _keyFor(String name) =>
      _sectionKeys.putIfAbsent(name, GlobalKey.new);

  Future<void> _jumpTo(String name) async {
    final ctx = _keyFor(name).currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final radius = AppSectionCardStyles.borderRadius(context);

    return SizedBox.expand(
      child: DecoratedBox(
        decoration: AppSectionCardStyles.cardDecoration(context),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: cs.primary.withValues(alpha: 0.07),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.rsi(14),
                    context.rsi(10),
                    context.rsi(14),
                    context.rsi(10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: context.rs(36),
                        height: context.rs(36),
                        alignment: Alignment.center,
                        decoration: AppSectionCardStyles.iconBadgeDecoration(
                          context,
                          cs,
                        ),
                        child: Icon(
                          Icons.assignment_outlined,
                          color: cs.primary,
                          size: context.rs(18),
                        ),
                      ),
                      SizedBox(width: context.rsi(10)),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (sections.isNotEmpty)
                ColoredBox(
                  color: cs.appInsetFill,
                  child: WorkInstructionProcessChipBar(
                    sections: sections,
                    onSelect: _jumpTo,
                  ),
                ),
              Expanded(
                child: ColoredBox(
                  color: cs.surfaceContainerLowest,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      context.rsi(12),
                      context.rsi(10),
                      context.rsi(12),
                      context.rsi(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (overallWorkInstructionHasBody(widget.blocks))
                          WorkerAnnouncementBlocksDisplay(
                            blocks: widget.blocks,
                            shrinkWrap: true,
                            processSectionKeys: {
                              for (final s in sections) s.name: _keyFor(s.name),
                            },
                          )
                        else
                          Padding(
                            padding: EdgeInsets.only(top: context.rsi(8)),
                            child: Text(
                              '등록된 전체 작업내용이 없습니다.',
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkInstructionProcessChipBar extends StatelessWidget {
  const WorkInstructionProcessChipBar({
    super.key,
    required this.sections,
    required this.onSelect,
  });

  final List<WorkInstructionProcessSectionData> sections;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        height: context.rs(44),
        child: ListView.separated(
          padding: EdgeInsets.symmetric(
            horizontal: context.rsi(4),
            vertical: context.rsi(6),
          ),
          scrollDirection: Axis.horizontal,
          itemCount: sections.length,
          separatorBuilder: (context, index) => SizedBox(width: context.rsi(6)),
          itemBuilder: (context, i) {
            final s = sections[i];
            final color = Color(ProcessSchedulePalette.argbAt(s.paletteIndex));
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
              label: Text(s.name),
              onPressed: () => onSelect(s.name),
            );
          },
        ),
      ),
    );
  }
}

bool overallWorkInstructionHasBody(List<WorkerAnnouncementBlock> blocks) {
  return !workInstructionBlocksLookEmpty(blocks);
}

class WorkInstructionModeOption {
  const WorkInstructionModeOption({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

/// 전체 / 내 지시(또는 사람 이름) 전환 칩. 본문은 부모에서 갈아끼운다.
class WorkInstructionModeChipBar extends StatelessWidget {
  const WorkInstructionModeChipBar({
    super.key,
    required this.overallSelected,
    required this.personalOptions,
    this.selectedPersonalId,
    required this.onSelectOverall,
    required this.onSelectPersonal,
    this.overallLabel = '전체 작업내용',
  });

  final bool overallSelected;
  final List<WorkInstructionModeOption> personalOptions;
  final String? selectedPersonalId;
  final VoidCallback onSelectOverall;
  final ValueChanged<String> onSelectPersonal;
  final String overallLabel;

  @override
  Widget build(BuildContext context) {
    if (personalOptions.isEmpty) return const SizedBox.shrink();
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        height: context.rs(44),
        child: ListView.separated(
          padding: EdgeInsets.symmetric(
            horizontal: context.rsi(4),
            vertical: context.rsi(6),
          ),
          scrollDirection: Axis.horizontal,
          itemCount: 1 + personalOptions.length,
          separatorBuilder: (context, index) => SizedBox(width: context.rsi(6)),
          itemBuilder: (context, i) {
            if (i == 0) {
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                selected: overallSelected,
                label: Text(overallLabel),
                onSelected: (selected) {
                  if (selected) onSelectOverall();
                },
              );
            }
            final opt = personalOptions[i - 1];
            return ChoiceChip(
              visualDensity: VisualDensity.compact,
              selected: !overallSelected && selectedPersonalId == opt.id,
              label: Text(opt.label),
              onSelected: (selected) {
                if (selected) onSelectPersonal(opt.id);
              },
            );
          },
        ),
      ),
    );
  }
}
