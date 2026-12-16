import 'package:flutter/foundation.dart';
import 'package:waiter_pos/data/receipt_id.dart';
import 'package:waiter_pos/data/seed_data.dart';
import 'package:waiter_pos/data/venue_snapshot.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/models/venue_table.dart';

abstract class VenueSync {
  Future<void> push(VenueSnapshot snapshot);
  Future<VenueSnapshot> pull();
}

/// Menu changes go straight to the database instead of through [VenueSync.push],
/// so an admin sees a refusal before anything changes on the iPad.
abstract class MenuWriter {
  Future<void> saveMenuItem(MenuItem item);

  /// Returns false when old tickets still point at the drink and it was hidden instead.
  Future<bool> deleteMenuItem(String id);
}

String lineNameFor(String itemName, String? serving) =>
    serving == null ? itemName : '$itemName · $serving';

class SeedRepository extends ChangeNotifier {
  SeedRepository({VenueSnapshot? snapshot})
    : _snapshot = snapshot ?? buildSeedVenue();

  VenueSnapshot _snapshot;
  VenueSync? sync;
  int _seq = 200;
  int _revision = 0;

  /// Bumps on every local edit. A remote refresh applies only if this is unchanged.
  int get revision => _revision;

  void replaceSnapshot(VenueSnapshot next, {int? ifRevision}) {
    if (ifRevision != null && ifRevision != _revision) return;
    _snapshot = next;
    notifyListeners();
  }

  VenueSnapshot get snapshot => _snapshot;

  /// Adds a table that already exists in Supabase (a new takeaway ticket) so
  /// it can be opened before the next sync brings it in.
  void adoptTable(VenueTable table) {
    if (_snapshot.tableById(table.id) != null) return;
    _commit(_snapshot.copyWith(tables: [..._snapshot.tables, table]));
  }

  String _nextId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final id = '$prefix-$stamp-$_seq';
    _seq += 1;
    return id;
  }

  void claimTable({
    required String tableId,
    required String waiterId,
    int? guestCount,
  }) {
    final tables = [..._snapshot.tables];
    final index = tables.indexWhere((table) => table.id == tableId);
    if (index < 0) return;
    final table = tables[index];
    if (table.status != TableStatus.empty &&
        table.status != TableStatus.needsCleaning) {
      return;
    }

    tables[index] = table.copyWith(
      status: TableStatus.occupied,
      waiterId: waiterId,
      guestCount: guestCount,
    );
    _commit(_snapshot.copyWith(tables: tables));
  }

  void setPartySize({required String tableId, required int guestCount}) {
    if (guestCount < 1 || guestCount > 30) return;
    final tables = [..._snapshot.tables];
    final index = tables.indexWhere((table) => table.id == tableId);
    if (index < 0) return;
    tables[index] = tables[index].copyWith(guestCount: guestCount);
    final orders = [..._snapshot.orders];
    final order = _snapshot.openOrderFor(tableId);
    if (order != null) {
      final orderIndex = orders.indexWhere((item) => item.id == order.id);
      orders[orderIndex] = order.copyWith(guestCount: guestCount);
    }
    _commit(_snapshot.copyWith(tables: tables, orders: orders));
  }

  void addItem({
    required String tableId,
    required String waiterId,
    required String menuItemId,
    String? servingLabel,
  }) {
    final menuItem = _snapshot.menuById(menuItemId);
    if (menuItem == null || !menuItem.available) return;

    final serving = _servingFor(menuItem, servingLabel);
    if (menuItem.servings.isNotEmpty && serving == null) return;
    final pricePence = serving?.pricePence ?? menuItem.pricePence;
    final pourMl = serving?.pourMl ?? menuItem.pourMl;
    final lineName = lineNameFor(menuItem.name, serving?.label);
    final stockBarcode = pourMl > 0 ? menuItem.stockBarcode : null;

    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((table) => table.id == tableId);
    if (tableIndex < 0) return;
    var table = tables[tableIndex];
    if (table.status == TableStatus.empty ||
        table.status == TableStatus.needsCleaning ||
        table.waiterId == null) {
      table = table.copyWith(status: TableStatus.occupied, waiterId: waiterId);
    } else if (table.status == TableStatus.billRequested) {
      table = table.copyWith(status: TableStatus.occupied);
    }
    tables[tableIndex] = table;

    final orders = [..._snapshot.orders];
    var order = _snapshot.openOrderFor(tableId);
    if (order == null) {
      order = Order(
        id: _nextId('ord'),
        tableId: tableId,
        waiterId: table.waiterId ?? waiterId,
        status: OrderStatus.pending,
        lines: const [],
        receiptId: newReceiptId(),
        guestCount: table.guestCount,
      );
      orders.add(order);
    }

    final lines = [...order.lines];
    final existingIndex = lines.indexWhere(
      (line) =>
          line.menuItemId == menuItem.id &&
          line.serving == serving?.label &&
          (line.note == null || line.note!.isEmpty),
    );
    if (existingIndex >= 0) {
      final existing = lines[existingIndex];
      lines[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      lines.add(
        OrderLine(
          id: _nextId('line'),
          menuItemId: menuItem.id,
          name: lineName,
          unitPricePence: pricePence,
          quantity: 1,
          serving: serving?.label,
          pourMl: pourMl,
          stockBarcode: stockBarcode,
        ),
      );
    }

    var nextStatus = order.status;
    if (nextStatus == OrderStatus.sentToBar ||
        nextStatus == OrderStatus.billRequested) {
      nextStatus = OrderStatus.pending;
    }

    final orderIndex = orders.indexWhere((item) => item.id == order!.id);
    orders[orderIndex] = order.copyWith(lines: lines, status: nextStatus);
    final adjusted = _adjustStock(
      barcode: stockBarcode,
      deltaMillilitres: pourMl,
      detail: serving?.label ?? (pourMl > 0 ? '${pourMl}ml' : ''),
      quantity: 1,
    );
    _commit(
      _snapshot.copyWith(
        tables: tables,
        orders: orders,
        alcohol: adjusted.alcohol,
        movements: _withMovement(adjusted.movement),
      ),
    );
  }

  void receiveAlcohol({
    required String name,
    required String barcode,
    required int bottles,
    required int totalMillilitres,
  }) {
    final cleanedBarcode = normalizeBarcode(barcode);
    final cleanedName = name.trim();
    if (cleanedBarcode.isEmpty || cleanedName.isEmpty) return;
    if (bottles <= 0 || totalMillilitres <= 0) return;

    final stocks = [..._snapshot.alcohol];
    final index = stocks.indexWhere((item) => item.barcode == cleanedBarcode);
    final AlcoholStock next;
    if (index < 0) {
      next = AlcoholStock(
        id: _nextId('alc'),
        name: cleanedName,
        barcode: cleanedBarcode,
        bottles: bottles,
        receivedMillilitres: totalMillilitres,
        remainingMillilitres: totalMillilitres,
        lastBatchBottles: bottles,
        lastBatchMillilitres: totalMillilitres,
        lowMillilitres: 250,
      );
      stocks.insert(0, next);
    } else {
      final current = stocks.removeAt(index);
      next = current.copyWith(
        name: cleanedName,
        bottles: current.bottles + bottles,
        receivedMillilitres: current.receivedMillilitres + totalMillilitres,
        remainingMillilitres: current.remainingMillilitres + totalMillilitres,
        lastBatchBottles: bottles,
        lastBatchMillilitres: totalMillilitres,
      );
      stocks.insert(0, next);
    }
    final movement = StockMovement(
      id: _nextId('mov'),
      barcode: cleanedBarcode,
      name: cleanedName,
      kind: 'received',
      millilitres: totalMillilitres,
      bottles: bottles,
      quantity: bottles,
    );
    _commit(
      _snapshot.copyWith(
        alcohol: stocks,
        movements: [..._snapshot.movements, movement],
      ),
    );
  }

  void setLineQuantity({
    required String orderId,
    required String lineId,
    required int quantity,
  }) {
    final orders = [..._snapshot.orders];
    final orderIndex = orders.indexWhere((order) => order.id == orderId);
    if (orderIndex < 0) return;
    final order = orders[orderIndex];
    if (!order.isOpen) return;

    final lines = [...order.lines];
    final lineIndex = lines.indexWhere((line) => line.id == lineId);
    if (lineIndex < 0) return;
    final previous = lines[lineIndex];
    final nextQuantity = quantity <= 0 ? 0 : quantity;
    final delta = nextQuantity - previous.quantity;

    final sentQuantity = nextQuantity < previous.sentQuantity
        ? nextQuantity
        : previous.sentQuantity;
    if (nextQuantity <= 0) {
      lines.removeAt(lineIndex);
    } else {
      lines[lineIndex] = previous.copyWith(
        quantity: nextQuantity,
        sentQuantity: sentQuantity,
      );
    }

    final status = _statusForLines(order.status, lines);
    orders[orderIndex] = order.copyWith(lines: lines, status: status);
    final adjusted = _adjustStock(
      barcode: previous.stockBarcode,
      deltaMillilitres: delta * previous.pourMl,
      detail:
          previous.serving ??
          (previous.pourMl > 0 ? '${previous.pourMl}ml' : ''),
      quantity: delta,
    );
    _commit(
      _snapshot.copyWith(
        tables: _reopenIfBilling(_snapshot.tables, order.tableId, status),
        orders: orders,
        alcohol: adjusted.alcohol,
        movements: _withMovement(adjusted.movement),
      ),
    );
  }

  /// Returns an error to show, or null when the drink was saved.
  Future<String?> saveMenuItem({
    required String id,
    required String name,
    required int pricePence,
    Map<String, int> servingPrices = const {},
  }) async {
    final current = _snapshot.menuById(id);
    if (current == null) return 'This drink is no longer on the menu.';
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Give the drink a name.';
    final servings = [
      for (final serving in current.servings)
        serving.copyWith(pricePence: servingPrices[serving.label]),
    ];
    final next = current.copyWith(
      name: trimmed,
      pricePence: servings.isEmpty ? pricePence : servings.first.pricePence,
      servings: servings,
    );
    if (sync case final MenuWriter writer) {
      try {
        await writer.saveMenuItem(next);
      } catch (error) {
        return _menuError(error);
      }
    }

    final latest = _snapshot.menuById(id);
    if (latest == null) return null;
    final saved = latest.copyWith(
      name: next.name,
      pricePence: next.pricePence,
      servings: next.servings,
    );
    _commit(
      _snapshot.copyWith(
        menu: [for (final item in _snapshot.menu) item.id == id ? saved : item],
        orders: [
          for (final order in _snapshot.orders)
            order.isOpen ? _withMenuItem(order, saved) : order,
        ],
      ),
    );
    return null;
  }

  Order _withMenuItem(Order order, MenuItem item) {
    if (!order.lines.any((line) => line.menuItemId == item.id)) return order;
    return order.copyWith(
      lines: [
        for (final line in order.lines)
          line.menuItemId != item.id
              ? line
              : line.copyWith(
                  name: lineNameFor(item.name, line.serving),
                  unitPricePence:
                      _servingFor(item, line.serving)?.pricePence ??
                      item.pricePence,
                ),
      ],
    );
  }

  /// Returns an error to show, or null when it changed.
  Future<String?> setMenuItemAvailable(String id, bool available) async {
    final current = _snapshot.menuById(id);
    if (current == null) return 'This drink is no longer on the menu.';
    final next = current.copyWith(available: available);
    if (sync case final MenuWriter writer) {
      try {
        await writer.saveMenuItem(next);
      } catch (error) {
        return _menuError(error);
      }
    }
    _replaceMenuItem(id, (item) => item.copyWith(available: available));
    return null;
  }

  /// Returns the message to show once the delete has finished.
  Future<String> deleteMenuItem(String id) async {
    final current = _snapshot.menuById(id);
    if (current == null) return 'This drink is no longer on the menu.';
    var deleted = true;
    if (sync case final MenuWriter writer) {
      try {
        deleted = await writer.deleteMenuItem(id);
      } catch (error) {
        return _menuError(error);
      }
    }
    if (!deleted) {
      _replaceMenuItem(id, (item) => item.copyWith(available: false));
      return "${current.name} is on old tickets, so it was 86'd instead. "
          'Run supabase/menu-delete.sql once to allow deleting it.';
    }
    _commit(
      _snapshot.copyWith(
        menu: [
          for (final item in _snapshot.menu)
            if (item.id != id) item,
        ],
      ),
    );
    return '${current.name} was deleted from the menu.';
  }

  void _replaceMenuItem(String id, MenuItem Function(MenuItem item) change) {
    _commit(
      _snapshot.copyWith(
        menu: [
          for (final item in _snapshot.menu)
            item.id == id ? change(item) : item,
        ],
      ),
    );
  }

  String _menuError(Object error) {
    final text = error.toString();
    if (text.contains('menu refused')) {
      return 'The database refused the change. Run supabase/menu-staff-edit.sql '
          'in the Supabase SQL editor so all staff can edit the menu.';
    }
    return 'Could not save the menu. Check the connection and try again.';
  }

  /// Changes the name and price of one drink on one ticket only.
  void editLine({
    required String orderId,
    required String lineId,
    required String name,
    required int unitPricePence,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || unitPricePence < 0) return;
    final orders = [..._snapshot.orders];
    final orderIndex = orders.indexWhere((order) => order.id == orderId);
    if (orderIndex < 0 || !orders[orderIndex].isOpen) return;
    final order = orders[orderIndex];
    orders[orderIndex] = order.copyWith(
      lines: [
        for (final line in order.lines)
          line.id == lineId
              ? line.copyWith(name: trimmed, unitPricePence: unitPricePence)
              : line,
      ],
    );
    _commit(_snapshot.copyWith(orders: orders));
  }

  void markReady(String tableId) {
    final order = _snapshot.openOrderFor(tableId);
    if (order == null) return;
    if (!order.lines.any((line) => line.sentQuantity > line.pickedQuantity)) {
      return;
    }
    final orders = [..._snapshot.orders];
    final index = orders.indexWhere((item) => item.id == order.id);
    orders[index] = order.copyWith(
      lines: [
        for (final line in order.lines)
          line.sentQuantity > line.pickedQuantity
              ? line.copyWith(pickedQuantity: line.sentQuantity)
              : line,
      ],
    );
    _commit(_snapshot.copyWith(orders: orders));
  }

  void sendToBar(String tableId) {
    final order = _snapshot.openOrderFor(tableId);
    if (order == null || !order.hasUnsent) return;
    final orders = [..._snapshot.orders];
    final index = orders.indexWhere((item) => item.id == order.id);
    orders[index] = order.copyWith(
      lines: [
        for (final line in order.lines)
          line.copyWith(sentQuantity: line.quantity),
      ],
      status: OrderStatus.sentToBar,
    );
    _commit(_snapshot.copyWith(orders: orders));
  }

  Order? requestBill(String tableId, {String? printedBy}) {
    final order = _snapshot.openOrderFor(tableId);
    if (order == null || order.lines.isEmpty) return null;

    final orders = [..._snapshot.orders];
    final orderIndex = orders.indexWhere((item) => item.id == order.id);
    final table = _snapshot.tableById(tableId);
    orders[orderIndex] = _withReceipt(
      order.copyWith(
        lines: [
          for (final line in order.lines)
            line.copyWith(sentQuantity: line.quantity),
        ],
        status: OrderStatus.billRequested,
        printedBy: printedBy,
      ),
      tableGuests: table?.guestCount,
    );

    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((table) => table.id == tableId);
    if (tableIndex >= 0) {
      tables[tableIndex] = tables[tableIndex].copyWith(
        status: TableStatus.billRequested,
      );
    }
    final saved = orders[orderIndex];
    _commit(_snapshot.copyWith(tables: tables, orders: orders));
    return saved;
  }

  Order? markPaid(
    String tableId, {
    required PaymentMethod method,
    String? paymentReference,
    int? cashReceivedPence,
    int? cardPence,
    int tipPence = 0,
    String? printedBy,
  }) {
    final order = _snapshot.openOrderFor(tableId);
    if (order == null || order.lines.isEmpty) return null;

    final orders = [..._snapshot.orders];
    final orderIndex = orders.indexWhere((item) => item.id == order.id);
    final table = _snapshot.tableById(tableId);
    orders[orderIndex] = _withReceipt(
      order.copyWith(
        status: OrderStatus.paid,
        paymentReference: paymentReference,
        paymentMethod: method,
        cashReceivedPence: cashReceivedPence,
        cardPence: cardPence,
        tipPence: tipPence,
        printedBy: printedBy,
      ),
      tableGuests: table?.guestCount,
    );

    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((table) => table.id == tableId);
    if (tableIndex >= 0) {
      tables[tableIndex] = tables[tableIndex].copyWith(
        status: TableStatus.empty,
        clearWaiter: true,
      );
    }
    final saved = orders[orderIndex];
    _commit(_snapshot.copyWith(tables: tables, orders: orders));
    return saved;
  }

  void markClean(String tableId) {
    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((table) => table.id == tableId);
    if (tableIndex < 0) return;
    if (tables[tableIndex].status != TableStatus.needsCleaning) return;

    tables[tableIndex] = tables[tableIndex].copyWith(
      status: TableStatus.empty,
      clearWaiter: true,
    );
    _commit(_snapshot.copyWith(tables: tables));
  }

  void deleteOrder(String tableId) {
    final order = _snapshot.openOrderFor(tableId);
    final table = _snapshot.tableById(tableId);
    if (order == null || table == null) return;

    for (final line in order.lines) {
      final adjusted = _adjustStock(
        barcode: line.stockBarcode,
        deltaMillilitres: -(line.pourMl * line.quantity),
        detail: line.serving ?? '',
        quantity: -line.quantity,
      );
      _snapshot = _snapshot.copyWith(
        alcohol: adjusted.alcohol,
        movements: adjusted.movement == null
            ? _snapshot.movements
            : [..._snapshot.movements, adjusted.movement!],
      );
    }

    final orders = [..._snapshot.orders];
    final orderIndex = orders.indexWhere((item) => item.id == order.id);
    orders[orderIndex] = order.copyWith(status: OrderStatus.cancelled);

    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((item) => item.id == tableId);
    tables[tableIndex] = table.copyWith(
      status: TableStatus.empty,
      clearWaiter: true,
    );
    _commit(_snapshot.copyWith(tables: tables, orders: orders));
  }

  void releaseTable(String tableId) {
    final table = _snapshot.tableById(tableId);
    if (table == null) return;

    final order = _snapshot.openOrderFor(tableId);
    if (order != null && order.lines.isNotEmpty) return;

    final orders = [..._snapshot.orders];
    if (order != null) {
      final orderIndex = orders.indexWhere((item) => item.id == order.id);
      orders[orderIndex] = order.copyWith(status: OrderStatus.cancelled);
    }

    final tables = [..._snapshot.tables];
    final tableIndex = tables.indexWhere((item) => item.id == tableId);
    tables[tableIndex] = table.copyWith(
      status: TableStatus.empty,
      clearWaiter: true,
    );
    _commit(_snapshot.copyWith(tables: tables, orders: orders));
  }

  Order _withReceipt(Order order, {int? tableGuests}) {
    final existing = order.receiptId?.trim();
    return order.copyWith(
      receiptId: existing == null || existing.isEmpty
          ? newReceiptId()
          : existing,
      guestCount: order.guestCount ?? tableGuests,
    );
  }

  OrderStatus _statusForLines(OrderStatus current, List<OrderLine> lines) {
    if (lines.isEmpty || lines.any((line) => line.unsentQuantity > 0)) {
      return OrderStatus.pending;
    }
    if (current == OrderStatus.billRequested) return OrderStatus.billRequested;
    return OrderStatus.sentToBar;
  }

  List<VenueTable> _reopenIfBilling(
    List<VenueTable> tables,
    String tableId,
    OrderStatus status,
  ) {
    if (status != OrderStatus.pending) return tables;
    final index = tables.indexWhere((table) => table.id == tableId);
    if (index < 0 || tables[index].status != TableStatus.billRequested) {
      return tables;
    }
    final next = [...tables];
    next[index] = tables[index].copyWith(status: TableStatus.occupied);
    return next;
  }

  MenuServing? _servingFor(MenuItem item, String? label) {
    if (label == null) return null;
    for (final serving in item.servings) {
      if (serving.label == label) return serving;
    }
    return null;
  }

  List<StockMovement>? _withMovement(StockMovement? movement) {
    if (movement == null) return null;
    return [..._snapshot.movements, movement];
  }

  _StockAdjust _adjustStock({
    required String? barcode,
    required int deltaMillilitres,
    required String detail,
    required int quantity,
  }) {
    if (barcode == null || deltaMillilitres == 0) {
      return _StockAdjust(_snapshot.alcohol, null);
    }
    final stocks = [..._snapshot.alcohol];
    final index = stocks.indexWhere((item) => item.barcode == barcode);
    if (index < 0) return _StockAdjust(_snapshot.alcohol, null);
    final current = stocks[index];
    var remaining = current.remainingMillilitres - deltaMillilitres;
    if (remaining < 0) remaining = 0;
    if (remaining > current.receivedMillilitres) {
      remaining = current.receivedMillilitres;
    }
    final actual = current.remainingMillilitres - remaining;
    if (actual == 0) return _StockAdjust(stocks, null);
    stocks[index] = current.copyWith(remainingMillilitres: remaining);
    return _StockAdjust(
      stocks,
      StockMovement(
        id: _nextId('mov'),
        barcode: barcode,
        name: current.name,
        kind: actual > 0 ? 'sold' : 'returned',
        millilitres: actual.abs(),
        bottles: 0,
        detail: detail,
        quantity: quantity.abs(),
      ),
    );
  }

  void _commit(VenueSnapshot next) {
    _snapshot = next;
    _revision += 1;
    notifyListeners();
    sync?.push(next);
  }
}

class _StockAdjust {
  const _StockAdjust(this.alcohol, this.movement);

  final List<AlcoholStock> alcohol;
  final StockMovement? movement;
}
