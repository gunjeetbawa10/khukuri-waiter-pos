import 'package:flutter/material.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

class WpToggle extends StatelessWidget {
  const WpToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(WpTokens.radiusMd),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: WpTokens.minTapTarget),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
            ),
            AnimatedContainer(
              duration: WpTokens.motionFast,
              curve: WpTokens.motionEase,
              width: 52,
              height: 32,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value ? colors.primary : colors.surfaceOverlay,
                borderRadius: BorderRadius.circular(WpTokens.radiusPill),
                border: Border.all(
                  color: value ? colors.primary : colors.border,
                ),
              ),
              child: AnimatedAlign(
                duration: WpTokens.motionFast,
                curve: WpTokens.motionEase,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: value ? colors.primaryForeground : colors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
