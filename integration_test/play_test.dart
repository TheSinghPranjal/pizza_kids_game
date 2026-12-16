import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pizza_kids_game/core/save.dart';
import 'package:pizza_kids_game/game/game_controller.dart';
import 'package:pizza_kids_game/main.dart' as app;
import 'package:pizza_kids_game/screens/game_screen.dart';
import 'package:pizza_kids_game/widgets/pizza_plate.dart';

/// Plays the real app, with real storage and sound, by dragging:
/// `flutter test integration_test -d DEVICE`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play a level, close the app, come back', (t) async {
    Future<void> wait(int ms) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    await app.main();
    await wait(5000);
    SaveData save() => ProviderScope.containerOf(
      t.element(find.byType(Scaffold).first),
    ).read(saveProvider);
    ProviderScope.containerOf(
      t.element(find.byType(Scaffold).first),
    ).read(saveProvider.notifier).startAgain();
    await wait(200);
    await t.tap(find.bySemanticsLabel('Play level 1'));
    await wait(3000);
    GameState game() => ProviderScope.containerOf(
      t.element(find.byType(GameScreen)),
    ).read(gameProvider((level: 1, memory: false)));
    while (game().phase != Phase.finished) {
      final plate = find.byWidgetPredicate(
        (w) => w is PizzaPlate && w.option.recipe == game().order.recipe,
      );
      final from = t.getCenter(plate);
      await t.timedDragFrom(
        from,
        t.getCenter(find.byKey(const ValueKey('tray'))) - from,
        const Duration(milliseconds: 500),
      );
      await wait(8000);
    }
    expect(save().stars, {1: 3});
    expect(save().coins, 30);

    await t.pumpWidget(const SizedBox());
    await wait(300);
    await app.main();
    await wait(5000);
    expect(save().stars, {1: 3});
    expect(find.bySemanticsLabel('Play level 2'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await wait(300);
  });
}
