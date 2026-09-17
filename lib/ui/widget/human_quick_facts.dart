import 'package:flutter/material.dart';
import 'package:w0001/data/model/human_model.dart';
import 'package:w0001/util/funtions.dart';
import 'package:w0001/util/human_korean_age.dart';
import 'package:w0001/util/responsive_layout.dart';
import 'package:w0001/util/worker_skills_display.dart';

/// 인력 카드 상단에 바로 보이는 핵심 정보 한 줄 묶음.
class HumanQuickFacts extends StatelessWidget {
  const HumanQuickFacts({
    super.key,
    required this.human,
    this.compact = false,
  });

  final HumanModel human;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final siteRole = resolveHumanSiteRank(human) ?? '';
    final primarySkill = humanListPrimarySpecialtyLabel(human);
    final ageLabel = humanKoreanAgeLabel(human.hnumber);
    final labelStyle = tt.labelSmall?.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      height: 1.2,
      fontSize: compact ? context.rs(10) : null,
    );
    final valueStyle = tt.labelSmall?.copyWith(
      color: cs.onSurface,
      fontWeight: FontWeight.w600,
      height: 1.2,
      fontSize: compact ? context.rs(10) : null,
    );

    Widget row(String label, String value,
        {Color? valueColor, FontWeight? weight}) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: context.rsi(compact ? 1 : 2)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: context.rsi(compact ? 52 : 62),
              child: Text(label, style: labelStyle),
            ),
            Expanded(
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: valueStyle?.copyWith(
                  color: valueColor ?? cs.onSurface,
                  fontWeight: weight ?? FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row('일당', getPrice(price: human.hdailyWage)),
        row('현장역할', siteRole.isNotEmpty ? siteRole : '-'),
        row(
          '주특기',
          primarySkill != null && primarySkill.isNotEmpty ? primarySkill : '-',
          valueColor: primarySkill != null && primarySkill.isNotEmpty
              ? cs.primary
              : cs.onSurfaceVariant.withValues(alpha: 0.8),
          weight: primarySkill != null && primarySkill.isNotEmpty
              ? FontWeight.w700
              : FontWeight.w500,
        ),
        row('만나이', ageLabel),
      ],
    );
  }
}
