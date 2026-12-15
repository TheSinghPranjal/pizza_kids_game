import 'package:flutter/painting.dart';

/// Storybook colours, turned up bright.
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

Color darker(Color c, [double by = .16]) => Color.lerp(c, const Color(0xFF6B2A3A), by)!;
Color lighter(Color c, [double by = .3]) => Color.lerp(c, const Color(0xFFFFFFFF), by)!;
