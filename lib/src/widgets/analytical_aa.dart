// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Analytical 256-level Signed-Distance-Field (SDF) sprite atlas for circles
/// and rings.
///
/// On Impeller Vulkan (Android), `Canvas.drawCircle` tessellates small circles
/// into low-poly triangle fans with 4× MSAA (only 5 coverage levels), producing
/// visible octagons and stair-stepping beads. Rendering every dot, pearl, star,
/// and ring via a single batched `Canvas.drawAtlas` call against a 128×128
/// analytical SDF texture with `FilterQuality.medium` delivers true 256-level
/// subpixel anti-aliasing on every GPU while reducing hundreds of draw calls
/// into one.
class AnalyticalCircleAtlas {
  AnalyticalCircleAtlas._();

  static const int _tileSize = 128;
  static const int _tileCount = 3;
  static const int _atlasWidth = _tileSize * _tileCount;
  static const int _atlasHeight = _tileSize;
  static const double _tileCenter = _tileSize * 0.5;

  /// Canonical radius (in texture pixels) of the SDF disc/ring inside each
  /// 128×128 tile, leaving 12px of zero-alpha padding to prevent edge bleeding.
  static const double canonicalRadius = 52.0;

  /// Source rectangle for the analytical SDF solid disc tile.
  static const Rect solidDiscRect = Rect.fromLTWH(
    0,
    0,
    _tileSize * 1.0,
    _tileSize * 1.0,
  );

  /// Source rectangle for the analytical SDF medium ring tile.
  static const Rect mediumRingRect = Rect.fromLTWH(
    _tileSize * 1.0,
    0,
    _tileSize * 1.0,
    _tileSize * 1.0,
  );

  /// Source rectangle for the analytical SDF fine hairline ring tile.
  static const Rect fineRingRect = Rect.fromLTWH(
    _tileSize * 2.0,
    0,
    _tileSize * 1.0,
    _tileSize * 1.0,
  );

  /// Fires once when the SDF sprite sheet finishes decoding so active painters
  /// upgrade immediately from frame-0 fallback to 256-level analytical SDF.
  static final ChangeNotifier readyNotifier = _AtlasReadyNotifier();

  static ui.Image? _image;
  static bool _isInitializing = false;

  /// Returns the decoded SDF atlas image, or `null` if still decoding on frame 0.
  static ui.Image? get image {
    if (_image == null && !_isInitializing) {
      _initialize();
    }
    return _image;
  }

  /// Triggers eager initialization of the SDF atlas (safe to call repeatedly).
  static void ensureInitialized() {
    if (_image == null && !_isInitializing) {
      _initialize();
    }
  }

  static void _initialize() {
    _isInitializing = true;
    final pixels = Uint8List(_atlasWidth * _atlasHeight * 4);

    // Smoothstep coverage over a 1.5-texel analytical transition band so both
    // magnified and heavily minified (2dp..40dp) circles stay razor-sharp
    // without ringing or octagon facets.
    double smoothstep(double edge0, double edge1, double x) {
      final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
      return t * t * (3.0 - 2.0 * t);
    }

    void writeTile(int tileIndex, double Function(double dist) coverageFn) {
      final xOffset = tileIndex * _tileSize;
      for (var y = 0; y < _tileSize; y++) {
        final dy = (y + 0.5) - _tileCenter;
        final rowBase = y * _atlasWidth;
        for (var x = 0; x < _tileSize; x++) {
          final dx = (x + 0.5) - _tileCenter;
          final dist = math.sqrt(dx * dx + dy * dy);
          final cov = coverageFn(dist).clamp(0.0, 1.0);
          if (cov <= 0.0) continue;
          // Premultiplied white RGBA8888: (a, a, a, a)
          final a = (cov * 255.0).round().clamp(0, 255);
          final idx = (rowBase + xOffset + x) * 4;
          pixels[idx] = a;
          pixels[idx + 1] = a;
          pixels[idx + 2] = a;
          pixels[idx + 3] = a;
        }
      }
    }

    // Tile 0: Analytical SDF solid circle (r = 52px).
    writeTile(
        0,
        (d) =>
            1.0 - smoothstep(canonicalRadius - 1.2, canonicalRadius + 1.2, d));

    // Tile 1: Analytical SDF medium ring (outer = 52px, inner = 36px).
    writeTile(1, (d) {
      final outer =
          1.0 - smoothstep(canonicalRadius - 1.2, canonicalRadius + 1.2, d);
      final inner = smoothstep(36.0 - 1.2, 36.0 + 1.2, d);
      return outer * inner;
    });

    // Tile 2: Analytical SDF fine hairline ring (outer = 52px, inner = 40px).
    writeTile(2, (d) {
      final outer =
          1.0 - smoothstep(canonicalRadius - 1.2, canonicalRadius + 1.2, d);
      final inner = smoothstep(40.0 - 1.2, 40.0 + 1.2, d);
      return outer * inner;
    });

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      _atlasWidth,
      _atlasHeight,
      ui.PixelFormat.rgba8888,
      (img) {
        if (!completer.isCompleted) {
          completer.complete(img);
        }
      },
    );

    unawaited(
      completer.future.then((img) {
        _image = img;
        (readyNotifier as _AtlasReadyNotifier).notify();
      }),
    );
  }
}

class _AtlasReadyNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Batches arbitrarily many analytical SDF circles and rings into a SINGLE
/// GPU `Canvas.drawAtlas` call with 256-level subpixel anti-aliasing.
class AnalyticalCircleBatch {
  // Raw engine buffers: RSTransform (scos, ssin, tx, ty), source rect (LTRB) and
  // ARGB color per sprite. Avoids three heap objects per circle on every frame.
  Float32List _transforms = Float32List(_initialCapacity * 4);
  Float32List _rects = Float32List(_initialCapacity * 4);
  Int32List _colors = Int32List(_initialCapacity);
  int _count = 0;

  static const int _initialCapacity = 32;

  // Fallback list used only on frame 0 before the 48KB atlas finishes decoding.
  final List<(double cx, double cy, double r, Color color, int kind)>
      _fallback = <(double, double, double, Color, int)>[];

  /// Queues a 256-level analytical solid disc centered at `(cx, cy)`.
  void addDisc(double cx, double cy, double radius, Color color) {
    if (radius <= 0.05) return;
    _add(cx, cy, radius, color, 0);
  }

  /// Queues a 256-level analytical ring centered at `(cx, cy)`.
  void addRing(
    double cx,
    double cy,
    double radius,
    Color color, {
    bool fine = true,
  }) {
    if (radius <= 0.1) return;
    _add(cx, cy, radius, color, fine ? 2 : 1);
  }

  /// Queues atlas tile [kind]: 0 = disc, 1 = medium ring, 2 = fine ring.
  void _add(double cx, double cy, double radius, Color color, int kind) {
    if (color.a <= 0.001) return;
    if (AnalyticalCircleAtlas.image == null) {
      _fallback.add((cx, cy, radius, color, kind));
      return;
    }
    if (_count == _colors.length) _grow();

    final scale = radius / AnalyticalCircleAtlas.canonicalRadius;
    final anchor = AnalyticalCircleAtlas._tileCenter * scale;
    final tile = switch (kind) {
      0 => AnalyticalCircleAtlas.solidDiscRect,
      1 => AnalyticalCircleAtlas.mediumRingRect,
      _ => AnalyticalCircleAtlas.fineRingRect,
    };
    final base = _count * 4;
    _transforms[base] = scale;
    _transforms[base + 1] = 0.0;
    _transforms[base + 2] = cx - anchor;
    _transforms[base + 3] = cy - anchor;
    _rects[base] = tile.left;
    _rects[base + 1] = tile.top;
    _rects[base + 2] = tile.right;
    _rects[base + 3] = tile.bottom;
    _colors[_count] = color.toARGB32();
    _count++;
  }

  void _grow() {
    final capacity = _colors.length * 2;
    _transforms = Float32List(capacity * 4)..setAll(0, _transforms);
    _rects = Float32List(capacity * 4)..setAll(0, _rects);
    _colors = Int32List(capacity)..setAll(0, _colors);
  }

  /// Flushes all queued circles and rings onto [canvas] in ONE GPU draw call.
  void draw(Canvas canvas) {
    final atlas = AnalyticalCircleAtlas.image;
    if (atlas != null && _count > 0) {
      canvas.drawRawAtlas(
        atlas,
        Float32List.sublistView(_transforms, 0, _count * 4),
        Float32List.sublistView(_rects, 0, _count * 4),
        Int32List.sublistView(_colors, 0, _count),
        BlendMode.modulate,
        null,
        Paint()
          ..isAntiAlias = true
          ..filterQuality = FilterQuality.medium,
      );
      return;
    }

    // Frame-0 synchronous fallback (e.g. first pump in widget tests).
    final fillPaint = Paint()..isAntiAlias = true;
    final ringPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;
    for (final (cx, cy, r, col, kind) in _fallback) {
      if (kind == 0) {
        fillPaint.color = col;
        canvas.drawCircle(Offset(cx, cy), r, fillPaint);
      } else {
        ringPaint
          ..color = col
          ..strokeWidth = kind == 2 ? math.max(0.8, r * 0.22) : r * 0.30;
        canvas.drawCircle(Offset(cx, cy), r, ringPaint);
      }
    }
  }
}

/// Reusable scratch buffers for [drawAnalyticalCurve] and
/// [drawAnalyticalPolyline] so 120fps animated curves avoid allocating new
/// typed-data arrays on every frame.
///
/// Safe because `ui.Vertices.raw` copies vertex buffers synchronously into
/// engine memory during construction.
class _VertexScratch {
  static Float32List _positions = Float32List(0);
  static Int32List _colors = Int32List(0);
  static Uint16List _indices = Uint16List(0);

  static Float32List positions(int count) {
    if (_positions.length < count) {
      _positions = Float32List(math.max(count, _positions.length * 2));
    }
    return Float32List.sublistView(_positions, 0, count);
  }

  static Int32List colors(int count) {
    if (_colors.length < count) {
      _colors = Int32List(math.max(count, _colors.length * 2));
    }
    return Int32List.sublistView(_colors, 0, count);
  }

  static Uint16List indices(int count) {
    if (_indices.length < count) {
      _indices = Uint16List(math.max(count, _indices.length * 2));
    }
    return Uint16List.sublistView(_indices, 0, count);
  }
}

/// Renders a smooth continuous curve with **256-level analytical GPU
/// vertex-alpha anti-aliasing** via a single `Canvas.drawVertices` call.
///
/// Unlike `Canvas.drawPath` on Impeller Vulkan (which relies on 4× MSAA with
/// only 5 coverage levels and causes visible diagonal stair-stepping), this
/// extrudes a 4-vertex cross-section with a `1.15` physical-pixel smooth alpha
/// skirt on both sides of the stroke, letting the GPU fragment interpolator
/// output continuous 8-bit edge coverage with zero blur and zero stair-steps.
void drawAnalyticalCurve({
  required Canvas canvas,
  required List<Offset> points,
  required double strokeWidth,
  required double dpr,
  required Color Function(double t) colorAt,
  double aaPixels = 1.15,
  AnalyticalCircleBatch? capBatch,
}) {
  final n = points.length;
  if (n < 2 || strokeWidth <= 0.0) return;

  final safeDpr = dpr > 0 ? dpr : 1.0;
  final aa = aaPixels / safeDpr;
  final halfW = strokeWidth * 0.5;
  final innerHalf = math.max(0.0, halfW - aa * 0.35);
  final outerHalf = halfW + aa * 0.75;

  // 4 vertices per curve point:
  //   base+0: outer left  (alpha = 0, same RGB)
  //   base+1: inner left  (alpha = core)
  //   base+2: inner right (alpha = core)
  //   base+3: outer right (alpha = 0, same RGB)
  final positions = _VertexScratch.positions(n * 4 * 2);
  final colors = _VertexScratch.colors(n * 4);
  // 3 strips (left AA, solid core, right AA) × 2 triangles × 3 indices = 18 indices/seg
  final indices = _VertexScratch.indices((n - 1) * 18);

  double prevNx = 0.0;
  double prevNy = -1.0;

  for (var i = 0; i < n; i++) {
    final p = points[i];
    final t = i / (n - 1);

    // Compute smooth averaged tangent -> perpendicular unit normal.
    double tx = 0.0;
    double ty = 0.0;
    if (i == 0) {
      tx = points[1].dx - p.dx;
      ty = points[1].dy - p.dy;
    } else if (i == n - 1) {
      tx = p.dx - points[n - 2].dx;
      ty = p.dy - points[n - 2].dy;
    } else {
      final dx1 = p.dx - points[i - 1].dx;
      final dy1 = p.dy - points[i - 1].dy;
      final l1 = math.sqrt(dx1 * dx1 + dy1 * dy1);
      final dx2 = points[i + 1].dx - p.dx;
      final dy2 = points[i + 1].dy - p.dy;
      final l2 = math.sqrt(dx2 * dx2 + dy2 * dy2);
      if (l1 > 1e-6) {
        tx += dx1 / l1;
        ty += dy1 / l1;
      }
      if (l2 > 1e-6) {
        tx += dx2 / l2;
        ty += dy2 / l2;
      }
    }

    final len = math.sqrt(tx * tx + ty * ty);
    double nx;
    double ny;
    if (len > 1e-6) {
      nx = -ty / len;
      ny = tx / len;
      prevNx = nx;
      prevNy = ny;
    } else {
      nx = prevNx;
      ny = prevNy;
    }

    // Gentle miter compensation for bends (clamped to prevent spikes).
    var miter = 1.0;
    if (i > 0 && i < n - 1) {
      final dx2 = points[i + 1].dx - p.dx;
      final dy2 = points[i + 1].dy - p.dy;
      final l2 = math.sqrt(dx2 * dx2 + dy2 * dy2);
      if (l2 > 1e-6) {
        final sNx = -dy2 / l2;
        final sNy = dx2 / l2;
        final dot = (nx * sNx + ny * sNy).abs();
        if (dot > 0.45) {
          miter = math.min(1.45, 1.0 / dot);
        }
      }
    }

    final ox = nx * outerHalf * miter;
    final oy = ny * outerHalf * miter;
    final ix = nx * innerHalf * miter;
    final iy = ny * innerHalf * miter;

    final pBase = i * 8;
    positions[pBase] = p.dx - ox;
    positions[pBase + 1] = p.dy - oy;
    positions[pBase + 2] = p.dx - ix;
    positions[pBase + 3] = p.dy - iy;
    positions[pBase + 4] = p.dx + ix;
    positions[pBase + 5] = p.dy + iy;
    positions[pBase + 6] = p.dx + ox;
    positions[pBase + 7] = p.dy + oy;

    final col = colorAt(t);
    final coreArgb = col.toARGB32();
    // Same RGB with alpha = 0 so GPU interpolates pure alpha without dark halo!
    final edgeArgb = coreArgb & 0x00FFFFFF;

    final cBase = i * 4;
    colors[cBase] = edgeArgb;
    colors[cBase + 1] = coreArgb;
    colors[cBase + 2] = coreArgb;
    colors[cBase + 3] = edgeArgb;
  }

  var idx = 0;
  for (var i = 0; i < n - 1; i++) {
    final a = i * 4;
    final b = (i + 1) * 4;
    // Strip 0: outer-left -> inner-left (AA skirt)
    indices[idx++] = a;
    indices[idx++] = b;
    indices[idx++] = a + 1;
    indices[idx++] = a + 1;
    indices[idx++] = b;
    indices[idx++] = b + 1;
    // Strip 1: inner-left -> inner-right (solid core)
    indices[idx++] = a + 1;
    indices[idx++] = b + 1;
    indices[idx++] = a + 2;
    indices[idx++] = a + 2;
    indices[idx++] = b + 1;
    indices[idx++] = b + 2;
    // Strip 2: inner-right -> outer-right (AA skirt)
    indices[idx++] = a + 2;
    indices[idx++] = b + 2;
    indices[idx++] = a + 3;
    indices[idx++] = a + 3;
    indices[idx++] = b + 2;
    indices[idx++] = b + 3;
  }

  final vertices = ui.Vertices.raw(
    ui.VertexMode.triangles,
    positions,
    colors: colors,
    indices: indices,
  );
  canvas.drawVertices(vertices, BlendMode.dst, Paint());
  // The canvas keeps its own reference; free ours now instead of waiting for GC.
  vertices.dispose();

  // Optional crisp analytical rounded end caps.
  if (capBatch != null) {
    capBatch.addDisc(points.first.dx, points.first.dy, halfW, colorAt(0.0));
    capBatch.addDisc(points.last.dx, points.last.dy, halfW, colorAt(1.0));
  }
}

/// Renders sharp-cornered polylines (such as Acoustic ECG zig-zags) with
/// 256-level analytical vertex-alpha anti-aliased segments and silky SDF round
/// joins — eliminating both Impeller 4× MSAA diagonal stair-stepping and sharp
/// miter spikes.
void drawAnalyticalPolyline({
  required Canvas canvas,
  required List<Offset> points,
  required double strokeWidth,
  required double dpr,
  required Color Function(double t) colorAt,
  required AnalyticalCircleBatch joinBatch,
  double aaPixels = 1.15,
}) {
  final n = points.length;
  if (n < 2 || strokeWidth <= 0.0) return;

  final segCount = n - 1;
  final safeDpr = dpr > 0 ? dpr : 1.0;
  final aa = aaPixels / safeDpr;
  final halfW = strokeWidth * 0.5;
  final innerHalf = math.max(0.0, halfW - aa * 0.35);
  final outerHalf = halfW + aa * 0.75;

  // 8 vertices per independent segment (4 at start, 4 at end), 18 indices/seg.
  final positions = _VertexScratch.positions(segCount * 8 * 2);
  final colors = _VertexScratch.colors(segCount * 8);
  final indices = _VertexScratch.indices(segCount * 18);

  var idx = 0;
  for (var i = 0; i < segCount; i++) {
    final p0 = points[i];
    final p1 = points[i + 1];
    final dx = p1.dx - p0.dx;
    final dy = p1.dy - p0.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len <= 1e-6) continue;

    final nx = -dy / len;
    final ny = dx / len;
    final ox = nx * outerHalf;
    final oy = ny * outerHalf;
    final ix = nx * innerHalf;
    final iy = ny * innerHalf;

    final t0 = i / segCount;
    final t1 = (i + 1) / segCount;
    final c0 = colorAt(t0);
    final c1 = colorAt(t1);
    final core0 = c0.toARGB32();
    final edge0 = core0 & 0x00FFFFFF;
    final core1 = c1.toARGB32();
    final edge1 = core1 & 0x00FFFFFF;

    final vBase = i * 8;
    final pBase = vBase * 2;
    // Start 4 verts
    positions[pBase] = p0.dx - ox;
    positions[pBase + 1] = p0.dy - oy;
    positions[pBase + 2] = p0.dx - ix;
    positions[pBase + 3] = p0.dy - iy;
    positions[pBase + 4] = p0.dx + ix;
    positions[pBase + 5] = p0.dy + iy;
    positions[pBase + 6] = p0.dx + ox;
    positions[pBase + 7] = p0.dy + oy;
    // End 4 verts
    positions[pBase + 8] = p1.dx - ox;
    positions[pBase + 9] = p1.dy - oy;
    positions[pBase + 10] = p1.dx - ix;
    positions[pBase + 11] = p1.dy - iy;
    positions[pBase + 12] = p1.dx + ix;
    positions[pBase + 13] = p1.dy + iy;
    positions[pBase + 14] = p1.dx + ox;
    positions[pBase + 15] = p1.dy + oy;

    colors[vBase] = edge0;
    colors[vBase + 1] = core0;
    colors[vBase + 2] = core0;
    colors[vBase + 3] = edge0;
    colors[vBase + 4] = edge1;
    colors[vBase + 5] = core1;
    colors[vBase + 6] = core1;
    colors[vBase + 7] = edge1;

    final a = vBase;
    final b = vBase + 4;
    indices[idx++] = a;
    indices[idx++] = b;
    indices[idx++] = a + 1;
    indices[idx++] = a + 1;
    indices[idx++] = b;
    indices[idx++] = b + 1;
    indices[idx++] = a + 1;
    indices[idx++] = b + 1;
    indices[idx++] = a + 2;
    indices[idx++] = a + 2;
    indices[idx++] = b + 1;
    indices[idx++] = b + 2;
    indices[idx++] = a + 2;
    indices[idx++] = b + 2;
    indices[idx++] = a + 3;
    indices[idx++] = a + 3;
    indices[idx++] = b + 2;
    indices[idx++] = b + 3;

    // Silky analytical SDF round join at each vertex.
    joinBatch.addDisc(p0.dx, p0.dy, halfW, c0);
  }
  joinBatch.addDisc(points.last.dx, points.last.dy, halfW, colorAt(1.0));

  if (idx == 0) return;
  final vertices = ui.Vertices.raw(
    ui.VertexMode.triangles,
    positions,
    colors: colors,
    indices: idx == indices.length
        ? indices
        : Uint16List.sublistView(indices, 0, idx),
  );
  canvas.drawVertices(vertices, BlendMode.dst, Paint());
  // The canvas keeps its own reference; free ours now instead of waiting for GC.
  vertices.dispose();
}

/// Evaluates points densely along a Catmull-Rom cubic Bezier spline so
/// [drawAnalyticalCurve] renders mathematically C²-smooth curves with 256-level
/// analytical anti-aliasing.
List<Offset> sampleSmoothCubicPoints(
  List<Offset> controlPoints, {
  int subdivisionsPerSegment = 6,
}) {
  final n = controlPoints.length;
  if (n <= 2) return controlPoints;

  final out = <Offset>[controlPoints.first];
  for (var i = 0; i < n - 1; i++) {
    final p0 = i == 0 ? controlPoints[0] : controlPoints[i - 1];
    final p1 = controlPoints[i];
    final p2 = controlPoints[i + 1];
    final p3 = i + 2 < n ? controlPoints[i + 2] : controlPoints.last;

    final cp1x = p1.dx + (p2.dx - p0.dx) / 6.0;
    final cp1y = p1.dy + (p2.dy - p0.dy) / 6.0;
    final cp2x = p2.dx - (p3.dx - p1.dx) / 6.0;
    final cp2y = p2.dy - (p3.dy - p1.dy) / 6.0;

    for (var s = 1; s <= subdivisionsPerSegment; s++) {
      final t = s / subdivisionsPerSegment;
      final mt = 1.0 - t;
      final mt2 = mt * mt;
      final t2 = t * t;
      final x = mt2 * mt * p1.dx +
          3.0 * mt2 * t * cp1x +
          3.0 * mt * t2 * cp2x +
          t2 * t * p2.dx;
      final y = mt2 * mt * p1.dy +
          3.0 * mt2 * t * cp1y +
          3.0 * mt * t2 * cp2y +
          t2 * t * p2.dy;
      out.add(Offset(x, y));
    }
  }
  return out;
}

/// Evaluates points densely along a monotone cubic Hermite spline (Fritsch-Carlson)
/// for overshoot-free curves like Aurora and Liquid Ribbon.
List<Offset> sampleMonotoneCubicPoints(
  List<Offset> points, {
  int subdivisionsPerSegment = 6,
}) {
  final n = points.length;
  if (n <= 2) return points;

  final dx = List<double>.filled(n - 1, 0.0);
  final dy = List<double>.filled(n - 1, 0.0);
  final slopes = List<double>.filled(n - 1, 0.0);
  for (var i = 0; i < n - 1; i++) {
    dx[i] = points[i + 1].dx - points[i].dx;
    dy[i] = points[i + 1].dy - points[i].dy;
    slopes[i] = dx[i].abs() > 1e-6 ? dy[i] / dx[i] : 0.0;
  }

  final tangents = List<double>.filled(n, 0.0);
  tangents[0] = slopes[0];
  tangents[n - 1] = slopes[n - 2];

  for (var i = 1; i < n - 1; i++) {
    if (slopes[i - 1] * slopes[i] <= 0) {
      tangents[i] = 0.0;
    } else {
      tangents[i] = (slopes[i - 1] + slopes[i]) * 0.5;
    }
  }

  for (var i = 0; i < n - 1; i++) {
    if (slopes[i].abs() < 1e-6) {
      tangents[i] = 0.0;
      tangents[i + 1] = 0.0;
    } else {
      final a = tangents[i] / slopes[i];
      final b = tangents[i + 1] / slopes[i];
      final h = math.sqrt(a * a + b * b);
      if (h > 3.0) {
        final tau = 3.0 / h;
        tangents[i] = tau * a * slopes[i];
        tangents[i + 1] = tau * b * slopes[i];
      }
    }
  }

  final out = <Offset>[points.first];
  for (var i = 0; i < n - 1; i++) {
    final p1 = points[i];
    final p2 = points[i + 1];
    final step = dx[i] / 3.0;
    final cp1x = p1.dx + step;
    final cp1y = p1.dy + tangents[i] * step;
    final cp2x = p2.dx - step;
    final cp2y = p2.dy - tangents[i + 1] * step;

    for (var s = 1; s <= subdivisionsPerSegment; s++) {
      final t = s / subdivisionsPerSegment;
      final mt = 1.0 - t;
      final mt2 = mt * mt;
      final t2 = t * t;
      final x = mt2 * mt * p1.dx +
          3.0 * mt2 * t * cp1x +
          3.0 * mt * t2 * cp2x +
          t2 * t * p2.dx;
      final y = mt2 * mt * p1.dy +
          3.0 * mt2 * t * cp1y +
          3.0 * mt * t2 * cp2y +
          t2 * t * p2.dy;
      out.add(Offset(x, y));
    }
  }
  return out;
}
