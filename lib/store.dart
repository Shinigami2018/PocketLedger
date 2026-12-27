import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ledger.dart';
import 'monthly_report.dart';

final databaseProvider = Provider<Ledger>(
  (_) => throw StateError('Missing ledger'),
);
final accountsProvider = NotifierProvider<Accounts, List<Account>>(
  Accounts.new,
);

final totalsProvider = Provider<Map<String, int>>((ref) {
  final totals = <String, int>{};
  for (final account in ref.watch(accountsProvider)) {
    totals.update(
      account.currency,
      (balance) => balance + account.balance,
      ifAbsent: () => account.balance,
    );
  }
  return totals;
});

final recentProvider = Provider.autoDispose<List<Activity>>((ref) {
  ref.watch(accountsProvider);
  return ref.watch(databaseProvider).recent();
});

final reportProvider = Provider.autoDispose
    .family<MonthlyReport, ({DateTime month, String currency})>((ref, key) {
      ref.watch(accountsProvider);
      return ref.watch(databaseProvider).report(key.month, key.currency);
    });

class Accounts extends Notifier<List<Account>> {
  @override
  List<Account> build() => ref.watch(databaseProvider).accounts();

  void write(void Function(Ledger) change) {
    final ledger = ref.read(databaseProvider);
    change(ledger);
    state = ledger.accounts();
  }
}

final historyProvider = Provider.autoDispose.family<List<Entry>, String>((
  ref,
  id,
) {
  ref.watch(accountsProvider);
  return ref.watch(databaseProvider).history(id);
});
