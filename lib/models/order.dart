import 'package:waiter_pos/models/status.dart';

class OrderLine {
  const OrderLine({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.unitPricePence,
    required this.quantity,
    this.note,
    this.serving,
    this.pourMl = 0,
    this.stockBarcode,
    this.sentQuantity = 0,
    this.pickedQuantity = 0,
  });

  final String id;
  final String menuItemId;
  final String name;
  final int unitPricePence;
  final int quantity;
  final String? note;
  final String? serving;
  final int pourMl;
  final String? stockBarcode;

  /// How many of [quantity] have already gone to the bar.
  /// The rest is the next round on this same ticket.
  final int sentQuantity;

  /// How many of the sent drinks the bar has marked ready for pickup.
  final int pickedQuantity;

  int get lineTotalPence => unitPricePence * quantity;

  int get unsentQuantity => quantity - sentQuantity;

  OrderLine copyWith({
    String? name,
    int? unitPricePence,
    int? quantity,
    String? note,
    int? sentQuantity,
    int? pickedQuantity,
  }) {
    return OrderLine(
      id: id,
      menuItemId: menuItemId,
      name: name ?? this.name,
      unitPricePence: unitPricePence ?? this.unitPricePence,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
      serving: serving,
      pourMl: pourMl,
      stockBarcode: stockBarcode,
      sentQuantity: sentQuantity ?? this.sentQuantity,
      pickedQuantity: pickedQuantity ?? this.pickedQuantity,
    );
  }
}

/// [mixed] is one bill paid partly in cash and partly by card.
enum PaymentMethod { cash, card, mixed }

class Order {
  const Order({
    required this.id,
    required this.tableId,
    required this.waiterId,
    required this.status,
    required this.lines,
    this.paymentReference,
    this.paymentMethod,
    this.cashReceivedPence,
    this.cardPence,
    this.tipPence = 0,
    this.receiptId,
    this.guestCount,
    this.printedBy,
  });

  final String id;
  final String tableId;
  final String waiterId;
  final OrderStatus status;
  final List<OrderLine> lines;
  final String? paymentReference;
  final PaymentMethod? paymentMethod;

  /// What the customer handed over when they paid in cash.
  final int? cashReceivedPence;

  /// For a split bill, the part charged to the card. The rest was cash.
  final int? cardPence;

  /// Tip on top of the bill. Not part of [totalPence], which is the drinks.
  final int tipPence;

  /// Full receipt number stored with this order and printed in full.
  final String? receiptId;

  /// How many guests sat down for this order.
  final int? guestCount;

  /// Staff member who sent the latest copy to the printer.
  final String? printedBy;

  bool get isOpen =>
      status != OrderStatus.paid && status != OrderStatus.cancelled;

  int get totalPence => lines.fold(0, (sum, line) => sum + line.lineTotalPence);

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  bool get hasUnsent => lines.any((line) => line.unsentQuantity > 0);

  Order copyWith({
    String? waiterId,
    OrderStatus? status,
    List<OrderLine>? lines,
    String? paymentReference,
    PaymentMethod? paymentMethod,
    int? cashReceivedPence,
    int? cardPence,
    int? tipPence,
    String? receiptId,
    int? guestCount,
    String? printedBy,
  }) {
    return Order(
      id: id,
      tableId: tableId,
      waiterId: waiterId ?? this.waiterId,
      status: status ?? this.status,
      lines: lines ?? this.lines,
      paymentReference: paymentReference ?? this.paymentReference,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashReceivedPence: cashReceivedPence ?? this.cashReceivedPence,
      cardPence: cardPence ?? this.cardPence,
      tipPence: tipPence ?? this.tipPence,
      receiptId: receiptId ?? this.receiptId,
      guestCount: guestCount ?? this.guestCount,
      printedBy: printedBy ?? this.printedBy,
    );
  }
}
