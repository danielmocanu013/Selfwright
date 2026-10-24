import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../../core/time/local_date.dart';
import 'event.dart';
import 'occurrence.dart';
import 'snapshot.dart';

const minutesPerDay = 24 * 60;

/// A block on one day's timeline. Overnight events appear on both days; the
/// occurrence itself belongs to its start day.
@immutable
class TimelineEntry {
  const TimelineEntry(
    this.occurrence, {
    required this.startMinute,
    required this.endMinute,
    this.fromPreviousDay = false,
    this.intoNextDay = false,
  });

  final Occurrence occurrence;
  final int startMinute;
  final int endMinute;
  final bool fromPreviousDay;
  final bool intoNextDay;
}

List<TimelineEntry> timelineFor(
  PlannerSnapshot snapshot,
  LocalDate day, {
  bool includeRoutines = true,
}) {
  final entries = <TimelineEntry>[];
  for (final o in snapshot.between(day.addDays(-1), day)) {
    if (!o.isTimed) continue;
    if (!includeRoutines && o.kind == EventKind.routine) continue;
    final start = o.startMinute!;
    final end = start + o.durationMin;
    if (o.date == day) {
      entries.add(
        TimelineEntry(
          o,
          startMinute: start,
          endMinute: math.min(end, minutesPerDay),
          intoNextDay: end > minutesPerDay,
        ),
      );
    } else if (end > minutesPerDay) {
      entries.add(
        TimelineEntry(
          o,
          startMinute: 0,
          endMinute: math.min(end - minutesPerDay, minutesPerDay),
          fromPreviousDay: true,
        ),
      );
    }
  }
  entries.sort((a, b) {
    final byStart = a.startMinute.compareTo(b.startMinute);
    if (byStart != 0) return byStart;
    return b.endMinute.compareTo(a.endMinute);
  });
  return entries;
}

/// A timeline block with its column among overlapping blocks.
@immutable
class PlacedEntry {
  const PlacedEntry(this.entry, {required this.lane, required this.lanes});

  final TimelineEntry entry;
  final int lane;
  final int lanes;
}

/// Puts overlapping blocks side by side. Short blocks count as at least
/// [minVisibleMinutes] long, so their labels never overlap.
List<PlacedEntry> layoutLanes(
  List<TimelineEntry> entries, {
  int minVisibleMinutes = 30,
}) {
  final sorted = [...entries]
    ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
  final placed = <PlacedEntry>[];
  var cluster = <(TimelineEntry, int)>[];
  var laneEnds = <int>[];
  var clusterEnd = -1;

  void flush() {
    for (final (entry, lane) in cluster) {
      placed.add(PlacedEntry(entry, lane: lane, lanes: laneEnds.length));
    }
    cluster = [];
    laneEnds = [];
  }

  for (final entry in sorted) {
    final start = entry.startMinute;
    final end = math.max(entry.endMinute, start + minVisibleMinutes);
    if (start >= clusterEnd) flush();
    var lane = laneEnds.indexWhere((laneEnd) => laneEnd <= start);
    if (lane < 0) {
      lane = laneEnds.length;
      laneEnds.add(end);
    } else {
      laneEnds[lane] = end;
    }
    cluster.add((entry, lane));
    clusterEnd = math.max(clusterEnd, end);
  }
  flush();
  return placed;
}
