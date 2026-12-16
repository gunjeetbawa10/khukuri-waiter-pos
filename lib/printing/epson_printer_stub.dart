import 'package:waiter_pos/data/takings.dart';
import 'package:waiter_pos/models/order.dart';

class EpsonPrintResult {
  const EpsonPrintResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}

class EpsonPrinter {
  static const _unsupported = EpsonPrintResult(
    ok: false,
    message: 'Receipts print from the iPad, iPhone or Android app.',
  );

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
  }) async => _unsupported;

  static Future<EpsonPrintResult> printBill({
    required String tableLabel,
    required List<OrderLine> lines,
    required int totalPence,
    String? orderId,
    int? guestCount,
    String? receiptId,
    String? printedBy,
  }) async => _unsupported;

  static Future<EpsonPrintResult> printTakings(Takings takings) async =>
      _unsupported;

  static Future<EpsonPrintResult> printTest() async => _unsupported;
}
