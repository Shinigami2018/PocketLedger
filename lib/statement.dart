import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ledger.dart';

class Statement {
  final Account account;
  final String? start, end;
  final List<Entry> entries;
  final int opening;
  int get closing =>
      opening +
      entries.fold<int>(0, (sum, e) => sum + e.change) +
      account.adjustments.entries
          .where(
            (e) =>
                (start == null || e.key.compareTo(start!) >= 0) &&
                (end == null || e.key.compareTo(end!) <= 0),
          )
          .fold<int>(0, (sum, e) => sum + e.value);

  Statement(this.account, List<Entry> history, {this.start, this.end})
    : opening = start == null
          ? account.opening
          : account.opening +
                history
                    .where((e) => e.date.compareTo(start) < 0)
                    .fold<int>(0, (sum, e) => sum + e.change) +
                account.adjustments.entries
                    .where((e) => e.key.compareTo(start) < 0)
                    .fold<int>(0, (sum, e) => sum + e.value),
      entries = history
          .where(
            (e) =>
                (start == null || e.date.compareTo(start) >= 0) &&
                (end == null || e.date.compareTo(end) <= 0),
          )
          .toList();

  List<Entry> search(String text) {
    final query = text.trim().toLowerCase();
    return entries
        .where(
          (e) => [
            e.kind,
            e.note,
            e.peer,
            e.category,
            e.date,
            money(e.amount),
          ].any((field) => field.toLowerCase().contains(query)),
        )
        .toList();
  }

  List<List<String>> get rows => [
    ['Date', 'Type', 'Category', 'Other account', 'Note', 'Change', 'Balance'],
    [start ?? '', 'Opening', '', '', '', '', money(opening)],
    for (final e in entries)
      [
        e.date,
        e.kind,
        e.category,
        e.peer,
        e.note,
        money(e.change),
        money(e.balance),
      ],
    [end ?? '', 'Closing', '', '', '', '', money(closing)],
  ];

  Uint8List csv() {
    String field(String value) {
      // Neutralize spreadsheet formulas in user-entered text.
      if (RegExp(r'^\s*[=+@-]').hasMatch(value) &&
          !RegExp(r'^-\d+\.\d\d$').hasMatch(value)) {
        value = "'$value";
      }
      return '"${value.replaceAll('"', '""')}"';
    }

    return utf8.encode(
      [
        ['Account', 'Currency', ...rows.first],
        for (final row in rows.skip(1))
          [account.name, account.currency, ...row],
      ].map((row) => row.map(field).join(',')).join('\r\n'),
    );
  }

  Future<Uint8List> pdf() async {
    final table = rows;
    if ([
      account.name,
      ...table.expand((row) => row),
    ].any((text) => text.runes.any((code) => code > 255))) {
      throw const FormatException(
        'The PDF font cannot display some text. Export as CSV to preserve it.',
      );
    }
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        maxPages: entries.length + 4,
        header: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 16),
          child: pw.Text(
            'PocketLedger   /   ${account.name}   /   ${account.currency}',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
        ),
        footer: (context) =>
            pw.Text('Page ${context.pageNumber} of ${context.pagesCount}'),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            data: table,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal900),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
            columnWidths: {4: const pw.FlexColumnWidth(2)},
            cellAlignments: {
              5: pw.Alignment.centerRight,
              6: pw.Alignment.centerRight,
            },
          ),
        ],
      ),
    );
    return doc.save();
  }
}
