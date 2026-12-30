package game

// Draws the game at the artwork's real size, 160 by 120, one pixel per art pixel. The page scales it up.

import "core:fmt"

SCREEN_WIDTH :: 160
SCREEN_HEIGHT :: 120
CELL :: 8
STATS_COLUMN :: MAP_SIZE

Frame :: [SCREEN_WIDTH * SCREEN_HEIGHT][4]u8

// Sprite numbers, in the order tools/pack_sprites.py writes them.
BLANK :: 0
WATER :: 1
GRASS :: 2
PATH :: 3
TREE :: 4
BUSH :: 5
TAGON :: 6
TENT :: 7
BERRY_SHOP :: 8
QUEST :: 9
TOWNS :: 10
HOUSES :: 18
SIGNS :: 26
BRICKS :: 34
BERRIES :: 42
BOXES :: 50
FONT :: 58

ARROW_UP :: "\x01"
ARROW_DOWN :: "\x02"
ARROW_LEFT :: "\x03"
ARROW_RIGHT :: "\x04"
FULL_HEART :: "\x05"
HALF_HEART :: "\x06"
EMPTY_HEART :: "\x07"

@(rodata)
opposite := [Color]Color{
	.Crimson = .Turquoise,
	.Copper = .Azure,
	.Gold = .Amethyst,
	.Jade = .Silver,
	.Turquoise = .Crimson,
	.Azure = .Copper,
	.Amethyst = .Gold,
	.Silver = .Jade,
}

draw_sprite :: proc(f: ^Frame, sprite, column, row: int) {
	pixels := sprite_pixels[sprite * CELL * CELL:][:CELL * CELL]
	for y in 0 ..< CELL {
		for x in 0 ..< CELL {
			if index := pixels[y * CELL + x]; index != 0 {
				f[(row * CELL + y) * SCREEN_WIDTH + column * CELL + x] = palette[index]
			}
		}
	}
}

glyph_index :: proc(c: u8) -> int {
	c := c
	if c >= 'A' && c <= 'Z' {
		c += 'a' - 'A'
	}
	for i in 0 ..< len(glyphs) {
		if glyphs[i] == c {
			return i
		}
	}
	return -1
}

write :: proc(f: ^Frame, column, row: int, text: string, color: Color, inverted := false, limit := MAP_SIZE) {
	for i in 0 ..< len(text) {
		if column + i >= limit {
			return
		}
		if glyph := glyph_index(text[i]); glyph >= 0 {
			style := 8 if inverted else 0
			draw_sprite(f, FONT + (style + int(color)) * GLYPH_COUNT + glyph, column + i, row)
		}
	}
}

draw_game :: proc(f: ^Frame, g: ^Game) {
	place := top_place(g)
	switch place.kind {
	case .Island:
		draw_island(f, g)
	case .Town:
		draw_town(f, g, player_city(g))
	case .Camp:
		draw_camp(f, place)
	case .Eating:
		draw_eating(f, g, place)
	case .Shop, .Shop_Buy, .Shop_Sell, .Shop_Buy_Count, .Shop_Sell_Count:
		draw_shop(f, g, place)
	case .Quest, .Thanks:
		draw_quest(f, g, place)
	}
	draw_stats(f, &g.player)
	draw_parcel(f, g)
}

draw_island :: proc(f: ^Frame, g: ^Game) {
	screen := player_screen(g)
	sprites := [Terrain]int{.Water = WATER, .Grass = GRASS, .Path = PATH, .Tree = TREE, .Bush = BUSH}
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			draw_sprite(f, sprites[screen.cells[c][r].terrain], c, r)
		}
	}
	switch g.banner {
	case .None:
	case .Welcome:
		write(f, 3, 6, " Welcome ", .Silver, true)
		write(f, 3, 7, "   To    ", .Silver, true)
		write(f, 3, 8, " Krostdi ", .Silver, true)
		write(f, 3, 9, " Island! ", .Silver, true)
	case .Town_Name:
		name := city_names[player_city(g).name]
		write(f, CENTER - len(name) / 2, CENTER + 1, name, .Silver)
	}
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			at := screen.cells[c][r]
			switch at.item {
			case .None:
			case .Tent:
				draw_sprite(f, TENT, c, r)
			case .Town:
				draw_sprite(f, TOWNS + int(at.color), c, r)
			case .Berries:
				draw_sprite(f, BERRIES + int(at.color), c, r)
			}
		}
	}
	draw_sprite(f, TAGON, g.player.column, g.player.row)
}

draw_town :: proc(f: ^Frame, g: ^Game, city: ^City) {
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			at := city.cells[c][r]
			draw_sprite(f, BRICKS + int(city.color) if at.brick else PATH if at.path else GRASS, c, r)
		}
	}
	name := city_names[city.name]
	write(f, CENTER - len(name) / 2, MAP_SIZE - 1 if city.gate == 1 else 0, name, city.color)
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			at := city.cells[c][r]
			if at.item == .House {
				draw_sprite(f, HOUSES + int(at.color), c, r)
			} else if at.item == .Sign {
				draw_sprite(f, SIGNS + int(at.color), c, r)
				if at.effect == .Berry_Shop {
					draw_sprite(f, BERRY_SHOP, c, r)
				} else {
					for house, i in city.houses[:city.house_count] {
						if house.color == at.color && has_errand(g, int(player_screen(g).city), i) {
							draw_sprite(f, QUEST, c, r)
						}
					}
				}
			}
		}
	}
	draw_sprite(f, TAGON, city.column, city.row)
}

draw_camp :: proc(f: ^Frame, place: ^Place) {
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			draw_sprite(f, TREE if camp_wall(c, r) else GRASS, c, r)
		}
	}
	draw_sprite(f, TENT, CENTER, CENTER)
	draw_sprite(f, TAGON, place.column, place.row)
}

draw_room :: proc(f: ^Frame, color: Color) {
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			draw_sprite(f, BRICKS + int(color) if is_border(c, r) else BLANK, c, r)
		}
	}
}

draw_eating :: proc(f: ^Frame, g: ^Game, place: ^Place) {
	draw_room(f, .Crimson)
	write(f, 1, 1, "Time to eat", .Silver)
	write(f, 1, MAP_SIZE - 2, "Nothing", .Silver)
	write(f, 0, MAP_SIZE - 2, ARROW_LEFT, .Copper)
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			if berry, ok := meal_at(&g.player, c, r); ok {
				draw_sprite(f, BERRIES + int(berry), c, r)
			}
		}
	}
	draw_sprite(f, TAGON, place.column, place.row)
}

draw_shop :: proc(f: ^Frame, g: ^Game, place: ^Place) {
	LAST :: MAP_SIZE - 1
	color := player_city(g).color
	ink := opposite[color]
	draw_room(f, color)
	write(f, 2, 0, "Berry Shop", color, true)
	switch place.kind {
	case .Shop:
		write(f, 5, LAST - 1, "Leave", ink)
		write(f, CENTER, LAST, ARROW_DOWN, ink)
		if shop_can_buy(g) {
			write(f, 1, CENTER, "Buy", ink)
			write(f, 0, CENTER, ARROW_LEFT, ink)
		}
		if shop_can_sell(g) {
			write(f, MAP_SIZE - 5, CENTER, "Sell", ink)
			write(f, LAST, CENTER, ARROW_RIGHT, ink)
		}
	case .Shop_Buy, .Shop_Sell:
		write(f, 4, 1, "Which?", ink)
		write(f, 1, LAST - 1, "Cancel", ink)
		write(f, 0, LAST - 1, ARROW_LEFT, ink)
	case .Shop_Buy_Count, .Shop_Sell_Count:
		write(f, 3, 1, "How Many?", ink)
		write(f, 1, LAST - 1, "None", ink)
		write(f, 0, LAST - 1, ARROW_LEFT, ink)
		if place.kind == .Shop_Buy_Count {
			write(f, MAP_SIZE - 4, LAST - 1, "Buy", ink)
		} else {
			write(f, MAP_SIZE - 5, LAST - 1, "Sell", ink)
		}
		write(f, LAST, LAST - 1, ARROW_RIGHT, ink)
	case .Island, .Town, .Camp, .Eating, .Quest, .Thanks:
	}
	for i in 0 ..< MAX_SPOTS {
		if berry, ok := shop_spot(g, place, i); ok {
			c, r := spot_position(i)
			draw_sprite(f, BERRIES + int(berry), c, r)
		}
	}
	draw_sprite(f, TAGON, place.column, place.row)
	for i in 0 ..< MAX_SPOTS {
		if place.picked >> uint(i) & 1 != 0 {
			c, r := spot_position(i)
			draw_sprite(f, BOXES + int(ink), c, r)
		}
	}
}

@(rodata)
color_names := [Color]string{
	.Crimson = "crimson",
	.Copper = "copper",
	.Gold = "gold",
	.Jade = "jade",
	.Turquoise = "turquoise",
	.Azure = "azure",
	.Amethyst = "amethyst",
	.Silver = "silver",
}

draw_quest :: proc(f: ^Frame, g: ^Game, place: ^Place) {
	LAST :: MAP_SIZE - 1
	city_index := int(player_screen(g).city)
	city := &g.cities[city_index]
	house_index := house_here(city)
	house := &city.houses[house_index]
	ink := opposite[house.color]
	buffer: [32]u8

	pays :: proc(f: ^Frame, row: int, text: string, pay: i32, ink: Color) {
		buffer: [16]u8
		write(f, 1, row, text, ink)
		write(f, 2 + len(text), row, fmt.bprintf(buffer[:], "$%d", pay), .Gold) // only gold has a "$"
	}

	draw_room(f, house.color)
	write(f, 5, 0, "Quest", house.color, true)
	if place.kind == .Thanks {
		write(f, 1, 2, "Thank you!", ink)
		pays(f, 4, "Here is", place.pay, ink)
		write(f, 1, 6, "Sleep here", ink)
		write(f, 1, 7, "tonight?", ink)
	} else if is_waiting(g, house) {
		days := (house.ready_at - g.player.game + DAY_MINUTES - 1) / DAY_MINUTES
		write(f, 1, 2, "Nothing now.", ink)
		write(f, 1, 4, "Come back", ink)
		write(f, 1, 5, fmt.bprintf(buffer[:], "in %d day%s", days, "" if days == 1 else "s"), ink)
	} else {
		quest := quest_of(g, city_index, house_index)
		switch quest.kind {
		case .Berries:
			write(f, 1, 2, "Please bring", ink)
			write(f, 1, 4, fmt.bprintf(buffer[:], "%d", quest.count), ink)
			draw_sprite(f, BERRIES + int(quest.berry), 3, 4)
			write(f, 5, 4, color_names[quest.berry], quest.berry)
			write(f, 1, 6, fmt.bprintf(buffer[:], "You have %d", min(g.player.foods[quest.berry], 9999)), ink)
			pays(f, 8, "Pays", quest.pay, ink)
		case .Parcel:
			to := &g.cities[quest.city]
			color := to.houses[quest.house].color
			write(f, 1, 2, "Please take a", ink)
			write(f, 1, 3, "parcel to the", ink)
			draw_sprite(f, HOUSES + int(color), 1, 4)
			write(f, 3, 4, color_names[color], color)
			write(f, 1, 5, "house in", ink)
			write(f, 1, 6, city_names[to.name], to.color)
			draw_way(f, city.atlas_column, city.atlas_row, to, 1, 8, ink)
			pays(f, 10, "Pays", quest.pay, ink)
			if is_carrying_from(g, city_index, house_index) {
				write(f, 1, 11, "You have it.", ink)
			} else if g.player.parcel.carried {
				write(f, 1, 11, "Hands full!", ink)
			}
		}
	}

	write(f, 1, LAST - 1, "Leave", ink)
	write(f, 0, LAST - 1, ARROW_LEFT, ink)
	label: string
	switch quest_door(g, place) {
	case .None:
	case .Give:
		label = "Give"
	case .Take:
		label = "Take"
	case .Sleep:
		label = "Sleep"
	}
	if label != "" {
		write(f, LAST - len(label), LAST - 1, label, ink)
		write(f, LAST, LAST - 1, ARROW_RIGHT, ink)
	}
	draw_sprite(f, TAGON, place.column, place.row)
}

// Screens to go to a town, as arrows with numbers, on two rows. Nothing once there.
draw_way :: proc(f: ^Frame, atlas_column, atlas_row: int, to: ^City, column, row: int, ink: Color, limit := MAP_SIZE) {
	buffer: [16]u8
	line := row
	if down := to.atlas_row - atlas_row; down != 0 {
		write(f, column, line, fmt.bprintf(buffer[:], "%s%d", ARROW_DOWN if down > 0 else ARROW_UP, abs(down)), ink, limit = limit)
		line += 1
	}
	if right := to.atlas_column - atlas_column; right != 0 {
		write(f, column, line, fmt.bprintf(buffer[:], "%s%d", ARROW_RIGHT if right > 0 else ARROW_LEFT, abs(right)), ink, limit = limit)
	}
}

// The parcel being carried: whose house, the start of the town's name, and the way there from here.
draw_parcel :: proc(f: ^Frame, g: ^Game) {
	LIMIT :: STATS_COLUMN + 5
	parcel := g.player.parcel
	if !parcel.carried {
		return
	}
	quest := quest_of(g, parcel.city, parcel.house)
	to := &g.cities[quest.city]
	draw_sprite(f, HOUSES + int(to.houses[quest.house].color), STATS_COLUMN, 5)
	write(f, STATS_COLUMN, 6, city_names[to.name], to.color, limit = LIMIT)
	draw_way(f, g.player.atlas_column, g.player.atlas_row, to, STATS_COLUMN, 7, .Silver, LIMIT)
}

draw_stats :: proc(f: ^Frame, p: ^Player) {
	LIMIT :: STATS_COLUMN + 5
	for c in STATS_COLUMN ..< LIMIT {
		for r in 0 ..< MAP_SIZE {
			write(f, c, r, " ", .Crimson, limit = LIMIT)
		}
	}
	buffer: [32]u8
	write(f, STATS_COLUMN, 0, fmt.bprintf(buffer[:], "%02d:%02d", p.awake / 60, p.awake % 60), .Azure, limit = LIMIT)
	write(f, STATS_COLUMN, 1, fmt.bprintf(buffer[:], "%02d:%02d", p.hunger / 60, p.hunger % 60), .Copper, limit = LIMIT)
	left := health(p)
	if left < 0 {
		write(f, STATS_COLUMN, 2, "DEAD!", .Crimson, true, LIMIT)
	} else {
		for i in 0 ..< 5 {
			heart := FULL_HEART if left > 1 else HALF_HEART if left == 1 else EMPTY_HEART
			write(f, STATS_COLUMN + i, 2, heart, .Crimson, limit = LIMIT)
			left = max(0, left - 2)
		}
	}
	cash := fmt.bprintf(buffer[:], "$%d", min(p.money, 9999))
	write(f, LIMIT - len(cash), 3, cash, .Gold, limit = LIMIT)
}
