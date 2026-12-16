import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';

/// What is already on this table's ticket, pinned under the menu on phones.
class PickedBar extends ConsumerWidget {
  const PickedBar({
    super.key,
    required this.tableId,
    required this.onOpenTicket,
  });

  final String tableId;
  final VoidCallback onOpenTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final order = ref.watch(
      seedRepositoryProvider.select(
        (repo) => repo.snapshot.openOrderFor(tableId),
      ),
    );
    final lines = order?.lines ?? const <OrderLine>[];
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      key: const ValueKey('picked-bar'),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            WpTokens.space4,
            WpTokens.space3,
            WpTokens.space4,
            WpTokens.space3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      lines.isEmpty
                          ? 'Picked so far: nothing yet'
                          : 'Picked so far · ${order!.itemCount} '
                                '${order.itemCount == 1 ? 'drink' : 'drinks'} · '
                                '${formatPence(order.totalPence)}',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  WpButton(
                    label: 'View basket',
                    icon: Icons.receipt_long_outlined,
                    variant: WpButtonVariant.secondary,
                    onPressed: onOpenTicket,
                  ),
                ],
              ),
              if (lines.isEmpty)
                Text(
                  'Tap a drink and it shows up here.',
                  style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                )
              else ...[
                const SizedBox(height: WpTokens.space2),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 96),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: WpTokens.space2,
                      runSpacing: WpTokens.space2,
                      children: [
                        for (final line in lines)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: line.unsentQuantity > 0
                                  ? colors.primary.withValues(alpha: 0.16)
                                  : colors.surfaceOverlay,
                              borderRadius: BorderRadius.circular(
                                WpTokens.radiusMd,
                              ),
                              border: Border.all(
                                color: line.unsentQuantity > 0
                                    ? colors.primary
                                    : colors.border,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: WpTokens.space3,
                                vertical: WpTokens.space1,
                              ),
                              child: Text(
                                '${line.quantity} × ${line.name}',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
