import 'package:flutter_test/flutter_test.dart';
import 'package:selfwright/core/modules/app_module.dart';
import 'package:selfwright/core/recurrence/repeat_rule.dart';
import 'package:selfwright/modules/planner/domain/attendance.dart';
import 'package:selfwright/modules/planner/domain/event.dart';
import 'package:selfwright/modules/planner/domain/occurrence.dart';
import 'package:selfwright/modules/planner/domain/snapshot.dart';

import 'fixtures.dart';

void main() {
  // Friday 16 October 2026.
  final today = d(2026, 10, 16);
  final run = ev(
    'Run',
    id: 'run',
    date: d(2026, 10, 12),
    at: hm(7),
    repeat: RepeatRule.daily(),
  );

  test('done is attended, skipped is left out, and only past days miss', () {
    final swim = ev(
      'Swim',
      id: 'swim',
      date: d(2026, 10, 12),
      at: hm(18),
      repeat: RepeatRule.daily(),
    );
    final snapshot = PlannerSnapshot(
      events: [run, swim],
      completions: [
        done(run, d(2026, 10, 12)),
        done(run, d(2026, 10, 13)),
        done(run, d(2026, 10, 14), status: CompletionStatus.skipped),
        done(swim, d(2026, 10, 15)),
      ],
    );
    // 12 to 31 October: 20 runs. The 15th was missed; today's is still to
    // come. Swims are another series.
    expect(
      seriesSessions(snapshot, 'run', d(2026, 10, 1), d(2026, 10, 31), today),
      const SessionCount(attended: 2, missed: 1, upcoming: 16),
    );
  });

  test('a session checked off early counts as attended', () {
    final snapshot = PlannerSnapshot(
      events: [run],
      completions: [done(run, d(2026, 10, 17))],
    );
    final week = seriesSessions(
      snapshot,
      'run',
      d(2026, 10, 12),
      d(2026, 10, 18),
      today,
    );
    expect(week, const SessionCount(attended: 1, missed: 4, upcoming: 2));
    expect(week.rate, 0.2);
  });

  test('sessions that are never checked off are left out', () {
    final lunch = ev(
      'Lunch',
      id: 'lunch',
      date: d(2026, 10, 12),
      at: hm(13),
      repeat: RepeatRule.daily(),
      intent: EventIntent.attend,
    );
    final snapshot = PlannerSnapshot(events: [lunch]);
    expect(
      seriesSessions(
        snapshot,
        'lunch',
        d(2026, 10, 1),
        d(2026, 10, 31),
        today,
      ),
      SessionCount.none,
    );
  });

  test('a series is named by its newest part and starts with its first', () {
    final longer = ev(
      'Long run',
      seriesId: 'run',
      date: d(2026, 10, 20),
      at: hm(7),
      repeat: RepeatRule.daily(),
    );
    final snapshot = PlannerSnapshot(events: [run, longer]);
    expect(latestInSeries(snapshot, 'run')?.title, 'Long run');
    expect(seriesStart(snapshot, 'run'), d(2026, 10, 12));
    expect(latestInSeries(snapshot, 'gone'), isNull);
    expect(
      seriesSessions(snapshot, 'gone', d(2026, 10, 1), d(2026, 10, 31), today),
      SessionCount.none,
    );
  });
}
