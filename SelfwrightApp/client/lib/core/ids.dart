import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Namespace for ids derived from other ids, so two phones that check off
/// the same occurrence write the same record instead of two duplicates.
const _derivedNamespace = '6f1d2c7a-3b8e-5f40-9a1c-2e7d4b6a8c10';

/// A new time-sortable record id.
String newId() => _uuid.v7();

/// The id of the completion or exception for one occurrence of an event.
/// One-time events use a null [occurrenceDate].
String occurrenceRecordId(
  String kind,
  String eventId,
  String? occurrenceDate,
) => _uuid.v5(_derivedNamespace, '$kind|$eventId|${occurrenceDate ?? ''}');
