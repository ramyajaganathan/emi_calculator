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

String? validateAmount(String? v) {
  final n = double.tryParse((v ?? '').trim());
  if (n == null) return 'Enter a valid number';
  if (n < EmiLimits.minAmount || n > EmiLimits.maxAmount) {
    return 'Amount must be between 1,000 and 10,00,00,000';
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

/// Formats a number with Indian digit grouping, e.g. 1234567.5 -> ₹12,34,567.50
String formatInr(double value) {
  final fixed = value.toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts[0];
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final chunks = <String>[];
    while (rest.length > 2) {
      chunks.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) chunks.insert(0, rest);
    grouped = '${chunks.join(',')},$last3';
  }
  return '₹$grouped.${parts[1]}';
}
