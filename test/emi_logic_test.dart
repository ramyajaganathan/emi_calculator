import 'package:flutter_test/flutter_test.dart';
import 'package:emi_calculator/emi_logic.dart';

void main() {
  group('calculateEmi', () {
    test('matches the standard formula (10,00,000 @ 10% for 5 years)', () {
      final r =
          calculateEmi(principal: 1000000, annualRatePercent: 10, months: 60);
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

  group('amortization schedule', () {
    final schedule =
        buildSchedule(principal: 1000000, annualRatePercent: 10, months: 60);

    test('has one row per month and ends at zero balance', () {
      expect(schedule.length, 60);
      expect(schedule.last.balance, 0);
    });

    test('principal parts add up to the loan amount', () {
      final sum = schedule.fold(0.0, (s, r) => s + r.principal);
      expect(sum, closeTo(1000000, 0.01));
    });

    test('interest parts add up to total interest', () {
      final sum = schedule.fold(0.0, (s, r) => s + r.interest);
      expect(sum, closeTo(274822.68, 1));
    });

    test('first month interest is balance * monthly rate', () {
      expect(schedule.first.interest, closeTo(1000000 * 0.10 / 12, 0.01));
    });

    test('balance never increases', () {
      for (var i = 1; i < schedule.length; i++) {
        expect(schedule[i].balance, lessThanOrEqualTo(schedule[i - 1].balance));
      }
    });

    test('0% interest schedule has no interest', () {
      final s =
          buildSchedule(principal: 120000, annualRatePercent: 0, months: 12);
      expect(s.every((r) => r.interest == 0), isTrue);
      expect(s.last.balance, 0);
    });

    test('groups into loan years, including a partial last year', () {
      expect(groupByYear(schedule).length, 5);
      final partial =
          buildSchedule(principal: 100000, annualRatePercent: 9, months: 25);
      final years = groupByYear(partial);
      expect(years.length, 3);
      expect(years.last.rows.length, 1);
      expect(years.last.closingBalance, 0);
    });
  });

  group('validation', () {
    test('amount', () {
      expect(validateAmount(''), isNotNull);
      expect(validateAmount('abc'), isNotNull);
      expect(validateAmount('500'), isNotNull);
      expect(validateAmount('50000'), isNull);
      expect(validateAmount('10,00,000'), isNull);
      expect(validateAmount('10,00,00,001'), isNotNull);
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

  group('formatting', () {
    test('formatInr uses Indian grouping', () {
      expect(formatInr(1234567.5), '₹12,34,567.50');
      expect(formatInr(999), '₹999.00');
      expect(formatInr(100000), '₹1,00,000.00');
    });

    test('formatInr can drop decimals', () {
      expect(formatInr(1234567.5, decimals: 0), '₹12,34,568');
    });

    test('groupIndian and parseAmount round-trip', () {
      expect(groupIndian('1000000'), '10,00,000');
      expect(groupIndian('999'), '999');
      expect(parseAmount('10,00,000'), 1000000);
    });
  });
}
