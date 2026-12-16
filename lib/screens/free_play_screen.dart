import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/customer_art.dart';
import '../art/icon_art.dart';
import '../art/pizza_art.dart';
import '../art/scene_art.dart';
import '../art/sketch.dart';
import '../core/audio.dart';
import '../core/palette.dart';
import '../core/save.dart';
import '../game/customer.dart';
import '../game/free_pizza.dart';
import '../game/recipe.dart';
import '../widgets/common.dart';
import '../widgets/stage.dart';

enum _Step { make, bake, eat }

/// Build any pizza, bake it, and watch somebody enjoy it.
class FreePlayScreen extends ConsumerStatefulWidget {
  const FreePlayScreen({super.key});
  @override
  ConsumerState<FreePlayScreen> createState() => _FreePlayScreenState();
}

class _FreePlayScreenState extends ConsumerState<FreePlayScreen>
    with TickerProviderStateMixin, ClockMixin {
  late final _bake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  late final _walk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final _eat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final _party = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  final _stageKey = GlobalKey();

  FreePizza _pizza = const FreePizza();
  _Step _step = _Step.make;
  Mood _mood = Mood.idle;
  Customer _guest = Customer.values[Random().nextInt(10)];
  Topping? _held;
  Offset _heldAt = Offset.zero;
  bool _album = false;

  static const _size = 640.0;

  GameAudio get _audio => ref.read(audioProvider);

  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).music('shop');
  }

  @override
  void dispose() {
    _bake.dispose();
    _walk.dispose();
    _eat.dispose();
    _party.dispose();
    super.dispose();
  }

  void _change(FreePizza p, [Sfx sound = Sfx.drop]) {
    if (_step != _Step.make) return;
    _audio
      ..play(sound)
      ..feel(Feel.tap);
    setState(() => _pizza = p);
  }

  void _base(Recipe Function(Recipe) f) =>
      _change(_pizza.withBase(f(_pizza.base)), Sfx.pick);

  T _after<T>(List<T> all, T now) => all[(all.indexOf(now) + 1) % all.length];

  Offset _local(Offset global) =>
      (_stageKey.currentContext!.findRenderObject()! as RenderBox)
          .globalToLocal(global);

  void _dropTopping(Offset middle) {
    final t = _held;
    if (t == null) return;
    final o = (_heldAt - middle) / (_size * .86 / 2 / (PizzaArt.radius * 1.05));
    setState(() => _held = null);
    if (PizzaArt.outline(_pizza.base.shape, PizzaArt.radius * .92).contains(o)) {
      _change(_pizza.add(t, o.dx, o.dy));
    }
  }

  Future<void> _serve() async {
    if (_step != _Step.make) return;
    setState(() => _step = _Step.bake);
    _audio.play(Sfx.bake);
    await _bake.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    _audio
      ..play(Sfx.door)
      ..say(_guest, Say.hello);
    setState(() {
      _step = _Step.eat;
      _mood = Mood.idle;
    });
    await _walk.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    setState(() => _mood = Mood.eating);
    _audio.play(Sfx.munch);
    await _eat.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    setState(() => _mood = Mood.happy);
    _audio
      ..say(_guest, Say.yay)
      ..play(Sfx.right)
      ..feel(Feel.yes);
    await _party.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    await _walk.reverse().orCancel.catchError((_) {});
    if (!mounted) return;
    _bake.value = 0;
    _eat.value = 0;
    setState(() {
      _step = _Step.make;
      _guest = Customer.values[(_guest.index + 1 + Random().nextInt(8)) % 10];
    });
  }

  void _keep() {
    _audio
      ..play(Sfx.star)
      ..feel(Feel.cheer);
    final code = _pizza.encode();
    ref
        .read(saveProvider.notifier)
        .update(
          (s) => s.copyWith(
            favourites: [
              code,
              ...s.favourites.where((f) => f != code),
            ].take(12).toList(),
          ),
        );
    setState(() => _album = true);
  }

  @override
  Widget build(BuildContext context) {
    final album = ref.watch(saveProvider.select((s) => s.favourites));
    final b = _pizza.base, making = _step == _Step.make;
    return Stage(
      scene: kitchenScene,
      builder: (context, w) {
        final wide = w > 1500;
        final shelf = wide ? 452.0 : 320.0, columns = wide ? 3 : 2;
        final tile = wide ? 136.0 : 98.0;
        final middle = Offset((170 + w - shelf) / 2, 540);
        return Stack(
          key: _stageKey,
          clipBehavior: Clip.none,
          children: [
            // Pizza on its plate
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: middle,
                width: _size + 70,
                height: _size + 70,
              ),
              child: RepaintBoundary(
                child: PaintBox((c, z) => woodPlate(c, z)),
              ),
            ),
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: middle,
                width: _size * .86,
                height: _size * .86,
              ),
              child: AnimatedBuilder(
                animation: Listenable.merge([_bake, _eat]),
                builder: (context, _) => Transform.rotate(
                  angle: _bake.isAnimating ? sin(_bake.value * 40) * .015 : 0,
                  child: Semantics(
                    label: 'Your pizza, ${_pizza.toppings.length} toppings',
                    child: PaintBox(
                      tag: (_pizza, _bake.value, _eat.value),
                      (c, z) => paintFreePizza(
                        c,
                        z,
                        _pizza,
                        baked: _bake.value,
                        eaten: _eat.value,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_step == _Step.bake)
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: middle + const Offset(0, -230),
                  width: 260,
                  height: 260,
                ),
                child: const IgnorePointer(
                  child: PopIn(child: PicView(Pic.oven)),
                ),
              ),
            if (_step == _Step.eat)
              AnimatedBuilder(
                animation: _walk,
                builder: (context, _) => Positioned(
                  left:
                      -420 +
                      (middle.dx - 400 + 260) *
                          Curves.easeOut.transform(_walk.value),
                  top: 440,
                  width: 400,
                  height: 540,
                  child: CustomPaint(
                    painter: CustomerPainter(
                      _guest,
                      clock: clock,
                      mood: _mood,
                      walking: _walk.isAnimating,
                    ),
                  ),
                ),
              ),
            // Base choices: each tap shows the next one
            Positioned(
              left: 14,
              top: 160,
              child: _hide(
                !making,
                Column(
                  children: [
                    for (final (label, recipe, next) in [
                      (
                        'Shape',
                        Recipe(shape: b.shape, size: PizzaSize.large),
                        () => _base(
                          (r) => r.copyWith(
                            shape: _after(PizzaShape.values, r.shape),
                          ),
                        ),
                      ),
                      (
                        'Crust',
                        Recipe(crust: b.crust, size: PizzaSize.large),
                        () => _base(
                          (r) =>
                              r.copyWith(crust: _after(Crust.values, r.crust)),
                        ),
                      ),
                    ])
                      _baseButton(label, next, PizzaView(recipe)),
                    _baseButton(
                      'Sauce',
                      () => _base(
                        (r) => r.copyWith(sauce: _after(Sauce.values, r.sauce)),
                      ),
                      PaintBox(
                        tag: b.sauce,
                        (c, z) => _ladle(c, z, PizzaArt.sauces[b.sauce]!),
                      ),
                    ),
                    _baseButton(
                      'Cheese',
                      () => _base(
                        (r) =>
                            r.copyWith(cheese: _after(Cheese.values, r.cheese)),
                      ),
                      PaintBox(
                        tag: b.cheese,
                        (c, z) => _wedge(c, z, PizzaArt.cheeses[b.cheese]!),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Toppings
            Positioned(
              right: 12,
              top: 150,
              width: shelf,
              height: wide ? 770 : 838,
              child: _hide(
                !making,
                Paper(
                  radius: 46,
                  padding: const EdgeInsets.all(18),
                  child: Center(
                    child: Wrap(
                      children: [
                        for (final t in Topping.values)
                          SizedBox(
                            width: (shelf - 38) / columns,
                            height: tile,
                            child: Semantics(
                              label: t.name,
                              button: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _change(_pizza.sprinkle(t)),
                                onPanStart: (d) {
                                  if (!making || _held != null) return;
                                  _audio.play(Sfx.pick);
                                  setState(() {
                                    _held = t;
                                    _heldAt = _local(d.globalPosition);
                                  });
                                },
                                onPanUpdate: (d) {
                                  if (_held == t) {
                                    setState(() => _heldAt = _local(d.globalPosition));
                                  }
                                },
                                onPanEnd: (_) =>
                                    _held == t ? _dropTopping(middle) : null,
                                onPanCancel: () => _held == t
                                    ? setState(() => _held = null)
                                    : null,
                                child: ToppingView(t),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (making) ...[
              Positioned(
                left: middle.dx - 260,
                top: 860,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    PicButton(
                      Pic.undo,
                      label: 'Undo',
                      color: Palette.cheese,
                      onTap: () => _change(_pizza.undo(), Sfx.tap),
                    ),
                    const SizedBox(width: 8),
                    PicButton(
                      Pic.bin,
                      label: 'Clear',
                      color: Palette.peach,
                      onTap: () => _change(FreePizza(b), Sfx.tap),
                    ),
                    const SizedBox(width: 8),
                    PicButton(
                      Pic.save,
                      label: 'Keep this pizza',
                      color: Palette.pink,
                      onTap: _keep,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: middle.dx + 140,
                top: 806,
                child: AnimatedBuilder(
                  animation: clock,
                  builder: (context, child) => Transform.scale(
                    scale:
                        1 +
                        (_pizza.toppings.isEmpty
                            ? 0
                            : sin(clock.value * 4) * .05),
                    child: child,
                  ),
                  child: PicButton(
                    Pic.oven,
                    label: 'Bake',
                    color: Palette.tomato,
                    size: 186,
                    onTap: _serve,
                  ),
                ),
              ),
            ],
            Positioned(
              left: 14,
              top: 10,
              child: Row(
                children: [
                  PicButton(
                    Pic.home,
                    label: 'Home',
                    color: Palette.basil,
                    onTap: () => context.go('/'),
                  ),
                  const SizedBox(width: 12),
                  if (album.isNotEmpty)
                    PicButton(
                      Pic.heart,
                      label: 'My pizzas',
                      color: Palette.cream,
                      onTap: () => setState(() => _album = true),
                    ),
                ],
              ),
            ),
            if (_held case final t?)
              Positioned(
                left: _heldAt.dx - 75,
                top: _heldAt.dy - 75,
                width: 150,
                height: 150,
                child: IgnorePointer(child: ToppingView(t)),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: ConfettiPainter(_party, middle)),
              ),
            ),
            if (_album) _albumSheet(album, making),
          ],
        );
      },
    );
  }

  Widget _hide(bool hidden, Widget child) => IgnorePointer(
    ignoring: hidden,
    child: AnimatedScale(
      scale: hidden ? 0 : 1,
      duration: const Duration(milliseconds: 260),
      child: child,
    ),
  );

  Widget _baseButton(String label, VoidCallback onTap, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Squishy(
      label: label,
      onTap: onTap,
      silent: true,
      child: SizedBox.square(
        dimension: 184,
        child: Paper(
          radius: 46,
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    ),
  );

  Widget _albumSheet(List<String> album, bool making) => Positioned.fill(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _album = false),
      child: ColoredBox(
        color: const Color(0x885A2E7A),
        child: Center(
          child: PopIn(
            child: SizedBox(
              width: 1120,
              height: 860,
              child: Paper(
                radius: 60,
                child: Wrap(
                  children: [
                    for (final code in album)
                      if (FreePizza.tryDecode(code) case final p?)
                        Squishy(
                          label: 'Saved pizza',
                          onTap: () {
                            setState(() => _album = false);
                            _change(p, Sfx.pick);
                          },
                          child: SizedBox.square(
                            dimension: 264,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: PaintBox(
                                tag: code,
                                (c, z) => paintFreePizza(c, z, p),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void paintFreePizza(
  Canvas c,
  Size z,
  FreePizza p, {
  double baked = 0,
  double eaten = 0,
}) {
  if (eaten >= 1) return;
  c.save();
  c.translate(z.width / 2, z.height / 2);
  c.scale(z.shortestSide / 2 / (PizzaArt.radius * 1.05));
  if (eaten > 0) {
    c.clipPath(
      Path()
        ..moveTo(0, 0)
        ..arcTo(
          Rect.fromCircle(center: Offset.zero, radius: 330),
          -pi / 2,
          2 * pi * (1 - eaten) - .001,
          false,
        )
        ..close(),
    );
  }
  PizzaArt.paint(c, p.base);
  for (final (i, t) in p.toppings.indexed) {
    c.save();
    c.translate(t.x, t.y);
    c.rotate(sin(i * 5.0) * .5);
    c.scale(.82);
    ToppingArt.paint(c, t.topping);
    c.restore();
  }
  if (baked > 0) {
    final shape = PizzaArt.outline(p.base.shape, PizzaArt.radius);
    c.drawPath(
      shape,
      Paint()..color = const Color(0xFFD9701E).withValues(alpha: .2 * baked),
    );
    if (baked < 1) {
      c.drawPath(
        shape,
        Paint()
          ..color = const Color(
            0xFFFF8A1F,
          ).withValues(alpha: .3 * sin(baked * pi))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
      );
    }
  }
  c.restore();
}

void _ladle(Canvas c, Size z, Color sauce) {
  c.translate(z.width / 2, z.height / 2);
  c.scale(z.shortestSide / 104);
  final s = Sketch(c);
  s.box(const Rect.fromLTRB(-34, -22, 34, 44), 18, sauce);
  s.box(const Rect.fromLTRB(-26, -44, 26, -20), 8, Palette.tomato);
  s.box(
    const Rect.fromLTRB(-20, 0, 20, 26),
    8,
    Palette.white,
    width: 3,
    shade: false,
  );
  c.drawPath(
    heartPath(9).shift(const Offset(0, 13)),
    Paint()..color = Palette.tomato,
  );
}

void _wedge(Canvas c, Size z, Color cheese) {
  c.translate(z.width / 2, z.height / 2);
  c.scale(z.shortestSide / 104);
  final s = Sketch(c);
  s.shape(
    poly(const [
      Offset(-46, 30),
      Offset(46, 30),
      Offset(46, -6),
      Offset(-12, -36),
      Offset(-46, -6),
    ]),
    cheese,
  );
  s.stroke(
    poly(const [Offset(-46, -6), Offset(46, -6)], close: false),
    width: 4,
  );
  for (final (o, r) in const [
    (Offset(-22, 12), 8.0),
    (Offset(8, 16), 6.0),
    (Offset(29, 6), 5.0),
  ]) {
    s.oval(o, r, r, darker(cheese, .3), width: 3, shade: false);
  }
}
