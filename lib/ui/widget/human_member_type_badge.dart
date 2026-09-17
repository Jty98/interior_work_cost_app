import 'package:flutter/material.dart';
import 'package:w0001/util/responsive_layout.dart';

/// 앱 회원 / 비회원 구분 배지.
class HumanMemberTypeBadge extends StatelessWidget {
  const HumanMemberTypeBadge({
    super.key,
    required this.isMember,
    this.compact = false,
  });

  final bool isMember;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final bg = isMember
        ? cs.primaryContainer.withValues(alpha: 0.65)
        : cs.tertiaryContainer.withValues(alpha: 0.7);
    final fg = isMember ? cs.onPrimaryContainer : cs.onTertiaryContainer;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rsi(compact ? 6 : 8),
        vertical: context.rsi(compact ? 2 : 4),
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isMember ? '회원' : '비회원',
        style: tt.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: fg,
          height: 1.0,
          fontSize: compact ? context.rs(10) : null,
        ),
      ),
    );
  }
}

/// 이름 옆에 회원/비회원 배지를 붙인다. [isMember]가 null이면 배지 없이 이름만.
class HumanNamedMemberLabel extends StatelessWidget {
  const HumanNamedMemberLabel({
    super.key,
    required this.name,
    this.isMember,
    this.nameStyle,
    this.maxLines = 1,
  });

  final String name;
  final bool? isMember;
  final TextStyle? nameStyle;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            name,
            style: nameStyle,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (isMember != null) ...[
          SizedBox(width: context.rsi(6)),
          HumanMemberTypeBadge(isMember: isMember!, compact: true),
        ],
      ],
    );
  }
}
