# Yacht

The dice game Yacht: thirteen rounds, five dice, three rolls a round, then a scoring category for the round.

**Play:** https://playdeezgames.github.io/yacht/ (GitHub Pages) · itch.io: https://thegrumpygamedev.itch.io/yacht

Made by TheGrumpyGameDev in Defold (Lua) in February 2020. Rebuilt in Odin and WebAssembly in December 2026 by an AI agent (Claude Code) at the author's direction; the rules, screens and art are the original's (see `QUIRKS.md` for what was kept and what changed).

# Terms

* Game: a game of Yacht lasts for 13 rounds
* Round: a round consists of one initial roll, up to two re-rolls, and then a score assignment

# Controls

The mouse: click the dice to keep them, then Roll or Score. Keys also work: 1 to 5 keep dice, R rolls, S scores, Up and Down choose a category, Enter commits, Escape cancels, M mutes, H and I open the help and about pages.

# Building

Needs the Odin compiler (`js_wasm32` target; no emscripten).

```bash
tools/test.sh               # native tests of odin/game, odin check of both packages for js_wasm32
tools/build.sh [--size]     # build/web; serve it with: python3 -m http.server -d build/web 8000
tools/pages.sh              # shipping build copied to docs/ for GitHub Pages (main, /docs)
tools/ship.sh [--push]      # itch.io zip; pushes only with --push (shippit.sh wraps it)
tools/make_shots.sh         # assets/screenshots/ through headless Chrome (tools/shoot.mjs)
python3 tools/make_cover.py # assets/cover.png
```

The Defold original is in git history: `git show c19a6ab:Yacht/game/state.lua` (c19a6ab is the last commit with the Defold project).

# Credits

* Dice: game-icons.net by Delapouite (CC BY 3.0)
* Music: "Un coin loin du monde" by Komiku
* Dice sound: "Dice Rolling" by glenrj, freesound.org #192175 (CC BY-NC 4.0)
* Font: Tangerine by Toshi Omagari (SIL Open Font License, `web/fonts/OFL.txt`)
