import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/main.dart';
import 'package:pocket_ledger/store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Ledger ledger;
  late String bank, wallet;
  setUp(() {
    ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    bank = ledger.saveAccount(name: 'Checking', opening: 100000);
    wallet = ledger.saveAccount(
      name: 'Cash jar',
      type: 'Cash',
      opening: 5000,
      color: 1,
      icon: 2,
    );
  });

  Future<void> mount(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(ledger)],
        child: const PocketLedger(),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    final f = find.text(label).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> start(WidgetTester t, String kind, String amount) async {
    await tap(t, 'New entry');
    await tap(t, kind);
    await t.enterText(find.byKey(const ValueKey('entry-amount')), amount);
    await t.pumpAndSettle();
  }

  testWidgets(
    'quick entry updates balances and activity for all three actions offline',
    (t) async {
      await mount(t);
      expect(find.text('BDT 1,050.00'), findsOneWidget);
      await start(t, 'Income', '40');
      await tap(t, 'Salary');
      await t.enterText(find.byKey(const ValueKey('entry-note')), 'Payday');
      await tap(t, 'Save entry');
      expect(find.text('BDT 1,090.00'), findsOneWidget);
      expect(find.text('Payday'), findsOneWidget);
      expect(ledger.history(bank).single.category, 'Salary');
      await start(t, 'Expense', '5.25');
      await tap(t, 'Save entry');
      expect(find.text('BDT 1,084.75'), findsOneWidget);
      expect(ledger.history(bank).last.balance, 103475);
      await start(t, 'Transfer', '10.50');
      await tap(t, 'To');
      await tap(t, 'Cash jar');
      await tap(t, 'Save entry');
      expect(find.text('BDT 1,084.75'), findsOneWidget);
      expect(find.text('Checking to Cash jar'), findsOneWidget);
      expect(find.text('BDT 1,024.25'), findsOneWidget);
      expect(find.text('BDT 60.50'), findsOneWidget);
      expect(ledger.history(wallet).single.balance, 6050);
      expect(ledger.history(bank).last.balance, 102425);
      expect(ledger.recent(), hasLength(3));
      await start(t, 'Expense', '99.00');
      await t.tap(find.byTooltip('Cancel'));
      await t.pumpAndSettle();
      expect(ledger.recent(), hasLength(3));
      expect(find.text('BDT 1,084.75'), findsOneWidget);
    },
  );

  testWidgets(
    'invalid amount with an open keyboard can be corrected without a duplicate write',
    (t) async {
      await mount(t);
      await start(t, 'Expense', '0');
      t.view.viewInsets = const FakeViewPadding(bottom: 310);
      await t.pumpAndSettle();
      await tap(t, 'Save entry');
      expect(find.text('Enter a positive amount.'), findsOneWidget);
      expect(ledger.recent(), isEmpty);
      await t.enterText(find.byKey(const ValueKey('entry-amount')), '7.50');
      await tap(t, 'Save entry');
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(ledger.recent().single.amount, 750);
      expect(find.text('BDT 1,042.50'), findsOneWidget);
    },
  );

  testWidgets(
    'currency switch clears destination and limits available transfers',
    (t) async {
      final usd = ledger.saveAccount(
        name: 'Travel',
        currency: 'USD',
        opening: 4025,
      );
      await mount(t);
      expect(find.text('BDT 1,050.00'), findsOneWidget);
      expect(find.text('USD 40.25'), findsOneWidget);
      await start(t, 'Transfer', '5');
      await tap(t, 'To');
      await tap(t, 'Cash jar');
      await tap(t, 'Checking · BDT');
      await tap(t, 'Travel · USD');
      expect(
        find.text('Add another account in this currency to transfer funds.'),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save entry'),
            )
            .onPressed,
        isNull,
      );
      await tap(t, 'Expense');
      await tap(t, 'Save entry');
      expect(ledger.history(usd).single.balance, 3525);
      expect(find.text('USD 35.25'), findsOneWidget);
      expect(find.text('BDT 1,050.00'), findsOneWidget);
    },
  );

  test(
    'recency, single transfers, deletion and reversal agree with totals',
    () {
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(ledger)],
      );
      addTearDown(container.dispose);
      final store = container.read(accountsProvider.notifier);
      for (int i = 0; i < 12; i++) {
        store.write(
          (db) => db.saveEntry(
            source: bank,
            kind: 'Income',
            amount: 100,
            date: '2026-02-01',
            note: 'Row $i',
          ),
        );
      }
      store.write(
        (db) => db.saveEntry(
          source: bank,
          kind: 'Expense',
          amount: 50,
          date: '2026-01-01',
        ),
      );
      store.write(
        (db) => db.saveEntry(
          source: bank,
          target: wallet,
          kind: 'Transfer',
          amount: 500,
          date: '2026-02-01',
        ),
      );
      final feed = container.read(recentProvider);
      expect(feed, hasLength(10));
      expect(feed.first.kind, 'Transfer');
      expect(feed[1].note, 'Row 11');
      expect(feed.last.note, 'Row 3');
      expect(container.read(totalsProvider), {'BDT': 106150});
      store.write((db) => db.deleteEntry(feed[1].id));
      expect(container.read(recentProvider)[1].note, 'Row 10');
      expect(container.read(totalsProvider), {'BDT': 106150});
      store.write((db) => db.revertEntry(feed[2].id));
      expect(container.read(totalsProvider), {'BDT': 106050});
    },
  );

  testWidgets(
    'pull down refreshes totals and activity and account cards open ledgers',
    (t) async {
      await mount(t);
      ledger.saveEntry(
        source: wallet,
        kind: 'Expense',
        amount: 1234,
        date: '2026-02-01',
        note: 'Lunch',
      );
      await t.drag(find.text('Total balance'), const Offset(0, 450));
      await t.pumpAndSettle();
      expect(find.text('BDT 1,037.66'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      await tap(t, 'Cash jar');
      expect(find.text('BDT 37.66'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
    },
  );
}
