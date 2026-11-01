import 'package:drift/drift.dart';

/// Columns every synced record carries. `updatedAt` is a hybrid logical
/// clock stamp; a deleted row stays behind as a tombstone so the deletion
/// can sync.
mixin SyncedRecord on Table {
  TextColumn get id => text()();
  TextColumn get updatedAt => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Planner events. One table backs both Routines and Plans; the kind is
/// derived from the other fields and stored for queries and exports.
@DataClassName('EventRow')
class Events extends Table with SyncedRecord {
  TextColumn get seriesId => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get kind => text()();
  BoolColumn get kindSetByUser =>
      boolean().withDefault(const Constant(false))();
  TextColumn get intent => text().withDefault(const Constant('accomplish'))();
  BoolColumn get checkable => boolean()();
  BoolColumn get checkableSetByUser =>
      boolean().withDefault(const Constant(false))();

  /// `yyyy-MM-dd`; empty means "as soon as I can".
  TextColumn get date => text().nullable()();

  /// `yyyy-MM-dd`: the last day for an "as soon as I can" item.
  TextColumn get deadline => text().nullable()();

  /// Minutes after local midnight; empty means "any time that day".
  IntColumn get startMinute => integer().nullable()();
  IntColumn get durationMin => integer().nullable()();
  TextColumn get recurrence => text().nullable()();
  TextColumn get repeatMode => text().withDefault(const Constant('calendar'))();
  IntColumn get repeatAfterDoneDays => integer().nullable()();
  TextColumn get importance => text().withDefault(const Constant('normal'))();

  /// JSON list of reminder codes, such as `["10","morning"]`.
  TextColumn get reminders => text().withDefault(const Constant('[]'))();
  TextColumn get timeMode => text().withDefault(const Constant('floating'))();
  TextColumn get timeZone => text().nullable()();

  /// JSON list of tags.
  TextColumn get tags => text().withDefault(const Constant('[]'))();
  TextColumn get sortOrder => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Changes to a single occurrence of a repeating event.
@DataClassName('ExceptionRow')
class EventExceptions extends Table with SyncedRecord {
  TextColumn get eventId => text()();
  TextColumn get occurrenceDate => text()();

  /// `cancelled`, `moved` or `edited`.
  TextColumn get action => text()();

  /// JSON object of the fields that differ from the series.
  TextColumn get overrides => text().withDefault(const Constant('{}'))();
}

/// One check-off per occurrence. Its own record, so checking a task on one
/// phone never conflicts with editing it on another.
@DataClassName('CompletionRow')
class EventCompletions extends Table with SyncedRecord {
  TextColumn get eventId => text()();
  TextColumn get seriesId => text()();

  /// The occurrence's own date for repeating events; empty for one-time.
  TextColumn get occurrenceDate => text().withDefault(const Constant(''))();

  /// `done` or `skipped`.
  TextColumn get status => text()();
  DateTimeColumn get completedAt => dateTime()();
}

@DataClassName('GoalRow')
class Goals extends Table with SyncedRecord {
  TextColumn get title => text()();
  TextColumn get module => text()();
  TextColumn get measure => text()();

  /// JSON object, such as `{"seriesId": "..."}` or `{"tag": "health"}`.
  TextColumn get filter => text().withDefault(const Constant('{}'))();
  TextColumn get aggregation => text()();
  TextColumn get comparator => text()();
  RealColumn get target => real()();
  TextColumn get targetMode => text().withDefault(const Constant('reach'))();
  RealColumn get baseline => real().nullable()();
  TextColumn get period => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

/// Preferences that belong to the person and sync with their data.
/// Settings for one phone live in the device store instead.
@DataClassName('SettingRow')
class ProfileSettings extends Table with SyncedRecord {
  /// JSON-encoded value.
  TextColumn get value => text()();
}

/// Records written since the last sync, waiting to be pushed.
@DataClassName('OutboxRow')
class Outbox extends Table {
  TextColumn get entity => text()();
  TextColumn get recordId => text()();
  TextColumn get clock => text()();

  @override
  Set<Column<Object>> get primaryKey => {entity, recordId};
}

/// Local bookkeeping that never syncs: the clock, this database's node id,
/// snoozed reminders.
@DataClassName('MetaRow')
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
