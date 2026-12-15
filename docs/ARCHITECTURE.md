# Architecture

Kept deliberately small: five folders, one direction of dependency.

```
screens ──> widgets ──> art ──> game (pure Dart rules)
   └──────> core (save, audio, palette) ──> game
```

| Folder | What lives there |
|---|---|
| `lib/game/` | Rules, **no Flutter widgets**: recipes, orders, matching, option generation, 100 levels, game controller |
| `lib/art/` | Everything drawn: sketch brush, pizzas, toppings, customers, scenes, icons |
| `lib/core/` | Palette, save game (Hive), audio |
| `lib/widgets/` | Stage (responsive canvas), draggable pizza, order bubble, buttons, confetti |
| `lib/screens/` | Home, level map, game, free play, friends, settings |

## Main types

| Type | Role |
|---|---|
| `Recipe` | Shape, size, crust, sauce, cheese, toppings (+ second half). Has a short text `code`, e.g. `HPpm` = heart, pesto, pepperoni, mushroom |
| `Order` | Customer + recipe + optional / excluded toppings |
| `PizzaMatchingEngine` | Compares structured data and returns a list of `Mismatch`. Never looks at pictures |
| `PizzaOptionGenerator` | Seeded, so a level always has the same choices. Every distractor is checked by the engine |
| `LevelManager` | The hand-written level table + difficulty bands |
| `GameController` | Riverpod notifier: phase, attempts, rewards. Tap and drag both call `deliver()` |
| `SaveNotifier` / `SaveStore` | Versioned progress; Hive in the app, memory in tests |
| `GameAudio` | Music, effects, customer voices |

## Order lifecycle

```
arriving ─arrived()─> choosing ─deliver(right)─> served ─next()─> arriving … finished
                        │  ^
                        └──┘ deliver(wrong): picture hint, pizza goes home, nothing lost
```

Rewards are written inside `deliver()` and only from `choosing`, so they cannot be paid twice.
Progress within a level is saved after each customer; Continue resumes at that customer.

## Responsive stage

All screens are laid out on a virtual canvas 1000 units high and as wide as the device
allows (4:3 tablets to 21:9 phones), then scaled. Backgrounds bleed under notches; content does not.
