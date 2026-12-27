import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'amount.dart';
import 'appearance.dart';
import 'monthly_report.dart';
import 'store.dart';

class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});
  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage>
    with WidgetsBindingObserver {
  DateTime current = monthOf(DateTime.now());
  late DateTime month = current;
  Timer? boundary;
  String? selection;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refreshCalendar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshCalendar();
  }

  // Only move the visible report if the user was viewing the current month.
  // The ledger itself never needs a timer or a month-end write.
  void refreshCalendar() {
    boundary?.cancel();
    final now = DateTime.now();
    final latest = monthOf(now);
    if (current != latest) {
      if (month == current) setState(() => month = latest);
      current = latest;
    }
    final midnight = DateTime(now.year, now.month + 1);
    boundary = Timer(midnight.difference(now), refreshCalendar);
  }

  @override
  void dispose() {
    boundary?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  void selectMonth(DateTime value) {
    setState(() => month = value);
    scroll.jumpTo(0);
  }

  Future<void> pickMonth() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthPicker(month),
    );
    if (picked != null && mounted) selectMonth(picked);
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(totalsProvider).keys;
    if (options.isEmpty) return const SizedBox.shrink();
    final currency = options.contains(selection) ? selection! : options.first;
    final report = ref.watch(
      reportProvider((month: month, currency: currency)),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          if (options.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Choose currency',
              initialValue: currency,
              onSelected: (choice) => setState(() => selection = choice),
              itemBuilder: (_) => [
                for (final code in options)
                  PopupMenuItem(value: code, child: Text(code)),
              ],
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Text(
                      currency,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.expand_more),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                currency,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        onPressed: month.isAfter(DateTime.utc(1900))
                            ? () => selectMonth(monthOf(month, -1))
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Flexible(
                        child: TextButton.icon(
                          onPressed: pickMonth,
                          icon: const Icon(
                            Icons.calendar_month_outlined,
                            size: 19,
                          ),
                          label: Text(
                            DateFormat.yMMMM().format(month),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        onPressed: month.isBefore(DateTime.utc(2200, 12))
                            ? () => selectMonth(monthOf(month, 1))
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                    children: [
                      _BalanceCard(report),
                      const SizedBox(height: 16),
                      _Breakdown(report, key: ValueKey((month, currency))),
                      const SizedBox(height: 16),
                      _Trend(report, selectMonth),
                    ],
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

class _MonthPicker extends StatefulWidget {
  final DateTime initial;
  const _MonthPicker(this.initial);
  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int year = widget.initial.year;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: year > 1900 ? () => setState(() => year--) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                DropdownButton<int>(
                  value: year,
                  menuMaxHeight: 300,
                  items: [
                    for (int y = 1900; y <= 2200; y++)
                      DropdownMenuItem(value: y, child: Text('$y')),
                  ],
                  onChanged: (y) => setState(() => year = y!),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: year < 2200 ? () => setState(() => year++) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            for (int row = 0; row < 4; row++)
              Row(
                children: [
                  for (int i = 1; i <= 3; i++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final value = DateTime.utc(year, row * 3 + i);
                          return TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: value == widget.initial
                                  ? scheme.primaryContainer
                                  : null,
                              foregroundColor: value == widget.initial
                                  ? scheme.onPrimaryContainer
                                  : scheme.primary,
                            ),
                            onPressed: () => Navigator.pop(context, value),
                            child: Text(DateFormat.MMM().format(value)),
                          );
                        },
                      ),
                    ),
                ],
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, monthOf(DateTime.now())),
              child: const Text('This month'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final MonthlyReport r;
  const _BalanceCard(this.r);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget line(String label, int value) => Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white)),
          ),
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: Text(
                displayAmount(value),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final next = DateFormat.MMM().format(monthOf(r.month, 1));
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            Color.lerp(scheme.banner, Colors.black, .28)!,
            scheme.banner,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.redo_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Carry forward to $next',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${r.currency} ${displayAmount(r.closing)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -.7,
              ),
            ),
          ),
          const Divider(color: Colors.white30, height: 20),
          line('Opening balance', r.opening),
          line('Income', r.income),
          line('Spending', -r.spending),
          if (r.adjustments != 0) ...[
            line('Balance adjustments', r.adjustments),
            const SizedBox(height: 8),
            const Text(
              'Includes preserved balances from deleted entries or accounts.',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final List<Widget> children;
  const _Panel(this.children);
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.panel,
    borderRadius: BorderRadius.circular(22),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

const _heading = TextStyle(
  fontWeight: FontWeight.w700,
  fontSize: 18,
  letterSpacing: -.3,
);
String _percentage(int part, int whole) {
  final value = 100 * part / whole;
  return value > 0 && value < .1 ? '<0.1%' : '${value.toStringAsFixed(1)}%';
}

class _Breakdown extends ConsumerStatefulWidget {
  final MonthlyReport report;
  const _Breakdown(this.report, {super.key});
  @override
  ConsumerState<_Breakdown> createState() => _BreakdownState();
}

class _BreakdownState extends ConsumerState<_Breakdown> {
  bool expanded = false;
  void details(SpendingCategory category) {
    final r = widget.report;
    final items = ref.read(databaseProvider).expenses(r, category.name);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .72,
          child: Column(
            children: [
              ListTile(
                title: Text(category.name, style: _heading),
                subtitle: Text(
                  '${DateFormat.yMMMM().format(r.month)} · ${r.currency} ${displayAmount(category.amount)}',
                ),
                trailing: IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, index) {
                    final item = items[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.note.isEmpty ? item.account : item.note,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  [
                                    DateFormat('d MMM')
                                        .format(DateTime.parse(item.date)),
                                    if (item.note.isNotEmpty) item.account,
                                  ].join(' · '),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FittedBox(
                              alignment: Alignment.centerRight,
                              fit: BoxFit.scaleDown,
                              child: Text(
                                displayAmount(item.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final scheme = Theme.of(context).colorScheme;
    final palette = [
      scheme.primary,
      const Color(0xffe59b35),
      const Color(0xff5787d6),
      const Color(0xffdb6376),
      const Color(0xff8970d7),
      const Color(0xff32b5ac),
      const Color(0xffac8155),
      const Color(0xff98ad38),
    ];
    final difference = r.spending - r.previous;
    final count = r.categories.fold<int>(0, (n, c) => n + c.count);
    final previous = DateFormat.MMM().format(r.trend[4].month);
    final comparison = difference == 0
        ? 'Same as $previous'
        : r.previous == 0
        ? 'No spending in $previous'
        : '${_percentage(difference.abs(), r.previous)} ${difference > 0 ? "more" : "less"} than $previous';
    return _Panel([
      const Text('Spending by category', style: _heading),
      const SizedBox(height: 16),
      Row(
        children: [
          CustomPaint(
            painter: _Ring(r, palette, scheme.outlineVariant),
            child: SizedBox.square(
              dimension: 100,
              child: Center(
                child: SizedBox(
                  width: 58,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$count', style: _heading),
                        Text(
                          count == 1 ? 'expense' : 'expenses',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total spent · ${r.currency}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    displayAmount(r.spending),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  comparison,
                  style: TextStyle(
                    fontSize: 13,
                    color: difference == 0
                        ? scheme.onSurfaceVariant
                        : difference > 0
                        ? scheme.debit
                        : scheme.credit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (r.categories.isEmpty)
        const Text('No expenses recorded this month.')
      else ...[
        const Divider(),
        if (r.categories.length > 5)
          Text(
            expanded ? 'All categories' : 'Top 5 categories',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        for (final (index, category)
            in r.categories.take(expanded ? r.categories.length : 5).indexed)
          InkWell(
            onTap: () => details(category),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: palette[index % palette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      category.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _percentage(category.amount, r.spending),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          displayAmount(category.amount),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 17),
                ],
              ),
            ),
          ),
        if (r.categories.length > 5)
          TextButton(
            onPressed: () => setState(() => expanded = !expanded),
            child: Text(
              expanded
                  ? 'Show top 5'
                  : 'Show all ${r.categories.length} categories',
            ),
          ),
      ],
    ]);
  }
}

class _Ring extends CustomPainter {
  final MonthlyReport report;
  final List<Color> colors;
  final Color empty;
  _Ring(this.report, this.colors, this.empty);
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16;
    final rect = (Offset.zero & size).deflate(9);
    if (report.spending == 0) {
      canvas.drawOval(rect, pen..color = empty);
      return;
    }
    double start = -math.pi / 2;
    for (final (i, category) in report.categories.indexed) {
      final angle = 2 * math.pi * category.amount / report.spending;
      final gap = report.categories.length == 1
          ? 0.0
          : math.min(.055, angle * .18);
      canvas.drawArc(
        rect,
        start + gap / 2,
        angle - gap,
        false,
        pen..color = colors[i % colors.length],
      );
      start += angle;
    }
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) =>
      oldDelegate.report != report ||
      oldDelegate.colors.first != colors.first ||
      oldDelegate.empty != empty;
}

class _Trend extends StatelessWidget {
  final MonthlyReport report;
  final ValueChanged<DateTime> select;
  const _Trend(this.report, this.select);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final peak = report.trend.map((e) => e.amount).reduce(math.max);
    final compact = NumberFormat.compact(locale: 'en_US');
    return _Panel([
      const Text('Spending trend', style: _heading),
      const SizedBox(height: 4),
      Text(
        'Last 6 months · ${report.currency}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in report.trend)
            Expanded(
              child: Tooltip(
                message:
                    '${DateFormat.yMMMM().format(point.month)} · ${report.currency} ${displayAmount(point.amount)}',
                child: InkWell(
                  onTap: point.month.year >= 1900
                      ? () => select(point.month)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            point.amount >= 100000
                                ? compact.format(point.amount / 100)
                                : displayAmount(point.amount),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          height: point.amount == 0
                              ? 3
                              : math.max(5.0, 94.0 * point.amount / peak),
                          width: 26,
                          decoration: BoxDecoration(
                            color: point.month == report.month
                                ? scheme.primary
                                : scheme.primary.withValues(alpha: .36),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            DateFormat.MMM().format(point.month),
                            style: TextStyle(
                              fontWeight: point.month == report.month
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ]);
  }
}
