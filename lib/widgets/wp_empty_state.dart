import 'package:flutter/material.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';

class WpEmptyState extends StatelessWidget {
  const WpEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: WpTokens.space5,
        vertical: WpTokens.space6,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colors.surfaceOverlay,
              borderRadius: BorderRadius.circular(WpTokens.radiusLg),
            ),
            child: Icon(icon, color: colors.primary),
          ),
          const SizedBox(height: WpTokens.space4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space2),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: WpTokens.space4),
            WpButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
