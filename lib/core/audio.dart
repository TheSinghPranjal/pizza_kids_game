import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/customer.dart';
import 'save.dart';

enum Sfx { door, tap, pick, drop, right, wrong, star, coin, munch, bake, level }

enum Say { hello, yay, hmm }

/// Plays files. Swapped for [SilentOutput] in tests.
abstract interface class SoundOutput {
  void effect(String file);
  void loop(String? file);
  void dispose();
}

class SilentOutput implements SoundOutput {
  final played = <String>[];
  @override
  void effect(String file) => played.add(file);
  @override
  void loop(String? file) {}
  @override
  void dispose() {}
}

class PlayerOutput implements SoundOutput {
  PlayerOutput() {
    // Nobody reads playback position, so don't poll it every frame.
    for (final p in [_music, ..._voices]) {
      p.positionUpdater = null;
    }
    _safely(() async {
      // Respect the silent switch and mix with whatever is already playing.
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    });
    _safely(() async {
      await _music.setReleaseMode(ReleaseMode.loop);
    });
  }

  final _music = AudioPlayer();
  final _voices = List.generate(6, (_) => AudioPlayer());
  int _next = 0;
  String? _playing;

  /// Sound must never be able to break the game.
  static Future<void> _safely(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      debugPrint('audio: $e');
    }
  }

  @override
  void effect(String file) {
    final p = _voices[_next = (_next + 1) % _voices.length];
    _safely(() async {
      await p.stop();
      await p.play(AssetSource('audio/$file.wav'), volume: .8);
    });
  }

  @override
  void loop(String? file) {
    if (file == _playing) return;
    _playing = file;
    _safely(() => file == null ? _music.stop() : _music.play(AssetSource('audio/$file.wav'), volume: .28));
  }

  @override
  void dispose() {
    for (final p in [_music, ..._voices]) {
      _safely(p.dispose);
    }
  }
}

final soundOutputProvider = Provider<SoundOutput>((_) => SilentOutput());

final audioProvider = Provider<GameAudio>((ref) {
  final audio = GameAudio(ref.read(soundOutputProvider), () => ref.read(saveProvider));
  ref.listen(saveProvider.select((s) => s.music), (_, _) => audio._refresh());
  final life = AppLifecycleListener(
    onHide: () => audio.paused = true,
    onShow: () => audio.paused = false,
  );
  ref.onDispose(life.dispose);
  return audio;
});

class GameAudio {
  GameAudio(this._out, this._save);
  final SoundOutput _out;
  final SaveData Function() _save;
  String? _song;
  bool _paused = false;

  set paused(bool v) {
    _paused = v;
    _refresh();
  }

  void _refresh() => _out.loop(_paused || !_save().music ? null : _song);

  void music(String song) {
    _song = 'music_$song';
    _refresh();
  }

  void play(Sfx s) {
    if (_save().effects) _out.effect(s.name);
  }

  void say(Customer who, Say what) {
    if (_save().voices) _out.effect('${who.name}_${what.name}');
  }

  void buzz({bool strong = false}) {
    if (!_save().vibration) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }
}
