# Art, animation and sound

All artwork is original and **drawn in code** (`lib/art`), so it is sharp at any size and shares one style:
wobbly cocoa ink lines (two passes), bright flat fill, crayon hatching, soft side shade.

| Set | Contents | File |
|---|---|---|
| Pizzas | 4 shapes, 4 crusts, 4 sauces, 2 cheeses, 15 toppings, layered crust → sauce → cheese → toppings | `pizza_art.dart` |
| Customers | 10 animals with idle, walk, greet, happy, confused, eating | `customer_art.dart` |
| Scenes | shop front, kitchen, map, trays, plates | `scene_art.dart` |
| Icons | all buttons and badges | `icon_art.dart` |

Same recipe code = same picture, always. Characters swap between three line drawings ("boiling" line)
for a hand-animated look.

| Motion | ms |
|---|---|
| Pick up | 160 |
| Return to plate | 320 |
| Fly to tray | 360 |
| Celebrate | 1000 |
| Screen change | 450 |

Audio in `assets/audio` is synthesised by `tool/make_audio.py` (no samples). Customers speak in
made-up babble, so there is nothing to translate. Font: Baloo 2 (SIL OFL, licence alongside).

## Tests
`flutter test` covers the engine, all 100 levels, saving, and the game screen on phone and tablet sizes.
`flutter test tool/preview.dart` writes screenshots to `build/preview`.
