package game

// The errands behind the "?" signs. The original marks these houses "quest" and does nothing with them, so
// all of this is the port's; the design was agreed with the author on December 30, 2026.
//
// A house's errand is worked out from the island's seed and how many errands it has already had, so a save
// needs only that number. It never touches Game.rng: the island and its bushes stay the original's.

QUEST_WAIT :: 3 * DAY_MINUTES // from finishing an errand to the house's next
PARCEL_PAY :: 3 // dollars for each screen between the two towns
PARCEL_TOWNS :: 8 // a parcel goes to one of this many nearest towns

Quest_Kind :: enum u8 {
	Berries,
	Parcel,
}

Quest :: struct {
	kind: Quest_Kind,
	pay: i32,
	berry: Color,
	count: i32,
	city, house: int, // where the parcel goes
}

Quest_House :: struct {
	column, row: int,
	color: Color,
	done: i32, // errands finished here
	ready_at: i32, // the game minute of the next
}

// The parcel being carried, by the house that sent it.
Parcel :: struct {
	carried: bool,
	city, house: int,
}

// How often each berry is asked for, and how many.
@(rodata)
QUEST_WEIGHT := [Color]int{.Crimson = 6, .Copper = 6, .Gold = 6, .Jade = 5, .Turquoise = 4, .Azure = 3, .Amethyst = 2, .Silver = 1}
@(rodata)
QUEST_LEAST := [Color]int{.Crimson = 5, .Copper = 4, .Gold = 3, .Jade = 2, .Turquoise = 2, .Azure = 1, .Amethyst = 1, .Silver = 1}
@(rodata)
QUEST_MOST := [Color]int{.Crimson = 9, .Copper = 6, .Gold = 5, .Jade = 4, .Turquoise = 3, .Azure = 2, .Amethyst = 1, .Silver = 1}

city_distance :: proc(a, b: ^City) -> int {
	return abs(a.atlas_column - b.atlas_column) + abs(a.atlas_row - b.atlas_row)
}

quest_of :: proc(g: ^Game, city_index, house_index: int) -> (quest: Quest) {
	city := &g.cities[city_index]
	state := g.seed ~ u32(city_index + 1) * 0x9E3779B1 ~ u32(house_index + 1) * 0x85EBCA77
	state ~= u32(city.houses[house_index].done) * 0xC2B2AE3D
	roll :: proc(state: ^u32, lo, hi: int) -> int {
		return lo + int((u64(mulberry32(state)) * u64(hi - lo + 1)) >> 32)
	}

	if roll(&state, 0, 1) == 1 {
		// The nearest other towns that have someone to take a parcel in.
		near: [PARCEL_TOWNS]int
		count := 0
		for distance := 1; distance < 2 * ATLAS_SIZE && count < len(near); distance += 1 {
			for &other, i in g.cities[:g.city_count] {
				if count < len(near) && other.house_count > 0 && city_distance(city, &other) == distance {
					near[count] = i
					count += 1
				}
			}
		}
		if count > 0 {
			quest.kind = .Parcel
			quest.city = near[roll(&state, 0, count - 1)]
			to := &g.cities[quest.city]
			quest.house = roll(&state, 0, to.house_count - 1)
			quest.pay = PARCEL_PAY * i32(city_distance(city, to))
			return
		}
	}

	total := 0
	for weight in QUEST_WEIGHT {
		total += weight
	}
	pick := roll(&state, 0, total - 1)
	for weight, berry in QUEST_WEIGHT {
		if pick < weight {
			quest.berry = berry
			break
		}
		pick -= weight
	}
	quest.count = i32(roll(&state, QUEST_LEAST[quest.berry], QUEST_MOST[quest.berry]))
	quest.pay = quest.count * PRICES[quest.berry]
	return
}

// The quest house the player stands in, or -1.
house_here :: proc(city: ^City) -> int {
	for house, i in city.houses[:city.house_count] {
		if house.column == city.column && house.row == city.row {
			return i
		}
	}
	return -1
}

is_carrying_from :: proc(g: ^Game, city, house: int) -> bool {
	parcel := g.player.parcel
	return parcel.carried && parcel.city == city && parcel.house == house
}

is_waiting :: proc(g: ^Game, house: ^Quest_House) -> bool {
	return g.player.game < house.ready_at
}

// Whether a house's sign shows its "?".
has_errand :: proc(g: ^Game, city, house: int) -> bool {
	return !is_waiting(g, &g.cities[city].houses[house]) && !is_carrying_from(g, city, house)
}

finish_quest :: proc(g: ^Game, city, house: int, pay: i32) {
	from := &g.cities[city].houses[house]
	from.done += 1
	from.ready_at = g.player.game + QUEST_WAIT
	g.player.money += pay
}

enter_house :: proc(g: ^Game) {
	city := int(player_screen(g).city)
	house := house_here(&g.cities[city])
	if house < 0 {
		return
	}
	if parcel := &g.player.parcel; parcel.carried {
		quest := quest_of(g, parcel.city, parcel.house)
		if quest.city == city && quest.house == house {
			finish_quest(g, parcel.city, parcel.house, quest.pay)
			parcel^ = {}
			push_place(g, {kind = .Thanks, column = 1, row = 1, pay = quest.pay})
			return
		}
	}
	push_place(g, {kind = .Quest, column = 1, row = 1})
}

Quest_Door :: enum u8 { // the right-hand door
	None,
	Give,
	Take,
	Sleep,
}

quest_door :: proc(g: ^Game, place: ^Place) -> Quest_Door {
	if place.kind == .Thanks {
		return .Sleep
	}
	city := int(player_screen(g).city)
	house := house_here(&g.cities[city])
	if !has_errand(g, city, house) {
		return .None
	}
	quest := quest_of(g, city, house)
	if quest.kind == .Parcel {
		return .None if g.player.parcel.carried else .Take
	}
	return .Give if g.player.foods[quest.berry] >= quest.count else .None
}

walk_quest :: proc(g: ^Game, place: ^Place, dx, dy: int) {
	LAST :: MAP_SIZE - 1
	c, r := place.column + dx, place.row + dy
	door := quest_door(g, place)
	if inside(c, r) {
		if !is_border(c, r) || r == LAST - 1 && (c == 0 || door != .None) {
			place.column, place.row = c, r
		}
		return
	}
	if c < 0 {
		pop_place(g)
		return
	}
	city := int(player_screen(g).city)
	house := house_here(&g.cities[city])
	switch door {
	case .None:
	case .Give:
		quest := quest_of(g, city, house)
		g.player.foods[quest.berry] -= quest.count
		finish_quest(g, city, house, quest.pay)
		place^ = {kind = .Thanks, column = 1, row = 1, pay = quest.pay}
	case .Take:
		g.player.parcel = {true, city, house}
		pop_place(g)
	case .Sleep:
		sleep(&g.player)
		pop_place(g)
	}
}
