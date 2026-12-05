// The rules of Yacht as the 2020 Defold game had them (Yacht/game/state.lua in git history). No platform imports.
package game

DICE_COUNT :: 5
ROUND_COUNT :: 13
ROLL_COUNT :: 3
SHAKE_SECONDS :: 0.5
BONUS_THRESHOLD :: 63
BONUS_POINTS :: 35

Category :: enum u8 {
	Aces,
	Twos,
	Threes,
	Fours,
	Fives,
	Sixes,
	Bonus,
	Three_Of_A_Kind,
	Four_Of_A_Kind,
	Full_House,
	Small_Straight,
	Large_Straight,
	Yacht,
	Chance,
}

// SplitMix64: small, and the same on native and wasm, so tests can fix the dice.
Rng :: struct {
	state: u64,
}

rng_next :: proc(r: ^Rng) -> u64 {
	r.state += 0x9E3779B97F4A7C15
	z := r.state
	z = (z ~ (z >> 30)) * 0xBF58476D1CE4E5B9
	z = (z ~ (z >> 27)) * 0x94D049BB133111EB
	return z ~ (z >> 31)
}

// 1 to 6. The modulo bias over 2^64 is far too small to matter.
roll_die :: proc(r: ^Rng) -> int {
	return 1 + int(rng_next(r) % 6)
}

Rules :: struct {
	dice:          [DICE_COUNT]int, // 1 to 6; 0 only before the first roll
	kept:          [DICE_COUNT]bool,
	score:         [Category]int,
	scored:        [Category]bool, // a category with a recorded score (the Lua table's non-nil entries)
	round:         int,
	roll:          int,
	pick:          Category, // the category chosen on the scoring screen, when has_pick
	has_pick:      bool,
	shake_seconds: f64,
	rng:           Rng,
}

roll_dice :: proc(r: ^Rules) {
	for i in 0 ..< DICE_COUNT {
		if !r.kept[i] {
			r.dice[i] = roll_die(&r.rng)
		}
	}
}

toggle_kept :: proc(r: ^Rules, i: int) {
	r.kept[i] = !r.kept[i]
}

// The bonus is always recorded (35 or 0) once a game has started, so it shows as scored.
calculate_bonus :: proc(r: ^Rules) {
	tally := 0
	for c in Category.Aces ..= Category.Sixes {
		if r.scored[c] {
			tally += r.score[c]
		}
	}
	r.score[.Bonus] = BONUS_POINTS if tally >= BONUS_THRESHOLD else 0
	r.scored[.Bonus] = true
}

// Dice are rolled with the old round's kept flags still set, then the flags clear; the shake that follows
// rolls every die again, so in play every die is fresh (as in the original).
start_round :: proc(r: ^Rules) {
	roll_dice(r)
	r.roll = 1
	r.kept = {}
	r.shake_seconds = SHAKE_SECONDS
}

// The pick is not cleared here: the original kept the last game's final choice selected (see QUIRKS.md).
reset_game :: proc(r: ^Rules) {
	r.score = {}
	r.scored = {}
	r.round = 1
	start_round(r)
	calculate_bonus(r)
}

can_roll_again :: proc(r: ^Rules) -> bool {
	return r.roll < ROLL_COUNT
}

reroll :: proc(r: ^Rules) {
	if can_roll_again(r) {
		r.shake_seconds = SHAKE_SECONDS
		roll_dice(r)
		r.roll += 1
	}
}

// Returns false after the last round: the game is over.
next_round :: proc(r: ^Rules) -> bool {
	if r.round < ROUND_COUNT {
		r.has_pick = false
		r.round += 1
		start_round(r)
		return true
	}
	return false
}

counts_of :: proc(dice: [DICE_COUNT]int) -> (counts: [7]int) {
	for d in dice {
		counts[d] += 1
	}
	return
}

sum_of :: proc(dice: [DICE_COUNT]int) -> (total: int) {
	for d in dice {
		total += d
	}
	return
}

// What a category would score with these dice, exactly as the Lua evaluators computed it.
evaluate :: proc(dice: [DICE_COUNT]int, c: Category) -> int {
	counts := counts_of(dice)
	switch c {
	case .Aces, .Twos, .Threes, .Fours, .Fives, .Sixes:
		face := int(c) + 1
		return counts[face] * face
	case .Bonus:
		return 0
	case .Three_Of_A_Kind:
		for n in counts[1:] {
			if n >= 3 {
				return sum_of(dice)
			}
		}
		return 0
	case .Four_Of_A_Kind:
		for n in counts[1:] {
			if n >= 4 {
				return sum_of(dice)
			}
		}
		return 0
	case .Full_House:
		three, pair := false, false
		for n in counts[1:] {
			three ||= n == 3
			pair ||= n == 2
		}
		return 25 if three && pair else 0
	case .Small_Straight:
		for n in counts[1:] {
			if n > 2 {
				return 0
			}
		}
		for lo in 1 ..= 3 {
			if counts[lo] > 0 && counts[lo + 1] > 0 && counts[lo + 2] > 0 && counts[lo + 3] > 0 {
				return 30
			}
		}
		return 0
	case .Large_Straight:
		// Five different faces score 40, including 1-2-3-4-6 and 1-3-4-5-6 (kept from the original; see QUIRKS.md).
		for n in counts[1:] {
			if n > 1 {
				return 0
			}
		}
		return 40
	case .Yacht:
		for n in counts[1:] {
			if n >= DICE_COUNT {
				return 50
			}
		}
		return 0
	case .Chance:
		return sum_of(dice)
	}
	return 0
}

record_score :: proc(r: ^Rules, c: Category, value: int) {
	if c != .Bonus {
		r.score[c] = value
		r.scored[c] = true
		calculate_bonus(r)
	}
}

total_score :: proc(r: ^Rules) -> (total: int) {
	for c in Category {
		if r.scored[c] {
			total += r.score[c]
		}
	}
	return
}
