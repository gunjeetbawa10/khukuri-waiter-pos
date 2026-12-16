import 'package:waiter_pos/data/money.dart';
import 'package:waiter_pos/data/takings.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/venue_table.dart';

const receiptColumns = 42;

/// ESC/POS bytes for an 80mm thermal printer (Epson, NETUM and similar).
/// [bill] prints the unpaid bill instead of a paid receipt.
List<int> buildPaidReceipt({
  required String tableLabel,
  required List<OrderLine> lines,
  required int totalPence,
  String? paymentReference,
  PaymentMethod? method,
  int? cashReceivedPence,
  int? cardPence,
  int tipPence = 0,
  int? guestCount,
  String? receiptId,
  String? printedBy,
  bool bill = false,
  DateTime? paidAt,
}) {
  final when = paidAt ?? DateTime.now();
  final out = StringBuffer()
    ..writeln(_center('KHUKURI BAR'))
    ..writeln(_center(tableTitle(tableLabel)));
  if (guestCount != null && guestCount > 0) {
    out.writeln(_center(guestCount == 1 ? '1 guest' : '$guestCount guests'));
  }
  final receipt = receiptId?.trim();
  if (receipt != null && receipt.isNotEmpty) {
    out.writeln(_center('Receipt'));
    _writeFull(out, receipt);
  }
  out
    ..writeln(_center(_stamp(when)))
    ..writeln('');

  for (final line in lines) {
    final price = formatPence(line.lineTotalPence);
    if (line.quantity > 1) {
      // "Mango lassi" then "  3 x £6.50        £19.50", so the guest sees each price.
      out
        ..writeln(_clip(line.name))
        ..writeln(
          _pair(
            '  ${line.quantity} x ${formatPence(line.unitPricePence)}',
            price,
          ),
        );
    } else if (line.name.length + price.length + 1 <= receiptColumns) {
      out.writeln(_pair(line.name, price));
    } else {
      out
        ..writeln(_clip(line.name))
        ..writeln(_pair('', price));
    }
    final note = line.note?.trim();
    if (note != null && note.isNotEmpty) out.writeln(_clip('  $note'));
  }

  final tip = bill ? 0 : tipPence;
  final paidTotal = totalPence + tip;
  out.writeln('-' * receiptColumns);
  if (tip > 0) {
    out
      ..writeln(_pair('Subtotal', formatPence(totalPence)))
      ..writeln(_pair('Tip', formatPence(tip)));
  }
  out
    ..writeln(_pair('TOTAL', formatPence(paidTotal)))
    ..writeln('');
  final reference = paymentReference?.trim();
  if (bill) {
    out
      ..writeln(_center('BILL - NOT PAID YET'))
      ..writeln(_center('Cash, card, or both'));
  } else if (method == PaymentMethod.mixed) {
    final card = (cardPence ?? 0).clamp(0, paidTotal);
    final cash = paidTotal - card;
    out
      ..writeln(_center('PAID CASH AND CARD'))
      ..writeln('')
      ..writeln(_pair('Card', formatPence(card)))
      ..writeln(_pair('Cash', formatPence(cash)));
    final handed = cashReceivedPence;
    if (handed != null && handed > cash) {
      out
        ..writeln(_pair('Cash handed over', formatPence(handed)))
        ..writeln(_pair('Change', formatPence(handed - cash)));
    }
  } else if (method == PaymentMethod.cash) {
    out.writeln(_center('PAID IN CASH'));
    final handed = cashReceivedPence;
    if (handed != null && handed >= paidTotal) {
      out
        ..writeln('')
        ..writeln(_pair('Cash', formatPence(handed)))
        ..writeln(_pair('Change', formatPence(handed - paidTotal)));
    }
  } else {
    out.writeln(_center('PAID BY CARD'));
    if (reference != null && reference.isNotEmpty) {
      out.writeln(_center('SumUp $reference'));
    }
  }
  final who = printedBy?.trim();
  if (who != null && who.isNotEmpty) _writeFull(out, 'Served by $who');
  out
    ..writeln('')
    ..writeln(_center('Thank you'));

  return [
    0x1b, 0x40, // initialise
    0x1c, 0x2e, // leave Chinese mode, or the pound byte swallows the next digit
    0x1b, 0x74, 0x00, // PC437, the page these printers actually use
    0x1b, 0x52, 0x03, // UK set: '#' also prints as '£' on Epson
    0x1b, 0x61, 0x00, // left; headings are padded to the centre
    ..._encode(out.toString()),
    0x0a, 0x0a, 0x0a,
    0x1d, 0x56, 0x42, 0x03, // feed, then a partial cut
  ];
}

/// End-of-day (or week / month) tally: bills, cash, card and total.
List<int> buildTakingsSlip(Takings takings, {DateTime? printedAt}) {
  final out = StringBuffer()
    ..writeln(_center('KHUKURI BAR'))
    ..writeln(_center('TAKINGS'))
    ..writeln(_center(takings.label))
    ..writeln('')
    ..writeln(_pair('Bills paid', '${takings.bills}'))
    ..writeln('')
    ..writeln('SALES (drinks)')
    ..writeln(
      _pair('Cash (${takings.cashBills})', formatPence(takings.cashPence)),
    )
    ..writeln(
      _pair('Card (${takings.cardBills})', formatPence(takings.cardPence)),
    );
  if (takings.splitBills > 0) {
    out.writeln(_clip('  incl. ${takings.splitBills} split cash + card'));
  }
  out
    ..writeln(_pair('Sales total', formatPence(takings.totalPence)))
    ..writeln('')
    ..writeln('TIPS')
    ..writeln(_pair('Cash tips', formatPence(takings.cashTipsPence)))
    ..writeln(_pair('Card tips', formatPence(takings.cardTipsPence)))
    ..writeln(_pair('Tips total', formatPence(takings.tipsPence)))
    ..writeln('-' * receiptColumns)
    ..writeln(_pair('In the till (cash)', formatPence(takings.cashInTillPence)))
    ..writeln(_pair('On SumUp (card)', formatPence(takings.cardOnSumUpPence)))
    ..writeln(_pair('TOTAL TAKEN', formatPence(takings.takenPence)))
    ..writeln('')
    ..writeln(_center('Printed ${_stamp(printedAt ?? DateTime.now())}'))
    ..writeln('');
  return [
    0x1b, 0x40, // initialise
    0x1c, 0x2e, // leave Chinese mode
    0x1b, 0x74, 0x00, // PC437
    0x1b, 0x52, 0x03, // UK set
    0x1b, 0x61, 0x00,
    ..._encode(out.toString()),
    0x0a, 0x0a, 0x0a,
    0x1d, 0x56, 0x42, 0x03,
  ];
}

/// PC437 bytes: the pound sign is 0x9C and the middle dot 0xFA on that page.
List<int> _encode(String value) {
  return [
    for (final unit in value.runes)
      if (unit == 0xA3)
        0x9C
      else if (unit == 0xB7)
        0xFA
      else if (unit == 0x2018 || unit == 0x2019)
        0x27
      else if (unit == 0x2013 || unit == 0x2014)
        0x2D
      else if ((unit >= 32 && unit <= 126) || unit == 10)
        unit
      else
        0x3F,
  ];
}

String _stamp(DateTime time) {
  const months = [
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
  final local = time.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year}  $hour:$minute';
}

void _writeFull(StringBuffer out, String value) {
  final text = value.trim();
  if (text.length <= receiptColumns) {
    out.writeln(_center(text));
    return;
  }
  for (var index = 0; index < text.length; index += receiptColumns) {
    final end = index + receiptColumns < text.length
        ? index + receiptColumns
        : text.length;
    out.writeln(text.substring(index, end));
  }
}

String _center(String value) {
  final text = _clip(value.trim());
  if (text.length >= receiptColumns) return text;
  final pad = (receiptColumns - text.length) ~/ 2;
  return ' ' * pad + text;
}

String _pair(String left, String right) {
  final gap = receiptColumns - left.length - right.length;
  if (gap < 1) return _clip('$left $right');
  return left + (' ' * gap) + right;
}

String _clip(String value) {
  if (value.length <= receiptColumns) return value;
  return value.substring(0, receiptColumns);
}
