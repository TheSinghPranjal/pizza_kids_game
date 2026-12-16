import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/icon_art.dart';
import '../art/scene_art.dart';
import '../core/palette.dart';
import '../core/save.dart';
import '../widgets/common.dart';
import '../widgets/grown_up_gate.dart';
import '../widgets/stage.dart';

enum _Gate { closed, asking, open }

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _Gate _gate = _Gate.closed;
  bool _sure = false;

  void _ask() => setState(() {
    _sure = false;
    _gate = _Gate.asking;
  });

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(saveProvider);
    void set(SaveData Function(SaveData) f) =>
        ref.read(saveProvider.notifier).update(f);
    final quiet = !s.music && !s.effects && !s.voices;
    final switches = [
      (
        Pic.music,
        'Music',
        s.music,
        Palette.pink,
        () => set((s) => s.copyWith(music: !s.music)),
      ),
      (
        Pic.speaker,
        'Sounds',
        s.effects,
        Palette.sky,
        () => set((s) => s.copyWith(effects: !s.effects)),
      ),
      (
        Pic.voice,
        'Voices',
        s.voices,
        Palette.basil,
        () => set((s) => s.copyWith(voices: !s.voices)),
      ),
      (
        Pic.buzz,
        'Vibration',
        s.vibration,
        Palette.grape,
        () => set((s) => s.copyWith(vibration: !s.vibration)),
      ),
      // At least one way to play always stays on.
      (
        Pic.hand,
        'Drag pizzas',
        s.drag,
        Palette.peach,
        () => set((s) => s.copyWith(drag: !s.drag, tap: s.drag ? true : s.tap)),
      ),
      (
        Pic.tap,
        'Tap pizzas',
        s.tap,
        Palette.tomato,
        () => set((s) => s.copyWith(tap: !s.tap, drag: s.tap ? true : s.drag)),
      ),
    ];
    return Stage(
      scene: confettiScene,
      builder: (context, w) => Stack(
        children: [
          Positioned(
            left: 16,
            top: 12,
            child: PicButton(
              Pic.back,
              label: 'Back',
              color: Palette.basil,
              size: 140,
              onTap: () => context.canPop() ? context.pop() : context.go('/'),
            ),
          ),
          Positioned(
            right: 16,
            top: 12,
            child: Stack(
              children: [
                PicButton(
                  Pic.speaker,
                  label: quiet ? 'All sound on' : 'Mute everything',
                  size: 140,
                  color: quiet ? const Color(0xFFB9AFC4) : Palette.sky,
                  onTap: () => set(
                    (s) =>
                        s.copyWith(music: quiet, effects: quiet, voices: quiet),
                  ),
                ),
                if (quiet)
                  const Positioned.fill(
                    child: IgnorePointer(child: CrossedOut(SizedBox())),
                  ),
              ],
            ),
          ),
          Center(
            child: SizedBox(
              width: 900,
              height: 690,
              child: Paper(
                radius: 70,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var row = 0; row < 2; row++)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final (pic, label, on, color, flip)
                              in switches.skip(row * 3).take(3))
                            SizedBox(
                              width: 240,
                              height: 270,
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  PicButton(
                                    pic,
                                    label: '$label ${on ? 'on' : 'off'}',
                                    size: 210,
                                    color: on ? color : const Color(0xFFCFC4BA),
                                    onTap: flip,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 14,
                                    child: IgnorePointer(
                                      child: PicView(
                                        on ? Pic.check : Pic.cross,
                                        size: 100,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            bottom: 20,
            child: Row(
              children: [
                for (final (pic, label, mode, color) in [
                  (Pic.sun, 'Day', Appearance.day, Palette.cheese),
                  (Pic.moon, 'Night', Appearance.night, Palette.grape),
                  (Pic.auto, 'Auto', Appearance.auto, Palette.sky),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: PicButton(
                      pic,
                      label: s.appearance == mode ? '$label on' : label,
                      size: 120,
                      color: s.appearance == mode
                          ? color
                          : const Color(0xFFCFC4BA),
                      onTap: () => set((s) => s.copyWith(appearance: mode)),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            right: 24,
            bottom: 20,
            child: Squishy(
              label: 'Grown-ups',
              onTap: _ask,
              child: const Paper(
                radius: 40,
                padding: EdgeInsets.fromLTRB(24, 12, 28, 12),
                child: Row(
                  children: [
                    PicView(Pic.lock, size: 66),
                    SizedBox(width: 10),
                    Text('Grown-ups', style: TextStyle(fontSize: 42)),
                  ],
                ),
              ),
            ),
          ),
          if (_gate != _Gate.closed)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _gate = _Gate.closed),
                child: ColoredBox(
                  color: const Color(0x99402060),
                  child: Center(
                    child: GestureDetector(
                      onTap: () {},
                      child: SizedBox(
                        width: 980,
                        child: Paper(
                          radius: 60,
                          padding: const EdgeInsets.all(50),
                          child: _gate == _Gate.asking
                              ? GrownUpQuestion(
                                  onAnswer: (right) => setState(
                                    () => _gate = right
                                        ? _Gate.open
                                        : _Gate.closed,
                                  ),
                                )
                              : _grownUps(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _grownUps() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'Works offline. The only time it uses the internet is to ask the store, when you are online, whether a newer game exists. No adverts, no accounts, and nothing about your child is collected. Progress is kept only on this device.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 42, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 24),
      WordButton(
        _sure ? 'Tap again to erase all progress' : 'Start again from level 1',
        Palette.peach,
        () {
          if (!_sure) return setState(() => _sure = true);
          ref.read(saveProvider.notifier).startAgain();
          context.go('/');
        },
      ),
      WordButton(
        'Licences',
        Palette.sky,
        () => showLicensePage(context: context, applicationName: 'Pizza Match'),
      ),
    ],
  );
}
