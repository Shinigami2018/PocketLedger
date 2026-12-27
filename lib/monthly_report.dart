import 'ledger.dart';

// Calendar labels, never instants. UTC constructors normalize year boundaries
// without a daylight-saving shift. The input date comes from the local clock.
DateTime monthOf(DateTime date, [int offset = 0]) =>
    DateTime.utc(date.year, date.month + offset);

typedef SpendingCategory = ({String name, int amount, int count});
typedef ExpenseItem = ({String date, String account, String note, int amount});
typedef SpendingPoint = ({DateTime month, int amount});

class MonthlyReport {
  final DateTime month;
  final String currency;
  final int opening, income, adjustments;
  final List<SpendingCategory> categories;
  final List<SpendingPoint> trend;

  const MonthlyReport._(
    this.month,
    this.currency,
    this.opening,
    this.income,
    this.adjustments,
    this.categories,
    this.trend,
  );
  int get spending => trend.last.amount;
  int get previous => trend[trend.length - 2].amount;
  int get closing => opening + income - spending + adjustments;
}

extension MonthlyReports on Ledger {
  MonthlyReport report(DateTime date, String currency) {
    final month = monthOf(date);
    final start = day(month);
    final end = day(monthOf(month, 1));

    // A transfer contributes zero across a currency. A retained transfer leg
    // after account deletion still changes the balance, but is not spending.
    final balances = db
        .select(
          '''
      WITH flows AS (
        SELECT e.date,
          CASE WHEN e.kind='Income' THEN e.amount ELSE -e.amount END AS delta,
          CASE WHEN c.name='Transfer' THEN 'Adjustment' ELSE e.kind END AS type
        FROM entries e JOIN accounts a ON a.id=e.source
        JOIN categories c ON c.id=e.category
        WHERE a.currency=?1 AND e.kind<>'Transfer' AND e.date<?3
        UNION ALL
        SELECT x.date,x.delta,'Adjustment' FROM adjustments x
        JOIN accounts a ON a.id=x.account WHERE a.currency=?1 AND x.date<?3
      )
      SELECT (SELECT coalesce(sum(opening),0) FROM accounts WHERE currency=?1)
        + coalesce(sum(delta) FILTER(WHERE date<?2),0) AS opening,
        coalesce(sum(delta) FILTER(WHERE date>=?2 AND type='Income'),0) AS income,
        coalesce(sum(delta) FILTER(WHERE date>=?2 AND type='Adjustment'),0) AS adjustments
      FROM flows
    ''',
          [currency, start, end],
        )
        .single;

    final months = List.generate(6, (i) => monthOf(month, i - 5));
    final totals = <String, int>{};
    final ranked = <SpendingCategory>[];
    final rows = db.select(
      '''
      SELECT substr(e.date,1,7) AS period,c.name AS category,
        sum(e.amount) AS amount,count(*) AS n
      FROM entries e JOIN accounts a ON a.id=e.source
      JOIN categories c ON c.id=e.category
      WHERE a.currency=? AND e.kind='Expense' AND c.name<>'Transfer'
        AND e.date>=? AND e.date<?
      GROUP BY period,c.name ORDER BY amount DESC,c.name
    ''',
      [currency, day(months.first), end],
    );
    for (final row in rows) {
      final period = row['period'] as String;
      final amount = row['amount'] as int;
      totals[period] = (totals[period] ?? 0) + amount;
      if (period == start.substring(0, 7)) {
        ranked.add((
          name: row['category'] as String,
          amount: amount,
          count: row['n'] as int,
        ));
      }
    }
    return MonthlyReport._(
      month,
      currency,
      balances['opening'],
      balances['income'],
      balances['adjustments'],
      ranked,
      [
        for (final m in months)
          (month: m, amount: totals[day(m).substring(0, 7)] ?? 0),
      ],
    );
  }

  List<ExpenseItem> expenses(MonthlyReport report, String category) => db
      .select(
        '''
    SELECT e.date,a.name AS account,e.note,e.amount
    FROM entries e JOIN accounts a ON a.id=e.source
    JOIN categories c ON c.id=e.category
    WHERE a.currency=? AND e.kind='Expense' AND c.name<>'Transfer'
      AND e.date>=? AND e.date<? AND c.name=?
    ORDER BY e.date DESC,e.rowid DESC
  ''',
        [
          report.currency,
          day(report.month),
          day(monthOf(report.month, 1)),
          category,
        ],
      )
      .map<ExpenseItem>(
        (row) => (
          date: row['date'],
          account: row['account'],
          note: row['note'],
          amount: row['amount'],
        ),
      )
      .toList();
}
