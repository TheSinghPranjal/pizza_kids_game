import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'save.dart';

/// Storybook colours, turned up bright. Outlines stay this cocoa in both looks.
abstract final class Palette {
  static const ink = Color(0xFF5A3524);
  static const cream = Color(0xFFFFF4DC);
  static const paper = Color(0xFFFFE9BF);
  static const tomato = Color(0xFFFF5B4D);
  static const cheese = Color(0xFFFFC933);
  static const basil = Color(0xFF45C46B);
  static const sky = Color(0xFF4CC3F5);
  static const peach = Color(0xFFFFA26B);
  static const pink = Color(0xFFFF82B2);
  static const grape = Color(0xFF9D73F2);
  static const wood = Color(0xFFD98E4F);
  static const white = Color(0xFFFFFFFF);
}

Color darker(Color c, [double by = .16]) =>
    Color.lerp(c, const Color(0xFF6B2A3A), by)!;
Color lighter(Color c, [double by = .3]) =>
    Color.lerp(c, const Color(0xFFFFFFFF), by)!;

/// Day keeps the colours the pictures were drawn with. Night is a warm dusk:
/// paper, words, sky, walls and the window. Toppings and animals do not change.
class Look {
  const Look({
    required this.isNight,
    required this.stage,
    required this.paper,
    required this.text,
    required this.skyTop,
    required this.skyBottom,
    required this.wall,
    required this.facade,
    required this.windowSky,
    required this.windowGlow,
    required this.moon,
    required this.cloud,
  });

  final bool isNight;
  final Color stage,
      paper,
      text,
      skyTop,
      skyBottom,
      wall,
      facade,
      windowSky,
      windowGlow,
      moon,
      cloud;

  static const day = Look(
    isNight: false,
    stage: Palette.cream,
    paper: Palette.cream,
    text: Palette.ink,
    skyTop: Color(0xFF5CCBFF),
    skyBottom: Color(0xFFD4F4FF),
    wall: Color(0x2EFF9F40),
    facade: Color(0xFFFF8FB8),
    windowSky: Color(0xFF8ADCFF),
    windowGlow: Color(0xFFFFE98A),
    moon: Color(0xFFFFE04A),
    cloud: Palette.white,
  );

  static const night = Look(
    isNight: true,
    stage: Color(0xFF241C30),
    paper: Color(0xFF3A2C42),
    text: Color(0xFFFFF1D6),
    skyTop: Color(0xFF3E4C86),
    skyBottom: Color(0xFF2A1E38),
    wall: Color(0x66C47A4A),
    facade: Color(0xFF7A3E58),
    windowSky: Color(0xFF1E2A4A),
    windowGlow: Color(0xFFFFC56A),
    moon: Color(0xFFFFF4C8),
    cloud: Color(0xFFD9D4EA),
  );
}

/// Lets paper panels follow the look without each one watching the save.
class LookScope extends InheritedWidget {
  const LookScope({super.key, required this.look, required super.child});
  final Look look;

  static Look of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LookScope>()?.look ?? Look.day;

  @override
  bool updateShouldNotify(LookScope old) => old.look.isNight != look.isNight;
}

final platformBrightnessProvider =
    NotifierProvider<PlatformBrightness, Brightness>(PlatformBrightness.new);

class PlatformBrightness extends Notifier<Brightness>
    with WidgetsBindingObserver {
  @override
  Brightness build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    return WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }

  @override
  void didChangePlatformBrightness() {
    state = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }
}

final lookProvider = Provider<Look>((ref) {
  final appearance = ref.watch(saveProvider.select((s) => s.appearance));
  final brightness = ref.watch(platformBrightnessProvider);
  final night = switch (appearance) {
    Appearance.day => false,
    Appearance.night => true,
    Appearance.auto => brightness == Brightness.dark,
  };
  return night ? Look.night : Look.day;
});
