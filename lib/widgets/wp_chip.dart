import 'package:flutter/material.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

class WpChip extends StatelessWidget {
  const WpChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WpTokens.radiusPill),
        child: AnimatedContainer(
          duration: WpTokens.motionFast,
          curve: WpTokens.motionEase,
          constraints: const BoxConstraints(minHeight: WpTokens.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: WpTokens.space4),
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surfaceRaised,
            borderRadius: BorderRadius.circular(WpTokens.radiusPill),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
            ),
          ),
          // widthFactor keeps the chip as wide as its label inside a Wrap.
          child: Align(
            widthFactor: 1,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? colors.primaryForeground : colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
