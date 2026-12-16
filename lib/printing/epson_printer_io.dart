import 'dart:io';

import 'package:waiter_pos/data/takings.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/printing/ble_printer.dart';
import 'package:waiter_pos/printing/device_print_claim.dart';
import 'package:waiter_pos/printing/esc_pos.dart';
import 'package:waiter_pos/printing/printer_address.dart';

class EpsonPrintResult {
  const EpsonPrintResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}

/// Sends receipts to the printer chosen on this device: a Bluetooth printer
/// if one was picked here, otherwise the shared network (LAN) address.
class EpsonPrinter {
  static Future<EpsonPrintResult> printPaidReceipt({
    required String tableLabel,
    required List<OrderLine> lines,
    required int totalPence,
    String? paymentReference,
    PaymentMethod? method,
    int? cashReceivedPence,
    int? cardPence,
    int tipPence = 0,
    String? orderId,
    int? guestCount,
    String? receiptId,
    String? printedBy,
  }) {
    return _send(
      buildPaidReceipt(
        tableLabel: tableLabel,
        lines: lines,
        totalPence: totalPence,
        paymentReference: paymentReference,
        method: method,
        cashReceivedPence: cashReceivedPence,
        cardPence: cardPence,
        tipPence: tipPence,
        guestCount: guestCount,
        receiptId: receiptId,
        printedBy: printedBy,
      ),
      done: 'Receipt printed.',
      missing:
          'Paid. Choose the receipt printer under Alcohol stock so the receipt can print.',
      failed: 'Paid, but the receipt did not print.',
      orderId: orderId,
      kind: 'paid',
    );
  }

  static Future<EpsonPrintResult> printBill({
    required String tableLabel,
    required List<OrderLine> lines,
    required int totalPence,
    String? orderId,
    int? guestCount,
    String? receiptId,
    String? printedBy,
  }) {
    return _send(
      buildPaidReceipt(
        tableLabel: tableLabel,
        lines: lines,
        totalPence: totalPence,
        guestCount: guestCount,
        receiptId: receiptId,
        printedBy: printedBy,
        bill: true,
      ),
      done: 'Bill printed.',
      missing:
          'Bill ready. Choose the receipt printer under Alcohol stock to print bills.',
      failed: 'Bill ready, but it did not print.',
      orderId: orderId,
      kind: 'bill',
    );
  }

  static Future<EpsonPrintResult> printTakings(Takings takings) {
    return _send(
      buildTakingsSlip(takings),
      done: 'Takings printed.',
      missing:
          'Choose the receipt printer under Alcohol stock to print the takings.',
      failed: 'The takings did not print.',
    );
  }

  static Future<EpsonPrintResult> printTest() {
    return _send(
      buildPaidReceipt(
        tableLabel: 'TEST',
        lines: const [
          OrderLine(
            id: 'test',
            menuItemId: '',
            name: 'Printer test',
            unitPricePence: 0,
            quantity: 1,
          ),
        ],
        totalPence: 0,
        bill: true,
      ),
      done: 'Test receipt printed.',
      missing: 'Choose a printer first.',
      failed: 'The test receipt did not print.',
    );
  }

  static Future<EpsonPrintResult> _send(
    List<int> bytes, {
    required String done,
    required String missing,
    required String failed,
    String? orderId,
    String kind = 'paid',
  }) async {
    BlePrinterInfo? bluetooth;
    try {
      bluetooth = await BlePrinter.saved();
    } catch (_) {
      bluetooth = null;
    }
    if (bluetooth != null) {
      if (orderId != null) await DevicePrintClaim.tell(orderId, kind);
      try {
        await BlePrinter.printBytes(bluetooth, bytes);
        return EpsonPrintResult(ok: true, message: done);
      } catch (_) {
        if (orderId != null) {
          await DevicePrintClaim.tell(orderId, kind, failed: true);
        }
        return EpsonPrintResult(
          ok: false,
          message:
              '$failed Check ${bluetooth.name} is switched on, close by, and Bluetooth is on.',
        );
      }
    }

    final endpoint = PrinterAddress.parse(await PrinterAddress.load());
    if (endpoint == null) {
      return EpsonPrintResult(ok: false, message: missing);
    }
    if (orderId != null) await DevicePrintClaim.tell(orderId, kind);
    try {
      final socket = await Socket.connect(
        endpoint.host,
        endpoint.port,
        timeout: const Duration(seconds: 5),
      );
      try {
        socket.add(bytes);
        await socket.flush().timeout(const Duration(seconds: 5));
      } finally {
        await socket.close();
      }
      return EpsonPrintResult(ok: true, message: done);
    } catch (_) {
      if (orderId != null) {
        await DevicePrintClaim.tell(orderId, kind, failed: true);
      }
      return EpsonPrintResult(
        ok: false,
        message:
            '$failed Check the printer is switched on and on the same network.',
      );
    }
  }
}
