import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/statement.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
    'Unicode text is preserved by CSV and unsupported PDF text is flagged',
    () async {
      final ledger = Ledger(sqlite3.openInMemory());
      addTearDown(ledger.db.close);
      ledger.saveAccount(name: 'নগদ');
      final statement = Statement(ledger.accounts().single, []);
      expect(utf8.decode(statement.csv()), contains('নগদ'));
      await expectLater(statement.pdf(), throwsFormatException);
    },
  );
  test('monthly statements carry earlier activity into opening and preserve running totals', () async {
    final ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    final id = ledger.saveAccount(name: 'Test bank', opening: 20000);
    ledger.saveEntry(
      source: id,
      kind: 'Income',
      amount: 500,
      date: '2026-01-31',
    );
    ledger.saveEntry(
      source: id,
      kind: 'Expense',
      amount: 101,
      date: '2026-02-01',
      note: '=1,"coffee"',
    );
    ledger.saveEntry(
      source: id,
      kind: 'Expense',
      amount: 299,
      date: '2026-02-28',
      category: 'Dining',
    );
    ledger.saveEntry(
      source: id,
      kind: 'Expense',
      amount: 300,
      date: '2026-03-01',
    );
    final s = Statement(
      ledger.accounts().single,
      ledger.history(id),
      start: '2026-02-01',
      end: '2026-02-28',
    );
    expect(s.opening, 20500);
    expect(s.closing, 20100);
    expect(s.search('DINING').single.balance, 20100);
    final csv = utf8.decode(s.csv());
    expect(csv, contains('"-1.01","203.99"'));
    expect(
      csv,
      contains(
        "'=1,"
        '""coffee""',
      ),
    );
    expect(csv, contains('"201.00"'));
    expect(csv, isNot(contains('2026-03-01')));
    final bytes = await s.pdf();
    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    if (Platform.environment.containsKey('SAVE_SAMPLE')) {
      File('build/sample.pdf').writeAsBytesSync(bytes);
      File('build/sample.csv').writeAsStringSync(csv);
    }
  });
}
