package game

// A save is a list of numbers: the island's seed, then everything that changes in play. Loading builds the
// island again from the seed. Changing anything in world.odin therefore needs a new SAVE_VERSION.

SAVE_VERSION :: 3 // 1 had no quests, 2 had the original's shops and meals; both still load
SAVE_MAX :: 4096

Save :: [SAVE_MAX]i32

@(private)
Cursor :: struct {
	data: ^Save,
	at, count: int,
	bad: bool,
}

@(private)
put :: proc(s: ^Cursor, #any_int value: int) {
	s.data[s.at] = i32(value)
	s.at += 1
}

// Reads a number and checks that it is from lo to hi.
@(private)
take :: proc(s: ^Cursor, lo, hi: int) -> int {
	if s.bad || s.at >= s.count {
		s.bad = true
		return lo
	}
	value := int(s.data[s.at])
	s.at += 1
	if value < lo || value > hi {
		s.bad = true
		return lo
	}
	return value
}

save_game :: proc(g: ^Game, data: ^Save) -> int {
	s := Cursor{data = data}
	p := &g.player
	put(&s, SAVE_VERSION)
	put(&s, g.seed & 0xFFFF)
	put(&s, g.seed >> 16)
	put(&s, g.rng & 0xFFFF)
	put(&s, g.rng >> 16)
	put(&s, int(g.start))
	for v in ([?]int{p.atlas_column, p.atlas_row, p.column, p.row}) {
		put(&s, v)
	}
	for v in ([?]i32{p.money, p.awake, p.hunger, p.game, p.starvation, p.sleep_deprivation}) {
		put(&s, v)
	}
	put(&s, p.food_kinds)
	for kind in p.food_order[:p.food_kinds] {
		put(&s, int(kind))
		put(&s, p.foods[kind])
	}
	put(&s, int(g.banner))
	put(&s, g.depth)
	for place in g.places[:g.depth] {
		put(&s, int(place.kind))
		put(&s, place.column)
		put(&s, place.row)
		put(&s, int(place.berry))
		put(&s, int(u32(place.picked & 0x3FFFF)))
		put(&s, int(u32(place.picked >> 18)))
		put(&s, place.pay)
		put(&s, place.fed)
	}
	put(&s, int(p.parcel.carried))
	put(&s, p.parcel.city)
	put(&s, p.parcel.house)
	for &column in g.atlas {
		for &screen in column {
			for &cells in screen.cells {
				for &at in cells {
					if at.terrain == .Bush {
						put(&s, int(at.color) + 1 if at.item == .Berries else 0)
						put(&s, at.respawn)
					}
				}
			}
		}
	}
	for &city in g.cities[:g.city_count] {
		put(&s, city.column)
		put(&s, city.row)
		for berry in Color {
			put(&s, city.supply[berry])
			put(&s, city.demand[berry])
		}
		for house in city.houses[:city.house_count] {
			put(&s, house.done)
			put(&s, house.ready_at)
		}
	}
	return s.at
}

// Fills g from a save. On false g is not usable: start a new game.
load_game :: proc(g: ^Game, data: ^Save, count: int) -> bool {
	BIG :: 100_000_000
	s := Cursor{data = data, count = min(count, SAVE_MAX)}
	version := take(&s, 1, SAVE_VERSION)
	seed_low, seed_high := take(&s, 0, 0xFFFF), take(&s, 0, 0xFFFF)
	rng_low, rng_high := take(&s, 0, 0xFFFF), take(&s, 0, 0xFFFF)
	start := Start(take(&s, 0, len(Start) - 1)) if version >= 3 else .Nothing
	if s.bad {
		return false
	}
	init_game(g, u32(seed_high) << 16 | u32(seed_low))
	g.start = start
	g.rng = u32(rng_high) << 16 | u32(rng_low)

	p := &g.player
	p.atlas_column = take(&s, 0, ATLAS_SIZE - 1)
	p.atlas_row = take(&s, 0, ATLAS_SIZE - 1)
	p.column = take(&s, 0, MAP_SIZE - 1)
	p.row = take(&s, 0, MAP_SIZE - 1)
	p.money = i32(take(&s, 0, BIG))
	p.awake = i32(take(&s, 0, DAY_MINUTES - 1))
	p.hunger = i32(take(&s, 0, BIG))
	p.game = i32(take(&s, 0, BIG))
	p.starvation = i32(take(&s, 0, MAX_HEALTH))
	p.sleep_deprivation = i32(take(&s, 0, MAX_HEALTH))
	p.food_kinds = take(&s, 0, len(Color))
	seen: bit_set[Color]
	for i in 0 ..< p.food_kinds {
		kind := Color(take(&s, 0, len(Color) - 1))
		if kind in seen {
			return false
		}
		seen += {kind}
		p.food_order[i] = kind
		p.foods[kind] = i32(take(&s, 0, BIG))
	}
	g.banner, g.banner_left = Banner(take(&s, 0, len(Banner) - 1)), MESSAGE_TIME
	g.depth = take(&s, 1, MAX_PLACES)
	for &place, i in g.places[:g.depth] {
		place.kind = Place_Kind(take(&s, 0, len(Place_Kind) - 1))
		place.column = take(&s, 0, MAP_SIZE - 1)
		place.row = take(&s, 0, MAP_SIZE - 1)
		place.berry = Color(take(&s, 0, len(Color) - 1))
		low, high := take(&s, 0, 0x3FFFF), take(&s, 0, 0x3FFFF)
		place.picked = u64(high) << 18 | u64(low)
		if version >= 2 {
			place.pay = i32(take(&s, 0, BIG))
		}
		if version >= 3 {
			place.fed = i32(take(&s, 0, 1000))
		}
		#partial switch place.kind {
		case .Shop, .Shop_Buy, .Shop_Sell, .Shop_Buy_Count, .Shop_Sell_Count:
			if version < 3 {
				place = SHOP_ENTRANCE // the rooms were laid out differently
			}
		}
		if (i == 0) != (place.kind == .Island) {
			return false
		}
	}
	if version >= 2 {
		p.parcel.carried = take(&s, 0, 1) == 1
		p.parcel.city = take(&s, 0, g.city_count - 1)
		p.parcel.house = take(&s, 0, len(City{}.houses) - 1)
	}
	for &column in g.atlas {
		for &screen in column {
			for &cells in screen.cells {
				for &at in cells {
					if at.terrain == .Bush {
						if berry := take(&s, 0, len(Color)); berry > 0 {
							at.item, at.color = .Berries, Color(berry - 1)
						}
						at.respawn = i32(take(&s, 0, BIG))
					}
				}
			}
		}
	}
	for &city in g.cities[:g.city_count] {
		city.column = take(&s, 0, MAP_SIZE - 1)
		city.row = take(&s, 0, MAP_SIZE - 1)
		for berry in Color {
			city.supply[berry] = i32(take(&s, 1, 1_000_000))
			city.demand[berry] = i32(take(&s, 1, 1_000_000))
		}
		if version >= 2 {
			for &house in city.houses[:city.house_count] {
				house.done = i32(take(&s, 0, BIG))
				house.ready_at = i32(take(&s, 0, BIG))
			}
		}
	}
	if s.bad || s.at != s.count || player_land(g).terrain == .Water || health(p) < 0 {
		return false
	}
	// Towns and shops need a town here, and the writing needs its name.
	needs_town := g.banner == .Town_Name
	needs_house := false
	for place in g.places[:g.depth] {
		needs_town |= place.kind == .Town || place.kind >= .Shop
		needs_house |= place.kind == .Quest || place.kind == .Thanks
	}
	city := player_city(g)
	if needs_town && city == nil || needs_house && house_here(city) < 0 {
		return false
	}
	// A parcel must come from a house that sends one.
	parcel := p.parcel
	if parcel.carried {
		if parcel.house >= g.cities[parcel.city].house_count {
			return false
		}
		return quest_of(g, parcel.city, parcel.house).kind == .Parcel
	}
	return true
}
