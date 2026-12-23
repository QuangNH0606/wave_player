import 'dart:math' as math;
import 'dart:typed_data';

import 'bit_reader.dart';
import 'energy_source.dart';
import 'mpeg_tables.dart';

/// Measures the loudness of MP3 (MPEG-1/2/2.5 Layer III) audio over time.
///
/// Reads the quantized spectrum and its gains and adds up the energy. That
/// leaves out the costly part of decoding, the synthesis of samples, while the
/// energy stays the same.
class Mp3EnergyReader implements EnergySource {
  Mp3EnergyReader._(
    this._data,
    this._offsets,
    this._sizes,
    this.blocksPerFrame,
    (int, int)? padding,
  )   : firstBlock = padding == null ? 1 : padding.$1 / _blockSize,
        endBlock = _offsets.length * blocksPerFrame -
            (padding == null ? 0 : padding.$2 / _blockSize);

  /// Finds the frames in [data], starting at [start]. Returns `null` if it does
  /// not look like MP3 audio.
  static Mp3EnergyReader? open(Uint8List data, [int start = 0]) {
    final offsets = <int>[];
    final sizes = <int>[];
    int? format;
    (int, int)? padding;
    var blocksPerFrame = 1;
    var offset = start;
    var skipped = 0;
    while (offset + 4 <= data.length) {
      final header = _Header.parse(data, offset);
      final next = header == null ? 0 : offset + header.size;
      // Outside a run of frames, four matching bytes may be a coincidence.
      final isFrame = header != null &&
          (format == null || header.format == format) &&
          (skipped == 0 && offsets.isNotEmpty ||
              next == data.length ||
              _Header.parse(data, next)?.format == header.format);
      if (!isFrame) {
        offset++;
        skipped++;
        if (offsets.isEmpty && skipped > _maxLeadingGarbage) return null;
        continue;
      }
      skipped = 0;
      format = header.format;
      blocksPerFrame = header.isMpeg1 ? 2 : 1;
      if (offsets.isEmpty && _isInfoFrame(data, offset, header)) {
        padding = _readPadding(data, offset, header);
      } else {
        offsets.add(offset);
        sizes.add(header.size);
      }
      offset = next;
    }
    if (offsets.isEmpty) return null;
    return Mp3EnergyReader._(data, offsets, sizes, blocksPerFrame, padding);
  }

  static const int _maxLeadingGarbage = 64 * 1024;

  /// Encoders store seek tables in a first frame that contains no audio.
  static bool _isInfoFrame(Uint8List data, int offset, _Header header) {
    final tag = offset + 4 + header.sideInfoSize;
    if (tag + 4 > data.length) return false;
    final name = String.fromCharCodes(data, tag, tag + 4);
    return name == 'Xing' || name == 'Info';
  }

  /// Reads how many samples the encoder added at the start and end, as noted by
  /// LAME and compatible encoders.
  static (int, int)? _readPadding(Uint8List data, int offset, _Header header) {
    var position = offset + 4 + header.sideInfoSize;
    if (position + 156 > data.length) return null;
    final flags = data[position + 7];
    position += 8;
    if (flags & 1 != 0) position += 4; // Number of frames.
    if (flags & 2 != 0) position += 4; // Number of bytes.
    if (flags & 4 != 0) position += 100; // Seek table.
    if (flags & 8 != 0) position += 4; // Quality.
    if (position + 24 > data.length) return null;
    final start = data[position + 21] << 4 | data[position + 22] >> 4;
    final end = (data[position + 22] & 15) << 8 | data[position + 23];
    if (start == 0 && end == 0) return null;
    // Decoding itself delays the audio further.
    return (start + _decoderDelay, math.max(0, end - _decoderDelay));
  }

  static const int _decoderDelay = 529;

  /// Samples in a granule.
  static const int _blockSize = 576;

  @override
  final int blocksPerFrame;

  @override
  final double firstBlock;

  @override
  final double endBlock;

  final Uint8List _data;
  final List<int> _offsets;
  final List<int> _sizes;

  /// Main data may start this many bytes before the frame it belongs to.
  static const int _maxReservoir = 511;
  final Uint8List _mainData = Uint8List(_maxReservoir + 2048);

  static final Map<int, PrefixCode> _pairCodes = {
    for (final MapEntry(:key, :value) in mp3PairCodes.entries)
      key: PrefixCode.unpack(value),
  };
  static final PrefixCode _quadCode = PrefixCode.unpack(mp3QuadCode);

  @override
  int get frameCount => _offsets.length;

  @override
  List<double>? energiesOf(int frame) {
    final offset = _offsets[frame];
    final header = _Header.parse(_data, offset)!;
    final bits = BitReader(_data, offset + 4 + (header.hasCrc ? 2 : 0));
    final channels = header.channels;

    final int reservoir;
    if (header.isMpeg1) {
      reservoir = bits.read(9);
      bits.position += channels == 1 ? 5 : 3;
    } else {
      reservoir = bits.read(8);
      bits.position += channels;
    }
    final sharedScaleFactors = [0, 0];
    if (header.isMpeg1) {
      for (var c = 0; c < channels; c++) {
        sharedScaleFactors[c] = bits.read(4);
      }
    }
    final granules = blocksPerFrame;
    final infos = [
      for (var i = 0; i < granules * channels; i++)
        _GranuleInfo.read(bits, header),
    ];

    final available = _collectMainData(frame, reservoir);
    if (available < 0) return null;

    final main = BitReader(_mainData, _maxReservoir - reservoir);
    final limit = (_maxReservoir + available) * 8;
    final scaleFactors = [Uint8List(39), Uint8List(39)];
    final energies = List.filled(granules, 0.0);
    for (var g = 0; g < granules; g++) {
      for (var c = 0; c < channels; c++) {
        final info = infos[g * channels + c];
        final end = main.position + info.length;
        if (end > limit) return null;
        info.readScaleFactors(
          main,
          scaleFactors[c],
          shared: g == 0 ? 0 : sharedScaleFactors[c],
          isIntensityChannel: c == 1 && header.usesIntensityStereo,
        );
        energies[g] += _spectrumEnergy(main, end, info, scaleFactors[c]) *
            _scale /
            channels;
        main.position = end;
      }
    }
    return energies;
  }

  /// Turns spectral energy into energy per sample at a full scale of one.
  static const double _scale = 0.536;

  /// Gathers the frame's own main data and the [reservoir] bytes before it.
  /// Returns the size of the former, or -1 if earlier data is missing.
  int _collectMainData(int index, int reservoir) {
    int copy(int frame, int end) {
      final offset = _offsets[frame];
      final header = _Header.parse(_data, offset)!;
      final skip = 4 + (header.hasCrc ? 2 : 0) + header.sideInfoSize;
      final size = math.min(_sizes[frame], _data.length - offset) - skip;
      if (size <= 0) return 0;
      if (end < 0) {
        _mainData.setRange(
          _maxReservoir,
          _maxReservoir + size,
          _data,
          offset + skip,
        );
        return size;
      }
      final used = math.min(size, end);
      _mainData.setRange(
        end - used,
        end,
        _data,
        offset + skip + size - used,
      );
      return used;
    }

    final own = copy(index, -1);
    var end = _maxReservoir;
    var frame = index - 1;
    while (end > _maxReservoir - reservoir) {
      if (frame < 0) return -1;
      end -= copy(frame--, end);
    }
    return own;
  }

  static final Float64List _bandEnergy = Float64List(40);

  double _spectrumEnergy(
    BitReader bits,
    int end,
    _GranuleInfo info,
    Uint8List scaleFactors,
  ) {
    final edges = info.bandEdges;
    final energies = _bandEnergy..fillRange(0, 40, 0);
    var band = 0;
    var line = 0;

    var regionStart = 0;
    for (var region = 0; region < 3; region++) {
      final regionEnd = math.min(info.regionEnds[region], info.bigValues);
      final table = info.tables[region];
      if (regionEnd <= regionStart) continue;
      regionStart = regionEnd;
      if (table == 0) {
        line = regionEnd;
        continue;
      }
      final code = _pairCodes[table < 16
          ? table
          : table < 24
              ? 16
              : 24];
      if (code == null) return 0; // Tables 4 and 14 do not exist.
      final extraBits = table < 16 ? 0 : _extraBits[table - 16];

      while (line < regionEnd && bits.position < end) {
        while (line >= edges[band + 1]) {
          band++;
        }
        final symbol = code.read(bits);
        var x = symbol >> 4;
        var y = symbol & 15;
        if (x != 0) {
          if (x == 15 && extraBits > 0) x += bits.read(extraBits);
          bits.position++; // Sign.
          energies[band] += valueEnergy(x);
        }
        if (y != 0) {
          if (y == 15 && extraBits > 0) y += bits.read(extraBits);
          bits.position++;
          energies[band] += valueEnergy(y);
        }
        line += 2;
      }
    }

    // The rest holds groups of four values of at most one.
    while (line < 576 && bits.position < end) {
      while (line >= edges[band + 1]) {
        band++;
      }
      final values =
          info.usesFlatQuads ? bits.read(4) ^ 15 : _quadCode.read(bits);
      final count = _bitCounts[values];
      bits.position += count;
      if (bits.position > end) break;
      energies[band] += count;
      line += 4;
    }

    var total = 0.0;
    for (var b = 0; b <= band; b++) {
      if (energies[b] > 0) {
        final energy =
            energies[b] * gainEnergy(info.gainOf(b, scaleFactors[b]));
        // A short transform yields a third of the energy per coefficient.
        total += info.isShortBand(b) ? energy / 3 : energy;
      }
    }
    return total;
  }

  static const List<int> _extraBits = [
    1, 2, 3, 4, 6, 8, 10, 13, // Tables 16 to 23.
    4, 5, 6, 7, 8, 9, 11, 13,
  ];
  static const List<int> _bitCounts = [
    0, 1, 1, 2, 1, 2, 2, 3, 1, 2, 2, 3, 2, 3, 3, 4, //
  ];
}

class _Header {
  _Header._(this.version, this._rateIndex, this.size, int flags, this._mode)
      : hasCrc = flags & 1 == 0;

  /// Parses the frame header at [offset], or returns `null` if there is none.
  static _Header? parse(Uint8List data, int offset) {
    if (offset + 4 > data.length) return null;
    final b1 = data[offset + 1];
    // Sync word, and Layer III only.
    if (data[offset] != 0xFF || b1 & 0xE6 != 0xE2) return null;
    final version = b1 >> 3 & 3; // 3: MPEG-1, 2: MPEG-2, 0: MPEG-2.5.
    final b2 = data[offset + 2];
    final bitRateIndex = b2 >> 4;
    final rateIndex = b2 >> 2 & 3;
    if (version == 1 ||
        bitRateIndex == 0 ||
        bitRateIndex == 15 ||
        rateIndex == 3) {
      return null;
    }
    final isMpeg1 = version == 3;
    final bitRate =
        (isMpeg1 ? _bitRates1 : _bitRates2)[bitRateIndex - 1] * 1000;
    final sampleRate = _sampleRates[rateIndex] >>
        (isMpeg1
            ? 0
            : version == 2
                ? 1
                : 2);
    final size = (isMpeg1 ? 144 : 72) * bitRate ~/ sampleRate + (b2 >> 1 & 1);
    return _Header._(version, rateIndex, size, b1, data[offset + 3] >> 4);
  }

  final int version;
  final int _rateIndex;
  final int _mode;

  /// Frame size in bytes, including the header.
  final int size;
  final bool hasCrc;

  bool get isMpeg1 => version == 3;
  int get channels => _mode >> 2 == 3 ? 1 : 2;
  bool get usesIntensityStereo => _mode >> 2 == 1 && _mode & 1 == 1;

  /// Properties that stay the same throughout a stream.
  int get format => version << 2 | _rateIndex;

  /// Row of the band tables.
  int get bandRow =>
      _rateIndex +
      (isMpeg1
          ? 0
          : version == 2
              ? 3
              : 6);

  int get sideInfoSize =>
      isMpeg1 ? (channels == 1 ? 17 : 32) : (channels == 1 ? 9 : 17);

  static const List<int> _sampleRates = [44100, 48000, 32000];
  static const List<int> _bitRates1 = [
    32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const List<int> _bitRates2 = [
    8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
}

/// Side information of one channel in one granule.
class _GranuleInfo {
  _GranuleInfo.read(BitReader bits, this._header) {
    length = bits.read(12);
    bigValues = math.min(bits.read(9) * 2, 576);
    _gain = bits.read(8) - 210;
    _scaleFactorMode = bits.read(_header.isMpeg1 ? 4 : 9);
    final row = _header.bandRow;
    if (bits.readBool()) {
      _isShort = bits.read(2) == 2;
      final isMixed = bits.readBool();
      _longBands = !_isShort
          ? 22
          : !isMixed
              ? 0
              : (_header.isMpeg1 ? 8 : 6);
      tables = [bits.read(5), bits.read(5), 0];
      for (var w = 0; w < 3; w++) {
        _windowGains[w] = bits.read(3);
      }
      final firstEnd =
          _isShort ? mp3ShortBands[row][3] * 3 : mp3LongBands[row][8];
      regionEnds = [firstEnd, 576, 576];
    } else {
      tables = [bits.read(5), bits.read(5), bits.read(5)];
      final first = bits.read(4) + 1;
      final second = first + bits.read(3) + 1;
      final edges = mp3LongBands[row];
      regionEnds = [edges[first], edges[math.min(second, 22)], 576];
    }
    _usesPreset = _header.isMpeg1 && bits.readBool();
    _gainStep = bits.readBool() ? 4 : 2;
    usesFlatQuads = bits.readBool();
    bandEdges = !_isShort
        ? mp3LongBands[row]
        : _shortEdges[row * 2 + (_longBands == 0 ? 0 : 1)] ??=
            _buildShortEdges(row, _longBands);
  }

  final _Header _header;

  /// Bits used by scale factors and spectrum.
  late final int length;

  /// Lines coded in pairs.
  late final int bigValues;
  late final int _gain;
  late final int _scaleFactorMode;
  late final List<int> tables;
  late final List<int> regionEnds;
  late bool _usesPreset;
  late final int _gainStep;
  late final bool usesFlatQuads;
  final List<int> _windowGains = [0, 0, 0];
  bool _isShort = false;
  int _longBands = 22;

  /// Line where each band starts. Short bands appear once per window.
  late final List<int> bandEdges;

  static final List<List<int>?> _shortEdges = List.filled(18, null);

  static List<int> _buildShortEdges(int row, int longBands) {
    final long = mp3LongBands[row];
    final short = mp3ShortBands[row];
    final edges = [for (var b = 0; b < longBands; b++) long[b]];
    var line = longBands == 0 ? 0 : long[longBands];
    for (var b = longBands == 0 ? 0 : 3; b < 13; b++) {
      for (var w = 0; w < 3; w++) {
        edges.add(line);
        line += short[b + 1] - short[b];
      }
    }
    return edges..add(576);
  }

  /// Whether [band] belongs to one of three short windows.
  bool isShortBand(int band) => band >= _longBands;

  /// Gain of [band] in quarter powers of two.
  int gainOf(int band, int scaleFactor) {
    if (band < _longBands) {
      final preset = _usesPreset && !_isShort ? _preset[band] : 0;
      return _gain - _gainStep * (scaleFactor + preset);
    }
    final window = (band - _longBands) % 3;
    return _gain - 8 * _windowGains[window] - _gainStep * scaleFactor;
  }

  /// Reads one scale factor per band into [target], which still holds those of
  /// the previous granule for the groups marked in [shared].
  void readScaleFactors(
    BitReader bits,
    Uint8List target, {
    required int shared,
    required bool isIntensityChannel,
  }) {
    final List<int> counts;
    final List<int> sizes;
    if (_header.isMpeg1) {
      final low = _lowSizes[_scaleFactorMode];
      final high = _highSizes[_scaleFactorMode];
      if (_isShort) {
        counts = _longBands == 0 ? const [18, 18] : const [17, 18];
        sizes = [low, high];
      } else {
        counts = const [6, 5, 5, 5];
        sizes = [low, low, high, high];
      }
    } else {
      final int row;
      (row, sizes) = _mpeg2Sizes(isIntensityChannel);
      final kind = !_isShort
          ? 0
          : _longBands == 0
              ? 1
              : 2;
      counts = _mpeg2Counts[row][kind];
    }

    var band = 0;
    for (var group = 0; group < counts.length; group++) {
      final end = band + counts[group];
      final size = sizes[group];
      if (!_isShort && shared >> (3 - group) & 1 == 1) {
        band = end;
        continue;
      }
      for (; band < end; band++) {
        target[band] = size == 0 ? 0 : bits.read(size);
      }
    }
    target.fillRange(band, target.length, 0);
  }

  (int, List<int>) _mpeg2Sizes(bool isIntensityChannel) {
    var mode = _scaleFactorMode;
    if (isIntensityChannel) {
      mode >>= 1;
      if (mode < 180) {
        return (3, [mode ~/ 36, mode % 36 ~/ 6, mode % 6, 0]);
      }
      if (mode < 244) {
        mode -= 180;
        return (4, [mode >> 4, mode >> 2 & 3, mode & 3, 0]);
      }
      mode -= 244;
      return (5, [mode ~/ 3, mode % 3, 0, 0]);
    }
    if (mode < 400) {
      final high = mode >> 4;
      return (0, [high ~/ 5, high % 5, mode >> 2 & 3, mode & 3]);
    }
    if (mode < 500) {
      mode -= 400;
      final high = mode >> 2;
      return (1, [high ~/ 5, high % 5, mode & 3, 0]);
    }
    mode -= 500;
    _usesPreset = true;
    return (2, [mode ~/ 3, mode % 3, 0, 0]);
  }

  static const List<int> _lowSizes = [
    0, 0, 0, 0, 3, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, //
  ];
  static const List<int> _highSizes = [
    0, 1, 2, 3, 0, 1, 2, 3, 1, 2, 3, 1, 2, 3, 2, 3, //
  ];
  static const List<int> _preset = [
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 3, 3, 2, 0, //
  ];

  /// Bands per group for long, short and mixed blocks.
  static const List<List<List<int>>> _mpeg2Counts = [
    [
      [6, 5, 5, 5], [9, 9, 9, 9], [6, 9, 9, 9], //
    ],
    [
      [6, 5, 7, 3], [9, 9, 12, 6], [6, 9, 12, 6], //
    ],
    [
      [11, 10, 0, 0], [18, 18, 0, 0], [15, 18, 0, 0], //
    ],
    [
      [7, 7, 7, 0], [12, 12, 12, 0], [6, 15, 12, 0], //
    ],
    [
      [6, 6, 6, 3], [12, 9, 9, 6], [6, 12, 9, 6], //
    ],
    [
      [8, 8, 5, 0], [15, 12, 9, 0], [6, 18, 9, 0], //
    ],
  ];
}
