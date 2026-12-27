import 'package:intl/intl.dart';

final _whole = NumberFormat.decimalPattern('en_US');
String displayAmount(int value) {
  final cents = (value.abs() % 100).toString().padLeft(2, '0');
  return '${value < 0 ? "−" : ""}${_whole.format(value.abs() ~/ 100)}.$cents';
}
