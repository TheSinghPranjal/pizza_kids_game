import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/palette.dart';
import 'game/levels.dart';
import 'screens/free_play_screen.dart';
import 'screens/friends_screen.dart';
import 'screens/game_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/settings_screen.dart';

GoRouter buildRouter([String start = '/']) {
  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 450),
      child: build(state),
      transitionsBuilder: (context, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 1.08, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ),
  );
  Widget game(GoRouterState s, bool memory) {
    final level = (int.tryParse(s.pathParameters['level']!) ?? 1).clamp(1, LevelManager.count);
    final args = (level: level, memory: memory);
    return GameScreen(args, key: ValueKey(args));
  }

  return GoRouter(
    initialLocation: start,
    routes: [
      page('/', (_) => const HomeScreen()),
      page('/map', (_) => const MapScreen()),
      page('/play/:level', (s) => game(s, false)),
      page('/memory/:level', (s) => game(s, true)),
      page('/free', (_) => const FreePlayScreen()),
      page('/friends', (_) => const FriendsScreen()),
      page('/settings', (_) => const SettingsScreen()),
    ],
  );
}

class PizzaApp extends StatefulWidget {
  const PizzaApp({super.key, this.start = '/'});
  final String start;
  @override
  State<PizzaApp> createState() => _PizzaAppState();
}

class _PizzaAppState extends State<PizzaApp> {
  late final _router = buildRouter(widget.start);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Pizza Match',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Baloo',
      colorScheme: ColorScheme.fromSeed(seedColor: Palette.tomato),
      splashFactory: NoSplash.splashFactory,
    ),
    routerConfig: _router,
  );
}
