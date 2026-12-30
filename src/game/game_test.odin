#+build !js
package game

import "core:testing"

// The main check of the rules is tools/parity.mjs, which plays this port against the original.
// These tests cover what it cannot: named rules, and bad saves.

@(private = "file")
new_test_game :: proc(seed: u32 = 1) -> ^Game {
	g := new(Game)
	init_game(g, seed)
	return g
}

// Stands the player at a town's center, with the town and its shop open.
@(private = "file")
open_shop :: proc(g: ^Game) -> ^City {
	for &column, ac in g.atlas {
		for &screen, ar in column {
			if screen.city == 0 {
				g.player.atlas_column, g.player.atlas_row = ac, ar
			}
		}
	}
	g.player.column, g.player.row = CENTER, CENTER
	push_place(g, {kind = .Town})
	push_place(g, {kind = .Shop, column = 1, row = 1})
	return player_city(g)
}

@(test)
common_berries_sell_for_nothing :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	city := open_shop(g)
	want := [Color]i32{.Crimson = 0, .Copper = 0, .Gold = 1, .Jade = 2, .Turquoise = 3, .Azure = 4, .Amethyst = 7, .Silver = 8}
	for berry in Color {
		testing.expect_value(t, sell_price(city, berry, 1), want[berry])
	}
	testing.expect_value(t, buy_price(city, .Crimson, 1), 2)
	testing.expect_value(t, buy_price(city, .Silver, 1), 68)
}

@(test)
health_zero_is_alive :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	g.player.starvation = 9
	push_place(g, {kind = .Eating, column = 0, row = MAP_SIZE - 2})
	press(g, -1, 0)
	testing.expect_value(t, health(&g.player), 0)
	testing.expect(t, g.player.alive)
	push_place(g, {kind = .Eating, column = 0, row = MAP_SIZE - 2})
	press(g, -1, 0)
	testing.expect(t, !g.player.alive)
}

@(test)
crimson_feeds_but_does_not_heal :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	p := &g.player
	p.starvation, p.hunger = 8, MEAL_MINUTES
	add_food(p, .Crimson, 1)
	add_food(p, .Silver, 1)
	push_place(g, {kind = .Eating, column = 2, row = 1})
	press(g, 0, 1)
	testing.expect_value(t, p.starvation, 8)
	testing.expect_value(t, p.hunger, 0)
	push_place(g, {kind = .Eating, column = 2, row = 1})
	press(g, 0, 1)
	testing.expect_value(t, p.starvation, 1)
}

@(test)
bad_saves_are_refused :: proc(t: ^testing.T) {
	g, back := new_test_game(), new(Game)
	data, again := new(Save), new(Save)
	defer {
		free(g)
		free(back)
		free(data)
		free(again)
	}
	open_shop(g)
	count := save_game(g, data)
	testing.expect(t, load_game(back, data, count))
	testing.expect_value(t, save_game(back, again), count)
	testing.expect(t, data^ == again^)

	testing.expect(t, !load_game(back, data, count - 1))
	testing.expect(t, !load_game(back, data, count + 1))
	testing.expect(t, !load_game(back, data, 0))
	// Any single number replaced by nonsense must be refused or give a playable game, never crash.
	for i in 0 ..< count {
		for wrong in ([?]i32{-1, 7, max(i32), min(i32)}) {
			again^ = data^
			again[i] = wrong
			if load_game(back, again, count) {
				for key in 0 ..< 8 {
					press(back, key & 1, 1 - key & 1)
				}
			}
		}
	}
}

@(test)
islands_fit_the_fixed_arrays :: proc(t: ^testing.T) {
	g := new(Game)
	data := new(Save)
	defer free(g)
	defer free(data)
	for seed in u32(0) ..< 300 {
		init_game(g, seed)
		testing.expect(t, g.city_count >= 20 && g.city_count < MAX_CITIES)
		testing.expect(t, save_game(g, data) < SAVE_MAX - 300)
	}
}
