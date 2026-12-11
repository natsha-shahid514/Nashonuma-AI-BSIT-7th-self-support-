/// A calendar age: whole years, months and days between a birth date and a day.
class Age {
  const Age(this.years, this.months, this.days);

  /// The WHO growth references cover children and adolescents up to 19 years.
  static const maxYears = 19;

  /// Age on [on] for a child born on [dateOfBirth]. Time of day is ignored.
  factory Age.between(DateTime dateOfBirth, DateTime on) {
    var totalMonths = (on.year - dateOfBirth.year) * 12 + on.month - dateOfBirth.month;
    if (on.day < dateOfBirth.day) totalMonths--;
    // Step whole months from the birth date; a day that doesn't exist in the
    // target month (e.g. 31 Jan + 1 month) falls on that month's last day.
    final days = daysBetween(_addMonths(dateOfBirth, totalMonths), on);
    // Dart's % is never negative, so a future birth date gives negative years
    // with 0-11 months, and isNegative stays correct.
    final months = totalMonths % 12;
    return Age((totalMonths - months) ~/ 12, months, days);
  }

  static DateTime _addMonths(DateTime d, int months) {
    final firstOfTarget = DateTime(d.year, d.month + months);
    final lastDay = DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
    return DateTime(firstOfTarget.year, firstOfTarget.month, d.day > lastDay ? lastDay : d.day);
  }

  final int years;
  final int months;
  final int days;

  int get totalMonths => years * 12 + months;

  bool get isNegative => years < 0;

  /// Short label: "12 days", "8 months", "3 y 4 m".
  String get label {
    if (years == 0 && months == 0) return '$days ${days == 1 ? 'day' : 'days'}';
    if (years == 0) return '$months ${months == 1 ? 'month' : 'months'}';
    return '$years y $months m';
  }
}

/// Whole days between two dates, ignoring time zones and daylight saving.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
