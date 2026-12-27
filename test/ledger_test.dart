import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a single transfer survives closing and reopening both ledgers', () {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/test.db';
    var ledger = Ledger(sqlite3.open(path));
    final a = ledger.saveAccount(name: 'Bank', opening: 10000);
    final b = ledger.saveAccount(name: 'Cash');
    ledger.saveEntry(
      source: a,
      target: b,
      kind: 'Transfer',
      amount: 1234,
      date: '2026-12-28',
    );
    ledger.db.close();
    ledger = Ledger(sqlite3.open(path));
    addTearDown(ledger.db.close);
    expect(ledger.accounts().map((a) => a.balance), [8766, 1234]);
    expect(ledger.history(a).single.id, ledger.history(b).single.id);
  });

  late Ledger ledger;
  late String a, b;
  setUp(() {
    ledger = Ledger(sqlite3.openInMemory());
    addTearDown(ledger.db.close);
    a = ledger.saveAccount(name: 'First', opening: 10000);
    b = ledger.saveAccount(name: 'Second');
  });
  test('aborted transfer rolls back the inserted row', () {
    ledger.db.execute(
      "CREATE TRIGGER fail AFTER INSERT ON entries BEGIN SELECT RAISE(FAIL,'interrupted'); END",
    );
    expect(
      () => ledger.saveEntry(
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 500,
        date: '2026-01-31',
      ),
      throwsA(isA<SqliteException>()),
    );
    expect(ledger.accounts().map((a) => a.balance), [10000, 0]);
    expect(ledger.history(a), isEmpty);
  });
  test(
    'backdated edits and deletes refresh running balances on both sides',
    () {
      ledger.saveEntry(
        source: a,
        kind: 'Expense',
        amount: 200,
        date: '2026-02-01',
      );
      ledger.saveEntry(
        source: a,
        kind: 'Income',
        amount: 100,
        date: '2026-01-01',
      );
      final id = ledger.saveEntry(
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 500,
        date: '2026-02-01',
      );
      expect(ledger.history(a).map((e) => e.balance), [10100, 9900, 9400]);
      ledger.saveEntry(
        id: id,
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 300,
        date: '2026-01-31',
      );
      expect(ledger.history(a).map((e) => e.balance), [10100, 9800, 9600]);
      expect(ledger.history(b).single.balance, 300);
      expect(
        () => ledger.saveAccount(id: b, name: 'New', currency: 'USD'),
        throwsFormatException,
      );
      ledger.revertEntry(id);
      ledger.deleteAccount(b);
      ledger.saveAccount(id: a, name: 'New', opening: 2000);
      expect(ledger.accounts().single.balance, 1900);
      expect(ledger.history(a).last.balance, 1900);
    },
  );
  test('exact amounts and transfer restrictions', () {
    expect(parseMoney('0.01') + parseMoney('0.2'), 21);
    expect(money(-1), '-0.01');
    expect(() => parseMoney('0.001'), throwsFormatException);
    final usd = ledger.saveAccount(name: 'Dollar', currency: 'USD');
    for (final target in [a, null, usd]) {
      expect(
        () => ledger.saveEntry(
          source: a,
          target: target,
          kind: 'Transfer',
          amount: 100,
          date: '2026-01-01',
        ),
        throwsFormatException,
      );
    }
    expect(
      () => ledger.saveEntry(
        source: a,
        kind: 'Expense',
        amount: 0,
        date: '2026-02-28',
      ),
      throwsFormatException,
    );
    expect(
      () => ledger.saveEntry(
        source: a,
        kind: 'Income',
        amount: 100,
        date: '2026-02-30',
      ),
      throwsFormatException,
    );
  });
}
