import 'package:meta/meta.dart';

/// A calendar date without a time or a time zone.
///
/// Planner dates are civil dates: "Gym on Monday" stays on Monday wherever
/// the phone is. Arithmetic runs on UTC midnights, so daylight-saving
/// changes never shift a date.
@immutable
class LocalDate implements Comparable<LocalDate> {
  /// Normalises overflow, so `LocalDate(2026, 1, 32)` is 1 February.
  factory LocalDate(int year, int month, int day) =>
      LocalDate._fromUtc(DateTime.utc(year, month, day));

  LocalDate._fromUtc(DateTime utc)
    : year = utc.year,
      month = utc.month,
      day = utc.day;

  /// The civil date of a wall-clock [DateTime], ignoring its time.
  factory LocalDate.of(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// Parses `yyyy-MM-dd`.
  factory LocalDate.parse(String text) {
    final match = _iso.firstMatch(text);
    if (match == null) throw FormatException('Not a date', text);
    final date = LocalDate(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (date.toIso() != text) throw FormatException('Not a real date', text);
    return date;
  }

  static LocalDate? tryParse(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return LocalDate.parse(text);
    } on FormatException {
      return null;
    }
  }

  static final _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// UTC midnight of this date, the form the rrule package expects.
  DateTime get utcMidnight => _utc;

  /// 1 is Monday and 7 is Sunday, as in [DateTime.weekday].
  int get weekday => _utc.weekday;

  LocalDate addDays(int days) =>
      LocalDate._fromUtc(_utc.add(Duration(days: days)));

  /// Adds months and clamps the day, so 31 January plus one month is
  /// 28 or 29 February.
  LocalDate addMonths(int months) {
    final firstOfTarget = LocalDate(year, month + months, 1);
    final last = firstOfTarget.daysInMonth;
    return LocalDate(
      firstOfTarget.year,
      firstOfTarget.month,
      day > last ? last : day,
    );
  }

  /// Whole days from this date to [other]; negative when [other] is earlier.
  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;
  LocalDate get firstOfMonth => LocalDate(year, month, 1);
  LocalDate get lastOfMonth => LocalDate(year, month, daysInMonth);
  bool get isLastDayOfMonth => day == daysInMonth;

  /// Which occurrence of its weekday this is in the month: 1 to 5.
  int get weekdayOrdinal => (day - 1) ~/ 7 + 1;

  /// Whether no later date in this month falls on the same weekday.
  bool get isLastWeekdayOfMonth => day + 7 > daysInMonth;

  /// The first day of the week containing this date. [weekStart] uses
  /// [DateTime.weekday] numbering.
  LocalDate startOfWeek(int weekStart) {
    final offset = (weekday - weekStart + 7) % 7;
    return addDays(-offset);
  }

  /// This date at a local wall-clock minute of the day. Minutes past 1439
  /// roll into the next day.
  DateTime atMinute(int minuteOfDay) =>
      DateTime(year, month, day, 0, minuteOfDay);

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;
  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  bool isWithin(LocalDate from, LocalDate to) => this >= from && this <= to;

  static LocalDate min(LocalDate a, LocalDate b) => a <= b ? a : b;
  static LocalDate max(LocalDate a, LocalDate b) => a >= b ? a : b;

  int get _ordinal => year * 10000 + month * 100 + day;

  @override
  int compareTo(LocalDate other) => _ordinal.compareTo(other._ordinal);

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other._ordinal == _ordinal;

  @override
  int get hashCode => _ordinal;

  String toIso() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  String toString() => toIso();
}

/// Every date from [from] to [to], both included.
Iterable<LocalDate> daysBetween(LocalDate from, LocalDate to) sync* {
  for (var d = from; d <= to; d = d.addDays(1)) {
    yield d;
  }
}
