// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/src/widgets/analytical_aa.dart';

void main() {
  group('Analytical AA rendering primitives', () {
    test('AnalyticalCircleBatch handles empty, degenerate, and valid entries',
        () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      final batch = AnalyticalCircleBatch()
        ..addDisc(10, 10, 0, Colors.red) // ignored (radius <= 0.05)
        ..addDisc(10, 10, 4, Colors.transparent) // ignored (alpha == 0)
        ..addRing(10, 10, 0.05, Colors.blue) // ignored (radius <= 0.1)
        ..addDisc(20, 20, 3.5, const Color(0xFF38BDF8))
        ..addRing(40, 20, 6.0, const Color(0xFF818CF8), fine: true)
        ..addRing(60, 20, 6.0, const Color(0xFFF472B6), fine: false);

      expect(() => batch.draw(canvas), returnsNormally);
      final picture = recorder.endRecording();
      picture.dispose();
    });

    test('drawAnalyticalCurve handles edge cases and scratch buffer reuse', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final caps = AnalyticalCircleBatch();

      // Empty & single point no-op safely.
      drawAnalyticalCurve(
        canvas: canvas,
        points: const [],
        strokeWidth: 2.0,
        dpr: 3.0,
        colorAt: (_) => Colors.white,
      );
      drawAnalyticalCurve(
        canvas: canvas,
        points: const [Offset(10, 10)],
        strokeWidth: 2.0,
        dpr: 3.0,
        colorAt: (_) => Colors.white,
      );

      // Coincident points and zero stroke width do not divide by zero.
      drawAnalyticalCurve(
        canvas: canvas,
        points: const [Offset(10, 10), Offset(10, 10), Offset(25, 18)],
        strokeWidth: 2.0,
        dpr: 2.8125,
        colorAt: (_) => const Color(0xFFFA2D48),
        capBatch: caps,
      );
      drawAnalyticalCurve(
        canvas: canvas,
        points: const [Offset(0, 0), Offset(50, 20)],
        strokeWidth: 0.0,
        dpr: 2.0,
        colorAt: (_) => Colors.white,
      );

      // Growing then shrinking curve exercises _VertexScratch reuse cleanly.
      final dense = List<Offset>.generate(
        180,
        (i) => Offset(i * 2.0, 20.0 + (i.isEven ? 8.0 : -8.0)),
      );
      drawAnalyticalCurve(
        canvas: canvas,
        points: dense,
        strokeWidth: 1.85,
        dpr: 2.8125,
        colorAt: (t) =>
            Color.lerp(const Color(0xFF38BDF8), const Color(0xFFEC4899), t)!,
        capBatch: caps,
      );
      drawAnalyticalCurve(
        canvas: canvas,
        points: const [Offset(0, 10), Offset(20, 15), Offset(40, 10)],
        strokeWidth: 1.5,
        dpr: 2.8125,
        colorAt: (_) => Colors.teal,
      );

      caps.draw(canvas);
      final picture = recorder.endRecording();
      picture.dispose();
    });

    test('drawAnalyticalPolyline handles zig-zags and coincident segments', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final joins = AnalyticalCircleBatch();

      drawAnalyticalPolyline(
        canvas: canvas,
        points: const [
          Offset(0, 20),
          Offset(0, 20), // zero-length segment skipped safely
          Offset(10, 4),
          Offset(20, 36),
          Offset(30, 8),
          Offset(40, 32),
        ],
        strokeWidth: 1.75,
        dpr: 2.8125,
        colorAt: (t) => Color.lerp(Colors.cyan, Colors.purple, t)!,
        joinBatch: joins,
      );
      joins.draw(canvas);

      final picture = recorder.endRecording();
      picture.dispose();
    });

    test('cubic spline samplers preserve endpoints and subdivision counts', () {
      const control = [
        Offset(0, 10),
        Offset(20, 30),
        Offset(40, 5),
        Offset(60, 25),
      ];

      final smooth =
          sampleSmoothCubicPoints(control, subdivisionsPerSegment: 5);
      expect(smooth.first, control.first);
      expect(smooth.last, control.last);
      expect(smooth.length, 1 + (control.length - 1) * 5);

      final mono =
          sampleMonotoneCubicPoints(control, subdivisionsPerSegment: 4);
      expect(mono.first, control.first);
      expect(mono.last, control.last);
      expect(mono.length, 1 + (control.length - 1) * 4);
    });
  });
}
