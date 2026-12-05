// The browser layer: the frame step, drawing through the page's canvas imports, and the exports the page
// calls for input. All game logic is in package game.
#+build js
package main

import "base:runtime"
import "yc:game"

foreign import host "env"
@(default_calling_convention = "contextless")
foreign host {
	draw_image :: proc(id: i32, x, y, w, h, alpha: f32) ---
	draw_text :: proc(text: [^]u8, text_len: i32, x, y, w, size, r, g, b: f32) ---
	play_sound :: proc(id: i32) ---
	set_muted :: proc(muted: i32) ---
	// 1 or 0 from localStorage, or -1 when nothing is stored.
	load_muted :: proc() -> i32 ---
	save_muted :: proc(muted: i32) ---
	// A random number in [0, 1) from the page.
	entropy :: proc() -> f64 ---
}

state: game.Game

main :: proc() {
	seed := u64(entropy() * 9007199254740992.0) ~ u64(entropy() * 9007199254740992.0) << 21
	game.game_init(&state, seed, load_muted() == 1)
	set_muted(1 if state.muted else 0)
}

// odin.js calls this every animation frame with the elapsed seconds.
@(export)
step :: proc(dt: f64, c: runtime.Context) -> bool {
	context = c
	game.game_frame(&state, min(dt, 0.25))
	f := &state.frame
	for cmd in f.commands[:f.command_count] {
		b := cmd.box
		switch cmd.kind {
		case .Image:
			draw_image(i32(cmd.image), b.x, b.y, b.w, b.h, cmd.alpha)
		case .Text:
			draw_text(raw_data(cmd.text), i32(len(cmd.text)), b.x, b.y, b.w, cmd.size, cmd.color.r, cmd.color.g, cmd.color.b)
		}
	}
	for s in f.sounds[:f.sound_count] {
		play_sound(i32(s))
	}
	f.sound_count = 0
	settle()
	free_all(context.temp_allocator)
	return true
}

settle :: proc() {
	if state.mute_changed {
		state.mute_changed = false
		set_muted(1 if state.muted else 0)
		save_muted(1 if state.muted else 0)
	}
}

// Pointer positions are in the game's 640 by 480 pixels (the page converts).
@(export)
platform_pointer :: proc "c" (x, y: f32) {
	context = runtime.default_context()
	game.game_pointer_move(&state, x, y)
}

@(export)
platform_click :: proc "c" (x, y: f32) {
	context = runtime.default_context()
	game.game_click(&state, x, y)
	flush_sounds()
}

// key: the game's Key enum, in order (web/index.html's KEYS table).
@(export)
platform_key :: proc "c" (key: i32) {
	context = runtime.default_context()
	if key < 0 || key >= i32(len(game.Key)) {
		return
	}
	game.game_key(&state, game.Key(key))
	flush_sounds()
}

// Sounds asked for by an input event play at once, inside the user gesture (the first one unlocks audio).
flush_sounds :: proc() {
	f := &state.frame
	for s in f.sounds[:f.sound_count] {
		play_sound(i32(s))
	}
	f.sound_count = 0
	settle()
}
