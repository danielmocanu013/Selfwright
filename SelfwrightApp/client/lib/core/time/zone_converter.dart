import 'local_date.dart';

/// Converts a wall-clock time in an IANA zone to this phone's local date
/// and minute. Used for fixed-time events.
typedef ZoneConverter = ({LocalDate date, int minute}) Function(
  LocalDate date,
  int minute,
  String zone,
);
