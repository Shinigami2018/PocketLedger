import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/statement.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Ledger db;
  late String a, b;
  setUp(() {
    db = Ledger(sqlite3.openInMemory());
    addTearDown(db.db.close);
    a = db.saveAccount(name: 'A', opening: 10000);
    b = db.saveAccount(name: 'B', opening: 20000);
  });
  test(
    'upgrade existing ledger and delete transfer without changing balances',
    () {
      db.db.execute('DROP TABLE adjustments; PRAGMA user_version=1;');
      final id = db.saveEntry(
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 2500,
        date: '2026-01-31',
      );
      db = Ledger(db.db);
      db.deleteEntry(id);
      db = Ledger(db.db);
      expect(db.history(a), isEmpty);
      expect(db.history(b), isEmpty);
      expect(db.accounts().map((x) => x.balance), [7500, 22500]);
      db.saveEntry(source: a, kind: 'Income', amount: 500, date: '2026-02-01');
      expect(db.history(a).single.balance, 8000);
      final s = Statement(
        db.accounts().first,
        db.history(a),
        start: '2026-02-01',
      );
      expect(s.opening, 7500);
      expect(s.closing, 8000);
    },
  );
  test('delete account directly with outgoing and incoming transfers', () {
    db.saveEntry(
      source: a,
      target: b,
      kind: 'Transfer',
      amount: 2500,
      date: '2026-01-31',
    );
    db.saveEntry(
      source: b,
      target: a,
      kind: 'Transfer',
      amount: 200,
      date: '2026-02-01',
    );
    db.saveEntry(source: a, kind: 'Expense', amount: 100, date: '2026-01-01');
    db.deleteAccount(a);
    expect(db.accounts().single.balance, 22300);
    expect(db.history(b).map((e) => e.balance), [22500, 22300]);
    expect(db.db.select('PRAGMA foreign_key_check'), isEmpty);
  });
  test(
    'deleting income and expense keeps funds even with reused row numbers',
    () {
      for (final kind in ['Income', 'Expense']) {
        final id = db.saveEntry(
          source: a,
          kind: kind,
          amount: kind == 'Income' ? 200 : 50,
          date: '2026-02-01',
        );
        db.deleteEntry(id);
      }
      expect(db.accounts().first.balance, 10150);
      expect(db.history(a), isEmpty);
      final id = db.saveEntry(
        source: a,
        kind: 'Expense',
        amount: 25,
        date: '2026-02-01',
      );
      expect(db.history(a).single.balance, 10125);
      db.revertEntry(id);
      expect(db.accounts().first.balance, 10150);
    },
  );
}
