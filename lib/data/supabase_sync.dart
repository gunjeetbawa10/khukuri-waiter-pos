import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waiter_pos/data/seed_repository.dart';
import 'package:waiter_pos/data/venue_snapshot.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/staff.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/models/venue_table.dart';

/// Logins saved before the 4-digit PINs store the PIN repeated to 6 characters.
String legacyPasswordForPin(String pin) => ('$pin$pin').substring(0, 6);

const accountPins = {
  'waiter@khukuribar.com': '2468',
  'riley.quinn@khukuribar.com': '1011',
};

class SupabaseVenueSync implements VenueSync, MenuWriter {
  SupabaseVenueSync(this.client);

  final SupabaseClient client;
  RealtimeChannel? _channel;
  void Function(VenueSnapshot snapshot, int revision)? _onRemote;
  int Function()? _revision;
  VenueSnapshot Function()? _local;
  VenueSnapshot? _synced;
  VenueSnapshot? _queued;
  Timer? _debounce;
  Timer? _poll;
  DateTime? _lastPushAt;
  String? _lastSignature;
  int? _lastAppliedRevision;
  bool _pushing = false;
  bool _draining = false;
  bool _refreshQueued = false;
  bool _tablesHaveFloorColumns = true;
  bool _linesHaveSentQuantity = true;
  bool _linesHavePickedQuantity = true;
  bool _ordersHavePaymentMethod = true;
  bool _ordersHaveSplit = true;
  bool _ordersHaveTips = true;
  bool _ordersHaveReceiptDetails = true;
  bool _tablesHaveGuestCount = true;
  int _failures = 0;
  DateTime _ignoreRemoteUntil = DateTime.fromMillisecondsSinceEpoch(0);

  void markSynced(VenueSnapshot snapshot) {
    _synced = snapshot;
  }

  void listen(
    void Function(VenueSnapshot snapshot, int revision) onRemote,
    int Function() revision,
    VenueSnapshot Function() local,
  ) {
    _onRemote = onRemote;
    _revision = revision;
    _local = local;
    _poll?.cancel();
    _lastSignature = null;
    _lastAppliedRevision = null;
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    var channel = client.channel('venue-floor');
    for (final table in const [
      'venue_tables',
      'orders',
      'order_lines',
      'alcohol_stock',
      'stock_movements',
      'menu_items',
      'menu_servings',
    ]) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _refresh(),
      );
    }
    _channel = channel.subscribe();
  }

  Future<void> stop() async {
    _debounce?.cancel();
    _debounce = null;
    _poll?.cancel();
    _poll = null;
    _queued = null;
    _onRemote = null;
    _revision = null;
    _local = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await client.removeChannel(channel);
    }
  }

  void _refresh() {
    if (_onRemote == null) return;
    final wait = _ignoreRemoteUntil.difference(DateTime.now());
    if (_pushing || _queued != null || wait > Duration.zero) {
      if (_refreshQueued) return;
      _refreshQueued = true;
      final delay = wait > Duration.zero
          ? wait + const Duration(milliseconds: 40)
          : const Duration(milliseconds: 120);
      Future<void>.delayed(delay, () {
        _refreshQueued = false;
        _refresh();
      });
      return;
    }
    if (_refreshQueued) return;
    final started = _revision?.call() ?? 0;
    _refreshQueued = true;
    Future<void>.delayed(const Duration(milliseconds: 100), () async {
      _refreshQueued = false;
      if (_onRemote == null) return;
      if (_pushing || _queued != null) {
        _refresh();
        return;
      }
      if ((_revision?.call() ?? 0) != started) return;
      try {
        final (:snapshot, :signature) = await fetchVenueRows(client);
        if (_onRemote == null) return;
        if (_pushing || _queued != null) {
          _refresh();
          return;
        }
        if ((_revision?.call() ?? 0) != started) return;
        if (signature == _lastSignature && started == _lastAppliedRevision) {
          return;
        }
        _lastSignature = signature;
        _lastAppliedRevision = started;
        final local = _local?.call();
        final acked = _synced;
        final merged = local == null || acked == null
            ? snapshot
            : mergeUnpushedOrders(
                acked: acked,
                local: local,
                remote: snapshot,
                keepRecentEcho:
                    _lastPushAt != null &&
                    DateTime.now().difference(_lastPushAt!) <
                        const Duration(seconds: 3),
              );
        _synced = snapshot;
        _onRemote?.call(merged, started);
      } catch (_) {}
    });
  }

  @override
  Future<VenueSnapshot> pull() => fetchVenue(client);

  @override
  Future<void> saveMenuItem(MenuItem item) async {
    final updated = await client
        .from('menu_items')
        .update({
          'name': item.name,
          'price_pence': item.pricePence,
          'available': item.available,
        })
        .eq('id', item.id)
        .select('id');
    if (updated.isEmpty) {
      throw StateError(_menuRefused);
    }
    for (final serving in item.servings) {
      await client
          .from('menu_servings')
          .update({'price_pence': serving.pricePence})
          .eq('menu_item_id', item.id)
          .eq('label', serving.label);
    }
  }

  @override
  Future<bool> deleteMenuItem(String id) async {
    try {
      final deleted = await client
          .from('menu_items')
          .delete()
          .eq('id', id)
          .select('id');
      if (deleted.isEmpty) {
        throw StateError(_menuRefused);
      }
      return true;
    } on PostgrestException catch (error) {
      if (error.code != '23503') rethrow;
      await client.from('menu_items').update({'available': false}).eq('id', id);
      return false;
    }
  }

  @override
  Future<void> push(VenueSnapshot snapshot) {
    _queued = snapshot;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 40), () {
      _debounce = null;
      _drain();
    });
    return Future<void>.value();
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_queued != null) {
        final next = _queued!;
        _queued = null;
        _pushing = true;
        _ignoreRemoteUntil = DateTime.now().add(
          const Duration(milliseconds: 400),
        );
        try {
          await _pushDelta(next);
          _synced = next;
          _lastPushAt = DateTime.now();
          _failures = 0;
        } catch (_) {
          _failures += 1;
          if (_failures <= 2) {
            _queued ??= next;
            _debounce?.cancel();
            _debounce = Timer(const Duration(seconds: 2), () {
              _debounce = null;
              _drain();
            });
          }
          break;
        } finally {
          _pushing = false;
        }
      }
    } finally {
      _draining = false;
    }
  }

  Future<void> _pushDelta(VenueSnapshot next) async {
    final previous = _synced;
    if (previous == null) {
      await _pushFull(next);
      return;
    }

    for (final table in next.tables) {
      final before = previous.tableById(table.id);
      if (before != null && _sameTable(before, table)) continue;
      if (before == null) continue;
      await _updateTable(table);
    }

    final previousOrders = {
      for (final order in previous.orders) order.id: order,
    };
    for (final order in next.orders) {
      final before = previousOrders[order.id];
      if (before != null && _sameOrder(before, order)) continue;
      await _upsertOrders([order]);
      await _syncLines(order, before);
    }

    final previousStock = {for (final item in previous.alcohol) item.id: item};
    for (final item in next.alcohol) {
      final before = previousStock[item.id];
      if (before != null && _sameStock(before, item)) continue;
      await _saveStock(item);
    }

    final seenMovements = {
      for (final movement in previous.movements) movement.id,
    };
    final fresh = [
      for (final movement in next.movements)
        if (!seenMovements.contains(movement.id)) movement,
    ];
    if (fresh.isNotEmpty) {
      await client.from('stock_movements').upsert([
        for (final movement in fresh) _movementRow(movement),
      ]);
    }
  }

  Future<void> _syncLines(Order order, Order? before) async {
    final beforeLines = {
      for (final line in before?.lines ?? const <OrderLine>[]) line.id: line,
    };
    final removed = [
      for (final id in beforeLines.keys)
        if (!order.lines.any((line) => line.id == id)) id,
    ];
    if (removed.isNotEmpty) {
      await client.from('order_lines').delete().inFilter('id', removed);
    }
    final changed = [
      for (final line in order.lines)
        if (beforeLines[line.id] == null ||
            !_sameLine(beforeLines[line.id]!, line))
          line,
    ];
    if (changed.isEmpty) return;
    try {
      await client.from('order_lines').upsert([
        for (final line in changed)
          _lineRow(
            order.id,
            line,
            includeSent: _linesHaveSentQuantity,
            includePicked: _linesHavePickedQuantity,
          ),
      ]);
    } catch (error) {
      if (_linesHavePickedQuantity &&
          _missingColumn(error, 'picked_quantity')) {
        _linesHavePickedQuantity = false;
        await _syncLines(order, before);
        return;
      }
      if (_linesHaveSentQuantity && _missingColumn(error, 'sent_quantity')) {
        _linesHaveSentQuantity = false;
        await _syncLines(order, before);
        return;
      }
      rethrow;
    }
  }

  Future<void> _upsertOrders(List<Order> orders) async {
    try {
      await client.from('orders').upsert([
        for (final order in orders)
          _orderRow(
            order,
            includeMethod: _ordersHavePaymentMethod,
            includeReceipt: _ordersHaveReceiptDetails,
            includeSplit: _ordersHaveSplit,
            includeTip: _ordersHaveTips,
          ),
      ]);
    } catch (error) {
      // Without supabase/tips.sql the bill is still saved as paid.
      if (_ordersHaveTips && _missingColumn(error, 'tip_pence')) {
        _ordersHaveTips = false;
        await _upsertOrders(orders);
        return;
      }
      // Without supabase/mixed-payments.sql a split bill must still be saved
      // as paid, so it goes up without the split details.
      if (_ordersHaveSplit &&
          (_missingColumn(error, 'card_pence') ||
              _missingColumn(error, 'payment_method_check'))) {
        _ordersHaveSplit = false;
        await _upsertOrders(orders);
        return;
      }
      if (_ordersHaveReceiptDetails &&
          (_missingColumn(error, 'receipt_id') ||
              _missingColumn(error, 'guest_count') ||
              _missingColumn(error, 'printed_by'))) {
        _ordersHaveReceiptDetails = false;
        await _upsertOrders(orders);
        return;
      }
      if (_ordersHavePaymentMethod &&
          (_missingColumn(error, 'payment_method') ||
              _missingColumn(error, 'cash_received_pence'))) {
        _ordersHavePaymentMethod = false;
        await _upsertOrders(orders);
        return;
      }
      rethrow;
    }
  }

  Future<void> _updateTable(VenueTable table) async {
    try {
      await client
          .from('venue_tables')
          .update(
            _tableRow(
              table,
              includeFloor: _tablesHaveFloorColumns,
              includeGuests: _tablesHaveGuestCount,
            ),
          )
          .eq('id', table.id);
    } catch (error) {
      if (_tablesHaveGuestCount && _missingColumn(error, 'guest_count')) {
        _tablesHaveGuestCount = false;
        await _updateTable(table);
        return;
      }
      if (_tablesHaveFloorColumns &&
          (_missingColumn(error, 'label') ||
              _missingColumn(error, 'sort_order'))) {
        _tablesHaveFloorColumns = false;
        await client
            .from('venue_tables')
            .update(
              _tableRow(
                table,
                includeFloor: false,
                includeGuests: _tablesHaveGuestCount,
              ),
            )
            .eq('id', table.id);
        return;
      }
      rethrow;
    }
  }

  Future<void> _pushFull(VenueSnapshot snapshot) async {
    for (final table in snapshot.tables) {
      await _updateTable(table);
    }
    if (snapshot.orders.isNotEmpty) {
      await _upsertOrders(snapshot.orders);
    }
    for (final order in snapshot.orders) {
      await _syncLines(order, null);
    }
    for (final item in snapshot.alcohol) {
      await _saveStock(item);
    }
    if (snapshot.movements.isNotEmpty) {
      await client.from('stock_movements').upsert([
        for (final movement in snapshot.movements) _movementRow(movement),
      ]);
    }
  }

  Future<void> _saveStock(AlcoholStock item) async {
    final updated = await client
        .from('alcohol_stock')
        .update(_stockRow(item))
        .eq('id', item.id)
        .select('id');
    if (updated.isEmpty) {
      await client.from('alcohol_stock').insert(_stockRow(item));
    }
  }
}

const _menuRefused = 'menu refused';

bool _missingColumn(Object error, String column) =>
    error.toString().contains(column);

/// Keeps drinks the waiter just tapped when a slower server copy arrives
/// without them. Lines that match the last save follow the server.
VenueSnapshot mergeUnpushedOrders({
  required VenueSnapshot acked,
  required VenueSnapshot local,
  required VenueSnapshot remote,
  required bool keepRecentEcho,
}) {
  final ackedOrders = {for (final order in acked.orders) order.id: order};
  final localOrders = {for (final order in local.orders) order.id: order};
  final merged = <Order>[];
  final seen = <String>{};

  for (final remoteOrder in remote.orders) {
    seen.add(remoteOrder.id);
    final localOrder = localOrders[remoteOrder.id];
    if (localOrder == null) {
      final ackedOrder = ackedOrders[remoteOrder.id];
      if (ackedOrder != null &&
          ackedOrder.isOpen &&
          !local.orders.any((order) => order.id == remoteOrder.id)) {
        continue;
      }
      merged.add(remoteOrder);
      continue;
    }
    merged.add(
      _overlayOrder(
        acked: ackedOrders[remoteOrder.id],
        local: localOrder,
        remote: remoteOrder,
        keepRecentEcho: keepRecentEcho,
      ),
    );
  }

  for (final localOrder in local.orders) {
    if (seen.contains(localOrder.id) || !localOrder.isOpen) continue;
    final ackedOrder = ackedOrders[localOrder.id];
    if (ackedOrder == null ||
        !_sameOrder(ackedOrder, localOrder) ||
        keepRecentEcho) {
      merged.add(localOrder);
    }
  }

  return remote.copyWith(orders: merged);
}

Order _overlayOrder({
  Order? acked,
  required Order local,
  required Order remote,
  required bool keepRecentEcho,
}) {
  final ackedLines = {
    for (final line in acked?.lines ?? const <OrderLine>[]) line.id: line,
  };
  final localLines = {for (final line in local.lines) line.id: line};
  final result = <OrderLine>[];
  final seen = <String>{};

  for (final line in remote.lines) {
    seen.add(line.id);
    final localLine = localLines[line.id];
    final ackedLine = ackedLines[line.id];
    if (localLine == null) {
      if (ackedLine != null) continue;
      result.add(line);
    } else if (ackedLine == null || !_sameLine(ackedLine, localLine)) {
      result.add(_keepReady(localLine, line));
    } else {
      result.add(line);
    }
  }

  for (final line in local.lines) {
    if (seen.contains(line.id)) continue;
    final ackedLine = ackedLines[line.id];
    if (ackedLine == null || !_sameLine(ackedLine, line) || keepRecentEcho) {
      result.add(line);
    }
  }

  final status = acked == null || acked.status != local.status
      ? local.status
      : remote.status;
  return remote.copyWith(
    status: status,
    lines: result,
    receiptId: remote.receiptId ?? local.receiptId,
    guestCount: remote.guestCount ?? local.guestCount,
    printedBy: remote.printedBy ?? local.printedBy,
  );
}

bool _sameTable(VenueTable a, VenueTable b) {
  return a.status == b.status &&
      a.waiterId == b.waiterId &&
      a.seats == b.seats &&
      a.label == b.label &&
      a.guestCount == b.guestCount;
}

bool _sameOrder(Order a, Order b) {
  if (a.status != b.status ||
      a.waiterId != b.waiterId ||
      a.paymentReference != b.paymentReference ||
      a.paymentMethod != b.paymentMethod ||
      a.cashReceivedPence != b.cashReceivedPence ||
      a.cardPence != b.cardPence ||
      a.tipPence != b.tipPence ||
      a.receiptId != b.receiptId ||
      a.guestCount != b.guestCount ||
      a.printedBy != b.printedBy ||
      a.lines.length != b.lines.length) {
    return false;
  }
  for (var i = 0; i < a.lines.length; i++) {
    if (!_sameLine(a.lines[i], b.lines[i])) return false;
  }
  return true;
}

bool _sameLine(OrderLine a, OrderLine b) {
  return a.id == b.id &&
      a.quantity == b.quantity &&
      a.sentQuantity == b.sentQuantity &&
      a.pickedQuantity == b.pickedQuantity &&
      a.note == b.note &&
      a.name == b.name &&
      a.unitPricePence == b.unitPricePence;
}

OrderLine _keepReady(OrderLine chosen, OrderLine other) {
  if (other.pickedQuantity <= chosen.pickedQuantity) return chosen;
  return chosen.copyWith(pickedQuantity: other.pickedQuantity);
}

bool _sameStock(AlcoholStock a, AlcoholStock b) {
  return a.remainingMillilitres == b.remainingMillilitres &&
      a.bottles == b.bottles &&
      a.receivedMillilitres == b.receivedMillilitres &&
      a.name == b.name;
}

const _knownStaff = [
  Staff(
    id: 'staff-riley',
    name: 'Admin',
    pin: '1011',
    role: StaffRole.admin,
    email: 'riley.quinn@khukuribar.com',
  ),
  Staff(
    id: 'staff-waiter',
    name: 'Manoj',
    pin: '2468',
    role: StaffRole.waiter,
    email: 'waiter@khukuribar.com',
  ),
];

Future<List<Staff>> fetchStaffDirectory(SupabaseClient client) async {
  final rows = await client.from('staff_directory').select().order('name');
  final byEmail = <String, Staff>{
    for (final member in _knownStaff) member.email!: member,
  };
  for (final row in rows) {
    final email = row['email'] as String?;
    if (email == null || !accountPins.containsKey(email)) continue;
    byEmail[email] = _staff(row);
  }
  const order = ['Admin', 'Manoj', 'Waiter'];
  final staff = byEmail.values.toList()
    ..sort((a, b) {
      final aRank = order.indexOf(a.name);
      final bRank = order.indexOf(b.name);
      if (aRank == -1 && bRank == -1) return a.name.compareTo(b.name);
      if (aRank == -1) return 1;
      if (bRank == -1) return -1;
      return aRank.compareTo(bRank);
    });
  return staff;
}

Future<void> signInWithPin(
  SupabaseClient client,
  Staff staff,
  String pin,
) async {
  final email = staff.email;
  if (email == null || email.isEmpty) {
    throw const AuthException('This account has no email.');
  }
  try {
    await client.auth.signInWithPassword(email: email, password: pin);
  } on AuthException {
    await client.auth.signInWithPassword(
      email: email,
      password: legacyPasswordForPin(pin),
    );
  }
}

Future<VenueSnapshot> fetchVenue(SupabaseClient client) async =>
    (await fetchVenueRows(client)).snapshot;

/// Open tickets and today's stock history only. Paid tickets and older
/// movements are never shown on the iPad and grow every night.
Future<({VenueSnapshot snapshot, String signature})> fetchVenueRows(
  SupabaseClient client,
) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day).toUtc();
  final results = await Future.wait<List<Map<String, dynamic>>>([
    client.from('staff').select().order('name'),
    client.from('venue_tables').select().order('number'),
    client
        .from('menu_items')
        .select('*, menu_servings(*)')
        .order('sort_order')
        .order('sort_order', referencedTable: 'menu_servings'),
    client
        .from('orders')
        .select('*, order_lines(*)')
        .inFilter('status', ['pending', 'sentToBar', 'billRequested'])
        .order('created_at')
        .order('id', referencedTable: 'order_lines'),
    client.from('alcohol_stock').select().order('id'),
    client
        .from('stock_movements')
        .select()
        .gte('created_at', today.toIso8601String())
        .order('created_at'),
  ]);
  return (snapshot: _venueFromRows(results), signature: jsonEncode(results));
}

VenueSnapshot _venueFromRows(List<List<Map<String, dynamic>>> results) {
  final [staffRows, tableRows, menuRows, orderRows, stockRows, movementRows] =
      results;
  // Tables removed on the dashboard are kept as hidden rows for old bills.
  final tables = [
    for (final row in tableRows)
      if (row['hidden'] != true) _table(row),
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return VenueSnapshot(
    staff: [for (final row in staffRows) _staff(row)],
    tables: tables,
    menu: [for (final row in menuRows) _menuItem(row)],
    orders: [for (final row in orderRows) _order(row)],
    alcohol: [for (final row in stockRows) _stock(row)],
    movements: [for (final row in movementRows) _movement(row)],
  );
}

Staff _staff(Map<String, dynamic> row) {
  return Staff(
    id: row['id'] as String,
    name: row['name'] as String,
    pin: accountPins[row['email']] ?? '',
    role: row['role'] == 'admin' ? StaffRole.admin : StaffRole.waiter,
    email: row['email'] as String?,
  );
}

VenueTable tableFromRow(Map<String, dynamic> row) => _table(row);

VenueTable _table(Map<String, dynamic> row) {
  final number = row['number'] is int
      ? row['number'] as int
      : int.tryParse('${row['number']}') ?? 0;
  final storedLabel = (row['label'] as String?)?.trim();
  final label = storedLabel == null || storedLabel.isEmpty
      ? '$number'
      : storedLabel;
  final sortOrder =
      row['sort_order'] as int? ??
      (label == '9B' ? 10 : (number >= 10 ? number + 1 : number));
  return VenueTable(
    id: row['id'] as String,
    number: number,
    label: label,
    sortOrder: sortOrder,
    seats: row['seats'] as int,
    status: TableStatus.values.byName(row['status'] as String),
    waiterId: row['waiter_id'] as String?,
    guestCount: row['guest_count'] as int?,
  );
}

MenuItem _menuItem(Map<String, dynamic> row) {
  final servings =
      (row['menu_servings'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .toList()
        ..sort(
          (a, b) => (a['sort_order'] as int).compareTo(b['sort_order'] as int),
        );
  return MenuItem(
    id: row['id'] as String,
    name: row['name'] as String,
    category: row['category'] as String,
    pricePence: row['price_pence'] as int,
    available: row['available'] as bool? ?? true,
    pourMl: row['pour_ml'] as int? ?? 0,
    stockBarcode: row['stock_barcode'] as String?,
    servings: [
      for (final serving in servings)
        MenuServing(
          label: serving['label'] as String,
          pricePence: serving['price_pence'] as int,
          pourMl: serving['pour_ml'] as int? ?? 0,
        ),
    ],
  );
}

Order _order(Map<String, dynamic> row) {
  final lines = (row['order_lines'] as List<dynamic>? ?? [])
      .cast<Map<String, dynamic>>();
  return Order(
    id: row['id'] as String,
    tableId: row['table_id'] as String,
    waiterId: row['waiter_id'] as String,
    status: OrderStatus.values.byName(row['status'] as String),
    lines: [for (final line in lines) _line(line)],
    paymentReference: row['payment_reference'] as String?,
    paymentMethod: switch (row['payment_method']) {
      'cash' => PaymentMethod.cash,
      'card' => PaymentMethod.card,
      'mixed' => PaymentMethod.mixed,
      _ => null,
    },
    cashReceivedPence: row['cash_received_pence'] as int?,
    cardPence: row['card_pence'] as int?,
    tipPence: row['tip_pence'] as int? ?? 0,
    receiptId: row['receipt_id'] as String?,
    guestCount: row['guest_count'] as int?,
    printedBy: row['printed_by'] as String?,
  );
}

OrderLine _line(Map<String, dynamic> row) {
  return OrderLine(
    id: row['id'] as String,
    menuItemId: row['menu_item_id'] as String? ?? '',
    name: row['name'] as String,
    unitPricePence: row['unit_price_pence'] as int,
    quantity: row['quantity'] as int,
    note: row['note'] as String?,
    serving: row['serving'] as String?,
    pourMl: row['pour_ml'] as int? ?? 0,
    stockBarcode: row['stock_barcode'] as String?,
    sentQuantity: row['sent_quantity'] as int? ?? 0,
    pickedQuantity: row['picked_quantity'] as int? ?? 0,
  );
}

AlcoholStock _stock(Map<String, dynamic> row) {
  return AlcoholStock(
    id: row['id'] as String,
    name: row['name'] as String,
    barcode: row['barcode'] as String,
    bottles: row['bottles'] as int,
    receivedMillilitres: row['received_millilitres'] as int,
    remainingMillilitres: row['remaining_millilitres'] as int,
    lastBatchBottles: row['last_batch_bottles'] as int,
    lastBatchMillilitres: row['last_batch_millilitres'] as int,
    lowMillilitres: row['low_millilitres'] as int,
  );
}

StockMovement _movement(Map<String, dynamic> row) {
  return StockMovement(
    id: row['id'] as String,
    barcode: row['barcode'] as String,
    name: row['name'] as String,
    kind: row['kind'] as String,
    millilitres: row['millilitres'] as int,
    bottles: row['bottles'] as int? ?? 0,
    detail: row['detail'] as String? ?? '',
    quantity: row['quantity'] as int? ?? 1,
  );
}

Map<String, dynamic> _tableRow(
  VenueTable table, {
  required bool includeFloor,
  required bool includeGuests,
}) {
  return {
    'id': table.id,
    'number': table.number,
    'seats': table.seats,
    'status': table.status.name,
    'waiter_id': table.waiterId,
    if (includeFloor) 'label': table.label,
    if (includeFloor) 'sort_order': table.sortOrder,
    if (includeGuests) 'guest_count': table.guestCount,
  };
}

Map<String, dynamic> _orderRow(
  Order order, {
  required bool includeMethod,
  required bool includeReceipt,
  bool includeSplit = true,
  bool includeTip = true,
}) {
  final method = order.paymentMethod;
  final split = method == PaymentMethod.mixed;
  return {
    'id': order.id,
    'table_id': order.tableId,
    'waiter_id': order.waiterId,
    'status': order.status.name,
    'payment_reference': order.paymentReference,
    if (includeMethod && method != null && (!split || includeSplit))
      'payment_method': method.name,
    if (includeMethod && split && includeSplit && order.cardPence != null)
      'card_pence': order.cardPence,
    if (includeTip && order.tipPence > 0) 'tip_pence': order.tipPence,
    if (includeMethod && order.cashReceivedPence != null)
      'cash_received_pence': order.cashReceivedPence,
    if (includeReceipt && order.receiptId != null)
      'receipt_id': order.receiptId,
    if (includeReceipt && order.guestCount != null)
      'guest_count': order.guestCount,
    if (includeReceipt && order.printedBy != null)
      'printed_by': order.printedBy,
  };
}

Map<String, dynamic> _lineRow(
  String orderId,
  OrderLine line, {
  required bool includeSent,
  required bool includePicked,
}) {
  return {
    'id': line.id,
    'order_id': orderId,
    'menu_item_id': line.menuItemId.isEmpty ? null : line.menuItemId,
    'name': line.name,
    'unit_price_pence': line.unitPricePence,
    'quantity': line.quantity,
    'note': line.note,
    'serving': line.serving,
    'pour_ml': line.pourMl,
    'stock_barcode': line.stockBarcode,
    if (includeSent) 'sent_quantity': line.sentQuantity,
    if (includePicked) 'picked_quantity': line.pickedQuantity,
  };
}

Map<String, dynamic> _stockRow(AlcoholStock item) {
  return {
    'id': item.id,
    'name': item.name,
    'barcode': item.barcode,
    'bottles': item.bottles,
    'received_millilitres': item.receivedMillilitres,
    'remaining_millilitres': item.remainingMillilitres,
    'last_batch_bottles': item.lastBatchBottles,
    'last_batch_millilitres': item.lastBatchMillilitres,
    'low_millilitres': item.lowMillilitres,
  };
}

Map<String, dynamic> _movementRow(StockMovement movement) {
  return {
    'id': movement.id,
    'barcode': movement.barcode,
    'name': movement.name,
    'kind': movement.kind,
    'millilitres': movement.millilitres,
    'bottles': movement.bottles,
    'detail': movement.detail,
    'quantity': movement.quantity,
  };
}
