import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'editors.dart';
import 'appearance.dart';
import 'settings.dart';
import 'ledger.dart';
import 'statement.dart';
import 'store.dart';

Future<void> open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

class AccountList extends ConsumerWidget {
  const AccountList({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final scheme = Theme.of(context).colorScheme;
    void add() => open(context, const AccountEditor());
    return Scaffold(
      appBar: AppBar(
        actions: const [SettingsButton()],
        title: Row(
          children: [
            Icon(Icons.account_balance_wallet_rounded, color: scheme.primary),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'PocketLedger',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.8,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: accounts.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: const Text('Add account'),
            ),
      body: accounts.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 46,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Your first account',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    gap,
                    const Text(
                      'Start with cash, a bank account or a mobile wallet. Your ledger stays on this device.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add),
                      label: const Text('Add account'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 112),
              itemCount: accounts.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Accounts',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  );
                }
                final a = accounts[i - 1];
                return Card(
                  color: scheme.panel,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: CircleAvatar(
                      backgroundColor: colors[a.color],
                      foregroundColor: Colors.white,
                      child: Icon(icons[a.icon]),
                    ),
                    title: Text(
                      a.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${a.type}  ·  ${a.currency} ${money(a.balance)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(context, Detail(a.id)),
                  ),
                );
              },
            ),
    );
  }
}

class Detail extends ConsumerStatefulWidget {
  final String id;
  const Detail(this.id, {super.key});
  @override
  ConsumerState<Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<Detail> {
  DateTimeRange? range;
  String query = '';
  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> export(Statement statement, String format) async {
    try {
      final bytes = format == 'pdf' ? await statement.pdf() : statement.csv();
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: format == 'pdf' ? 'application/pdf' : 'text/csv',
            ),
          ],
          fileNameOverrides: [
            'PocketLedger-${statement.start ?? "all"}.$format',
          ],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (mounted && result.status == ShareResultStatus.unavailable) {
        message('Sharing unavailable on this device.');
      }
    } on FormatException catch (e) {
      if (mounted) message(e.message);
    } catch (_) {
      if (mounted) message('Unable to share statement.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref
        .watch(accountsProvider)
        .where((a) => a.id == widget.id)
        .firstOrNull;
    if (account == null) return const SizedBox.shrink();
    final history = ref.watch(historyProvider(widget.id));
    final s = Statement(
      account,
      history,
      start: range == null ? null : day(range!.start),
      end: range == null ? null : day(range!.end),
    );
    final entries = s.search(query).reversed.toList();
    final currency = account.currency;
    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Account options',
            onSelected: (choice) async {
              switch (choice) {
                case 'edit':
                  await open(context, AccountEditor(initial: account));
                case 'delete':
                  if (await confirmDelete(
                        context,
                        'Permanently delete this account and its entries? Transfers stay in the other accounts and their balances will not change.',
                      ) &&
                      mounted) {
                    ref
                        .read(accountsProvider.notifier)
                        .write((db) => db.deleteAccount(widget.id));
                    if (context.mounted) Navigator.pop(context);
                  }
                default:
                  await export(s, choice);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit account')),
              for (final format in ['csv', 'pdf'])
                PopupMenuItem(
                  value: format,
                  child: Text(
                    'Export ${range == null ? "all" : "date range"} (${format.toUpperCase()})',
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete account'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => open(context, EntryEditor(account)),
        icon: const Icon(Icons.add),
        label: const Text('New entry'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
        itemCount: entries.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: colors[account.color],
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icons[account.icon], color: Colors.white),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${account.type}  /  Current balance',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      gap,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$currency ${money(account.balance)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      gap,
                      Text(
                        'Opening   $currency ${money(account.opening)}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                gap,
                TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search entries',
                  ),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(1900),
                          lastDate: DateTime(2200),
                          initialDateRange: range,
                        );
                        if (mounted && picked != null) {
                          setState(() => range = picked);
                        }
                      },
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        range == null ? 'All dates' : '${s.start} – ${s.end}',
                      ),
                    ),
                    if (range != null)
                      IconButton(
                        tooltip: 'Clear dates',
                        onPressed: () => setState(() => range = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                if (range != null)
                  Text(
                    'Period opening ${money(s.opening)}   ·   Closing ${money(s.closing)}',
                  ),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      history.isEmpty
                          ? 'No entries yet. Add an income, expense or transfer.'
                          : 'No matching entries.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            );
          }
          final e = entries[i - 1];
          final credit = e.change > 0;
          final scheme = Theme.of(context).colorScheme;
          final color = credit ? scheme.credit : scheme.debit;
          return Card(
            color: scheme.panel,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => open(context, EntryEditor(account, initial: e)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          credit ? Icons.south_west : Icons.north_east,
                          size: 18,
                          color: color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            e.peer.isEmpty
                                ? e.category
                                : '${credit ? "From" : "To"} ${e.peer}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            '${credit ? "+" : ""}${money(e.change)}',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (e.note.isNotEmpty) Text(e.note),
                    const SizedBox(height: 6),
                    Text(
                      '${e.date}   ·   Balance ${money(e.balance)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
