import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/utils/age.dart';

void main() {
  test('whole years, months and days', () {
    final a = Age.between(DateTime(2022, 3, 15), DateTime(2026, 12, 11));
    expect((a.years, a.months, a.days), (4, 8, 26));
    expect(a.totalMonths, 56);
    expect(a.label, '4 y 8 m');
  });

  test('borrows days from the previous month', () {
    // 31 Jan -> 1 Mar 2026: February has 28 days.
    final a = Age.between(DateTime(2026, 1, 31), DateTime(2026, 3, 1));
    expect((a.years, a.months, a.days), (0, 1, 1));
  });

  test('labels for babies', () {
    expect(Age.between(DateTime(2026, 12, 1), DateTime(2026, 12, 11)).label, '10 days');
    expect(Age.between(DateTime(2026, 12, 10), DateTime(2026, 12, 11)).label, '1 day');
    expect(Age.between(DateTime(2026, 4, 11), DateTime(2026, 12, 11)).label, '8 months');
    expect(Age.between(DateTime(2026, 11, 11), DateTime(2026, 12, 11)).label, '1 month');
  });

  test('birthday on 29 February', () {
    final a = Age.between(DateTime(2024, 2, 29), DateTime(2025, 2, 28));
    expect((a.years, a.months), (0, 11));
    expect(Age.between(DateTime(2024, 2, 29), DateTime(2025, 3, 1)).years, 1);
  });

  test('future date of birth is negative', () {
    expect(Age.between(DateTime(2027, 1, 1), DateTime(2026, 12, 11)).isNegative, isTrue);
  });

  test('daysBetween ignores time of day', () {
    expect(daysBetween(DateTime(2026, 3, 1, 23), DateTime(2026, 3, 31, 1)), 30);
  });
}
