import 'dart:math' as math;
import 'dart:typed_data';

import 'aac_energy.dart';
import 'bit_reader.dart';
import 'mpeg_tables.dart';

/// Opens the first AAC track of the MP4 or M4A file in [data].
///
/// Returns `null` for other codecs (such as Apple Lossless), protected tracks
/// and fragmented files.
AacEnergyReader? openMp4Aac(Uint8List data) {
  final file = _Box(data, 0, data.length);
  final movie = file.child('moov');
  if (movie == null) return null;
  for (final track in movie.children('trak')) {
    final media = track.child('mdia');
    final table = media?.child('minf')?.child('stbl');
    if (media == null || table == null) continue;
    final reader = _openTrack(data, movie, track, media, table);
    if (reader != null) return reader;
  }
  return null;
}

AacEnergyReader? _openTrack(
  Uint8List data,
  _Box movie,
  _Box track,
  _Box media,
  _Box table,
) {
  final rateIndex = _readRateIndex(table.child('stsd'));
  final sizes = table.child('stsz');
  final chunkRuns = table.child('stsc');
  final chunks = table.child('stco') ?? table.child('co64');
  if (rateIndex == null ||
      sizes == null ||
      chunkRuns == null ||
      chunks == null) {
    return null;
  }

  final commonSize = sizes.uint32(4);
  final frameCount = sizes.uint32(8);
  // Every frame takes at least a byte, which bounds damaged counts.
  if (frameCount <= 0 || frameCount > data.length) return null;
  final frameSizes = List<int>.filled(frameCount, commonSize);
  if (commonSize == 0) {
    if (sizes.length < 12 + 4 * frameCount) return null;
    for (var i = 0; i < frameCount; i++) {
      frameSizes[i] = sizes.uint32(12 + 4 * i);
    }
  }

  final is64Bit = chunks.type == 'co64';
  final chunkCount =
      math.min(chunks.uint32(4), (chunks.length - 8) ~/ (is64Bit ? 8 : 4));
  final runCount = math.min(chunkRuns.uint32(4), (chunkRuns.length - 8) ~/ 12);
  final offsets = <int>[];
  var run = 0;
  for (var chunk = 0; chunk < chunkCount; chunk++) {
    while (run + 1 < runCount &&
        chunkRuns.uint32(8 + 12 * (run + 1)) <= chunk + 1) {
      run++;
    }
    if (run >= runCount) break;
    var offset = is64Bit
        ? chunks.uint32(8 + 8 * chunk) * 0x100000000 +
            chunks.uint32(12 + 8 * chunk)
        : chunks.uint32(8 + 4 * chunk);
    final framesInChunk = chunkRuns.uint32(8 + 12 * run + 4);
    for (var i = 0; i < framesInChunk && offsets.length < frameCount; i++) {
      offsets.add(offset);
      offset += frameSizes[offsets.length - 1];
    }
  }
  if (offsets.isEmpty) return null;

  final (start, end) = _readAudibleRange(movie, track, media);
  return AacEnergyReader(
    data,
    offsets,
    frameSizes,
    rateIndex,
    // A frame describes the audio around its start rather than its middle.
    firstBlock: math.max(0, start - 0.5),
    endBlock: end == null ? null : end - 0.5,
  );
}

/// Reads the part of the track that is played, in frames.
(double, double?) _readAudibleRange(_Box movie, _Box track, _Box media) {
  final edits = track.child('edts')?.child('elst');
  final frameTicks =
      media.child('minf')?.child('stbl')?.child('stts')?.uint32(12) ?? 0;
  if (frameTicks == 0) return (0, null);
  if (edits == null || edits.uint32(4) != 1) {
    final range = _readITunesRange(movie.child('udta'));
    if (range == null) return (0, null);
    return (range.$1 / frameTicks, range.$2 / frameTicks);
  }
  final isLong = edits.uint8(0) == 1;
  final duration = isLong ? edits.uint32(12) : edits.uint32(8);
  final start = isLong ? edits.uint32(20) : edits.uint32(12);
  if (start >= 0x80000000) return (0, null); // Starts with silence.

  final movieTicks = _readTimescale(movie.child('mvhd'));
  final mediaTicks = _readTimescale(media.child('mdhd'));
  final first = start / frameTicks;
  return (
    first,
    duration == 0 || movieTicks == 0 || mediaTicks == 0
        ? null
        : first + duration / movieTicks * mediaTicks / frameTicks,
  );
}

/// Reads the first and last audible sample from the gapless playback comment
/// Apple's encoders write instead of an edit list.
(int, int)? _readITunesRange(_Box? metadata) {
  final name = metadata?.find('iTunSMPB');
  if (metadata == null || name == null) return null;
  final value = _Box(metadata.data, name + 8, metadata.end).child('data');
  if (value == null || value.length < 8 + 45) return null;
  // " 00000000 <samples before> <samples after> <audible samples> ..."
  final text =
      String.fromCharCodes(value.data, value.start + 8, value.start + 53);
  final fields = text.trim().split(' ');
  if (fields.length < 4) return null;
  final start = int.tryParse(fields[1], radix: 16);
  final count = int.tryParse(fields[3], radix: 16);
  if (start == null || count == null || count == 0) return null;
  return (start, start + count);
}

/// Ticks per second in a movie or media header.
int _readTimescale(_Box? header) =>
    header == null ? 0 : header.uint32(header.uint8(0) == 1 ? 20 : 12);

/// Returns the sampling frequency index of an AAC-LC track.
int? _readRateIndex(_Box? descriptions) {
  if (descriptions == null || descriptions.length < 16) return null;
  final entry = _Box(
    descriptions.data,
    descriptions.start + 8,
    descriptions.end,
  ).children('mp4a').firstOrNull;
  if (entry == null) return null;

  // The position of the decoder configuration varies between file versions.
  final config = entry.find('esds');
  if (config == null) return null;
  var position = config + 8; // Name, version and flags.
  final data = entry.data;

  int? openDescriptor(int tag) {
    if (position >= entry.end || data[position++] != tag) return null;
    var size = 0;
    for (var i = 0; i < 4 && position < entry.end; i++) {
      final byte = data[position++];
      size = size << 7 | byte & 127;
      if (byte & 128 == 0) break;
    }
    return size;
  }

  if (openDescriptor(3) == null || position + 3 > entry.end) return null;
  final flags = data[position + 2];
  position += 3;
  if (flags & 128 != 0) position += 2;
  if (flags & 64 != 0 && position < entry.end) position += 1 + data[position];
  if (flags & 32 != 0) position += 2;
  if (openDescriptor(4) == null || position + 13 > entry.end) return null;
  final codec = data[position];
  // MPEG-4 audio and MPEG-2 AAC-LC.
  if (codec != 0x40 && codec != 0x67) return null;
  position += 13;
  final size = openDescriptor(5);
  if (size == null || size < 2 || position + size > entry.end) return null;
  return _readAudioConfig(BitReader(data, position));
}

int? _readAudioConfig(BitReader bits) {
  int readType() {
    final type = bits.read(5);
    return type == 31 ? 32 + bits.read(6) : type;
  }

  int? readRate() {
    final index = bits.read(4);
    if (index < aacLongBandsByRate.length) return index;
    if (index != 15) return null;
    // An explicit rate uses the bands of the closest standard one.
    final rate = bits.read(24);
    var best = 0;
    for (var i = 1; i < _sampleRates.length; i++) {
      if ((_sampleRates[i] - rate).abs() < (_sampleRates[best] - rate).abs()) {
        best = i;
      }
    }
    return best;
  }

  var type = readType();
  final rateIndex = readRate();
  bits.position += 4; // Channels.
  if (type == 5 || type == 29) {
    // HE-AAC: the described rate is that of the AAC-LC core.
    readRate();
    type = readType();
  }
  const lowComplexity = 2;
  final hasShortFrames = bits.readBool();
  return type == lowComplexity && !hasShortFrames ? rateIndex : null;
}

const List<int> _sampleRates = [
  96000, 88200, 64000, 48000, 44100, 32000, //
  24000, 22050, 16000, 12000, 11025, 8000,
];

/// Contents of an MP4 box: the bytes of [data] from [start] to [end].
class _Box {
  _Box(this.data, this.start, this.end, [this.type = '']);

  final Uint8List data;
  final int start;
  final int end;
  final String type;

  int get length => end - start;

  int uint8(int offset) => start + offset < end ? data[start + offset] : 0;

  int uint32(int offset) {
    final i = start + offset;
    if (i + 4 > end) return 0;
    return ByteData.sublistView(data, i, i + 4).getUint32(0);
  }

  _Box? child(String type) => children(type).firstOrNull;

  Iterable<_Box> children(String type) sync* {
    var offset = 0;
    while (offset + 8 <= length) {
      var size = uint32(offset);
      var headerSize = 8;
      if (size == 1) {
        size = uint32(offset + 8) * 0x100000000 + uint32(offset + 12);
        headerSize = 16;
      } else if (size == 0) {
        size = length - offset;
      }
      if (size < headerSize) return;
      final boxStart = start + offset + headerSize;
      final boxEnd = math.min(end, start + offset + size);
      if (boxStart <= boxEnd &&
          String.fromCharCodes(
                  data, boxStart - headerSize + 4, boxStart - headerSize + 8) ==
              type) {
        yield _Box(data, boxStart, boxEnd, type);
      }
      offset += size;
    }
  }

  /// Position in [data] of the first occurrence of [name] in this box.
  int? find(String name) {
    final codes = name.codeUnits;
    for (var i = start; i + codes.length <= end; i++) {
      var matched = 0;
      while (matched < codes.length && data[i + matched] == codes[matched]) {
        matched++;
      }
      if (matched == codes.length) return i;
    }
    return null;
  }
}
