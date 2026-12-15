import 'dart:math';

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../art/pizza_art.dart';
import '../art/sketch.dart';
import '../core/palette.dart';
import '../game/matching_engine.dart';
import '../game/recipe.dart';
import 'stage.dart';

String describePizza(Recipe r) {
  String list(Set<Topping> t) => t.map((x) => x.name).join(', ');
  return '${r.size.name} ${r.shape.name} pizza, ${r.crust.name} crust, ${r.sauce.name} sauce, '
      '${r.cheese.name}, ${r.isHalfAndHalf ? 'half ${list(r.toppings)}, half ${list(r.secondHalf!)}' : list(r.toppings)}';
}

/// What the customer wants, as a picture. [covered] hides it under a lid.
class OrderBubble extends StatelessWidget {
  const OrderBubble(this.order, {super.key, required this.showsPizza, this.covered = false, this.onPeek, this.zoom = 1});
  final double zoom;
  final Order order;
  final bool showsPizza, covered;
  final VoidCallback? onPeek;

  @override
  Widget build(BuildContext context) {
    final no = order.excluded.isEmpty ? '' : ', no ${order.excluded.map((t) => t.name).join(', ')}';
    return Semantics(
      label: covered ? 'Hidden order. Tap to peek' : 'Order: ${describePizza(order.recipe)}$no',
      excludeSemantics: true,
      onTap: onPeek,
      child: GestureDetector(
        onTap: onPeek,
        child: Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: PaintBox(_bubble))),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 54),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: covered
                      ? const Padding(key: ValueKey('lid'), padding: EdgeInsets.all(20), child: PicView(Pic.lid))
                      : showsPizza
                      ? PizzaView(order.recipe, key: const ValueKey('pizza'), zoom: zoom)
                      : _Ingredients(order, zoom, key: const ValueKey('parts')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _bubble(Canvas c, Size z) {
    final b = z.height - 42, m = z.width * .5;
    final p = Path.combine(
      PathOperation.union,
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(6, 6, z.width - 6, b), const Radius.circular(50))),
      poly([Offset(m - 40, b - 12), Offset(m + 30, b - 12), Offset(m - 6, z.height - 4)]),
    );
    Sketch(c, line: 6).shape(p, Palette.white, crayon: false);
  }
}

/// The bare base on top, then each topping as its own picture.
class _Ingredients extends StatelessWidget {
  const _Ingredients(this.order, this.zoom, {super.key});
  final double zoom;
  final Order order;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final r = order.recipe;
      final count = r.toppings.length + (r.secondHalf?.length ?? 0) + order.excluded.length;
      final columns = r.isHalfAndHalf ? 4 : count <= 4 ? 2.0 + (count > 2 ? count - 2 : 0) : 3;
      final icon = (box.maxWidth / columns - 6).clamp(46.0, 80.0);
      Widget group(Iterable<Widget> kids, double width) => SizedBox(
        width: width,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [for (final k in kids) SizedBox.square(dimension: icon, child: k)],
        ),
      );
      Iterable<Widget> pics(Set<Topping> t) => t.map(ToppingView.new);
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: PizzaView(r.plain, zoom: zoom)),
          const SizedBox(height: 6),
          if (r.isHalfAndHalf)
            IntrinsicHeight(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  group(pics(r.toppings), box.maxWidth / 2 - 6),
                  Container(width: 7, decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(4))),
                  group(pics(r.secondHalf!), box.maxWidth / 2 - 6),
                ],
              ),
            )
          else
            group([...pics(r.toppings), for (final t in order.excluded) CrossedOut(ToppingView(t))], min(box.maxWidth, columns * (icon + 4) + 1)),
        ],
      );
    },
  );
}
