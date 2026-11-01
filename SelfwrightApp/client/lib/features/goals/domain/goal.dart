import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';

enum GoalComparator { atLeast, atMost }

enum GoalPeriod { daily, weekly, monthly, yearly, untilDate }

/// For latest-value goals: reach a level, or gain an amount over the
/// baseline.
enum TargetMode { reach, gain }

/// A target on a metric some module exposes, so one engine tracks goals in
/// every module, including ones added later.
@immutable
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.module,
    required this.measure,
    required this.aggregation,
    required this.comparator,
    required this.target,
    required this.period,
    required this.start,
    required this.createdAt,
    this.filter = const {},
    this.targetMode = TargetMode.reach,
    this.baseline,
    this.end,
    this.archived = false,
  });

  final String id;
  final String title;
  final String module;
  final String measure;
  final Map<String, Object?> filter;
  final Aggregation aggregation;
  final GoalComparator comparator;
  final double target;

  /// Used only by latest-value goals, which do not restart each period.
  final TargetMode targetMode;

  /// The metric's value on the start day, for latest-value goals.
  final double? baseline;
  final GoalPeriod period;
  final LocalDate start;

  /// Required for [GoalPeriod.untilDate].
  final LocalDate? end;
  final bool archived;
  final DateTime createdAt;

  bool get isLatest => aggregation == Aggregation.latest;

  /// Follows the sessions of one or more things that repeat, judged by the
  /// share attended.
  bool get isAttendance => aggregation == Aggregation.attendance;

  /// For attendance goals, the aim as a share of due sessions. [target]
  /// stores it as a percentage.
  double get aim => target / 100;

  /// What the goal follows. Attendance goals can follow several things,
  /// such as two routines, stored in [filter] as `{"targets": [...]}`;
  /// any other filter is a single target.
  List<Map<String, Object?>> get targets {
    final list = filter['targets'];
    if (list is! List) return [filter];
    return [
      for (final t in list)
        if (t is Map) t.cast<String, Object?>(),
    ];
  }

  Goal copyWith({String? title, bool? archived}) => Goal(
    id: id,
    title: title ?? this.title,
    module: module,
    measure: measure,
    filter: filter,
    aggregation: aggregation,
    comparator: comparator,
    target: target,
    targetMode: targetMode,
    baseline: baseline,
    period: period,
    start: start,
    end: end,
    archived: archived ?? this.archived,
    createdAt: createdAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Goal &&
      other.id == id &&
      other.title == title &&
      other.target == target &&
      other.period == period &&
      other.archived == archived &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(id, title, target, period, archived, start);
}

@immutable
class PeriodWindow {
  const PeriodWindow(this.from, this.to);

  final LocalDate from;
  final LocalDate to;

  int get days => from.daysUntil(to) + 1;

  @override
  bool operator ==(Object other) =>
      other is PeriodWindow && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// The period of [goal] that contains [day]. Attendance goals can also be
/// shown by another [period] than their own.
PeriodWindow windowFor(
  Goal goal,
  LocalDate day,
  int weekStart, [
  GoalPeriod? period,
]) => switch (period ?? goal.period) {
  GoalPeriod.daily => PeriodWindow(day, day),
  GoalPeriod.weekly => PeriodWindow(
    day.startOfWeek(weekStart),
    day.startOfWeek(weekStart).addDays(6),
  ),
  GoalPeriod.monthly => PeriodWindow(day.firstOfMonth, day.lastOfMonth),
  GoalPeriod.yearly => PeriodWindow(
    LocalDate(day.year, 1, 1),
    LocalDate(day.year, 12, 31),
  ),
  GoalPeriod.untilDate => PeriodWindow(goal.start, goal.end ?? goal.start),
};

enum GoalStatus {
  notStarted,

  /// A daily goal during its day: shown as what's left, judged at the end.
  inProgress,
  onTrack,
  behind,
  met,
  missed,

  /// An "at most" goal still under its limit.
  within,
  over,
}

@immutable
class GoalProgress {
  const GoalProgress({
    required this.window,
    required this.value,
    required this.target,
    required this.progress,
    required this.status,
    required this.remaining,
    this.sessions,
  });

  final PeriodWindow window;

  /// The measured value, counted from the baseline for latest-value goals.
  final double value;
  final double target;

  /// 0 to 1 and beyond, for the ring.
  final double progress;
  final GoalStatus status;

  /// What is left to reach the target, or left under the limit.
  final double remaining;

  /// Attendance goals: the sessions in the window.
  final SessionCount? sessions;
}

/// Measures the goal's metric between two dates.
typedef Measure = num Function(LocalDate from, LocalDate to);

/// Progress in the period containing [now].
///
/// "At least" goals are on track while progress keeps up with the share of
/// the period already past; "at most" goals while the total stays within
/// that share of the limit, counting today. Daily goals skip pace and show
/// what's left.
GoalProgress evaluateGoal(
  Goal goal, {
  required Measure measure,
  required DateTime now,
  required int weekStart,
}) {
  final today = LocalDate.of(now);
  if (today < goal.start) {
    final window = windowFor(goal, goal.start, weekStart);
    return GoalProgress(
      window: window,
      value: 0,
      target: goal.target,
      progress: 0,
      status: GoalStatus.notStarted,
      remaining: goal.target,
    );
  }
  final ended =
      goal.period == GoalPeriod.untilDate &&
      goal.end != null &&
      goal.end! < today;
  final window = windowFor(goal, ended ? goal.end! : today, weekStart);
  final raw = measure(window.from, window.to).toDouble();
  final (value, goalTarget) = _normalise(goal, raw);
  final progress = goalTarget <= 0 ? 1.0 : value / goalTarget;
  final atLeast = goal.comparator == GoalComparator.atLeast;
  final remaining = math.max(0.0, goalTarget - value);
  // A goal started mid-period is paced from its start day, so it is not
  // behind on day one.
  final paceFrom = LocalDate.max(window.from, goal.start);
  final paceDays = paceFrom.daysUntil(window.to) + 1;

  GoalStatus status;
  if (atLeast) {
    if (progress >= 1) {
      status = GoalStatus.met;
    } else if (ended) {
      status = GoalStatus.missed;
    } else if (goal.period == GoalPeriod.daily) {
      status = GoalStatus.inProgress;
    } else {
      final elapsed = paceFrom.daysUntil(today) / paceDays;
      status = progress + 1e-9 >= elapsed
          ? GoalStatus.onTrack
          : GoalStatus.behind;
    }
  } else {
    if (value > goalTarget) {
      status = GoalStatus.over;
    } else if (ended) {
      status = GoalStatus.met;
    } else if (goal.period == GoalPeriod.daily) {
      status = GoalStatus.within;
    } else {
      final share = (paceFrom.daysUntil(today) + 1) / paceDays;
      status = value <= goalTarget * share + 1e-9
          ? GoalStatus.onTrack
          : GoalStatus.behind;
    }
  }
  return GoalProgress(
    window: window,
    value: value,
    target: goalTarget,
    progress: progress,
    status: status,
    remaining: remaining,
  );
}

/// For latest-value goals, progress runs from the baseline. "Reach" aims at
/// a level; "gain" adds the target to the baseline.
(double, double) _normalise(Goal goal, double raw) {
  if (!goal.isLatest) return (raw, goal.target);
  final base = goal.baseline ?? 0;
  return switch (goal.targetMode) {
    TargetMode.reach => (raw - base, goal.target - base),
    TargetMode.gain => (raw - base, goal.target),
  };
}

@immutable
class PeriodResult {
  const PeriodResult(this.window, this.value, this.met, {this.sessions});

  final PeriodWindow window;
  final double value;
  final bool met;

  /// Attendance goals: the sessions in the period.
  final SessionCount? sessions;
}

/// Finished periods since the goal started, newest last, up to [limit].
List<PeriodResult> pastPeriods(
  Goal goal, {
  required Measure measure,
  required DateTime now,
  required int weekStart,
  int limit = 8,
}) {
  if (goal.period == GoalPeriod.untilDate || goal.isLatest) return const [];
  final today = LocalDate.of(now);
  final results = <PeriodResult>[];
  var window = windowFor(goal, today, weekStart);
  while (results.length < limit) {
    window = windowFor(goal, window.from.addDays(-1), weekStart);
    if (window.to < goal.start) break;
    final value = measure(window.from, window.to).toDouble();
    final met = goal.comparator == GoalComparator.atLeast
        ? value >= goal.target
        : value <= goal.target;
    results.add(PeriodResult(window, value, met));
  }
  return results.reversed.toList();
}

/// Periods met in a row, counting the current one only once it is met.
int goalStreak(List<PeriodResult> past, GoalProgress current, Goal goal) {
  var streak = 0;
  for (final r in past.reversed) {
    if (!r.met) break;
    streak++;
  }
  final atLeastMet =
      goal.comparator == GoalComparator.atLeast &&
      current.status == GoalStatus.met;
  if (atLeastMet) {
    streak++;
  }
  return streak;
}

/// How many of [scheduled] sessions reach [aim], a share such as 0.8,
/// rounded up.
int sessionsForAim(double aim, int scheduled) =>
    math.max(0, (aim * scheduled - 1e-9).ceil());

/// The most sessions any period of [goal] holds, from the [days] they fall on:
/// what an aim is set out of. Daily, that is 7 a week, 31 a month and 366 a
/// year, whichever period it is now.
int mostSessionsInPeriod(Goal goal, Iterable<LocalDate> days, int weekStart) {
  final counts = <LocalDate, int>{};
  for (final day in days) {
    final from = windowFor(goal, day, weekStart).from;
    counts[from] = (counts[from] ?? 0) + 1;
  }
  return counts.values.fold(0, math.max);
}

/// How far [sessions] have come toward an [aim], where 1 is reaching it and
/// going past it counts. Null when the period has no session.
double? aimProgress(SessionCount sessions, double aim) {
  final aimed = sessionsForAim(aim, sessions.whole);
  return aimed == 0 ? null : sessions.attended / aimed;
}

/// Sessions of everything an attendance goal follows, between two dates.
typedef SessionsBetween = SessionCount Function(LocalDate from, LocalDate to);

/// How [sessions] stand against an attendance [aim], a share such as 0.8.
///
/// Met once the aim is reached. Until then on track while no more sessions
/// are missed than it has room for. Those from before the task started were
/// never missed, so starting partway through a period is not falling behind.
GoalStatus attendanceStatus(SessionCount sessions, double aim) {
  final aimed = sessionsForAim(aim, sessions.whole);
  if (aimed > 0 && sessions.attended >= aimed) return GoalStatus.met;
  return sessions.missed > sessions.whole - aimed
      ? GoalStatus.behind
      : GoalStatus.onTrack;
}

/// Attendance in the period containing [now]: the goal's own, or [period].
/// The value is the sessions attended and the target those the aim asks for,
/// out of every session in the period; the ring shows how far along that is.
GoalProgress evaluateAttendance(
  Goal goal, {
  required SessionsBetween sessions,
  required DateTime now,
  required int weekStart,
  GoalPeriod? period,
}) {
  final today = LocalDate.of(now);
  final window = windowFor(goal, today, weekStart, period);
  final count = sessions(window.from, window.to);
  final aimed = sessionsForAim(goal.aim, count.whole);
  return GoalProgress(
    window: window,
    value: count.attended.toDouble(),
    target: aimed.toDouble(),
    progress: aimProgress(count, goal.aim) ?? 0,
    status: today < goal.start
        ? GoalStatus.notStarted
        : attendanceStatus(count, goal.aim),
    remaining: math.max(0, aimed - count.attended).toDouble(),
    sessions: count,
  );
}

/// Finished periods of an attendance goal, newest last, up to [limit]. A
/// period is met when enough of its sessions were attended to reach the aim,
/// out of the whole period; one with none, such as a week of skips, is met
/// too.
List<PeriodResult> pastAttendance(
  Goal goal, {
  required SessionsBetween sessions,
  required DateTime now,
  required int weekStart,
  GoalPeriod? period,
  int limit = 8,
}) {
  final results = <PeriodResult>[];
  var window = windowFor(goal, LocalDate.of(now), weekStart, period);
  while (results.length < limit) {
    window = windowFor(goal, window.from.addDays(-1), weekStart, period);
    if (window.to < goal.start) break;
    final count = sessions(window.from, window.to);
    results.add(
      PeriodResult(
        window,
        count.attended.toDouble(),
        (aimProgress(count, goal.aim) ?? 1) >= 1,
        sessions: count,
      ),
    );
  }
  return results.reversed.toList();
}
