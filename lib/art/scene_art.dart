import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/palette.dart';
import '../game/recipe.dart';
import 'pizza_art.dart';
import 'sketch.dart';

/// Backgrounds are drawn 1000 units tall and [w] wide, starting at x = 0.
typedef Scene = void Function(Canvas canvas, double w, Look look);

void _crayonSky(Sketch s, double w, double h, Color top, Color bottom) {
  final r = Rect.fromLTWH(0, 0, w, h);
  s.canvas.drawRect(
    r,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(r),
  );
  final rng = Random(4);
  for (var i = 0; i < w / 14; i++) {
    final x = rng.nextDouble() * w, y = rng.nextDouble() * h;
    s.canvas.drawLine(
      Offset(x, y),
      Offset(x + 60, y - 34),
      Paint()
        ..color = Palette.white.withValues(alpha: .16)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
  }
}

/// At night everything drawn between these two is seen in blue evening light.
void _duskOn(Canvas c, Look look) {
  if (!look.isNight) return;
  c.saveLayer(
    null,
    Paint()
      ..colorFilter = const ColorFilter.mode(
        Color(0xFF8C86C4),
        BlendMode.modulate,
      ),
  );
}

void _duskOff(Canvas c, Look look) {
  if (look.isNight) c.restore();
}

void _cloud(Sketch s, Offset o, double k, [Color color = Palette.white]) =>
    s.at(o, () {
      final p = [
        for (final (x, y, r) in const [
          (-60.0, 8.0, 38.0),
          (-18.0, -18.0, 50.0),
          (38.0, -6.0, 44.0),
          (74.0, 14.0, 28.0),
        ])
          Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
      ].reduce((a, b) => Path.combine(PathOperation.union, a, b));
      s.shape(p, color, crayon: false);
    }, sx: k);

void _bunting(Sketch s, double w, double y) {
  const cols = [
    Palette.tomato,
    Palette.cheese,
    Palette.basil,
    Palette.sky,
    Palette.pink,
    Palette.grape,
  ];
  const span = 420.0;
  var k = 0;
  for (var x = -40.0; x < w + span; x += span) {
    Offset on(double t) => Offset(x + span * t, y + sin(t * pi) * 34);
    s.stroke(curve(on(0), Offset(x + span / 2, y + 68), on(1)), width: 4);
    for (var i = 0; i < 6; i++) {
      final a = on((i + .12) / 6), b = on((i + .88) / 6);
      s.shape(
        poly([a, b, (a + b) / 2 + const Offset(0, 58)]),
        cols[k++ % cols.length],
        width: 4,
      );
    }
  }
}

void _plant(Sketch s, Offset o, Color pot) => s.at(o, () {
  for (final a in const [-.8, -.35, 0.0, .4, .85]) {
    s.at(
      Offset.zero,
      () => s.oval(
        const Offset(0, -62),
        17,
        44,
        a.abs() > .5 ? const Color(0xFF2FB455) : const Color(0xFF5ED26B),
      ),
      turn: a,
    );
  }
  s.shape(
    poly(const [
      Offset(-40, -22),
      Offset(40, -22),
      Offset(28, 42),
      Offset(-28, 42),
    ]),
    pot,
  );
});

/// Inside the pizzeria.
void kitchenScene(Canvas c, double w, Look look) {
  final s = Sketch(c);
  _crayonSky(
    s,
    w,
    720,
    look.isNight ? look.skyTop : const Color(0xFFFFD36B),
    look.isNight ? look.skyBottom : const Color(0xFFFFEDB5),
  );
  // Wall stripes
  for (var x = 0.0; x < w; x += 130) {
    c.drawRect(
      Rect.fromLTWH(x, 0, 65, 700),
      Paint()..color = look.isNight ? look.wall : const Color(0x2EFF9F40),
    );
  }
  // Window with a sunny sky, behind the customer
  final win = Rect.fromLTWH(w * .02 + 10, 190, 300, 270);
  s.box(win.inflate(16), 24, Palette.wood);
  c.save();
  c.clipRect(win);
  s.canvas.drawRect(
    win,
    Paint()..color = look.isNight ? look.windowSky : const Color(0xFF8ADCFF),
  );
  final light = win.topRight + const Offset(-60, 60);
  if (look.isNight) {
    s.at(light, () => s.shape(moonPath(36), look.moon, crayon: false));
  } else {
    s.oval(light, 34, 34, const Color(0xFFFFE04A));
  }
  _cloud(
    s,
    win.centerLeft + const Offset(90, 0),
    .7,
    look.isNight ? look.cloud : Palette.white,
  );
  _duskOn(c, look);
  s.oval(win.bottomLeft + const Offset(80, 40), 160, 90, Palette.basil);
  s.oval(
    win.bottomRight + const Offset(-20, 50),
    140,
    90,
    const Color(0xFF7BDB6A),
  );
  _duskOff(c, look);
  c.restore();
  s.stroke(
    poly([win.topCenter, win.bottomCenter], close: false),
    color: Palette.wood,
    width: 13,
  );
  // Brick oven on the right
  final ox = w - 190;
  s.shape(
    Path()
      ..moveTo(ox - 190, 720)
      ..lineTo(ox - 190, 420)
      ..cubicTo(ox - 170, 190, ox + 170, 190, ox + 190, 420)
      ..lineTo(ox + 190, 720)
      ..close(),
    const Color(0xFFFF8A65),
  );
  for (var r = 0; r < 7; r++) {
    for (var i = 0; i < 4; i++) {
      final x = ox - 150 + i * 92 + (r.isOdd ? 34 : 0), y = 316 + r * 58.0;
      if (x > ox + 130) continue;
      s.box(
        Rect.fromLTWH(x, y, 62, 30),
        8,
        i.isEven ? const Color(0xFFFFA07E) : const Color(0xFFF4754E),
        width: 3,
      );
    }
  }
  s.shape(
    Path()
      ..moveTo(ox - 118, 610)
      ..lineTo(ox - 118, 470)
      ..cubicTo(ox - 110, 330, ox + 110, 330, ox + 118, 470)
      ..lineTo(ox + 118, 610)
      ..close(),
    const Color(0xFF6B2F38),
  );
  for (final (x, h, col) in const [
    (-50.0, 110.0, Color(0xFFFF7A1A)),
    (44.0, 120.0, Color(0xFFFF7A1A)),
    (0.0, 150.0, Color(0xFFFFA71F)),
    (4.0, 84.0, Color(0xFFFFE04A)),
  ]) {
    s.shape(
      Path()
        ..moveTo(ox + x - 38, 608)
        ..quadraticBezierTo(ox + x - 44, 608 - h * .5, ox + x, 608 - h)
        ..quadraticBezierTo(ox + x + 44, 608 - h * .5, ox + x + 38, 608)
        ..close(),
      col,
      ink: false,
    );
  }
  // Floor
  _duskOn(c, look);
  const top = 700.0;
  for (var r = 0; r < 4; r++) {
    for (var i = -1; i < w / 120 + 1; i++) {
      c.drawRect(
        Rect.fromLTWH(i * 120.0, top + r * 75, 120, 75),
        Paint()
          ..color = (i + r).isEven
              ? const Color(0xFFFF8F7D)
              : const Color(0xFFFFE3CF),
      );
    }
  }
  s.box(
    Rect.fromLTRB(-20, top - 26, w + 20, top + 6),
    8,
    const Color(0xFF3FC1B0),
  );
  _duskOff(c, look);
  _bunting(s, w, 122);
}

/// The counter cloth the pizzas sit on.
void counterCloth(Canvas c, Rect r) {
  final s = Sketch(c, line: 7);
  s.shadow(r.bottomCenter + const Offset(0, 4), r.width * .48, 20);
  s.box(r, 46, const Color(0xFFE79A56));
  final cloth = r.deflate(22);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(cloth, const Radius.circular(32)));
  c.drawRect(cloth, Paint()..color = const Color(0xFFFFFDF4));
  final stripe = Paint()..color = const Color(0x4439B9EE);
  for (var x = cloth.left; x < cloth.right; x += 80) {
    c.drawRect(Rect.fromLTWH(x, cloth.top, 40, cloth.height), stripe);
  }
  for (var y = cloth.top; y < cloth.bottom; y += 80) {
    c.drawRect(Rect.fromLTWH(cloth.left, y, cloth.width, 40), stripe);
  }
  c.restore();
  s.stroke(
    Path()..addRRect(RRect.fromRectAndRadius(cloth, const Radius.circular(32))),
    color: const Color(0xFFB86B34),
    width: 5,
  );
}

/// A wooden serving plate filling the box.
void woodPlate(
  Canvas c,
  Size z, {
  Color rim = const Color(0xFFD98E4F),
  bool glow = false,
}) {
  final o = z.center(Offset.zero), r = z.shortestSide / 2;
  final s = Sketch(c);
  if (glow) {
    c.drawCircle(
      o,
      r * 1.05,
      Paint()
        ..color = const Color(0xFFFFE23D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
  }
  s.shadow(o + Offset(0, r * .1), r * .97, r * .95);
  s.oval(o, r * .95, r * .95, rim);
  s.oval(o, r * .83, r * .83, lighter(rim, .35), width: 3);
}

/// The table and tray where the customer is served.
void servingTray(Canvas c, Size z, double glow) {
  final s = Sketch(c, line: 6);
  final m = z.width / 2;
  s.shape(
    poly([
      Offset(m - 34, z.height * .62),
      Offset(m + 34, z.height * .62),
      Offset(m + 52, z.height),
      Offset(m - 52, z.height),
    ]),
    const Color(0xFFB9703A),
  );
  final o = Offset(m, z.height * .42), rx = z.width * .48, ry = z.height * .4;
  if (glow > 0) {
    c.drawOval(
      Rect.fromCenter(center: o, width: rx * 2.12, height: ry * 2.2),
      Paint()
        ..color = const Color(0xFFFFEB3B).withValues(alpha: glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
  }
  s.oval(o + const Offset(0, 14), rx, ry, const Color(0xFF2C9FCF));
  s.oval(o, rx, ry, Palette.sky);
  s.oval(o, rx * .85, ry * .85, const Color(0xFFCDF1FF), width: 4);
}

/// Street outside the shop. [mid] is where the shop stands.
void shopScene(Canvas c, double w, Look look) {
  final s = Sketch(c);
  _crayonSky(
    s,
    w,
    820,
    look.isNight ? look.skyTop : const Color(0xFF5CCBFF),
    look.isNight ? look.skyBottom : const Color(0xFFD4F4FF),
  );
  if (look.isNight) {
    s.at(
      Offset(w * .08, 190),
      () => s.shape(moonPath(74), look.moon, crayon: false),
    );
  } else {
    s.at(Offset(w * .08, 150), () {
      s.shape(starPath(118, inner: .76, points: 14), const Color(0xFFFFC22E));
      s.oval(Offset.zero, 72, 72, const Color(0xFFFFE04A));
    });
  }
  _cloud(s, Offset(w * .26, 120), 1, look.isNight ? look.cloud : Palette.white);
  _cloud(s, Offset(w * .94, 130), 1.1, look.isNight ? look.cloud : Palette.white);
  // Hills
  _duskOn(c, look);
  s.oval(Offset(w * .08, 860), w * .3, 260, const Color(0xFF8BDD5C));
  s.oval(Offset(w * .92, 860), w * .3, 290, const Color(0xFF63CF6B));
  for (final (x, y, k) in [(w * .045, 640.0, 1.0), (w * .955, 620.0, 1.15)]) {
    s.at(Offset(x, y), () {
      s.box(const Rect.fromLTRB(-15, 0, 15, 110), 8, Palette.wood);
      s.oval(const Offset(0, -50), 78, 92, const Color(0xFF39B86A));
      for (final p in const [
        Offset(-30, -70),
        Offset(24, -36),
        Offset(18, -94),
      ]) {
        s.oval(p, 12, 12, Palette.tomato, width: 3);
      }
    }, sx: k);
  }
  // Street
  c.drawRect(
    Rect.fromLTRB(0, 810, w, 1000),
    Paint()..color = const Color(0xFFFFD9A0),
  );
  for (var x = -40.0; x < w; x += 170) {
    s.box(
      Rect.fromLTWH(x, 822, 158, 74),
      12,
      const Color(0xFFFFE7C2),
      width: 3,
    );
    s.box(
      Rect.fromLTWH(x + 80, 908, 158, 90),
      12,
      const Color(0xFFFFE0B0),
      width: 3,
    );
  }
  _duskOff(c, look);
  // Shop
  final m = w / 2, half = min(w * .36, 560.0);
  s.box(
    Rect.fromLTRB(m - half, 250, m + half, 830),
    20,
    look.isNight ? look.facade : const Color(0xFFFF8FB8),
  );
  for (var y = 470.0; y < 820; y += 62) {
    s.stroke(
      poly([Offset(m - half + 14, y), Offset(m + half - 14, y)], close: false),
      color: look.isNight
          ? const Color(0xFF93506E)
          : const Color(0xFFF275A4),
      width: 4,
    );
  }
  for (final side in const [-1.0, 1.0]) {
    final r = Rect.fromCenter(
      center: Offset(m + side * half * .66, 610),
      width: half * .44,
      height: 210,
    );
    s.box(r.inflate(13), 18, Palette.white);
    s.box(
      r,
      10,
      look.isNight ? look.windowGlow : const Color(0xFFFFE98A),
      width: 4,
    );
    c.save();
    c.translate(r.center.dx, r.center.dy + 6);
    c.scale(.43);
    PizzaArt.paint(c, Recipe.parse(side < 0 ? 'Hpb' : 'Xmkc'));
    c.restore();
    s.box(
      Rect.fromLTRB(r.left - 24, r.bottom + 8, r.right + 24, r.bottom + 48),
      10,
      Palette.wood,
    );
    for (var i = 0; i < 5; i++) {
      final o = Offset(r.left + r.width * i / 4, r.bottom + 2);
      s.at(
        o,
        () => s.shape(
          _petals(22),
          [Palette.tomato, Palette.white, Palette.grape][i % 3],
          width: 3,
        ),
      );
      s.dot(o, 7, Palette.cheese);
    }
  }
  // Striped awning
  const n = 10;
  final aw = half * 2 + 60, seg = aw / n;
  for (var i = 0; i < n; i++) {
    final x = m - aw / 2 + i * seg,
        tx = m - half * .94 + i * half * 1.88 / n,
        ts = half * 1.88 / n;
    s.shape(
      Path()
        ..moveTo(tx, 330)
        ..lineTo(tx + ts, 330)
        ..lineTo(x + seg, 428)
        ..quadraticBezierTo(x + seg / 2, 496, x, 428)
        ..close(),
      i.isEven ? Palette.tomato : Palette.white,
    );
  }
  _plant(s, Offset(m - half - 60, 840), Palette.grape);
  _plant(s, Offset(m + half + 60, 840), Palette.cheese);
}

Path _petals(double r) {
  final p = Path();
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * pi / 5, b = (i + 1) * 2 * pi / 5;
    final at = Offset.fromDirection(a, r * .6),
        to = Offset.fromDirection(b, r * .6),
        mid = Offset.fromDirection((a + b) / 2, r * 1.5);
    if (i == 0) p.moveTo(at.dx, at.dy);
    p.quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
  }
  return p..close();
}

/// Plain colourful backdrop for friends and settings.
void confettiScene(Canvas c, double w, Look look) {
  final s = Sketch(c);
  _crayonSky(
    s,
    w,
    1000,
    look.isNight ? look.skyTop : const Color(0xFF7A6BFF),
    look.isNight ? look.skyBottom : const Color(0xFFFF8FC7),
  );
  final rng = Random(9);
  for (var i = 0; i < w / 42; i++) {
    s.at(
      Offset(rng.nextDouble() * w, rng.nextDouble() * 1000),
      () => ToppingArt.paint(c, Topping.values[i % 15]),
      turn: rng.nextDouble() * 6,
      sx: .7,
    );
  }
  c.drawRect(
    Rect.fromLTWH(0, 0, w, 1000),
    Paint()
      ..color = look.isNight ? const Color(0x66241C38) : const Color(0x668B6BFF),
  );
}

/// One stretch of the level map (ten levels). Each stretch has its own colours.
const mapStretch = 1900.0;
Offset mapSpot(double i) =>
    Offset(120 + i * 190, 560 + sin(i * 2 * pi / 5) * 165);

void mapScene(Canvas c, int zone, Look look) {
  final s = Sketch(c);
  const zones = [
    (Color(0xFF62D0FF), Color(0xFF7BDB6A), Color(0xFF4CC26A)),
    (Color(0xFFFFC2DD), Color(0xFFFF9CC4), Color(0xFFF777AC)),
    (Color(0xFFFFE27A), Color(0xFFFFB84D), Color(0xFFFF9A3D)),
    (Color(0xFFB7A6FF), Color(0xFF8BE0D0), Color(0xFF4FC6B5)),
    (Color(0xFFFFB199), Color(0xFFFFE08A), Color(0xFFFFC83D)),
  ];
  final (sky, hill, front) = zones[zone % zones.length];
  const w = mapStretch;
  c.clipRect(const Rect.fromLTWH(0, 0, w, 1000));
  if (look.isNight) {
    _crayonSky(s, w, 1000, look.skyTop, look.skyBottom);
  } else {
    _crayonSky(s, w, 1000, sky, lighter(sky, .6));
  }
  _cloud(
    s,
    const Offset(360, 250),
    .9,
    look.isNight ? look.cloud : Palette.white,
  );
  _cloud(
    s,
    const Offset(1250, 220),
    1.1,
    look.isNight ? look.cloud : Palette.white,
  );
  _duskOn(c, look);
  for (final (x, r) in const [
    (0.0, 330.0),
    (620.0, 400.0),
    (1300.0, 360.0),
    (w, 330.0),
  ]) {
    s.oval(Offset(x, 800), r, r * .9, hill);
  }
  c.drawRect(const Rect.fromLTWH(0, 800, w, 200), Paint()..color = front);
  for (var x = 0.0; x <= w; x += 380) {
    s.oval(Offset(x, 860), 230, 90, front, ink: false, shade: false);
  }
  final rng = Random(zone);
  for (var i = 0; i < 12; i++) {
    final o = Offset(60 + i * 158.0, 890 + rng.nextDouble() * 70);
    if (i % 3 == 0) {
      s.at(o, () => s.shape(_petals(26), Palette.white, width: 3));
      s.dot(o, 8, Palette.cheese);
    } else {
      s.at(
        o,
        () => ToppingArt.paint(c, Topping.values[(zone * 3 + i) % 15]),
        turn: rng.nextDouble() - .5,
        sx: 1.1,
      );
    }
  }
  _duskOff(c, look);
  // Half a candy pole on each edge; two stretches make a whole one.
  for (final x in const [0.0, w]) {
    s.box(Rect.fromLTRB(x - 24, 130, x + 24, 1040), 20, Palette.white);
    for (var y = 170.0; y < 1000; y += 74) {
      s.shape(
        poly([
          Offset(x - 22, y + 24),
          Offset(x + 22, y - 8),
          Offset(x + 22, y + 26),
          Offset(x - 22, y + 58),
        ]),
        Palette.tomato,
        ink: false,
        shade: false,
      );
    }
    s.shape(starPath(62).shift(Offset(x, 118)), Palette.cheese);
  }
  // Path; runs past both edges so stretches join up.
  final road = Path()
    ..addPolygon([for (var i = -10; i <= 110; i++) mapSpot(i / 10)], false);
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  c.drawPath(
    road,
    pen
      ..strokeWidth = 74
      ..color = Palette.ink,
  );
  c.drawPath(
    road,
    pen
      ..strokeWidth = 62
      ..color = const Color(0xFFFFE9BF),
  );
  for (var i = -.5; i < 11; i += .25) {
    s.dot(mapSpot(i), 6, const Color(0xFFE8B878));
  }
}
