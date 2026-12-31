package game

// Building the island: a port of the original's initGame, maze.js, mazeToMapTable.js and cityBuilder.js.
// It draws random numbers in the original's order, so tools/parity.mjs can run the two side by side.

import "core:mem"

MAP_SIZE :: 15 // a screen is 15 by 15 cells
CENTER :: 7
ATLAS_SIZE :: 16 // the island is 16 by 16 screens
BUSH_COUNT :: 20
RESPAWN_MINUTES :: 24 * 60

// Berries, shop goods and prices all use this order.
Color :: enum u8 {
	Crimson,
	Copper,
	Gold,
	Jade,
	Turquoise,
	Azure,
	Amethyst,
	Silver,
}

Terrain :: enum u8 {
	Water,
	Grass,
	Path,
	Tree,
	Bush,
}

Item :: enum u8 {
	None,
	Tent,
	Town,
	Berries,
}

Land :: struct {
	terrain: Terrain,
	item: Item,
	color: Color, // of the town or the berries
	respawn: i32, // bushes: the game minute when the next berry may grow
}

Screen :: struct {
	cells: [MAP_SIZE][MAP_SIZE]Land, // [column][row], as in the original
	city: i32, // index into Game.cities, or -1
}

Town_Item :: enum u8 {
	None,
	House,
	Sign,
}

Town_Effect :: enum u8 {
	None,
	Berry_Shop,
	Quest,
}

Town_Cell :: struct {
	path: bool, // otherwise grass
	brick: bool,
	item: Town_Item,
	color: Color,
	effect: Town_Effect,
}

City :: struct {
	name: i32, // index into city_names
	color: Color,
	gate: u8, // the direction flag of the road
	atlas_column, atlas_row: int,
	column, row: int, // where the player stands, or last stood
	cells: [MAP_SIZE][MAP_SIZE]Town_Cell,
	shop_column, shop_row: int,
	supply, demand: [Color]i32,
	houses: [8]Quest_House, // every house but the shop
	house_count: int,
}

// ---- Random numbers: mulberry32, simple enough to repeat in the parity test's JavaScript ----

mulberry32 :: proc(state: ^u32) -> u32 {
	state^ += 0x6D2B79F5
	t := state^
	t = (t ~ (t >> 15)) * (t | 1)
	t ~= t + (t ~ (t >> 7)) * (t | 61)
	return t ~ (t >> 14)
}

// lo to hi, both included. Always uses one random number.
random_range :: proc(g: ^Game, lo, hi: int) -> int {
	return lo + int((u64(mulberry32(&g.rng)) * u64(hi - lo + 1)) >> 32)
}

// ---- Mazes ----

Maze_State :: enum u8 {
	Outside,
	Frontier,
	Inside,
	Missing, // sea: not part of the maze
}

Maze :: struct {
	size: int,
	state: [ATLAS_SIZE][ATLAS_SIZE]Maze_State,
	doors: [ATLAS_SIZE][ATLAS_SIZE]u8, // open doors: 1 up, 2 right, 4 down, 8 left
}

delta_x := [4]int{0, 1, 0, -1}
delta_y := [4]int{-1, 0, 1, 0}

maze_neighbor :: proc(m: ^Maze, column, row, direction: int) -> (c, r: int, ok: bool) {
	c, r = column + delta_x[direction], row + delta_y[direction]
	ok = c >= 0 && r >= 0 && c < m.size && r < m.size && m.state[c][r] != .Missing
	return
}

generate_maze :: proc(g: ^Game, m: ^Maze) {
	Spot :: struct {
		column, row: int,
	}
	frontier: [ATLAS_SIZE * ATLAS_SIZE]Spot
	count := 0

	add_frontier :: proc(m: ^Maze, frontier: []Spot, count: ^int, at: Spot) {
		for direction in 0 ..< 4 {
			c, r, ok := maze_neighbor(m, at.column, at.row, direction)
			if ok && m.state[c][r] == .Outside {
				m.state[c][r] = .Frontier
				frontier[count^] = {c, r}
				count^ += 1
			}
		}
	}

	at: Spot
	for {
		at.column = random_range(g, 0, m.size - 1)
		at.row = random_range(g, 0, m.size - 1)
		if m.state[at.column][at.row] == .Outside {
			break
		}
	}
	m.state[at.column][at.row] = .Inside
	add_frontier(m, frontier[:], &count, at)
	for count > 0 {
		index := random_range(g, 0, count - 1)
		at = frontier[index]
		count -= 1
		frontier[index] = frontier[count]

		choices: [4]int
		choice_count := 0
		for direction in 0 ..< 4 {
			c, r, ok := maze_neighbor(m, at.column, at.row, direction)
			if ok && m.state[c][r] == .Inside {
				choices[choice_count] = direction
				choice_count += 1
			}
		}
		direction := choices[random_range(g, 0, choice_count - 1)]
		c, r, _ := maze_neighbor(m, at.column, at.row, direction)
		m.doors[at.column][at.row] |= 1 << uint(direction)
		m.doors[c][r] |= 1 << uint((direction + 2) % 4)
		m.state[at.column][at.row] = .Inside
		add_frontier(m, frontier[:], &count, at)
	}
}

is_dead_end :: proc(flags: u8) -> bool {
	return flags == 1 || flags == 2 || flags == 4 || flags == 8
}

// Each cell of the 4 by 4 maze becomes 4 by 4 screens; 0 is sea. [flags][column][row]
@(rodata)
quadruple := [16][4][4]u8{
	{{0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 0}, {0, 0, 0, 0}},
	{{0, 0, 0, 0}, {7, 7, 3, 0}, {13, 13, 9, 0}, {0, 0, 0, 0}},
	{{0, 0, 0, 0}, {0, 6, 3, 0}, {0, 14, 11, 0}, {0, 14, 11, 0}},
	{{0, 0, 0, 0}, {7, 7, 3, 0}, {13, 15, 11, 0}, {0, 14, 11, 0}},
	{{0, 0, 0, 0}, {0, 6, 7, 7}, {0, 12, 13, 13}, {0, 0, 0, 0}},
	{{0, 0, 0, 0}, {7, 7, 7, 7}, {13, 13, 13, 13}, {0, 0, 0, 0}},
	{{0, 0, 0, 0}, {0, 6, 7, 7}, {0, 14, 15, 13}, {0, 14, 11, 0}},
	{{0, 0, 0, 0}, {7, 7, 7, 7}, {13, 15, 15, 13}, {0, 14, 11, 0}},
	{{0, 14, 11, 0}, {0, 14, 11, 0}, {0, 12, 9, 0}, {0, 0, 0, 0}},
	{{0, 14, 11, 0}, {7, 15, 11, 0}, {13, 13, 9, 0}, {0, 0, 0, 0}},
	{{0, 14, 11, 0}, {0, 14, 11, 0}, {0, 14, 11, 0}, {0, 14, 11, 0}},
	{{0, 14, 11, 0}, {7, 15, 11, 0}, {13, 15, 11, 0}, {0, 14, 11, 0}},
	{{0, 14, 11, 0}, {0, 14, 15, 7}, {0, 12, 13, 13}, {0, 0, 0, 0}},
	{{0, 14, 11, 0}, {7, 15, 15, 7}, {13, 13, 13, 13}, {0, 0, 0, 0}},
	{{0, 14, 11, 0}, {0, 14, 15, 7}, {0, 14, 15, 13}, {0, 14, 11, 0}},
	{{0, 14, 11, 0}, {7, 15, 15, 7}, {13, 15, 15, 13}, {0, 14, 11, 0}},
}

// A screen's terrain in 3 by 3 blocks of 5 by 5 cells, one string per block column:
// ~ water, . grass, t trees.
screen_blocks :: proc(flags: ^[ATLAS_SIZE][ATLAS_SIZE]u8, c, r: int) -> [3]string {
	switch flags[c][r] {
	case 3:
		return {"~~~", "..~", "t.~"}
	case 6:
		return {"~~~", "~..", "~.t"}
	case 7:
		return {"~~~", "...", "ttt"}
	case 9:
		return {"t.~", "..~", "~~~"}
	case 14:
		return {"~.t", "~.t", "~.t"}
	case 12:
		return {"~.t", "~..", "~~~"}
	case 13:
		return {"ttt", "...", "~~~"}
	case 11:
		return {"t.~", "t.~", "t.~"}
	case 15:
		// Inland, with one corner on the sea.
		switch {
		case flags[c + 1][r - 1] == 0:
			return {"ttt", "..t", "~.t"}
		case flags[c + 1][r + 1] == 0:
			return {"ttt", "t..", "t.~"}
		case flags[c - 1][r + 1] == 0:
			return {"t.~", "t..", "ttt"}
		case flags[c - 1][r - 1] == 0:
			return {"~.t", "..t", "ttt"}
		}
	}
	return {"~~~", "~~~", "~~~"}
}

build_city :: proc(g: ^Game, city: ^City, name: i32, color: Color, gate: u8) {
	city.name = name
	city.color = color
	city.gate = gate

	maze: Maze
	for {
		maze = {size = 3}
		generate_maze(g, &maze)
		if maze.doors[1][1] != 15 {
			break
		}
	}
	switch gate {
	case 1:
		maze.doors[1][0] += 1
	case 2:
		maze.doors[2][1] += 2
	case 4:
		maze.doors[1][2] += 4
	case 8:
		maze.doors[0][1] += 8
	}

	// The original's order, which is not Color's.
	colors := [8]Color{.Crimson, .Copper, .Gold, .Jade, .Turquoise, .Amethyst, .Azure, .Silver}
	color_count := 8
	House :: struct {
		column, row, sign_column, sign_row: int,
	}
	houses: [9]House
	house_count := 0
	for column in 0 ..< 3 {
		for row in 0 ..< 3 {
			flags := maze.doors[column][row]
			for x in 0 ..< 5 {
				for y in 0 ..< 5 {
					path := false
					if flags != 0 {
						path = x == 2 && y == 2
						path |= flags & 1 != 0 && x == 2 && y < 2
						path |= flags & 2 != 0 && y == 2 && x > 2
						path |= flags & 4 != 0 && x == 2 && y > 2
						path |= flags & 8 != 0 && y == 2 && x < 2
					}
					city.cells[column * 5 + x][row * 5 + y].path = path
				}
			}
			if !is_dead_end(flags) {
				continue
			}
			index := random_range(g, 0, color_count - 1)
			house_color := colors[index]
			color_count -= 1
			copy(colors[index:color_count], colors[index + 1:color_count + 1])

			house := House{column = column * 5 + 2, row = row * 5 + 2}
			house.sign_column, house.sign_row = house.column, house.row
			switch flags {
			case 1:
				house.sign_column -= 1
			case 2:
				house.sign_row -= 1
			case 4:
				house.sign_column += 1
			case 8:
				house.sign_row += 1
			}
			at := &city.cells[house.column][house.row]
			at.item, at.color = .House, house_color
			sign := &city.cells[house.sign_column][house.sign_row]
			sign.item, sign.color, sign.effect = .Sign, house_color, .Quest
			houses[house_count] = house
			house_count += 1
		}
	}

	shop_index := random_range(g, 0, house_count - 1)
	shop := houses[shop_index]
	for house, i in houses[:house_count] {
		if i != shop_index {
			city.houses[city.house_count] = {
				column = house.column,
				row = house.row,
				color = city.cells[house.column][house.row].color,
			}
			city.house_count += 1
		}
	}
	city.shop_column, city.shop_row = shop.column, shop.row
	city.cells[shop.sign_column][shop.sign_row].effect = .Berry_Shop
	city.supply = STARTING_STOCK
	city.demand = STARTING_STOCK

	LAST :: MAP_SIZE - 1
	for i in 0 ..< MAP_SIZE {
		city.cells[i][0].brick = true
		city.cells[i][LAST].brick = true
		city.cells[0][i].brick = true
		city.cells[LAST][i].brick = true
	}
	city.column, city.row = CENTER, CENTER
	switch gate {
	case 1:
		city.row = 0
	case 2:
		city.column = LAST
	case 4:
		city.row = LAST
	case 8:
		city.column = 0
	}
	at := &city.cells[city.column][city.row]
	at.brick, at.path = false, true
}

random_land :: proc(g: ^Game) -> (atlas_column, atlas_row, column, row: int) {
	atlas_column = random_range(g, 0, ATLAS_SIZE - 1)
	atlas_row = random_range(g, 0, ATLAS_SIZE - 1)
	column = random_range(g, 0, MAP_SIZE - 1)
	row = random_range(g, 0, MAP_SIZE - 1)
	return
}

// A new island and a new player. Game is large: keep it in a global or on the heap.
init_game :: proc(g: ^Game, seed: u32, start := Start.Nothing) {
	mem.zero_item(g)
	g.start = start
	g.seed = seed
	g.rng = seed

	small := Maze{size = 4}
	generate_maze(g, &small)
	flags: [ATLAS_SIZE][ATLAS_SIZE]u8
	for c in 0 ..< ATLAS_SIZE {
		for r in 0 ..< ATLAS_SIZE {
			flags[c][r] = quadruple[small.doors[c / 4][r / 4]][c % 4][r % 4]
		}
	}

	roads := Maze{size = ATLAS_SIZE}
	for c in 0 ..< ATLAS_SIZE {
		for r in 0 ..< ATLAS_SIZE {
			screen := &g.atlas[c][r]
			screen.city = -1
			blocks := screen_blocks(&flags, c, r)
			for x in 0 ..< MAP_SIZE {
				for y in 0 ..< MAP_SIZE {
					switch blocks[x / 5][y / 5] {
					case '.':
						screen.cells[x][y].terrain = .Grass
					case 't':
						screen.cells[x][y].terrain = .Tree
					}
				}
			}
			if flags[c][r] == 0 {
				roads.state[c][r] = .Missing
			}
		}
	}
	generate_maze(g, &roads)

	names: [MAX_CITIES]i32
	for &name, i in names {
		name = i32(i)
	}
	names_left := MAX_CITIES
	for c in 0 ..< ATLAS_SIZE {
		for r in 0 ..< ATLAS_SIZE {
			doors := roads.doors[c][r]
			screen := &g.atlas[c][r]
			for i in 0 ..= CENTER {
				if doors & 1 != 0 {
					screen.cells[CENTER][i].terrain = .Path
				}
				if doors & 2 != 0 {
					screen.cells[CENTER + i][CENTER].terrain = .Path
				}
				if doors & 4 != 0 {
					screen.cells[CENTER][CENTER + i].terrain = .Path
				}
				if doors & 8 != 0 {
					screen.cells[i][CENTER].terrain = .Path
				}
			}
			if !is_dead_end(doors) || names_left == 0 {
				continue
			}
			color := Color(g.city_count % len(Color))
			center := &screen.cells[CENTER][CENTER]
			center.item, center.color = .Town, color
			index := random_range(g, 0, names_left - 1)
			build_city(g, &g.cities[g.city_count], names[index], color, doors)
			g.cities[g.city_count].atlas_column = c
			g.cities[g.city_count].atlas_row = r
			names_left -= 1
			names[index] = names[names_left]
			screen.city = i32(g.city_count)
			g.city_count += 1
		}
	}

	for {
		p := &g.player
		p.atlas_column, p.atlas_row, p.column, p.row = random_land(g)
		if player_land(g).terrain != .Water {
			break
		}
	}
	for spawned := 0; spawned < BUSH_COUNT; {
		c, r, x, y := random_land(g)
		at := &g.atlas[c][r].cells[x][y]
		if at.terrain == .Tree && at.item == .None {
			at.terrain = .Bush
			spawned += 1
		}
	}
	for {
		c, r, x, y := random_land(g)
		at := &g.atlas[c][r].cells[x][y]
		if at.terrain == .Tree && at.item == .None {
			at.item = .Tent
			break
		}
	}

	if start == .Food_And_Money || start == .Money {
		g.player.money = START_MONEY
	}
	if start == .Food_And_Money || start == .Food {
		add_food(&g.player, .Crimson, START_FOOD)
	}
	g.player.alive = true
	g.banner = .Welcome
	g.depth = 1
	g.places[0].kind = .Island
}
