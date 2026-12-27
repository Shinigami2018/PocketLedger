import 'dart:math' as math;

import 'ledger.dart';

const minimumConfidence = .85;

class SlipLine {
  final String text;
  final double? confidence;
  const SlipLine(this.text, this.confidence);
  bool get trusted => (confidence ?? 0) >= minimumConfidence;
}

// OCR often returns a left-aligned label and its price in different blocks.
// Group fragments by baseline before interpreting totals or item rows.
List<SlipLine> orderedLines(List<dynamic> boxes) {
  final parts = boxes
      .cast<Map>()
      .where((b) => b['text'].toString().trim().isNotEmpty)
      .toList();
  num coord(Map p, String key) => p[key] as num? ?? 0;
  parts.sort((a, b) => coord(a, 'y').compareTo(coord(b, 'y')));
  final rows = <List<Map>>[];
  for (final part in parts) {
    if (rows.isEmpty ||
        (coord(part, 'y') - coord(rows.last.first, 'y')).abs() >
            .48 *
                math.min(
                  coord(part, 'height'),
                  coord(rows.last.first, 'height'),
                ) ||
        part['y'] == null) {
      rows.add([part]);
    } else {
      rows.last.add(part);
    }
  }
  return rows.map((row) {
    row.sort((a, b) => coord(a, 'x').compareTo(coord(b, 'x')));
    final scores = row
        .map((p) => (p['confidence'] as num?)?.toDouble())
        .toList();
    return SlipLine(
      row.map((p) => p['text'].toString().trim()).join(' '),
      scores.contains(null) ? null : scores.cast<double>().reduce(math.min),
    );
  }).toList();
}

class SlipDraft {
  final String vendor, category;
  final String? vendorSuggestion;
  final String? date, currency;
  final bool income;
  final int? amount;
  final double? confidence;
  final List<({String label, int amount})> items;
  const SlipDraft({
    required this.vendor,
    this.vendorSuggestion,
    required this.category,
    required this.date,
    required this.currency,
    required this.income,
    required this.amount,
    required this.confidence,
    required this.items,
  });
}

RegExp _pattern(String value) => RegExp(value, caseSensitive: false);
final _net = _pattern(
  r'\b(?:net\s*(?:pay|salary|wages|earnings)|take[- ]home(?: pay)?)\b',
);
final _grand = _pattern(
  r'\b(?:grand\s*total|total\s*(?:amount\s*)?(?:due|payable|paid)|amount\s*(?:due|payable|paid)|balance\s*due|net payable|final\s*total)\b',
);
final _total = _pattern(r'\btotal\b');
final _skip = _pattern(
  r'\b(?:sub\s*total|total (?:tax|discount|items?|savings?|quantity|deductions?|earnings|vat)|change|cash tendered|gross pay)\b',
);
final _datePattern = _pattern(
  r'\b(\d{4}|\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b',
);
final _namedDate = _pattern(
  r'\b(\d{1,2})[\s-]+(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*[,\s-]+(\d{4})\b',
);
final _price = _pattern(
  r'(?:^|\s|[:=৳$£€]|BDT|USD|TK\.?)(\d{1,3}(?:,\d{3})+|\d{1,2}(?:,\d{2})+,\d{3}|\d+)(\.\d{1,2})?\s*(?:BDT|TK\.?|USD|EUR|GBP|/-)?$',
);
final _codes = _pattern('\\b(${currencies.join("|")})\\b');

String? _date(String text) {
  final numeric = _datePattern.firstMatch(text);
  final named = _namedDate.firstMatch(text);
  if (numeric == null && named == null) return null;
  final m = numeric ?? named!;
  final iso = m[1]!.length == 4;
  final d = int.parse(m[iso ? 3 : 1]!);
  var year = int.parse(m[iso ? 1 : 3]!);
  if (year < 100) year += 2000;
  final month = numeric != null
      ? int.parse(m[2]!)
      : 1 +
            'jan feb mar apr may jun jul aug sep oct nov dec'
                .split(' ')
                .indexOf(m[2]!.toLowerCase());
  final date = DateTime.utc(year, month, d);
  if (year < 1900 ||
      year > 2200 ||
      date.year != year ||
      date.month != month ||
      date.day != d) {
    return null;
  }
  return day(date);
}

String _category(String text) {
  for (final (word, category) in const [
    (r'restaurant|cafe|coffee|pizza|bakery|burger|dining|food court', 'Dining'),
    (
      r'grocery|groceries|supermarket|superstore|mart|fresh market',
      'Groceries',
    ),
    (r'electricity|utility|internet|water bill|gas bill|broadband', 'Bills'),
    (r'taxi|uber|flight|railway|hotel|bus fare', 'Travel'),
    (r'rent|landlord', 'Rent'),
    (r'cinema|movie|theatre', 'Entertainment'),
  ]) {
    if (_pattern('\\b($word)\\b').hasMatch(text)) return category;
  }
  return 'Other';
}

SlipDraft parseSlip(List<SlipLine> lines) {
  final text = lines.map((l) => l.text).join('\n');
  final income =
      _net.hasMatch(text) ||
      _pattern(r'\b(?:pay\s*slip|salary slip|pay stub|payroll)\b')
          .hasMatch(text);
  final items = <({String label, int amount})>[];
  String? date, currency;
  String vendor = '';
  String? vendorSuggestion;
  int priority = 0;
  int? candidate;
  double? confidence;
  bool conflict = false;
  for (final (index, line) in lines.indexed) {
    final value = line.text.trim();
    final detectedDate = _date(value);
    if (line.trusted &&
        detectedDate != null &&
        (date == null ||
            _pattern(r'\b(?:pay|payment|invoice|transaction) date\b')
                .hasMatch(value))) {
      date = detectedDate;
    }
    final explicit = _pattern(
      r'^(?:vendor|merchant|store|employer|company)(?: name)?\s*[:\-]\s*(.+)$',
    ).firstMatch(value);
    if (value.length <= 100) {
      if (explicit != null) {
        final name = explicit[1]!.trim();
        vendor = line.trusted ? name : '';
        vendorSuggestion = line.trusted ? null : name;
      } else if (index < 4 &&
          vendor.isEmpty &&
          vendorSuggestion == null &&
          !_price.hasMatch(value) &&
          _pattern('[a-z]{3}').hasMatch(value) &&
          !_pattern(
            r'\d{3}|[:@]|\b(?:receipt|invoice|payslip|pay slip|salary slip|payroll|date|total|cashier|employee|net|tax|tel|phone|www|subtotal|amount)\b',
          ).hasMatch(value)) {
        if (line.trusted) {
          vendor = value;
        } else {
          vendorSuggestion = value;
        }
      }
    }
    if (detectedDate != null || _skip.hasMatch(value)) continue;
    final rank =
        _net.hasMatch(value) ||
            (income && _pattern(r'\bnet payable\b').hasMatch(value))
        ? 3
        : income
        ? 0
        : _grand.hasMatch(value)
        ? 2
        : _total.hasMatch(value)
        ? 1
        : 0;
    var match = _price.firstMatch(value);
    double? score = line.confidence;
    var amountLine = value;
    if (rank > 0 && match == null && index + 1 < lines.length) {
      final below = lines[index + 1];
      if (_pattern(
        r'^(?:(?:BDT|USD|TK\.?|[৳$£€])\s*)?[\d,.]+(?:\s*(?:BDT|TK|USD|/-))?$',
      ).hasMatch(below.text)) {
        amountLine = below.text;
        match = _price.firstMatch(amountLine);
        score = score == null || below.confidence == null
            ? null
            : math.min(score, below.confidence!);
      }
    }
    if (match == null) continue;
    int amount;
    try {
      amount = parseMoney(match[1]!.replaceAll(',', '') + (match[2] ?? ''));
    } on FormatException {
      continue;
    }
    if (amount <= 0) continue;
    if (rank == 0) {
      final label = value.substring(0, match.start).trim();
      if (!income &&
          line.trusted &&
          label.isNotEmpty &&
          match[2] != null &&
          !_pattern(
            r'\b(?:vat|tax|cash|discount|card|paid|tender|balance|rounding|service charge)\b',
          ).hasMatch(label)) {
        items.add((label: label, amount: amount));
      }
      continue;
    }
    if (rank < priority) continue;
    if (rank > priority) conflict = false;
    if (rank == priority && candidate != amount) conflict = true;
    priority = rank;
    candidate = amount;
    confidence = score;
    final combined = '$value $amountLine';
    currency = _codes.firstMatch(combined)?.group(1)?.toUpperCase();
    if (currency == null && _pattern(r'৳|\btk\b').hasMatch(combined)) {
      currency = 'BDT';
    }
  }
  return SlipDraft(
    vendor: vendor,
    vendorSuggestion: vendorSuggestion,
    category: income ? 'Salary' : _category(text),
    income: income,
    date: date,
    currency: currency,
    items: items,
    amount: !conflict && (confidence ?? 0) >= minimumConfidence
        ? candidate
        : null,
    confidence: conflict ? null : confidence,
  );
}
