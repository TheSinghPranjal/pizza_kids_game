import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_kids_game/game/customer.dart';
import 'package:pizza_kids_game/game/levels.dart';
import 'package:pizza_kids_game/game/matching_engine.dart';
import 'package:pizza_kids_game/game/option_generator.dart';
import 'package:pizza_kids_game/game/recipe.dart';

Order order(
  String code, {
  Set<Topping> optional = const {},
  Set<Topping> excluded = const {},
}) => Order(
  id: 't',
  customer: Customer.panda,
  recipe: Recipe.parse(code),
  optional: optional,
  excluded: excluded,
);

void main() {
  const engine = PizzaMatchingEngine();
  List<MismatchKind> kinds(String want, String got) => engine
      .compare(order(want), Recipe.parse(got))
      .map((m) => m.kind)
      .toList();

  group('matching', () {
    test('accepts the same recipe in any topping order', () {
      expect(engine.matches(order('HPpm'), Recipe.parse('mpPH')), isTrue);
    });
    test('names every kind of mistake', () {
      expect(kinds('pm', 'p'), [MismatchKind.missingTopping]);
      expect(kinds('pm', 'pmv'), [MismatchKind.extraTopping]);
      expect(kinds('pm', 'Ppm'), [MismatchKind.sauce]);
      expect(kinds('pm', 'Cpm'), [MismatchKind.cheese]);
      expect(kinds('pm', 'Hpm'), [MismatchKind.shape]);
      expect(kinds('Ipm', 'Bpm'), [MismatchKind.size]);
      expect(kinds('pm', 'Upm'), [MismatchKind.crust]);
      expect(kinds('pm/v', 'pm'), [MismatchKind.halves]);
      expect(
        engine.compare(order('pm'), Recipe.parse('pv')),
        [
          const Mismatch(MismatchKind.extraTopping, Topping.olive),
          const Mismatch(MismatchKind.missingTopping, Topping.mushroom),
        ],
      );
    });
    test('half-and-half can be turned round but not mixed up', () {
      expect(engine.matches(order('pm/kc'), Recipe.parse('kc/pm')), isTrue);
      expect(engine.matches(order('pm/kc'), Recipe.parse('pk/mc')), isFalse);
      expect(Recipe.parse('pm/kc'), Recipe.parse('kc/pm'));
    });
    test('optional and excluded toppings', () {
      final o = order('p', optional: {Topping.basil});
      expect(engine.matches(o, Recipe.parse('p')), isTrue);
      expect(engine.matches(o, Recipe.parse('pb')), isTrue);
      expect(engine.matches(o, Recipe.parse('pv')), isFalse);
      final x = order('p', excluded: {Topping.olive});
      expect(engine.matches(x, Recipe.parse('pv')), isFalse);
    });
    test('unknown letters are rejected', () {
      expect(() => Recipe.parse('p?'), throwsFormatException);
    });
  });

  test('options are repeatable', () {
    List<String> make() => const PizzaOptionGenerator()
        .generate(
          order: order('pm'),
          count: 4,
          twists: Twist.values,
          pantry: Topping.values.toSet(),
          seed: 5,
        )
        .map((o) => o.recipe.code)
        .toList();
    expect(make(), make());
  });

  group('all 100 levels', () {
    const manager = LevelManager();
    final levels = [for (var n = 1; n <= LevelManager.count; n++) manager.level(n)];

    test('exactly one right pizza, and no two plates alike', () {
      for (final l in levels) {
        for (final (i, o) in l.orders.indexed) {
          final opts = l.options[i];
          final right = opts.where((p) => engine.matches(o, p.recipe));
          expect(right.length, 1, reason: o.id);
          expect(right.single.recipe, o.recipe, reason: o.id);
          expect(opts.map((p) => p.recipe).toSet().length, opts.length);
          expect(opts.length, LevelManager.optionCount(l.number));
        }
      }
    });
    test('only use unlocked ingredients', () {
      for (final l in levels) {
        final pantry = LevelManager.pantry(l.number);
        for (final o in l.options.expand((x) => x)) {
          expect(pantry.containsAll(o.recipe.allToppings), isTrue,
              reason: 'level ${l.number} ${o.recipe}');
        }
      }
    });
    test('are distinct and codes are written cleanly', () {
      String key(LevelSpec l) => l.orders.map((o) => o.recipe.code).join(' ');
      expect(levels.map(key).toSet().length, 100);
      for (final l in levels) {
        expect(l.orders.map((o) => o.recipe).toSet().length, l.orders.length);
        expect(l.orders.map((o) => o.customer).toSet().length, l.orders.length);
        for (final o in l.orders) {
          expect(o.recipe.allToppings.intersection(o.excluded), isEmpty,
              reason: o.id);
        }
      }
    });
    test('grow gradually', () {
      (int, int) range(int n) => switch (n) {
        <= 10 => (1, 2),
        <= 20 => (1, 3),
        <= 35 => (3, 4),
        <= 50 => (3, 4),
        <= 65 => (3, 5),
        <= 80 => (3, 5),
        _ => (4, 6),
      };
      for (final l in levels) {
        final (lo, hi) = range(l.number);
        for (final o in l.orders) {
          expect(o.recipe.allToppings.length, inInclusiveRange(lo, hi),
              reason: '${o.id} ${o.recipe}');
        }
      }
      for (var n = 2; n <= 100; n++) {
        expect(LevelManager.optionCount(n) >= LevelManager.optionCount(n - 1), isTrue);
      }
    });
    test('the right plate moves around and everyone visits', () {
      final spots = <int>{}, guests = <Customer>{};
      for (final l in levels.skip(90)) {
        for (final (i, o) in l.orders.indexed) {
          spots.add(l.options[i].indexWhere((p) => p.recipe == o.recipe));
        }
      }
      for (final l in levels) {
        guests.addAll(l.orders.map((o) => o.customer));
      }
      expect(spots.length, greaterThan(3));
      expect(guests.length, Customer.values.length);
    });
  });
}
