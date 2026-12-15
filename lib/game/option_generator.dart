import 'dart:math';

import 'matching_engine.dart';
import 'recipe.dart';

/// Ways a wrong pizza may differ from the right one.
enum Twist { swap, missing, extra, sauce, cheese, shape, crust, size }

/// Builds the plates on the counter: the right pizza plus believable wrong
/// ones. Seeded, so the same level always offers the same choices.
class PizzaOptionGenerator {
  const PizzaOptionGenerator([this.engine = const PizzaMatchingEngine()]);
  final PizzaMatchingEngine engine;

  List<PizzaOption> generate({
    required Order order,
    required int count,
    required List<Twist> twists,
    required Set<Topping> pantry,
    required int seed,
    Recipe? lure,
  }) {
    final rng = Random(seed);
    final recipes = <Recipe>[order.recipe];
    void offer(Recipe r) {
      if (recipes.length < count &&
          !recipes.contains(r) &&
          !engine.matches(order, r) &&
          r.toppings.isNotEmpty &&
          (r.secondHalf?.isNotEmpty ?? true)) {
        recipes.add(r);
      }
    }

    if (lure != null) offer(lure);
    if (order.excluded.isNotEmpty) {
      offer(
        order.recipe.copyWith(
          toppings: {...order.recipe.toppings, order.excluded.first},
        ),
      );
    }
    final bag = [...twists]..shuffle(rng);
    for (var i = 0; recipes.length < count; i++) {
      if (i > 2000) throw StateError('Cannot vary ${order.id}');
      final r = _twist(order.recipe, bag[i % bag.length], pantry, rng);
      if (r != null) offer(r);
    }
    recipes.shuffle(rng);
    return [for (var i = 0; i < count; i++) PizzaOption(i, recipes[i])];
  }

  Recipe? _twist(Recipe r, Twist twist, Set<Topping> pantry, Random rng) {
    T? any<T>(Iterable<T> xs) =>
        xs.isEmpty ? null : xs.elementAt(rng.nextInt(xs.length));

    Recipe? topping() {
      final second = r.isHalfAndHalf && rng.nextBool();
      final side = {...(second ? r.secondHalf! : r.toppings)};
      if (twist != Twist.extra) {
        if (twist == Twist.missing && side.length < 2) return null;
        final out = any(side)!;
        side.remove(out);
        if (twist == Twist.swap) {
          final into = any(
            pantry.where((t) => !r.allToppings.contains(t) && !t.looksLike(out)),
          );
          if (into == null) return null;
          side.add(into);
        }
      } else {
        final add = any(pantry.where((t) => !r.allToppings.contains(t)));
        if (add == null) return null;
        side.add(add);
      }
      return second ? r.copyWith(secondHalf: side) : r.copyWith(toppings: side);
    }

    switch (twist) {
      case Twist.swap || Twist.missing || Twist.extra:
        return topping();
      case Twist.sauce:
        return r.copyWith(sauce: any(Sauce.values.where((s) => s != r.sauce)));
      case Twist.cheese:
        return r.copyWith(
          cheese: any(Cheese.values.where((s) => s != r.cheese)),
        );
      case Twist.shape:
        return r.copyWith(
          shape: any(PizzaShape.values.where((s) => s != r.shape)),
        );
      case Twist.crust:
        // Only crusts that are easy to tell apart.
        return r.copyWith(
          crust: switch (r.crust) {
            Crust.thin => any([Crust.thick, Crust.stuffed]),
            Crust.thick => Crust.thin,
            Crust.stuffed => any([Crust.thin, Crust.regular]),
            Crust.regular => Crust.stuffed,
          },
        );
      case Twist.size:
        return switch (r.size) {
          PizzaSize.small => r.copyWith(size: PizzaSize.large),
          PizzaSize.large => r.copyWith(size: PizzaSize.small),
          PizzaSize.regular => null,
        };
    }
  }
}
