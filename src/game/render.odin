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
		draw_town(f, player_city(g))
	case .Camp:
		draw_camp(f, place)
	case .Eating:
		draw_eating(f, g, place)
	case .Shop, .Shop_Buy, .Shop_Sell, .Shop_Buy_Count, .Shop_Sell_Count:
		draw_shop(f, g, place)
	}
	draw_stats(f, &g.player)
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

draw_town :: proc(f: ^Frame, city: ^City) {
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
				draw_sprite(f, BERRY_SHOP if at.effect == .Berry_Shop else QUEST, c, r)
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
	case .Island, .Town, .Camp, .Eating:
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
