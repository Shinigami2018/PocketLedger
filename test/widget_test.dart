import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/main.dart';
import 'package:pocket_ledger/store.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  testWidgets(
    'editing an incoming transfer preserves its direction and reverting restores both accounts',
    (tester) async {
      final ledger = Ledger(sqlite3.openInMemory());
      addTearDown(ledger.db.close);
      final a = ledger.saveAccount(name: 'Bank', opening: 10000);
      final b = ledger.saveAccount(name: 'Wallet');
      ledger.saveEntry(
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 2000,
        date: '2026-02-01',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(ledger)],
          child: const PocketLedger(),
        ),
      );
      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Wallet');
      await tap('From Bank');
      await tester.enterText(find.byType(TextField).first, '25.55');
      await tap('Save entry');
      expect(find.text('BDT 25.55'), findsOneWidget);
      expect(ledger.accounts().map((a) => a.balance), [7445, 2555]);
      await tap('From Bank');
      await tap('Revert entry');
      await tap('Revert');
      expect(ledger.accounts().map((a) => a.balance), [10000, 0]);
      expect(find.text('BDT 0.00'), findsOneWidget);
    },
  );

  testWidgets('create a cash account, add an expense, search and edit it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(ledger)],
        child: const PocketLedger(),
      ),
    );
    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Add account');
    await tester.enterText(find.byType(TextField).first, 'Cash jar');
    await tester.enterText(find.byType(TextField).last, '100');
    await tap('Save account');
    await tap('Cash jar');
    await tap('New entry');
    await tester.enterText(find.byType(TextField).first, '7.50');
    await tester.enterText(find.byType(TextField).last, 'Tea');
    await tap('Save entry');
    expect(find.text('BDT 92.50'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Coffee');
    await tester.pumpAndSettle();
    expect(find.text('No matching entries.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Tea');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tea').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '5');
    await tap('Save entry');
    expect(find.text('BDT 95.00'), findsOneWidget);
  });
}
