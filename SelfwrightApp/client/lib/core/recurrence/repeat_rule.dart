import 'package:meta/meta.dart';
import 'package:rrule/rrule.dart';

import '../time/local_date.dart';

enum RepeatFrequency { daily, weekly, monthly, yearly }

/// How a monthly or yearly rule picks its day.
enum MonthlyPattern {
  /// The same day number, such as the 14th. Months without it are skipped,
  /// as RFC 5545 requires.
  dayOfMonth,

  /// The last day of the month.
  lastDay,

  /// The Nth weekday, such as the second Tuesday.
  nthWeekday,

  /// The last weekday of its kind, such as the last Friday.
  lastWeekday,
}

/// A calendar repeat rule, stored as an RFC 5545 RRULE string.
///
/// The rule keeps explicit parameters (which weekdays, which day of the
/// month) rather than deriving them from the start date, so a series split
/// in two keeps its pattern.
@immutable
class RepeatRule {
  const RepeatRule({
    required this.frequency,
    this.interval = 1,
    this.weekdays = const {},
    this.pattern = MonthlyPattern.dayOfMonth,
    this.monthDay,
    this.month,
    this.ordinal,
    this.ordinalWeekday,
    this.until,
    this.count,
  });

  factory RepeatRule.daily({int interval = 1}) =>
      RepeatRule(frequency: RepeatFrequency.daily, interval: interval);

  factory RepeatRule.weekdays() => const RepeatRule(
    frequency: RepeatFrequency.weekly,
    weekdays: {1, 2, 3, 4, 5},
  );

  factory RepeatRule.weekly(
    LocalDate anchor, {
    int interval = 1,
    Set<int>? days,
  }) => RepeatRule(
    frequency: RepeatFrequency.weekly,
    interval: interval,
    weekdays: days ?? {anchor.weekday},
  );

  factory RepeatRule.monthly(
    LocalDate anchor, {
    MonthlyPattern pattern = MonthlyPattern.dayOfMonth,
    int interval = 1,
  }) => RepeatRule(
    frequency: RepeatFrequency.monthly,
    interval: interval,
    pattern: pattern,
    monthDay: pattern == MonthlyPattern.dayOfMonth ? anchor.day : null,
    ordinal: _ordinalFor(anchor, pattern),
    ordinalWeekday: _isWeekdayPattern(pattern) ? anchor.weekday : null,
  );

  factory RepeatRule.yearly(
    LocalDate anchor, {
    MonthlyPattern pattern = MonthlyPattern.dayOfMonth,
    int interval = 1,
  }) => RepeatRule(
    frequency: RepeatFrequency.yearly,
    interval: interval,
    pattern: pattern,
    month: anchor.month,
    monthDay: pattern == MonthlyPattern.dayOfMonth ? anchor.day : null,
    ordinal: _ordinalFor(anchor, pattern),
    ordinalWeekday: _isWeekdayPattern(pattern) ? anchor.weekday : null,
  );

  final RepeatFrequency frequency;
  final int interval;

  /// Weekly rules: the days it repeats on, 1 (Monday) to 7 (Sunday).
  final Set<int> weekdays;

  /// Monthly and yearly rules: how the day is picked.
  final MonthlyPattern pattern;

  /// The day number for [MonthlyPattern.dayOfMonth].
  final int? monthDay;

  /// Yearly rules: the month, 1 to 12.
  final int? month;

  /// 1 to 4 for [MonthlyPattern.nthWeekday], -1 for
  /// [MonthlyPattern.lastWeekday].
  final int? ordinal;

  /// The weekday for the two weekday patterns.
  final int? ordinalWeekday;

  /// The last date an occurrence may fall on, included.
  final LocalDate? until;

  /// The total number of occurrences, counted from the start date.
  final int? count;

  bool get endsNever => until == null && count == null;

  /// The monthly patterns a start date allows, in the order a picker shows.
  static List<MonthlyPattern> patternsFor(LocalDate anchor) => [
    MonthlyPattern.dayOfMonth,
    if (anchor.weekdayOrdinal <= 4) MonthlyPattern.nthWeekday,
    if (anchor.isLastWeekdayOfMonth) MonthlyPattern.lastWeekday,
    if (anchor.isLastDayOfMonth) MonthlyPattern.lastDay,
  ];

  static bool _isWeekdayPattern(MonthlyPattern p) =>
      p == MonthlyPattern.nthWeekday || p == MonthlyPattern.lastWeekday;

  static int? _ordinalFor(LocalDate anchor, MonthlyPattern pattern) =>
      switch (pattern) {
        MonthlyPattern.nthWeekday => anchor.weekdayOrdinal.clamp(1, 4),
        MonthlyPattern.lastWeekday => -1,
        _ => null,
      };

  RepeatRule copyWith({
    RepeatFrequency? frequency,
    int? interval,
    Set<int>? weekdays,
    MonthlyPattern? pattern,
    Object? monthDay = _unset,
    Object? month = _unset,
    Object? ordinal = _unset,
    Object? ordinalWeekday = _unset,
    Object? until = _unset,
    Object? count = _unset,
  }) => RepeatRule(
    frequency: frequency ?? this.frequency,
    interval: interval ?? this.interval,
    weekdays: weekdays ?? this.weekdays,
    pattern: pattern ?? this.pattern,
    monthDay: monthDay == _unset ? this.monthDay : monthDay as int?,
    month: month == _unset ? this.month : month as int?,
    ordinal: ordinal == _unset ? this.ordinal : ordinal as int?,
    ordinalWeekday: ordinalWeekday == _unset
        ? this.ordinalWeekday
        : ordinalWeekday as int?,
    until: until == _unset ? this.until : until as LocalDate?,
    count: count == _unset ? this.count : count as int?,
  );

  /// Ends on a date, replacing any count.
  RepeatRule endingOn(LocalDate? date) => copyWith(until: date, count: null);

  /// Ends after [times] occurrences, replacing any end date.
  RepeatRule endingAfter(int? times) => copyWith(count: times, until: null);

  /// The same rule ending the day before [day], used to split a series.
  RepeatRule endingBefore(LocalDate day) => endingOn(day.addDays(-1));

  /// Follows a moved start date when the rule was derived from the old one,
  /// so "every week on Wednesday" becomes "every week on Thursday".
  RepeatRule followAnchor(LocalDate from, LocalDate to) {
    if (from == to) return this;
    switch (frequency) {
      case RepeatFrequency.daily:
        return this;
      case RepeatFrequency.weekly:
        if (weekdays.length == 1 && weekdays.contains(from.weekday)) {
          return copyWith(weekdays: {to.weekday});
        }
        return this;
      case RepeatFrequency.monthly:
        if (_matchesAnchor(from)) {
          final next = RepeatRule.monthly(
            to,
            pattern: patternsFor(to).contains(pattern)
                ? pattern
                : MonthlyPattern.dayOfMonth,
            interval: interval,
          );
          return next.copyWith(until: until, count: count);
        }
        return this;
      case RepeatFrequency.yearly:
        if (_matchesAnchor(from) && month == from.month) {
          final next = RepeatRule.yearly(
            to,
            pattern: patternsFor(to).contains(pattern)
                ? pattern
                : MonthlyPattern.dayOfMonth,
            interval: interval,
          );
          return next.copyWith(until: until, count: count);
        }
        return this;
    }
  }

  bool _matchesAnchor(LocalDate anchor) => switch (pattern) {
    MonthlyPattern.dayOfMonth => monthDay == anchor.day,
    MonthlyPattern.lastDay => anchor.isLastDayOfMonth,
    MonthlyPattern.nthWeekday =>
      ordinal == anchor.weekdayOrdinal && ordinalWeekday == anchor.weekday,
    MonthlyPattern.lastWeekday =>
      anchor.isLastWeekdayOfMonth && ordinalWeekday == anchor.weekday,
  };

  static const _dayCodes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  /// The RRULE text, with the `RRULE:` prefix used in .ics files.
  String toRrule() {
    final parts = <String>['FREQ=${frequency.name.toUpperCase()}'];
    if (interval > 1) parts.add('INTERVAL=$interval');
    switch (frequency) {
      case RepeatFrequency.daily:
        break;
      case RepeatFrequency.weekly:
        final days = weekdays.toList()..sort();
        if (days.isNotEmpty) {
          parts.add('BYDAY=${days.map((d) => _dayCodes[d - 1]).join(',')}');
        }
      case RepeatFrequency.monthly:
      case RepeatFrequency.yearly:
        if (frequency == RepeatFrequency.yearly && month != null) {
          parts.add('BYMONTH=$month');
        }
        switch (pattern) {
          case MonthlyPattern.dayOfMonth:
            if (monthDay != null) parts.add('BYMONTHDAY=$monthDay');
          case MonthlyPattern.lastDay:
            parts.add('BYMONTHDAY=-1');
          case MonthlyPattern.nthWeekday:
          case MonthlyPattern.lastWeekday:
            final code = _dayCodes[(ordinalWeekday ?? 1) - 1];
            parts.add('BYDAY=${ordinal ?? 1}$code');
        }
    }
    if (until != null) {
      final u = until!;
      parts.add(
        'UNTIL=${u.year.toString().padLeft(4, '0')}'
        '${u.month.toString().padLeft(2, '0')}'
        '${u.day.toString().padLeft(2, '0')}T235959Z',
      );
    }
    if (count != null) parts.add('COUNT=$count');
    return 'RRULE:${parts.join(';')}';
  }

  /// Parses the subset of RRULE that [toRrule] writes. Returns null for
  /// anything else, such as rules imported from another calendar.
  static RepeatRule? tryParse(String? text) {
    if (text == null || text.isEmpty) return null;
    final body = text.startsWith('RRULE:') ? text.substring(6) : text;
    final values = <String, String>{};
    for (final part in body.split(';')) {
      final eq = part.indexOf('=');
      if (eq <= 0) return null;
      values[part.substring(0, eq).toUpperCase()] = part.substring(eq + 1);
    }
    final freq = RepeatFrequency.values
        .where((f) => f.name.toUpperCase() == values['FREQ'])
        .firstOrNull;
    if (freq == null) return null;
    const known = {
      'FREQ',
      'INTERVAL',
      'BYDAY',
      'BYMONTHDAY',
      'BYMONTH',
      'UNTIL',
      'COUNT',
      'WKST',
    };
    if (values.keys.any((k) => !known.contains(k))) return null;
    final interval = int.tryParse(values['INTERVAL'] ?? '1');
    if (interval == null || interval < 1) return null;
    LocalDate? until;
    if (values['UNTIL'] case final u?) {
      if (u.length < 8) return null;
      until = LocalDate.tryParse(
        '${u.substring(0, 4)}-${u.substring(4, 6)}-${u.substring(6, 8)}',
      );
      if (until == null) return null;
    }
    final count = values['COUNT'] == null
        ? null
        : int.tryParse(values['COUNT']!);
    if (values['COUNT'] != null && (count == null || count < 1)) return null;

    var rule = RepeatRule(
      frequency: freq,
      interval: interval,
      until: until,
      count: count,
    );
    final byDay = values['BYDAY'];
    final byMonthDay = values['BYMONTHDAY'];
    switch (freq) {
      case RepeatFrequency.daily:
        if (byDay != null || byMonthDay != null) return null;
      case RepeatFrequency.weekly:
        final days = <int>{};
        for (final code
            in (byDay ?? '').split(',').where((c) => c.isNotEmpty)) {
          final index = _dayCodes.indexOf(code);
          if (index < 0) return null;
          days.add(index + 1);
        }
        rule = rule.copyWith(weekdays: days);
      case RepeatFrequency.monthly:
      case RepeatFrequency.yearly:
        if (freq == RepeatFrequency.yearly) {
          final m = int.tryParse(values['BYMONTH'] ?? '');
          if (m == null || m < 1 || m > 12) return null;
          rule = rule.copyWith(month: m);
        }
        if (byMonthDay != null) {
          final d = int.tryParse(byMonthDay);
          if (d == -1) {
            rule = rule.copyWith(pattern: MonthlyPattern.lastDay);
          } else if (d != null && d >= 1 && d <= 31) {
            rule = rule.copyWith(
              pattern: MonthlyPattern.dayOfMonth,
              monthDay: d,
            );
          } else {
            return null;
          }
        } else if (byDay != null) {
          final match = RegExp(r'^(-?\d)([A-Z]{2})$').firstMatch(byDay);
          if (match == null) return null;
          final ord = int.parse(match[1]!);
          final day = _dayCodes.indexOf(match[2]!);
          if (day < 0 || ord == 0 || ord > 4 || ord < -1) return null;
          rule = rule.copyWith(
            pattern: ord == -1
                ? MonthlyPattern.lastWeekday
                : MonthlyPattern.nthWeekday,
            ordinal: ord,
            ordinalWeekday: day + 1,
          );
        } else {
          return null;
        }
    }
    return rule;
  }

  /// Dates this rule produces from [anchor] that fall in [from]..[to].
  List<LocalDate> datesBetween(LocalDate anchor, LocalDate from, LocalDate to) {
    final lower = LocalDate.max(anchor, from);
    if (to < lower) return const [];
    final instances = _parsed(toRrule()).getInstances(
      start: anchor.utcMidnight,
      after: lower.utcMidnight,
      includeAfter: true,
      before: to.addDays(1).utcMidnight,
    );
    return [
      for (final d in instances)
        if (LocalDate(d.year, d.month, d.day) >= anchor)
          LocalDate(d.year, d.month, d.day),
    ];
  }

  /// Dates in [from]..[to] the rule would have produced before [anchor], had
  /// it been running already. Its end is left out, being counted from
  /// [anchor] on.
  List<LocalDate> datesBefore(LocalDate anchor, LocalDate from, LocalDate to) {
    final last = LocalDate.min(to, anchor.addDays(-1));
    if (last < from) return const [];
    // Back by whole cycles, so "every other week" keeps to its weeks.
    var earlier = anchor;
    while (earlier > from) {
      earlier = switch (frequency) {
        RepeatFrequency.daily => earlier.addDays(-interval),
        RepeatFrequency.weekly => earlier.addDays(-7 * interval),
        RepeatFrequency.monthly => earlier.addMonths(-interval),
        RepeatFrequency.yearly => earlier.addMonths(-12 * interval),
      };
    }
    return endingOn(null).datesBetween(earlier, from, last);
  }

  /// Whether the rule produces [date] from [anchor].
  bool occursOn(LocalDate anchor, LocalDate date) =>
      datesBetween(anchor, date, date).isNotEmpty;

  /// How many occurrences fall before [day], counted from [anchor].
  int countBefore(LocalDate anchor, LocalDate day) =>
      day <= anchor ? 0 : datesBetween(anchor, anchor, day.addDays(-1)).length;

  /// The last date the rule can produce, or null when it never ends.
  LocalDate? lastDate(LocalDate anchor) {
    if (until != null) return until;
    if (count == null) return null;
    final instances = _parsed(toRrule())
        .getInstances(start: anchor.utcMidnight)
        .take(count!)
        .toList();
    if (instances.isEmpty) return anchor;
    final d = instances.last;
    return LocalDate(d.year, d.month, d.day);
  }

  static final _cache = <String, RecurrenceRule>{};

  static RecurrenceRule _parsed(String text) {
    final hit = _cache.remove(text);
    if (hit != null) {
      _cache[text] = hit;
      return hit;
    }
    final rule = RecurrenceRule.fromString(text);
    _cache[text] = rule;
    if (_cache.length > 256) _cache.remove(_cache.keys.first);
    return rule;
  }

  @override
  bool operator ==(Object other) =>
      other is RepeatRule && other.toRrule() == toRrule();

  @override
  int get hashCode => toRrule().hashCode;

  @override
  String toString() => toRrule();
}

const _unset = Object();
