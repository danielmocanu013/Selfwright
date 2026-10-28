import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/context.dart';
import '../../app/providers.dart';
import '../../core/modules/app_module.dart';
import '../../l10n/app_localizations.dart';
import 'domain/attendance.dart';
import 'domain/occurrence.dart';
import 'planner_providers.dart';
import 'ui/planner_page.dart';

class PlannerModule implements AppModule {
  const PlannerModule();

  static const moduleId = 'planner';
  static const completionsMeasure = 'completions';

  @override
  String get id => moduleId;

  @override
  String label(AppLocalizations l10n) => l10n.modulePlanner;

  @override
  IconData get icon => Icons.calendar_today_outlined;

  @override
  IconData get selectedIcon => Icons.calendar_today;

  @override
  bool get requiresEmpowered => false;

  @override
  bool get alwaysEnabled => true;

  @override
  StatefulShellBranch branch() => StatefulShellBranch(
    routes: [GoRoute(path: '/planner', builder: (_, _) => const PlannerPage())],
  );

  @override
  Widget title(BuildContext context) => const _PlannerTitle();

  @override
  Widget? addButton(BuildContext context) => const AddPlanButton();

  @override
  List<MetricDefinition> metrics() => [
    MetricDefinition(
      moduleId: moduleId,
      measure: completionsMeasure,
      label: (l) => l.goalMeasureCompletions,
      aggregations: const {Aggregation.count, Aggregation.attendance},
      evaluate: countCompletions,
      sessions: countSessions,
      describe: describeSeries,
    ),
  ];

  /// Sessions of the series in the `seriesId` filter between the query's
  /// dates. Tags and "everything" have no schedule to attend.
  static SessionCount countSessions(Ref ref, MetricQuery query) {
    final seriesId = query.filter['seriesId'] as String?;
    if (seriesId == null) return SessionCount.none;
    return seriesSessions(
      ref.watch(plannerSnapshotProvider),
      seriesId,
      query.from,
      query.to,
      ref.watch(todayProvider),
    );
  }

  /// The title of the series in the `seriesId` filter, or null once it is
  /// deleted.
  static String? describeSeries(Ref ref, Map<String, Object?> filter) {
    final seriesId = filter['seriesId'] as String?;
    if (seriesId == null) return null;
    return latestInSeries(ref.watch(plannerSnapshotProvider), seriesId)?.title;
  }

  /// Check-offs between the query's dates. A repeating occurrence counts on
  /// its own day; a one-time item on the day it was checked off. Filters:
  /// `seriesId` or `tag`; none means everything.
  static num countCompletions(Ref ref, MetricQuery query) {
    final snapshot = ref.watch(plannerSnapshotProvider);
    final seriesId = query.filter['seriesId'] as String?;
    final tag = query.filter['tag'] as String?;
    var count = 0;
    for (final c in snapshot.allCompletions) {
      if (c.status != CompletionStatus.done) continue;
      final day = c.occurrenceDate ?? c.completedOn;
      if (!day.isWithin(query.from, query.to)) continue;
      if (seriesId != null && c.seriesId != seriesId) continue;
      final event = snapshot.eventById(c.eventId);
      if (event == null) continue;
      if (tag != null && !event.fields.tags.contains(tag)) continue;
      count++;
    }
    return count;
  }

  /// Definitions only; the assistant arrives with Empowered.
  @override
  List<AssistantTool> tools() => const [
    AssistantTool(
      name: 'list_events',
      description: 'List occurrences between two dates.',
      parameters: {
        'type': 'object',
        'properties': {
          'from': {'type': 'string', 'format': 'date'},
          'to': {'type': 'string', 'format': 'date'},
        },
        'required': ['from', 'to'],
      },
    ),
    AssistantTool(
      name: 'create_event',
      description: 'Create a plan or routine.',
      parameters: {
        'type': 'object',
        'properties': {
          'title': {'type': 'string'},
          'date': {'type': 'string', 'format': 'date'},
          'startTime': {'type': 'string'},
          'repeat': {'type': 'string', 'description': 'RRULE'},
        },
        'required': ['title'],
      },
      writes: true,
    ),
  ];

  @override
  List<PlannerFeed> plannerFeeds() => const [];
}

class _PlannerTitle extends ConsumerWidget {
  const _PlannerTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(plannerViewProvider.select((v) => v.selected));
    final today = ref.watch(todayProvider);
    final f = ref.watch(formatsProvider);
    return Text(
      selected == today ? context.l10n.modulePlanner : f.longDate(selected),
    );
  }
}
