import 'package:flutter/material.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';

enum WpButtonVariant { primary, secondary, ghost, danger }

class WpButton extends StatefulWidget {
  const WpButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = WpButtonVariant.primary,
    this.icon,
    this.disabledTooltip,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final WpButtonVariant variant;
  final IconData? icon;
  final String? disabledTooltip;
  final bool expand;

  @override
  State<WpButton> createState() => _WpButtonState();
}

class _WpButtonState extends State<WpButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final enabled = widget.onPressed != null;

    late final Color background;
    late final Color foreground;
    late final Border? border;

    switch (widget.variant) {
      case WpButtonVariant.primary:
        background = _pressed ? colors.primaryPressed : colors.primary;
        foreground = colors.primaryForeground;
        border = null;
      case WpButtonVariant.secondary:
        background = colors.surfaceRaised;
        foreground = colors.textPrimary;
        border = Border.all(
          color: _pressed ? colors.borderStrong : colors.border,
        );
      case WpButtonVariant.ghost:
        background = _pressed ? colors.surfaceOverlay : Colors.transparent;
        foreground = colors.textPrimary;
        border = null;
      case WpButtonVariant.danger:
        background = colors.danger;
        foreground = colors.textPrimary;
        border = null;
    }

    final child = AnimatedContainer(
      duration: WpTokens.motionFast,
      curve: WpTokens.motionEase,
      constraints: const BoxConstraints(minHeight: WpTokens.minTapTarget),
      padding: const EdgeInsets.symmetric(horizontal: WpTokens.space4),
      decoration: BoxDecoration(
        color: background.withValues(alpha: background.a * (enabled ? 1 : 0.4)),
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
        border: border,
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 18, color: foreground),
            const SizedBox(width: WpTokens.space2),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onPressed,
        onHighlightChanged: (value) => setState(() => _pressed = value),
        borderRadius: BorderRadius.circular(WpTokens.radiusMd),
        child: child,
      ),
    );

    final wrapped = widget.expand
        ? SizedBox(width: double.infinity, child: button)
        : button;

    if (!enabled && widget.disabledTooltip != null) {
      return Tooltip(message: widget.disabledTooltip!, child: wrapped);
    }
    return wrapped;
  }
}
