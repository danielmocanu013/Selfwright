import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/modules/app_module.dart';
import '../../../core/time/local_date.dart';
import '../domain/goal.dart';

T _byName<T extends Enum>(List<T> values, String name, T fallback) =>
    values.where((v) => v.name == name).firstOrNull ?? fallback;

Goal goalFromRow(GoalRow r) => Goal(
  id: r.id,
  title: r.title,
  module: r.module,
  measure: r.measure,
  filter: (jsonDecode(r.filter) as Map).cast<String, Object?>(),
  aggregation: _byName(Aggregation.values, r.aggregation, Aggregation.count),
  comparator: _byName(
    GoalComparator.values,
    r.comparator,
    GoalComparator.atLeast,
  ),
  target: r.target,
  targetMode: _byName(TargetMode.values, r.targetMode, TargetMode.reach),
  baseline: r.baseline,
  period: _byName(GoalPeriod.values, r.period, GoalPeriod.weekly),
  start: LocalDate.parse(r.startDate),
  end: LocalDate.tryParse(r.endDate),
  archived: r.archived,
  createdAt: r.createdAt,
);

class GoalRepository {
  GoalRepository(this.db);

  final AppDatabase db;

  Stream<List<Goal>> watch() =>
      (db.select(db.goals)
            ..where((t) => t.deleted.equals(false))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch()
          .map((rows) => rows.map(goalFromRow).toList());

  Future<void> save(Goal goal) => db.transaction(() async {
    final clock = await db.stamp(Entities.goals, goal.id);
    await db
        .into(db.goals)
        .insertOnConflictUpdate(
          GoalsCompanion.insert(
            id: goal.id,
            updatedAt: clock,
            deleted: const Value(false),
            deletedAt: const Value(null),
            title: goal.title.trim(),
            module: goal.module,
            measure: goal.measure,
            filter: Value(jsonEncode(goal.filter)),
            aggregation: goal.aggregation.name,
            comparator: goal.comparator.name,
            target: goal.target,
            targetMode: Value(goal.targetMode.name),
            baseline: Value(goal.baseline),
            period: goal.period.name,
            startDate: goal.start.toIso(),
            endDate: Value(goal.end?.toIso()),
            archived: Value(goal.archived),
            createdAt: goal.createdAt.toUtc(),
          ),
        );
  });

  Future<void> delete(String id) =>
      db.transaction(() => db.tombstone(Entities.goals, id));
}
