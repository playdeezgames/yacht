// Screens, hit boxes, input and the per-frame draw list. Positions are the Defold GUI's, turned to y-down
// (y = 480 - defold_y) on a 640 by 480 screen. No platform imports.
package game

import "core:fmt"

SCREEN_WIDTH :: 640
SCREEN_HEIGHT :: 480

Screen :: enum u8 {
	Main_Menu,
	Shaking,
	Rolling,
	Scoring,
	Ending,
	Help, // new: the original opened a web page (now gone) for these two
	Info,
}

// Order must match IMAGE_FILES in web/index.html.
Image :: enum u8 {
	Background,
	Fade,
	Die_1,
	Die_2,
	Die_3,
	Die_4,
	Die_5,
	Die_6,
	Keep,
	Die_Hover,
	Title,
	Play,
	Play_Hover,
	Mute,
	Mute_Hover,
	Unmute,
	Unmute_Hover,
	Help,
	Help_Hover,
	Info,
	Info_Hover,
	Stats,
	Stats_Hover,
}

// Order must match SOUND_FILES in web/index.html.
Sound :: enum u8 {
	Roll,
}

// Keys the page passes in (web/index.html maps the browser's key names to these).
Key :: enum u8 {
	Enter,
	Escape,
	Up,
	Down,
	Die_1,
	Die_2,
	Die_3,
	Die_4,
	Die_5,
	Roll,
	Score,
	Mute,
	Help,
	Info,
}

Rgb :: [3]f32

WHITE :: Rgb{1, 1, 1}
GREY :: Rgb{0.5, 0.5, 0.5}
ROLL_HOVER :: Rgb{0.6, 1, 1}
HOVER :: Rgb{0.6, 1, 0.6}
SELECTED :: Rgb{0.6, 0.6, 1}
SELECTED_HOVER :: Rgb{0.6, 1, 1}

Box :: struct {
	x, y, w, h: f32, // centre and size
}

inside :: proc(b: Box, x, y: f32) -> bool {
	return x >= b.x - b.w / 2 && x < b.x + b.w / 2 && y >= b.y - b.h / 2 && y < b.y + b.h / 2
}

Command_Kind :: enum u8 {
	Image,
	Text,
}

Command :: struct {
	kind:  Command_Kind,
	image: Image,
	box:   Box,
	alpha: f32,
	text:  string, // on the temp allocator; the page draws it before the frame ends
	size:  f32, // font size in pixels (the Defold fonts: 30 and 60)
	color: Rgb,
}

MAX_COMMANDS :: 96
MAX_SOUNDS :: 4

Frame :: struct {
	commands:      [MAX_COMMANDS]Command,
	command_count: int,
	sounds:        [MAX_SOUNDS]Sound,
	sound_count:   int,
}

// Hover targets. One enum so each screen can say which is under the pointer.
Target :: enum u8 {
	None,
	Die_1,
	Die_2,
	Die_3,
	Die_4,
	Die_5,
	Roll,
	Score,
	Play,
	Mute,
	Help,
	Info,
	Stats,
	Cancel,
	Commit,
	Main_Menu,
	Back,
	Category, // with hover_category
}

Game :: struct {
	using rules:    Rules,
	screen:         Screen,
	muted:          bool,
	mute_changed:   bool, // set when the player toggles mute; the platform saves it and clears the flag
	pointer_x:      f32,
	pointer_y:      f32,
	hover:          Target,
	hover_category: Category,
	frame:          Frame,
}

DIE_X := [DICE_COUNT]f32{64, 192, 320, 448, 576}
DIE_Y :: 240

// Main menu buttons.
TITLE_BOX :: Box{320, 240, 343, 100}
PLAY_BOX :: Box{320, 360, 115, 115}
MUTE_BOX :: Box{32, 448, 57, 57}
INFO_BOX :: Box{32, 32, 57, 57}
HELP_BOX :: Box{608, 32, 57, 57}
STATS_BOX :: Box{608, 448, 57, 57}

// Rolling screen.
ROLL_BOX :: Box{160, 360, 320, 60}
SCORE_BOX :: Box{480, 360, 320, 60}

// Scoring and ending screens.
CANCEL_BOX :: Box{160, 450, 320, 60}
COMMIT_BOX :: Box{480, 450, 320, 60}
MAIN_MENU_BOX :: Box{320, 450, 640, 60}
BACK_BOX :: Box{320, 450, 640, 60}

// The scoring sheet: the upper section on the left, the lower on the right, 32 pixels a row.
category_box :: proc(c: Category) -> Box {
	if c <= .Bonus {
		return Box{160, 16 + 32 * f32(c), 320, 32}
	}
	return Box{480, 16 + 32 * f32(int(c) - int(Category.Three_Of_A_Kind)), 320, 32}
}

// The labels the original drew. It wrote "Three" for Threes (a typo in its prefix table); the port writes "Threes".
CATEGORY_LABEL := [Category]string {
	.Aces            = "Aces",
	.Twos            = "Twos",
	.Threes          = "Threes",
	.Fours           = "Fours",
	.Fives           = "Fives",
	.Sixes           = "Sixes",
	.Bonus           = "Bonus",
	.Three_Of_A_Kind = "Three of a kind",
	.Four_Of_A_Kind  = "Four of a kind",
	.Full_House      = "Full house",
	.Small_Straight  = "Small straight",
	.Large_Straight  = "Large straight",
	.Yacht           = "Yacht",
	.Chance          = "Chance",
}

// The order the scoring screen tested its nodes in; the first hit wins.
SCORING_PICK_ORDER := [?]Category {
	.Aces,
	.Bonus,
	.Chance,
	.Fives,
	.Four_Of_A_Kind,
	.Fours,
	.Full_House,
	.Large_Straight,
	.Sixes,
	.Small_Straight,
	.Three_Of_A_Kind,
	.Threes,
	.Twos,
	.Yacht,
}

// The original rolled the dice once at start-up, so the main menu shows five dice behind the fade.
game_init :: proc(g: ^Game, seed: u64, muted: bool) {
	g^ = {}
	g.rng.state = seed
	g.muted = muted
	g.pointer_x, g.pointer_y = -1, -1 // off screen until the pointer first moves (keyboard players see no hover)
	roll_dice(g)
	g.screen = .Main_Menu
}

play_sound :: proc(g: ^Game, s: Sound) {
	if g.frame.sound_count < MAX_SOUNDS {
		g.frame.sounds[g.frame.sound_count] = s
		g.frame.sound_count += 1
	}
}

// ---- input ----

category_enabled :: proc(g: ^Game, c: Category) -> bool {
	return !g.scored[c]
}

update_hover :: proc(g: ^Game) {
	x, y := g.pointer_x, g.pointer_y
	g.hover = .None
	switch g.screen {
	case .Main_Menu:
		// The original checked help, play, info, mute, stats in that order; the last hit wins, and none overlap.
		if inside(HELP_BOX, x, y) do g.hover = .Help
		if inside(PLAY_BOX, x, y) do g.hover = .Play
		if inside(INFO_BOX, x, y) do g.hover = .Info
		if inside(MUTE_BOX, x, y) do g.hover = .Mute
		if inside(STATS_BOX, x, y) do g.hover = .Stats
	case .Rolling:
		for i in 0 ..< DICE_COUNT {
			if inside(Box{DIE_X[i], DIE_Y, 96, 96}, x, y) {
				g.hover = Target(int(Target.Die_1) + i)
			}
		}
		if inside(ROLL_BOX, x, y) && can_roll_again(g) do g.hover = .Roll
		if inside(SCORE_BOX, x, y) do g.hover = .Score
	case .Scoring:
		for c in SCORING_PICK_ORDER {
			if inside(category_box(c), x, y) {
				g.hover = .Category
				g.hover_category = c
				return
			}
		}
		if inside(CANCEL_BOX, x, y) do g.hover = .Cancel
		else if inside(COMMIT_BOX, x, y) do g.hover = .Commit
	case .Ending:
		if inside(MAIN_MENU_BOX, x, y) do g.hover = .Main_Menu
	case .Help, .Info:
		if inside(BACK_BOX, x, y) do g.hover = .Back
	case .Shaking:
	}
}

game_pointer_move :: proc(g: ^Game, x, y: f32) {
	g.pointer_x, g.pointer_y = x, y
	update_hover(g)
}

game_click :: proc(g: ^Game, x, y: f32) {
	game_pointer_move(g, x, y)
	switch g.hover {
	case .None:
		if g.screen == .Help || g.screen == .Info {
			g.screen = .Main_Menu // a click anywhere leaves the help and about pages
		}
	case .Die_1, .Die_2, .Die_3, .Die_4, .Die_5:
		toggle_kept(g, int(g.hover) - int(Target.Die_1))
	case .Roll:
		do_roll(g)
	case .Score:
		g.screen = .Scoring
	case .Play:
		do_play(g)
	case .Mute:
		do_mute(g)
	case .Help:
		g.screen = .Help
	case .Info:
		g.screen = .Info
	case .Stats:
	// The original's stats button was a "TODO: make stats screen!" and did nothing; kept (see QUIRKS.md).
	case .Cancel:
		do_cancel(g)
	case .Commit:
		do_commit(g)
	case .Main_Menu, .Back:
		g.screen = .Main_Menu
	case .Category:
		if category_enabled(g, g.hover_category) {
			g.pick = g.hover_category
			g.has_pick = true
		}
	}
	update_hover(g)
}

do_play :: proc(g: ^Game) {
	reset_game(g)
	play_sound(g, .Roll)
	g.screen = .Shaking
}

do_roll :: proc(g: ^Game) {
	if can_roll_again(g) {
		play_sound(g, .Roll)
		reroll(g)
		g.screen = .Shaking
	}
}

do_mute :: proc(g: ^Game) {
	g.muted = !g.muted
	g.mute_changed = true
}

do_cancel :: proc(g: ^Game) {
	g.has_pick = false
	g.screen = .Rolling
}

do_commit :: proc(g: ^Game) {
	if !g.has_pick {
		return
	}
	record_score(g, g.pick, evaluate(g.dice, g.pick))
	if next_round(g) {
		play_sound(g, .Roll)
		g.screen = .Shaking
	} else {
		g.screen = .Ending
	}
}

// Keyboard play is new in the port (the original was mouse only).
SHEET_ORDER := [?]Category {
	.Aces,
	.Twos,
	.Threes,
	.Fours,
	.Fives,
	.Sixes,
	.Three_Of_A_Kind,
	.Four_Of_A_Kind,
	.Full_House,
	.Small_Straight,
	.Large_Straight,
	.Yacht,
	.Chance,
}

move_pick :: proc(g: ^Game, step: int) {
	start := -1
	if g.has_pick {
		for c, i in SHEET_ORDER {
			if c == g.pick do start = i
		}
	}
	n := len(SHEET_ORDER)
	i := start
	for _ in 0 ..< n {
		i = (i + step + n) % n if i >= 0 else (0 if step > 0 else n - 1)
		if category_enabled(g, SHEET_ORDER[i]) {
			g.pick = SHEET_ORDER[i]
			g.has_pick = true
			return
		}
	}
}

game_key :: proc(g: ^Game, k: Key) {
	switch g.screen {
	case .Main_Menu:
		#partial switch k {
		case .Enter, .Roll:
			do_play(g)
		case .Mute:
			do_mute(g)
		case .Help:
			g.screen = .Help
		case .Info:
			g.screen = .Info
		}
	case .Rolling:
		#partial switch k {
		case .Die_1, .Die_2, .Die_3, .Die_4, .Die_5:
			toggle_kept(g, int(k) - int(Key.Die_1))
		case .Roll:
			do_roll(g)
		case .Score, .Enter:
			g.screen = .Scoring
		}
	case .Scoring:
		#partial switch k {
		case .Up:
			move_pick(g, -1)
		case .Down:
			move_pick(g, 1)
		case .Enter:
			do_commit(g)
		case .Escape:
			do_cancel(g)
		}
	case .Ending:
		#partial switch k {
		case .Enter, .Escape:
			g.screen = .Main_Menu
		}
	case .Help, .Info:
		g.screen = .Main_Menu
	case .Shaking:
	}
	update_hover(g)
}

// ---- the frame ----

game_frame :: proc(g: ^Game, dt: f64) {
	g.frame.command_count = 0
	if g.screen == .Shaking && g.shake_seconds > 0 {
		roll_dice(g)
		g.shake_seconds -= dt
		if g.shake_seconds <= 0 {
			g.shake_seconds = 0
			g.screen = .Rolling
			update_hover(g)
		}
	}
	draw(g)
}

push :: proc(g: ^Game, c: Command) {
	if g.frame.command_count < MAX_COMMANDS {
		g.frame.commands[g.frame.command_count] = c
		g.frame.command_count += 1
	}
}

image :: proc(g: ^Game, img: Image, b: Box, alpha: f32 = 1) {
	push(g, Command{kind = .Image, image = img, box = b, alpha = alpha})
}

text :: proc(g: ^Game, s: string, b: Box, size: f32, color := WHITE) {
	push(g, Command{kind = .Text, text = s, box = b, size = size, color = color})
}

draw_table :: proc(g: ^Game) {
	image(g, .Background, Box{320, 240, 640, 480})
	for i in 0 ..< DICE_COUNT {
		if g.dice[i] != 0 {
			image(g, Image(int(Image.Die_1) + g.dice[i] - 1), Box{DIE_X[i], DIE_Y, 86, 86})
		}
		if g.kept[i] {
			image(g, .Keep, Box{DIE_X[i], DIE_Y, 84, 22})
		}
	}
}

FADE_BOX :: Box{320, 240, 640, 480}

draw :: proc(g: ^Game) {
	draw_table(g)
	switch g.screen {
	case .Shaking:
	case .Main_Menu:
		image(g, .Fade, FADE_BOX)
		image(g, .Title, TITLE_BOX)
		image(g, .Play_Hover if g.hover == .Play else .Play, PLAY_BOX)
		if g.muted {
			image(g, .Unmute_Hover if g.hover == .Mute else .Unmute, MUTE_BOX)
		} else {
			image(g, .Mute_Hover if g.hover == .Mute else .Mute, MUTE_BOX)
		}
		image(g, .Info_Hover if g.hover == .Info else .Info, INFO_BOX)
		image(g, .Help_Hover if g.hover == .Help else .Help, HELP_BOX)
		image(g, .Stats_Hover if g.hover == .Stats else .Stats, STATS_BOX)
	case .Rolling:
		for i in 0 ..< DICE_COUNT {
			if g.hover == Target(int(Target.Die_1) + i) {
				image(g, .Die_Hover, Box{DIE_X[i], DIE_Y, 96, 96})
			}
		}
		text(g, fmt.tprintf("Round #%d", g.round), Box{320, 130, 640, 30}, 30)
		text(g, fmt.tprintf("Roll #%d", g.roll), Box{320, 160, 640, 30}, 30)
		roll_color := WHITE
		if !can_roll_again(g) do roll_color = GREY
		else if g.hover == .Roll do roll_color = ROLL_HOVER
		text(g, "Roll", ROLL_BOX, 60, roll_color)
		text(g, "Score", SCORE_BOX, 60, ROLL_HOVER if g.hover == .Score else WHITE)
		text(g, "Click on dice to toggle keeping them.", Box{320, 15, 640, 30}, 30)
		text(g, "Click Score when ready to end the round", Box{320, 465, 640, 30}, 30)
	case .Scoring:
		image(g, .Fade, FADE_BOX)
		total := total_score(g)
		if g.has_pick {
			added := evaluate(g.dice, g.pick)
			text(g, fmt.tprintf("%d+%d", total, added), Box{320, 280, 640, 30}, 30)
			total += added
		}
		text(g, fmt.tprintf("Total score: %d", total), Box{320, 325, 640, 60}, 60)
		text(g, "Choose a scoring category above, then click Commit.", Box{320, 390, 640, 30}, 30)
		for c in Category {
			label: string
			if g.scored[c] {
				label = fmt.tprintf("%s %d", CATEGORY_LABEL[c], g.score[c])
			} else {
				label = fmt.tprintf("%s(+%d)", CATEGORY_LABEL[c], evaluate(g.dice, c))
			}
			hovered := g.hover == .Category && g.hover_category == c
			color := GREY
			if category_enabled(g, c) {
				if g.has_pick && g.pick == c {
					color = SELECTED_HOVER if hovered else SELECTED
				} else {
					color = HOVER if hovered else WHITE
				}
			}
			text(g, label, category_box(c), 30, color)
		}
		text(g, "Cancel", CANCEL_BOX, 60, HOVER if g.hover == .Cancel else WHITE)
		commit_color := GREY
		if g.has_pick do commit_color = HOVER if g.hover == .Commit else WHITE
		text(g, "Commit", COMMIT_BOX, 60, commit_color)
	case .Ending:
		image(g, .Fade, FADE_BOX)
		text(g, fmt.tprintf("Total score: %d", total_score(g)), Box{320, 325, 640, 60}, 60)
		for c in Category {
			text(g, fmt.tprintf("%s %d", CATEGORY_LABEL[c], g.score[c]), category_box(c), 30)
		}
		text(g, "Main Menu", MAIN_MENU_BOX, 60, HOVER if g.hover == .Main_Menu else WHITE)
	case .Help:
		image(g, .Fade, FADE_BOX)
		draw_lines(g, "How to play", HELP_LINES[:])
		text(g, "Back", BACK_BOX, 60, HOVER if g.hover == .Back else WHITE)
	case .Info:
		image(g, .Fade, FADE_BOX)
		draw_lines(g, "About Yacht", INFO_LINES[:])
		text(g, "Back", BACK_BOX, 60, HOVER if g.hover == .Back else WHITE)
	}
}

draw_lines :: proc(g: ^Game, title: string, lines: []string) {
	text(g, title, Box{320, 40, 640, 60}, 60)
	for line, i in lines {
		text(g, line, Box{320, 92 + 26 * f32(i), 640, 26}, 26)
	}
}

HELP_LINES := [?]string {
	"A game is 13 rounds. Each round you roll five dice up to three times.",
	"Click a die (or press 1 to 5) to keep it before you roll again (R).",
	"Then click Score (S) and choose an empty category for this roll.",
	"Aces to Sixes: the total of that face. 63 or more in them earns a 35 bonus.",
	"Three or four of a kind: the total of all five dice.",
	"Full house (three and a pair): 25.   Small straight (four in a row): 30.",
	"Large straight (five different faces): 40.   Yacht (five alike): 50.",
	"Chance: the total of all five dice.",
	"Every category is filled once, so sometimes you must take a zero.",
	"Keys: Up and Down choose a category, Enter commits, Escape cancels.",
	"M mutes the music and sound.",
}

INFO_LINES := [?]string {
	"Yacht by TheGrumpyGameDev, made in Defold in February 2020.",
	"Rebuilt in Odin and WebAssembly in December 2026",
	"by an AI agent (Claude Code) at the author's direction.",
	"",
	"Dice: game-icons.net by Delapouite (CC BY 3.0).",
	"Music: \"Un coin loin du monde\" by Komiku.",
	"Dice sound: \"Dice Rolling\" by glenrj, freesound.org (CC BY-NC 4.0).",
	"Font: Tangerine by Toshi Omagari (SIL Open Font License).",
}
