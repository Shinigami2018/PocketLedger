import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/ledger.dart';
import 'package:pocket_ledger/monthly_report.dart';
import 'package:pocket_ledger/statement.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Ledger db;
  late String bank, cash;
  final dec = DateTime(2026, 12), jan = DateTime(2027, 1);
  setUp(() {
    db = Ledger(sqlite3.openInMemory());
    addTearDown(db.db.close);
    bank = db.saveAccount(name: 'Bank', opening: 10000);
    cash = db.saveAccount(name: 'Cash', opening: 3000);
  });
  test('calendar boundaries, category order, previous month and currency isolation', () {
    final other = db.saveAccount(
      name: 'Travel',
      currency: 'USD',
      opening: 9999,
    );
    db.saveEntry(
      source: other,
      kind: 'Expense',
      amount: 100,
      date: '2026-12-01',
      category: 'Rent',
    );
    db.saveEntry(
      source: bank,
      kind: 'Expense',
      amount: 700,
      date: '2026-11-30',
    );
    db.saveEntry(
      source: bank,
      kind: 'Income',
      amount: 1500,
      date: '2026-12-01',
    );
    db.saveEntry(
      source: bank,
      target: cash,
      kind: 'Transfer',
      amount: 750,
      date: '2026-12-01',
    );
    db.saveEntry(
      source: bank,
      kind: 'Expense',
      amount: 500,
      date: '2026-12-01',
      category: 'Dining',
    );
    db.saveEntry(
      source: cash,
      kind: 'Expense',
      amount: 100,
      date: '2026-12-31',
      category: 'Dining',
      note: 'Snack',
    );
    db.saveEntry(
      source: cash,
      kind: 'Expense',
      amount: 200,
      date: '2026-12-31',
      category: 'Travel',
    );
    db.saveEntry(
      source: bank,
      kind: 'Expense',
      amount: 100,
      date: '2027-01-01',
    );
    final r = db.report(dec, 'BDT');
    expect(r.opening, 12300);
    expect(r.income, 1500);
    expect(r.closing, 13000);
    expect(r.spending, 800);
    expect(r.trend.map((e) => e.amount), [0, 0, 0, 0, 700, 800]);
    expect(r.previous, 700);
    expect(r.categories.first, (name: 'Dining', amount: 600, count: 2));
    expect(db.expenses(r, 'Dining').first.note, 'Snack');
    expect(db.expenses(r, 'Dining').last.account, 'Bank');
    expect(db.report(dec, 'USD').closing, 9899);
    expect(db.report(jan, 'BDT').opening, r.closing);
    expect(db.report(jan, 'BDT').previous, r.spending);
    final statements = db
        .accounts()
        .where((a) => a.currency == 'BDT')
        .map(
          (a) => Statement(
            a,
            db.history(a.id),
            start: '2026-12-01',
            end: '2026-12-31',
          ),
        );
    expect(statements.fold<int>(0, (s, x) => s + x.closing), r.closing);
    expect(statements.fold<int>(0, (s, x) => s + x.opening), r.opening);
  });

  test('negative rollover crosses empty months, leap day and backdated corrections', () {
    final id = db.saveEntry(
      source: cash,
      kind: 'Expense',
      amount: 15000,
      date: '2024-02-29',
    );
    final march = db.report(DateTime(2024, 3), 'BDT');
    expect(march.opening, -2000);
    expect(march.closing, -2000);
    expect(march.spending, 0);
    expect(march.categories, isEmpty);
    expect(db.report(jan, 'BDT').opening, -2000);
    db.saveEntry(
      id: id,
      source: cash,
      kind: 'Expense',
      amount: 750,
      date: '2026-12-31',
    );
    expect(db.report(DateTime(2024, 3), 'BDT').opening, 13000);
    expect(db.report(jan, 'BDT').opening, 12250);
    db.revertEntry(id);
    expect(db.report(jan, 'BDT').opening, 13000);
  });

  test('deletion preserves rollover without inflating expense or income', () {
    final food = db.saveEntry(
      source: bank,
      kind: 'Expense',
      amount: 300,
      date: '2026-12-12',
    );
    final transfer = db.saveEntry(
      source: bank,
      target: cash,
      kind: 'Transfer',
      amount: 400,
      date: '2026-12-31',
    );
    db.deleteEntry(food);
    db.deleteEntry(transfer);
    final r = db.report(dec, 'BDT');
    expect(r.adjustments, -300);
    expect(r.spending, 0);
    expect(r.closing, 12700);
    expect(db.report(jan, 'BDT').opening, r.closing);
    db.saveEntry(
      source: bank,
      target: cash,
      kind: 'Transfer',
      amount: 500,
      date: '2026-12-16',
    );
    db.saveEntry(
      source: cash,
      target: bank,
      kind: 'Transfer',
      amount: 150,
      date: '2026-12-25',
    );
    db.deleteAccount(bank);
    final remaining = db.report(dec, 'BDT');
    expect(remaining.income, 0);
    expect(remaining.spending, 0);
    expect(remaining.adjustments, 750);
    expect(remaining.closing, db.accounts().single.balance);
    expect(db.report(jan, 'BDT').opening, 3750);
  });

  test('reopening a file does not post duplicate funds', () {
    final dir = Directory.systemTemp.createTempSync('rollover');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (var i = 0; i < 3; i++) {
      final file = Ledger(sqlite3.open('${dir.path}/ledger.db'));
      try {
        if (i == 0) {
          final id = file.saveAccount(name: 'Sample', opening: 100);
          file.saveEntry(
            source: id,
            kind: 'Income',
            amount: 51,
            date: '2026-12-31',
          );
        }
        expect(file.report(jan, 'BDT').opening, 151);
        expect(file.report(dec, 'BDT').closing, 151);
        expect(file.recent(), hasLength(1));
        expect(
          file.db
              .select('SELECT count(*) FROM adjustments')
              .single
              .values
              .first,
          0,
        );
      } finally {
        file.db.close();
      }
    }
  });
}
