import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pizza_kids_game/app.dart';
import 'package:pizza_kids_game/art/customer_art.dart';
import 'package:pizza_kids_game/art/icon_art.dart';
import 'package:pizza_kids_game/art/pizza_art.dart';
import 'package:pizza_kids_game/core/palette.dart';
import 'package:pizza_kids_game/core/save.dart';
import 'package:pizza_kids_game/game/customer.dart';
import 'package:pizza_kids_game/game/game_controller.dart';
import 'package:pizza_kids_game/game/recipe.dart';
import 'package:pizza_kids_game/screens/game_screen.dart';
import 'package:pizza_kids_game/widgets/pizza_plate.dart';

Future<void> png(String name, int w, int h, void Function(Canvas) draw) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..drawColor(const Color(0xFFFFF4DC), BlendMode.src);
  draw(c);
  final img = await rec.endRecording().toImage(w, h);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/preview/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

const phone = Size(844, 390), tablet = Size(1024, 768);

Future<void> shot(WidgetTester t, String name, String route, Size size, {SaveData save = const SaveData(), Future<void> Function()? act}) async {
  t.view.devicePixelRatio = 1.5;
  t.view.physicalSize = size * 1.5;
  final key = GlobalKey();
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: ProviderScope(
      key: UniqueKey(),
      overrides: [saveStoreProvider.overrideWithValue(MemoryStore()..text = save.encode())],
      child: PizzaApp(start: route),
    ),
  ));
  for (var i = 0; i < 30; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await act?.call();
  await t.runAsync(() async {
    final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/preview/$name.png').writeAsBytesSync(b!.buffer.asUint8List());
  });
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 6));
}

Future<void> serve(WidgetTester t) async {
  final s = ProviderScope.containerOf(t.element(find.byType(GameScreen))).read(gameProvider((level: 1, memory: false)));
  await t.tap(find.byWidgetPredicate((w) => w is PizzaPlate && w.option.recipe == s.order.recipe));
  await t.pump();
  await t.tap(find.byKey(const ValueKey('tray')));
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Baloo')..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
    await font.load();
  });
  testWidgets('screens', (t) async {
    final some = SaveData(stars: {for (var i = 1; i < 24; i++) i: 1 + i % 3}, coins: 420, tutorialDone: true, hearts: const {Customer.panda: 4});
    final all = SaveData(stars: {for (var i = 1; i < 101; i++) i: 3}, coins: 4200, tutorialDone: true);
    for (final (n, z) in [('phone', phone), ('tablet', tablet)]) {
      await shot(t, '${n}_home', '/', z, save: some);
      await shot(t, '${n}_level1', '/play/1', z);
      await shot(t, '${n}_level30', '/play/30', z, save: some);
      await shot(t, '${n}_level72', '/play/72', z, save: all);
      await shot(t, '${n}_level96', '/play/96', z, save: all);
      await shot(t, '${n}_wrong', '/play/60', z, save: all, act: () async {
        await t.tap(find.bySemanticsLabel('Hint'));
        await t.tap(find.bySemanticsLabel('Hint'));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
      });
      await shot(t, '${n}_eat', '/play/1', z, act: () async {
        await serve(t);
        for (var i = 0; i < 17; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
      });
      await shot(t, '${n}_done', '/play/1', z, act: () async {
        for (var k = 0; k < 2; k++) {
          await serve(t);
          for (var i = 0; i < 78; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
        }
      });
      await shot(t, '${n}_map', '/map', z, save: some);
      await shot(t, '${n}_free', '/free', z, save: some, act: () async {
        for (final l in ['corn', 'olive', 'basil', 'tomato', 'corn', 'olive']) {
          await t.tap(find.bySemanticsLabel(l));
          await t.pump(const Duration(milliseconds: 300));
        }
      });
      await shot(t, '${n}_friends', '/friends', z, save: some);
      await shot(t, '${n}_settings', '/settings', z, save: some);
    }
  });
  testWidgets('icons', (tester) async {
    await tester.runAsync(() => png('icons', 1200, 800, (c) {
      for (final p in Pic.values) {
        c.save();
        c.translate(75 + (p.index % 8) * 150, 80 + (p.index ~/ 8) * 180);
        c.drawCircle(Offset.zero, 68, Paint()..color = Palette.sky);
        IconArt.paint(c, p);
        c.restore();
      }
    }));
  });
  testWidgets('app icon', (tester) async {
    await tester.runAsync(() => png('icon', 1024, 1024, (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, 1024, 1024), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF62D0FF), Color(0xFF2FA6EE)]).createShader(const Rect.fromLTWH(0, 0, 1024, 1024)));
      c.save();
      c.translate(512, 700);
      c.scale(2.5);
      PizzaArt.paint(c, Recipe.parse('Bpbv'));
      c.restore();
      c.save();
      c.translate(512, 1240);
      c.scale(2.75);
      paintCustomer(c, Customer.panda, mood: Mood.greet);
      c.restore();
      c.translate(512, 185);
      c.scale(3.4);
      IconArt.paint(c, Pic.chef);
    }));
  });
  testWidgets('art sheets', (tester) async {
    await tester.runAsync(() async {
      await png('customers', 1500, 1380, (c) {
        for (final w in Customer.values) {
          final mood = Mood.values[w.index % 5];
          for (final (r, m) in [Mood.idle, mood].indexed) {
            c.save();
            c.translate(150 + (w.index % 5) * 300, 330 + (w.index ~/ 5) * 340 + r * 680);
            c.scale(.72);
            paintCustomer(c, w, t: .7, mood: m);
            c.restore();
          }
        }
      });
      await png('pizzas', 1600, 1200, (c) {
        const codes = ['p', 'pm', 'Spkc', 'HPpmvo', 'XWsjnb', 'Qhyaz', 'KCpmvko', 'Upm/kc', 'NPmtac', 'Ipv', 'Bpv', 'CKpmkvcb'];
        for (final (i, code) in codes.indexed) {
          c.save();
          c.translate(200 + (i % 4) * 400, 200 + (i ~/ 4) * 400);
          c.scale(.9);
          PizzaArt.paint(c, Recipe.parse(code));
          c.restore();
        }
      });
      await png('toppings', 1500, 900, (c) {
        for (final t in Topping.values) {
          c.save();
          c.translate(150 + (t.index % 5) * 300, 150 + (t.index ~/ 5) * 300);
          c.scale(2.6);
          ToppingArt.paint(c, t);
          c.restore();
        }
      });
    });
  });
}
