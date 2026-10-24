/// Fractional sort keys for drag-to-reorder.
///
/// A key between two neighbours never requires renumbering the others, so
/// reordering one item is one synced write. Keys sort as plain strings
/// because the digit alphabet is in ASCII order.
library;

const _digits =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

/// Returns a key strictly between [before] and [after]. A null [before]
/// means "before everything", and a null [after] means "after everything".
String keyBetween(String? before, String? after) {
  final a = before ?? '';
  if (a.isNotEmpty) _check(a);
  if (after != null) {
    _check(after);
    if (a.compareTo(after) >= 0) {
      throw ArgumentError('$before must sort before $after');
    }
  }
  return _midpoint(a, after);
}

/// Returns [count] increasing keys, all after [before].
List<String> keysAfter(String? before, int count) {
  final keys = <String>[];
  var previous = before;
  for (var i = 0; i < count; i++) {
    previous = keyBetween(previous, null);
    keys.add(previous);
  }
  return keys;
}

bool isValidKey(String key) {
  if (key.isEmpty || key.endsWith(_digits[0])) return false;
  return key.split('').every(_digits.contains);
}

void _check(String key) {
  if (!isValidKey(key)) throw ArgumentError.value(key, 'key', 'Invalid key');
}

String _midpoint(String a, String? b) {
  final zero = _digits[0];
  if (b != null) {
    var n = 0;
    while (n < b.length && (n < a.length ? a[n] : zero) == b[n]) {
      n++;
    }
    if (n > 0) {
      return b.substring(0, n) +
          _midpoint(a.length > n ? a.substring(n) : '', b.substring(n));
    }
  }
  final digitA = a.isEmpty ? 0 : _digits.indexOf(a[0]);
  final digitB = b == null ? _digits.length : _digits.indexOf(b[0]);
  if (digitB - digitA > 1) {
    return _digits[((digitA + digitB) / 2).round()];
  }
  if (b != null && b.length > 1) return b.substring(0, 1);
  return _digits[digitA] + _midpoint(a.isEmpty ? '' : a.substring(1), null);
}
