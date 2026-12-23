import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wave_player/src/waveform/compressed/bit_reader.dart';
import 'package:wave_player/src/waveform/compressed/energy_source.dart';
import 'package:wave_player/src/waveform/compressed/mpeg_tables.dart';
import 'package:wave_player/wave_player.dart';

/// Every fixture holds the same three seconds: a loud, a very quiet and a
/// medium one, 37 and 15 dB below the first.
const _supported = [
  'stereo_cbr.mp3',
  'mono_mpeg2_vbr.mp3',
  'mono_mpeg25.mp3',
  'stereo.aac',
  'stereo.m4a',
];

Uint8List _fixture(String name) =>
    File('test/fixtures/$name').readAsBytesSync();

/// Height of a part [ratio] times as loud as the loudest one, given that the
/// quietest part of the fixtures sets the base.
double _level(double ratio) {
  double curve(double r) => math.pow(r, 0.8).toDouble();
  final base = curve(0.01 / 0.7) / 2;
  return (curve(ratio) - base) / (1 - base);
}

void _expectFixtureShape(List<double> waveform) {
  expect(waveform, hasLength(60));
  // Leaves out the edges between the parts.
  double mean(int from) =>
      waveform.sublist(from, from + 14).reduce((a, b) => a + b) / 14;
  final loud = mean(3);
  final quiet = mean(23);
  final medium = mean(43);
  // The loudest bar is 1.0; the others vary a little with the encoder.
  expect(loud, closeTo(1.0, 0.1));
  expect(quiet, closeTo(0.06 + 0.94 * _level(0.01 / 0.7), 0.04));
  expect(medium, closeTo(0.06 + 0.94 * _level(0.12 / 0.7), 0.04));
}

void main() {
  group('CompressedAudioParser', () {
    for (final name in _supported) {
      test('reads the loudness of $name', () {
        final bytes = _fixture(name);
        expect(CompressedAudioParser.looksSupported(bytes), isTrue);
        _expectFixtureShape(
          CompressedAudioParser.parse(bytes, targetSamples: 60)!,
        );
      });
    }

    test('skips ID3 tags and leading garbage', () {
      final audio = _fixture('stereo_cbr.mp3');
      final tag = Uint8List(10 + 300)
        ..setAll(0, 'ID3'.codeUnits)
        ..[3] = 4
        ..[8] = 300 >> 7
        ..[9] = 300 & 127
        // Looks like the start of a frame.
        ..setAll(100, [0xFF, 0xFB, 0x90, 0x64]);
      _expectFixtureShape(
        CompressedAudioParser.parse(
          Uint8List.fromList([...tag, ...audio]),
          targetSamples: 60,
        )!,
      );
    });

    test('returns null for unsupported files', () {
      for (final bytes in [
        _fixture('fragmented.m4a'),
        _fixture('lossless.m4a'),
        Uint8List(0),
        Uint8List(5000),
        Uint8List.fromList('ID3'.codeUnits),
        Uint8List.fromList(List.filled(5000, 0xFF)),
        Uint8List.fromList('OggS and some more data'.codeUnits),
      ]) {
        expect(CompressedAudioParser.parse(bytes), isNull);
      }
      expect(
        CompressedAudioParser.parse(_fixture('stereo.aac'), targetSamples: 0),
        isNull,
      );
    });

    test('keeps the shape of a file with a damaged part', () {
      final bytes = _fixture('stereo_cbr.mp3');
      final random = math.Random(1);
      for (var i = 0; i < 300; i++) {
        bytes[bytes.length ~/ 2 + i] = random.nextInt(256);
      }
      final waveform = CompressedAudioParser.parse(bytes, targetSamples: 60)!;
      expect(waveform[5], greaterThan(waveform[55]));
      expect(waveform[55], greaterThan(waveform[22]));
    });

    test('never fails on truncated or random data', () {
      final random = math.Random(7);
      for (final name in [..._supported, 'fragmented.m4a', 'lossless.m4a']) {
        final original = _fixture(name);
        for (var round = 0; round < 40; round++) {
          final bytes = Uint8List.fromList(
            original.sublist(0, 1 + random.nextInt(original.length)),
          );
          for (var i = random.nextInt(60); i > 0; i--) {
            // Damages headers more often than audio.
            final range =
                i.isEven ? math.min(1500, bytes.length) : bytes.length;
            bytes[random.nextInt(range)] = random.nextInt(256);
          }
          final waveform = CompressedAudioParser.parse(bytes);
          if (waveform == null) continue;
          expect(waveform, hasLength(256));
          expect(waveform.every((v) => v >= 0 && v <= 1), isTrue);
        }
      }
    });

    test('runs in an isolate', () async {
      _expectFixtureShape(
        (await CompressedAudioParser.parseInIsolate(
          _fixture('stereo.m4a'),
          targetSamples: 60,
        ))!,
      );
    });
  });

  test('all prefix codes are complete', () {
    for (final packed in [
      ...mp3PairCodes.values,
      mp3QuadCode,
      ...aacSpectralCodes.values,
      aacScaleFactorCode,
    ]) {
      // Checks completeness by itself.
      expect(PrefixCode.unpack(packed).length, packed.length ~/ 2);
    }
  });

  test('reads a bounded number of frames of long audio', () {
    final source = _FakeSource(500000);
    final energies = measureEnergy(source, 256)!;
    expect(source.reads, lessThanOrEqualTo(256 * 9));
    expect(energies.first, lessThan(energies.last));
  });

  group('CompressedWaveformExtractor', () {
    late Directory directory;
    setUp(() => directory = Directory.systemTemp.createTempSync('wave_player'));
    tearDown(() => directory.deleteSync(recursive: true));

    test('reads files without an extension through the default pipeline',
        () async {
      for (final name in _supported) {
        final file = File('${directory.path}/${name.split('.').join('_')}')
          ..writeAsBytesSync(_fixture(name));
        _expectFixtureShape(
          await CompositeWaveformExtractor()
              .extract(WaveAudioSource.file(file.path), targetSamples: 60),
        );
      }
    });

    test('reads bytes and downloads', () async {
      final bytes = _fixture('stereo_cbr.mp3');
      _expectFixtureShape(
        await CompositeWaveformExtractor()
            .extract(WaveAudioSource.bytes(bytes), targetSamples: 60),
      );
      final client = MockClient((_) async => http.Response.bytes(bytes, 200));
      _expectFixtureShape(
        (await CompressedWaveformExtractor(httpClient: client).extract(
          const WaveAudioSource.url('https://example.com/stream?id=1'),
          targetSamples: 60,
        ))!,
      );
    });

    test('stops downloading content it cannot read', () async {
      var sent = 0;
      final client = MockClient.streaming((_, __) async {
        Stream<List<int>> body() async* {
          for (; sent < 100; sent++) {
            yield Uint8List(1000)..setAll(0, 'OggS'.codeUnits);
          }
        }

        return http.StreamedResponse(body(), 200);
      });
      final waveform = await CompressedWaveformExtractor(httpClient: client)
          .extract(const WaveAudioSource.url('https://example.com/a'));
      expect(waveform, isNull);
      expect(sent, lessThan(3));
    });

    test('makes no request when it cannot or must not help', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('', 404);
      });
      final extractor = CompressedWaveformExtractor(httpClient: client);
      for (final name in ['a.ogg', 'live.m3u8?token=1', 'a.WAV']) {
        await extractor
            .extract(WaveAudioSource.url('https://example.com/$name'));
      }
      await CompressedWaveformExtractor(httpClient: client, maxDownloadBytes: 0)
          .extract(const WaveAudioSource.url('https://example.com/a.mp3'));
      expect(requests, 0);
    });
  });
}

class _FakeSource implements EnergySource {
  _FakeSource(this.frameCount);

  int reads = 0;

  @override
  final int frameCount;

  @override
  int get blocksPerFrame => 2;

  @override
  double get firstBlock => 1;

  @override
  double get endBlock => frameCount * 2.0;

  @override
  List<double> energiesOf(int frame) {
    reads++;
    return [frame / frameCount, frame / frameCount];
  }
}
