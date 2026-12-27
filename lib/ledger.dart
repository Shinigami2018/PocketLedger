import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

const currencies = [
  'BDT',
  'USD',
  'EUR',
  'GBP',
  'INR',
  'CAD',
  'AUD',
  'SGD',
  'AED',
];
const types = ['Bank', 'MFS', 'Cash', 'Wallet', 'Savings', 'Other'];
const kinds = ['Expense', 'Income', 'Transfer'];
const categories = [
  'Other',
  'Groceries',
  'Dining',
  'Rent',
  'Bills',
  'Entertainment',
  'Travel',
  'Salary',
  'Transfer',
];
const maxMoney = 999999999999999;

int parseMoney(String raw) {
  final match = RegExp(r'^(-?)(\d{1,13})(?:\.(\d{1,2}))?$')
      .firstMatch(raw.trim());
  if (match == null) {
    throw const FormatException(
      'Enter an amount with up to two decimal places.',
    );
  }
  return (match[1] == '-' ? -1 : 1) *
      (int.parse(match[2]!) * 100 +
          int.parse((match[3] ?? '').padRight(2, '0')));
}

String money(int value) =>
    "${value < 0 ? '-' : ''}${value.abs() ~/ 100}.${(value.abs() % 100).toString().padLeft(2, '0')}";
String day(DateTime date) => date.toIso8601String().split('T').first;

typedef Account = ({
  Map<String, int> adjustments,
  String id,
  String name,
  String type,
  String currency,
  int color,
  int icon,
  int opening,
  int balance,
});
typedef Activity = ({
  String id,
  String source,
  String? target,
  String kind,
  String category,
  String date,
  String note,
  int amount,
});

typedef Entry = ({
  String id,
  String source,
  String? target,
  String kind,
  String category,
  String date,
  String note,
  int amount,
  int change,
  int balance,
  String peer,
});

class Ledger {
  final Database db;
  Ledger(this.db) {
    db.execute('PRAGMA foreign_keys=ON');
    final version = db.userVersion;
    if (version > 3) {
      throw StateError('Update PocketLedger to open this database.');
    }
    if (version == 0) {
      _atomic(() {
        db.execute('''
 CREATE TABLE accounts(
 id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, currency TEXT NOT NULL,
 color INTEGER NOT NULL, icon INTEGER NOT NULL, opening INTEGER NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
 ) STRICT;
 CREATE TABLE categories(
 id TEXT PRIMARY KEY, name TEXT UNIQUE NOT NULL, icon TEXT, color_hex TEXT, monthly_cap INTEGER
 ) STRICT;
 CREATE TABLE entries(
 id TEXT PRIMARY KEY, source TEXT NOT NULL REFERENCES accounts, target TEXT REFERENCES accounts,
 kind TEXT NOT NULL CHECK(kind IN ('Income','Expense','Transfer')),
 amount INTEGER NOT NULL CHECK(amount BETWEEN 1 AND $maxMoney),
 category TEXT NOT NULL REFERENCES categories, date TEXT NOT NULL, note TEXT NOT NULL,
 receipt_uri TEXT, parsed_via_ocr INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK((kind='Transfer')=(target IS NOT NULL)), CHECK(source<>target)
 ) STRICT;
 CREATE INDEX by_source ON entries(source,date);
 CREATE INDEX by_target ON entries(target,date);
 CREATE VIEW movements AS
 SELECT rowid AS seq,source AS account, CASE WHEN kind='Income' THEN amount ELSE -amount END AS delta FROM entries
 UNION ALL SELECT rowid,target,amount FROM entries WHERE target IS NOT NULL;
 PRAGMA user_version=1;
 ''');
        for (final name in categories) {
          db.execute('INSERT INTO categories(id,name) VALUES(?,?)', [
            const Uuid().v4(),
            name,
          ]);
        }
      });
    }
    if (version < 2) {
      _atomic(
        () => db.execute('''
        CREATE TABLE adjustments(
          account TEXT NOT NULL REFERENCES accounts ON DELETE CASCADE,
          date TEXT NOT NULL, seq INTEGER NOT NULL, delta INTEGER NOT NULL,
          PRIMARY KEY(account,date,seq)
        ) STRICT;
        PRAGMA user_version=2;
      '''),
      );
    }
    if (version < 3) {
      _atomic(
        () => db.execute('''
        CREATE TABLE IF NOT EXISTS appearance(
          id INTEGER PRIMARY KEY CHECK(id=1), accent TEXT NOT NULL, dark INTEGER NOT NULL CHECK(dark IN (0,1))
        ) STRICT;
        PRAGMA user_version=3;
      '''),
      );
    }
  }

  ({String accent, bool dark})? readAppearance() {
    final row = db
        .select('SELECT accent,dark FROM appearance WHERE id=1')
        .firstOrNull;
    return row == null
        ? null
        : (accent: row['accent'] as String, dark: row['dark'] == 1);
  }

  void saveAppearance(String accent, bool dark) => db.execute(
    'INSERT OR REPLACE INTO appearance(id,accent,dark) VALUES(1,?,?)',
    [accent, dark ? 1 : 0],
  );

  T _atomic<T>(T Function() body) {
    db.execute('BEGIN IMMEDIATE');
    try {
      final result = body();
      db.execute('COMMIT');
      return result;
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  // A transfer is one row. Both balances are projections of that row.
  List<Account> accounts() {
    final adjustments = <String, Map<String, int>>{};
    for (final row in db.select(
      'SELECT account,date,sum(delta) AS delta FROM adjustments GROUP BY account,date',
    )) {
      (adjustments[row['account']] ??= {})[row['date']] = row['delta'];
    }
    return db
        .select('''
 SELECT a.*,a.opening+coalesce(sum(m.delta),0) AS balance
 FROM accounts a LEFT JOIN movements m ON a.id=m.account
 GROUP BY a.id ORDER BY a.rowid
 ''')
        .map<Account>(
          (r) => (
            id: r['id'],
            name: r['name'],
            type: r['type'],
            currency: r['currency'],
            color: r['color'],
            icon: r['icon'],
            opening: r['opening'],
            adjustments: adjustments[r['id']] ?? const <String, int>{},
            balance:
                (r['balance'] as int) +
                (adjustments[r['id']]?.values.fold<int>(0, (a, b) => a + b) ??
                    0),
          ),
        )
        .toList();
  }

  bool hasEntries(String id) => db.select(
    'SELECT 1 FROM entries WHERE source=? OR target=? UNION ALL SELECT 1 FROM adjustments WHERE account=? LIMIT 1',
    [id, id, id],
  ).isNotEmpty;

  String saveAccount({
    String? id,
    required String name,
    String type = 'Bank',
    String currency = 'BDT',
    int opening = 0,
    int color = 0,
    int icon = 0,
  }) {
    if (name.trim().isEmpty || name.trim().length > 60) {
      throw const FormatException('Enter an account name of 1–60 characters.');
    }
    if (!types.contains(type) ||
        !currencies.contains(currency) ||
        opening.abs() > maxMoney ||
        color < 0 ||
        color >= 6 ||
        icon < 0 ||
        icon >= 6) {
      throw const FormatException('Invalid account settings.');
    }
    final values = [name.trim(), type, currency, opening, color, icon];
    if (id == null) {
      final key = const Uuid().v4();
      db.execute(
        'INSERT INTO accounts(name,type,currency,opening,color,icon,id) VALUES(?,?,?,?,?,?,?)',
        [...values, key],
      );
      return key;
    }
    final current = db.select('SELECT currency FROM accounts WHERE id=?', [
      id,
    ]).single;
    if (current['currency'] != currency && hasEntries(id)) {
      throw const FormatException('Currency is locked after the first entry.');
    }
    db.execute(
      'UPDATE accounts SET name=?,type=?,currency=?,opening=?,color=?,icon=? WHERE id=?',
      [...values, id],
    );
    return id;
  }

  void deleteAccount(String id) => _atomic(() {
    // Preserve the surviving side as a signed entry in the Transfer category.
    db.execute(
      "UPDATE entries SET source=target,target=NULL,kind='Income' WHERE source=? AND target IS NOT NULL",
      [id],
    );
    db.execute("UPDATE entries SET target=NULL,kind='Expense' WHERE target=?", [
      id,
    ]);
    db.execute('DELETE FROM entries WHERE source=?', [id]);
    db.execute('DELETE FROM accounts WHERE id=?', [id]);
  });

  String saveEntry({
    String? id,
    required String source,
    String? target,
    required String kind,
    required int amount,
    required String date,
    String category = 'Other',
    String note = '',
    bool parsedViaOcr = false,
  }) => _atomic(() {
    final parsed = DateTime.tryParse(date);
    if (parsed == null || day(parsed) != date) {
      throw const FormatException('Choose a valid date.');
    }
    if (amount <= 0 || amount > maxMoney) {
      throw const FormatException('Enter a positive amount.');
    }
    if (!kinds.contains(kind) ||
        !categories.contains(category) ||
        note.length > 300) {
      throw const FormatException('Check transaction details.');
    }
    if ((kind == 'Transfer') != (target != null) || source == target) {
      throw const FormatException('Select a different destination account.');
    }
    final rows = db.select('SELECT currency FROM accounts WHERE id IN (?,?)', [
      source,
      target,
    ]);
    if (rows.length != (target == null ? 1 : 2) ||
        rows.first['currency'] != rows.last['currency']) {
      throw const FormatException('Choose accounts with the same currency.');
    }
    final key = id ?? const Uuid().v4();
    final values = [
      source,
      target,
      kind,
      amount,
      kind == 'Transfer' ? 'Transfer' : category,
      date,
      note.trim(),
      key,
    ];
    if (id == null) {
      db.execute(
        'INSERT INTO entries(source,target,kind,amount,category,date,note,id,parsed_via_ocr) VALUES(?,?,?,?,(SELECT id FROM categories WHERE name=?),?,?,?,?)',
        [...values, parsedViaOcr ? 1 : 0],
      );
    } else {
      db.execute(
        'UPDATE entries SET source=?,target=?,kind=?,amount=?,category=(SELECT id FROM categories WHERE name=?),date=?,note=? WHERE id=?',
        values,
      );
      if (db.updatedRows != 1) {
        throw const FormatException('Entry no longer exists.');
      }
    }
    return key;
  });

  void deleteEntry(String id) => _atomic(() {
    // Keep only the signed effect at its original position, without transaction metadata.
    db.execute(
      '''INSERT INTO adjustments(account,date,seq,delta)
      SELECT m.account,e.date,m.seq,m.delta FROM entries e JOIN movements m ON m.seq=e.rowid
      WHERE e.id=? ON CONFLICT(account,date,seq) DO UPDATE SET delta=delta+excluded.delta''',
      [id],
    );
    db.execute('DELETE FROM entries WHERE id=?', [id]);
  });

  void revertEntry(String id) =>
      db.execute('DELETE FROM entries WHERE id=?', [id]);

  // Read entries directly so a transfer appears once instead of once per side.
  List<Activity> recent() => db
      .select('''
    SELECT e.id,e.source,e.target,e.kind,c.name AS category,e.date,e.note,e.amount
    FROM entries e JOIN categories c ON c.id=e.category
    ORDER BY e.date DESC,e.rowid DESC LIMIT 10
  ''')
      .map<Activity>(
        (r) => (
          id: r['id'],
          source: r['source'],
          target: r['target'],
          kind: r['kind'],
          category: r['category'],
          date: r['date'],
          note: r['note'],
          amount: r['amount'],
        ),
      )
      .toList();

  List<Entry> history(String account) {
    final rows = db.select(
      '''
 SELECT e.*, c.name AS label, m.delta, peer.name AS peer,
 a.opening+sum(m.delta) OVER (ORDER BY e.date,m.seq) +
 coalesce((SELECT sum(x.delta) FROM adjustments x WHERE x.account=m.account AND (x.date,x.seq)<=(e.date,m.seq)),0) AS balance
 FROM movements m JOIN accounts a ON a.id=m.account JOIN entries e ON e.rowid=m.seq
 JOIN categories c ON c.id=e.category
 LEFT JOIN accounts peer ON peer.id=CASE WHEN e.source=m.account THEN e.target ELSE e.source END
 WHERE m.account=? ORDER BY e.date,m.seq
 ''',
      [account],
    );
    return rows
        .map<Entry>(
          (r) => (
            id: r['id'],
            source: r['source'],
            target: r['target'],
            kind: r['kind'],
            category: r['label'],
            date: r['date'],
            note: r['note'],
            amount: r['amount'],
            change: r['delta'],
            balance: r['balance'],
            peer: r['peer'] ?? '',
          ),
        )
        .toList();
  }
}
