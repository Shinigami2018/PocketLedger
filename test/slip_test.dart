import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_ledger/slip.dart';

void main() {
  test(
    'uncertain name stays opt-in and net payable on a bill remains an expense',
    () {
      final draft = parseSlip(const [
        SlipLine('Pine Cafe', .82),
        SlipLine('Net payable 1,245,000.55', .9),
      ]);
      expect(draft.vendorSuggestion, 'Pine Cafe');
      expect(draft.vendor, isEmpty);
      expect(draft.income, isFalse);
      expect(draft.amount, 124500055);
    },
  );
  test('85 percent is inclusive and unknown, weak and conflicting totals stay blank', () {
    for (final score in [null, .0, .849, .85, .99]) {
      final draft = parseSlip([SlipLine('Total BDT 1,234.56', score)]);
      expect(draft.amount, (score ?? 0) >= .85 ? 123456 : null);
      expect(draft.confidence, score);
    }
    expect(
      parseSlip(const [
        SlipLine('Total 44.00', .9),
        SlipLine('Total 67.00', .99),
      ]).amount,
      isNull,
    );
    expect(
      parseSlip(const [
        SlipLine('Subtotal 20.00', .99),
        SlipLine('VAT 6.00', .99),
      ]).amount,
      isNull,
    );
    expect(parseSlip([]).amount, isNull);
  });

  test('out of order blocks pair totals with the correct price and conservatively score them', () {
    final draft = parseSlip(
      orderedLines([
        {
          'x': 200,
          'y': 182,
          'height': 20,
          'text': 'Tk 560.25',
          'confidence': .97,
        },
        {
          'x': 15,
          'y': 180,
          'height': 19,
          'text': 'Grand total',
          'confidence': .87,
        },
        {
          'x': 15,
          'y': 20,
          'height': 23,
          'text': 'Corner Cafe',
          'confidence': .95,
        },
        {
          'x': 15,
          'y': 45,
          'height': 20,
          'text': 'Date 29/02/2024',
          'confidence': .95,
        },
        {
          'x': 15,
          'y': 85,
          'height': 20,
          'text': 'Rice 500.00',
          'confidence': .93,
        },
        {
          'x': 15,
          'y': 105,
          'height': 20,
          'text': 'Subtotal 500.00',
          'confidence': .99,
        },
        {
          'x': 15,
          'y': 210,
          'height': 20,
          'text': 'Change 40.00',
          'confidence': .99,
        },
      ]),
    );
    expect(draft.amount, 56025);
    expect(draft.currency, 'BDT');
    expect(draft.confidence, .87);
    expect(draft.items.single, (label: 'Rice', amount: 50000));
    expect(draft.vendor, 'Corner Cafe');
    expect(draft.category, 'Dining');
    expect(draft.date, '2024-02-29');
    expect(draft.income, isFalse);
  });

  test(
    'payslip prefers net pay, supports grouped digits and named pay dates',
    () {
      final draft = parseSlip(const [
        SlipLine('Salary Slip', .98),
        SlipLine('Employer: Example Company', .95),
        SlipLine('Pay Date: 21 Dec 2026', .96),
        SlipLine('Gross pay 150000', .99),
        SlipLine('Total earnings 150000', .96),
        SlipLine('Net Pay', .95),
        SlipLine('BDT 1,42,500.00', .86),
      ]);
      expect(draft.amount, 14250000);
      expect(draft.confidence, .86);
      expect(draft.vendor, 'Example Company');
      expect(draft.income, isTrue);
      expect(draft.category, 'Salary');
      expect(draft.date, '2026-12-21');
      expect(
        parseSlip(const [
          SlipLine('PAYSLIP', .99),
          SlipLine('Gross pay 600', .99),
        ]).amount,
        isNull,
      );
    },
  );

  test('invalid dates and amounts are never silently normalized', () {
    final draft = parseSlip(const [
      SlipLine('TOWN MART', .50),
      SlipLine('2026-02-30', .96),
      SlipLine('TOTAL 83.699', .99),
    ]);
    expect(draft.date, isNull);
    expect(draft.amount, isNull);
    expect(draft.vendor, isEmpty);
  });
}
