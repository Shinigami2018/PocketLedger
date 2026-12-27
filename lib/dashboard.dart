import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'editors.dart';
import 'appearance.dart';
import 'settings.dart';
import 'ledger.dart';
import 'screens.dart';
import 'store.dart';
import 'analytics.dart';
import 'amount.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  Future<void> _quick(BuildContext context, Account first) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        clipBehavior: Clip.antiAlias,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: FractionallySizedBox(
            heightFactor: .94,
            child: EntryEditor(first, quick: true),
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final scheme = Theme.of(context).colorScheme;
    if (accounts.isEmpty) return const AccountList();
    final totals = ref.watch(totalsProvider);
    final activity = ref.watch(recentProvider);
    final byId = {for (final a in accounts) a.id: a};
    const heading = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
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
        actions: [
          IconButton(
            tooltip: 'Add account',
            onPressed: () => open(context, const AccountEditor()),
            icon: const Icon(Icons.add_card_rounded),
          ),
          const SettingsButton(),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _quick(context, accounts.first),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New entry'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(accountsProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 10, bottom: 116),
          children: [
            _Summary(totals: totals, count: accounts.length),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 8),
              child: Row(
                children: [
                  const Expanded(child: Text('Accounts', style: heading)),
                  TextButton(
                    onPressed: () => open(context, const AccountList()),
                    child: const Text('View all'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height:
                  124 +
                  (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(
                        0,
                        40,
                      ) *
                      3,
              child: ListView.separated(
                key: const PageStorageKey('account-strip'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: accounts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _AccountCard(account: accounts[i]),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text('Recent activity', style: heading),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: scheme.panel,
              ),
              child: activity.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Use New entry to record your first transaction.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Column(
                      children: [
                        for (final (i, item) in activity.indexed) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 64,
                              endIndent: 16,
                              color: scheme.outlineVariant,
                            ),
                          _ActivityTile(
                            item: item,
                            source: byId[item.source]!,
                            target: byId[item.target],
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final Map<String, int> totals;
  final int count;
  const _Summary({required this.totals, required this.count});
  @override
  Widget build(BuildContext context) {
    final banner = Theme.of(context).colorScheme.banner;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [Color.lerp(banner, Colors.black, .28)!, banner],
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CustomPaint(
        painter: const _Contours(),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                totals.length == 1 ? 'Total balance' : 'Balances by currency',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              for (final entry in totals.entries)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${entry.key} ${displayAmount(entry.value)}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: totals.length == 1 ? 34 : 26,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.8,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.layers_outlined,
                    color: Colors.white,
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$count ${count == 1 ? "account" : "accounts"}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: .15),
                    ),
                    onPressed: () => open(context, const AnalyticsPage()),
                    icon: const Icon(Icons.bar_chart_rounded, size: 20),
                    label: const Text('Analytics'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contours extends CustomPainter {
  const _Contours();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x26ffffff);
    for (int i = 0; i < 15; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width + 14, size.height + 10),
          width: 88 + i * 17.0,
          height: 60 + i * 13.0,
        ),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => false;
}

class _AccountCard extends StatelessWidget {
  final Account account;
  const _AccountCard({required this.account});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = scheme.isDark
        ? Color.lerp(colors[account.color], Colors.white, .65)!
        : colors[account.color];
    return SizedBox(
      width: 178,
      child: Material(
        color: Color.lerp(scheme.panel, color, .065),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: color.withValues(alpha: .12)),
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(context, Detail(account.id)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: colors[account.color],
                      child: Icon(
                        icons[account.icon],
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        account.type,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: color, size: 18),
                  ],
                ),
                const Spacer(),
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${account.currency} ${displayAmount(account.balance)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final Activity item;
  final Account source;
  final Account? target;
  const _ActivityTile({required this.item, required this.source, this.target});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (symbol, sign, color) = switch (item.kind) {
      'Income' => (Icons.south_west_rounded, '+', scheme.credit),
      'Expense' => (Icons.north_east_rounded, '−', scheme.debit),
      _ => (Icons.swap_horiz_rounded, '', scheme.transfer),
    };
    final route = target == null
        ? source.name
        : '${source.name} to ${target!.name}';
    final date = DateFormat('d MMM y').format(DateTime.parse(item.date));
    return InkWell(
      key: ValueKey(item.id),
      onTap: () => open(context, Detail(source.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: .09),
              child: Icon(
                symbol,
                size: 19,
                color: color,
                semanticLabel: item.kind,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          route,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerRight,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$sign${source.currency} ${displayAmount(item.amount)}',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (item.note.isNotEmpty)
                    Text(
                      item.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.category,
                          style: TextStyle(
                            fontSize: 12,
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(date, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
