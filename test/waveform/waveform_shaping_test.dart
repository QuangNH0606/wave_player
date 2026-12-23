import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/src/waveform/waveform_shaping.dart';

List<double> _shape(List<double> rms, [int? count]) =>
    shapeWaveform(Float64List.fromList(rms), count ?? rms.length);

void main() {
  final evenlyLoud = [for (var i = 0; i < 100; i++) i % 10 < 5 ? 0.30 : 0.22];

  test('evenly loud music keeps a visible rhythm', () {
    final waveform = _shape(evenlyLoud);
    expect(waveform[2], closeTo(1, 0.01));
    expect(waveform[7], lessThan(0.7));
  });

  test('a steady tone stays flat', () {
    expect(_shape(List.filled(50, 0.2)), everyElement(closeTo(1, 1e-9)));
  });

  test('the volume of a recording does not change its shape', () {
    final quiet = _shape([for (final v in evenlyLoud) v / 20]);
    final loud = _shape(evenlyLoud);
    for (var i = 0; i < loud.length; i++) {
      expect(quiet[i], closeTo(loud[i], 1e-9));
    }
  });

  test('louder parts are never drawn lower', () {
    final waveform = _shape([for (var i = 0; i < 100; i++) i * i / 1e4]);
    for (var i = 1; i < waveform.length; i++) {
      expect(waveform[i], greaterThanOrEqualTo(waveform[i - 1]));
    }
  });

  test('silence and very short input are safe', () {
    expect(_shape(List.filled(20, 0)), everyElement(0.06));
    expect(_shape(List.filled(20, 0.0005)), everyElement(0.06));
    expect(_shape([0.5], 8), hasLength(8));
    expect(_shape([0.5, 0.1], 8), hasLength(8));
  });
}
