import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/providers.dart';
import 'package:waiter_pos/data/seed_repository.dart';
import 'package:waiter_pos/data/split_payments.dart';
import 'package:waiter_pos/features/menu/edit_drink_dialog.dart';
import 'package:waiter_pos/features/table/cash_dialog.dart';
import 'package:waiter_pos/features/table/pay_dialog.dart';
import 'package:waiter_pos/features/table/split_dialog.dart';
import 'package:waiter_pos/printing/epson_printer.dart';
import 'package:waiter_pos/printing/print_claim.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/surface_theme.dart';
import 'package:waiter_pos/theme/tokens.dart';
import 'package:waiter_pos/theme/waiter_theme.dart';
import 'package:waiter_pos/widgets/wp_badge.dart';
import 'package:waiter_pos/widgets/wp_button.dart';
import 'package:waiter_pos/widgets/wp_empty_state.dart';

class TicketPane extends ConsumerWidget {
  const TicketPane({super.key, required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = WpColors.of(context);
    final table = ref.watch(
      seedRepositoryProvider.select((repo) => repo.snapshot.tableById(tableId)),
    );
    final order = ref.watch(
      seedRepositoryProvider.select(
        (repo) => repo.snapshot.openOrderFor(tableId),
      ),
    );
    final repo = ref.read(seedRepositoryProvider);
    final surface = ref.watch(surfaceThemeProvider);

    if (table == null) {
      return const WpEmptyState(
        icon: Icons.table_restaurant_outlined,
        title: 'Table missing',
        body: 'This table is not on the floor plan.',
      );
    }

    final lines = order?.lines ?? const <OrderLine>[];
    final canEdit = order != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        // On short phone screens the stacked buttons do not fit, so the whole
        // ticket scrolls instead of only the drinks.
        final compact = constraints.maxHeight < 680;
        final children = _children(
          context,
          ref,
          colors: colors,
          order: order,
          lines: lines,
          canEdit: canEdit,
          repo: repo,
          surface: surface,
          compact: compact,
        );
        if (compact) return ListView(children: children);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }

  List<Widget> _children(
    BuildContext context,
    WidgetRef ref, {
    required WpColors colors,
    required Order? order,
    required List<OrderLine> lines,
    required bool canEdit,
    required SeedRepository repo,
    required SurfaceTheme surface,
    required bool compact,
  }) {
    final drinks = lines.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: WpTokens.space3),
            child: Text(
              'Nothing added yet. Tap a drink and it shows up here.',
              key: const ValueKey('basket-empty'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            ),
          )
        : ListView.separated(
            shrinkWrap: compact,
            physics: compact ? const NeverScrollableScrollPhysics() : null,
            itemCount: lines.length,
            separatorBuilder: (_, __) => Divider(color: colors.border),
            itemBuilder: (context, index) {
              final line = lines[index];
              return _TicketLine(
                line: line,
                canEdit: canEdit,
                onMinus: () => repo.setLineQuantity(
                  orderId: order!.id,
                  lineId: line.id,
                  quantity: line.quantity - 1,
                ),
                onPlus: () => repo.setLineQuantity(
                  orderId: order!.id,
                  lineId: line.id,
                  quantity: line.quantity + 1,
                ),
                onEdit: () async {
                  final edit = await showEditDrinkDialog(
                    context,
                    title: 'Edit on this ticket',
                    name: line.name,
                    prices: [
                      (label: 'Price each (£)', pence: line.unitPricePence),
                    ],
                  );
                  if (edit == null) return;
                  repo.editLine(
                    orderId: order!.id,
                    lineId: line.id,
                    name: edit.name,
                    unitPricePence: edit.prices.first,
                  );
                },
              );
            },
          );

    return [
      Text(
        'Basket',
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: WpTokens.space1),
      Text(
        'What is on this table right now.',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
      ),
      _PartyLine(tableId: tableId, order: order),
      _TicketFreshness(tableId: tableId),
      const SizedBox(height: WpTokens.space2),
      Divider(height: 1, color: colors.border),
      const SizedBox(height: WpTokens.space2),
      if (compact) drinks else Expanded(child: drinks),
      Divider(height: 1, color: colors.border),
      const SizedBox(height: WpTokens.space3),
      Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: order == null
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: WpBadge.order(order.status, surface),
                    ),
            ),
          ),
          const SizedBox(width: WpTokens.space2),
          Text(
            formatPence(order?.totalPence ?? 0),
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const SizedBox(height: WpTokens.space3),
      _TicketActions(tableId: tableId),
    ];
  }
}

class _PartyLine extends ConsumerWidget {
  const _PartyLine({required this.tableId, required this.order});

  final String tableId;
  final Order? order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(
      seedRepositoryProvider.select((repo) => repo.snapshot.tableById(tableId)),
    );
    final guests = order?.guestCount ?? table?.guestCount;
    final receiptId = order?.receiptId;
    if (guests == null && (receiptId == null || receiptId.isEmpty)) {
      return const SizedBox.shrink();
    }
    final colors = WpColors.of(context);
    final guestLabel = guests == null
        ? null
        : (guests == 1 ? '$guests guest' : '$guests guests');
    return Padding(
      padding: const EdgeInsets.only(top: WpTokens.space2),
      child: Text(
        [
          if (guestLabel != null) guestLabel,
          if (receiptId != null && receiptId.isNotEmpty) receiptId,
        ].join(' · '),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TicketFreshness extends ConsumerStatefulWidget {
  const _TicketFreshness({required this.tableId});

  final String tableId;

  @override
  ConsumerState<_TicketFreshness> createState() => _TicketFreshnessState();
}

class _TicketFreshnessState extends ConsumerState<_TicketFreshness> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final count = seedRepositoryProvider.select(
      (repo) => repo.snapshot.openOrderFor(widget.tableId)?.itemCount ?? 0,
    );
    ref.listen<int>(count, (previous, next) {
      if (previous == null || previous == next) return;
      setState(() {
        _status = next > previous
            ? 'Added to the ticket · $next'
            : 'Ticket updated · $next';
      });
    });
    final status = _status;
    if (status == null) return const SizedBox.shrink();
    final colors = WpColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: WpTokens.space2),
      child: Text(
        status,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TicketLine extends StatelessWidget {
  const _TicketLine({
    required this.line,
    required this.canEdit,
    required this.onMinus,
    required this.onPlus,
    required this.onEdit,
  });

  final OrderLine line;
  final bool canEdit;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: WpTokens.space2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  line.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                formatPence(line.lineTotalPence),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (line.note != null && line.note!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              line.note!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
          if (_roundLabel(line) != null) ...[
            const SizedBox(height: 2),
            Text(
              _roundLabel(line)!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: line.unsentQuantity > 0
                    ? colors.primary
                    : colors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: WpTokens.space2),
          Row(
            children: [
              _QtyButton(
                icon: Icons.remove,
                onPressed: canEdit ? onMinus : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WpTokens.space3,
                ),
                child: Text(
                  '${line.quantity}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _QtyButton(icon: Icons.add, onPressed: canEdit ? onPlus : null),
              const SizedBox(width: WpTokens.space3),
              Expanded(
                child: Text(
                  '${formatPence(line.unitPricePence)} each',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: canEdit ? onEdit : null,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String? _roundLabel(OrderLine line) {
  if (line.sentQuantity <= 0) return null;
  if (line.unsentQuantity <= 0 && line.pickedQuantity >= line.sentQuantity) {
    return 'Ready for pickup';
  }
  if (line.unsentQuantity <= 0) return 'Sent';
  final sent = line.sentQuantity == 1 ? '1 sent' : '${line.sentQuantity} sent';
  final fresh = line.unsentQuantity == 1
      ? '1 new'
      : '${line.unsentQuantity} new';
  return '$sent · $fresh';
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = WpColors.of(context);
    return Material(
      color: colors.surfaceOverlay,
      borderRadius: BorderRadius.circular(WpTokens.radiusSm),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(WpTokens.radiusSm),
        child: SizedBox(
          width: WpTokens.minTapTarget,
          height: WpTokens.minTapTarget,
          child: Icon(icon, size: 18, color: colors.textPrimary),
        ),
      ),
    );
  }
}

class _TicketActions extends ConsumerStatefulWidget {
  const _TicketActions({required this.tableId});

  final String tableId;

  @override
  ConsumerState<_TicketActions> createState() => _TicketActionsState();
}

class _TicketActionsState extends ConsumerState<_TicketActions> {
  bool _printing = false;

  /// Prints on this iPad only when no other device has already claimed the copy.
  Future<EpsonPrintResult?> _printOnce({
    required Order order,
    required String kind,
    required String key,
    required String printedBy,
    required Future<EpsonPrintResult> Function() send,
    bool force = false,
  }) async {
    final claim = await claimSlip(
      orderId: order.id,
      kind: kind,
      key: key,
      printedBy: printedBy,
      force: force,
    );
    if (claim == false) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Already sent to the printer.')),
        );
      }
      return null;
    }
    final printed = await send();
    if (claim == true && !printed.ok) {
      await releaseSlip(orderId: order.id, kind: kind, key: key);
    }
    return printed;
  }

  Future<void> _choosePayment(int totalPence) async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      await _choosePaymentBody(totalPence);
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _choosePaymentBody(int totalPence) async {
    final choice = await showPaymentChoice(context, totalPence: totalPence);
    if (!mounted || choice == null) return;
    final tip = choice.tipPence;
    final due = totalPence + tip;
    if (choice.method == PaymentMethod.card) {
      await _takePayment(tipPence: tip);
      return;
    }
    if (choice.method == PaymentMethod.mixed) {
      await _takeSplitPayment(due, tipPence: tip);
      return;
    }
    final received = await showCashDialog(context, totalPence: due);
    if (!mounted || received == null) return;
    final repo = ref.read(seedRepositoryProvider);
    final table = repo.snapshot.tableById(widget.tableId);
    final printedBy = ref.read(sessionProvider)?.name ?? 'Waiter';
    final order = repo.markPaid(
      widget.tableId,
      method: PaymentMethod.cash,
      cashReceivedPence: received,
      tipPence: tip,
      printedBy: printedBy,
    );
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Paid in cash. Change to give: ${formatPence(received - due)}',
        ),
      ),
    );
    if (table == null || order == null) return;
    final printed = await _printOnce(
      order: order,
      kind: 'receipt',
      key: 'paid',
      printedBy: printedBy,
      send: () => EpsonPrinter.printPaidReceipt(
        tableLabel: table.label,
        lines: order.lines,
        totalPence: order.totalPence,
        method: PaymentMethod.cash,
        cashReceivedPence: received,
        tipPence: tip,
        orderId: order.id,
        guestCount: order.guestCount ?? table.guestCount,
        receiptId: order.receiptId,
        printedBy: printedBy,
      ),
    );
    if (!mounted || printed == null || printed.ok) return;
    messenger.showSnackBar(SnackBar(content: Text(printed.message)));
  }

  /// Part cash, part card on one bill, for example £3 cash and £3.50 card.
  Future<void> _takeSplitPayment(int totalPence, {int tipPence = 0}) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await splitPaymentsReady()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Cash + card is not switched on yet. Run supabase/mixed-payments.sql in the Supabase SQL editor, then try again.',
          ),
        ),
      );
      return;
    }
    if (!mounted) return;
    final split = await showSplitDialog(context, totalPence: totalPence);
    if (!mounted || split == null) return;
    final repo = ref.read(seedRepositoryProvider);
    final table = repo.snapshot.tableById(widget.tableId);
    final printedBy = ref.read(sessionProvider)?.name ?? 'Waiter';
    final order = repo.markPaid(
      widget.tableId,
      method: PaymentMethod.mixed,
      cashReceivedPence: split.cashPence,
      cardPence: split.cardPence,
      tipPence: tipPence,
      printedBy: printedBy,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Paid ${formatPence(split.cashPence)} cash + ${formatPence(split.cardPence)} card.',
        ),
      ),
    );
    if (table == null || order == null) return;
    final printed = await _printOnce(
      order: order,
      kind: 'receipt',
      key: 'paid',
      printedBy: printedBy,
      send: () => EpsonPrinter.printPaidReceipt(
        tableLabel: table.label,
        lines: order.lines,
        totalPence: order.totalPence,
        method: PaymentMethod.mixed,
        cashReceivedPence: split.cashPence,
        cardPence: split.cardPence,
        tipPence: tipPence,
        orderId: order.id,
        guestCount: order.guestCount ?? table.guestCount,
        receiptId: order.receiptId,
        printedBy: printedBy,
      ),
    );
    if (!mounted || printed == null || printed.ok) return;
    messenger.showSnackBar(SnackBar(content: Text(printed.message)));
  }

  Future<void> _prepareBill() async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      final repo = ref.read(seedRepositoryProvider);
      final table = repo.snapshot.tableById(widget.tableId);
      final printedBy = ref.read(sessionProvider)?.name ?? 'Waiter';
      final current = repo.snapshot.openOrderFor(widget.tableId);
      // Pressing it again on a prepared bill is a deliberate reprint.
      final again = current?.status == OrderStatus.billRequested;
      final order = again
          ? current
          : repo.requestBill(widget.tableId, printedBy: printedBy);
      if (table == null || order == null || !mounted) return;
      final printed = await _printOnce(
        order: order,
        kind: 'bill',
        key: '${order.itemCount}:${order.totalPence}',
        printedBy: printedBy,
        force: again,
        send: () => EpsonPrinter.printBill(
          tableLabel: table.label,
          lines: order.lines,
          totalPence: order.totalPence,
          orderId: order.id,
          guestCount: order.guestCount ?? table.guestCount,
          receiptId: order.receiptId,
          printedBy: printedBy,
        ),
      );
      if (!mounted || printed == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            printed.ok
                ? '${again ? 'Bill printed again' : 'Bill printed'} · ${formatPence(order.totalPence)}'
                : printed.message,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  /// Staff type the amount into the SumUp machine themselves, then confirm here.
  Future<void> _takePayment({int tipPence = 0}) async {
    final repo = ref.read(seedRepositoryProvider);
    final table = repo.snapshot.tableById(widget.tableId);
    final order = repo.snapshot.openOrderFor(widget.tableId);
    if (table == null || order == null) return;
    final due = order.totalPence + tipPence;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Card · ${formatPence(due)}'),
        content: Text(
          'Type ${formatPence(due)} into the SumUp machine and take the card. '
          '${tipPence > 0 ? 'That includes the ${formatPence(tipPence)} tip. ' : ''}'
          'Tap Card approved once the machine says it went through.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not paid yet'),
          ),
          FilledButton(
            key: const ValueKey('card-approved'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Card approved'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    final printedBy = ref.read(sessionProvider)?.name ?? 'Waiter';
    final paid = repo.markPaid(
      widget.tableId,
      method: PaymentMethod.card,
      tipPence: tipPence,
      printedBy: printedBy,
    );
    if (paid == null) return;
    final printed = await _printOnce(
      order: paid,
      kind: 'receipt',
      key: 'paid',
      printedBy: printedBy,
      send: () => EpsonPrinter.printPaidReceipt(
        tableLabel: table.label,
        lines: paid.lines,
        totalPence: paid.totalPence,
        method: PaymentMethod.card,
        tipPence: tipPence,
        orderId: paid.id,
        guestCount: paid.guestCount ?? table.guestCount,
        receiptId: paid.receiptId,
        printedBy: printedBy,
      ),
    );
    if (!mounted || printed == null || printed.ok) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(printed.message)));
  }

  @override
  Widget build(BuildContext context) {
    final table = ref.watch(
      seedRepositoryProvider.select(
        (repo) => repo.snapshot.tableById(widget.tableId),
      ),
    );
    final order = ref.watch(
      seedRepositoryProvider.select(
        (repo) => repo.snapshot.openOrderFor(widget.tableId),
      ),
    );
    final repo = ref.read(seedRepositoryProvider);

    if (table == null) return const SizedBox.shrink();

    if (table.status == TableStatus.needsCleaning &&
        (order == null || order.lines.isEmpty)) {
      return WpButton(
        label: 'Mark clean',
        icon: Icons.cleaning_services_outlined,
        expand: true,
        onPressed: () => repo.markClean(widget.tableId),
      );
    }

    final hasItems = order != null && order.lines.isNotEmpty;
    final pending = order?.status == OrderStatus.pending;
    final sent = order?.status == OrderStatus.sentToBar;
    final billed = order?.status == OrderStatus.billRequested;
    final hasUnsent = order?.hasUnsent ?? false;
    final hasSentRound =
        order != null && order.lines.any((line) => line.sentQuantity > 0);
    final readyToMark =
        order != null &&
        order.lines.any((line) => line.sentQuantity > line.pickedQuantity);

    final send = WpButton(
      label: hasSentRound && hasUnsent ? 'Send new round' : 'Send to bar',
      icon: Icons.send_outlined,
      expand: true,
      onPressed: hasItems && hasUnsent
          ? () => repo.sendToBar(widget.tableId)
          : null,
      disabledTooltip: hasItems
          ? 'Already with the bar. Add the next round, then send it.'
          : 'Add an item first.',
    );
    final ready = WpButton(
      label: 'Ready for pickup',
      icon: Icons.check_circle_outline,
      variant: WpButtonVariant.secondary,
      expand: true,
      onPressed: readyToMark ? () => repo.markReady(widget.tableId) : null,
      disabledTooltip: hasSentRound
          ? 'These drinks are already ready for pickup.'
          : 'Send the round to the bar first.',
    );
    final bill = WpButton(
      key: const ValueKey('prepare-bill'),
      label: billed ? 'Print bill again' : 'Prepare bill',
      icon: Icons.receipt_long_outlined,
      variant: WpButtonVariant.secondary,
      expand: true,
      onPressed: hasItems && (pending || sent || billed) && !_printing
          ? _prepareBill
          : null,
      disabledTooltip: 'Send or add items first.',
    );
    final pay = WpButton(
      key: const ValueKey('take-payment'),
      label: _printing ? 'Printing' : 'Take payment',
      icon: Icons.payments_outlined,
      variant: billed ? WpButtonVariant.primary : WpButtonVariant.secondary,
      expand: true,
      onPressed: hasItems && !_printing
          ? () => _choosePayment(order.totalPence)
          : null,
      disabledTooltip: 'Add a drink before taking payment.',
    );
    final delete = WpButton(
      key: const ValueKey('clear-order'),
      label: 'Clear order',
      icon: Icons.delete_outline,
      variant: WpButtonVariant.ghost,
      expand: true,
      onPressed: hasItems && !_printing
          ? () async {
              final remove = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete this order?'),
                  content: const Text(
                    'The table goes back to empty. This cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep it'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete order'),
                    ),
                  ],
                ),
              );
              if (remove == true) repo.deleteOrder(widget.tableId);
            }
          : null,
      disabledTooltip: 'There is no order on this table.',
    );
    final release = !hasItems && table.status == TableStatus.occupied
        ? WpButton(
            label: 'Release table',
            variant: WpButtonVariant.ghost,
            expand: true,
            onPressed: () => repo.releaseTable(widget.tableId),
          )
        : null;
    const gap = SizedBox(height: WpTokens.space2);
    // Stacked full width, in the same order as the dashboard's basket.
    final buttons = [
      send,
      ready,
      bill,
      pay,
      if (hasItems) delete,
      if (release != null) release,
    ];
    return Column(
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) gap,
          buttons[i],
        ],
      ],
    );
  }
}
