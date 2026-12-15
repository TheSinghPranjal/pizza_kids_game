import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/audio.dart';
import 'core/save.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Baloo 2'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  SaveStore store;
  try {
    store = await HiveStore.open();
  } catch (e) {
    // Still playable, just without saving.
    debugPrint('save: $e');
    store = MemoryStore();
  }
  runApp(
    ProviderScope(
      overrides: [
        saveStoreProvider.overrideWithValue(store),
        soundOutputProvider.overrideWith((ref) {
          final out = PlayerOutput();
          ref.onDispose(out.dispose);
          return out;
        }),
      ],
      child: const PizzaApp(),
    ),
  );
}
