#+build !js
package game

import "core:testing"

D :: proc(a, b, c, d, e: int) -> [DICE_COUNT]int {
	return {a, b, c, d, e}
}

@(test)
upper_section_counts_one_face :: proc(t: ^testing.T) {
	testing.expect_value(t, evaluate(D(1, 1, 3, 1, 6), .Aces), 3)
	testing.expect_value(t, evaluate(D(2, 2, 2, 2, 6), .Twos), 8)
	testing.expect_value(t, evaluate(D(1, 2, 4, 5, 6), .Threes), 0)
	testing.expect_value(t, evaluate(D(6, 6, 6, 1, 6), .Sixes), 24)
}

@(test)
kinds_and_house :: proc(t: ^testing.T) {
	testing.expect_value(t, evaluate(D(3, 3, 3, 1, 2), .Three_Of_A_Kind), 12)
	testing.expect_value(t, evaluate(D(3, 3, 1, 1, 2), .Three_Of_A_Kind), 0)
	testing.expect_value(t, evaluate(D(5, 5, 5, 5, 2), .Four_Of_A_Kind), 22)
	testing.expect_value(t, evaluate(D(5, 5, 5, 2, 2), .Four_Of_A_Kind), 0)
	testing.expect_value(t, evaluate(D(5, 5, 5, 2, 2), .Full_House), 25)
	// As in the original, a Yacht is not a full house (it needs exactly three and exactly two).
	testing.expect_value(t, evaluate(D(4, 4, 4, 4, 4), .Full_House), 0)
	testing.expect_value(t, evaluate(D(4, 4, 4, 4, 4), .Yacht), 50)
	testing.expect_value(t, evaluate(D(4, 4, 4, 4, 3), .Yacht), 0)
	testing.expect_value(t, evaluate(D(4, 4, 4, 4, 3), .Chance), 19)
	testing.expect_value(t, evaluate(D(4, 4, 4, 4, 3), .Bonus), 0)
}

@(test)
straights :: proc(t: ^testing.T) {
	testing.expect_value(t, evaluate(D(1, 2, 3, 4, 4), .Small_Straight), 30)
	testing.expect_value(t, evaluate(D(6, 5, 4, 3, 1), .Small_Straight), 30)
	testing.expect_value(t, evaluate(D(1, 2, 3, 5, 6), .Small_Straight), 0)
	testing.expect_value(t, evaluate(D(2, 3, 4, 5, 6), .Large_Straight), 40)
	testing.expect_value(t, evaluate(D(1, 2, 3, 4, 4), .Large_Straight), 0)
	// The original's rule: any five different faces (kept; see QUIRKS.md).
	testing.expect_value(t, evaluate(D(1, 2, 3, 4, 6), .Large_Straight), 40)
}

@(test)
bonus_at_63 :: proc(t: ^testing.T) {
	r: Rules
	r.rng.state = 1
	reset_game(&r)
	testing.expect(t, r.scored[.Bonus])
	testing.expect_value(t, r.score[.Bonus], 0)
	record_score(&r, .Aces, 3)
	record_score(&r, .Twos, 6)
	record_score(&r, .Threes, 9)
	record_score(&r, .Fours, 12)
	record_score(&r, .Fives, 15)
	testing.expect_value(t, r.score[.Bonus], 0)
	record_score(&r, .Sixes, 18)
	testing.expect_value(t, r.score[.Bonus], 35)
	testing.expect_value(t, total_score(&r), 63 + 35)
	record_score(&r, .Bonus, 99) // ignored
	testing.expect_value(t, r.score[.Bonus], 35)
}

@(test)
kept_dice_survive_a_roll :: proc(t: ^testing.T) {
	r: Rules
	r.rng.state = 7
	reset_game(&r)
	before := r.dice
	r.kept = {true, false, true, false, true}
	for _ in 0 ..< 50 {
		roll_dice(&r)
	}
	testing.expect_value(t, r.dice[0], before[0])
	testing.expect_value(t, r.dice[2], before[2])
	testing.expect_value(t, r.dice[4], before[4])
	reroll(&r)
	reroll(&r)
	testing.expect_value(t, r.roll, 3)
	testing.expect(t, !can_roll_again(&r))
	reroll(&r)
	testing.expect_value(t, r.roll, 3)
}

centre :: proc(b: Box) -> (f32, f32) {
	return b.x, b.y
}

finish_shake :: proc(t: ^testing.T, g: ^Game) {
	for i := 0; g.screen == .Shaking; i += 1 {
		testing.expect(t, i < 100)
		game_frame(g, 1.0 / 60)
	}
}

// Plays whole games through the same clicks a player makes, scoring the first empty category each round.
@(test)
clicking_through_whole_games :: proc(t: ^testing.T) {
	g: Game
	game_init(&g, 12345, false)
	for game in 0 ..< 20 {
		testing.expect_value(t, g.screen, Screen.Main_Menu)
		game_click(&g, centre(PLAY_BOX))
		testing.expect_value(t, g.frame.sounds[0], Sound.Roll)
		for round in 1 ..= ROUND_COUNT {
			finish_shake(t, &g)
			testing.expect_value(t, g.screen, Screen.Rolling)
			testing.expect_value(t, g.round, round)
			// keep the first die, roll twice, then score
			game_click(&g, DIE_X[0], DIE_Y)
			testing.expect(t, g.kept[0])
			kept := g.dice[0]
			for _ in 0 ..< 2 {
				game_click(&g, centre(ROLL_BOX))
				finish_shake(t, &g)
				testing.expect_value(t, g.dice[0], kept)
			}
			testing.expect_value(t, g.roll, 3)
			game_click(&g, centre(ROLL_BOX)) // greyed out: nothing happens
			testing.expect_value(t, g.screen, Screen.Rolling)
			game_click(&g, centre(SCORE_BOX))
			testing.expect_value(t, g.screen, Screen.Scoring)
			// The original carried the last game's final pick into the next game's first round (QUIRKS.md).
			testing.expect_value(t, g.has_pick, game > 0 && round == 1)
			g.has_pick = false
			game_click(&g, centre(COMMIT_BOX)) // nothing picked: nothing happens
			testing.expect_value(t, g.screen, Screen.Scoring)
			for c in SHEET_ORDER {
				if !g.scored[c] {
					game_click(&g, centre(category_box(c)))
					testing.expect(t, g.has_pick && g.pick == c)
					break
				}
			}
			before := total_score(&g)
			added := evaluate(g.dice, g.pick)
			game_click(&g, centre(COMMIT_BOX))
			testing.expect(t, total_score(&g) >= before + added)
		}
		testing.expect_value(t, g.screen, Screen.Ending)
		for c in Category {
			testing.expect(t, g.scored[c])
		}
		game_frame(&g, 1.0 / 60)
		game_click(&g, centre(MAIN_MENU_BOX))
	}
}

@(test)
keyboard_plays_a_round :: proc(t: ^testing.T) {
	g: Game
	game_init(&g, 99, false)
	game_key(&g, .Enter)
	finish_shake(t, &g)
	game_key(&g, .Die_3)
	testing.expect(t, g.kept[2])
	game_key(&g, .Roll)
	finish_shake(t, &g)
	testing.expect_value(t, g.roll, 2)
	game_key(&g, .Score)
	testing.expect_value(t, g.screen, Screen.Scoring)
	game_key(&g, .Down)
	testing.expect(t, g.has_pick && g.pick == .Aces)
	game_key(&g, .Up)
	testing.expect(t, g.pick == .Chance)
	game_key(&g, .Escape)
	testing.expect_value(t, g.screen, Screen.Rolling)
	game_key(&g, .Score)
	game_key(&g, .Down)
	game_key(&g, .Enter)
	testing.expect(t, g.scored[.Aces])
	testing.expect_value(t, g.round, 2)
	game_key(&g, .Mute) // ignored outside the main menu
	testing.expect(t, !g.muted)
}

@(test)
main_menu_buttons :: proc(t: ^testing.T) {
	g: Game
	game_init(&g, 5, false)
	for d in g.dice {
		testing.expect(t, d >= 1 && d <= 6)
	}
	game_click(&g, centre(MUTE_BOX))
	testing.expect(t, g.muted && g.mute_changed)
	game_click(&g, centre(STATS_BOX))
	testing.expect_value(t, g.screen, Screen.Main_Menu)
	game_click(&g, centre(HELP_BOX))
	testing.expect_value(t, g.screen, Screen.Help)
	game_click(&g, 320, 200)
	testing.expect_value(t, g.screen, Screen.Main_Menu)
	game_click(&g, centre(INFO_BOX))
	testing.expect_value(t, g.screen, Screen.Info)
	game_click(&g, centre(BACK_BOX))
	testing.expect_value(t, g.screen, Screen.Main_Menu)
}

@(test)
every_screen_fits_the_draw_list :: proc(t: ^testing.T) {
	g: Game
	game_init(&g, 3, false)
	for s in Screen {
		g.screen = s
		g.has_pick = true
		game_frame(&g, 0)
		testing.expect(t, g.frame.command_count < MAX_COMMANDS)
	}
}

@(test)
no_hover_before_the_pointer_moves :: proc(t: ^testing.T) {
	g: Game
	game_init(&g, 8, false)
	game_key(&g, .Enter)
	finish_shake(t, &g)
	game_key(&g, .Score)
	testing.expect_value(t, g.hover, Target.None)
}
