import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/palette.dart';
import '../game/customer.dart';
import '../game/matching_engine.dart';
import '../game/recipe.dart';
import 'customer_art.dart';
import 'pizza_art.dart';
import 'sketch.dart';

enum Pic {
  play,
  home,
  gear,
  bulb,
  music,
  speaker,
  voice,
  buzz,
  hand,
  tap,
  back,
  next,
  replay,
  map,
  heart,
  check,
  cross,
  plus,
  lock,
  star,
  starEmpty,
  coin,
  memory,
  chef,
  oven,
  bin,
  save,
  undo,
  friends,
  lid,
  sun,
  moon,
  auto,
  download,
}

/// Hand-drawn icons, around (0,0) within ±50.
abstract final class IconArt {
  static void paint(Canvas c, Pic pic) {
    final s = Sketch(c, line: 5);
    const w = Palette.white;
    Path p() => Path();
    switch (pic) {
      case Pic.play:
        s.shape(
          poly(const [Offset(-26, -38), Offset(40, 0), Offset(-26, 38)]),
          w,
          crayon: false,
        );
      case Pic.next || Pic.back:
        s.at(
          Offset.zero,
          () => s.shape(
            poly(const [
              Offset(-38, -13),
              Offset(2, -13),
              Offset(2, -38),
              Offset(42, 0),
              Offset(2, 38),
              Offset(2, 13),
              Offset(-38, 13),
            ]),
            w,
            crayon: false,
          ),
          sx: pic == Pic.back ? -1 : 1,
          sy: 1,
        );
      case Pic.home:
        s.shape(
          poly(const [
            Offset(-27, -4),
            Offset(27, -4),
            Offset(27, 38),
            Offset(-27, 38),
          ]),
          w,
          crayon: false,
        );
        s.shape(
          poly(const [Offset(-44, 0), Offset(0, -42), Offset(44, 0)]),
          Palette.tomato,
        );
        s.box(const Rect.fromLTRB(-9, 12, 9, 38), 5, Palette.wood, width: 4);
      case Pic.gear:
        final g = p();
        for (var i = 0; i < 32; i++) {
          final o = Offset.fromDirection(
            i * pi / 16,
            (i ~/ 2).isEven ? 42 : 31,
          );
          i == 0 ? g.moveTo(o.dx, o.dy) : g.lineTo(o.dx, o.dy);
        }
        s.shape(g..close(), w, crayon: false, wobble: .5);
        s.oval(Offset.zero, 13, 13, Palette.sky);
      case Pic.bulb:
        for (var i = 0; i < 5; i++) {
          final d = Offset.fromDirection(pi + i * pi / 4);
          s.stroke(
            poly([
              d * 38 + const Offset(0, -8),
              d * 47 + const Offset(0, -8),
            ], close: false),
            color: w,
            width: 6,
          );
        }
        s.shape(
          p()
            ..moveTo(-11, 22)
            ..cubicTo(-12, 6, -28, 4, -28, -12)
            ..cubicTo(-28, -46, 28, -46, 28, -12)
            ..cubicTo(28, 4, 12, 6, 11, 22)
            ..close(),
          const Color(0xFFFFE94A),
        );
        s.box(const Rect.fromLTRB(-12, 22, 12, 41), 6, const Color(0xFFB9C4E6));
      case Pic.music:
        s.stroke(
          poly(const [
            Offset(-16, 24),
            Offset(-16, -30),
            Offset(30, -38),
            Offset(30, 16),
          ], close: false),
          width: 16,
        );
        s.stroke(
          poly(const [
            Offset(-16, 24),
            Offset(-16, -30),
            Offset(30, -38),
            Offset(30, 16),
          ], close: false),
          color: w,
          width: 8,
        );
        s.oval(const Offset(-26, 26), 15, 12, w);
        s.oval(const Offset(20, 18), 15, 12, w);
      case Pic.speaker:
        s.shape(
          poly(const [
            Offset(-40, -14),
            Offset(-20, -14),
            Offset(4, -36),
            Offset(4, 36),
            Offset(-20, 14),
            Offset(-40, 14),
          ]),
          w,
          crayon: false,
        );
        s.stroke(
          curve(
            const Offset(17, -14),
            const Offset(27, 0),
            const Offset(17, 14),
          ),
          color: w,
          width: 7,
        );
        s.stroke(
          curve(
            const Offset(29, -26),
            const Offset(48, 0),
            const Offset(29, 26),
          ),
          color: w,
          width: 7,
        );
      case Pic.voice:
        s.at(
          const Offset(-6, 6),
          () => s.shape(
            p()
              ..addOval(const Rect.fromLTRB(-38, -38, 42, 26))
              ..moveTo(-22, 14)
              ..lineTo(-30, 40)
              ..lineTo(2, 24)
              ..close(),
            w,
            crayon: false,
          ),
        );
        s.shape(
          p()
            ..moveTo(-20, -6)
            ..quadraticBezierTo(-4, 2, 14, -6)
            ..quadraticBezierTo(-2, 26, -20, -6)
            ..close(),
          Palette.tomato,
          width: 4,
        );
      case Pic.buzz:
        s.box(const Rect.fromLTRB(-19, -36, 19, 36), 9, w);
        s.box(const Rect.fromLTRB(-11, -26, 11, 18), 3, Palette.sky, width: 3);
        for (final x in const [-1.0, 1.0]) {
          s.stroke(
            poly([
              Offset(x * 31, -16),
              Offset(x * 38, -6),
              Offset(x * 31, 4),
              Offset(x * 38, 14),
            ], close: false),
            color: w,
            width: 6,
          );
        }
      case Pic.hand || Pic.tap:
        if (pic == Pic.tap) {
          for (final r in const [20.0, 31.0]) {
            s.stroke(
              p()..addArc(
                Rect.fromCircle(center: const Offset(-8, -24), radius: r),
                pi * .95,
                pi * 1.1,
              ),
              color: w,
              width: 5,
            );
          }
        }
        s.shape(
          p()
            ..moveTo(-17, 12)
            ..lineTo(-17, -26)
            ..quadraticBezierTo(-8, -42, 1, -26)
            ..lineTo(1, -6)
            ..quadraticBezierTo(10, -16, 17, -3)
            ..quadraticBezierTo(26, -10, 32, 4)
            ..cubicTo(40, 36, 22, 46, 6, 46)
            ..cubicTo(-18, 46, -26, 34, -40, 16)
            ..quadraticBezierTo(-34, 2, -17, 12)
            ..close(),
          const Color(0xFFFFE3C2),
        );
      case Pic.replay:
        s.stroke(
          p()..addArc(Rect.fromCircle(center: Offset.zero, radius: 27), -.6, 5),
          width: 19,
        );
        s.stroke(
          p()..addArc(Rect.fromCircle(center: Offset.zero, radius: 27), -.6, 5),
          color: w,
          width: 10,
        );
        s.shape(
          poly(const [Offset(8, -18), Offset(44, -32), Offset(38, 6)]),
          w,
          crayon: false,
        );
      case Pic.map:
        for (final (i, col) in const [
          Palette.basil,
          Palette.cheese,
          Palette.sky,
        ].indexed) {
          final x = -39.0 + i * 26, d = i.isEven ? 0.0 : 9.0;
          s.shape(
            poly([
              Offset(x, -30 + d),
              Offset(x + 26, -21 - d),
              Offset(x + 26, 37 - d),
              Offset(x, 28 + d),
            ]),
            col,
          );
        }
        s.shape(
          heartPath(15).shift(const Offset(2, -14)),
          Palette.tomato,
          width: 4,
        );
      case Pic.heart:
        s.shape(heartPath(37).shift(const Offset(0, 3)), Palette.tomato);
        s.oval(const Offset(-15, -13), 7, 5, w, ink: false, shade: false);
      case Pic.check:
        const l = [Offset(-27, 2), Offset(-7, 23), Offset(30, -22)];
        s.stroke(poly(l, close: false), width: 25);
        s.stroke(poly(l, close: false), color: w, width: 15);
      case Pic.cross || Pic.plus:
        s.at(Offset.zero, () {
          for (final (col, wide) in [
            (Palette.ink, 26.0),
            (pic == Pic.cross ? Palette.tomato : w, 16.0),
          ]) {
            s.stroke(
              poly(const [Offset(-30, 0), Offset(30, 0)], close: false),
              color: col,
              width: wide,
            );
            s.stroke(
              poly(const [Offset(0, -30), Offset(0, 30)], close: false),
              color: col,
              width: wide,
            );
          }
        }, turn: pic == Pic.cross ? pi / 4 : 0);
      case Pic.lock:
        s.stroke(
          p()..addArc(const Rect.fromLTRB(-18, -40, 18, 6), pi, pi),
          width: 17,
        );
        s.stroke(
          p()..addArc(const Rect.fromLTRB(-18, -40, 18, 6), pi, pi),
          color: const Color(0xFFDDE4F7),
          width: 8,
        );
        s.box(const Rect.fromLTRB(-29, -14, 29, 34), 10, Palette.cheese);
        s.dot(const Offset(0, 6), 7, Palette.ink);
        s.stroke(poly(const [Offset(0, 8), Offset(0, 19)], close: false));
      case Pic.star || Pic.starEmpty:
        final empty = pic == Pic.starEmpty;
        s.shape(
          starPath(44, inner: .52).shift(const Offset(0, 3)),
          empty ? const Color(0xFFE6D3B8) : const Color(0xFFFFD21F),
          crayon: !empty,
        );
        if (!empty) {
          s.oval(const Offset(-11, -8), 6, 4, w, ink: false, shade: false);
        }
      case Pic.coin:
        s.oval(Offset.zero, 39, 39, const Color(0xFFFFB703));
        s.oval(Offset.zero, 28, 28, const Color(0xFFFFDC4A), width: 3);
        s.shape(
          poly(const [Offset(-13, -11), Offset(13, -11), Offset(0, 17)]),
          Palette.tomato,
          width: 3,
        );
      case Pic.memory:
        s.oval(Offset.zero, 44, 29, w);
        s.oval(Offset.zero, 19, 19, Palette.grape);
        s.dot(Offset.zero, 9, Palette.ink);
        s.dot(const Offset(6, -6), 5, w);
      case Pic.chef:
        s.shape(
          p()
            ..moveTo(-25, 36)
            ..lineTo(-27, 4)
            ..cubicTo(-56, -6, -40, -40, -18, -30)
            ..cubicTo(-10, -50, 10, -50, 18, -30)
            ..cubicTo(40, -40, 56, -6, 27, 4)
            ..lineTo(25, 36)
            ..close(),
          w,
          crayon: false,
        );
        s.stroke(
          curve(
            const Offset(-25, 22),
            const Offset(0, 28),
            const Offset(25, 22),
          ),
          color: Palette.tomato,
          width: 8,
        );
      case Pic.oven:
        s.box(const Rect.fromLTRB(-40, -36, 40, 38), 10, w, shade: false);
        s.box(
          const Rect.fromLTRB(-28, -12, 28, 28),
          8,
          const Color(0xFF63343B),
        );
        s.shape(
          p()
            ..moveTo(-17, 27)
            ..quadraticBezierTo(-20, 6, -5, -6)
            ..quadraticBezierTo(-2, 6, 6, 2)
            ..quadraticBezierTo(22, 12, 15, 27)
            ..close(),
          const Color(0xFFFF9A1F),
          width: 3,
        );
        for (final x in const [-22.0, 0.0, 22.0]) {
          s.dot(Offset(x, -24), 5, Palette.tomato);
        }
      case Pic.bin:
        s.shape(
          poly(const [
            Offset(-25, -20),
            Offset(25, -20),
            Offset(19, 39),
            Offset(-19, 39),
          ]),
          w,
          crayon: false,
        );
        s.box(const Rect.fromLTRB(-33, -32, 33, -19), 5, w);
        for (final x in const [-9.0, 9.0]) {
          s.stroke(
            poly([Offset(x, -8), Offset(x * .8, 26)], close: false),
            width: 4,
          );
        }
      case Pic.save:
        s.shape(heartPath(37).shift(const Offset(0, 3)), w, crayon: false);
        s.stroke(
          poly(const [Offset(0, -10), Offset(0, 18)], close: false),
          color: Palette.tomato,
          width: 8,
        );
        s.stroke(
          poly(const [Offset(-14, 4), Offset(14, 4)], close: false),
          color: Palette.tomato,
          width: 8,
        );
      case Pic.undo:
        final a = p()
          ..moveTo(-20, -14)
          ..cubicTo(40, -30, 46, 32, -6, 30);
        s.stroke(a, width: 19);
        s.stroke(a, color: w, width: 10);
        s.shape(
          poly(const [Offset(-44, -10), Offset(-14, -36), Offset(-10, 8)]),
          w,
          crayon: false,
        );
      case Pic.friends:
        c.save();
        c.clipRect(const Rect.fromLTRB(-52, -52, 52, 50));
        c.translate(0, 116);
        c.scale(.43);
        paintCustomer(c, Customer.bear);
        c.restore();
      case Pic.lid:
        s.shape(
          p()
            ..moveTo(-42, 22)
            ..cubicTo(-40, -42, 40, -42, 42, 22)
            ..close(),
          const Color(0xFFB9D4F2),
        );
        s.oval(const Offset(0, -30), 8, 8, Palette.cheese);
        s.box(const Rect.fromLTRB(-47, 20, 47, 32), 6, const Color(0xFF8FB2DC));
        s.stroke(
          curve(
            const Offset(-26, 6),
            const Offset(-24, -14),
            const Offset(-8, -18),
          ),
          color: w,
          width: 6,
        );
      case Pic.sun:
        for (var i = 0; i < 8; i++) {
          final d = Offset.fromDirection(i * pi / 4);
          s.stroke(
            poly([d * 28, d * 44], close: false),
            color: const Color(0xFFFFE04A),
            width: 7,
          );
        }
        s.oval(Offset.zero, 20, 20, const Color(0xFFFFE04A));
      case Pic.moon:
        s.shape(moonPath(38), const Color(0xFFFFE9A0), crayon: false);
      case Pic.auto:
        // Half day, half night.
        final disc = Path()
          ..addOval(Rect.fromCircle(center: Offset.zero, radius: 38));
        Path half(Rect r) =>
            Path.combine(PathOperation.intersect, disc, Path()..addRect(r));
        s.shape(
          half(const Rect.fromLTRB(-40, -40, 0, 40)),
          const Color(0xFFFFE04A),
          crayon: false,
        );
        s.shape(
          half(const Rect.fromLTRB(0, -40, 40, 40)),
          const Color(0xFF3E4C86),
          crayon: false,
        );
        s.dot(const Offset(14, -10), 4, w);
        s.dot(const Offset(20, 10), 3, w);
      case Pic.download:
        s.shape(
          poly(const [
            Offset(-13, -42),
            Offset(13, -42),
            Offset(13, -8),
            Offset(34, -8),
            Offset(0, 24),
            Offset(-34, -8),
            Offset(-13, -8),
          ]),
          w,
          crayon: false,
        );
        s.box(const Rect.fromLTRB(-36, 31, 36, 45), 7, w);
    }
  }
}

class PicView extends StatelessWidget {
  const PicView(this.pic, {super.key, this.size});
  final Pic pic;
  final double? size;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: size == null ? Size.infinite : Size.square(size!),
      painter: _PicPainter(pic),
    ),
  );
}

class _PicPainter extends CustomPainter {
  _PicPainter(this.pic);
  final Pic pic;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 104);
    IconArt.paint(canvas, pic);
  }

  @override
  bool shouldRepaint(_PicPainter old) => old.pic != pic;
}

/// Says in a picture what is wrong with a pizza: an extra topping is crossed
/// out, a missing one has a plus, anything else shows the base that was asked for.
class WhyView extends StatelessWidget {
  const WhyView(this.why, this.wanted, {super.key});
  final Mismatch why;
  final Recipe wanted;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Palette.white,
      shape: BoxShape.circle,
      border: Border.all(color: Palette.ink, width: 5),
    ),
    padding: const EdgeInsets.all(9),
    child: switch (why.kind) {
      MismatchKind.extraTopping => CrossedOut(ToppingView(why.topping!)),
      MismatchKind.missingTopping => Stack(
        children: [
          Positioned.fill(child: ToppingView(why.topping!)),
          const Align(
            alignment: Alignment.bottomRight,
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: .5,
              child: _GreenPlus(),
            ),
          ),
        ],
      ),
      MismatchKind.halves => const CrossedOut(PicView(Pic.starEmpty)),
      _ => PizzaView(wanted.plain),
    },
  );
}

class CrossedOut extends StatelessWidget {
  const CrossedOut(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned.fill(child: CustomPaint(painter: _Slash())),
    ],
  );
}

class _Slash extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide;
    final s = Sketch(canvas);
    final ring = Path()
      ..addOval(
        Rect.fromCircle(center: size.center(Offset.zero), radius: u * .46),
      );
    s.stroke(ring, color: Palette.tomato, width: u * .09);
    s.stroke(
      poly([
        Offset(size.width / 2 - u * .32, size.height / 2 + u * .32),
        Offset(size.width / 2 + u * .32, size.height / 2 - u * .32),
      ], close: false),
      color: Palette.tomato,
      width: u * .09,
    );
  }

  @override
  bool shouldRepaint(_Slash old) => false;
}

class _GreenPlus extends StatelessWidget {
  const _GreenPlus();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(color: Palette.basil, shape: BoxShape.circle),
    child: PicView(Pic.plus),
  );
}
