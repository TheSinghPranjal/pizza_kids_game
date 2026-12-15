import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/palette.dart';
import '../game/recipe.dart';
import 'sketch.dart';

/// Draws pizzas in layers (crust, sauce, cheese, toppings) from a [Recipe].
/// Pizzas are drawn around (0,0) with radius 200.
abstract final class PizzaArt {
  static const radius = 200.0;
  static final _pictures = <String, ui.Picture>{};

  static void paint(Canvas canvas, Recipe r) {
    if (_pictures.length > 160) _pictures.remove(_pictures.keys.first);
    canvas.drawPicture(_pictures[r.code] ??= record((c) => _draw(c, r)));
  }

  static Path outline(PizzaShape shape, double r) => switch (shape) {
    PizzaShape.round => Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
    PizzaShape.square => Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: r * .88), Radius.circular(r * .2))),
    PizzaShape.heart => heartPath(r * .98).shift(Offset(0, r * .04)),
    PizzaShape.star => _softStar(r),
  };

  static Path _softStar(double r) {
    final p = Path();
    final pts = [
      for (var i = 0; i < 10; i++)
        Offset.fromDirection(-pi / 2 + i * pi / 5, i.isEven ? r * 1.12 : r * .68) + Offset(0, r * .06),
    ];
    Offset toward(Offset a, Offset b, double t) => a + (b - a) * t;
    for (var i = 0; i < 10; i++) {
      final c = pts[i], before = pts[(i + 9) % 10], after = pts[(i + 1) % 10];
      final a = toward(c, before, .3), b = toward(c, after, .3);
      i == 0 ? p.moveTo(a.dx, a.dy) : p.lineTo(a.dx, a.dy);
      p.quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
    }
    return p..close();
  }

  static const sauces = {
    Sauce.tomato: Color(0xFFF4442E),
    Sauce.pesto: Color(0xFF5DB53C),
    Sauce.white: Color(0xFFFFF8EC),
    Sauce.bbq: Color(0xFF8A3B1E),
  };
  static const cheeses = {
    Cheese.mozzarella: Color(0xFFFFE382),
    Cheese.cheddar: Color(0xFFFF9D1E),
  };

  static double _inner(Crust c) => switch (c) {
    Crust.thin => .93,
    Crust.regular => .85,
    Crust.thick => .74,
    Crust.stuffed => .78,
  };

  static void _draw(Canvas canvas, Recipe r) {
    canvas.scale(r.size.scale * (r.shape == PizzaShape.star ? .92 : 1));
    final s = Sketch(canvas, line: 6);
    final inner = _inner(r.crust);
    s.shape(outline(r.shape, radius), const Color(0xFFF0AC55), wobble: 2.2);
    // Toasty freckles on the crust.
    final rng = Random(3);
    canvas.save();
    canvas.clipPath(outline(r.shape, radius * .97));
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset.fromDirection(rng.nextDouble() * 2 * pi, radius * (.8 + rng.nextDouble() * .25)),
        4 + rng.nextDouble() * 6,
        Paint()..color = const Color(0x55B9662B),
      );
    }
    canvas.restore();
    if (r.crust == Crust.stuffed) _stuffing(s, r.shape);

    s.shape(outline(r.shape, radius * inner), sauces[r.sauce]!, width: 4, wobble: 2.4);
    final cheese = Sketch.wobbly(outline(r.shape, radius * (inner - .11)), 8, 6);
    s.shape(cheese, cheeses[r.cheese]!, ink: false);
    // Melted holes where the sauce peeks through.
    canvas.save();
    canvas.clipPath(cheese);
    for (var i = 0; i < 11; i++) {
      final at = Offset.fromDirection(i * 2.4, radius * .2 * sqrt(i.toDouble()) * 1.05);
      canvas.drawOval(
        Rect.fromCenter(center: at, width: 30 + (i % 3) * 9, height: 20 + (i % 2) * 9),
        Paint()..color = sauces[r.sauce]!.withValues(alpha: .6),
      );
    }
    canvas.restore();

    for (final p in _placements(r, inner - .06)) {
      s.at(p.at, () => ToppingArt.paint(canvas, p.topping), turn: p.turn, sx: p.scale);
    }
    if (r.isHalfAndHalf) {
      final top = Path()..moveTo(0, -radius * .74)..lineTo(0, radius * .78);
      s.stroke(top, color: Palette.white, width: 15);
      s.stroke(top, width: 5);
    }
  }

  static void _stuffing(Sketch s, PizzaShape shape) {
    final m = outline(shape, radius * .89).computeMetrics().first;
    const n = 18;
    for (var i = 0; i < n; i++) {
      final at = m.getTangentForOffset(m.length * i / n)!.position;
      s.oval(at, 17, 15, const Color(0xFFFFF09A), width: 4);
    }
  }

  /// Fixed slots (an outer and an inner ring) shared out evenly, so every
  /// ingredient is easy to spot and a recipe always looks the same.
  static List<({Topping topping, Offset at, double turn, double scale})> _placements(
    Recipe r, double inner) {
    final out = <({Topping topping, Offset at, double turn, double scale})>[];
    double reach(double angle) {
      if (r.shape == PizzaShape.round) return 1;
      final path = outline(r.shape, 1000);
      var lo = 0.0, hi = 1500.0;
      for (var i = 0; i < 12; i++) {
        final mid = (lo + hi) / 2;
        path.contains(Offset.fromDirection(angle, mid)) ? lo = mid : hi = mid;
      }
      return lo / 1000;
    }

    void place(List<Topping> tops, List<(double, double)> slots, double scale) {
      if (tops.isEmpty) return;
      for (final (i, (angle, dist)) in slots.indexed) {
        final jitter = Random(i * 17 + (angle * 100).round());
        out.add((
          topping: tops[i % tops.length],
          at: Offset.fromDirection(angle, radius * inner * dist * reach(angle)),
          turn: (jitter.nextDouble() - .5) * 1.3,
          scale: scale,
        ));
      }
    }

    List<Topping> sorted(Set<Topping> t) => t.toList()..sort((a, b) => a.index - b.index);
    if (r.toppings.isEmpty && !r.isHalfAndHalf) return out;
    final fit = min(1.0, inner / .79) *
        switch (r.shape) { PizzaShape.heart || PizzaShape.star => .82, _ => 1.0 };
    if (r.isHalfAndHalf) {
      for (final (k, side) in [r.toppings, r.secondHalf!].indexed) {
        final mid = k == 0 ? pi : 0.0;
        place(sorted(side), [
          (mid - 1.2, .74), (mid - .41, .76), (mid + .41, .76), (mid + 1.2, .74),
          // Ordered so neighbours are never the same topping.
          if (side.length.isOdd) ...[(mid + .7, .36), (mid - .7, .36)] else ...[(mid - .7, .36), (mid + .7, .36)],
        ], .7 * fit);
      }
      return out;
    }
    final tops = sorted(r.toppings);
    final n = tops.length;
    final ring = n == 1 ? 7 : n == 2 ? 8 : n == 3 ? 9 : n == 5 ? 10 : 8;
    final core = n == 1 ? 1 : n == 2 ? 4 : n == 3 ? 3 : n == 4 ? 4 : n == 5 ? 5 : 4;
    final scale = (n == 1 ? 1.0 : n <= 3 ? .86 : .76) * fit;
    place(tops, [for (var i = 0; i < ring; i++) (-pi / 2 + i * 2 * pi / ring, .71)], scale);
    // Offset the middle so it doesn't repeat the neighbour on the ring.
    final shift = [for (var i = 0; i < n; i++) tops[(i + (n == 6 ? 2 : n ~/ 2)) % n]];
    place(shift, [
      for (var i = 0; i < core; i++) (-pi / 2 + .35 + i * 2 * pi / core, core == 1 ? 0 : r.shape == PizzaShape.heart ? .38 : .31),
    ], scale);
    return out;
  }
}

/// Toppings, drawn around (0,0) about 45 units in radius.
abstract final class ToppingArt {
  static final _pictures = <Topping, ui.Picture>{};
  static void paint(Canvas c, Topping t) =>
      c.drawPicture(_pictures[t] ??= record((c) => _draw(Sketch(c, line: 4.5), t)));

  static void _draw(Sketch s, Topping t) {
    const o = Offset.zero;
    switch (t) {
      case Topping.pepperoni:
        s.oval(o, 40, 39, const Color(0xFFE02E38));
        for (final p in const [Offset(-14, -12), Offset(13, -16), Offset(16, 12), Offset(-9, 15), Offset(2, -1)]) {
          s.dot(p, 4.5, const Color(0xFFFF9C8A));
        }
      case Topping.mushroom:
        s.shape(
          Path()
            ..moveTo(-13, 4)
            ..lineTo(-15, 36)
            ..quadraticBezierTo(0, 46, 15, 36)
            ..lineTo(13, 4)
            ..close(),
          const Color(0xFFFFF3E2),
        );
        s.shape(
          Path()
            ..moveTo(-43, 6)
            ..cubicTo(-42, -52, 42, -52, 43, 6)
            ..quadraticBezierTo(0, 18, -43, 6)
            ..close(),
          const Color(0xFFD9B08C),
        );
        s.stroke(curve(const Offset(-26, -4), const Offset(0, -34), const Offset(26, -4)), color: const Color(0xFFFFF3E2), width: 6);
      case Topping.tomato:
        s.oval(o, 43, 42, const Color(0xFFFF4B33));
        s.oval(o, 33, 32, const Color(0xFFFF8566), ink: false, shade: false);
        for (var i = 0; i < 4; i++) {
          final at = Offset.fromDirection(i * pi / 2 + .78, 18);
          s.oval(at, 11, 11, const Color(0xFFE02B1C), ink: false, shade: false);
          s.dot(at + const Offset(-3, 0), 2.6, const Color(0xFFFFE27A));
          s.dot(at + const Offset(4, 2), 2.6, const Color(0xFFFFE27A));
        }
      case Topping.olive:
        s.shape(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addOval(Rect.fromCircle(center: o, radius: 31))
            ..addOval(Rect.fromCircle(center: o, radius: 12)),
          const Color(0xFF4B3A63),
          inkColor: const Color(0xFF2B2140),
        );
        s.stroke(curve(const Offset(-20, -8), const Offset(-14, -22), const Offset(2, -22)), color: const Color(0xFFA692CC), width: 4);
      case Topping.capsicum:
        // A green pepper ring with three lobes.
        Path lobes(double r, double d) {
          var p = Path();
          for (var i = 0; i < 3; i++) {
            p = Path.combine(PathOperation.union, p,
                Path()..addOval(Rect.fromCircle(center: Offset.fromDirection(-pi / 2 + i * 2 * pi / 3, d), radius: r)));
          }
          return p;
        }
        s.shape(Path.combine(PathOperation.difference, lobes(26, 19), lobes(15, 17)), const Color(0xFF35C24A));
      case Topping.corn:
        for (final p in const [Offset(-18, -9), Offset(14, -15), Offset(1, 16)]) {
          s.at(p, () {
            s.shape(
              Path()
                ..moveTo(0, 17)
                ..cubicTo(-24, 6, -16, -19, 0, -17)
                ..cubicTo(16, -19, 24, 6, 0, 17)
                ..close(),
              const Color(0xFFFFE01F),
            );
          }, turn: p.dx * .05);
        }
      case Topping.pineapple:
        s.shape(
          Path()
            ..moveTo(-14, -30)
            ..quadraticBezierTo(0, -37, 14, -30)
            ..lineTo(40, 22)
            ..quadraticBezierTo(0, 44, -40, 22)
            ..close(),
          const Color(0xFFFFD83A),
        );
        for (final x in const [-17.0, 0.0, 17.0]) {
          s.stroke(curve(Offset(x * .5, -16), Offset(x * .8, 4), Offset(x, 22)), color: const Color(0xFFE59A12), width: 4);
        }
      case Topping.basil:
        s.shape(
          Path()
            ..moveTo(0, 42)
            ..cubicTo(-38, 18, -30, -22, 0, -44)
            ..cubicTo(30, -22, 38, 18, 0, 42)
            ..close(),
          const Color(0xFF2FB455),
        );
        s.stroke(poly(const [Offset(0, 38), Offset(0, -28)], close: false), color: const Color(0xFFA5EBA0), width: 4);
        for (final y in const [-8.0, 10.0]) {
          s.stroke(poly([Offset(-15, y - 9), Offset(0, y), Offset(15, y - 9)], close: false), color: const Color(0xFFA5EBA0), width: 3);
        }
      case Topping.onion:
        for (final (r, c) in const [(40.0, Color(0xFFC25BD6)), (30.0, Color(0xFFF6DDFB)), (19.0, Color(0xFFD98BE8)), (10.0, Color(0xFFF9E9FC))]) {
          s.oval(o, r, r * .94, c, ink: r == 40, shade: false);
        }
      case Topping.jalapeno:
        s.oval(o, 33, 31, const Color(0xFF1E8E3E));
        s.oval(o, 23, 21, const Color(0xFFC9F27B), ink: false, shade: false);
        for (var i = 0; i < 5; i++) {
          s.at(Offset.fromDirection(i * 2 * pi / 5, 12), () => s.oval(o, 5.5, 4, const Color(0xFFFFFBE0), width: 2, shade: false));
        }
      case Topping.sausage:
        s.at(o, () {
          s.box(const Rect.fromLTRB(-43, -19, 43, 19), 19, const Color(0xFFB5532D));
          for (final x in const [-20.0, 0.0, 20.0]) {
            s.stroke(poly([Offset(x - 6, 9), Offset(x + 6, -9)], close: false), color: const Color(0xFFF2A26B), width: 5);
          }
        }, turn: -.5);
      case Topping.chicken:
        // A little drumstick: instantly "chicken" to a child.
        s.at(o, () {
          s.box(const Rect.fromLTRB(12, -7, 42, 7), 7, const Color(0xFFFFF8EA));
          s.oval(const Offset(41, -7), 8, 8, const Color(0xFFFFF8EA));
          s.oval(const Offset(41, 7), 8, 8, const Color(0xFFFFF8EA));
          s.shape(
            Path()
              ..moveTo(22, 0)
              ..cubicTo(6, -36, -46, -34, -44, 0)
              ..cubicTo(-46, 34, 6, 36, 22, 0)
              ..close(),
            const Color(0xFFE8933A),
          );
        }, turn: -.6);
      case Topping.spinach:
        s.shape(
          Path()
            ..moveTo(0, 44)
            ..lineTo(-5, 22)
            ..cubicTo(-46, 34, -46, 2, -26, -2)
            ..cubicTo(-40, -22, -18, -40, 0, -42)
            ..cubicTo(18, -40, 40, -22, 26, -2)
            ..cubicTo(46, 2, 46, 34, 5, 22)
            ..close(),
          const Color(0xFF12805A),
        );
        s.stroke(poly(const [Offset(0, 36), Offset(0, -26)], close: false), color: const Color(0xFF7FE0B4), width: 4);
      case Topping.cheeseSlice:
        s.shape(poly(const [Offset(-38, 24), Offset(38, 24), Offset(38, -2), Offset(-12, -30)]), const Color(0xFFFFB21A));
        s.oval(const Offset(-10, 8), 8, 7, const Color(0xFFE88300), width: 2.5, shade: false);
        s.oval(const Offset(17, 12), 6, 5, const Color(0xFFE88300), width: 2.5, shade: false);
        s.oval(const Offset(9, -7), 5, 4, const Color(0xFFE88300), width: 2.5, shade: false);
      case Topping.cherryTomato:
        for (final (p, r) in const [(Offset(-15, 8), 24.0), (Offset(17, -6), 23.0)]) {
          s.oval(p, r, r, const Color(0xFFFF3B55));
          s.oval(p + Offset(-r * .3, -r * .35), r * .24, r * .17, Palette.white, ink: false, shade: false);
          s.at(p + Offset(0, -r * .8), () => s.shape(starPath(11), const Color(0xFF2FA84A), width: 2.5, shade: false));
        }
    }
  }
}

/// A pizza, sized to its box. [eaten] goes 0 to 1 as slices disappear.
class PizzaView extends StatelessWidget {
  const PizzaView(this.recipe, {super.key, this.eaten = 0, this.zoom = 1});
  final Recipe recipe;
  final double eaten;

  /// Enlarges pizzas when size is not part of the puzzle; see [zoomFor].
  final double zoom;

  static double zoomFor(Iterable<Recipe> all) =>
      1 / all.map((r) => r.size.scale).reduce(max);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: _PizzaPainter(recipe, eaten, zoom)),
  );
}

class _PizzaPainter extends CustomPainter {
  _PizzaPainter(this.recipe, this.eaten, this.zoom);
  final double zoom;
  final Recipe recipe;
  final double eaten;

  @override
  void paint(Canvas canvas, Size size) {
    if (eaten >= 1) return;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 2 / (PizzaArt.radius * 1.05) * zoom);
    if (eaten > 0) {
      canvas.clipPath(Path()
        ..moveTo(0, 0)
        ..arcTo(Rect.fromCircle(center: Offset.zero, radius: 320), -pi / 2, 2 * pi * (1 - eaten) - .001, false)
        ..close());
    }
    PizzaArt.paint(canvas, recipe);
  }

  @override
  bool shouldRepaint(_PizzaPainter old) => old.recipe != recipe || old.eaten != eaten || old.zoom != zoom;
}

class ToppingView extends StatelessWidget {
  const ToppingView(this.topping, {super.key});
  final Topping topping;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.infinite, painter: _ToppingPainter(topping));
}

class _ToppingPainter extends CustomPainter {
  _ToppingPainter(this.topping);
  final Topping topping;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 104);
    ToppingArt.paint(canvas, topping);
  }

  @override
  bool shouldRepaint(_ToppingPainter old) => old.topping != topping;
}
