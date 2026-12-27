import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'ledger.dart';
import 'appearance.dart';
import 'store.dart';
import 'scanner.dart';
import 'scan_widgets.dart';

const colors = [
  Color(0xff13564e),
  Color(0xff28568c),
  Color(0xff6e4785),
  Color(0xff964032),
  Color(0xff79521a),
  Color(0xff343957),
];
const icons = [
  Icons.account_balance_rounded,
  Icons.phone_android,
  Icons.payments_outlined,
  Icons.wallet_outlined,
  Icons.savings_outlined,
  Icons.credit_card,
];
const gap = SizedBox(height: 16);
const decimal = TextInputType.numberWithOptions(decimal: true, signed: true);

Widget choices<T>(
  String label,
  T? value,
  Map<T, String> options,
  ValueChanged<T>? select,
) {
  return DropdownButtonFormField<T>(
    key: ValueKey((label, value)),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final option in options.entries)
        DropdownMenuItem(
          value: option.key,
          child: Text(option.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: select == null ? null : (v) => select(v as T),
  );
}

Future<bool> confirmDelete(
  BuildContext context,
  String detail, {
  bool revert = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(revert ? 'Revert entry?' : 'Delete permanently?'),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(revert ? 'Revert' : 'Delete'),
          ),
        ],
      ),
    ) ??
    false;

class AccountEditor extends ConsumerStatefulWidget {
  final Account? initial;
  const AccountEditor({super.key, this.initial});
  @override
  ConsumerState<AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends ConsumerState<AccountEditor> {
  late final original = widget.initial;
  late String name = original?.name ?? '',
      type = original?.type ?? types.first,
      currency = original?.currency ?? currencies.first,
      opening = money(original?.opening ?? 0);
  late int color = original?.color ?? 0, icon = original?.icon ?? 0;
  String? error;

  void save() {
    try {
      ref
          .read(accountsProvider.notifier)
          .write(
            (db) => db.saveAccount(
              id: original?.id,
              name: name,
              type: type,
              currency: currency,
              opening: parseMoney(opening),
              color: color,
              icon: icon,
            ),
          );
      Navigator.pop(context);
    } on FormatException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'Could not save this account.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked =
        original != null && ref.read(databaseProvider).hasEntries(original!.id);
    return Scaffold(
      appBar: AppBar(
        title: Text(original == null ? 'New account' : 'Edit account'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: colors[color],
                child: Icon(icons[icon], color: Colors.white, size: 32),
              ),
            ),
            gap,
            TextFormField(
              initialValue: name,
              onChanged: (v) => name = v,
              decoration: const InputDecoration(
                labelText: 'Account name',
                hintText: 'Main bank, bKash, cash…',
              ),
            ),
            gap,
            choices(
              'Account type',
              type,
              {for (final t in types) t: t},
              (v) => setState(() {
                type = v;
                icon = types.indexOf(v);
              }),
            ),
            gap,
            choices<String>('Currency', currency, {
              for (final c in currencies) c: c,
            }, locked ? null : (v) => setState(() => currency = v)),
            if (locked)
              const Text('Currency is locked while this account has entries.'),
            gap,
            TextFormField(
              initialValue: opening,
              onChanged: (v) => opening = v,
              keyboardType: decimal,
              decoration: InputDecoration(
                labelText: 'Opening balance',
                suffixText: currency,
              ),
            ),
            gap,
            const Text('Account color'),
            Wrap(
              children: [
                for (final (i, c) in colors.indexed)
                  IconButton(
                    tooltip: [
                      'Pine',
                      'Ocean',
                      'Plum',
                      'Brick',
                      'Ochre',
                      'Ink',
                    ][i],
                    onPressed: () => setState(() => color = i),
                    icon: CircleAvatar(
                      radius: 16,
                      backgroundColor: c,
                      child: i == color
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            gap,
            const Text('Account icon'),
            Wrap(
              children: [
                for (final (i, symbol) in icons.indexed)
                  IconButton(
                    tooltip: types[i],
                    isSelected: i == icon,
                    style: IconButton.styleFrom(
                      backgroundColor: i == icon ? colors[color] : null,
                      foregroundColor: i == icon ? Colors.white : null,
                    ),
                    onPressed: () => setState(() => icon = i),
                    icon: Icon(symbol),
                  ),
              ],
            ),
            gap,
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(onPressed: save, child: const Text('Save account')),
          ],
        ),
      ),
    );
  }
}

class EntryEditor extends ConsumerStatefulWidget {
  final Account account;
  final Entry? initial;
  final bool quick;
  final Scan? scan;
  const EntryEditor(
    this.account, {
    super.key,
    this.initial,
    this.quick = false,
    this.scan,
  });
  @override
  ConsumerState<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends ConsumerState<EntryEditor> {
  late final original = widget.initial;
  late final draft = widget.scan?.draft;
  late String kind =
          original?.kind ?? (draft?.income == true ? 'Income' : 'Expense'),
      category = original?.kind == 'Transfer'
          ? 'Other'
          : original?.category ?? draft?.category ?? 'Other',
      note = original?.note ?? draft?.vendor ?? '',
      amount = original != null
          ? money(original!.amount)
          : draft?.amount == null
          ? ''
          : money(draft!.amount!),
      date = original?.date ?? draft?.date ?? day(DateTime.now());
  late String? target = original?.target;
  late String source = original?.source ?? widget.account.id;
  String? error;
  bool scanning = false;
  bool submitted = false;
  late final noteController = TextEditingController(text: note);

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  Future<void> scanSlip() async {
    if (scanning || submitted) return;
    FocusScope.of(context).unfocus();
    final input = await chooseSource(context);
    if (!mounted || input == null) return;
    setState(() {
      scanning = true;
      error = null;
    });
    try {
      final scan = await ref.read(scannerProvider)(input);
      if (!mounted ||
          scan == null ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final all = ref.read(accountsProvider);
      final selected = all.firstWhere((a) => a.id == source);
      final account =
          scan.draft.currency == null ||
              scan.draft.currency == selected.currency
          ? selected
          : all.where((a) => a.currency == scan.draft.currency).firstOrNull ??
                selected;
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => EntryEditor(account, scan: scan),
          fullscreenDialog: true,
        ),
      );
      if (saved == true && mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Unable to open the slip. Check access, try another image or enter the details manually.',
        );
      }
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  void save({bool delete = false, bool revert = false}) {
    if (scanning || submitted) return;
    try {
      ref.read(accountsProvider.notifier).write((db) {
        if (revert) {
          db.revertEntry(original!.id);
          return;
        }
        if (delete) {
          db.deleteEntry(original!.id);
          return;
        }
        db.saveEntry(
          id: original?.id,
          source: source,
          target: kind == 'Transfer' ? target : null,
          kind: kind,
          category: category,
          note: note,
          parsedViaOcr: draft != null,
          date: date,
          amount: parseMoney(amount),
        );
      });
      submitted = true;
      if (draft != null) {
        Navigator.pop(context, true);
      } else {
        Navigator.pop(context);
      }
    } on FormatException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'Could not update this entry.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(accountsProvider);
    final currency = all.firstWhere((a) => a.id == source).currency;
    final accounts = all.where((a) => a.currency == currency);
    final global = widget.quick || draft != null;
    final sources = global ? all : accounts;
    final transfer = kind == 'Transfer';
    final mismatch = draft?.currency != null && draft!.currency != currency;
    final canSave = !scanning && !mismatch && (!transfer || target != null);
    final saveButton = FilledButton(
      onPressed: canSave ? () => save() : null,
      child: Text(draft == null ? 'Save entry' : 'Confirm entry'),
    );
    final fields = ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        if (widget.scan != null) SlipPreview(widget.scan!),
        if (original == null && draft == null) ...[
          OutlinedButton.icon(
            onPressed: scanning ? null : scanSlip,
            icon: scanning
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.document_scanner_outlined),
            label: Text(scanning ? 'Reading on device…' : 'Scan slip'),
          ),
          const SizedBox(height: 8),
        ],
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final k in kinds.where(
              (k) => draft == null || k != 'Transfer',
            ))
              ButtonSegment(
                value: k,
                label: FittedBox(child: Text(k)),
              ),
          ],
          selected: {kind},
          onSelectionChanged: (s) => setState(() {
            kind = s.single;
            if (draft != null && kind == 'Expense' && category == 'Salary') {
              category = 'Other';
            }
          }),
        ),
        gap,
        TextFormField(
          key: const ValueKey('entry-amount'),
          initialValue: amount,
          onChanged: (v) => amount = v,
          keyboardType: decimal,
          decoration: InputDecoration(
            labelText: 'Amount',
            suffixText: currency,
          ),
        ),
        gap,
        choices(
          transfer ? 'From' : 'Account',
          source,
          {
            for (final a in sources)
              a.id: global ? '${a.name} · ${a.currency}' : a.name,
          },
          (v) => setState(() {
            source = v;
            if (target == v || !accounts.any((a) => a.id == v)) target = null;
          }),
        ),
        if (mismatch)
          Text(
            'Select a ${draft!.currency} account or go back and enter the amount manually.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        gap,
        if (transfer) ...[
          if (accounts.length < 2)
            const Text(
              'Add another account in this currency to transfer funds.',
            )
          else
            choices('To', target, {
              for (final a in accounts)
                if (a.id != source) a.id: a.name,
            }, (v) => setState(() => target = v)),
        ] else if (widget.quick) ...[
          Text('Category', style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: 6,
            children: [
              for (final option in categories)
                if (option != 'Transfer')
                  ChoiceChip(
                    label: Text(option),
                    showCheckmark: false,
                    selected: category == option,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: category == option
                          ? Theme.of(context).colorScheme.onPrimary
                          : null,
                    ),
                    shape: const StadiumBorder(),
                    onSelected: (_) => setState(() => category = option),
                  ),
            ],
          ),
        ] else
          choices('Category', category, {
            for (final c in categories)
              if (c != 'Transfer' || category == 'Transfer') c: c,
          }, (v) => setState(() => category = v)),
        gap,
        Material(
          color: Theme.of(context).colorScheme.panel,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(date),
            trailing: const Icon(Icons.expand_more),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
                initialDate: DateTime.parse(date),
              );
              if (picked != null && mounted) {
                setState(() => date = day(picked));
              }
            },
          ),
        ),
        gap,
        TextFormField(
          key: const ValueKey('entry-note'),
          controller: noteController,
          onChanged: (v) => note = v,
          maxLength: 300,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: draft == null
                ? 'Note'
                : kind == 'Income'
                ? 'Employer / note'
                : 'Merchant / note',
          ),
        ),
        if (draft?.vendorSuggestion != null)
          TextButton.icon(
            onPressed: () {
              noteController.text = draft!.vendorSuggestion!;
              note = noteController.text;
            },
            icon: const Icon(Icons.edit_note),
            label: Text('Use unverified name “${draft!.vendorSuggestion}”'),
          ),
        gap,
        if (!global && error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (!global) saveButton,
        if (original != null)
          TextButton(
            onPressed: () async {
              if (await confirmDelete(
                    context,
                    original!.kind == 'Transfer'
                        ? 'Undo the saved transfer of ${money(original!.amount)} in both accounts and remove the entry?'
                        : 'Undo the saved ${original!.kind.toLowerCase()} of ${money(original!.amount)} and remove the entry?',
                    revert: true,
                  ) &&
                  mounted) {
                save(revert: true);
              }
            },
            child: const Text('Revert entry'),
          ),
        if (original != null)
          TextButton(
            onPressed: () async {
              if (await confirmDelete(
                    context,
                    original!.kind == 'Transfer'
                        ? 'Remove this entry from both histories? Both balances will stay the same. You cannot revert it after deletion.'
                        : 'Remove this entry without changing the balance? You cannot revert it after deletion.',
                  ) &&
                  mounted) {
                save(delete: true);
              }
            },
            child: Text(
              'Delete entry',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
    if (global) {
      final compact =
          MediaQuery.sizeOf(context).height -
              MediaQuery.viewInsetsOf(context).bottom <
          260;
      final form = SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!compact && widget.quick)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Quick entry',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cancel',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            Expanded(child: fields),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: saveButton,
            ),
          ],
        ),
      );
      if (widget.quick) return form;
      return Scaffold(
        appBar: AppBar(title: const Text('Review slip')),
        body: form,
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(original == null ? 'New entry' : 'Edit entry'),
      ),
      body: SafeArea(child: fields),
    );
  }
}
