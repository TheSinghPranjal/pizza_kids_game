import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/customer_art.dart';
import '../art/icon_art.dart';
import '../art/scene_art.dart';
import '../core/audio.dart';
import '../core/palette.dart';
import '../core/save.dart';
import '../game/customer.dart';
import '../game/levels.dart';
import '../widgets/common.dart';
import '../widgets/stage.dart';

/// A winding road of 100 pizza stops, scrolled sideways.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with SingleTickerProviderStateMixin, ClockMixin {
  ScrollController? _scroll;

  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).music('home');
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final save = ref.watch(saveProvider);
    return Stage(
      scene: confettiScene,
      builder: (context, w) {
        final here = (save.continueLevel - 1) * 190.0 + 120;
        _scroll ??= ScrollController(
          initialScrollOffset: (here - w / 2).clamp(
            0.0,
            max(0.0, mapStretch * 10 - w),
          ),
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              // Bleed under the notch on both sides.
              left: -200,
              right: -200,
              child: ListView.builder(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 200),
                clipBehavior: Clip.none,
                itemExtent: mapStretch,
                itemCount: LevelManager.count ~/ 10,
                itemBuilder: (context, zone) =>
                    _Stretch(zone, save, clock, ref.watch(lookProvider)),
              ),
            ),
            Positioned(
              left: 16,
              top: 12,
              child: PicButton(
                Pic.home,
                label: 'Home',
                color: Palette.basil,
                onTap: () => context.go('/'),
              ),
            ),
            Positioned(
              right: 16,
              top: 12,
              child: Row(
                children: [
                  Tally(Pic.star, save.totalStars),
                  const SizedBox(width: 10),
                  Tally(Pic.coin, save.coins),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Stretch extends StatelessWidget {
  const _Stretch(this.zone, this.save, this.clock, this.look);
  final int zone;
  final SaveData save;
  final ValueNotifier<double> clock;
  final Look look;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: PaintBox(
            tag: (zone, look.isNight),
            (c, _) => mapScene(c, zone, look),
          ),
        ),
      ),
      for (var i = 0; i < 10; i++)
        _stop(context, zone * 10 + i + 1, mapSpot(i.toDouble())),
    ],
  );

  Widget _stop(BuildContext context, int n, Offset at) {
    final open = n <= save.unlocked,
        now = n == save.continueLevel,
        stars = save.stars[n];
    const size = 158.0;
    Widget stop = Squishy(
      label: open
          ? 'Level $n${stars == null ? '' : ', $stars stars'}'
          : 'Level $n, locked',
      onTap: open ? () => context.push('/play/$n') : null,
      child: SizedBox(
        width: size,
        height: size + 44,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              width: size,
              height: size,
              child: PaintBox(
                tag: (open, now),
                (c, z) => woodPlate(
                  c,
                  z,
                  rim: !open
                      ? const Color(0xFFCDBFB5)
                      : now
                      ? Palette.tomato
                      : [
                          Palette.cheese,
                          Palette.sky,
                          Palette.pink,
                          Palette.basil,
                        ][n % 4],
                  glow: now,
                ),
              ),
            ),
            Positioned(
              width: size,
              height: size,
              child: Center(
                child: open
                    ? BigText('$n', size: n == 100 ? 62 : 74, edge: 15)
                    : const PicView(Pic.lock, size: 78),
              ),
            ),
            if (stars != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      PicView(i < stars ? Pic.star : Pic.starEmpty, size: 52),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (now) {
      stop = AnimatedBuilder(
        animation: clock,
        builder: (context, child) => Transform.scale(
          scale: 1.1 + sin(clock.value * 4) * .05,
          child: child,
        ),
        child: stop,
      );
    }
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      child: now
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: size / 2 - 90,
                  top: -205,
                  width: 180,
                  height: 220,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: CustomerPainter(
                        Customer.panda,
                        clock: clock,
                        mood: Mood.greet,
                      ),
                    ),
                  ),
                ),
                stop,
              ],
            )
          : stop,
    );
  }
}
