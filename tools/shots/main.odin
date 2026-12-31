package main

// Draws the itch.io screenshots with the game's own code. Run tools/make_shots.sh, not this.

import "core:fmt"
import "core:os"
import game "krostdi:game"

SEED :: 11
SCALE :: 4

g: game.Game
frame: game.Frame

out :: proc(name: string) {
	data := make([dynamic]u8)
	append(&data, fmt.tprintf("P6 %d %d 255\n", game.SCREEN_WIDTH * SCALE, game.SCREEN_HEIGHT * SCALE))
	for y in 0 ..< game.SCREEN_HEIGHT * SCALE {
		for x in 0 ..< game.SCREEN_WIDTH * SCALE {
			p := frame[y / SCALE * game.SCREEN_WIDTH + x / SCALE]
			append(&data, p[0], p[1], p[2])
		}
	}
	if err := os.write_entire_file(fmt.tprintf("%s/%s.ppm", os.args[1], name), data[:]); err != nil {
		fmt.eprintln("cannot write", name, err)
		os.exit(1)
	}
}

shot :: proc(name: string, best: i32 = 0) {
	game.draw_game(&frame, &g, best)
	out(name)
}

keys :: proc(dx, dy, count: int) {
	for _ in 0 ..< count {
		game.press(&g, dx, dy)
	}
}

// Four days in, with a few berries and dollars.
settle :: proc() {
	p := &g.player
	p.game, p.awake, p.hunger, p.money = 4 * 1440 + 400, 610, 130, 23
	p.starvation = 1
	game.add_food(p, .Crimson, 2)
	game.add_food(p, .Copper, 2)
	game.add_food(p, .Jade, 1)
}

stand_at_town :: proc(city: ^game.City) {
	p := &g.player
	g.depth = 1
	g.banner = .None
	p.atlas_column, p.atlas_row = city.atlas_column, city.atlas_row
}

main :: proc() {
	picker: game.Picker
	records: game.Records
	game.open_picker(&picker, &g, SEED)
	game.draw_picker(&frame, &picker, &records)
	out("02-start")

	game.init_game(&g, SEED, .Food_And_Money)
	shot("01-welcome")
	settle()

	stand_at_town(&g.cities[TOWN])
	g.player.column, g.player.row = 5, 9
	shot("03-island")

	game.push_place(&g, {kind = .Town})
	shot("04-town")
	game.push_place(&g, game.SHOP_ENTRANCE)
	shot("05-shop")

	g.depth = 1
	find: for i in 0 ..< g.city_count {
		for h in 0 ..< g.cities[i].house_count {
			quest := game.quest_of(&g, i, h)
			if quest.kind == .Parcel && quest.walk > 60 && quest.walk < 240 {
				stand_at_town(&g.cities[i])
				game.push_place(&g, {kind = .Town})
				g.cities[i].column, g.cities[i].row = g.cities[i].houses[h].column, g.cities[i].houses[h].row
				game.enter_house(&g)
				shot("06-errand")
				break find
			}
		}
	}

	g.depth = 1
	g.player.hunger = 480
	game.push_place(&g, {kind = .Eating, column = 13, row = 1})
	shot("07-meal")

	stand_at_town(&g.cities[TOWN])
	g.player.column, g.player.row = 5, 9
	g.player.game, g.player.awake, g.player.hunger = 23 * 1440 + 200, 1439, 100
	g.player.starvation, g.player.sleep_deprivation = 4, 6
	keys(1, 0, 1)
	shot("08-dead", 23)
}

TOWN :: 3
