import 'dart:math';

/// Result of an EMI calculation.
class EmiResult {
  final double emi;
  final double totalInterest;
  final double totalPayment;

  const EmiResult(this.emi, this.totalInterest, this.totalPayment);
}

/// Limits used for validation (kept in one place so UI and tests agree).
class EmiLimits {
  static const double minAmount = 1000;
  static const double maxAmount = 100000000; // 10 crore
  static const double minRate = 0.1;
  static const double maxRate = 50;
  static const int minMonths = 1;
  static const int maxMonths = 360; // 30 years
}

/// EMI = P * r * (1+r)^n / ((1+r)^n - 1), where r = annualRate / 12 / 100.
EmiResult calculateEmi({
  required double principal,
  required double annualRatePercent,
  required int months,
}) {
  final r = annualRatePercent / 12 / 100;
  final double emi;
  if (r == 0) {
    emi = principal / months;
  } else {
    final growth = pow(1 + r, months).toDouble();
    emi = principal * r * growth / (growth - 1);
  }
  final total = emi * months;
  return EmiResult(emi, total - principal, total);
}

// ---------------------------------------------------------------------------
// Amortization schedule
// ---------------------------------------------------------------------------

/// One monthly instalment split into its interest and principal parts.
class ScheduleRow {
  final int month; // 1-based
  final double interest;
  final double principal;
  final double balance; // outstanding after this payment

  const ScheduleRow({
    required this.month,
    required this.interest,
    required this.principal,
    required this.balance,
  });

  double get payment => interest + principal;
}

/// Month-by-month schedule. The last instalment clears whatever balance is
/// left so rounding never leaves a stray amount outstanding.
List<ScheduleRow> buildSchedule({
  required double principal,
  required double annualRatePercent,
  required int months,
}) {
  final r = annualRatePercent / 12 / 100;
  final emi = calculateEmi(
    principal: principal,
    annualRatePercent: annualRatePercent,
    months: months,
  ).emi;

  var balance = principal;
  final rows = <ScheduleRow>[];
  for (var m = 1; m <= months; m++) {
    final interest = balance * r;
    var principalPart = emi - interest;
    if (m == months || principalPart > balance) principalPart = balance;
    balance -= principalPart;
    if (balance < 0.005) balance = 0;
    rows.add(ScheduleRow(
      month: m,
      interest: interest,
      principal: principalPart,
      balance: balance,
    ));
  }
  return rows;
}

/// A loan year (months 1-12 = year 1, and so on) with its totals.
class YearSummary {
  final int year; // 1-based
  final List<ScheduleRow> rows;

  const YearSummary(this.year, this.rows);

  double get principalPaid => rows.fold(0.0, (s, r) => s + r.principal);
  double get interestPaid => rows.fold(0.0, (s, r) => s + r.interest);
  double get closingBalance => rows.last.balance;
}

List<YearSummary> groupByYear(List<ScheduleRow> schedule) {
  final years = <YearSummary>[];
  for (var i = 0; i < schedule.length; i += 12) {
    final end = min(i + 12, schedule.length);
    years.add(YearSummary(i ~/ 12 + 1, schedule.sublist(i, end)));
  }
  return years;
}

// ---------------------------------------------------------------------------
// Validation
// ---------------------------------------------------------------------------

/// Parses an amount that may contain thousands separators ("10,00,000").
double? parseAmount(String? v) =>
    double.tryParse((v ?? '').replaceAll(',', '').trim());

String? validateAmount(String? v) {
  final n = parseAmount(v);
  if (n == null) return 'Enter a valid amount';
  if (n < EmiLimits.minAmount || n > EmiLimits.maxAmount) {
    return 'Amount must be between ₹1,000 and ₹10,00,00,000';
  }
  return null;
}

String? validateRate(String? v) {
  final n = double.tryParse((v ?? '').trim());
  if (n == null) return 'Enter a valid number';
  if (n < EmiLimits.minRate || n > EmiLimits.maxRate) {
    return 'Rate must be between ${EmiLimits.minRate} and ${EmiLimits.maxRate}%';
  }
  return null;
}

/// [tenureInYears] decides whether the entered value is years or months.
String? validateTenure(String? v, {required bool tenureInYears}) {
  final n = int.tryParse((v ?? '').trim());
  if (n == null) return 'Enter a whole number';
  final months = tenureInYears ? n * 12 : n;
  if (n < 1 || months > EmiLimits.maxMonths) {
    return tenureInYears
        ? 'Tenure must be 1 to 30 years'
        : 'Tenure must be 1 to 360 months';
  }
  return null;
}

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

/// Groups a string of digits Indian-style: "1234567" -> "12,34,567".
String groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final chunks = <String>[];
  while (rest.length > 2) {
    chunks.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) chunks.insert(0, rest);
  return '${chunks.join(',')},$last3';
}

/// Formats a rupee value, e.g. 1234567.5 -> ₹12,34,567.50 (or ₹12,34,568
/// with `decimals: 0`).
String formatInr(double value, {int decimals = 2}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final grouped = groupIndian(parts[0]);
  return decimals > 0 ? '₹$grouped.${parts[1]}' : '₹$grouped';
}
