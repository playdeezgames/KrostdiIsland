package game

import "core:fmt"

// The room where a new island is chosen: one line for each start, and one to go back to the island being
// played. Up and down move between the lines and right takes one. The island under it is untouched until then.

Picker :: struct {
	open: bool,
	can_keep: bool, // there is a living island to go back to
	row: int, // the line the player stands at
	seed: u32, // of the island to be made
}

Records :: [Start]i32 // the most days survived from each start

@(rodata)
start_names := [Start]string{.Food_And_Money = "Food, money", .Money = "Just money", .Food = "Just food", .Nothing = "Nothing"}

open_picker :: proc(picker: ^Picker, g: ^Game, seed: u32) {
	picker^ = {open = true, can_keep = g.player.alive, seed = seed}
}

press_picker :: proc(picker: ^Picker, g: ^Game, dx, dy: int) {
	keep := 1 if picker.can_keep else 0
	picker.row = clamp(picker.row + dy, 0, len(Start) + keep - 1)
	if dx > 0 {
		if picker.row >= keep {
			init_game(g, picker.seed, Start(picker.row - keep))
		}
		picker^ = {}
	}
}

draw_picker :: proc(f: ^Frame, picker: ^Picker, records: ^Records) {
	LIMIT :: STATS_COLUMN + 5
	for &pixel in f {
		pixel = palette[1]
	}
	draw_room(f, .Azure)
	write(f, 2, 0, "New island", .Azure, true)
	write(f, STATS_COLUMN, 1, "Best", .Silver, limit = LIMIT)
	buffer: [16]u8
	line := 0
	if picker.can_keep {
		write(f, 2, 3, "Keep playing", .Jade)
		line += 1
	}
	for start in Start {
		row := 3 + 2 * line
		write(f, 2, row, start_names[start], .Copper)
		text := fmt.bprintf(buffer[:], "%d", min(records[start], 99999))
		write(f, LIMIT - len(text), row, text, .Silver, limit = LIMIT)
		line += 1
	}
	write(f, 2, 13, "Pick with \x04", .Silver)
	draw_sprite(f, TAGON, 1, 3 + 2 * picker.row)
}
