#+build js
package main

// Thin browser layer: the page owns the frame, the keys and localStorage, and calls these exports.

import "base:runtime"
import "krostdi:game"

island: game.Game
frame: game.Frame
save: game.Save
picker: game.Picker
records: game.Records

main :: proc() {}

// odin.js stops after main unless a step export exists; the page drives everything else.
@(export)
step :: proc(dt: f64, c: runtime.Context) -> bool {
	return true
}

@(export)
platform_new_game :: proc "c" (seed: u32) {
	context = runtime.default_context()
	game.init_game(&island, seed)
}

// Opens the room where a new island is chosen; the seed is for that island.
@(export)
platform_open_picker :: proc "c" (seed: u32) {
	context = runtime.default_context()
	game.open_picker(&picker, &island, seed)
}

@(export)
platform_picking :: proc "c" () -> i32 {
	return i32(picker.open)
}

// The most days survived from each start, in the order of game.Start. The page keeps them.
@(export)
platform_record :: proc "c" (start: i32) -> i32 {
	return records[game.Start(clamp(start, 0, len(game.Start) - 1))]
}

@(export)
platform_set_record :: proc "c" (start, days: i32) {
	records[game.Start(clamp(start, 0, len(game.Start) - 1))] = max(days, 0)
}

// Milliseconds going by. Returns 1 if the picture changed.
@(export)
platform_tick :: proc "c" (passed: i32) -> i32 {
	context = runtime.default_context()
	return i32(game.tick(&island, passed))
}

// One step. Returns 1 if a held direction may go on walking.
@(export)
platform_press :: proc "c" (dx, dy: i32) -> i32 {
	context = runtime.default_context()
	if picker.open {
		game.press_picker(&picker, &island, int(dx), int(dy))
		return 0
	}
	walking := game.press_held(&island, int(dx), int(dy))
	if !island.player.alive {
		records[island.start] = max(records[island.start], game.days_survived(&island.player))
	}
	return i32(walking)
}

@(export)
platform_alive :: proc "c" () -> i32 {
	return i32(island.player.alive)
}

// Draws the current state and returns 160 by 120 RGBA pixels.
@(export)
platform_draw :: proc "c" () -> rawptr {
	context = runtime.default_context()
	if picker.open {
		game.draw_picker(&frame, &picker, &records)
	} else {
		game.draw_game(&frame, &island, records[island.start])
	}
	return &frame
}

// The save buffer: SAVE_MAX 32-bit numbers, written by platform_save and read by platform_load.
@(export)
platform_save_ptr :: proc "c" () -> rawptr {
	return &save
}

@(export)
platform_save_max :: proc "c" () -> i32 {
	return game.SAVE_MAX
}

// Returns how many numbers were written.
@(export)
platform_save :: proc "c" () -> i32 {
	context = runtime.default_context()
	return i32(game.save_game(&island, &save))
}

// Returns 1 if the save was good. After 0, start a new game.
@(export)
platform_load :: proc "c" (count: i32) -> i32 {
	context = runtime.default_context()
	return i32(game.load_game(&island, &save, int(count)))
}
