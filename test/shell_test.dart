import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_kids_game/app.dart';
import 'package:pizza_kids_game/core/audio.dart';
import 'package:pizza_kids_game/core/palette.dart';
import 'package:pizza_kids_game/core/save.dart';
import 'package:pizza_kids_game/core/update.dart';
import 'package:pizza_kids_game/screens/game_screen.dart';

class _OfferLookup implements StoreLookup {
  _OfferLookup(this.offer);
  final UpdateOffer? offer;
  @override
  Future<UpdateOffer?> check() async => offer;
}

class _ThrowingLookup implements StoreLookup {
  @override
  Future<UpdateOffer?> check() async => throw StateError('offline');
}

class _HungLookup implements StoreLookup {
  @override
  Future<UpdateOffer?> check() => Completer<UpdateOffer?>().future;
}

const _apple = 'https://apps.apple.com/app/id1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('store check', () {
    test('odd versions are not newer', () {
      expect(storeVersionIsNewer('1.0.0', ''), isFalse);
      expect(storeVersionIsNewer('1.0.0', 'newer'), isFalse);
      expect(storeVersionIsNewer('1.0.0', '1.2.3.4.5'), isFalse);
      expect(
        storeVersionIsNewer('1.0.0', '123456789012345678901234567890123'),
        isFalse,
      );
      expect(storeVersionIsNewer('1.0.0', '1.0.0'), isFalse);
      expect(storeVersionIsNewer('2.0.0', '1.9.9'), isFalse);
      expect(storeVersionIsNewer('1.0.0', '1.0.1'), isTrue);
    });

    test('only allowlisted store pages open', () async {
      expect(allowedStoreUrl(Uri.parse('javascript:alert(1)')), isFalse);
      expect(allowedStoreUrl(Uri.parse('https://evil.example/app')), isFalse);
      expect(
        allowedStoreUrl(Uri.parse('http://apps.apple.com/app/id1')),
        isFalse,
      );
      expect(allowedStoreUrl(Uri.parse('file:///tmp/app')), isFalse);
      expect(allowedStoreUrl(Uri.parse(_apple)), isTrue);
      expect(
        allowedStoreUrl(Uri.parse('itms-apps://apps.apple.com/app/id1')),
        isTrue,
      );
      expect(allowedStoreUrl(playListing), isTrue);
      expect(
        allowedStoreUrl(Uri.parse('market://details?id=$androidApplicationId')),
        isTrue,
      );
      expect(
        allowedStoreUrl(Uri.parse('market://details?id=other.app')),
        isFalse,
      );

      final opened = <Uri>[];
      final opener = StoreOpener(
        launch: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      expect(
        await opener.open(
          UpdateOffer(storeUrl: Uri.parse('javascript:alert(1)')),
        ),
        isFalse,
      );
      expect(
        await opener.open(
          UpdateOffer(storeUrl: Uri.parse('https://evil.example/app')),
        ),
        isFalse,
      );
      expect(opened, isEmpty);
      expect(
        await opener.open(UpdateOffer(storeUrl: Uri.parse(_apple))),
        isTrue,
      );
      expect(opened.single.toString(), _apple);
    });

    test('a bad store page or a messy version does not become an offer', () {
      UpdateOffer? from(String version, String url) => offerFromAppleBody(
        '1.0.0',
        jsonEncode({
          'results': [
            {
              'version': version,
              'trackViewUrl': url,
              'releaseNotes': 'ignore me',
            },
          ],
        }),
      );
      expect(from('1.2.0', 'javascript:alert(1)'), isNull);
      expect(from('1.2.0', 'https://evil.example/app'), isNull);
      expect(from('1.2.3.4.5', _apple), isNull);
      expect(from('1.0.0', _apple), isNull);
      expect(from('1.1.0', _apple)?.storeUrl.toString(), _apple);
    });

    test('an iPad too old for the new build keeps playing', () {
      final body = jsonEncode({
        'results': [
          {'version': '2.0.0', 'trackViewUrl': _apple, 'minimumOsVersion': '18.0'},
        ],
      });
      expect(offerFromAppleBody('1.0.0', body, os: '16.7.2'), isNull);
      expect(offerFromAppleBody('1.0.0', body, os: '18.1'), isNotNull);
      expect(offerFromAppleBody('1.0.0', body), isNotNull);
    });

    test('an unknown look is auto, and starting again keeps it', () {
      expect(SaveData.decode('{"look":"sparkle"}').appearance, Appearance.auto);
      expect(SaveData.decode('{"look":"night"}').appearance, Appearance.night);
      final encoded = const SaveData(
        music: false,
        coins: 9,
        appearance: Appearance.night,
      ).encode();
      final raw = jsonDecode(encoded) as Map<String, dynamic>;
      expect((raw['switches'] as List).first, isFalse);
      expect(raw['look'], 'night');
      final store = MemoryStore()..text = encoded;
      final box = ProviderContainer(
        overrides: [saveStoreProvider.overrideWithValue(store)],
      );
      addTearDown(box.dispose);
      box.read(saveProvider.notifier).startAgain();
      final kept = box.read(saveProvider);
      expect(kept.appearance, Appearance.night);
      expect(kept.coins, 0);
      expect(kept.music, isFalse);
    });

    test('vibration off asks for no haptic', () {
      expect(hapticFor(Feel.tap, vibration: false), isNull);
      expect(hapticFor(Feel.yes, vibration: false), isNull);
      expect(hapticFor(Feel.no, vibration: false), isNull);
      expect(hapticFor(Feel.cheer, vibration: false), isNull);
      expect(hapticFor(Feel.over, vibration: false), isNull);
      expect(hapticFor(Feel.over, vibration: true), HapticKind.click);
      expect(hapticFor(Feel.tap, vibration: true), HapticKind.light);
      expect(hapticFor(Feel.yes, vibration: true), HapticKind.light);
      expect(hapticFor(Feel.no, vibration: true), HapticKind.click);
      expect(hapticFor(Feel.cheer, vibration: true), HapticKind.medium);
    });
  });

  group('on screen', () {
    Future<void> close(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    }

    Future<void> show(
      WidgetTester t, {
      StoreLookup? lookup,
      StoreOpener? opener,
      String start = '/',
      Brightness? brightness,
    }) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(844, 390);
      addTearDown(t.view.reset);
      if (brightness != null) {
        t.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            saveStoreProvider.overrideWithValue(MemoryStore()),
            soundOutputProvider.overrideWithValue(SilentOutput()),
            if (lookup != null) storeLookupProvider.overrideWithValue(lookup),
            if (opener != null) storeOpenerProvider.overrideWithValue(opener),
          ],
          child: PizzaApp(start: start),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('play stays quiet until the check finishes', (t) async {
      await show(t, lookup: _HungLookup());
      expect(
        t
            .getSemantics(find.bySemanticsLabel('Play level 1'))
            .flagsCollection
            .isEnabled,
        Tristate.isFalse,
      );
      expect(find.text('A newer Pizza Match is ready'), findsNothing);
      await close(t);
    });

    testWidgets('offline, errors, timeouts and a current build stay home', (
      t,
    ) async {
      await show(t, lookup: _ThrowingLookup());
      expect(find.text('Little Pizzeria'), findsWidgets);
      expect(find.text('A newer Pizza Match is ready'), findsNothing);
      await close(t);

      await show(t, lookup: _HungLookup());
      await t.pump(const Duration(seconds: 4));
      await t.pump();
      expect(find.text('Little Pizzeria'), findsWidgets);
      expect(find.text('A newer Pizza Match is ready'), findsNothing);
      expect(
        t
            .getSemantics(find.bySemanticsLabel('Play level 1'))
            .flagsCollection
            .isEnabled,
        Tristate.isTrue,
      );
      await close(t);

      await show(t, lookup: _OfferLookup(null));
      expect(find.text('A newer Pizza Match is ready'), findsNothing);
      await close(t);
    });

    testWidgets('a newer build blocks play, including a level link', (t) async {
      final offer = UpdateOffer(storeUrl: Uri.parse(_apple));
      await show(t, lookup: _OfferLookup(offer), start: '/play/1');
      expect(find.text('A newer Pizza Match is ready'), findsOneWidget);
      expect(find.byType(GameScreen), findsNothing);
      final navigator = t.state<NavigatorState>(find.byType(Navigator).last);
      // A blocked back is reported as handled, and the screen stays.
      expect(await navigator.maybePop(), isTrue);
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.text('A newer Pizza Match is ready'), findsOneWidget);
      expect(find.byType(GameScreen), findsNothing);
      await close(t);
    });

    testWidgets('only a grown-up can leave for the store', (t) async {
      final opened = <Uri>[];
      var works = true;
      await show(
        t,
        lookup: _OfferLookup(UpdateOffer(storeUrl: Uri.parse(_apple))),
        opener: StoreOpener(
          launch: (uri) async {
            opened.add(uri);
            return works;
          },
        ),
      );
      Future<void> answer({required bool right}) async {
        await t.tap(find.bySemanticsLabel('Get the new one'));
        await t.pump();
        final sum = t.widget<Text>(find.textContaining('×')).data!;
        final n = RegExp(r'\d+').allMatches(sum).map((m) => int.parse(m[0]!));
        final product = n.first * n.last;
        await t.tap(find.text('${right ? product : product + 10}'));
        await t.pump();
      }

      await answer(right: false);
      expect(opened, isEmpty);
      await answer(right: true);
      expect(opened.single.toString(), _apple);
      expect(find.text('Ask a grown-up'), findsOneWidget);
      works = false;
      await answer(right: true);
      await t.pump();
      expect(find.textContaining('did not open'), findsOneWidget);
      await close(t);
    });

    testWidgets('cards that stay bright at night keep dark words', (t) async {
      await show(t, brightness: Brightness.dark, start: '/friends');
      expect(
        DefaultTextStyle.of(t.element(find.text(' 0').first)).style.color,
        Palette.ink,
      );
      await close(t);
    });

    testWidgets('auto with a dark phone uses the night words', (t) async {
      await show(t, brightness: Brightness.dark);
      expect(
        DefaultTextStyle.of(
          t.element(find.text('Little Pizzeria').first),
        ).style.color,
        Look.night.text,
      );
      await close(t);
    });
  });
}
