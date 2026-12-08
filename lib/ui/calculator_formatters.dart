import '../emi_logic.dart';

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String compactInr(double value) => formatInr(value, decimals: 0);

/// Labels the [monthIndex]-th (1-based) instalment relative to [firstEmi].
String monthLabel(DateTime firstEmi, int monthIndex) {
  final date = DateTime(firstEmi.year, firstEmi.month + monthIndex - 1);
  return '${_monthNames[date.month - 1]} ${date.year}';
}
