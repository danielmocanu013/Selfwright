import 'dart:math' as math;

import 'package:meta/meta.dart';

/// A hybrid logical clock stamp: wall-clock milliseconds, a counter for
/// events within the same millisecond, and the id of the device that made it.
///
/// Encoded stamps sort as plain strings, so "newer clock wins" is a string
/// comparison in SQL and in Dart.
@immutable
class Hlc implements Comparable<Hlc> {
  const Hlc(this.millis, this.counter, this.node)
    : assert(millis >= 0),
      assert(counter >= 0 && counter <= maxCounter);

  factory Hlc.zero(String node) => Hlc(0, 0, node);

  /// Parses `MMMMMMMMMMMMMMM-CCCC-node`.
  factory Hlc.parse(String text) {
    final parts = text.split('-');
    if (parts.length < 3) throw FormatException('Not a clock stamp', text);
    return Hlc(
      int.parse(parts[0]),
      int.parse(parts[1], radix: 36),
      parts.sublist(2).join('-'),
    );
  }

  static const maxCounter = 36 * 36 * 36 * 36 - 1;

  /// Rejects remote clocks this far ahead of the local wall clock.
  static const maxDrift = Duration(minutes: 5);

  final int millis;
  final int counter;
  final String node;

  /// The stamp for a local write that happens at [nowMillis].
  Hlc tick(int nowMillis) {
    if (nowMillis > millis) return Hlc(nowMillis, 0, node);
    return _bump(millis, counter + 1);
  }

  /// The local clock after seeing [remote], so later local writes sort
  /// after it.
  Hlc receive(Hlc remote, int nowMillis) {
    if (remote.millis - nowMillis > maxDrift.inMilliseconds) {
      throw StateError('Remote clock is too far in the future.');
    }
    final top = math.max(math.max(millis, remote.millis), nowMillis);
    if (top == millis && top == remote.millis) {
      return _bump(top, math.max(counter, remote.counter) + 1);
    }
    if (top == millis) return _bump(top, counter + 1);
    if (top == remote.millis) return _bump(top, remote.counter + 1);
    return Hlc(top, 0, node);
  }

  Hlc _bump(int at, int count) =>
      count > maxCounter ? Hlc(at + 1, 0, node) : Hlc(at, count, node);

  String encode() =>
      '${millis.toString().padLeft(15, '0')}-'
      '${counter.toRadixString(36).padLeft(4, '0')}-$node';

  @override
  int compareTo(Hlc other) {
    final byMillis = millis.compareTo(other.millis);
    if (byMillis != 0) return byMillis;
    final byCounter = counter.compareTo(other.counter);
    if (byCounter != 0) return byCounter;
    return node.compareTo(other.node);
  }

  bool operator <(Hlc other) => compareTo(other) < 0;
  bool operator >(Hlc other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is Hlc &&
      other.millis == millis &&
      other.counter == counter &&
      other.node == node;

  @override
  int get hashCode => Object.hash(millis, counter, node);

  @override
  String toString() => encode();
}
