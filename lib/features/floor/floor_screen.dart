import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/features/floor/guest_count_dialog.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/models/venue_table.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_badge.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_chip.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

enum FloorFilter { all, mine, empty, attention }

class FloorScreen extends ConsumerStatefulWidget {
  const FloorScreen({super.key});

  @override
  ConsumerState<FloorScreen> createState() => _FloorScreenState();
}

class _FloorScreenState extends ConsumerState<FloorScreen> {
  FloorFilter _filter = FloorFilter.all;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final venue = ref.watch(venueProvider);
    final session = ref.watch(sessionProvider);
    final waiterId = session?.id;

    final tables = venue.tables.where((table) {
      if (table.isTakeaway) return false;
      switch (_filter) {
        case FloorFilter.all:
          return true;
        case FloorFilter.mine:
          return table.waiterId == waiterId;
        case FloorFilter.empty:
          return table.status == TableStatus.empty;
        case FloorFilter.attention:
          return table.status == TableStatus.billRequested ||
              table.status == TableStatus.needsCleaning;
      }
    }).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            WpTokens.space4,
            WpTokens.space5,
            WpTokens.space4,
            WpTokens.space3,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Floor',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: WpTokens.space2),
                Text(
                  session == null
                      ? 'Select a table to open a ticket.'
                      : 'Signed in as ${session.name}. Open a table, then add what they are ordering.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: WpTokens.space4),
                Wrap(
                  spacing: WpTokens.space2,
                  runSpacing: WpTokens.space2,
                  children: [
                    WpChip(
                      label: 'All',
                      selected: _filter == FloorFilter.all,
                      onTap: () => setState(() => _filter = FloorFilter.all),
                    ),
                    WpChip(
                      label: 'Mine',
                      selected: _filter == FloorFilter.mine,
                      onTap: () => setState(() => _filter = FloorFilter.mine),
                    ),
                    WpChip(
                      label: 'Empty',
                      selected: _filter == FloorFilter.empty,
                      onTap: () => setState(() => _filter = FloorFilter.empty),
                    ),
                    WpChip(
                      label: 'Needs you',
                      selected: _filter == FloorFilter.attention,
                      onTap: () =>
                          setState(() => _filter = FloorFilter.attention),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (tables.isEmpty)
          const SliverToBoxAdapter(
            child: WpEmptyState(
              icon: Icons.table_restaurant_outlined,
              title: 'No tables in this filter',
              body: 'Switch to All to see the whole floor.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              WpTokens.space4,
              WpTokens.space2,
              WpTokens.space4,
              WpTokens.space8,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 280,
                mainAxisSpacing: WpTokens.space3,
                crossAxisSpacing: WpTokens.space3,
                mainAxisExtent: 168,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final table = tables[index];
                return _TableTile(
                  table: table,
                  waiterName: venue.staffById(table.waiterId)?.name,
                  currentWaiterId: waiterId,
                  itemCount: venue.openOrderFor(table.id)?.itemCount ?? 0,
                  totalPence: venue.openOrderFor(table.id)?.totalPence ?? 0,
                  onTap: () async {
                    final repo = ref.read(seedRepositoryProvider);
                    if (table.guestCount == null && waiterId != null) {
                      final count = await showGuestCountDialog(
                        context,
                        tableLabel: table.label,
                      );
                      if (!context.mounted || count == null) return;
                      if (table.status == TableStatus.empty ||
                          table.status == TableStatus.needsCleaning) {
                        repo.claimTable(
                          tableId: table.id,
                          waiterId: waiterId,
                          guestCount: count,
                        );
                      } else {
                        repo.setPartySize(tableId: table.id, guestCount: count);
                      }
                    } else if ((table.status == TableStatus.empty ||
                            table.status == TableStatus.needsCleaning) &&
                        waiterId != null) {
                      repo.claimTable(tableId: table.id, waiterId: waiterId);
                    }
                    if (!context.mounted) return;
                    context.go('/tables/${table.id}');
                  },
                );
              }, childCount: tables.length),
            ),
          ),
      ],
    );
  }
}

class _TableTile extends StatelessWidget {
  const _TableTile({
    required this.table,
    required this.waiterName,
    required this.currentWaiterId,
    required this.itemCount,
    required this.totalPence,
    required this.onTap,
  });

  final VenueTable table;
  final String? waiterName;
  final String? currentWaiterId;
  final int itemCount;
  final int totalPence;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final surface = WpColors.of(context).surfaceTheme;
    final covering =
        table.waiterId != null &&
        currentWaiterId != null &&
        table.waiterId != currentWaiterId;

    final guests = table.guestCount;
    final guestLabel = guests == null
        ? null
        : (guests == 1 ? '$guests guest' : '$guests guests');
    final subtitle = switch (table.status) {
      TableStatus.empty => '${table.seats} seats · Tap to seat',
      TableStatus.needsCleaning => '${table.seats} seats · Needs a wipe',
      _ => [
        '${table.seats} seats',
        if (guestLabel != null) guestLabel,
        if (waiterName != null) waiterName,
      ].join(' · '),
    };

    return WpCard(
      accented: table.status != TableStatus.empty,
      padding: const EdgeInsets.all(WpTokens.space3),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Table ${table.label}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: WpTokens.space2),
          WpBadge.table(table.status, surface),
          const SizedBox(height: WpTokens.space2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          const Spacer(),
          Text(
            covering
                ? 'Covering'
                : itemCount > 0
                ? '$itemCount ${itemCount == 1 ? 'item' : 'items'} · ${formatPence(totalPence)}'
                : table.status == TableStatus.empty
                ? 'Available'
                : 'No items yet',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: covering ? colors.primary : colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
