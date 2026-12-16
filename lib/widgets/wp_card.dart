import 'package:flutter/material.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

class WpCard extends StatelessWidget {
  const WpCard({
    super.key,
    required this.child,
    this.accented = false,
    this.padding = const EdgeInsets.all(WpTokens.space4),
    this.onTap,
  });

  final Widget child;
  final bool accented;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(WpTokens.radiusLg),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.surfaceTheme == SurfaceTheme.venue
                ? Colors.black.withValues(alpha: 0.35)
                : const Color(0xFF1A160F).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WpTokens.radiusLg),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: accented
              ? BoxDecoration(
                  border: Border(
                    left: BorderSide(color: colors.primary, width: 3),
                  ),
                )
              : null,
          child: child,
        ),
      ),
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WpTokens.radiusLg),
        child: body,
      ),
    );
  }
}
