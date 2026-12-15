import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/palette.dart';
import '../game/customer.dart';
import 'sketch.dart';

enum Mood { idle, greet, happy, confused, eating }

enum _Ear { round, long, pointed, floppy, huge, none }

class _Look {
  const _Look(this.fur, this.face, this.cloth, this.ear, {this.limbs, this.inner = Palette.pink});
  final Color fur, face, cloth, inner;
  final Color? limbs;
  final _Ear ear;
}

const _looks = {
  Customer.panda: _Look(Color(0xFFFFFDF8), Color(0xFFFFFDF8), Palette.tomato, _Ear.round, limbs: Color(0xFF4A4458), inner: Color(0xFF6B6480)),
  Customer.bunny: _Look(Color(0xFFFFC2DA), Color(0xFFFFF1F6), Palette.grape, _Ear.long),
  Customer.bear: _Look(Color(0xFFC98148), Color(0xFFFFDDAF), Palette.sky, _Ear.round, inner: Color(0xFFFFDDAF)),
  Customer.cat: _Look(Color(0xFFFFB347), Color(0xFFFFF0D2), Palette.basil, _Ear.pointed),
  Customer.dog: _Look(Color(0xFFF7DDB0), Color(0xFFFFFAEE), Palette.tomato, _Ear.floppy, inner: Color(0xFFB9713E)),
  Customer.turtle: _Look(Color(0xFF7FD65B), Color(0xFFD9F7A8), Palette.cheese, _Ear.none),
  Customer.fox: _Look(Color(0xFFFF7F32), Color(0xFFFFF6E8), Color(0xFF28B8B0), _Ear.pointed, limbs: Color(0xFF7A3B22), inner: Color(0xFF7A3B22)),
  Customer.lion: _Look(Color(0xFFFFCB4D), Color(0xFFFFF0C4), Palette.grape, _Ear.round, inner: Color(0xFFE8812E)),
  Customer.penguin: _Look(Color(0xFF3D6FD1), Color(0xFFFFFFFF), Palette.pink, _Ear.none),
  Customer.mouse: _Look(Color(0xFFB9C4E6), Color(0xFFF3F5FF), Palette.peach, _Ear.huge),
};

/// Draws a customer standing on (0,0), about 400 units tall.
/// [t] is time in seconds; everything that moves is worked out from it.
void paintCustomer(Canvas canvas, Customer who, {double t = 0, Mood mood = Mood.idle, bool walking = false}) {
  final k = _looks[who]!;
  final s = Sketch(canvas, frame: (t * 5).floor() % 3, cacheKey: '${who.name}/${mood.name}');
  final limb = k.limbs ?? k.fur;
  final jump = mood == Mood.happy ? (sin(t * 11)).abs() * 34 : walking ? (sin(t * 11)).abs() * 10 : 0.0;
  final breathe = sin(t * 2.6);
  final lean = walking ? sin(t * 11) * .05 : mood == Mood.confused ? .07 : 0.0;

  s.shadow(Offset.zero, 88 - jump * .6, 14);
  canvas.save();
  canvas.translate(0, -jump);
  canvas.rotate(lean);

  // --- behind the body
  switch (who) {
    case Customer.turtle:
      s.oval(const Offset(0, -112), 98, 94, const Color(0xFF2E9E6B));
    case Customer.fox:
      s.at(const Offset(58, -48), () {
        s.shape(Path()..moveTo(0, 14)..cubicTo(60, 30, 98, -20, 74, -92)..cubicTo(40, -70, 10, -50, 0, -14)..close(), k.fur);
        s.shape(Path()..moveTo(86, -48)..quadraticBezierTo(94, -74, 74, -92)..quadraticBezierTo(54, -80, 48, -64)..quadraticBezierTo(68, -66, 86, -48)..close(), k.face, width: 4);
      }, turn: sin(t * 3) * .1);
    case Customer.cat || Customer.mouse || Customer.lion:
      s.at(const Offset(52, -40), () {
        final tail = Path()..moveTo(0, 0)..cubicTo(60, 20, 80, -40, 52, -86);
        s.stroke(tail, width: who == Customer.mouse ? 13 : 25);
        s.stroke(tail, color: who == Customer.mouse ? k.inner : k.fur, width: who == Customer.mouse ? 6 : 16);
        if (who == Customer.lion) s.oval(const Offset(52, -92), 20, 22, k.inner);
      }, turn: sin(t * 3) * .12);
    case Customer.dog:
      s.at(const Offset(56, -56), () => s.box(const Rect.fromLTRB(0, -12, 56, 12), 12, k.inner), turn: -.7 + sin(t * 14) * .25);
    default:
  }

  // --- legs
  for (final side in const [-1.0, 1.0]) {
    final step = walking ? sin(t * 11 + (side > 0 ? pi : 0)) * 16 : 0.0;
    s.oval(Offset(side * 34 + step, -12 - max(0, step) * .5), 31, 17, who == Customer.penguin ? const Color(0xFFFF9F1C) : limb);
  }

  // --- body, clothes
  s.oval(const Offset(0, -108), 74, 88, k.fur);
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCenter(center: const Offset(0, -108), width: 146, height: 174)));
  canvas.drawRect(const Rect.fromLTRB(-90, -128, 90, -20), Paint()..color = k.cloth);
  canvas.drawRect(const Rect.fromLTRB(32, -128, 90, -20), Paint()..color = darker(k.cloth, .1));
  switch (who.index % 3) {
    case 0:
      for (var y = -110.0; y < -20; y += 30) {
        canvas.drawRect(Rect.fromLTRB(-90, y, 90, y + 11), Paint()..color = lighter(k.cloth, .55));
      }
    case 1:
      for (var i = 0; i < 14; i++) {
        s.dot(Offset(-64 + (i % 5) * 32 + (i ~/ 5).isOdd.toDouble * 16, -106 + (i ~/ 5) * 27), 7, lighter(k.cloth, .6));
      }
    default:
      s.dot(const Offset(0, -84), 24, lighter(k.cloth, .6));
      canvas.drawPath(heartPath(13).shift(const Offset(0, -82)), Paint()..color = Palette.tomato);
  }
  canvas.restore();
  s.stroke(curve(const Offset(-70, -128), const Offset(0, -112), const Offset(70, -128)), width: 4);
  s.stroke(Path()..addOval(Rect.fromCenter(center: const Offset(0, -108), width: 148, height: 176)));

  // --- arms
  final wave = sin(t * 12) * .3;
  final (left, right) = switch (mood) {
    Mood.happy => (2.5 + wave, -2.5 - wave),
    Mood.greet => (.35, -2.4 + wave),
    Mood.eating => (1.9 + wave * .3, -1.9 - wave * .3),
    Mood.confused => (.3, -2.1),
    Mood.idle => walking ? (.4 + sin(t * 11) * .5, -.4 + sin(t * 11) * .5) : (.35 + breathe * .04, -.35 - breathe * .04),
  };
  void arm(double side, double turn) => s.at(Offset(side * 62, -142), () {
    s.oval(const Offset(0, 36), who == Customer.penguin ? 18 : 21, 43, limb);
  }, turn: turn);
  final armsInFront = mood == Mood.eating;
  if (!armsInFront) {
    arm(-1, left);
    arm(1, right);
  }

  // --- head
  canvas.save();
  canvas.translate(0, -252 + breathe * 2);
  canvas.rotate(mood == Mood.confused ? -.12 : sin(t * 1.7) * .025);
  if (who == Customer.lion) {
    s.at(const Offset(0, 4), () => s.shape(_flower(118, 12), k.inner), turn: sin(t * 2) * .03);
  }
  _ears(s, who, k, t);
  s.oval(Offset.zero, 102, 88, k.fur, width: 5.5);
  _face(s, who, k, t, mood);
  canvas.restore();

  if (armsInFront) {
    arm(-1, -left + .6);
    arm(1, -right - .6);
  }
  canvas.restore();
}

extension on bool {
  double get toDouble => this ? 1 : 0;
}

Path _flower(double r, int petals) {
  final p = Path();
  for (var i = 0; i <= petals; i++) {
    final a = i * 2 * pi / petals, at = Offset.fromDirection(a, r);
    if (i == 0) {
      p.moveTo(at.dx, at.dy);
    } else {
      final c = Offset.fromDirection(a - pi / petals, r * 1.32);
      p.quadraticBezierTo(c.dx, c.dy, at.dx, at.dy);
    }
  }
  return p..close();
}

void _ears(Sketch s, Customer who, _Look k, double t) {
  final twitch = sin(t * 2.2) > .93 ? .12 : 0.0;
  for (final side in const [-1.0, 1.0]) {
    switch (k.ear) {
      case _Ear.round:
        s.oval(Offset(side * 74, -66), 33, 33, k.limbs ?? k.fur);
        s.oval(Offset(side * 74, -64), 17, 17, k.inner, ink: false, shade: false);
      case _Ear.huge:
        s.oval(Offset(side * 92, -62), 58, 58, k.fur);
        s.oval(Offset(side * 92, -60), 38, 38, k.inner, ink: false, shade: false);
      case _Ear.long:
        s.at(Offset(side * 42, -66), () {
          s.oval(const Offset(0, -62), 25, 74, k.fur);
          s.oval(const Offset(0, -58), 12, 52, k.inner, ink: false, shade: false);
        }, turn: side * (.16 + twitch + sin(t * 2.6) * .03));
      case _Ear.pointed:
        s.at(Offset(side * 62, -58), () {
          s.shape(poly(const [Offset(-36, 10), Offset(4, -66), Offset(38, 18)]), k.fur);
          s.shape(poly(const [Offset(-16, 2), Offset(3, -40), Offset(20, 6)]), k.inner, ink: false, shade: false);
        }, turn: side * (.28 + twitch));
      case _Ear.floppy:
        s.at(Offset(side * 88, -44), () => s.oval(const Offset(0, 46), 27, 60, k.inner), turn: -side * (.22 + sin(t * 2.6) * .04));
      case _Ear.none:
    }
  }
  if (who == Customer.penguin) {
    // Bobble hat
    s.at(const Offset(0, -70), () {
      s.shape(Path()..moveTo(-70, 10)..cubicTo(-60, -62, 60, -62, 70, 10)..close(), Palette.tomato);
      s.oval(const Offset(0, -54), 19, 19, Palette.white);
    });
  }
}

void _face(Sketch s, Customer who, _Look k, double t, Mood mood) {
  final c = s.canvas;
  // Markings
  switch (who) {
    case Customer.panda:
      for (final side in const [-1.0, 1.0]) {
        s.at(Offset(side * 42, -6), () => s.oval(Offset.zero, 27, 33, k.limbs!, ink: false, shade: false), turn: side * .45);
      }
    case Customer.fox || Customer.penguin:
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 198, height: 170)));
      s.oval(const Offset(-46, 34), 56, 60, k.face, ink: false, shade: false);
      s.oval(const Offset(46, 34), 56, 60, k.face, ink: false, shade: false);
      c.restore();
    case Customer.dog:
      s.oval(const Offset(44, -10), 34, 37, k.inner, ink: false, shade: false);
    case Customer.cat:
      for (final x in const [-20.0, 0.0, 20.0]) {
        s.stroke(poly([Offset(x, -80), Offset(x * .8, -54)], close: false), color: const Color(0xFFD9711C), width: 9);
      }
    case Customer.bunny:
      s.at(const Offset(46, -74), () {
        s.shape(poly(const [Offset(0, 0), Offset(-30, -18), Offset(-30, 18)]), Palette.cheese);
        s.shape(poly(const [Offset(0, 0), Offset(30, -18), Offset(30, 18)]), Palette.cheese);
        s.oval(Offset.zero, 9, 9, Palette.tomato);
      }, turn: .3);
    case Customer.turtle:
      s.shape(Path()..moveTo(-72, -52)..cubicTo(-56, -122, 56, -122, 72, -52)..quadraticBezierTo(0, -74, -72, -52)..close(), Palette.sky);
      s.shape(Path()..moveTo(8, -62)..quadraticBezierTo(70, -76, 116, -44)..quadraticBezierTo(60, -44, 8, -62)..close(), darker(Palette.sky));
    default:
  }
  // Cheeks
  for (final side in const [-1.0, 1.0]) {
    s.oval(Offset(side * 68, 28), 18, 12, const Color(0x99FF6F86), ink: false, shade: false);
  }
  // Eyes
  final blink = mood == Mood.idle && (t % 3.4) > 3.25;
  for (final side in const [-1.0, 1.0]) {
    final at = Offset(side * 40, -6);
    final closed = blink || mood == Mood.happy || mood == Mood.eating;
    final onDark = who == Customer.panda;
    if (closed) {
      final up = blink ? 10.0 : -18.0;
      s.stroke(curve(at + const Offset(-16, 4), at + Offset(0, up), at + const Offset(16, 4)), width: 7, color: onDark ? Palette.white : Palette.ink);
    } else {
      s.oval(at, 20, 23, Palette.white, width: 3.5, shade: false);
      s.dot(at + const Offset(1, 2), 15, const Color(0xFF3A2430));
      s.dot(at + const Offset(6, -5), 6, Palette.white);
      s.dot(at + const Offset(-5, 8), 3, Palette.white);
    }
  }
  if (mood == Mood.confused) {
    s.stroke(poly(const [Offset(-58, -42), Offset(-26, -38)], close: false), width: 6);
    s.stroke(curve(const Offset(24, -46), const Offset(42, -62), const Offset(58, -46)), width: 6);
  }
  // Muzzle, nose, mouth
  if (who == Customer.penguin) {
    final open = mood == Mood.happy || mood == Mood.eating ? 12 + sin(t * 16).abs() * 12 : 5.0;
    s.shape(poly([const Offset(-20, 18), const Offset(20, 18), Offset(0, 30 + open)]), const Color(0xFFE8590C), shade: false);
    s.shape(Path()..moveTo(-25, 18)..quadraticBezierTo(0, -6, 25, 18)..quadraticBezierTo(0, 34, -25, 18)..close(), const Color(0xFFFF9F1C));
    return;
  }
  if (who != Customer.turtle) {
    if (who != Customer.fox) s.oval(const Offset(0, 34), 40, 29, k.face, ink: false, shade: false);
    final nose = who == Customer.bunny || who == Customer.mouse || who == Customer.cat ? const Color(0xFFFF5C8D) : const Color(0xFF4A2C2A);
    s.oval(const Offset(0, 18), 13, 9, nose, width: 3, shade: false);
    s.dot(const Offset(-4, 15), 3, Palette.white);
  }
  if (who == Customer.cat || who == Customer.mouse) {
    for (final side in const [-1.0, 1.0]) {
      s.stroke(poly([Offset(side * 56, 30), Offset(side * 104, 22)], close: false), width: 3);
      s.stroke(poly([Offset(side * 56, 40), Offset(side * 102, 46)], close: false), width: 3);
    }
  }
  switch (mood) {
    case Mood.happy || Mood.greet:
      final mouth = Path()..moveTo(-24, 34)..quadraticBezierTo(0, 42, 24, 34)..quadraticBezierTo(20, 72, 0, 72)..quadraticBezierTo(-20, 72, -24, 34)..close();
      s.shape(mouth, const Color(0xFF9E2238), shade: false, width: 4);
      s.oval(const Offset(0, 62), 12, 7, const Color(0xFFFF7E8F), ink: false, shade: false);
    case Mood.eating:
      c.save();
      c.translate(0, 46);
      c.scale(1, .55 + sin(t * 16).abs() * .6);
      s.oval(Offset.zero, 17, 13, const Color(0xFF9E2238), width: 4, shade: false);
      c.restore();
    case Mood.confused:
      s.oval(const Offset(4, 48), 9, 10, const Color(0xFF9E2238), width: 4, shade: false);
    case Mood.idle:
      s.stroke(Path()..moveTo(-22, 36)..quadraticBezierTo(-10, 52, 0, 36)..quadraticBezierTo(10, 52, 22, 36), width: 4.5);
      if (who == Customer.dog) {
        s.shape(Path()..moveTo(-9, 45)..quadraticBezierTo(0, 72, 9, 45)..close(), const Color(0xFFFF7E8F), width: 3, shade: false);
      }
  }
}

/// A customer sized to its box, feet at the bottom.
class CustomerPainter extends CustomPainter {
  CustomerPainter(this.who, {this.clock, this.mood = Mood.idle, this.walking = false, this.headOnly = false}) : super(repaint: clock);
  final Customer who;
  final ValueNotifier<double>? clock;
  final Mood mood;
  final bool walking;
  final bool headOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    if (headOnly) {
      canvas.clipRect(Offset.zero & size);
      canvas.translate(size.width / 2, size.height * .98);
      canvas.scale(size.height / 270);
      canvas.translate(0, 158);
    } else {
      canvas.translate(size.width / 2, size.height * .97);
      canvas.scale(size.height / 440);
    }
    paintCustomer(canvas, who, t: t, mood: mood, walking: walking);
  }

  @override
  bool shouldRepaint(CustomerPainter o) => o.who != who || o.mood != mood || o.walking != walking || o.headOnly != headOnly || o.clock != clock;
}
