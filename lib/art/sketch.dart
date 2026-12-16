import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/palette.dart';

/// The one brush every drawing uses: wobbly double ink line, bright fill,
/// side shade and crayon strokes. Keeps all the art in a single style.
class Sketch {
  Sketch(this.canvas, {this.line = 5, this.frame = 0, this.cacheKey});

  final Canvas canvas;
  final double line;

  /// Which of the slightly different line drawings to use ("boiling" line).
  final int frame;

  /// Set for things redrawn every frame; paths are then kept between frames.
  final String? cacheKey;

  int _n = 0;
  static final _cache = <String, (Path, Path)>{};

  void shape(
    Path path,
    Color fill, {
    bool ink = true,
    bool shade = true,
    bool crayon = true,
    double wobble = 1.5,
    Color inkColor = Palette.ink,
    double? width,
  }) {
    final (a, b) = _lines(path, wobble);
    final box = a.getBounds();
    if (shade) {
      canvas.drawPath(a, Paint()..color = darker(fill));
      canvas
        ..save()
        ..clipPath(a);
      final d = min(box.width, box.height).clamp(0, 260) * .07;
      canvas.drawPath(a.shift(Offset(-d, -d)), Paint()..color = fill);
      if (crayon) _crayon(box, fill);
      canvas.restore();
    } else {
      canvas.drawPath(a, Paint()..color = fill);
    }
    if (ink) {
      final w = width ?? line;
      canvas.drawPath(a, _pen(inkColor, w));
      canvas.drawPath(b, _pen(inkColor.withValues(alpha: .45), w * .5));
    }
  }

  void stroke(Path path, {Color color = Palette.ink, double? width, double wobble = 1}) {
    canvas.drawPath(_lines(path, wobble).$1, _pen(color, width ?? line));
  }

  void oval(Offset c, double rx, double ry, Color fill, {bool ink = true, bool shade = true, double? width, double wobble = 1.5}) => shape(
    Path()..addOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2)),
    fill,
    ink: ink,
    shade: shade,
    crayon: shade,
    width: width,
    wobble: wobble,
  );

  void box(Rect r, double radius, Color fill, {bool ink = true, bool shade = true, double? width}) => shape(
    Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius))),
    fill,
    ink: ink,
    shade: shade,
    width: width,
  );

  void dot(Offset c, double r, Color color) =>
      canvas.drawCircle(c, r, Paint()..color = color);

  void shadow(Offset c, double rx, double ry) => canvas.drawOval(
    Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
    Paint()
      ..color = const Color(0x33602A1A)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
  );

  /// Runs [draw] moved, turned and scaled.
  void at(Offset o, void Function() draw, {double turn = 0, double sx = 1, double? sy}) {
    canvas
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(turn)
      ..scale(sx, sy ?? sx);
    draw();
    canvas.restore();
  }

  static Paint _pen(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  void _crayon(Rect box, Color fill) {
    final pen = _pen(lighter(fill, .5).withValues(alpha: .28), max(2, box.shortestSide * .035));
    final gap = max(9.0, box.shortestSide * .13);
    for (var x = box.left - box.height * .5; x < box.right; x += gap) {
      canvas.drawLine(Offset(x, box.bottom), Offset(x + box.height * .5, box.top), pen);
    }
  }

  (Path, Path) _lines(Path p, double amp) {
    final i = _n++;
    (Path, Path) make() => (
      wobbly(p, i * 31 + frame * 977, amp),
      wobbly(p, i * 31 + frame * 977 + 13, amp * 1.6),
    );
    if (cacheKey == null) return make();
    return _cache['$cacheKey/$i/$frame'] ??= make();
  }

  static Path wobbly(Path src, int seed, double amp) {
    final rng = Random(seed);
    final out = Path()..fillType = src.fillType;
    for (final m in src.computeMetrics()) {
      final n = (m.length / (m.length < 160 ? 9 : 17)).ceil().clamp(6, 400);
      final pts = <Offset>[
        for (var i = 0; i < (m.isClosed ? n : n + 1); i++)
          if (m.getTangentForOffset(min(m.length, m.length * i / n)) case final t?)
            t.position + Offset(-t.vector.dy, t.vector.dx) * (rng.nextDouble() * 2 - 1) * amp,
      ];
      if (pts.length < 2) continue;
      Offset mid(int i) => (pts[i % pts.length] + pts[(i + 1) % pts.length]) / 2;
      if (m.isClosed) {
        out.moveTo(mid(0).dx, mid(0).dy);
        for (var i = 1; i <= pts.length; i++) {
          final p = pts[i % pts.length], q = mid(i);
          out.quadraticBezierTo(p.dx, p.dy, q.dx, q.dy);
        }
        out.close();
      } else {
        out.moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length - 1; i++) {
          final q = mid(i);
          out.quadraticBezierTo(pts[i].dx, pts[i].dy, q.dx, q.dy);
        }
        out.lineTo(pts.last.dx, pts.last.dy);
      }
    }
    return out;
  }
}

/// Path through points; a tiny helper so drawings stay readable.
Path poly(List<Offset> pts, {bool close = true}) =>
    Path()..addPolygon(pts, close);

Path curve(Offset a, Offset c, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);

Path starPath(double r, {double inner = .5, int points = 5}) => poly([
  for (var i = 0; i < points * 2; i++)
    Offset.fromDirection(-pi / 2 + i * pi / points, i.isEven ? r : r * inner),
]);

/// A crescent, open to the right.
Path moonPath(double r) => Path.combine(
  PathOperation.difference,
  Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
  Path()
    ..addOval(Rect.fromCircle(center: Offset(r * .5, -r * .22), radius: r * .8)),
);

Path heartPath(double r) => Path()
  ..moveTo(0, r * .95)
  ..cubicTo(-r * 1.5, -r * .1, -r * .85, -r * 1.25, 0, -r * .5)
  ..cubicTo(r * .85, -r * 1.25, r * 1.5, -r * .1, 0, r * .95)
  ..close();

/// Records a drawing once so it can be replayed cheaply.
ui.Picture record(void Function(Canvas) draw) {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec));
  return rec.endRecording();
}
