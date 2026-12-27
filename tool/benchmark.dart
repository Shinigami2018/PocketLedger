import 'dart:io';

import 'package:pocket_ledger/ledger.dart';
import 'package:sqlite3/sqlite3.dart';

// Run with dart run tool/benchmark.dart. Uses only disposable synthetic data.
void main() {
  final temp = Directory.systemTemp.createTempSync('pocket-benchmark');
  final db = sqlite3.open('${temp.path}/sample.db');
  try {
    final ledger = Ledger(db);
    final a = ledger.saveAccount(name: 'Test bank', opening: 10000000);
    final b = ledger.saveAccount(name: 'Test cash');
    db.execute(
      """WITH RECURSIVE series(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM series WHERE i<1000)
 INSERT INTO entries(id,source,kind,amount,category,date,note)
 SELECT CAST(i AS TEXT),?,'Expense',10,(SELECT id FROM categories LIMIT 1),'2026-01-01','' FROM series""",
      [a],
    );
    final samples = <int>[];
    for (var i = 0; i < 105; i++) {
      final timer = Stopwatch()..start();
      ledger.saveEntry(
        source: a,
        target: b,
        kind: 'Transfer',
        amount: 50,
        date: '2026-02-01',
      );
      final accounts = ledger.accounts();
      final last = ledger.history(a).last;
      timer.stop();
      if (last.balance != accounts.first.balance ||
          last.balance + accounts.last.balance != 9990000) {
        throw StateError('Balance mismatch');
      }
      if (i >= 5) samples.add(timer.elapsedMicroseconds);
    }
    samples.sort();
    stdout.writeln(
      '${Platform.operatingSystem} ${Platform.version} | 100 writes + both balances + source history (1,000 prior rows), ms: median ${samples[49] / 1000}, p95 ${samples[94] / 1000}, max ${samples.last / 1000}',
    );
  } finally {
    db.close();
    temp.deleteSync(recursive: true);
  }
}
