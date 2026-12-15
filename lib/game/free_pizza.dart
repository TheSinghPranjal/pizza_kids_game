import 'dart:math';

import 'recipe.dart';

typedef Placed = ({Topping topping, double x, double y});

/// A Free Play pizza: a base plus toppings exactly where the child put them
/// (pizza radius is 200). There is no wrong answer.
class FreePizza {
  const FreePizza([this.base = const Recipe(size: PizzaSize.large), this.toppings = const []]);
  final Recipe base;
  final List<Placed> toppings;

  static const most = 60;

  FreePizza withBase(Recipe r) => FreePizza(r, toppings);

  FreePizza add(Topping t, double x, double y) =>
      toppings.length >= most ? this : FreePizza(base, [...toppings, (topping: t, x: x, y: y)]);

  /// Tap mode: drops the topping in the next free-looking spot.
  FreePizza sprinkle(Topping t) {
    final i = toppings.length, a = i * 2.4, r = 118 * sqrt(((i * 7) % 20 + .5) / 20);
    return add(t, cos(a) * r, sin(a) * r);
  }

  FreePizza undo() => toppings.isEmpty ? this : FreePizza(base, toppings.sublist(0, toppings.length - 1));

  String encode() => [base.code, for (final p in toppings) '${p.topping.code},${p.x.round()},${p.y.round()}'].join(';');

  static FreePizza? tryDecode(String text) {
    try {
      final parts = text.split(';');
      return FreePizza(Recipe.parse(parts.first), [
        for (final p in parts.skip(1).map((p) => p.split(',')))
          (topping: Topping.values.firstWhere((t) => t.code == p[0]), x: double.parse(p[1]), y: double.parse(p[2])),
      ]);
    } catch (_) {
      return null;
    }
  }
}
