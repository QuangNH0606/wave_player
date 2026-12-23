import 'dart:math' as math;
import 'dart:typed_data';

import 'bit_reader.dart';
import 'energy_source.dart';
import 'mpeg_tables.dart';

/// Measures the loudness of AAC-LC audio over time, including the AAC-LC core
/// of HE-AAC.
///
/// Like the MP3 reader, it adds up the energy of the quantized spectrum and
/// leaves out the synthesis of samples.
class AacEnergyReader implements EnergySource {
  /// Creates a reader for frames of [data] at [offsets], coded with the
  /// sampling frequency index [rateIndex].
  AacEnergyReader(
    this._data,
    this._offsets,
    this._sizes,
    int rateIndex, {
    this.firstBlock = 0,
    double? endBlock,
  })  : endBlock = endBlock ?? _offsets.length.toDouble(),
        _longEdges = aacLongBands[aacLongBandsByRate[rateIndex]],
        _shortEdges = aacShortBands[aacShortBandsByRate[rateIndex]];

  /// Finds the ADTS frames in [data], starting at [start]. Returns `null` if it
  /// does not look like an ADTS stream.
  static AacEnergyReader? openAdts(Uint8List data, [int start = 0]) {
    final offsets = <int>[];
    final sizes = <int>[];
    int? format;
    var offset = start;
    var skipped = 0;
    while (offset + 7 <= data.length) {
      final header = _parseAdtsHeader(data, offset);
      final next = header == null ? 0 : offset + header.size;
      final isFrame = header != null &&
          (format == null || header.format == format) &&
          (skipped == 0 && offsets.isNotEmpty ||
              next == data.length ||
              _parseAdtsHeader(data, next)?.format == header.format);
      if (!isFrame) {
        offset++;
        skipped++;
        if (offsets.isEmpty && skipped > _maxLeadingGarbage) return null;
        continue;
      }
      skipped = 0;
      format = header.format;
      offsets.add(offset + header.headerSize);
      sizes.add(header.size - header.headerSize);
      offset = next;
    }
    if (format == null) return null;
    final rateIndex = format & 15;
    final isLowComplexity = format >> 4 == 1;
    if (!isLowComplexity || rateIndex >= aacLongBandsByRate.length) return null;
    return AacEnergyReader(data, offsets, sizes, rateIndex);
  }

  static const int _maxLeadingGarbage = 64 * 1024;

  static ({int size, int headerSize, int format})? _parseAdtsHeader(
    Uint8List data,
    int offset,
  ) {
    if (offset + 7 > data.length ||
        data[offset] != 0xFF ||
        data[offset + 1] & 0xF6 != 0xF0) {
      return null;
    }
    final headerSize = data[offset + 1] & 1 == 0 ? 9 : 7;
    final size = (data[offset + 3] & 3) << 11 |
        data[offset + 4] << 3 |
        data[offset + 5] >> 5;
    if (size <= headerSize) return null;
    final b2 = data[offset + 2];
    return (
      size: size,
      headerSize: headerSize,
      format: b2 >> 6 << 4 | b2 >> 2 & 15,
    );
  }

  final Uint8List _data;
  final List<int> _offsets;
  final List<int> _sizes;
  final List<int> _longEdges;
  final List<int> _shortEdges;

  @override
  final double firstBlock;

  @override
  final double endBlock;

  @override
  int get frameCount => _offsets.length;

  @override
  int get blocksPerFrame => 1;

  @override
  List<double>? energiesOf(int frame) {
    final start = _offsets[frame];
    final end = start + _sizes[frame];
    if (end > _data.length) return null;
    final bits = BitReader(_data, start);
    final limit = end * 8;
    var energy = 0.0;
    var channels = 0;
    while (bits.position + 3 <= limit) {
      switch (bits.read(3)) {
        case 0 || 3: // Single channel, low frequency channel.
          bits.position += 4;
          final channel = _Channel();
          if (!channel.read(bits, limit, this, null)) return null;
          energy += channel.total;
          channels++;
        case 1:
          bits.position += 4;
          final pair = _readPair(bits, limit);
          if (pair == null) return null;
          energy += pair;
          channels += 2;
        case 4: // Data.
          bits.position += 4;
          final isAligned = bits.readBool();
          var count = bits.read(8);
          if (count == 255) count += bits.read(8);
          if (isAligned) bits.position = (bits.position + 7) & ~7;
          bits.position += 8 * count;
        case 6: // Fill, which also carries the high band of HE-AAC.
          var count = bits.read(4);
          if (count == 15) count += bits.read(8) - 1;
          bits.position += 8 * count;
        case 7:
          return channels == 0 ? null : [energy / channels * _scale];
        default: // Coupling and program configuration are not supported.
          return channels == 0 ? null : [energy / channels * _scale];
      }
    }
    return null; // The end marker is missing.
  }

  /// Turns spectral energy into energy per sample at a full scale of one.
  static const double _scale = 5.5e-16;

  double? _readPair(BitReader bits, int limit) {
    _Window? window;
    var midSideMode = 0;
    Uint8List? midSide;
    if (bits.readBool()) {
      window = _Window.read(bits);
      if (window == null) return null;
      midSideMode = bits.read(2);
      if (midSideMode == 1) {
        midSide = Uint8List(window.groups.length * window.bands);
        for (var i = 0; i < midSide.length; i++) {
          midSide[i] = bits.read(1);
        }
      }
    }
    final left = _Channel();
    final right = _Channel();
    if (!left.read(bits, limit, this, window) ||
        !right.read(bits, limit, this, window)) {
      return null;
    }
    if (window == null) return left.total + right.total;

    var total = 0.0;
    for (var i = 0; i < left.energies.length; i++) {
      final l = left.energies[i];
      final r = right.energies[i];
      final codebook = right.codebooks[i];
      if (codebook == 14 || codebook == 15) {
        // The right channel is a scaled copy of the left one.
        total += l * (1 + gainEnergy(-right.scaleFactors[i]));
      } else if ((midSideMode == 2 || midSide?[i] == 1) && codebook != 13) {
        total += 2 * (l + r); // Left and right are the sum and difference.
      } else {
        total += l + r;
      }
    }
    return total;
  }

  static final List<_SpectralCode> _spectralCodes = [
    for (var book = 1; book <= 11; book++) _SpectralCode(book),
  ];
  static final PrefixCode _scaleFactorCode =
      PrefixCode.unpack(aacScaleFactorCode);
}

/// Window layout of a frame.
class _Window {
  _Window._(this.isShort, this.bands, this.groups);

  static _Window? read(BitReader bits) {
    bits.position++;
    final isShort = bits.read(2) == 2;
    bits.position++;
    if (!isShort) {
      final bands = bits.read(6);
      // Prediction is not part of AAC-LC.
      return bits.readBool() ? null : _Window._(false, bands, const [1]);
    }
    final bands = bits.read(4);
    final grouping = bits.read(7);
    final groups = [1];
    for (var bit = 6; bit >= 0; bit--) {
      grouping >> bit & 1 == 1 ? groups.last++ : groups.add(1);
    }
    return _Window._(true, bands, groups);
  }

  final bool isShort;

  /// Number of bands with data.
  final int bands;

  /// Number of consecutive short windows that share scale factors.
  final List<int> groups;
}

/// Spectrum of one channel in one frame, as energies per band.
class _Channel {
  Float64List energies = Float64List(0);
  Uint8List codebooks = Uint8List(0);
  Int16List scaleFactors = Int16List(0);

  double get total {
    var sum = 0.0;
    for (final energy in energies) {
      sum += energy;
    }
    return sum;
  }

  /// Reads the channel. Returns `false` if it is damaged or uses features
  /// outside AAC-LC.
  bool read(
    BitReader bits,
    int limit,
    AacEnergyReader reader,
    _Window? sharedWindow,
  ) {
    final globalGain = bits.read(8);
    final window = sharedWindow ?? _Window.read(bits);
    if (window == null) return false;
    final edges = window.isShort ? reader._shortEdges : reader._longEdges;
    if (window.bands >= edges.length) return false;

    final count = window.groups.length * window.bands;
    energies = Float64List(count);
    codebooks = Uint8List(count);
    scaleFactors = Int16List(count);
    if (!_readSections(bits, limit, window)) return false;
    if (!_readScaleFactors(bits, globalGain)) return false;
    if (bits.readBool()) {
      // Pulses change a few lines slightly.
      final pulses = bits.read(2) + 1;
      bits.position += 6 + 9 * pulses;
    }
    if (bits.readBool()) _skipNoiseShaping(bits, window);
    if (bits.readBool()) return false; // Gain control is not part of AAC-LC.
    _readSpectrum(bits, limit, window, edges);
    return bits.position <= limit;
  }

  bool _readSections(BitReader bits, int limit, _Window window) {
    final size = window.isShort ? 3 : 5;
    final escape = (1 << size) - 1;
    for (var group = 0; group < window.groups.length; group++) {
      final offset = group * window.bands;
      var band = 0;
      while (band < window.bands) {
        final codebook = bits.read(4);
        var end = band;
        int part;
        do {
          part = bits.read(size);
          end += part;
        } while (part == escape && end <= window.bands);
        if (codebook == 12 ||
            end == band ||
            end > window.bands ||
            bits.position > limit) {
          return false;
        }
        codebooks.fillRange(offset + band, offset + end, codebook);
        band = end;
      }
    }
    return true;
  }

  bool _readScaleFactors(BitReader bits, int globalGain) {
    var gain = globalGain;
    var position = 0;
    var noise = globalGain - 90;
    var isFirstNoise = true;
    int delta() => AacEnergyReader._scaleFactorCode.read(bits) - 60;
    for (var i = 0; i < codebooks.length; i++) {
      switch (codebooks[i]) {
        case 0:
          break;
        case 13:
          noise += isFirstNoise ? bits.read(9) - 256 : delta();
          isFirstNoise = false;
          scaleFactors[i] = noise;
        case 14 || 15:
          scaleFactors[i] = position += delta();
        default:
          scaleFactors[i] = gain += delta();
          if (gain < 0 || gain > 255) return false;
      }
    }
    return true;
  }

  static void _skipNoiseShaping(BitReader bits, _Window window) {
    final isShort = window.isShort;
    for (var w = 0; w < (isShort ? 8 : 1); w++) {
      final filters = bits.read(isShort ? 1 : 2);
      if (filters == 0) continue;
      final resolution = bits.read(1);
      for (var f = 0; f < filters; f++) {
        bits.position += isShort ? 4 : 6;
        final order = bits.read(isShort ? 3 : 5);
        if (order == 0) continue;
        bits.position++;
        final isCompressed = bits.read(1);
        bits.position += order * (3 + resolution - isCompressed);
      }
    }
  }

  void _readSpectrum(
    BitReader bits,
    int limit,
    _Window window,
    List<int> edges,
  ) {
    // A short window yields eight times the energy per coefficient.
    final windowScale = window.isShort ? 8.0 : 1.0;
    var i = 0;
    for (final windows in window.groups) {
      for (var band = 0; band < window.bands; band++, i++) {
        final codebook = codebooks[i];
        if (codebook == 0 || codebook >= 14) continue;
        if (codebook == 13) {
          energies[i] = gainEnergy(scaleFactors[i]) * windows * windowScale;
          continue;
        }
        final lines = (edges[band + 1] - edges[band]) * windows;
        energies[i] = AacEnergyReader._spectralCodes[codebook - 1]
                .readEnergy(bits, lines, limit) *
            gainEnergy(scaleFactors[i] - 100) *
            windowScale;
        if (bits.position > limit) return;
      }
    }
  }
}

/// One spectral codebook with the energy and sign bits of every symbol.
class _SpectralCode {
  _SpectralCode(this._book)
      : _code = PrefixCode.unpack(aacSpectralCodes[_book]!),
        _size = _book <= 4 ? 4 : 2 {
    final isSigned = _book <= 2 || _book == 5 || _book == 6;
    final base = switch (_book) {
      <= 4 => 3,
      <= 6 => 9,
      <= 8 => 8,
      <= 10 => 13,
      _ => 17,
    };
    _energies = Float64List(_code.length);
    _signBits = Uint8List(_code.length);
    for (var symbol = 0; symbol < _code.length; symbol++) {
      var rest = symbol;
      for (var n = 0; n < _size; n++) {
        final digit = rest % base;
        rest ~/= base;
        final value = isSigned ? (digit - base ~/ 2).abs() : digit;
        if (value == 0) continue;
        if (!isSigned) _signBits[symbol]++;
        // The largest value of the last codebook announces a longer one.
        if (value < 16) _energies[symbol] += valueEnergy(value);
      }
    }
  }

  final int _book;
  final PrefixCode _code;

  /// Values per symbol.
  final int _size;
  late final Float64List _energies;
  late final Uint8List _signBits;

  double readEnergy(BitReader bits, int lines, int limit) {
    var energy = 0.0;
    for (var n = 0; n < lines && bits.position < limit; n += _size) {
      final symbol = _code.read(bits);
      energy += _energies[symbol];
      bits.position += _signBits[symbol];
      if (_book == 11) {
        if (symbol ~/ 17 == 16) energy += _readLongValue(bits);
        if (symbol % 17 == 16) energy += _readLongValue(bits);
      }
    }
    return energy;
  }

  static double _readLongValue(BitReader bits) {
    var size = 4;
    while (size < 13 && bits.readBool()) {
      size++;
    }
    return valueEnergy(math.pow(2, size).toInt() + bits.read(size));
  }
}
