import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/icon_art.dart';
import '../art/sketch.dart';
import '../core/audio.dart';
import '../core/palette.dart';
import 'stage.dart';

/// Squashes when pressed. The base of everything tappable.
class Squishy extends ConsumerStatefulWidget {
  const Squishy({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
    this.silent = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final String label;
  final bool silent;

  @override
  ConsumerState<Squishy> createState() => _SquishyState();
}

class _SquishyState extends ConsumerState<Squishy> {
  bool _down = false;
  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              final audio = ref.read(audioProvider);
              if (!widget.silent) audio.play(Sfx.tap);
              audio.feel(Feel.tap);
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? .88 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    ),
  );
}

/// A round, hand-drawn picture button.
class PicButton extends StatelessWidget {
  const PicButton(
    this.pic, {
    super.key,
    required this.label,
    required this.onTap,
    this.color = Palette.sky,
    this.size = 124,
    this.silent = false,
  });
  final Pic pic;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final double size;
  final bool silent;

  @override
  Widget build(BuildContext context) => Squishy(
    label: label,
    onTap: onTap,
    silent: silent,
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: PaintBox(tag: color, (c, z) => buttonDisc(c, z, color)),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(size * .2),
              child: PicView(pic),
            ),
          ),
        ],
      ),
    ),
  );
}

void buttonDisc(Canvas c, Size z, Color color) {
  final s = Sketch(c, line: 6),
      o = z.center(Offset.zero),
      r = z.shortestSide / 2 - 6;
  s.oval(o + const Offset(0, 5), r, r, darker(color, .35));
  s.oval(o - const Offset(0, 3), r, r * .97, color);
  s.stroke(
    Path()..addArc(
      Rect.fromCircle(center: o - const Offset(0, 3), radius: r * .84),
      pi * 1.1,
      pi * .38,
    ),
    color: Palette.white.withValues(alpha: .8),
    width: z.shortestSide * .045,
  );
}

/// Paper panel with a sketchy edge.
class Paper extends StatelessWidget {
  const Paper({
    super.key,
    this.child,
    this.color,
    this.radius = 40,
    this.padding = const EdgeInsets.all(28),
  });
  final Widget? child;
  final Color? color;
  final double radius;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PaperPainter(color ?? LookScope.of(context).paper, radius),
    child: Padding(
      padding: padding,
      // Coloured cards stay bright at night, so their words stay dark.
      child: color == null || child == null
          ? child
          : DefaultTextStyle.merge(
              style: const TextStyle(color: Palette.ink),
              child: child!,
            ),
    ),
  );
}

class _PaperPainter extends CustomPainter {
  _PaperPainter(this.color, this.radius);
  final Color color;
  final double radius;
  @override
  void paint(Canvas canvas, Size size) => Sketch(canvas, line: 6).shape(
    Path()..addRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(5),
        Radius.circular(radius),
      ),
    ),
    color,
    // White crayon strokes glare on dark paper.
    crayon: color != Look.night.paper,
  );
  @override
  bool shouldRepaint(_PaperPainter old) => old.color != color;
}

/// A picture and a number, e.g. coins.
class Tally extends StatelessWidget {
  const Tally(this.pic, this.value, {super.key});
  final Pic pic;
  final int value;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value ${pic.name}s',
    excludeSemantics: true,
    child: Paper(
      radius: 45,
      padding: const EdgeInsets.fromLTRB(16, 10, 26, 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PicView(pic, size: 70),
          const SizedBox(width: 8),
          Text('$value', style: const TextStyle(fontSize: 50)),
        ],
      ),
    ),
  );
}

/// Chunky outlined lettering for the title and level numbers.
class BigText extends StatelessWidget {
  const BigText(
    this.text, {
    super.key,
    required this.size,
    this.colors = const [Palette.white],
    this.edge = 22,
  });
  final String text;
  final double size, edge;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: 'Baloo',
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1.05,
      letterSpacing: size * .02,
    );
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            text,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = edge
                ..strokeJoin = StrokeJoin.round
                ..color = Palette.ink,
            ),
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              for (final (i, ch) in text.split('').indexed)
                TextSpan(
                  text: ch,
                  style: base.copyWith(color: colors[i % colors.length]),
                ),
            ],
          ),
          semanticsLabel: text,
        ),
      ],
    );
  }
}

/// Grows in with a little bounce, after [delay].
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.onStart,
  });
  final Widget child;
  final Duration delay;
  final VoidCallback? onStart;
  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420) + widget.delay,
  );
  late final _start = widget.delay.inMilliseconds / _c.duration!.inMilliseconds;
  late final _scale = CurvedAnimation(
    parent: _c,
    curve: Interval(_start, 1, curve: Curves.easeOutBack),
  );
  bool _told = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_told && _c.value >= _start) {
        _told = true;
        widget.onStart?.call();
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _scale.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

/// Stars, hearts and paper bits bursting from [origin] as [progress] runs 0→1.
class ConfettiPainter extends CustomPainter {
  ConfettiPainter(this.progress, this.origin) : super(repaint: progress);
  final Animation<double> progress;
  final Offset origin;

  static const _colors = [
    Palette.tomato,
    Palette.cheese,
    Palette.basil,
    Palette.sky,
    Palette.pink,
    Palette.grape,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final rng = Random(2);
    for (var i = 0; i < 54; i++) {
      final a = -pi / 2 + (rng.nextDouble() - .5) * 2.6,
          v = 420 + rng.nextDouble() * 820;
      final o = origin + Offset(cos(a) * v * t, sin(a) * v * t + 1250 * t * t);
      final k = 12 + rng.nextDouble() * 15, spin = rng.nextDouble() * 12 * t;
      final paint = Paint()
        ..color = _colors[i % 6].withValues(
          alpha: (1 - t) < .25 ? (1 - t) * 4 : 1,
        );
      canvas
        ..save()
        ..translate(o.dx, o.dy)
        ..rotate(spin);
      switch (i % 3) {
        case 0:
          canvas.drawPath(starPath(k * 1.3), paint);
        case 1:
          canvas.drawPath(heartPath(k), paint);
        default:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: k * 1.6,
                height: k * .8,
              ),
              const Radius.circular(4),
            ),
            paint,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.origin != origin;
}
