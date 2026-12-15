import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/icon_art.dart';
import '../art/pizza_art.dart';
import '../art/scene_art.dart';
import '../core/palette.dart';
import '../core/save.dart';
import '../game/customer.dart';
import '../widgets/common.dart';
import '../widgets/stage.dart';
import 'home_screen.dart';

/// Everyone who visits, what they like, and how many times they were served.
class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});
  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> with SingleTickerProviderStateMixin, ClockMixin {
  @override
  Widget build(BuildContext context) {
    final hearts = ref.watch(saveProvider.select((s) => s.hearts));
    return Stage(
      scene: confettiScene,
      builder: (context, w) {
        final cell = (w - 190) / 5;
        return Stack(
          children: [
            Positioned(left: 16, top: 12, child: PicButton(Pic.back, label: 'Back', color: Palette.basil, onTap: () => context.canPop() ? context.pop() : context.go('/'))),
            for (final who in Customer.values)
              Positioned(
                left: 160 + (who.index % 5) * cell,
                top: 14 + (who.index ~/ 5) * 488,
                width: cell - 14,
                height: 474,
                child: Paper(
                  color: [const Color(0xFFFFF1B8), const Color(0xFFCDF1FF), const Color(0xFFD5F8CF), const Color(0xFFFFDBE9), const Color(0xFFE6DBFF)][(who.index + who.index ~/ 5) % 5],
                  padding: const EdgeInsets.all(14),
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(top: 10, child: FriendSpot(who, clock: clock, height: 350)),
                      Positioned(
                        bottom: 4,
                        left: 0,
                        right: 0,
                        height: 66,
                        child: FittedBox(child: Row(
                          children: [
                            const PicView(Pic.heart, size: 64),
                            Text(' ${hearts[who] ?? 0}', style: const TextStyle(fontSize: 48)),
                            const SizedBox(width: 10),
                            for (final t in who.likes) SizedBox.square(dimension: 58, child: ToppingView(t)),
                          ],
                        )),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
