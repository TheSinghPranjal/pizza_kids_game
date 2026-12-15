# Pizza Match: Little Pizzeria

A picture-matching pizza game for children aged about 3 to 8. Landscape, offline, no adverts, no data collected.

```
flutter run                              # play
flutter test                             # rules, all 100 levels, screens
flutter test integration_test -d <id>    # plays the real app on a device
flutter test tool/preview.dart           # screenshots + app icon → build/preview
python3 tool/make_audio.py               # rebuild the sounds
```

Docs: [architecture](docs/ARCHITECTURE.md) · [game design](docs/GAME_DESIGN.md) · [art and sound](docs/ASSETS.md)

Levels are one line each in `lib/game/levels.dart`; the letter codes are explained in `lib/game/recipe.dart`.
