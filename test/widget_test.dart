import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:waiter_pos/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('login is the starting route', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    expect(find.text("Who's on shift?"), findsOneWidget);
    expect(find.textContaining('Demo mode'), findsOneWidget);
  });

  testWidgets('a waiter can open a table and add a drink', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();

    expect(find.text('Tejendra'), findsNothing);
    await tester.tap(find.text('Manoj').first);
    await tester.pump();

    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Floor'), findsWidgets);
    expect(find.text('Table 5'), findsOneWidget);

    await tester.tap(find.text('Table 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Seat table'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Table 1'), findsWidgets);
    expect(find.text('Menu'), findsWidgets);

    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    expect(find.text('Peroni'), findsWidgets);
    expect(find.text('£6.10'), findsWidgets);
    expect(find.text('Send to bar'), findsOneWidget);
    expect(find.text('Alcohol stock'), findsNothing);

    final menuNav = find.byKey(const ValueKey('nav-menu'));
    await tester.ensureVisible(menuNav);
    await tester.tap(menuNav);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.scrollUntilVisible(
      find.text('Mango lassi'),
      400,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Mango lassi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Virgin mint'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Virgin mint'), findsOneWidget);
    expect(find.text('Edit'), findsWidgets);
  });

  testWidgets('on a phone the menu shows what is already picked', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Table 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Seat table'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Picked so far: nothing yet'), findsOneWidget);

    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    expect(find.text('Picked so far · 1 drink · £6.10'), findsOneWidget);
    expect(find.text('1 × Peroni'), findsOneWidget);
    expect(find.text('×1'), findsOneWidget);
    expect(find.text('Basket (1)'), findsOneWidget);

    await tester.tap(find.text('View basket'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('picked-bar')), findsNothing);
  });

  testWidgets('cash payment shows the change and clears the table', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Table 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Seat table'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('take-payment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pay-cash')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('cash-received')), '10');
    await tester.pump();
    expect(find.text('Change to give: £3.90'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cash-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Paid in cash. Change to give: £3.90'), findsOneWidget);
    expect(find.byKey(const ValueKey('basket-empty')), findsOneWidget);
  });

  testWidgets('a tip is added on top of the bill before cash', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('nav-takeaway')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-takeaway')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('take-payment')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('tip-amount')), '1');
    await tester.pump();
    expect(find.text('To pay £7.10 · bill £6.10 + tip £1.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pay-cash')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('cash-received')), '10');
    await tester.pump();
    expect(find.text('Change to give: £2.90'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cash-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Paid in cash. Change to give: £2.90'), findsOneWidget);
  });

  testWidgets('a bill can be split between cash and card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('nav-takeaway')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-takeaway')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('take-payment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pay-split')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('split-cash')), '3');
    await tester.pump();
    expect(
      find.text('Card: £3.10. Type £3.10 into the SumUp machine.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('split-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Paid £3.00 cash + £3.10 card.'), findsOneWidget);
    expect(find.byKey(const ValueKey('basket-empty')), findsOneWidget);
  });

  testWidgets('a prepared bill can be printed again', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('nav-takeaway')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-takeaway')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    expect(find.text('Prepare bill'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('prepare-bill')));
    await tester.pumpAndSettle();
    expect(find.text('Print bill again'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('prepare-bill')));
    await tester.pumpAndSettle();
    expect(find.text('Print bill again'), findsOneWidget);
  });

  testWidgets('a waiter can open a takeaway and it stays off the floor', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();
    await tester.tap(find.text('Manoj').first);
    await tester.pump();
    for (final digit in ['2', '4', '6', '8']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const ValueKey('nav-takeaway')));
    await tester.pumpAndSettle();
    expect(find.text('No takeaway orders'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('new-takeaway')));
    await tester.pumpAndSettle();
    expect(find.text('Takeaway 1'), findsOneWidget);

    await tester.ensureVisible(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Beers & ciders'));
    await tester.pump();
    await tester.tap(find.text('Peroni'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('nav-takeaway')));
    await tester.pumpAndSettle();
    expect(find.text('Takeaway 1'), findsOneWidget);
    expect(find.text('1 drink · Manoj'), findsOneWidget);

    await tester.tap(find.text('Floor').first);
    await tester.pumpAndSettle();
    expect(find.text('Takeaway 1'), findsNothing);
  });

  testWidgets('an admin can book in three litres of Jack Daniel\'s', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: WaiterApp()));
    await tester.pump();

    expect(find.text('Sanjay'), findsNothing);
    await tester.tap(find.text('Admin').first);
    await tester.pump();

    for (final digit in ['1', '0', '1', '1']) {
      await tester.tap(find.byKey(ValueKey('pin-$digit')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Alcohol stock'), findsWidgets);
    expect(find.text('Bombay Sapphire'), findsWidgets);

    await tester.tap(find.text("Jack Daniel's").first);
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('alcohol-bottles')), '3');
    await tester.enterText(find.byKey(const ValueKey('alcohol-litres')), '3');
    await tester.pump();

    expect(find.text('Each bottle: 1 L (1000 ml)'), findsOneWidget);
    expect(find.text('175ml serves: 17'), findsOneWidget);
    expect(find.text('250ml serves: 12'), findsOneWidget);

    await tester.tap(find.text('Add to stock'));
    await tester.pump();

    expect(find.text('On hand: 3 L'), findsOneWidget);
    expect(find.text('Bottles left: 3'), findsOneWidget);
    expect(
      find.text('Serves left: 17 × 175ml · 12 × 250ml · 3 × bottle'),
      findsOneWidget,
    );

    await tester.tap(find.text('Floor'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Table 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Seat table'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.ensureVisible(find.text('Spirits'));
    await tester.pump();
    await tester.tap(find.text('Spirits'));
    await tester.pump();
    await tester.ensureVisible(find.text("Jack Daniel's"));
    await tester.pump();
    expect(find.text('175ml £7.50'), findsNothing);
    await tester.tap(find.text("Jack Daniel's"));
    await tester.pump();
    await tester.ensureVisible(find.text('175ml £7.50'));
    await tester.pump();
    await tester.tap(find.text('175ml £7.50'));
    await tester.pump();
    await tester.tap(find.text('250ml £9.50'));
    await tester.pump();

    await tester.tap(find.text('Alcohol stock'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('end-of-day')));
    await tester.pump();

    expect(find.text('Sold: 1 × 175ml · 1 × 250ml'), findsOneWidget);
    expect(find.text('Sold in total: 0.425 L'), findsOneWidget);
    expect(find.text('Left in the store: 2.575 L'), findsOneWidget);
  });
}
