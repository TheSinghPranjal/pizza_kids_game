import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/icon_art.dart';
import '../art/scene_art.dart';
import '../core/palette.dart';
import '../core/update.dart';
import '../game/customer.dart';
import '../widgets/common.dart';
import '../widgets/grown_up_gate.dart';
import '../widgets/stage.dart';
import 'home_screen.dart';

enum _Step { hello, asking, failed }

/// Blocks the game until the store build is installed. Words are local, never
/// from the store, and only a grown-up can leave for the store page.
class UpdateScreen extends ConsumerStatefulWidget {
  const UpdateScreen({super.key});
  @override
  ConsumerState<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends ConsumerState<UpdateScreen>
    with SingleTickerProviderStateMixin, ClockMixin {
  _Step _step = _Step.hello;

  Future<void> _answer(bool right) async {
    setState(() => _step = _Step.hello);
    final offer = ref.read(updateGateProvider).asData?.value;
    if (!right || offer == null) return;
    final opened = await ref.read(storeOpenerProvider).open(offer);
    if (mounted && !opened) setState(() => _step = _Step.failed);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Stage(
      scene: confettiScene,
      builder: (context, w) => Center(
        child: SizedBox(
          width: 1120,
          child: Paper(
            radius: 70,
            padding: const EdgeInsets.all(48),
            child: _step == _Step.asking
                ? GrownUpQuestion(onAnswer: _answer)
                : _hello(),
          ),
        ),
      ),
    ),
  );

  Widget _hello() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'A newer Pizza Match is ready',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 64),
      ),
      const SizedBox(height: 44),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          FriendSpot(Customer.panda, clock: clock, chef: true),
          PicButton(
            Pic.download,
            label: 'Get the new one',
            color: Palette.basil,
            size: 270,
            onTap: () => setState(() => _step = _Step.asking),
          ),
          FriendSpot(Customer.bunny, clock: clock),
        ],
      ),
      const SizedBox(height: 28),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PicView(Pic.lock, size: 60),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              _step == _Step.failed
                  ? 'The store did not open. Please update from there.'
                  : 'Ask a grown-up',
              style: const TextStyle(fontSize: 42),
            ),
          ),
        ],
      ),
    ],
  );
}
