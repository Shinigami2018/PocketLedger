import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_ledger/appearance.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/main.dart';
import 'package:pocket_ledger/store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  Future<void> mount(WidgetTester tester, Ledger ledger) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(ledger)],
        child: const PocketLedger(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  Future<void> select(WidgetTester tester, String label) async {
    final option = find.text(label);
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'settings work before the first account and allow switching back to light',
    (t) async {
      final ledger = Ledger(sqlite3.openInMemory());
      addTearDown(ledger.db.close);
      t.view.physicalSize = const Size(320, 620);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await mount(t, ledger);
      await openSettings(t);
      expect(
        Theme.of(t.element(find.text('Settings'))).brightness,
        Brightness.light,
      );
      await select(t, 'Dark');
      expect(
        Theme.of(t.element(find.text('Settings'))).brightness,
        Brightness.dark,
      );
      for (final accent in Accent.values) {
        await select(t, accent.label);
        expect(ledger.readAppearance(), (accent: accent.name, dark: true));
      }
      await select(t, 'Light');
      expect(
        Theme.of(t.element(find.text('Settings'))).colorScheme.primary,
        Accent.slate.seed,
      );
      expect(ledger.accounts(), isEmpty);
    },
  );

  testWidgets(
    'v2 ledger retains accounts and settings survive reopening in dark mode',
    (t) async {
      final dir = Directory.systemTemp.createTempSync('appearance');
      addTearDown(() => dir.deleteSync(recursive: true));
      final path = '${dir.path}/test.db';
      var ledger = Ledger(sqlite3.open(path));
      ledger.saveAccount(name: 'Test wallet', opening: 1700, color: 2);
      ledger.db.execute('DROP TABLE appearance; PRAGMA user_version=2;');
      ledger.db.close();
      ledger = Ledger(sqlite3.open(path));
      expect(ledger.db.userVersion, 3);
      await mount(t, ledger);
      await openSettings(t);
      await select(t, 'Violet');
      await select(t, 'Dark');
      await t.pageBack();
      await t.pumpAndSettle();
      final scheme = Theme.of(t.element(find.text('Total balance')))
          .colorScheme;
      expect(scheme.brightness, Brightness.dark);
      await t.pumpWidget(const SizedBox.shrink());
      ledger.db.close();
      ledger = Ledger(sqlite3.open(path));
      addTearDown(ledger.db.close);
      await mount(t, ledger);
      expect(
        Theme.of(t.element(find.text('Total balance'))).colorScheme,
        scheme,
      );
      expect(ledger.accounts().single.balance, 1700);
      expect(ledger.accounts().single.color, 2);
      await select(t, 'New entry');
      expect(
        Theme.of(t.element(find.text('Quick entry'))).colorScheme.brightness,
        Brightness.dark,
      );
      expect(ledger.readAppearance(), (accent: 'violet', dark: true));
    },
  );

  testWidgets('third-party licenses page opens from settings', (t) async {
    final ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await mount(t, ledger);
    await openSettings(t);
    await select(t, 'Third-party licenses');
    expect(find.text('PocketLedger'), findsOneWidget);
    expect(find.textContaining('commercial use is prohibited'), findsOneWidget);
  });

  testWidgets('EULA page opens from settings and displays terms', (t) async {
    final ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await mount(t, ledger);
    await openSettings(t);
    await select(t, 'End User License Agreement');
    expect(find.text('1. License Grant'), findsOneWidget);
    expect(find.textContaining('permanently erases'), findsOneWidget);
  });
}
