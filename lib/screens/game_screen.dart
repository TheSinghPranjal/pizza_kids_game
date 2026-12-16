import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/customer_art.dart';
import '../art/icon_art.dart';
import '../art/pizza_art.dart';
import '../art/scene_art.dart';
import '../core/audio.dart';
import '../core/palette.dart';
import '../core/save.dart';
import '../game/game_controller.dart';
import '../game/levels.dart';
import '../game/recipe.dart';
import '../widgets/common.dart';
import '../widgets/order_bubble.dart';
import '../widgets/pizza_plate.dart';
import '../widgets/stage.dart';

/// Where everything sits, in stage units, for a stage [w] wide.
class GameLayout {
  GameLayout(this.w, this.options) : side = (w * .22).clamp(285.0, 430.0);
  final double w, side;
  final int options;

  Rect get counter => Rect.fromLTRB(side + 6, 152, w - side - 6, 978);
  Rect get bubble => Rect.fromLTWH(8, 148, side - 16, 428);
  Rect get tray => Rect.fromLTWH(w - side + 8, 706, side - 16, 290);
  Offset get trayMiddle => Offset(tray.center.dx, tray.top + tray.height * .42);

  /// Much bigger than the tray: small hands need not be precise.
  bool isOverTray(Offset o) => o.dx > w - side - 50 && o.dy > 420;

  /// Customer's feet: door, counter, tray, way out.
  Offset feet(double leg) {
    final stops = [
      Offset(-190, 990),
      Offset(side / 2, 990),
      Offset(w - side / 2, 868),
      Offset(w + 220, 990),
    ];
    final i = leg.floor().clamp(0, 2);
    return Offset.lerp(stops[i], stops[i + 1], leg - i)!;
  }

  Rect plate(int i) {
    final area = counter.deflate(34);
    Size cellFor(int columns) =>
        Size(area.width / columns, area.height / (options / columns).ceil());
    // Whichever grid gives the biggest pizzas on this screen.
    final columns = [for (var c = options; c > 0; c--) c].reduce(
      (a, b) => cellFor(b).shortestSide > cellFor(a).shortestSide ? b : a,
    );
    final cell = cellFor(columns);
    final size = min(cell.shortestSide - 8, 540.0);
    final row = i ~/ columns;
    final inRow = min(columns, options - row * columns);
    final x = area.center.dx + ((i % columns) - (inRow - 1) / 2) * cell.width;
    return Rect.fromCenter(
      center: Offset(x, area.top + (row + .5) * cell.height),
      width: size,
      height: size,
    );
  }
}

/// A surprise level for Memory Pizza, no harder than what has been unlocked.
String memoryRoute(SaveData save) =>
    '/memory/${11 + Random().nextInt(max(10, save.unlocked - 10))}';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen(this.args, {super.key});
  final GameArgs args;
  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with TickerProviderStateMixin, ClockMixin {
  /// 0 door, 1 counter, 2 tray, 3 gone.
  late final _walk = AnimationController(vsync: this, upperBound: 3);
  late final _eat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  late final _party = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final _hand = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  )..repeat();
  final _trayGlow = ValueNotifier<double>(0);

  var _plates = <GlobalKey<PizzaPlateState>>[];
  Mood _mood = Mood.idle;
  Timer? _moodTimer, _lidTimer;
  int? _active;
  bool _covered = false;
  int _visit = 0;

  late GameLayout _layout;
  late GameAudio _audio;

  GameController get _game => ref.read(gameProvider(widget.args).notifier);
  GameState get _state => ref.read(gameProvider(widget.args));
  bool get _memory => widget.args.memory || _state.level.memory;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioProvider)..music('shop');
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcome());
  }

  @override
  void dispose() {
    _moodTimer?.cancel();
    _lidTimer?.cancel();
    _walk.dispose();
    _eat.dispose();
    _party.dispose();
    _hand.dispose();
    _trayGlow.dispose();
    super.dispose();
  }

  Future<void> _walkTo(double leg, int ms) => _walk
      .animateTo(
        leg,
        duration: Duration(milliseconds: ms),
        curve: Curves.easeInOut,
      )
      .orCancel
      .catchError((_) {});

  void _feel(Mood m, [int? ms]) {
    _moodTimer?.cancel();
    setState(() => _mood = m);
    if (ms != null) {
      _moodTimer = Timer(Duration(milliseconds: ms), () => setState(() => _mood = Mood.idle));
    }
  }

  Future<void> _welcome() async {
    if (!mounted) return;
    final visit = ++_visit;
    setState(() {
      _plates = [for (final _ in _state.options) GlobalKey<PizzaPlateState>()];
      _active = null;
      _covered = false;
      _mood = Mood.idle;
    });
    _eat.value = 0;
    _walk.value = 0;
    _audio.play(Sfx.door);
    await _walkTo(1, 900);
    if (!mounted || visit != _visit) return;
    _game.arrived();
    _audio.say(_state.order.customer, Say.hello);
    _feel(Mood.greet, 1300);
    if (_memory) _peek(4500);
  }

  void _peek([int ms = 2500]) {
    _lidTimer?.cancel();
    setState(() => _covered = false);
    _lidTimer = Timer(
      Duration(milliseconds: ms),
      () => setState(() => _covered = true),
    );
  }

  bool _judge(int i) {
    if (_state.phase != Phase.choosing) return false;
    final ok = _game.deliver(i);
    if (ok) {
      _lidTimer?.cancel();
      _audio
        ..play(Sfx.drop)
        ..feel(Feel.yes);
      setState(() => _covered = false);
    } else {
      _audio
        ..play(Sfx.wrong)
        ..say(_state.order.customer, Say.hmm)
        ..feel(Feel.no);
      _feel(Mood.confused, 1700);
    }
    return ok;
  }

  Future<void> _enjoy() async {
    final visit = _visit, who = _state.order.customer;
    bool stale() => !mounted || visit != _visit;
    _audio.play(Sfx.right);
    _feel(Mood.happy);
    await _walkTo(2, 850);
    if (stale()) return;
    _feel(Mood.eating);
    _audio.play(Sfx.munch);
    await _eat.forward(from: 0).orCancel.catchError((_) {});
    if (stale()) return;
    _feel(Mood.happy);
    _audio
      ..say(who, Say.yay)
      ..play(Sfx.coin)
      ..feel(Feel.cheer);
    _party.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (stale()) return;
    await _walkTo(3, 550);
    if (stale()) return;
    _game.next();
    if (_state.phase == Phase.finished) {
      _audio
        ..play(Sfx.level)
        ..feel(Feel.cheer);
      _party.forward(from: 0);
    } else {
      _welcome();
    }
  }

  void _tapTray() {
    final i = _state.selected;
    if (i == null || _active != null) return;
    setState(() => _active = i);
    _plates[i].currentState?.flyToTray().whenComplete(() {
      if (mounted && _state.phase == Phase.choosing) {
        setState(() => _active = null);
      }
    });
  }

  void _again() {
    ref.invalidate(gameProvider(widget.args));
    _welcome();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameProvider(widget.args));
    final save = ref.watch(saveProvider);
    return Stage(
      scene: kitchenScene,
      builder: (context, w) {
        final at = _layout = GameLayout(w, state.options.length);
        final zoom = PizzaView.zoomFor(state.options.map((o) => o.recipe));
        final choosing = state.phase == Phase.choosing,
            served = state.phase == Phase.served;
        final order = [
          for (var i = 0; i < _plates.length && i < state.options.length; i++)
            if (i != _active) i,
          if ((_active ?? _plates.length) < _plates.length) _active!,
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: PaintBox(tag: w, (c, _) => counterCloth(c, at.counter)),
              ),
            ),
            if (state.level.queue && !state.lastCustomer)
              Positioned(
                left: -6,
                top: 660,
                width: 170,
                height: 235,
                child: CustomPaint(
                  painter: CustomerPainter(_game.following!, clock: clock),
                ),
              ),
            // Tray sits in front of the customer once they reach it.
            AnimatedBuilder(
              animation: _walk,
              builder: (context, _) {
                final feet = at.feet(_walk.value);
                return Positioned(
                  left: feet.dx - 160,
                  top: feet.dy - 430,
                  width: 320,
                  height: 430,
                  child: CustomPaint(
                    painter: CustomerPainter(
                      state.order.customer,
                      clock: clock,
                      mood: _mood,
                      walking: _walk.isAnimating,
                    ),
                  ),
                );
              },
            ),
            Positioned.fromRect(
              rect: at.tray,
              child: Semantics(
                label: 'Serving tray',
                button: true,
                onTap: _tapTray,
                child: GestureDetector(
                  key: const ValueKey('tray'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _tapTray,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_trayGlow, clock]),
                    builder: (context, _) {
                      final ready = state.selected != null && choosing
                          ? .6 + sin(clock.value * 6) * .3
                          : 0.0;
                      final glow = max(_trayGlow.value, ready);
                      return Transform.scale(
                        scale: 1 + glow * .05,
                        child: PaintBox(
                          tag: glow,
                          (c, z) => servingTray(c, z, glow),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            if (choosing || served)
              Positioned.fromRect(
                rect: at.bubble,
                child: AnimatedScale(
                  scale: served ? 0 : 1,
                  alignment: Alignment.bottomCenter,
                  duration: const Duration(milliseconds: 250),
                  child: PopIn(
                    key: ValueKey('bubble${state.index}'),
                    child: OrderBubble(
                      state.order,
                      showsPizza: state.level.showsPizza,
                      covered: _covered,
                      zoom: zoom,
                      onPeek: _memory && choosing ? _peek : null,
                    ),
                  ),
                ),
              ),
            if (choosing || served)
              for (final i in order)
                Positioned.fromRect(
                  key: ValueKey('spot${state.index}/$i'),
                  rect: at.plate(i),
                  child: AnimatedBuilder(
                    animation: _eat,
                    builder: (context, _) => PizzaPlate(
                      key: _plates[i],
                      option: state.options[i],
                      size: at.plate(i).width,
                      toTray: at.trayMiddle - at.plate(i).center,
                      delay: Duration(milliseconds: 120 * i),
                      drag: save.drag,
                      selected: state.selected == i,
                      cleared: served,
                      eaten: _eat.value,
                      why: state.notes[i],
                      zoom: zoom,
                      wanted: state.order.recipe,
                      canPick: () =>
                          _state.phase == Phase.choosing &&
                          (_active == null || _active == i),
                      isOverTray: (moved) =>
                          _layout.isOverTray(_layout.plate(i).center + moved),
                      onPick: () {
                        _audio
                          ..play(Sfx.pick)
                          ..feel(Feel.tap);
                        setState(() => _active = i);
                        _trayGlow.value = .45;
                      },
                      onMove: (moved) {
                        final over = _layout.isOverTray(
                          _layout.plate(i).center + moved,
                        );
                        // A tick as the pizza reaches the tray: "let go here".
                        if (over && _trayGlow.value < 1) _audio.feel(Feel.over);
                        _trayGlow.value = over ? 1 : .45;
                      },
                      onLetGo: () {
                        _trayGlow.value = 0;
                        // Free the counter at once, so the next grab works.
                        _active = null;
                      },
                      onTap: !save.tap
                          ? null
                          : () {
                              _audio
                                ..play(Sfx.pick)
                                ..feel(Feel.tap);
                              _game.select(i);
                            },
                      judge: () {
                        final ok = _judge(i);
                        if (ok) setState(() => _active = i);
                        return ok;
                      },
                      onLanded: _enjoy,
                    ),
                  ),
                ),
            if (choosing &&
                !save.tutorialDone &&
                _active == null &&
                state.selected == null)
              _helpingHand(at, state),
            _topBar(w, state, save),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ConfettiPainter(
                    _party,
                    state.phase == Phase.finished
                        ? Offset(w / 2, 560)
                        : at.trayMiddle,
                  ),
                ),
              ),
            ),
            if (state.phase == Phase.finished)
              Positioned.fill(
                child: _Finished(
                  state: state,
                  memory: widget.args.memory,
                  clock: clock,
                  onAgain: _again,
                ),
              ),
          ],
        );
      },
    );
  }

  /// First visit only: a hand shows how to carry the pizza across.
  Widget _helpingHand(GameLayout at, GameState state) {
    final right = state.options.indexWhere(
      (o) => o.recipe == state.order.recipe,
    );
    return AnimatedBuilder(
      animation: _hand,
      builder: (context, child) {
        final t = _hand.value;
        final o = Offset.lerp(
          at.plate(right).center,
          at.trayMiddle,
          Curves.easeInOut.transform(((t - .2) / .6).clamp(0, 1)),
        )!;
        return Positioned(
          left: o.dx - 40,
          top: o.dy - 20,
          child: IgnorePointer(
            child: Opacity(
              opacity: t < .1
                  ? t * 10
                  : t > .9
                  ? (1 - t) * 10
                  : 1,
              child: child,
            ),
          ),
        );
      },
      child: const PicView(Pic.hand, size: 150),
    );
  }

  Widget _topBar(double w, GameState state, SaveData save) => Positioned(
    left: 14,
    right: 14,
    top: 10,
    height: 130,
    child: Stack(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PicButton(
                Pic.home,
                label: 'Home',
                color: Palette.basil,
                onTap: () => context.go('/'),
              ),
              const SizedBox(width: 12),
              if (widget.args.memory)
                const PicView(Pic.memory, size: 110)
              else
                Semantics(
                  label: 'Level ${state.level.number}',
                  excludeSemantics: true,
                  child: BigText(
                    '${state.level.number}',
                    size: 92,
                    colors: const [Palette.cheese],
                    edge: 18,
                  ),
                ),
            ],
          ),
        ),
        Align(
          alignment: const Alignment(-.12, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, o) in state.level.orders.indexed)
                _QueueFace(
                  painter: CustomerPainter(
                    o.customer,
                    headOnly: true,
                    mood: i < state.index ? Mood.happy : Mood.idle,
                  ),
                  done: i < state.index || state.phase == Phase.finished,
                  now: i == state.index && state.phase != Phase.finished,
                  ticket: state.level.tickets && i == state.index + 1
                      ? o.recipe
                      : null,
                ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tally(Pic.coin, save.coins),
              const SizedBox(width: 8),
              PicButton(
                Pic.bulb,
                label: 'Hint',
                color: Palette.grape,
                onTap: () {
                  if (_game.hint()) {
                    _audio
                      ..play(Sfx.star)
                      ..feel(Feel.cheer);
                  }
                },
              ),
              const SizedBox(width: 8),
              PicButton(
                Pic.gear,
                label: 'Settings',
                color: Palette.peach,
                onTap: () => context.push('/settings'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _QueueFace extends StatelessWidget {
  const _QueueFace({
    required this.painter,
    required this.done,
    required this.now,
    this.ticket,
  });
  final CustomerPainter painter;
  final bool done, now;
  final Recipe? ticket;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: now ? 124 : 102,
    height: 126,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: now ? 116 : 90,
          height: now ? 116 : 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: now
                ? Palette.cheese
                : done
                ? const Color(0xFFBDF2C6)
                : Palette.cream,
            border: Border.all(color: Palette.ink, width: 5),
          ),
          padding: const EdgeInsets.all(9),
          child: ClipOval(child: CustomPaint(painter: painter)),
        ),
        if (done)
          const Positioned(
            right: 0,
            bottom: 4,
            child: PicView(Pic.check, size: 46),
          ),
        if (ticket != null)
          Positioned(
            right: -4,
            bottom: 0,
            width: 62,
            height: 62,
            child: PizzaView(ticket!),
          ),
      ],
    ),
  );
}

/// Level done: stars, a dancing customer, maybe a new ingredient, big arrow.
class _Finished extends ConsumerWidget {
  const _Finished({
    required this.state,
    required this.memory,
    required this.clock,
    required this.onAgain,
  });
  final GameState state;
  final bool memory;
  final ValueNotifier<double> clock;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = state.level.number;
    final gift = memory ? null : LevelManager.newTopping(n + 1);
    return ColoredBox(
      color: const Color(0x885A2E7A),
      child: Center(
        child: PopIn(
          child: SizedBox(
            width: 1060,
            height: 720,
            child: Paper(
              radius: 70,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Align(
                    alignment: const Alignment(0, -1.0),
                    child: Semantics(
                      label: '${state.stars} stars',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: EdgeInsets.only(bottom: i == 1 ? 34 : 0),
                              child: PopIn(
                                delay: Duration(milliseconds: 450 + i * 280),
                                onStart: () {
                                  if (i >= state.stars) return;
                                  final audio = ref.read(audioProvider);
                                  audio
                                    ..play(Sfx.star)
                                    ..feel(Feel.cheer);
                                },
                                child: PicView(
                                  i < state.stars ? Pic.star : Pic.starEmpty,
                                  size: i == 1 ? 230 : 190,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(-.92, .95),
                    child: SizedBox(
                      width: 260,
                      height: 350,
                      child: CustomPaint(
                        painter: CustomerPainter(
                          state.order.customer,
                          clock: clock,
                          mood: Mood.happy,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, .1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PicView(Pic.coin, size: 100),
                        BigText(
                          '+${state.coinsWon}',
                          size: 92,
                          colors: const [Palette.cheese],
                          edge: 18,
                        ),
                      ],
                    ),
                  ),
                  if (gift != null)
                    Align(
                      alignment: const Alignment(.92, .0),
                      child: PopIn(
                        delay: const Duration(milliseconds: 1400),
                        child: SizedBox.square(
                          dimension: 200,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: PaintBox(
                                  (c, z) => buttonDisc(c, z, Palette.cheese),
                                ),
                              ),
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.all(36),
                                  child: ToppingView(gift),
                                ),
                              ),
                              const Positioned(
                                right: 0,
                                top: 0,
                                child: PicView(Pic.star, size: 66),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Align(
                    alignment: const Alignment(.35, 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PicButton(
                          Pic.map,
                          label: 'Level map',
                          color: Palette.sky,
                          size: 150,
                          onTap: () => context.go('/map'),
                        ),
                        const SizedBox(width: 18),
                        PicButton(
                          Pic.replay,
                          label: 'Play again',
                          color: Palette.grape,
                          size: 150,
                          onTap: onAgain,
                        ),
                        const SizedBox(width: 18),
                        PicButton(
                          Pic.next,
                          label: 'Next',
                          color: Palette.basil,
                          size: 210,
                          onTap: () => memory
                              ? context.pushReplacement(
                                  memoryRoute(ref.read(saveProvider)),
                                )
                              : n == LevelManager.count
                              ? context.go('/map')
                              : context.pushReplacement('/play/${n + 1}'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
