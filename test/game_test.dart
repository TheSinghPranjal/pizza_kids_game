import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_kids_game/app.dart';
import 'package:pizza_kids_game/art/icon_art.dart';
import 'package:pizza_kids_game/core/audio.dart';
import 'package:pizza_kids_game/core/save.dart';
import 'package:pizza_kids_game/game/customer.dart';
import 'package:pizza_kids_game/game/free_pizza.dart';
import 'package:pizza_kids_game/game/game_controller.dart';
import 'package:pizza_kids_game/game/recipe.dart';
import 'package:pizza_kids_game/screens/game_screen.dart';
import 'package:pizza_kids_game/widgets/order_bubble.dart';
import 'package:pizza_kids_game/widgets/pizza_plate.dart';

const one = (level: 1, memory: false);

int right(GameState s) => s.options.indexWhere((o) => o.recipe == s.order.recipe);
int wrong(GameState s) => s.options.indexWhere((o) => o.recipe != s.order.recipe);

void main() {
  group('controller', () {
    late MemoryStore store;
    late ProviderContainer box;
    ProviderContainer open() {
      final c = ProviderContainer(overrides: [saveStoreProvider.overrideWithValue(store)]);
      addTearDown(c.dispose);
      c.listen(gameProvider(one), (_, _) {});
      return c;
    }

    setUp(() {
      store = MemoryStore();
      box = open();
    });
    GameController game() => box.read(gameProvider(one).notifier);
    GameState state() => box.read(gameProvider(one));
    SaveData save() => box.read(saveProvider);

    test('nothing can be served before the customer arrives', () {
      expect(game().deliver(right(state())), isFalse);
      expect(state().phase, Phase.arriving);
      expect(save().coins, 0);
    });
    test('a wrong pizza costs nothing and says why', () {
      game().arrived();
      final w = wrong(state());
      expect(game().deliver(w), isFalse);
      expect(state().phase, Phase.choosing);
      expect(state().notes.keys, [w]);
      expect(save().coins, 0);
    });
    test('rewards are paid once', () {
      game().arrived();
      final r = right(state());
      expect(game().deliver(r), isTrue);
      expect(game().deliver(r), isFalse);
      expect(save().coins, 15);
      expect(save().hearts.values.single, 1);
    });
    test('finishing opens the next level and is remembered', () {
      while (state().phase != Phase.finished) {
        game().arrived();
        game().deliver(right(state()));
        game().next();
      }
      expect(save().stars, {1: 3});
      expect(save().unlocked, 2);
      expect(save().resume, isNull);
      final again = open();
      expect(again.read(saveProvider).continueLevel, 2);
      expect(again.read(saveProvider).coins, save().coins);
    });
    test('continue returns to the same customer', () {
      game().arrived();
      game().deliver(wrong(state()));
      game().deliver(right(state()));
      final again = open().read(gameProvider(one));
      expect(again.index, 1);
      expect(again.slips, 1);
    });
    test('hints never point at the right pizza', () {
      game().arrived();
      while (game().hint()) {}
      expect(state().notes.length, state().options.length - 1);
      expect(state().notes.containsKey(right(state())), isFalse);
    });
  });

  group('saving', () {
    test('survives a round trip', () {
      const s = SaveData(stars: {1: 3, 2: 1}, coins: 9, hearts: {Customer.fox: 2}, resume: (level: 3, customer: 1, slips: 2), favourites: ['p'], music: false);
      final t = SaveData.decode(s.encode());
      expect(t.encode(), s.encode());
      expect(t.resume, s.resume);
      expect(t.music, isFalse);
    });
    test('damage means a fresh start, not a crash', () {
      expect(SaveData.decode('{oops').coins, 0);
      expect(SaveData.decode('{"stars": 4}').unlocked, 1);
    });
    test('free pizzas keep their toppings', () {
      final p = FreePizza(Recipe.parse('HP')).add(Topping.corn, 10, -20).sprinkle(Topping.basil);
      expect(FreePizza.tryDecode(p.encode())!.encode(), p.encode());
      expect(FreePizza.tryDecode('junk;;'), isNull);
      expect(p.undo().toppings.length, 1);
    });
  });

  for (final (name, size) in const [
    ('phone', Size(844, 390)),
    ('small phone', Size(640, 360)),
    ('tablet', Size(1024, 768)),
  ]) {
    group('on a $name', () {
      late MemoryStore store;
      Future<void> wait(WidgetTester t, [int ms = 2500]) async {
        for (var i = 0; i < ms ~/ 50; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      Future<void> start(WidgetTester t, String route, [SaveData save = const SaveData(tutorialDone: true)]) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        addTearDown(t.view.reset);
        store = MemoryStore()..text = save.encode();
        await t.pumpWidget(ProviderScope(
          overrides: [saveStoreProvider.overrideWithValue(store), soundOutputProvider.overrideWithValue(SilentOutput())],
          child: PizzaApp(start: route),
        ));
        await wait(t);
      }

      Future<void> end(WidgetTester t) async {
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 6));
      }

      GameState game(WidgetTester t, [GameArgs args = one]) =>
          ProviderScope.containerOf(t.element(find.byType(GameScreen))).read(gameProvider(args));
      Finder plate(WidgetTester t, int i, [GameArgs args = one]) => find.descendant(
        of: find.byWidgetPredicate((w) => w is PizzaPlate && w.option == game(t, args).options[i]),
        matching: find.byType(GestureDetector),
      );
      final tray = find.byKey(const ValueKey('tray'));

      testWidgets('order and pizzas fit and are big enough to grab', (t) async {
        await start(t, '/play/100');
        const args = (level: 100, memory: false);
        expect(find.byType(OrderBubble), findsOneWidget);
        expect(find.byType(PizzaPlate), findsNWidgets(6));
        final rects = [for (var i = 0; i < 6; i++) t.getRect(plate(t, i, args))];
        for (final (i, r) in rects.indexed) {
          expect(r.shortestSide, greaterThan(72));
          expect((Offset.zero & size).contains(r.topLeft) && (Offset.zero & size).contains(r.bottomRight), isTrue);
          expect(rects.skip(i + 1).any((o) => o.overlaps(r)), isFalse);
          expect(t.getRect(tray).overlaps(r), isFalse);
        }
        await end(t);
      });

      testWidgets('drag: outside, wrong, right, next customer', (t) async {
        await start(t, '/play/1');
        final r = right(game(t)), w = wrong(game(t));
        await t.drag(plate(t, r), const Offset(0, -40));
        await wait(t, 800);
        expect(game(t).phase, Phase.choosing);
        expect(game(t).slips, 0);

        await t.drag(plate(t, w), t.getCenter(tray) - t.getCenter(plate(t, w)));
        await wait(t, 1500);
        expect(game(t).phase, Phase.choosing);
        expect(game(t).slips, 1);
        expect(find.byType(WhyView), findsOneWidget);

        await t.drag(plate(t, r), t.getCenter(tray) - t.getCenter(plate(t, r)));
        await t.pump();
        expect(game(t).phase, Phase.served);
        await wait(t, 7000);
        expect(game(t).index, 1);
        expect(game(t).phase, Phase.choosing);
        await end(t);
      });

      testWidgets('tap: pick then tray, and frantic tapping pays once', (t) async {
        await start(t, '/play/1');
        await t.tap(tray);
        await t.pump();
        expect(game(t).phase, Phase.choosing);
        await t.tap(plate(t, right(game(t))));
        await t.pump();
        for (var i = 0; i < 5; i++) {
          await t.tap(tray);
          await t.pump(const Duration(milliseconds: 20));
        }
        await wait(t, 600);
        expect(game(t).phase, Phase.served);
        expect(SaveData.decode(store.text).coins, 15);
        await end(t);
      });

      testWidgets('a whole level, then on to the next', (t) async {
        await start(t, '/play/1');
        while (game(t).phase != Phase.finished) {
          await t.tap(plate(t, right(game(t))));
          await t.pump();
          await t.tap(tray);
          await wait(t, 8000);
        }
        expect(SaveData.decode(store.text).stars, {1: 3});
        await t.tap(find.bySemanticsLabel('Next'));
        await wait(t);
        expect(game(t, (level: 2, memory: false)).phase, Phase.choosing);
        await end(t);
      });

      testWidgets('every screen opens', (t) async {
        for (final route in ['/', '/map', '/free', '/friends', '/settings', '/memory/12', '/play/51', '/play/66', '/play/85']) {
          await start(t, route);
          expect(t.takeException(), isNull, reason: route);
          await end(t);
        }
      });
    });
  }

  testWidgets('free play: tap, drag, bake, keep', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(844, 390);
    addTearDown(t.view.reset);
    final store = MemoryStore();
    await t.pumpWidget(ProviderScope(
      overrides: [saveStoreProvider.overrideWithValue(store)],
      child: const PizzaApp(start: '/free'),
    ));
    await t.pump(const Duration(seconds: 1));
    // The launch check opens the screen on a later frame.
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.bySemanticsLabel('corn'));
    await t.pump();
    expect(find.bySemanticsLabel('Your pizza, 1 toppings'), findsOneWidget);
    final olive = find.bySemanticsLabel('olive');
    await t.drag(olive, t.getCenter(find.bySemanticsLabel('Your pizza, 1 toppings')) - t.getCenter(olive));
    await t.pump();
    expect(find.bySemanticsLabel('Your pizza, 2 toppings'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Keep this pizza'));
    await t.pump(const Duration(seconds: 1));
    expect(SaveData.decode(store.text).favourites.single, contains('k,'));
    await t.tapAt(const Offset(10, 380));
    await t.pump();
    await t.tap(find.bySemanticsLabel('Bake'));
    for (var i = 0; i < 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.bySemanticsLabel('Bake'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('settings: one way to play always stays on; gate guards reset', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(844, 390);
    addTearDown(t.view.reset);
    final store = MemoryStore();
    await t.pumpWidget(ProviderScope(
      overrides: [saveStoreProvider.overrideWithValue(store)],
      child: const PizzaApp(start: '/settings'),
    ));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.bySemanticsLabel('Tap pizzas on'));
    await t.pump();
    await t.tap(find.bySemanticsLabel('Drag pizzas on'));
    await t.pump();
    final s = SaveData.decode(store.text);
    expect((s.drag, s.tap), (false, true));
    await t.tap(find.bySemanticsLabel('Grown-ups'));
    await t.pump();
    expect(find.text('Grown-ups only'), findsOneWidget);
    expect(find.text('Start again from level 1'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
