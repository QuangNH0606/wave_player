import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wave_player/wave_player.dart';

/// Mono 16-bit WAV whose first half is loud and second half is quiet.
Uint8List _wav({int frames = 4096}) {
  final data = ByteData(44 + frames * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + frames * 2, Endian.little);
  ascii(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, 8000, Endian.little)
    ..setUint32(28, 16000, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, frames * 2, Endian.little);
  for (var i = 0; i < frames; i++) {
    final amp = i < frames ~/ 2 ? 24000 : 300;
    data.setInt16(44 + i * 2, i.isEven ? amp : -amp, Endian.little);
  }
  return data.buffer.asUint8List();
}

void _expectLoudThenQuiet(List<double>? samples) {
  expect(samples, hasLength(32));
  expect(samples![4], greaterThan(samples[27] + 0.3));
}

void main() {
  test('extracts a local WAV file', () async {
    final dir = await Directory.systemTemp.createTemp('wave_player_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/a.wav');
    await file.writeAsBytes(_wav());

    final extractor = WavPcmWaveformExtractor();
    _expectLoudThenQuiet(
      await extractor.extract(WaveAudioSource.file(file.path),
          targetSamples: 32),
    );
    expect(
      await extractor.extract(WaveAudioSource.file('${dir.path}/none.wav')),
      isNull,
    );
    expect(
      await WavPcmWaveformExtractor(maxDownloadBytes: 100)
          .extract(WaveAudioSource.file(file.path)),
      isNull,
    );
  });

  test('downloads WAV with headers and rejects oversized bodies', () async {
    String? sentToken;
    final client = MockClient((request) async {
      sentToken = request.headers['X-Token'];
      return http.Response.bytes(_wav(), 200);
    });
    const source = WaveAudioSource.url(
      'https://example.com/a.wav',
      headers: {'X-Token': 'abc'},
    );

    _expectLoudThenQuiet(
      await WavPcmWaveformExtractor(httpClient: client)
          .extract(source, targetSamples: 32),
    );
    expect(sentToken, 'abc');
    expect(
      await WavPcmWaveformExtractor(httpClient: client, maxDownloadBytes: 100)
          .extract(source),
      isNull,
    );
  });

  test('a failed download is not cached as the real waveform', () async {
    var requests = 0;
    final cache = WaveformCache();
    final extractor = CompositeWaveformExtractor(
      cache: cache,
      wavExtractor: WavPcmWaveformExtractor(
        httpClient: MockClient((_) async {
          requests++;
          return http.Response('offline', 503);
        }),
      ),
    );
    const source = WaveAudioSource.url('https://example.com/a.wav');

    final first = await extractor.extract(source, targetSamples: 32);
    final second = await extractor.extract(source, targetSamples: 32);

    expect(first, hasLength(32));
    expect(second, first);
    expect(cache.length, 0);
    // Retried later rather than on every widget mount.
    expect(requests, 1);
  });

  test('a long list decodes a few sources at a time', () async {
    var running = 0;
    var most = 0;
    final started = <String>[];
    final client = MockClient((request) async {
      started.add(request.url.path);
      if (++running > most) most = running;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      running--;
      if (request.url.path == '/2.wav') throw http.ClientException('offline');
      return http.Response.bytes(_wav(), 200);
    });
    final extractor = CompositeWaveformExtractor(
      wavExtractor: WavPcmWaveformExtractor(httpClient: client),
    );
    final results = await Future.wait([
      for (var i = 0; i < 12; i++)
        extractor.extract(
          WaveAudioSource.url('https://example.com/$i.wav'),
          targetSamples: 32,
        ),
    ]);

    expect(most, 3);
    // Every source gets its turn, even after a failure.
    expect(started.toSet(), hasLength(12));
    for (final (i, samples) in results.indexed) {
      if (i != 2) _expectLoudThenQuiet(samples);
    }
    // The newest waiting request goes first.
    expect(started[3], '/11.wav');
  });

  test('local audio does not wait for downloads', () async {
    final blocked = Completer<http.Response>();
    final extractor = CompositeWaveformExtractor(
      wavExtractor: WavPcmWaveformExtractor(
        httpClient: MockClient((_) => blocked.future),
      ),
    );
    final downloads = [
      for (var i = 0; i < 5; i++)
        extractor.extract(WaveAudioSource.url('https://example.com/$i.wav')),
    ];
    _expectLoudThenQuiet(
      await extractor.extract(WaveAudioSource.bytes(_wav()), targetSamples: 32),
    );
    blocked.complete(http.Response('', 404));
    await Future.wait(downloads);
  });
}
