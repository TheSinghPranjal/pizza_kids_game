import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/scene_art.dart';
import '../core/palette.dart';

/// Scales a 1000-unit-high canvas to any landscape screen. The scene bleeds to
/// every edge; [builder] gets the width that is clear of notches.
class Stage extends ConsumerWidget {
  const Stage({super.key, required this.scene, required this.builder});
  final Scene scene;
  final Widget Function(BuildContext context, double width) builder;

  static const minWidth = 1250.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(lookProvider);
    return LookScope(
      look: look,
      child: Scaffold(
        backgroundColor: look.stage,
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (context, box) {
            final pad = MediaQuery.viewPaddingOf(context);
            final clear = box.maxWidth - pad.left - pad.right;
            final unit = (box.maxHeight / 1000).clamp(0.0, clear / minWidth);
            final spare = (box.maxHeight - unit * 1000) / 2;
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _ScenePainter(scene, look)),
                  ),
                ),
                Positioned(
                  left: pad.left,
                  top: spare,
                  width: clear,
                  height: unit * 1000,
                  child: FittedBox(
                    child: SizedBox(
                      width: clear / unit,
                      height: 1000,
                      child: DefaultTextStyle(
                        style: TextStyle(
                          fontFamily: 'Baloo',
                          fontWeight: FontWeight.w800,
                          fontSize: 56,
                          height: 1.1,
                          color: look.text,
                        ),
                        child: builder(context, clear / unit),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.look);
  final Scene scene;
  final Look look;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.height / 1000);
    scene(canvas, size.width * 1000 / size.height, look);
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.look.isNight != look.isNight;
}

/// Seconds since the screen opened; drives every idle movement. Stands still
/// when the device asks for reduced motion.
mixin ClockMixin<T extends StatefulWidget> on State<T>, TickerProvider {
  final clock = ValueNotifier<double>(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((t) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        clock.value = t.inMicroseconds / 1e6;
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    super.dispose();
  }
}

class PaintBox extends StatelessWidget {
  const PaintBox(this.draw, {super.key, this.tag = 0});
  final void Function(Canvas canvas, Size size) draw;

  /// Change this when the drawing should change.
  final Object tag;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _BoxPainter(draw, tag));
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.draw, this.tag);
  final void Function(Canvas, Size) draw;
  final Object tag;
  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);
  @override
  bool shouldRepaint(_BoxPainter old) => old.tag != tag;
}
