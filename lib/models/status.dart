enum TableStatus { empty, occupied, billRequested, needsCleaning }

enum OrderStatus { pending, sentToBar, billRequested, paid, cancelled }

extension TableStatusLabel on TableStatus {
  String get label => switch (this) {
    TableStatus.empty => 'Empty',
    TableStatus.occupied => 'Occupied',
    TableStatus.billRequested => 'Bill requested',
    TableStatus.needsCleaning => 'Needs cleaning',
  };
}

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.sentToBar => 'Sent to bar',
    OrderStatus.billRequested => 'Bill requested',
    OrderStatus.paid => 'Paid',
    OrderStatus.cancelled => 'Cancelled',
  };
}
