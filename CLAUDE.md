# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## State of the repo

Yacht (February 2020) was a Defold (Lua) dice game. **It now has an Odin / `js_wasm32` port in `odin/`, `web/` and `tools/`, which is the live code** (ported December 5, 2026). The Defold project (`Yacht/`), the 2020 screenshot and a printed scoresheet used as a reference were removed after the port; they are in git history: `git show c19a6ab:Yacht/...` (c19a6ab is the last Defold-era commit). Do not bring them back. Do not describe the game's deliberate design as a problem. `QUIRKS.md` lists what was kept from the original (including its large-straight rule) and what changed.

The user's knowledge base is the BOK at `/home/yermom/git/bok-of-splorr/splorr` (read `Home.md` first; this game's note is `Games/Yacht.md`). Relevant notes: `Tech/Odin wasm recipe.md`, `Tech/Release standard.md`, `Tech/Shipping to itch.io.md`, `Tech/GitHub Pages.md`, `Tech/LootLocker.md`, `Gotchas.md`.

## Commands

```bash
tools/test.sh               # native tests (odin/game), odin check of both packages for js_wasm32
tools/build.sh [--size]     # build/web (game.wasm, odin.js, index.html, lootlocker.js, img/, fonts/, audio/); --size for shipping
python3 -m http.server -d build/web 8000   # wasm cannot load from file://
tools/make_shots.sh         # assets/screenshots/*.png via headless Chrome (tools/shoot.mjs, Node's built-in WebSocket)
python3 tools/make_cover.py # assets/cover.png (630x500) from web/img
tools/pages.sh              # shipping build copied to docs/ for GitHub Pages (main, /docs); never commits or pushes
tools/ship.sh [--push]      # test, size build, zip; pushes to itch ONLY with --push. shippit.sh is a one-line wrapper
```

Packages are imported with `-collection:yc=odin`. The scripts pass `-vet-shadowing -vet-unused`.

**Never `git push`, run `tools/ship.sh --push`, `shippit.sh --push` or `butler push` unless the user explicitly says so**; "push" always means `git push`, "ship" always means itch.io. Ships go through Coxswain (`ship_today` first; one a day). Yacht's first Odin release is booked for December 30, 2026 (Coxswain #67).

## Architecture of the Odin port

- `odin/game` (package `game`, no platform imports, native-testable): `rules.odin` (dice, kept flags, the 14 categories with the original's evaluators, rounds, rolls, the bonus, SplitMix64), `ui.odin` (the `Screen` state machine, hit boxes at the Defold GUI's positions turned y-down on 640x480, mouse and key input, and a per-frame `Frame` of image and text commands plus sounds). Tests are `#+build !js` (`game_test.odin`; one plays 20 whole games through clicks).
- `odin/platform/web` (`#+build js`): `step` runs `game_frame` and replays the commands through the page's `draw_image` and `draw_text` imports; `platform_pointer`, `platform_click` and `platform_key` are the input exports; mute is loaded and saved through imports.
- `web/index.html`: a 640x480 canvas drawn at the device pixel ratio, the PNGs in `web/img` (the `IMAGE_FILES` order must match `Image` in `ui.odin`), Tangerine Bold via `@font-face`, the music as a looping `<audio>`, the roll sound through Web Audio (`SOUND_FILES` must match `Sound`), the key table (`KEY` must match `Key`), and the footer (credits, back links, a hidden LootLocker feedback link: `LL_KEY` is empty until the user makes a LootLocker game).

## Shipping (itch.io)

Page `thegrumpygamedev/yacht` (public since 2020, "Name your own price"; old Defold HTML5 and Windows uploads made in the dashboard, no butler channels). The browser build goes to a new `html` channel; on ship day the old uploads come off in the dashboard and the embed is "Click to launch in fullscreen". The dice sound is CC BY-NC 4.0: the payment setting is the author's call (see `ITCH_DESCRIPTION.md`). Release layout: `ITCH_DESCRIPTION.md`, `assets/cover.png`, `assets/screenshots/`, `tools/ship.sh`, `shippit.sh`.
