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
holding_stops_at_bumps_and_new_places :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	open_shop(g)
	testing.expect(t, press_held(g, 1, 0)) // a step inside the shop
	testing.expect(t, !press_held(g, 0, -1)) // its wall
	g.player.money = 100
	top_place(g)^ = {kind = .Shop, column = 0, row = CENTER}
	testing.expect(t, !press_held(g, -1, 0)) // through the Buy door
	testing.expect_value(t, top_place(g).kind, Place_Kind.Shop_Buy)
	top_place(g)^ = {kind = .Shop_Buy_Count, column = 2, row = 1}
	testing.expect(t, !press_held(g, 0, 1)) // boxes a berry, once
	testing.expect_value(t, top_place(g).picked, 1)

	// Walking on the island goes on until a meal is due.
	g.depth = 1
	at := player_screen(g)
	for &land in at.cells[3] {
		land = {terrain = .Grass}
	}
	g.player.column, g.player.row, g.player.hunger = 3, 3, 0
	testing.expect(t, press_held(g, 0, 1))
	g.player.hunger = MEAL_MINUTES - 1
	testing.expect(t, !press_held(g, 0, 1))
	testing.expect_value(t, top_place(g).kind, Place_Kind.Eating)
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

// Puts the player in a town, in front of nothing, and returns the town.
@(private = "file")
visit_town :: proc(g: ^Game, city: int) -> ^City {
	to := &g.cities[city]
	g.depth = 1
	g.player.atlas_column, g.player.atlas_row = to.atlas_column, to.atlas_row
	g.player.column, g.player.row = CENTER, CENTER
	push_place(g, {kind = .Town})
	return to
}

@(private = "file")
visit_house :: proc(g: ^Game, city, house: int) {
	to := visit_town(g, city)
	to.column, to.row = to.houses[house].column, to.houses[house].row
	enter_house(g)
}

// Walks out of a quest room by its left or right door.
@(private = "file")
leave_house :: proc(g: ^Game, dx: int) {
	for _ in 0 ..< MAP_SIZE {
		press(g, 0, 1)
	}
	for _ in 0 ..< MAP_SIZE {
		if kind := top_place(g).kind; kind != .Quest && kind != .Thanks {
			return
		}
		if top_place(g).kind == .Thanks && top_place(g).row == 1 {
			return // the errand was just finished
		}
		press(g, dx, 0)
	}
}

@(private = "file")
find_quest :: proc(g: ^Game, kind: Quest_Kind, skip := -1) -> (city, house: int) {
	for &c, i in g.cities[:g.city_count] {
		for _, h in c.houses[:c.house_count] {
			if i != skip && quest_of(g, i, h).kind == kind {
				return i, h
			}
		}
	}
	return -1, -1
}

@(test)
berry_errand :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	p := &g.player
	city, house := find_quest(g, .Berries)
	quest := quest_of(g, city, house)
	add_food(p, quest.berry, quest.count - 1)

	visit_house(g, city, house)
	testing.expect_value(t, quest_door(g, top_place(g)), Quest_Door.None) // one short
	leave_house(g, -1)
	testing.expect_value(t, top_place(g).kind, Place_Kind.Town)
	testing.expect_value(t, quest_of(g, city, house), quest) // it waits, unchanged

	add_food(p, quest.berry, 2)
	visit_house(g, city, house)
	leave_house(g, 1)
	testing.expect_value(t, top_place(g).kind, Place_Kind.Thanks)
	testing.expect_value(t, p.foods[quest.berry], 1)
	testing.expect_value(t, p.money, quest.pay)

	p.awake, p.hunger, p.sleep_deprivation = 300, 0, 1
	leave_house(g, 1) // sleep: as in the tent
	testing.expect_value(t, top_place(g).kind, Place_Kind.Town)
	testing.expect_value(t, p.awake, 0)
	testing.expect_value(t, p.hunger, 100 + MEAL_MINUTES)
	testing.expect_value(t, p.sleep_deprivation, 0)

	testing.expect(t, !has_errand(g, city, house))
	p.game += QUEST_WAIT - 1
	testing.expect(t, !has_errand(g, city, house))
	p.game += 1
	testing.expect(t, has_errand(g, city, house))
}

@(test)
parcel_errand :: proc(t: ^testing.T) {
	g := new_test_game()
	defer free(g)
	p := &g.player
	city, house := find_quest(g, .Parcel)
	quest := quest_of(g, city, house)
	visit_house(g, city, house)
	leave_house(g, 1)
	testing.expect(t, is_carrying_from(g, city, house))
	testing.expect(t, !has_errand(g, city, house))

	other_city, other_house := find_quest(g, .Parcel, city)
	if !(quest.city == other_city && quest.house == other_house) {
		visit_house(g, other_city, other_house) // only one at a time
		testing.expect_value(t, quest_door(g, top_place(g)), Quest_Door.None)
	}

	data, back := new(Save), new(Game)
	defer free(data)
	defer free(back)
	testing.expect(t, load_game(back, data, save_game(g, data)))
	testing.expect_value(t, back.player.parcel, p.parcel)

	visit_house(g, quest.city, quest.house)
	testing.expect_value(t, top_place(g).kind, Place_Kind.Thanks)
	testing.expect_value(t, p.money, quest.pay)
	testing.expect(t, !p.parcel.carried)
	testing.expect(t, is_waiting(g, &g.cities[city].houses[house]))
	leave_house(g, -1)
	testing.expect_value(t, top_place(g).kind, Place_Kind.Town)
}

@(test)
every_errand_makes_sense :: proc(t: ^testing.T) {
	g := new(Game)
	defer free(g)
	kinds: [Quest_Kind]int
	for seed in u32(0) ..< 100 {
		init_game(g, seed)
		for &city, i in g.cities[:g.city_count] {
			for &house, h in city.houses[:city.house_count] {
				for done in i32(0) ..< 5 {
					house.done = done
					quest := quest_of(g, i, h)
					kinds[quest.kind] += 1
					testing.expect(t, quest.pay > 0)
					if quest.kind == .Parcel {
						testing.expect(t, quest.city != i && quest.house < g.cities[quest.city].house_count)
						continue
					}
					// Better than selling to a new shop, and never a profit on berries bought from one.
					testing.expect(t, quest.pay > sell_price(&city, quest.berry, quest.count))
					testing.expect(t, quest.pay < buy_price(&city, quest.berry, quest.count))
				}
			}
		}
	}
	share := f64(kinds[.Parcel]) / f64(kinds[.Parcel] + kinds[.Berries])
	testing.expect(t, share > 0.45 && share < 0.55)
}
