import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/staff.dart';
import 'package:waiter_pos/models/venue_table.dart';

class VenueSnapshot {
  const VenueSnapshot({
    required this.staff,
    required this.tables,
    required this.menu,
    required this.orders,
    required this.alcohol,
    this.movements = const [],
  });

  final List<Staff> staff;
  final List<VenueTable> tables;
  final List<MenuItem> menu;
  final List<Order> orders;
  final List<AlcoholStock> alcohol;
  final List<StockMovement> movements;

  List<String> get categories {
    final seen = <String>{};
    final result = <String>[];
    for (final item in menu) {
      if (seen.add(item.category)) result.add(item.category);
    }
    return result;
  }

  Staff? staffById(String? id) {
    if (id == null) return null;
    for (final member in staff) {
      if (member.id == id) return member;
    }
    return null;
  }

  VenueTable? tableById(String id) {
    for (final table in tables) {
      if (table.id == id) return table;
    }
    return null;
  }

  MenuItem? menuById(String id) {
    for (final item in menu) {
      if (item.id == id) return item;
    }
    return null;
  }

  AlcoholStock? alcoholByBarcode(String barcode) {
    final normalized = normalizeBarcode(barcode);
    for (final item in alcohol) {
      if (item.barcode == normalized) return item;
    }
    return null;
  }

  Order? openOrderFor(String tableId) {
    for (final order in orders) {
      if (order.tableId == tableId && order.isOpen) return order;
    }
    return null;
  }

  VenueSnapshot copyWith({
    List<Staff>? staff,
    List<VenueTable>? tables,
    List<MenuItem>? menu,
    List<Order>? orders,
    List<AlcoholStock>? alcohol,
    List<StockMovement>? movements,
  }) {
    return VenueSnapshot(
      staff: staff ?? this.staff,
      tables: tables ?? this.tables,
      menu: menu ?? this.menu,
      orders: orders ?? this.orders,
      alcohol: alcohol ?? this.alcohol,
      movements: movements ?? this.movements,
    );
  }
}
