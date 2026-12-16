import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waiter_pos/data/app_config.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/venue_table.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_badge.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_card.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

int waitingCount(Order order) => order.lines.fold(
  0,
  (sum, line) =>
      sum +
      (line.sentQuantity > line.pickedQuantity
          ? line.sentQuantity - line.pickedQuantity
          : 0),
);

String lineLabel(OrderLine line) {
  final serving = line.serving;
  if (serving == null || serving.isEmpty || line.name.contains(serving)) {
    return line.name;
  }
  return '${line.name} · $serving';
}

class PrepareScreen extends ConsumerWidget {
  const PrepareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final venue = ref.watch(venueProvider);

    int sortOrder(Order order) =>
        venue.tableById(order.tableId)?.sortOrder ?? 1 << 30;
    final open = venue.orders.where((order) => order.isOpen).toList()
      ..sort((a, b) => sortOrder(a).compareTo(sortOrder(b)));
    final needsPrep = open.where((order) => waitingCount(order) > 0).toList();
    final ready = open
        .where(
          (order) =>
              waitingCount(order) == 0 &&
              order.lines.any((line) => line.sentQuantity > 0),
        )
        .toList();

    Widget ticket(Order order, {required bool waiting}) => _PrepTicket(
      order: order,
      tableLabel: venue.tableById(order.tableId)?.label ?? order.tableId,
      waiterName: venue.staffById(order.waiterId)?.name ?? 'Waiter',
      waiting: waiting,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        WpTokens.space4,
        WpTokens.space5,
        WpTokens.space4,
        WpTokens.space8,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'To prepare',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
            _LivePill(live: AppConfig.useSupabase),
          ],
        ),
        const SizedBox(height: WpTokens.space2),
        Text(
          'Drinks appear here the moment they are sent to the bar. Mark a round ready for pickup so the waiter can collect it. Anyone signed in can do this.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space5),
        _SectionTitle('Needs preparing · ${needsPrep.length}'),
        const SizedBox(height: WpTokens.space3),
        if (needsPrep.isEmpty)
          const WpCard(
            child: WpEmptyState(
              icon: Icons.local_bar_outlined,
              title: 'Nothing to prepare',
              body: 'When someone taps Send to bar, that round shows up here.',
            ),
          )
        else
          for (final order in needsPrep) ...[
            ticket(order, waiting: true),
            const SizedBox(height: WpTokens.space3),
          ],
        const SizedBox(height: WpTokens.space6),
        _SectionTitle('Ready for pickup · ${ready.length}'),
        const SizedBox(height: WpTokens.space1),
        Text(
          'Open tickets whose sent drinks are ready to collect. A later round comes back to the top when it is sent.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: WpTokens.space3),
        if (ready.isEmpty)
          Text(
            'None yet.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          )
        else
          for (final order in ready) ...[
            ticket(order, waiting: false),
            const SizedBox(height: WpTokens.space3),
          ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    final tint = live ? colors.success : colors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WpTokens.space3,
        vertical: WpTokens.space2,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(WpTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          ),
          const SizedBox(width: WpTokens.space2),
          Text(
            live ? 'Live' : 'This device',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: live ? colors.success : colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrepTicket extends ConsumerWidget {
  const _PrepTicket({
    required this.order,
    required this.tableLabel,
    required this.waiterName,
    required this.waiting,
  });

  final Order order;
  final String tableLabel;
  final String waiterName;
  final bool waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final toMake = waiting
        ? order.lines.where((line) => line.sentQuantity > line.pickedQuantity)
        : order.lines.where((line) => line.sentQuantity > 0);
    final alreadyReady = order.lines.where(
      (line) =>
          line.sentQuantity > 0 && line.pickedQuantity >= line.sentQuantity,
    );

    return WpCard(
      accented: waiting,
      padding: const EdgeInsets.all(WpTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tableTitle(tableLabel),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: WpTokens.space1),
                    Text(
                      waiterName,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              WpBadge(
                label: waiting
                    ? '${waitingCount(order)} to prepare'
                    : 'Ready for pickup',
                background: (waiting ? colors.warning : colors.success)
                    .withValues(alpha: 0.18),
                foreground: waiting ? colors.warning : colors.success,
              ),
            ],
          ),
          const SizedBox(height: WpTokens.space3),
          for (final line in toMake)
            Container(
              margin: const EdgeInsets.only(bottom: WpTokens.space2),
              padding: const EdgeInsets.symmetric(
                horizontal: WpTokens.space3,
                vertical: WpTokens.space2,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(WpTokens.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${waiting ? line.sentQuantity - line.pickedQuantity : line.sentQuantity} × ${lineLabel(line)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (line.note != null && line.note!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: WpTokens.space1),
                      child: Text(
                        line.note!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (waiting && alreadyReady.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: WpTokens.space2),
              child: Text(
                'Already ready: ${alreadyReady.map((line) => '${line.pickedQuantity} × ${lineLabel(line)}').join(', ')}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
            ),
          if (waiting) ...[
            const SizedBox(height: WpTokens.space1),
            WpButton(
              label: 'Ready for pickup',
              icon: Icons.check_circle_outline,
              expand: true,
              onPressed: () =>
                  ref.read(seedRepositoryProvider).markReady(order.tableId),
            ),
          ],
          const SizedBox(height: WpTokens.space2),
          WpButton(
            label: 'Open table',
            icon: Icons.table_restaurant_outlined,
            variant: WpButtonVariant.ghost,
            expand: true,
            onPressed: () => context.go('/tables/${order.tableId}'),
          ),
        ],
      ),
    );
  }
}
