// Debug-only entry point. Run on a device with flutter run -t tool/ocr_smoke.dart.
// Both fixtures are rendered into private cache. No transactions are submitted.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pocket_ledger/main.dart' as app;
import 'package:pocket_ledger/scanner.dart';

Future<void> main() async {
  await app.main();
  final temp = await (await getTemporaryDirectory()).createTemp('slip-check-');
  try {
    for (final income in [false, true]) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      final lines = income
          ? [
              'SAMPLE PAYSLIP',
              'Employer: North Works',
              'Pay Date: 2026-12-25',
              'Gross pay  34500.00',
              'Net Pay BDT 31500.50',
            ]
          : [
              'PINE CAFE',
              'Date: 2026-12-25',
              'Lunch  300.00',
              'Tax  15.00',
              'TOTAL BDT 315.00',
            ];
      for (final (i, line) in lines.indexed) {
        final painter = TextPainter(
          text: TextSpan(
            text: line,
            style: const TextStyle(fontSize: 56, color: Colors.black),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(canvas, Offset(54, 40 + i * 100));
        painter.dispose();
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(1080, 600);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      final file = File('${temp.path}/sample.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      final draft = await recognizeFile(file.path);
      final matches =
          draft.income == income &&
          draft.amount == (income ? 3150050 : 31500) &&
          draft.date == '2026-12-25' &&
          draft.category == (income ? 'Salary' : 'Dining') &&
          (draft.vendorSuggestion ?? draft.vendor).toLowerCase() ==
              (income ? 'north works' : 'pine cafe');
      debugPrint(
        'SlipCheck ${income ? "payslip" : "receipt"} ${matches ? "PASS" : "FAIL"} vendor=${draft.vendor} suggestion=${draft.vendorSuggestion} date=${draft.date} amount=${draft.amount} confidence=${draft.confidence} category=${draft.category}',
      );
    }
  } finally {
    await temp.delete(recursive: true);
  }
}
