import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/save.dart';
import 'customer.dart';
import 'levels.dart';
import 'matching_engine.dart';

enum Phase { arriving, choosing, served, finished }

/// [memory] is the Memory Pizza mode: same levels, order hidden, no map stars.
typedef GameArgs = ({int level, bool memory});

class GameState {
  const GameState({
    required this.level,
    this.index = 0,
    this.phase = Phase.arriving,
    this.slips = 0,
    this.orderSlips = 0,
    this.selected,
    this.notes = const {},
    this.coinsWon = 0,
  });

  final LevelSpec level;
  final int index;
  final Phase phase;

  /// Wrong tries in this level, and for this customer.
  final int slips, orderSlips;

  /// The plate picked in tap mode.
  final int? selected;

  /// Plates already explained as wrong, and why.
  final Map<int, Mismatch> notes;
  final int coinsWon;

  Order get order => level.orders[index];
  List<PizzaOption> get options => level.options[index];
  bool get lastCustomer => index == level.orders.length - 1;
  int get stars => slips <= 1 ? 3 : slips <= 3 ? 2 : 1;

  GameState copyWith({
    Phase? phase,
    int? slips,
    int? orderSlips,
    int? Function()? selected,
    Map<int, Mismatch>? notes,
    int? coinsWon,
  }) => GameState(
    level: level,
    index: index,
    phase: phase ?? this.phase,
    slips: slips ?? this.slips,
    orderSlips: orderSlips ?? this.orderSlips,
    selected: selected == null ? this.selected : selected(),
    notes: notes ?? this.notes,
    coinsWon: coinsWon ?? this.coinsWon,
  );
}

final gameProvider = NotifierProvider.autoDispose
    .family<GameController, GameState, GameArgs>(GameController.new);

class GameController extends AutoDisposeFamilyNotifier<GameState, GameArgs> {
  static const _engine = PizzaMatchingEngine();

  SaveNotifier get _save => ref.read(saveProvider.notifier);

  @override
  GameState build(GameArgs arg) {
    final level = const LevelManager().level(arg.level);
    final r = ref.read(saveProvider).resume;
    if (!arg.memory && r != null && r.level == arg.level && r.customer < level.orders.length) {
      return GameState(level: level, index: r.customer, slips: r.slips);
    }
    return GameState(level: level);
  }

  /// The customer has reached the counter.
  void arrived() {
    if (state.phase == Phase.arriving) state = state.copyWith(phase: Phase.choosing);
  }

  void select(int option) {
    if (state.phase != Phase.choosing) return;
    state = state.copyWith(selected: () => state.selected == option ? null : option);
  }

  /// The single place a pizza is judged, for both dragging and tapping.
  bool deliver(int option) {
    if (state.phase != Phase.choosing) return false;
    final wrong = _engine.compare(state.order, state.options[option].recipe);
    if (wrong.isNotEmpty) {
      state = state.copyWith(
        slips: state.slips + 1,
        orderSlips: state.orderSlips + 1,
        selected: () => null,
        notes: {...state.notes, option: wrong.first},
      );
      _remember(state.index);
      return false;
    }
    final coins = state.orderSlips == 0 ? 15 : 10;
    state = state.copyWith(
      phase: Phase.served,
      selected: () => null,
      coinsWon: state.coinsWon + coins,
    );
    final done = state.lastCustomer, who = state.order.customer, n = state.level.number;
    _save.update(
      (s) => s.copyWith(
        coins: s.coins + coins,
        hearts: {...s.hearts, who: (s.hearts[who] ?? 0) + 1},
        recipes: {...s.recipes, state.order.recipe.code},
        tutorialDone: true,
        stars: done && !arg.memory && state.stars > (s.stars[n] ?? 0) ? {...s.stars, n: state.stars} : null,
      ),
    );
    _remember(done ? null : state.index + 1);
    return true;
  }

  /// Explains one more wrong plate. Returns false when there is nothing left.
  bool hint() {
    if (state.phase != Phase.choosing) return false;
    for (final o in state.options) {
      final why = _engine.compare(state.order, o.recipe);
      if (why.isNotEmpty && !state.notes.containsKey(o.id)) {
        state = state.copyWith(notes: {...state.notes, o.id: why.first});
        return true;
      }
    }
    return false;
  }

  void next() {
    if (state.phase != Phase.served) return;
    state = state.lastCustomer
        ? state.copyWith(phase: Phase.finished)
        : GameState(level: state.level, index: state.index + 1, slips: state.slips, coinsWon: state.coinsWon);
  }

  Customer? get following =>
      state.lastCustomer ? null : state.level.orders[state.index + 1].customer;

  void _remember(int? customer) {
    if (arg.memory) return;
    _save.update(
      (s) => s.copyWith(
        resume: () => customer == null ? null : (level: arg.level, customer: customer, slips: state.slips),
      ),
    );
  }
}
