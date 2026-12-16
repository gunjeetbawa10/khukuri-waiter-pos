import 'package:waiter_pos/models/status.dart';

/// "Takeaway 2" stays as it is; a real table reads "Table 7".
String tableTitle(String label) =>
    label.startsWith('Takeaway') ? label : 'Table $label';

class VenueTable {
  const VenueTable({
    required this.id,
    required this.number,
    required this.label,
    required this.sortOrder,
    required this.seats,
    required this.status,
    this.waiterId,
    this.guestCount,
  });

  final String id;

  /// Stored floor key. Table 9B uses 90 so the database can keep an integer.
  final int number;

  /// What the floor and the receipt show, including 9A and 9B.
  final String label;
  final int sortOrder;
  final int seats;
  final TableStatus status;
  final String? waiterId;

  /// How many guests are sitting here. Cleared when the table is emptied.
  final int? guestCount;

  /// Takeaway tickets live in the tables list but stay off the floor plan.
  bool get isTakeaway => id.startsWith('takeaway-');

  String get title => tableTitle(label);

  VenueTable copyWith({
    TableStatus? status,
    String? waiterId,
    bool clearWaiter = false,
    int? guestCount,
  }) {
    return VenueTable(
      id: id,
      number: number,
      label: label,
      sortOrder: sortOrder,
      seats: seats,
      status: status ?? this.status,
      waiterId: clearWaiter ? null : (waiterId ?? this.waiterId),
      guestCount: clearWaiter ? null : (guestCount ?? this.guestCount),
    );
  }
}
