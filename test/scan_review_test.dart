import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/main.dart';
import 'package:pocket_ledger/scanner.dart';
import 'package:pocket_ledger/slip.dart';
import 'package:pocket_ledger/store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Ledger ledger;
  late String wallet;
  setUp(() {
    ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    ledger.saveAccount(name: 'Bank', opening: 50000);
    wallet = ledger.saveAccount(name: 'Wallet');
  });
  Future<void> tap(WidgetTester t, String text) async {
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t, ScanReader read) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(ledger),
          scannerProvider.overrideWithValue(read),
        ],
        child: const PocketLedger(),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'New entry');
    await tap(t, 'Scan slip');
  }

  Scan fake(List<SlipLine> lines) => (
    preview: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
    ),
    draft: parseSlip(lines),
  );

  testWidgets('cancel picker and review without any writes', (t) async {
    await open(
      t,
      (source) async => source == ImageSource.camera
          ? null
          : fake(const [SlipLine('TOTAL 50.00', .96)]),
    );
    await tap(t, 'Take a photo');
    expect(find.text('Quick entry'), findsOneWidget);
    await tap(t, 'Scan slip');
    await tap(t, 'Choose from gallery');
    expect(find.text('Review slip'), findsOneWidget);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.text('Quick entry'), findsOneWidget);
    expect(ledger.recent(), isEmpty);
    expect(ledger.accounts().first.balance, 50000);
  });

  testWidgets(
    'receipt corrections, selected account and explicit confirmation create just one entry',
    (t) async {
      await open(
        t,
        (source) async => fake(const [
          SlipLine('Amber Cafe', .97),
          SlipLine('Date 27/12/2026', .91),
          SlipLine('Total BDT 215.00', .95),
        ]),
      );
      await tap(t, 'Choose from gallery');
      expect(find.text('215.00'), findsOneWidget);
      expect(find.text('Dining'), findsOneWidget);
      expect(find.text('Amber Cafe'), findsOneWidget);
      expect(ledger.recent(), isEmpty);
      await t.enterText(find.byKey(const ValueKey('entry-amount')), '250.00');
      await tap(t, 'Bank · BDT');
      await tap(t, 'Wallet · BDT');
      await t.enterText(find.byKey(const ValueKey('entry-note')), 'New Cafe');
      await tap(t, 'Confirm entry');
      expect(find.text('Quick entry'), findsNothing);
      expect(ledger.recent().single.note, 'New Cafe');
      expect(ledger.history(wallet).single.date, '2026-12-27');
      expect(ledger.history(wallet).single.change, -25000);
      expect(
        ledger.db
            .select('SELECT parsed_via_ocr,receipt_uri FROM entries')
            .single
            .values,
        [1, null],
      );
    },
  );

  testWidgets(
    'low confidence payslip needs manual amount and can be confirmed as income',
    (t) async {
      await open(
        t,
        (source) async => fake(const [
          SlipLine('Payslip', .99),
          SlipLine('Net pay 5000', .75),
        ]),
      );
      await tap(t, 'Take a photo');
      expect(find.textContaining('Enter the amount manually'), findsOneWidget);
      expect(find.text('5000.00'), findsNothing);
      await tap(t, 'Confirm entry');
      expect(ledger.recent(), isEmpty);
      await t.enterText(find.byKey(const ValueKey('entry-amount')), '4000');
      await tap(t, 'Confirm entry');
      expect(ledger.recent().single.kind, 'Income');
      expect(ledger.recent().single.category, 'Salary');
      expect(ledger.accounts().first.balance, 450000);
    },
  );
}
