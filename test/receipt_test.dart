import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:waiter_pos/data/takings.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/printing/esc_pos.dart';
import 'package:waiter_pos/printing/epson_printer.dart';
import 'package:waiter_pos/printing/printer_address.dart';

void main() {
  test(
    'a paid bill becomes an Epson receipt with the table, lines, and card reference',
    () {
      final bytes = buildPaidReceipt(
        tableLabel: '7',
        lines: const [
          OrderLine(
            id: 'line-1',
            menuItemId: 'menu-peroni',
            name: 'Peroni',
            unitPricePence: 480,
            quantity: 2,
          ),
        ],
        totalPence: 960,
        paymentReference: 'TX123',
        guestCount: 3,
        receiptId: 'KH-261107-160500-TEST01',
        printedBy: 'Sam',
        paidAt: DateTime.utc(2026, 10, 30, 16, 5),
      );

      // The printer runs code page PC437, where the pound sign is 0x9C.
      expect(bytes.sublist(0, 12), [
        0x1b, 0x40, 0x1c, 0x2e, 0x1b, 0x74, 0x00, 0x1b, 0x52, 0x03, //
        0x1b, 0x61,
      ]);
      expect(bytes, isNot(contains(0xA3)));
      final text = latin1.decode(
        bytes
            .where(
              (byte) =>
                  byte == 10 || (byte >= 32 && byte <= 126) || byte == 0x9C,
            )
            .map((byte) => byte == 0x9C ? 0xA3 : byte)
            .toList(),
      );
      expect(text, contains('KHUKURI BAR'));
      expect(text, contains('Table 7'));
      expect(text, contains('3 guests'));
      expect(text, contains('KH-261107-160500-TEST01'));
      expect(text, contains('Served by Sam'));
      expect(text, contains('Peroni'));
      expect(RegExp(r'2 x £4\.80\s+£9\.60').hasMatch(text), isTrue);
      expect(text, contains('£9.60'));
      expect(text, contains('TOTAL'));
      expect(text, contains('PAID BY CARD'));
      expect(text, contains('SumUp TX123'));
      expect(bytes.sublist(bytes.length - 4), [0x1d, 0x56, 0x42, 0x03]);
    },
  );

  test('each line shows the unit price, and a tip is shown apart', () {
    final bytes = buildPaidReceipt(
      tableLabel: '2',
      lines: const [
        OrderLine(
          id: 'line-1',
          menuItemId: 'menu-mango',
          name: 'Mango lassi',
          unitPricePence: 650,
          quantity: 3,
        ),
      ],
      totalPence: 1950,
      method: PaymentMethod.card,
      tipPence: 200,
    );
    final text = latin1.decode(
      bytes
          .where(
            (byte) => byte == 10 || (byte >= 32 && byte <= 126) || byte == 0x9C,
          )
          .map((byte) => byte == 0x9C ? 0xA3 : byte)
          .toList(),
    );
    expect(text, contains('Mango lassi'));
    expect(RegExp(r'3 x £6\.50\s+£19\.50').hasMatch(text), isTrue);
    expect(RegExp(r'Subtotal\s+£19\.50').hasMatch(text), isTrue);
    expect(RegExp(r'Tip\s+£2\.00').hasMatch(text), isTrue);
    expect(RegExp(r'TOTAL\s+£21\.50').hasMatch(text), isTrue);
  });

  test('tips are kept apart from sales in the takings', () {
    final orders = [
      for (final (id, method, card, tip) in const [
        ('a', PaymentMethod.cash, null, 100),
        ('b', PaymentMethod.card, null, 200),
        ('c', PaymentMethod.mixed, 700, 50),
      ])
        Order(
          id: id,
          tableId: 'table-1',
          waiterId: 'staff-waiter',
          status: OrderStatus.paid,
          paymentMethod: method,
          cardPence: card,
          tipPence: tip,
          lines: const [
            OrderLine(
              id: 'line',
              menuItemId: 'menu-malbec',
              name: 'Malbec',
              unitPricePence: 1000,
              quantity: 1,
            ),
          ],
        ),
    ];
    final takings = takingsFromOrders(orders, TakingsPeriod.today);
    expect(takings.totalPence, 3000);
    // Split bill: £10.50 due, £7 on the card including the 50p tip.
    expect(takings.cardPence, 1000 + 650);
    expect(takings.cashPence, 1000 + 350);
    expect(takings.cashTipsPence, 100);
    expect(takings.cardTipsPence, 250);
    expect(takings.cashInTillPence, 1350 + 100);
    expect(takings.cardOnSumUpPence, 1650 + 250);
    expect(takings.takenPence, 3350);
  });

  test('a split bill prints the card part and the cash part', () {
    final bytes = buildPaidReceipt(
      tableLabel: '4',
      lines: const [
        OrderLine(
          id: 'line-1',
          menuItemId: 'menu-malbec',
          name: 'Malbec',
          unitPricePence: 650,
          quantity: 1,
        ),
      ],
      totalPence: 650,
      method: PaymentMethod.mixed,
      cashReceivedPence: 300,
      cardPence: 350,
    );
    final text = latin1.decode(
      bytes
          .where(
            (byte) => byte == 10 || (byte >= 32 && byte <= 126) || byte == 0x9C,
          )
          .map((byte) => byte == 0x9C ? 0xA3 : byte)
          .toList(),
    );
    expect(text, contains('PAID CASH AND CARD'));
    expect(RegExp(r'Card\s+£3\.50').hasMatch(text), isTrue);
    expect(RegExp(r'Cash\s+£3\.00').hasMatch(text), isTrue);
    expect(text, isNot(contains('Change')));
  });

  test('the takings slip shows cash, card and the total for the tally', () {
    const takings = Takings(
      period: TakingsPeriod.today,
      label: 'Today · 7 Nov 2026',
      bills: 5,
      cashPence: 4250,
      cardPence: 6110,
      cashBills: 2,
      cardBills: 2,
      splitBills: 1,
    );
    final bytes = buildTakingsSlip(
      takings,
      printedAt: DateTime(2026, 11, 7, 23, 30),
    );
    final text = latin1.decode(
      bytes
          .where(
            (byte) => byte == 10 || (byte >= 32 && byte <= 126) || byte == 0x9C,
          )
          .map((byte) => byte == 0x9C ? 0xA3 : byte)
          .toList(),
    );
    expect(text, contains('TAKINGS'));
    expect(text, contains('Bills paid'));
    expect(text, contains('Cash (2)'));
    expect(text, contains('£42.50'));
    expect(text, contains('Card (2)'));
    expect(text, contains('£61.10'));
    expect(text, contains('£103.60'));
    expect(text, contains('1 split cash + card'));
    expect(text, contains('Printed 7 Nov 2026  23:30'));
  });

  test('the takings tally counts each paid bill as cash or card', () {
    final orders = [
      for (final (id, method, price) in const [
        ('a', PaymentMethod.cash, 500),
        ('b', PaymentMethod.card, 1200),
        ('c', PaymentMethod.cash, 300),
      ])
        Order(
          id: id,
          tableId: 'table-1',
          waiterId: 'staff-waiter',
          status: OrderStatus.paid,
          paymentMethod: method,
          lines: [
            OrderLine(
              id: 'line-$id',
              menuItemId: 'menu-peroni',
              name: 'Peroni',
              unitPricePence: price,
              quantity: 1,
            ),
          ],
        ),
      const Order(
        id: 'open',
        tableId: 'table-2',
        waiterId: 'staff-waiter',
        status: OrderStatus.pending,
        lines: [],
      ),
    ];
    final takings = takingsFromOrders(orders, TakingsPeriod.today);
    expect(takings.bills, 3);
    expect(takings.cashPence, 800);
    expect(takings.cashBills, 2);
    expect(takings.cardPence, 1200);
    expect(takings.cardBills, 1);
    expect(takings.totalPence, 2000);
  });

  test('the takings week runs Monday to Sunday', () {
    final range = takingsRange(TakingsPeriod.week, DateTime(2026, 11, 7, 18));
    expect(range.from, DateTime(2026, 11, 2));
    expect(range.to, DateTime(2026, 11, 9));
    final month = takingsRange(TakingsPeriod.month, DateTime(2026, 12, 31));
    expect(month.from, DateTime(2026, 12));
    expect(month.to, DateTime(2027, 1));
  });

  test('the printer address is an IP, with port 9100 unless one is typed', () {
    expect(PrinterAddress.parse('192.168.0.50')?.port, 9100);
    expect(PrinterAddress.parse('192.168.0.50:9100')?.stored, '192.168.0.50');
    expect(
      PrinterAddress.parse('printer.local:9101')?.stored,
      'printer.local:9101',
    );
    expect(PrinterAddress.parse(''), isNull);
    expect(PrinterAddress.parse('not an address'), isNull);
  });

  test(
    'a paid bill does not pretend to print when no printer is saved',
    () async {
      PrinterAddress.memory = '';
      final result = await EpsonPrinter.printPaidReceipt(
        tableLabel: '3',
        lines: const [
          OrderLine(
            id: 'line-1',
            menuItemId: 'menu-peroni',
            name: 'Peroni',
            unitPricePence: 480,
            quantity: 1,
          ),
        ],
        totalPence: 480,
      );
      expect(result.ok, isFalse);
      expect(result.message, contains('Alcohol stock'));
    },
  );
}
