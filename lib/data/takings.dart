import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/status.dart';

enum TakingsPeriod { today, week, month }

/// Cash and card totals for paid bills, for the end-of-day tally.
class Takings {
  const Takings({
    required this.period,
    required this.label,
    required this.bills,
    required this.cashPence,
    required this.cardPence,
    required this.cashBills,
    required this.cardBills,
    required this.splitBills,
    this.cashTipsPence = 0,
    this.cardTipsPence = 0,
  });

  final TakingsPeriod period;
  final String label;
  final int bills;

  /// Drinks sold, by how they were paid. Tips are not included.
  final int cashPence;
  final int cardPence;
  final int cashBills;
  final int cardBills;
  final int splitBills;

  /// Tips left in cash, and tips charged on the SumUp machine.
  final int cashTipsPence;
  final int cardTipsPence;

  /// Drinks sales only.
  int get totalPence => cashPence + cardPence;
  int get tipsPence => cashTipsPence + cardTipsPence;
  int get cashInTillPence => cashPence + cashTipsPence;
  int get cardOnSumUpPence => cardPence + cardTipsPence;
  int get takenPence => totalPence + tipsPence;
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _day(DateTime day) => '${day.day} ${_months[day.month - 1]} ${day.year}';

/// Start (inclusive) and end (exclusive) of the period, in this device's time.
({DateTime from, DateTime to, String label}) takingsRange(
  TakingsPeriod period,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  switch (period) {
    case TakingsPeriod.today:
      return (
        from: today,
        to: today.add(const Duration(days: 1)),
        label: 'Today · ${_day(today)}',
      );
    case TakingsPeriod.week:
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      return (
        from: monday,
        to: monday.add(const Duration(days: 7)),
        label: 'Week · ${_day(monday)} – ${_day(sunday)}',
      );
    case TakingsPeriod.month:
      final first = DateTime(today.year, today.month);
      return (
        from: first,
        to: DateTime(today.year, today.month + 1),
        label: '${_months[today.month - 1]} ${today.year}',
      );
  }
}

class _Tally {
  int bills = 0;
  int cashPence = 0;
  int cardPence = 0;
  int cashBills = 0;
  int cardBills = 0;
  int splitBills = 0;
  int cashTipsPence = 0;
  int cardTipsPence = 0;

  /// [total] is the drinks. On a split bill [cardPart] is everything charged
  /// to the card, so a split bill's tip counts as a card tip.
  void add({
    required String method,
    required int total,
    int? cardPart,
    int tip = 0,
  }) {
    bills += 1;
    if (method == 'mixed') {
      final charged = (cardPart ?? 0).clamp(0, total + tip);
      final card = (charged - tip).clamp(0, total);
      cardPence += card;
      cashPence += total - card;
      cardTipsPence += tip;
      splitBills += 1;
    } else if (method == 'card') {
      cardPence += total;
      cardTipsPence += tip;
      cardBills += 1;
    } else {
      cashPence += total;
      cashTipsPence += tip;
      cashBills += 1;
    }
  }

  Takings result(TakingsPeriod period, String label) => Takings(
    period: period,
    label: label,
    bills: bills,
    cashPence: cashPence,
    cardPence: cardPence,
    cashBills: cashBills,
    cardBills: cardBills,
    splitBills: splitBills,
    cashTipsPence: cashTipsPence,
    cardTipsPence: cardTipsPence,
  );
}

/// Paid bills opened in the period, every page of them.
Future<Takings> fetchTakings(
  SupabaseClient client,
  TakingsPeriod period, {
  DateTime? now,
}) async {
  final range = takingsRange(period, now ?? DateTime.now());
  const lines = 'order_lines(quantity, unit_price_pence)';
  final columnSets = [
    'payment_method, payment_reference, card_pence, tip_pence, $lines',
    'payment_method, payment_reference, card_pence, $lines',
    'payment_method, payment_reference, $lines',
    'payment_reference, $lines',
  ];
  final tally = _Tally();
  var columns = 0;
  const pageSize = 1000;
  for (var start = 0; ; start += pageSize) {
    List<Map<String, dynamic>> rows;
    while (true) {
      try {
        rows = await client
            .from('orders')
            .select(columnSets[columns])
            .eq('status', 'paid')
            .gte('created_at', range.from.toUtc().toIso8601String())
            .lt('created_at', range.to.toUtc().toIso8601String())
            .order('created_at')
            .range(start, start + pageSize - 1);
        break;
      } on PostgrestException catch (error) {
        // Older databases lack the tip, split-payment or payment-method columns.
        final missing =
            error.message.contains('tip_pence') ||
            error.message.contains('card_pence') ||
            error.message.contains('payment_method');
        if (!missing || columns == columnSets.length - 1) rethrow;
        columns += 1;
      }
    }
    for (final row in rows) {
      final orderLines = (row['order_lines'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      final total = orderLines.fold<int>(
        0,
        (sum, line) =>
            sum + (line['unit_price_pence'] as int) * (line['quantity'] as int),
      );
      final reference = (row['payment_reference'] as String?) ?? '';
      final method =
          row['payment_method'] as String? ??
          (reference.isNotEmpty ? 'card' : 'cash');
      tally.add(
        method: method,
        total: total,
        cardPart: row['card_pence'] as int?,
        tip: row['tip_pence'] as int? ?? 0,
      );
    }
    if (rows.length < pageSize) break;
  }
  return tally.result(period, range.label);
}

/// Demo mode keeps paid bills only in memory and has no timestamps.
Takings takingsFromOrders(List<Order> orders, TakingsPeriod period) {
  final tally = _Tally();
  for (final order in orders) {
    if (order.status != OrderStatus.paid) continue;
    tally.add(
      method: order.paymentMethod?.name ?? 'cash',
      total: order.totalPence,
      cardPart: order.cardPence,
      tip: order.tipPence,
    );
  }
  return tally.result(period, takingsRange(period, DateTime.now()).label);
}
