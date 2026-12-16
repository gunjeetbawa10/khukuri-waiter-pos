import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/takeaway.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

/// Takeaway orders: not sat at a table, and kept off the floor plan.
class TakeawayScreen extends ConsumerStatefulWidget {
  const TakeawayScreen({super.key});

  @override
  ConsumerState<TakeawayScreen> createState() => _TakeawayScreenState();
}

class _TakeawayScreenState extends ConsumerState<TakeawayScreen> {
  bool _opening = false;

  Future<void> _newTakeaway() async {
    setState(() => _opening = true);
    try {
      final id = await openTakeaway(ref.read(seedRepositoryProvider));
      if (!mounted) return;
      context.go('/tables/$id');
    } catch (error) {
      if (!mounted) return;
      final message = error is StateError ? error.message : '$error';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final text = Theme.of(context).textTheme;
    final venue = ref.watch(venueProvider);
    final tickets =
        venue.tables
            .where(
              (table) => table.isTakeaway && table.status != TableStatus.empty,
            )
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return ListView(
      padding: const EdgeInsets.all(WpTokens.space5),
      children: [
        Text(
          'Takeaway',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: WpTokens.space2),
        Text(
          'Orders to take away. They are not sat at a table and stay off the floor plan. Bills and receipts print as "Takeaway 1", "Takeaway 2"…',
          style: text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space4),
        WpButton(
          key: const ValueKey('new-takeaway'),
          label: _opening ? 'Opening…' : 'New takeaway',
          icon: Icons.shopping_bag_outlined,
          expand: true,
          onPressed: _opening ? null : _newTakeaway,
        ),
        const SizedBox(height: WpTokens.space5),
        if (tickets.isEmpty)
          const WpEmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'No takeaway orders',
            body: 'Tap New takeaway, then add the drinks.',
          )
        else
          for (final table in tickets) ...[
            Builder(
              builder: (context) {
                final order = venue.openOrderFor(table.id);
                final count = order?.itemCount ?? 0;
                final waiter = venue.staffById(table.waiterId)?.name;
                return WpCard(
                  child: InkWell(
                    onTap: () => context.go('/tables/${table.id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                table.title,
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                [
                                  '$count ${count == 1 ? 'drink' : 'drinks'}',
                                  if (waiter != null) waiter,
                                  if (table.status == TableStatus.billRequested)
                                    'bill ready',
                                ].join(' · '),
                                style: text.bodyMedium?.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatPence(order?.totalPence ?? 0),
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: WpTokens.space2),
                        Icon(Icons.chevron_right, color: colors.textMuted),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: WpTokens.space3),
          ],
      ],
    );
  }
}
