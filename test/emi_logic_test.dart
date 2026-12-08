import 'package:flutter_test/flutter_test.dart';
import 'package:emi_calculator/emi_logic.dart';

void main() {
  group('calculateEmi', () {
    test('matches the standard formula (10,00,000 @ 10% for 5 years)', () {
      final r = calculateEmi(
          principal: 1000000, annualRatePercent: 10, months: 60);
      expect(r.emi, closeTo(21247.04, 0.01));
      expect(r.totalPayment, closeTo(1274822.68, 0.5));
      expect(r.totalInterest, closeTo(274822.68, 0.5));
    });

    test('0% interest divides principal evenly', () {
      final r =
          calculateEmi(principal: 120000, annualRatePercent: 0, months: 12);
      expect(r.emi, 10000);
      expect(r.totalInterest, 0);
    });
  });

  group('validation', () {
    test('amount', () {
      expect(validateAmount(''), isNotNull);
      expect(validateAmount('abc'), isNotNull);
      expect(validateAmount('500'), isNotNull);
      expect(validateAmount('50000'), isNull);
    });

    test('rate', () {
      expect(validateRate('0'), isNotNull);
      expect(validateRate('51'), isNotNull);
      expect(validateRate('8.5'), isNull);
    });

    test('tenure respects the unit', () {
      expect(validateTenure('31', tenureInYears: true), isNotNull);
      expect(validateTenure('30', tenureInYears: true), isNull);
      expect(validateTenure('361', tenureInYears: false), isNotNull);
      expect(validateTenure('24', tenureInYears: false), isNull);
      expect(validateTenure('0', tenureInYears: false), isNotNull);
    });
  });

  test('formatInr uses Indian grouping', () {
    expect(formatInr(1234567.5), '₹12,34,567.50');
    expect(formatInr(999), '₹999.00');
    expect(formatInr(100000), '₹1,00,000.00');
  });
}
