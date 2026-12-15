import 'customer.dart';
import 'recipe.dart';

class Order {
  const Order({
    required this.id,
    required this.customer,
    required this.recipe,
    this.optional = const {},
    this.excluded = const {},
  });

  final String id;
  final Customer customer;
  final Recipe recipe;

  /// May be on the pizza or not; either is right.
  final Set<Topping> optional;

  /// Shown crossed out on the order ("no olives please").
  final Set<Topping> excluded;
}

class PizzaOption {
  const PizzaOption(this.id, this.recipe);
  final int id;
  final Recipe recipe;
}

enum MismatchKind {
  missingTopping,
  extraTopping,
  shape,
  size,
  crust,
  sauce,
  cheese,
  halves,
}

class Mismatch {
  const Mismatch(this.kind, [this.topping]);
  final MismatchKind kind;
  final Topping? topping;

  @override
  bool operator ==(Object other) =>
      other is Mismatch && other.kind == kind && other.topping == topping;
  @override
  int get hashCode => Object.hash(kind, topping);
  @override
  String toString() => '${kind.name}${topping == null ? '' : ':${topping!.name}'}';
}

/// Decides whether a pizza is what the customer asked for, and if not, why.
class PizzaMatchingEngine {
  const PizzaMatchingEngine();

  bool matches(Order order, Recipe pizza) => compare(order, pizza).isEmpty;

  List<Mismatch> compare(Order order, Recipe pizza) {
    final want = order.recipe;
    final result = <Mismatch>[
      if (pizza.shape != want.shape) const Mismatch(MismatchKind.shape),
      if (pizza.size != want.size) const Mismatch(MismatchKind.size),
      if (pizza.crust != want.crust) const Mismatch(MismatchKind.crust),
      if (pizza.sauce != want.sauce) const Mismatch(MismatchKind.sauce),
      if (pizza.cheese != want.cheese) const Mismatch(MismatchKind.cheese),
    ];
    if (want.isHalfAndHalf != pizza.isHalfAndHalf) {
      return result..add(const Mismatch(MismatchKind.halves));
    }
    if (!want.isHalfAndHalf) {
      return result..addAll(_side(order, want.toppings, pizza.toppings));
    }
    // A pizza can be turned round, so take whichever way fits better.
    final a = pizza.toppings, b = pizza.secondHalf!;
    final straight = [
      ..._side(order, want.toppings, a),
      ..._side(order, want.secondHalf!, b),
    ];
    final turned = [
      ..._side(order, want.toppings, b),
      ..._side(order, want.secondHalf!, a),
    ];
    return result
      ..addAll(straight.length <= turned.length ? straight : turned);
  }

  Iterable<Mismatch> _side(Order o, Set<Topping> want, Set<Topping> got) => [
    for (final t in got)
      if (o.excluded.contains(t) || !want.contains(t) && !o.optional.contains(t))
        Mismatch(MismatchKind.extraTopping, t),
    for (final t in want)
      if (!got.contains(t) && !o.optional.contains(t))
        Mismatch(MismatchKind.missingTopping, t),
  ];
}
