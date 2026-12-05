# Quirks of the original, and what the port did with them

The Odin port keeps the 2020 Defold game's rules, screens, positions, colours and text. Where the original had a quirk, it is listed here with what the port does. "Kept" means the port behaves as the 2020 game did.

## Kept

- **Large straight scores 40 for any five different faces**, including 1-2-3-4-6 and 1-3-4-5-6, which are not straights. The original only checked that no face repeats. Kept; the author's call whether to change it.
- **A Yacht is not a full house**: full house needs exactly three of one face and exactly two of another.
- **The last game's final pick carries over.** After a game ends, the category chosen for round 13 is still selected (and Commit lit) on the first scoring screen of the next game, if the player opens it without choosing. Kept.
- **The stats button does nothing.** It was a "TODO: make stats screen!" in the original. It still highlights on hover and does nothing.
- **"Bonus" is greyed out on the scoring sheet** and shows 35 once the upper section reaches 63 (it cannot be chosen).
- Category labels while scoring read "Aces(+3)" (no space) for an open category and "Aces 3" for a scored one, as in the original.
- The dice keep re-rolling every frame during the half-second shake; the faces at the end are the result.
- The main menu shows five dice behind the fade (rolled at start-up), and the last game's dice after a game.

## Changed

- **Help and Info** opened pages on grumpygamedev.gitlab.io, which no longer exist. They now open a How to play page and an About page (credits) inside the game; a click or any key goes back.
- **"Threes"**: the original's label table said "Three" for the Threes category; the port says "Threes".
- **Keyboard play is new**: 1 to 5 keep dice, R rolls, S (or Enter) opens scoring, Up and Down choose a category, Enter commits, Escape cancels, M mutes, H and I open help and about.
- **Mute** is remembered in localStorage (`yacht:muted`) instead of Defold's save file. Music starts on the first click or key press (browsers block sound until then).
- The shake timer uses the frame time; the original used `os.clock()` (processor time), which made the shake length depend on the machine.
- The random number generator is the port's own (SplitMix64, seeded from the page).
- Before the pointer first moves, nothing shows as hovered.
