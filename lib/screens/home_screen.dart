import 'dart:async';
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
import '../core/update.dart';
import '../game/customer.dart';
import '../widgets/common.dart';
import '../widgets/stage.dart';
import 'game_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin, ClockMixin {
  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).music('home');
  }

  @override
  Widget build(BuildContext context) {
    final save = ref.watch(saveProvider);
    final waiting = ref.watch(updateGateProvider).isLoading;
    void go(String route) => context.push(route).then((_) {
      if (mounted) ref.read(audioProvider).music('home');
    });
    return Stage(
      scene: shopScene,
      builder: (context, w) {
        final m = w / 2, half = min(w * .36, 560.0);
        final title = min(168.0, (w - 440) * .155);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 18 + (168 - title) / 2,
              child: Center(
                child: AnimatedBuilder(
                  animation: clock,
                  builder: (context, child) => Transform.rotate(
                    angle: sin(clock.value * 1.6) * .012,
                    child: child,
                  ),
                  child: Column(
                    children: [
                      BigText(
                        'PIZZA MATCH',
                        size: title,
                        edge: 30,
                        colors: const [
                          Palette.tomato,
                          Palette.cheese,
                          Palette.basil,
                          Palette.sky,
                          Palette.pink,
                          Palette.grape,
                        ],
                      ),
                      const BigText('Little Pizzeria', size: 70, edge: 17),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: m - half - 190,
              top: 560,
              child: FriendSpot(Customer.bunny, clock: clock),
            ),
            Positioned(
              left: m - 344,
              top: 532,
              child: FriendSpot(
                Customer.panda,
                clock: clock,
                chef: true,
                height: 284,
              ),
            ),
            Positioned(
              left: m + 140,
              top: 532,
              child: FriendSpot(Customer.fox, clock: clock, height: 284),
            ),
            Positioned(
              left: m + half - 60,
              top: 560,
              child: FriendSpot(Customer.lion, clock: clock),
            ),
            Positioned(
              left: m - 150,
              top: 468,
              child: AnimatedBuilder(
                animation: clock,
                builder: (context, child) => Transform.scale(
                  scale: 1 + sin(clock.value * 3.2) * .035,
                  child: child,
                ),
                child: SizedBox(
                  width: 300,
                  height: 330,
                  child: Stack(
                    children: [
                      PicButton(
                        Pic.play,
                        label: 'Play level ${save.continueLevel}',
                        color: Palette.basil,
                        size: 300,
                        onTap: waiting
                            ? null
                            : () => go('/play/${save.continueLevel}'),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: BigText(
                              '${save.continueLevel}',
                              size: 84,
                              edge: 18,
                              colors: const [Palette.cheese],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Tally(Pic.star, save.totalStars),
            ),
            Positioned(
              right: 16,
              top: 14,
              child: PicButton(
                Pic.gear,
                label: 'Settings',
                color: Palette.peach,
                onTap: waiting ? null : () => go('/settings'),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (pic, label, color, route) in [
                    (Pic.map, 'Levels', Palette.sky, '/map'),
                    (Pic.chef, 'Make a pizza', Palette.tomato, '/free'),
                    (
                      Pic.memory,
                      'Memory pizza',
                      Palette.pink,
                      memoryRoute(save),
                    ),
                    (Pic.friends, 'Friends', Palette.grape, '/friends'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: PicButton(
                        pic,
                        label: label,
                        color: color,
                        size: 168,
                        onTap: waiting ? null : () => go(route),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A character who hops and sings when touched.
class FriendSpot extends ConsumerStatefulWidget {
  const FriendSpot(
    this.who, {
    super.key,
    required this.clock,
    this.chef = false,
    this.height = 360,
  });
  final Customer who;
  final ValueNotifier<double> clock;
  final bool chef;
  final double height;
  @override
  ConsumerState<FriendSpot> createState() => _FriendSpotState();
}

class _FriendSpotState extends ConsumerState<FriendSpot> {
  Timer? _calm;
  bool _happy = false;

  @override
  void dispose() {
    _calm?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Squishy(
    label: widget.who.title,
    silent: true,
    onTap: () {
      ref.read(audioProvider).say(widget.who, Say.yay);
      _calm?.cancel();
      _calm = Timer(
        const Duration(milliseconds: 1400),
        () => setState(() => _happy = false),
      );
      setState(() => _happy = true);
    },
    child: SizedBox(
      width: widget.height * .72,
      height: widget.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: CustomerPainter(
                widget.who,
                clock: widget.clock,
                mood: _happy ? Mood.happy : Mood.greet,
              ),
            ),
          ),
          if (widget.chef && !_happy)
            Positioned(
              left: widget.height * .2,
              top: -widget.height * .07,
              child: PicView(Pic.chef, size: widget.height * .32),
            ),
        ],
      ),
    ),
  );
}
