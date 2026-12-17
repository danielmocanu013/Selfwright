# Style templates

Other looks for the app, to compare before choosing one. They change how it looks and moves, and where its parts sit: every feature and piece of data stays the same.

| Style | Look |
|---|---|
| `amber` | Amber text on black, monospaced and square, like an old terminal |
| `aurora` | See-through glass panels over a glowing gradient, soft and very round |
| `ink` | Warm paper, black ink and serif type, like a printed journal |
| `pop` | Bright yellow, thick black borders and hard shadows, loud and playful |

## Running one

From `python scripts/run.py`, pick **Run the app on the emulator** or **Install the app on the phone**, then pick a style. Or go straight to one:

```
python scripts/run.py run --style ink
python scripts/run.py phone --style ink
python scripts/run.py phone --style default
```

In VS Code, the **Selfwright (pick a style)** launch configuration asks which one to run.

All of them share the app's data, so what you add under one style shows under the others. Each style has its own fixed colours, so the app's light and dark setting has no effect on it.

## How it works

Each folder has its own `main.dart`, which sets the look and then starts the normal app. `lib/main.dart` never imports anything from here, so the normal build contains none of it. `style.dart` holds a style's colours, type and shapes, and `layout.dart` where things go and how they move.

A style fills the optional slots of `AppStyle` in `lib/app/style.dart`: the frame around every module, the order of the Planner's parts, its range and panel buttons, and the motion of pages, sheets and the calendar. A slot left empty keeps the app's own version, which is how the default stays unchanged.

## Adding one

1. Copy a folder and change its `style.dart` and `layout.dart`.
2. Give its `main.dart` a first line saying what it looks like. The runner shows that line in its menu, and finds the new folder by itself.
3. Embed its fonts: `python scripts/embed_fonts.py styles/name Family=regular.ttf,bold.ttf`
4. Add it to the `styles` list in `test/styles/styles_test.dart`, and to the `inputs` in `.vscode/launch.json` if you use that.

`test/styles/styles_test.dart` opens the main screens under every style and fails on anything that doesn't fit. To get pictures of them:

```
STYLE_PREVIEWS=tmp/styles flutter test test/styles/styles_test.dart
```
