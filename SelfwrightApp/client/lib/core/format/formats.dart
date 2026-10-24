import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../time/local_date.dart';

/// Formats used in the UI and in notifications, which have no widget
/// context and so cannot read the platform clock preference themselves.
class Formats {
  const Formats({this.locale = 'en', this.use24h = true});

  final String locale;
  final bool use24h;

  static final _ready = <String>{};

  /// Loads date names for the locale. Normally the widget localizations do
  /// this, but notifications are also built in a background isolate and in
  /// tests, where nothing else has. The data loads synchronously.
  DateFormat _format(String pattern) {
    if (_ready.add(locale)) initializeDateFormatting(locale);
    return DateFormat(pattern, locale);
  }

  String time(int minuteOfDay) {
    final m = minuteOfDay % (24 * 60);
    final h = m ~/ 60;
    final min = (m % 60).toString().padLeft(2, '0');
    if (use24h) return '${h.toString().padLeft(2, '0')}:$min';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:$min ${h < 12 ? 'AM' : 'PM'}';
  }

  /// An hour mark on the timeline: "21:00", or "21" when [short], for
  /// narrow panels. On a 12-hour clock always "9 PM"; "10:00 PM" would
  /// not fit the gutter.
  String hourLabel(int hour, {bool short = false}) {
    final h = hour % 24;
    if (!use24h) return '${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}';
    return short ? '$h' : time(h * 60);
  }

  DateTime _at(LocalDate d) => DateTime(d.year, d.month, d.day);

  /// "Fri 16 Oct"
  String shortDate(LocalDate d) => _format('EEE d MMM').format(_at(d));

  /// "Friday, 16 October"
  String longDate(LocalDate d) => _format('EEEE, d MMMM').format(_at(d));

  /// "16 October 2026"
  String fullDate(LocalDate d) => _format('d MMMM y').format(_at(d));

  /// "16 October"
  String dayMonth(LocalDate d) => _format('d MMMM').format(_at(d));

  /// "October 2026"
  String monthYear(LocalDate d) => _format('MMMM y').format(_at(d));

  /// "October"
  String monthName(int month) => _format('MMMM').format(DateTime(2026, month));

  /// "Monday" for 1.
  String weekdayName(int weekday) =>
      _format('EEEE').format(DateTime(2026, 10, 11 + weekday));

  /// "Mon" for 1.
  String weekdayShort(int weekday) =>
      _format('EEE').format(DateTime(2026, 10, 11 + weekday));

  /// "M" for 1.
  String weekdayLetter(int weekday) =>
      _format('EEEEE').format(DateTime(2026, 10, 11 + weekday));

  String number(num value) => NumberFormat.decimalPattern(locale).format(value);

  /// "69%" for 0.6875, or "68.75%" with two [decimals].
  String percent(double share, {int decimals = 0}) =>
      (NumberFormat.percentPattern(locale)..maximumFractionDigits = decimals)
          .format(share);
}
