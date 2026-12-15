import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/pizza_art.dart';
import '../art/scene_art.dart';
import '../game/matching_engine.dart';
import '../game/recipe.dart';
import 'common.dart';
import 'order_bubble.dart';
import 'stage.dart';

/// One choice on the counter. Follows the finger, flies to the tray or goes
/// home. It never decides what is right: [judge] does, for drag and tap alike.
class PizzaPlate extends StatefulWidget {
  const PizzaPlate({
    super.key,
    required this.option,
    required this.size,
    required this.toTray,
    required this.canPick,
    required this.isOverTray,
    required this.onPick,
    required this.onMove,
    required this.onLetGo,
    required this.judge,
    required this.onLanded,
    required this.drag,
    this.onTap,
    this.selected = false,
    this.cleared = false,
    this.eaten = 0,
    this.why,
    required this.wanted,
    this.zoom = 1,
    this.delay = Duration.zero,
  });

  final PizzaOption option;
  final double size;

  /// From the middle of this plate to the middle of the tray.
  final Offset toTray;
  final bool Function() canPick;
  final bool Function(Offset moved) isOverTray;
  final VoidCallback onPick, onLetGo, onLanded;
  final ValueChanged<Offset> onMove;
  final bool Function() judge;
  final bool drag;
  final VoidCallback? onTap;
  final bool selected, cleared;
  final double eaten;
  final Mismatch? why;
  final Recipe wanted;
  final double zoom;
  final Duration delay;

  @override
  State<PizzaPlate> createState() => PizzaPlateState();
}

class PizzaPlateState extends State<PizzaPlate> with TickerProviderStateMixin {
  late final _move = AnimationController(vsync: this)..addListener(_onMove);
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  final _at = ValueNotifier<Offset>(Offset.zero);
  Offset _from = Offset.zero, _to = Offset.zero;
  bool _held = false, _busy = false, _landed = false;

  void _onMove() => _at.value = Offset.lerp(_from, _to, Curves.easeOutCubic.transform(_move.value))!;

  @override
  void dispose() {
    _move.dispose();
    _shake.dispose();
    _at.dispose();
    super.dispose();
  }

  Future<void> _glide(Offset to, int ms) async {
    _from = _at.value;
    _to = to;
    _move.duration = Duration(milliseconds: ms);
    await _move.forward(from: 0).orCancel.catchError((_) {});
  }

  void _pick(DragStartDetails _) {
    if (_busy || _landed || !widget.canPick()) return;
    setState(() => _held = true);
    widget.onPick();
  }

  void _drag(DragUpdateDetails d) {
    if (!_held) return;
    _at.value += d.delta;
    widget.onMove(_at.value);
  }

  Future<void> _release() async {
    if (!_held) return;
    final over = widget.isOverTray(_at.value);
    widget.onLetGo();
    if (over) {
      await _judge();
    } else {
      await _goHome();
    }
  }

  /// Tap mode: carries the pizza to the tray, then judges it the same way.
  Future<void> flyToTray() async {
    if (_busy || _held || _landed || !widget.canPick()) return;
    setState(() => _busy = true);
    await _glide(widget.toTray, 360);
    if (mounted) await _judge();
  }

  Future<void> _judge() async {
    setState(() {
      _busy = true;
      _held = false;
    });
    if (widget.judge()) {
      setState(() => _landed = true);
      await _glide(widget.toTray, 220);
      if (mounted) widget.onLanded();
    } else {
      await _shake.forward(from: 0).orCancel.catchError((_) {});
      if (mounted) await _goHome();
    }
  }

  Future<void> _goHome() async {
    setState(() {
      _busy = true;
      _held = false;
    });
    await _glide(Offset.zero, 320);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final gone = widget.cleared && !_landed;
    return PopIn(
      delay: widget.delay,
      child: Semantics(
        label: describePizza(widget.option.recipe),
        button: true,
        selected: widget.selected,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: widget.onTap == null ? null : () => _busy || _landed ? null : widget.onTap!(),
          onPanStart: widget.drag ? _pick : null,
          onPanUpdate: widget.drag ? _drag : null,
          onPanEnd: widget.drag ? (_) => _release() : null,
          onPanCancel: widget.drag ? _release : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: AnimatedScale(
                  scale: widget.cleared ? 0 : 1,
                  duration: const Duration(milliseconds: 300),
                  child: RepaintBoundary(
                    child: PaintBox(tag: widget.selected, (c, z) => woodPlate(c, z, glow: widget.selected)),
                  ),
                ),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_at, _shake]),
                  builder: (context, child) => Transform.translate(
                    offset: _at.value + Offset(sin(_shake.value * pi * 6) * 22 * (1 - _shake.value), 0),
                    child: child,
                  ),
                  child: AnimatedScale(
                    scale: gone ? 0 : _landed ? 215 / size : _held ? 1.1 : widget.selected ? 1.05 : 1,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutBack,
                    child: Stack(
                      children: [
                        if (_held || _busy && !_landed)
                          Positioned.fill(
                            child: PaintBox((c, z) => c.drawCircle(
                              z.center(const Offset(0, 26)),
                              z.width * .37,
                              Paint()
                                ..color = const Color(0x55401A10)
                                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
                            )),
                          ),
                        Positioned.fill(
                          child: Padding(
                            padding: EdgeInsets.all(size * .045),
                            child: AnimatedOpacity(
                              opacity: widget.why != null && !_held && !_busy ? .5 : 1,
                              duration: const Duration(milliseconds: 200),
                              child: PizzaView(widget.option.recipe, zoom: widget.zoom, eaten: _landed ? widget.eaten : 0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.why case final why? when !widget.cleared)
                Positioned(
                  right: 0,
                  top: 0,
                  width: size * .42,
                  height: size * .42,
                  child: PopIn(child: WhyView(why, widget.wanted)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
