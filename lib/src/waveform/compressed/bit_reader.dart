import 'dart:math' as math;
import 'dart:typed_data';

/// Reads big-endian bit fields. Bits past the end of the data read as zero.
class BitReader {
  /// Creates a reader positioned at byte [start] of [data].
  BitReader(this.data, [int start = 0]) : position = start * 8;

  /// Bytes being read.
  final Uint8List data;

  /// Current position in bits.
  int position;

  /// Returns the next [count] bits (at most 24) without consuming them.
  @pragma('vm:prefer-inline')
  int peek(int count) {
    final data = this.data;
    final i = position >> 3;
    final int word;
    if (i + 3 < data.length) {
      word = data[i] << 24 | data[i + 1] << 16 | data[i + 2] << 8 | data[i + 3];
    } else {
      word = _byte(i) << 24 |
          _byte(i + 1) << 16 |
          _byte(i + 2) << 8 |
          _byte(i + 3);
    }
    return (word >> (32 - count - (position & 7))) & ((1 << count) - 1);
  }

  int _byte(int i) => i < data.length ? data[i] : 0;

  /// Reads the next [count] bits (at most 24).
  @pragma('vm:prefer-inline')
  int read(int count) {
    final value = peek(count);
    position += count;
    return value;
  }

  /// Reads a single flag.
  bool readBool() => read(1) == 1;
}

/// Decoder for one of the complete prefix codes in `mpeg_tables.dart`.
class PrefixCode {
  /// Unpacks a code stored as described in `mpeg_tables.dart`.
  factory PrefixCode.unpack(String packed) {
    final count = packed.length >> 1;
    final entries = Uint16List(count);
    final starts = Uint32List(count);
    final lookup = Uint16List(1 << _lookupBits);
    var next = 0;
    for (var i = 0; i < count; i++) {
      final value = _digit(packed, 2 * i) * 86 + _digit(packed, 2 * i + 1);
      final length = value ~/ 289;
      final entry = (value % 289) << 5 | length;
      entries[i] = entry;
      starts[i] = next;
      if (length <= _lookupBits) {
        final first = next >> (_maxBits - _lookupBits);
        lookup.fillRange(
          first,
          first + (1 << (_lookupBits - length)),
          entry,
        );
      }
      next += 1 << (_maxBits - length);
    }
    assert(next == 1 << _maxBits, 'The code must be complete');
    return PrefixCode._(entries, starts, lookup);
  }

  PrefixCode._(this._entries, this._starts, this._lookup);

  /// Longest code word in any table.
  static const int _maxBits = 19;
  static const int _lookupBits = 9;

  // Entries are `symbol << 5 | length`, in code order.
  final Uint16List _entries;
  final Uint32List _starts;
  final Uint16List _lookup;

  static int _digit(String packed, int i) {
    final c = packed.codeUnitAt(i);
    return c < 92 ? c - 40 : c - 41;
  }

  /// Number of symbols in this code.
  int get length => _entries.length;

  /// Reads the next symbol from [bits].
  @pragma('vm:prefer-inline')
  int read(BitReader bits) {
    final word = bits.peek(_maxBits);
    var entry = _lookup[word >> (_maxBits - _lookupBits)];
    if (entry == 0) entry = _search(word);
    bits.position += entry & 31;
    return entry >> 5;
  }

  int _search(int word) {
    var low = 0;
    var high = _starts.length - 1;
    while (low < high) {
      final middle = (low + high + 1) >> 1;
      if (_starts[middle] <= word) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return _entries[low];
  }
}

/// Energy of a quantized value `v` before scaling: `(v^(4/3))^2`.
@pragma('vm:prefer-inline')
double valueEnergy(int value) =>
    value < 256 ? _energies[value] : math.pow(value, 8 / 3).toDouble();

final Float64List _energies = Float64List.fromList(
  [for (var v = 0; v < 256; v++) math.pow(v, 8 / 3).toDouble()],
);

/// `2^(quarterSteps / 2)`: the energy of a gain given in quarter powers of two,
/// the unit used by MP3 and AAC.
double gainEnergy(int quarterSteps) => math.pow(2, quarterSteps / 2).toDouble();
