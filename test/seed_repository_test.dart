import 'package:flutter_test/flutter_test.dart';
import 'package:waiter_pos/data/seed_data.dart';
import 'package:waiter_pos/data/seed_repository.dart';
import 'package:waiter_pos/data/supabase_sync.dart';
import 'package:waiter_pos/data/venue_snapshot.dart';
import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';
import 'package:waiter_pos/models/order.dart';
import 'package:waiter_pos/models/status.dart';

void main() {
  test('adding an item seats an empty table and opens a ticket', () {
    final repo = SeedRepository();

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );

    final venue = repo.snapshot;
    final table = venue.tableById('table-1')!;
    final order = venue.openOrderFor('table-1')!;

    expect(table.status, TableStatus.occupied);
    expect(table.waiterId, 'staff-sam');
    expect(order.lines, hasLength(1));
    expect(order.lines.first.name, 'Peroni');
    expect(order.lines.first.quantity, 1);
    expect(order.totalPence, 610);
    expect(order.status, OrderStatus.pending);
  });

  test('deleting an order frees the table', () {
    final repo = SeedRepository();

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    repo.deleteOrder('table-1');

    final table = repo.snapshot.tableById('table-1')!;
    expect(table.status, TableStatus.empty);
    expect(table.waiterId, isNull);
    expect(repo.snapshot.openOrderFor('table-1'), isNull);
    expect(repo.snapshot.orders.single.status, OrderStatus.cancelled);
  });

  test('the same drink stacks quantity on the ticket', () {
    final repo = SeedRepository();

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );

    final line = repo.snapshot.openOrderFor('table-1')!.lines.single;
    expect(line.quantity, 2);
    expect(line.lineTotalPence, 1220);
  });

  test('send, bill, pay, and clean follow the table lifecycle', () {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );

    repo.sendToBar('table-1');
    expect(
      repo.snapshot.openOrderFor('table-1')!.status,
      OrderStatus.sentToBar,
    );

    repo.requestBill('table-1');
    expect(
      repo.snapshot.tableById('table-1')!.status,
      TableStatus.billRequested,
    );

    final orderId = repo.snapshot.openOrderFor('table-1')!.id;
    repo.markPaid('table-1', method: PaymentMethod.cash);
    expect(repo.snapshot.openOrderFor('table-1'), isNull);
    final paid = repo.snapshot.orders.firstWhere(
      (order) => order.id == orderId,
    );
    expect(paid.status, OrderStatus.paid);
    expect(paid.paymentMethod, PaymentMethod.cash);
    final table = repo.snapshot.tableById('table-1')!;
    expect(table.status, TableStatus.empty);
    expect(table.waiterId, isNull);
  });

  test('the floor starts with every table free, including 9B and 11B', () {
    final tables = SeedRepository().snapshot.tables;
    expect(tables.map((table) => table.label), [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9A',
      '9B',
      '10',
      '11',
      '11B',
      '12',
      '13',
      '14',
      '15',
      '16',
    ]);
    expect(tables.every((table) => table.status == TableStatus.empty), isTrue);
    expect(SeedRepository().snapshot.orders, isEmpty);
  });

  test('another waiter can add to a covered table without stealing it', () {
    final repo = SeedRepository();

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-jordan',
      menuItemId: 'menu-madri',
    );

    final table = repo.snapshot.tableById('table-1')!;
    final order = repo.snapshot.openOrderFor('table-1')!;
    expect(table.waiterId, 'staff-sam');
    expect(order.lines.map((line) => line.name), contains('Madri'));
  });

  test('a later round stays on the same ticket', () {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    repo.sendToBar('table-1');

    final sent = repo.snapshot.openOrderFor('table-1')!;
    expect(sent.status, OrderStatus.sentToBar);
    expect(sent.lines.single.sentQuantity, 1);

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-malbec',
      servingLabel: '175ml',
    );

    final again = repo.snapshot.openOrderFor('table-1')!;
    expect(again.id, sent.id);
    expect(again.status, OrderStatus.pending);
    expect(again.lines.first.quantity, 2);
    expect(again.lines.first.sentQuantity, 1);
    expect(again.lines.last.name, 'Malbec · 175ml');
    expect(again.lines.last.sentQuantity, 0);

    repo.sendToBar('table-1');
    final fired = repo.snapshot.openOrderFor('table-1')!;
    expect(fired.id, sent.id);
    expect(fired.status, OrderStatus.sentToBar);
    expect(fired.hasUnsent, isFalse);
    expect(
      fired.lines.every((line) => line.sentQuantity == line.quantity),
      isTrue,
    );
  });

  test('unavailable drinks are not added', () {
    final seed = buildSeedVenue();
    final repo = SeedRepository(
      snapshot: seed.copyWith(
        menu: [
          const MenuItem(
            id: 'menu-off',
            name: 'Off pour',
            category: 'Spirits',
            pricePence: 100,
            available: false,
          ),
          ...seed.menu,
        ],
      ),
    );
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-off',
    );
    expect(repo.snapshot.openOrderFor('table-1'), isNull);
    expect(repo.snapshot.tableById('table-1')!.status, TableStatus.empty);
  });

  test('the printed menu keeps the brief categories and measures', () {
    final categories = SeedRepository().snapshot.categories;
    expect(categories, [
      'Red wine',
      'White wine',
      'Rosé wine',
      'Champagne & sparkling',
      'Beers & ciders',
      'Spirits',
      'Soft drinks',
      'Brandy',
      'Lassi',
      'Mojito — alcohol-free',
      'Additional',
    ]);

    final jack = SeedRepository().snapshot.menuById('menu-jack-daniels')!;
    expect(jack.servings.map((serving) => serving.label), [
      '175ml',
      '250ml',
      'Bottle',
    ]);
    expect(jack.servings.map((serving) => serving.pourMl), [175, 250, 1000]);
    final malbec = SeedRepository().snapshot.menuById('menu-malbec')!;
    expect(malbec.servings.map((serving) => serving.pricePence), [
      550,
      675,
      1795,
    ]);
    final gin = SeedRepository().snapshot.menuById('menu-bombay')!;
    expect(gin.servings.map((serving) => serving.label), ['25ml', '50ml']);
    expect(
      SeedRepository().snapshot.menu.map((item) => item.name),
      containsAll([
        'Moët & Chandon',
        'Glenfiddich 12',
        'Courvoisier VS',
        'Mango lassi',
        'Virgin mint',
      ]),
    );
  });

  test('three bottles and three litres are one litre each', () {
    const math = BottleMath(bottles: 3, totalMillilitres: 3000);
    expect(math.millilitresPerBottle, 1000);
    expect(math.remainderMillilitres, 0);
    expect(math.servesOf(25), 120);
    expect(math.servesOf(50), 60);
    expect(describeDelivery(math), [
      'Each bottle: 1 L (1000 ml)',
      'This delivery: 3 bottles · 3 L',
      '25ml serves: 120',
      '50ml serves: 60',
    ]);

    const uneven = BottleMath(bottles: 3, totalMillilitres: 2000);
    expect(uneven.millilitresPerBottle, 666);
    expect(uneven.remainderMillilitres, 2);
    expect(
      describeEachBottle(uneven),
      'Each bottle: 666 ml, with 2 ml left over',
    );
  });

  test('three litres of Jack Daniel\'s fall by a 175ml and a 250ml glass', () {
    final repo = SeedRepository();
    repo.receiveAlcohol(
      name: "Jack Daniel's",
      barcode: jackDanielsBarcode,
      bottles: 3,
      totalMillilitres: 3000,
    );

    final received = repo.snapshot.alcoholByBarcode(jackDanielsBarcode)!;
    final jackMeasures = measuresForBarcode(
      repo.snapshot.menu,
      jackDanielsBarcode,
    );
    expect(stockSummary(received, jackMeasures), [
      'On hand: 3 L',
      'Bottles left: 3',
      'Each bottle: 1 L (1000 ml)',
      'Last delivery: 3 bottles · 3 L',
      'Serves left: 17 × 175ml · 12 × 250ml · 3 × bottle',
    ]);

    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-riley',
      menuItemId: 'menu-jack-daniels',
      servingLabel: '175ml',
    );
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-riley',
      menuItemId: 'menu-jack-daniels',
      servingLabel: '250ml',
    );

    final order = repo.snapshot.openOrderFor('table-1')!;
    expect(order.lines.map((line) => line.name), [
      "Jack Daniel's · 175ml",
      "Jack Daniel's · 250ml",
    ]);
    expect(order.lines.first.unitPricePence, 750);
    expect(
      repo.snapshot.alcoholByBarcode(jackDanielsBarcode)!.remainingMillilitres,
      2575,
    );
    expect(
      bottlesLeftLabel(repo.snapshot.alcoholByBarcode(jackDanielsBarcode)!),
      'Bottles left: 2 + 0.575 L',
    );
    expect(
      endOfDaySheets(
        repo.snapshot.alcohol,
        repo.snapshot.movements,
      ).single.lines,
      [
        'In today: 3 bottles · 3 L',
        'Sold: 1 × 175ml · 1 × 250ml',
        'Sold in total: 0.425 L',
        'Left in the store: 2.575 L',
      ],
    );

    repo.setLineQuantity(
      orderId: order.id,
      lineId: order.lines.first.id,
      quantity: 0,
    );
    expect(
      repo.snapshot.alcoholByBarcode(jackDanielsBarcode)!.remainingMillilitres,
      2750,
    );
  });

  test('a second delivery averages the bottle size', () {
    final repo = SeedRepository();
    repo.receiveAlcohol(
      name: "Jack Daniel's",
      barcode: '0082184091148',
      bottles: 3,
      totalMillilitres: 3000,
    );
    repo.receiveAlcohol(
      name: "Jack Daniel's",
      barcode: jackDanielsBarcode,
      bottles: 1,
      totalMillilitres: 700,
    );

    final stock = repo.snapshot.alcoholByBarcode(jackDanielsBarcode)!;
    expect(stock.bottles, 4);
    expect(stock.receivedMillilitres, 3700);
    expect(stock.remainingMillilitres, 3700);
    expect(stockSummary(stock), contains('Average bottle: 0.925 L (925 ml)'));
    expect(stockSummary(stock), contains('Each bottle: 0.7 L (700 ml)'));
  });

  test('a 50ml gin takes 50ml off the low Bombay Sapphire', () {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-bombay',
      servingLabel: '50ml',
    );
    expect(
      repo.snapshot.alcoholByBarcode(bombayBarcode)!.remainingMillilitres,
      130,
    );
  });

  test('a spirit measure is required before it hits the ticket', () {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-jack-daniels',
    );
    expect(repo.snapshot.openOrderFor('table-1'), isNull);
  });

  test('a slower server copy keeps a drink that was just tapped', () {
    final acked = _venue([
      _ticket([_line('line-1', 1)]),
    ]);
    final local = _venue([
      _ticket([_line('line-1', 2), _line('line-2', 1)]),
    ]);
    final remote = _venue([
      _ticket([_line('line-1', 1)]),
    ]);

    final merged = mergeUnpushedOrders(
      acked: acked,
      local: local,
      remote: remote,
      keepRecentEcho: false,
    );

    final lines = merged.openOrderFor('table-1')!.lines;
    expect(lines.map((line) => line.id), ['line-1', 'line-2']);
    expect(lines.first.quantity, 2);
    expect(lines.last.quantity, 1);
  });

  test('a drink added on another till still arrives', () {
    final shared = _ticket([_line('line-1', 1)]);
    final remote = _venue([
      _ticket([_line('line-1', 1), _line('line-other', 1)]),
    ]);

    final merged = mergeUnpushedOrders(
      acked: _venue([shared]),
      local: _venue([shared]),
      remote: remote,
      keepRecentEcho: false,
    );

    expect(merged.openOrderFor('table-1')!.lines.map((line) => line.id), [
      'line-1',
      'line-other',
    ]);
  });
}

VenueSnapshot _venue(List<Order> orders) {
  return VenueSnapshot(
    staff: const [],
    tables: const [],
    menu: const [],
    orders: orders,
    alcohol: const [],
  );
}

Order _ticket(List<OrderLine> lines) {
  return Order(
    id: 'ord-1',
    tableId: 'table-1',
    waiterId: 'staff-sam',
    status: OrderStatus.pending,
    lines: lines,
  );
}

OrderLine _line(String id, int quantity) {
  return OrderLine(
    id: id,
    menuItemId: 'menu-peroni',
    name: 'Peroni',
    unitPricePence: 610,
    quantity: quantity,
  );

  test('editing a drink renames and reprices it on open tickets', () async {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-jack-daniels',
      servingLabel: '250ml',
    );

    final error = await repo.saveMenuItem(
      id: 'menu-jack-daniels',
      name: 'JD',
      pricePence: 0,
      servingPrices: {'175ml': 800, '250ml': 1000, 'Bottle': 3500},
    );

    expect(error, isNull);
    final item = repo.snapshot.menuById('menu-jack-daniels')!;
    expect(item.name, 'JD');
    expect(item.pricePence, 800);
    expect(item.servings.map((serving) => serving.pricePence), [
      800,
      1000,
      3500,
    ]);
    final line = repo.snapshot.openOrderFor('table-1')!.lines.single;
    expect(line.name, 'JD · 250ml');
    expect(line.unitPricePence, 1000);
  });

  test('editing one ticket line leaves the menu alone', () {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );
    final order = repo.snapshot.openOrderFor('table-1')!;

    repo.editLine(
      orderId: order.id,
      lineId: order.lines.single.id,
      name: 'Peroni (staff)',
      unitPricePence: 300,
    );

    final line = repo.snapshot.openOrderFor('table-1')!.lines.single;
    expect(line.name, 'Peroni (staff)');
    expect(line.unitPricePence, 300);
    expect(repo.snapshot.menuById('menu-peroni')!.pricePence, 610);
  });

  test('deleting a drink takes it off the menu but not off tickets', () async {
    final repo = SeedRepository();
    repo.addItem(
      tableId: 'table-1',
      waiterId: 'staff-sam',
      menuItemId: 'menu-peroni',
    );

    final message = await repo.deleteMenuItem('menu-peroni');

    expect(message, 'Peroni was deleted from the menu.');
    expect(repo.snapshot.menuById('menu-peroni'), isNull);
    expect(repo.snapshot.openOrderFor('table-1')!.lines.single.name, 'Peroni');
  });
}
