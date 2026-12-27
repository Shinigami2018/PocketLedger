import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/main.dart';
import 'package:pocket_ledger/monthly_report.dart';
import 'package:pocket_ledger/store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  final month = monthOf(DateTime.now());
  final last = monthOf(month, -1);
  late Ledger db;
  late String bank;
  setUp(() {
    db = Ledger(sqlite3.openInMemory());
    addTearDown(db.db.close);
    bank = db.saveAccount(name: 'Test bank', opening: 100000);
    db.saveAccount(name: 'Wallet', opening: 4000, currency: 'USD');
  });

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const PocketLedger(),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Analytics'));
  }

  testWidgets(
    'month navigation, trend selection and empty currency remain independent',
    (t) async {
      db.saveEntry(
        source: bank,
        kind: 'Expense',
        amount: 1200,
        date: day(last),
        category: 'Dining',
      );
      db.saveEntry(
        source: bank,
        kind: 'Expense',
        amount: 2400,
        date: day(month),
        category: 'Rent',
      );
      await open(t);
      expect(find.text('BDT 964.00'), findsOneWidget);
      expect(
        find.text('100.0% more than ${DateFormat.MMM().format(last)}'),
        findsOneWidget,
      );
      await tap(t, find.byTooltip('Next month'));
      expect(find.text('No expenses recorded this month.'), findsOneWidget);
      expect(find.text('964.00'), findsOneWidget);
      await tap(t, find.byTooltip('Previous month'));
      await tap(t, find.text(DateFormat.MMM().format(last)));
      expect(find.text('BDT 988.00'), findsOneWidget);
      await tap(t, find.text(DateFormat.yMMMM().format(last)));
      await tap(t, find.text('This month'));
      expect(find.text(DateFormat.yMMMM().format(month)), findsOneWidget);
      await tap(t, find.byTooltip('Choose currency'));
      await tap(t, find.text('USD'));
      expect(find.text('USD 40.00'), findsOneWidget);
      expect(find.text('No expenses recorded this month.'), findsOneWidget);
    },
  );

  testWidgets('top five can expand and open only matching expense details', (
    t,
  ) async {
    for (final (i, c) in [
      'Rent',
      'Bills',
      'Dining',
      'Groceries',
      'Entertainment',
      'Travel',
    ].indexed) {
      db.saveEntry(
        source: bank,
        kind: 'Expense',
        amount: (6 - i) * 100,
        date: day(month),
        category: c,
        note: 'Sample $c',
      );
    }
    await open(t);
    expect(find.text('Travel'), findsNothing);
    expect(find.text('28.6%'), findsOneWidget);
    await tap(t, find.text('Show all 6 categories'));
    await tap(t, find.text('Travel'));
    expect(find.text('Sample Travel'), findsOneWidget);
    expect(find.text('Sample Rent'), findsNothing);
    expect(find.text('Test bank'), findsNothing);
    expect(find.textContaining('Test bank'), findsOneWidget);
    await tap(t, find.byTooltip('Close'));
    await tap(t, find.text('Show top 5'));
    expect(find.text('Travel'), findsNothing);
  });
}
