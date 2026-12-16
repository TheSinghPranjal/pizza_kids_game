import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../game/customer.dart';
import '../game/levels.dart';

/// Where in a level the child stopped.
typedef Resume = ({int level, int customer, int slips});

/// `auto` follows the phone. Unknown saved values decode as `auto`.
enum Appearance { auto, day, night }

Appearance appearanceOf(Object? raw) => switch (raw) {
  'day' => Appearance.day,
  'night' => Appearance.night,
  _ => Appearance.auto,
};

class SaveData {
  const SaveData({
    this.stars = const {},
    this.coins = 0,
    this.hearts = const {},
    this.resume,
    this.tutorialDone = false,
    this.favourites = const [],
    this.recipes = const {},
    this.music = true,
    this.effects = true,
    this.voices = true,
    this.vibration = true,
    this.drag = true,
    this.tap = true,
    this.appearance = Appearance.auto,
  });

  static const version = 1;

  final Map<int, int> stars;
  final int coins;
  final Map<Customer, int> hearts;
  final Resume? resume;
  final bool tutorialDone;

  /// Free Play pizzas, newest first (see `FreePizza.encode`).
  final List<String> favourites;

  /// Codes of every recipe served so far.
  final Set<String> recipes;
  final bool music, effects, voices, vibration, drag, tap;
  final Appearance appearance;

  int get unlocked => min(LevelManager.count, stars.keys.fold(0, max) + 1);
  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  /// The unfinished level, or else the newest one.
  int get continueLevel => resume?.level ?? unlocked;

  SaveData copyWith({
    Map<int, int>? stars,
    int? coins,
    Map<Customer, int>? hearts,
    Resume? Function()? resume,
    bool? tutorialDone,
    List<String>? favourites,
    Set<String>? recipes,
    bool? music,
    bool? effects,
    bool? voices,
    bool? vibration,
    bool? drag,
    bool? tap,
    Appearance? appearance,
  }) => SaveData(
    stars: stars ?? this.stars,
    coins: coins ?? this.coins,
    hearts: hearts ?? this.hearts,
    resume: resume == null ? this.resume : resume(),
    tutorialDone: tutorialDone ?? this.tutorialDone,
    favourites: favourites ?? this.favourites,
    recipes: recipes ?? this.recipes,
    music: music ?? this.music,
    effects: effects ?? this.effects,
    voices: voices ?? this.voices,
    vibration: vibration ?? this.vibration,
    drag: drag ?? this.drag,
    tap: tap ?? this.tap,
    appearance: appearance ?? this.appearance,
  );

  String encode() => jsonEncode({
    'version': version,
    'stars': {for (final e in stars.entries) '${e.key}': e.value},
    'coins': coins,
    'hearts': {for (final e in hearts.entries) e.key.name: e.value},
    'resume': switch (resume) {
      final r? => [r.level, r.customer, r.slips],
      null => null,
    },
    'tutorialDone': tutorialDone,
    'favourites': favourites,
    'recipes': recipes.toList(),
    'switches': [music, effects, voices, vibration, drag, tap],
    'look': appearance.name,
  });

  /// A damaged save starts a new game rather than crashing on a child.
  factory SaveData.decode(String? text) {
    if (text == null) return const SaveData();
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      final sw = (j['switches'] as List?)?.cast<bool>() ?? const [];
      bool on(int i) => i >= sw.length || sw[i];
      final r = (j['resume'] as List?)?.cast<int>();
      return SaveData(
        stars: {
          for (final e in (j['stars'] as Map? ?? {}).entries)
            int.parse(e.key as String): e.value as int,
        },
        coins: j['coins'] as int? ?? 0,
        hearts: {
          for (final e in (j['hearts'] as Map? ?? {}).entries)
            ?Customer.values.asNameMap()[e.key]: e.value as int,
        },
        resume: r == null ? null : (level: r[0], customer: r[1], slips: r[2]),
        tutorialDone: j['tutorialDone'] as bool? ?? false,
        favourites: (j['favourites'] as List? ?? []).cast<String>(),
        recipes: (j['recipes'] as List? ?? []).cast<String>().toSet(),
        music: on(0),
        effects: on(1),
        voices: on(2),
        vibration: on(3),
        drag: on(4),
        tap: on(5) || !on(4),
        appearance: appearanceOf(j['look']),
      );
    } catch (_) {
      return const SaveData();
    }
  }
}

abstract interface class SaveStore {
  String? read();
  void write(String text);
}

class MemoryStore implements SaveStore {
  String? text;
  @override
  String? read() => text;
  @override
  void write(String t) => text = t;
}

class HiveStore implements SaveStore {
  HiveStore._(this._box);
  final Box<String> _box;
  static Future<HiveStore> open() async {
    await Hive.initFlutter();
    return HiveStore._(await Hive.openBox<String>('pizza_match'));
  }

  @override
  String? read() => _box.get('save');
  @override
  void write(String text) => _box.put('save', text);
}

final saveStoreProvider = Provider<SaveStore>((_) => MemoryStore());
final saveProvider = NotifierProvider<SaveNotifier, SaveData>(SaveNotifier.new);

class SaveNotifier extends Notifier<SaveData> {
  @override
  SaveData build() => SaveData.decode(ref.read(saveStoreProvider).read());

  void update(SaveData Function(SaveData) change) {
    state = change(state);
    ref.read(saveStoreProvider).write(state.encode());
  }

  /// Keeps the sound switches but forgets all progress.
  void startAgain() => update(
    (s) => SaveData(
      music: s.music,
      effects: s.effects,
      voices: s.voices,
      vibration: s.vibration,
      drag: s.drag,
      tap: s.tap,
      appearance: s.appearance,
    ),
  );
}
