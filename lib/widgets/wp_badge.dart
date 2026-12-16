import 'package:flutter/material.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/status_colors.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

class WpBadge extends StatelessWidget {
  const WpBadge({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  factory WpBadge.table(TableStatus status, SurfaceTheme surface) {
    final style = tableStatusStyle(status, surface);
    return WpBadge(
      label: status.label,
      background: style.background,
      foreground: style.foreground,
    );
  }

  factory WpBadge.order(OrderStatus status, SurfaceTheme surface) {
    final style = orderStatusStyle(status, surface);
    return WpBadge(
      label: status.label,
      background: style.background,
      foreground: style.foreground,
    );
  }

  factory WpBadge.tag(BuildContext context, String label) {
    final colors = WpColors.of(context);
    return WpBadge(
      label: label,
      background: colors.surfaceOverlay,
      foreground: colors.textMuted,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WpTokens.radiusSm),
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          fontSize: 11,
        ),
      ),
    );
  }
}
