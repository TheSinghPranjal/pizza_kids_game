import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/palette.dart';
import 'core/save.dart';
import 'core/update.dart';
import 'game/levels.dart';
import 'screens/free_play_screen.dart';
import 'screens/friends_screen.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/update_screen.dart';

class LaunchHold {
  LaunchHold(String start) {
    if (start != '/' && start != '/update') destination = start;
  }

  String? destination;
  bool released = false;
}

GoRouter buildRouter({
  required Listenable refresh,
  required LaunchHold hold,
  required AsyncValue<UpdateOffer?> Function() gate,
}) {
  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 450),
      child: build(state),
      transitionsBuilder: (context, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(
            begin: 1.08,
            end: 1.0,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ),
  );
  Widget game(GoRouterState s, bool memory) {
    final level = (int.tryParse(s.pathParameters['level']!) ?? 1).clamp(
      1,
      LevelManager.count,
    );
    final args = (level: level, memory: memory);
    return GameScreen(args, key: ValueKey(args));
  }

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.uri.path;
      final async = gate();
      if (async.isLoading) return path == '/' ? null : '/';
      if (async.asData?.value != null) {
        return path == '/update' ? null : '/update';
      }
      if (!hold.released && hold.destination != null && path == '/') {
        hold.released = true;
        return hold.destination;
      }
      if (path == '/update') return '/';
      return null;
    },
    routes: [
      page('/', (_) => const HomeScreen()),
      page('/map', (_) => const MapScreen()),
      page('/play/:level', (s) => game(s, false)),
      page('/memory/:level', (s) => game(s, true)),
      page('/free', (_) => const FreePlayScreen()),
      page('/friends', (_) => const FriendsScreen()),
      page('/settings', (_) => const SettingsScreen()),
      page('/update', (_) => const UpdateScreen()),
    ],
  );
}

ThemeData storyTheme(Look look) => ThemeData(
  fontFamily: 'Baloo',
  brightness: look.isNight ? Brightness.dark : Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.tomato,
    brightness: look.isNight ? Brightness.dark : Brightness.light,
  ),
  splashFactory: NoSplash.splashFactory,
  scaffoldBackgroundColor: look.stage,
);

class PizzaApp extends ConsumerStatefulWidget {
  const PizzaApp({super.key, this.start = '/'});
  final String start;
  @override
  ConsumerState<PizzaApp> createState() => _PizzaAppState();
}

class _PizzaAppState extends ConsumerState<PizzaApp> {
  final _tick = ValueNotifier(0);
  late final LaunchHold _hold = LaunchHold(widget.start);
  late final GoRouter _router = buildRouter(
    refresh: _tick,
    hold: _hold,
    gate: () => ref.read(updateGateProvider),
  );

  @override
  void dispose() {
    _router.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateGateProvider, (_, next) {
      if (next.isLoading) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _tick.value++;
        if (next.asData?.value != null) {
          _router.go('/update');
          return;
        }
        final dest = _hold.destination;
        if (!_hold.released && dest != null) {
          _hold.released = true;
          _router.go(dest);
        }
      });
    });
    final appearance = ref.watch(saveProvider.select((s) => s.appearance));
    return MaterialApp.router(
      title: 'Pizza Match',
      debugShowCheckedModeBanner: false,
      theme: storyTheme(Look.day),
      darkTheme: storyTheme(Look.night),
      themeMode: switch (appearance) {
        Appearance.day => ThemeMode.light,
        Appearance.night => ThemeMode.dark,
        Appearance.auto => ThemeMode.system,
      },
      routerConfig: _router,
    );
  }
}
