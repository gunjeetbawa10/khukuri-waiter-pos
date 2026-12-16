import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/features/table/menu_pane.dart';
import 'package:waiter_pos/features/table/picked_bar.dart';
import 'package:waiter_pos/features/table/ticket_pane.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/surface_theme.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_badge.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

class TableScreen extends ConsumerWidget {
  const TableScreen({super.key, required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final venue = ref.watch(venueProvider);
    final session = ref.watch(sessionProvider);
    final surface = ref.watch(surfaceThemeProvider);
    final table = venue.tableById(tableId);

    if (table == null) {
      return ListView(
        padding: const EdgeInsets.all(WpTokens.space5),
        children: [
          WpEmptyState(
            icon: Icons.table_restaurant_outlined,
            title: 'Table not found',
            body: 'It may have been removed from this demo seed.',
            actionLabel: 'Back to floor',
            onAction: () => context.go('/floor'),
          ),
        ],
      );
    }

    final waiter = venue.staffById(table.waiterId);
    final guests = venue.openOrderFor(tableId)?.guestCount ?? table.guestCount;
    final covering =
        waiter != null && session != null && waiter.id != session.id;
    const menuEnabled = true;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            WpTokens.space3,
            WpTokens.space3,
            WpTokens.space4,
            WpTokens.space3,
          ),
          child: Row(
            children: [
              const SizedBox(width: WpTokens.space1),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      table.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700, height: 1.1),
                    ),
                    const SizedBox(height: WpTokens.space1),
                    Text(
                      [
                        waiter == null
                            ? 'No waiter'
                            : covering
                            ? 'covering ${waiter.name}'
                            : waiter.name,
                        if (!table.isTakeaway)
                          '${table.seats} ${table.seats == 1 ? 'seat' : 'seats'}',
                        if (guests != null)
                          '$guests ${guests == 1 ? 'guest' : 'guests'}',
                      ].join(' · '),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              WpBadge.table(table.status, surface),
              const SizedBox(width: WpTokens.space2),
              OutlinedButton(
                key: const ValueKey('close-table'),
                onPressed: () =>
                    context.go(table.isTakeaway ? '/takeaway' : '/floor'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  side: BorderSide(color: colors.border),
                  foregroundColor: colors.textPrimary,
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
        if (covering && waiter != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              WpTokens.space4,
              0,
              WpTokens.space4,
              WpTokens.space3,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceOverlay,
                borderRadius: BorderRadius.circular(WpTokens.radiusMd),
                border: Border.all(color: colors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(WpTokens.space3),
                child: Text(
                  'This table is assigned to ${waiter.name}. You can still add items while covering.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ),
        Divider(height: 1, color: colors.border),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final split = constraints.maxWidth >= 760;
              if (split) {
                return Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(WpTokens.space4),
                        child: MenuPane(tableId: tableId, enabled: menuEnabled),
                      ),
                    ),
                    VerticalDivider(width: 1, color: colors.border),
                    SizedBox(
                      width: constraints.maxWidth >= 1000 ? 360 : 320,
                      child: ColoredBox(
                        color: colors.surfaceRaised,
                        child: Padding(
                          padding: const EdgeInsets.all(WpTokens.space4),
                          child: TicketPane(tableId: tableId),
                        ),
                      ),
                    ),
                  ],
                );
              }

              final picked = venue.openOrderFor(tableId)?.itemCount ?? 0;
              return DefaultTabController(
                length: 2,
                child: Builder(
                  builder: (context) {
                    final tabs = DefaultTabController.of(context);
                    return Column(
                      children: [
                        TabBar(
                          labelColor: colors.primary,
                          unselectedLabelColor: colors.textMuted,
                          indicatorColor: colors.primary,
                          tabs: [
                            const Tab(text: 'Menu'),
                            Tab(
                              text: picked == 0 ? 'Basket' : 'Basket ($picked)',
                            ),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(WpTokens.space4),
                                child: MenuPane(
                                  tableId: tableId,
                                  enabled: menuEnabled,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(WpTokens.space4),
                                child: TicketPane(tableId: tableId),
                              ),
                            ],
                          ),
                        ),
                        AnimatedBuilder(
                          animation: tabs,
                          builder: (context, _) => tabs.index == 0
                              ? PickedBar(
                                  tableId: tableId,
                                  onOpenTicket: () => tabs.animateTo(1),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
