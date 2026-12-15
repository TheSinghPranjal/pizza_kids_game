/// Pizza data. The one-letter codes let levels and saves describe a pizza as
/// a short string: capitals are the base, small letters are toppings.
enum Topping {
  pepperoni('p', 1),
  mushroom('m', 1),
  tomato('t', 1),
  olive('v', 2),
  capsicum('c', 3),
  corn('k', 4),
  pineapple('a', 6),
  basil('b', 8),
  onion('o', 11),
  chicken('h', 14),
  sausage('s', 17),
  cherryTomato('y', 21),
  jalapeno('j', 26),
  spinach('n', 31),
  cheeseSlice('z', 36);

  const Topping(this.code, this.unlockLevel);
  final String code;
  final int unlockLevel;

  /// Toppings that look alike at a glance and so make unfair swaps.
  static const _lookAlikes = [
    {pepperoni, tomato, cherryTomato, sausage},
    {capsicum, jalapeno, basil, spinach},
    {corn, pineapple, cheeseSlice},
    {mushroom, chicken, onion},
  ];
  bool looksLike(Topping other) =>
      _lookAlikes.any((g) => g.contains(this) && g.contains(other));
}

enum PizzaShape {
  round(''),
  square('S'),
  heart('H'),
  star('X');

  const PizzaShape(this.code);
  final String code;
}

enum PizzaSize {
  regular('', .86),
  small('I', .62),
  large('B', 1);

  const PizzaSize(this.code, this.scale);
  final String code;
  final double scale;
}

enum Crust {
  regular(''),
  thin('N'),
  thick('K'),
  stuffed('U');

  const Crust(this.code);
  final String code;
}

enum Sauce {
  tomato(''),
  pesto('P'),
  white('W'),
  bbq('Q');

  const Sauce(this.code);
  final String code;
}

enum Cheese {
  mozzarella(''),
  cheddar('C');

  const Cheese(this.code);
  final String code;
}

class Recipe {
  const Recipe({
    this.shape = PizzaShape.round,
    this.size = PizzaSize.regular,
    this.crust = Crust.regular,
    this.sauce = Sauce.tomato,
    this.cheese = Cheese.mozzarella,
    this.toppings = const {},
    this.secondHalf,
  });

  final PizzaShape shape;
  final PizzaSize size;
  final Crust crust;
  final Sauce sauce;
  final Cheese cheese;

  /// Toppings on the whole pizza, or on the left half when [secondHalf] is set.
  final Set<Topping> toppings;
  final Set<Topping>? secondHalf;

  bool get isHalfAndHalf => secondHalf != null;
  Set<Topping> get allToppings => {...toppings, ...?secondHalf};

  factory Recipe.parse(String code) {
    T pick<T>(List<T> values, String Function(T) codeOf, T fallback) =>
        values.firstWhere(
          (v) => codeOf(v).isNotEmpty && code.contains(codeOf(v)),
          orElse: () => fallback,
        );
    Set<Topping> tops(String part) => {
      for (final t in Topping.values)
        if (part.contains(t.code)) t,
    };
    final known = {
      '/',
      for (final t in Topping.values) t.code,
      for (final v in PizzaShape.values) v.code,
      for (final v in PizzaSize.values) v.code,
      for (final v in Crust.values) v.code,
      for (final v in Sauce.values) v.code,
      for (final v in Cheese.values) v.code,
    };
    for (final ch in code.split('')) {
      if (!known.contains(ch)) throw FormatException('Unknown code $ch', code);
    }
    final halves = code.split('/');
    return Recipe(
      shape: pick(PizzaShape.values, (v) => v.code, PizzaShape.round),
      size: pick(PizzaSize.values, (v) => v.code, PizzaSize.regular),
      crust: pick(Crust.values, (v) => v.code, Crust.regular),
      sauce: pick(Sauce.values, (v) => v.code, Sauce.tomato),
      cheese: pick(Cheese.values, (v) => v.code, Cheese.mozzarella),
      toppings: tops(halves.first),
      secondHalf: halves.length > 1 ? tops(halves[1]) : null,
    );
  }

  /// Canonical: two recipes are the same pizza exactly when codes are equal.
  /// Half-and-half pizzas can be turned around, so the halves are sorted.
  String get code {
    String tops(Set<Topping> s) =>
        (s.toList()..sort((a, b) => a.index - b.index))
            .map((t) => t.code)
            .join();
    final base =
        '${shape.code}${size.code}${crust.code}${sauce.code}${cheese.code}';
    if (secondHalf == null) return base + tops(toppings);
    final halves = [tops(toppings), tops(secondHalf!)]..sort();
    return '$base${halves.join('/')}';
  }

  Recipe copyWith({
    PizzaShape? shape,
    PizzaSize? size,
    Crust? crust,
    Sauce? sauce,
    Cheese? cheese,
    Set<Topping>? toppings,
    Set<Topping>? secondHalf,
  }) => Recipe(
    shape: shape ?? this.shape,
    size: size ?? this.size,
    crust: crust ?? this.crust,
    sauce: sauce ?? this.sauce,
    cheese: cheese ?? this.cheese,
    toppings: toppings ?? this.toppings,
    secondHalf: secondHalf ?? this.secondHalf,
  );

  /// The same pizza before any toppings go on.
  Recipe get plain => Recipe(
    shape: shape,
    size: size,
    crust: crust,
    sauce: sauce,
    cheese: cheese,
    secondHalf: isHalfAndHalf ? const {} : null,
  );

  @override
  bool operator ==(Object other) => other is Recipe && other.code == code;
  @override
  int get hashCode => code.hashCode;
  @override
  String toString() => 'Recipe($code)';
}
