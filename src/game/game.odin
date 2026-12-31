package game

// The rules: the original's controllers, and the changes the author agreed in DECISIONS.md. No browser code
// here, so `odin test` runs natively. Odd-looking corners are deliberate; see QUIRKS.md before changing any.

MEAL_MINUTES :: 8 * 60
DAY_MINUTES :: 24 * 60
MAX_HEALTH :: 10
MAX_PLACES :: 4
MEAL_GROWTH_DAYS :: 7 // a meal takes one more unit of food each time this many days have gone by
BED_PRICE :: 10
MESSAGE_TIME :: 3000 // milliseconds a town's name or a warning stays up

Start :: enum u8 {
	Food_And_Money,
	Money,
	Food,
	Nothing,
}
START_MONEY :: 8
START_FOOD :: 3 // crimson berries

@(rodata)
PRICES := [Color]i32{.Crimson = 1, .Copper = 2, .Gold = 3, .Jade = 5, .Turquoise = 8, .Azure = 13, .Amethyst = 21, .Silver = 34}
STARTING_STOCK :: [Color]i32{.Crimson = 100, .Copper = 50, .Gold = 25, .Jade = 12, .Turquoise = 6, .Azure = 3, .Amethyst = 2, .Silver = 1}

Player :: struct {
	alive: bool,
	atlas_column, atlas_row, column, row: int,
	money: i32,
	awake, hunger, game: i32, // minutes
	starvation, sleep_deprivation: i32,
	foods: [Color]i32,
	food_order: [len(Color)]Color, // kinds in the order first owned; the eating screen lists them so
	food_kinds: int,
	parcel: Parcel,
}

Banner :: enum u8 { // writing over the island map
	None,
	Welcome, // gone at the next key
	Town_Name, // gone after MESSAGE_TIME, or on leaving the screen
}

Warning :: enum u8 { // why health was just lost; not saved
	None,
	Hungry,
	No_Sleep,
}

Place_Kind :: enum u8 {
	Island,
	Town,
	Camp,
	Eating,
	Shop,
	Shop_Buy,
	Shop_Sell,
	Shop_Buy_Count,
	Shop_Sell_Count,
	Quest,
	Thanks, // after an errand, with the offer of a bed
}

// What the arrow keys act on. Places stack: a town over the island, a shop over the town, a meal over anything.
Place :: struct {
	kind: Place_Kind,
	column, row: int, // Island keeps its position in Player, Town in City
	berry: Color, // the two count rooms
	picked: u64, // the two count rooms: which of the 36 spots are boxed
	pay: i32, // Thanks: what was just earned
	fed: i32, // Eating: food eaten at this meal so far
}

Game :: struct {
	seed, rng: u32,
	atlas: [ATLAS_SIZE][ATLAS_SIZE]Screen,
	cities: [MAX_CITIES]City,
	city_count: int,
	walks: [MAX_CITIES][MAX_CITIES]u16, // see walk_between
	walks_known: [MAX_CITIES]bool,
	start: Start,
	player: Player,
	banner: Banner,
	banner_left: i32, // milliseconds
	warning: Warning,
	warning_left: i32, // milliseconds
	places: [MAX_PLACES]Place,
	depth: int,
}

player_screen :: proc(g: ^Game) -> ^Screen {
	return &g.atlas[g.player.atlas_column][g.player.atlas_row]
}

player_land :: proc(g: ^Game) -> ^Land {
	return &player_screen(g).cells[g.player.column][g.player.row]
}

player_city :: proc(g: ^Game) -> ^City {
	index := player_screen(g).city
	return &g.cities[index] if index >= 0 else nil
}

top_place :: proc(g: ^Game) -> ^Place {
	return &g.places[g.depth - 1]
}

push_place :: proc(g: ^Game, place: Place) {
	if g.depth < MAX_PLACES {
		g.places[g.depth] = place
		g.depth += 1
	}
}

pop_place :: proc(g: ^Game) {
	if g.depth > 1 {
		g.depth -= 1
	}
}

health :: proc(p: ^Player) -> i32 {
	return MAX_HEALTH - p.starvation - p.sleep_deprivation
}

pass_time :: proc(p: ^Player, minutes: i32) {
	p.awake += minutes
	if p.awake >= DAY_MINUTES {
		p.awake -= DAY_MINUTES
		p.sleep_deprivation += 1
	}
	p.hunger += minutes
	p.game += minutes
}

sleep :: proc(p: ^Player) {
	p.hunger += p.awake / 3
	p.awake = 0
	if p.sleep_deprivation > 0 {
		p.hunger += MEAL_MINUTES
		p.sleep_deprivation -= 1
	}
}

// How filling a berry is: crimson 1, up to silver 8.
food_value :: proc(berry: Color) -> i32 {
	return i32(berry) + 1
}

// The food one meal takes now.
meal_size :: proc(p: ^Player) -> i32 {
	return 1 + p.game / (MEAL_GROWTH_DAYS * DAY_MINUTES)
}

days_survived :: proc(p: ^Player) -> i32 {
	return p.game / DAY_MINUTES
}

// Real time going by, in milliseconds. True if something on screen went away.
tick :: proc(g: ^Game, passed: i32) -> (changed: bool) {
	if g.warning != .None {
		g.warning_left -= passed
		if g.warning_left <= 0 {
			g.warning = .None
			changed = true
		}
	}
	if g.banner == .Town_Name {
		g.banner_left -= passed
		if g.banner_left <= 0 {
			g.banner = .None
			changed = true
		}
	}
	return
}

add_food :: proc(p: ^Player, berry: Color, count: i32) {
	known := false
	for kind in p.food_order[:p.food_kinds] {
		known |= kind == berry
	}
	if !known {
		p.food_order[p.food_kinds] = berry
		p.food_kinds += 1
	}
	p.foods[berry] += count
}

Standing :: struct {
	depth: int,
	kind: Place_Kind,
	atlas_column, atlas_row, column, row: int,
}

standing :: proc(g: ^Game) -> Standing {
	p, place := &g.player, top_place(g)
	column, row := place.column, place.row
	#partial switch place.kind {
	case .Island:
		column, row = p.column, p.row
	case .Town:
		city := player_city(g)
		column, row = city.column, city.row
	}
	return {g.depth, place.kind, p.atlas_column, p.atlas_row, column, row}
}

total_food :: proc(p: ^Player) -> (total: i32) {
	for count in p.foods {
		total += count
	}
	return
}

// One arrow key, for a player who may be holding it. False when holding should stop: after a bump, a berry
// picked in a shop or eaten, a night in a bed, a new place, or death. So a held key cannot walk through a
// screen that has just opened.
press_held :: proc(g: ^Game, dx, dy: int) -> bool {
	before, money, food := standing(g), g.player.money, total_food(&g.player)
	press(g, dx, dy)
	after := standing(g)
	return(
		g.player.alive &&
		after != before &&
		after.depth == before.depth &&
		after.kind == before.kind &&
		g.player.money == money &&
		total_food(&g.player) >= food \
	)
}

// One arrow key.
press :: proc(g: ^Game, dx, dy: int) {
	if !g.player.alive {
		return
	}
	starvation, sleep_deprivation := g.player.starvation, g.player.sleep_deprivation
	place := top_place(g)
	switch place.kind {
	case .Island:
		walk_island(g, dx, dy)
	case .Town:
		walk_town(g, dx, dy)
	case .Camp:
		walk_camp(g, place, dx, dy)
	case .Eating:
		walk_eating(g, place, dx, dy)
	case .Shop, .Shop_Buy, .Shop_Sell, .Shop_Buy_Count, .Shop_Sell_Count:
		walk_shop(g, place, dx, dy)
	case .Quest, .Thanks:
		walk_quest(g, place, dx, dy)
	}
	if g.player.starvation > starvation {
		g.warning, g.warning_left = .Hungry, MESSAGE_TIME
	} else if g.player.sleep_deprivation > sleep_deprivation {
		g.warning, g.warning_left = .No_Sleep, MESSAGE_TIME
	}
	if health(&g.player) < 0 {
		g.player.alive = false
	}
}

walk_island :: proc(g: ^Game, dx, dy: int) {
	p := &g.player
	if g.banner == .Welcome {
		g.banner = .None
	}
	ac, ar, c, r := p.atlas_column, p.atlas_row, p.column + dx, p.row + dy
	if c < 0 {
		c += MAP_SIZE
		ac -= 1
	} else if c >= MAP_SIZE {
		c -= MAP_SIZE
		ac += 1
	}
	if r < 0 {
		r += MAP_SIZE
		ar -= 1
	} else if r >= MAP_SIZE {
		r -= MAP_SIZE
		ar += 1
	}
	if ac >= 0 && ac < ATLAS_SIZE && ar >= 0 && ar < ATLAS_SIZE {
		at := &g.atlas[ac][ar].cells[c][r]
		if at.terrain != .Water {
			switch at.terrain {
			case .Water:
			case .Path:
				pass_time(p, 1)
			case .Grass:
				pass_time(p, 2)
			case .Tree:
				pass_time(p, 5)
			case .Bush:
				at.respawn = p.game + RESPAWN_MINUTES
				pass_time(p, 5)
			}
			switch at.item {
			case .None:
			case .Tent:
				sleep(p)
				push_place(g, {kind = .Camp, column = CENTER, row = CENTER})
			case .Town:
				push_place(g, {kind = .Town})
			case .Berries:
				add_food(p, at.color, 1)
				at.item = .None
			}
			changed := ac != p.atlas_column || ar != p.atlas_row
			p.atlas_column, p.atlas_row, p.column, p.row = ac, ar, c, r
			if changed {
				g.banner = .None
				if g.atlas[ac][ar].city >= 0 {
					g.banner, g.banner_left = .Town_Name, MESSAGE_TIME
				}
			}
		}
	}
	grow_berries(g)
	if p.hunger >= MEAL_MINUTES {
		push_place(g, {kind = .Eating, column = MAP_SIZE - 2, row = 1})
	}
}

// Bushes on the screen in view roll for a berry when their wait is over; about half the time, nothing.
grow_berries :: proc(g: ^Game) {
	screen := player_screen(g)
	for c in 0 ..< MAP_SIZE {
		for r in 0 ..< MAP_SIZE {
			at := &screen.cells[c][r]
			if at.terrain != .Bush || at.item != .None || g.player.game < at.respawn {
				continue
			}
			roll := random_range(g, 0, 510)
			weight := 256 // nothing, then crimson 128, copper 64, down to silver 1
			for i := -1; i < len(Color); i += 1 {
				if roll < weight {
					if i >= 0 {
						at.item, at.color = .Berries, Color(i)
					}
					break
				}
				roll -= weight
				weight /= 2
			}
			at.respawn = g.player.game + RESPAWN_MINUTES
		}
	}
}

inside :: proc(c, r: int) -> bool {
	return c >= 0 && r >= 0 && c < MAP_SIZE && r < MAP_SIZE
}

walk_town :: proc(g: ^Game, dx, dy: int) {
	city := player_city(g)
	c, r := city.column + dx, city.row + dy
	if !inside(c, r) {
		pop_place(g)
		return
	}
	at := &city.cells[c][r]
	if at.brick || at.item == .Sign {
		return
	}
	pass_time(&g.player, 1 if at.path else 2)
	city.column, city.row = c, r
	if at.item == .House {
		if c == city.shop_column && r == city.shop_row {
			push_place(g, SHOP_ENTRANCE)
		} else {
			enter_house(g)
		}
	}
}

camp_wall :: proc(c, r: int) -> bool {
	return is_border(c, r) && !(c == 2 && r == MAP_SIZE - 1)
}

is_border :: proc(c, r: int) -> bool {
	return c == 0 || r == 0 || c == MAP_SIZE - 1 || r == MAP_SIZE - 1
}

walk_camp :: proc(g: ^Game, place: ^Place, dx, dy: int) {
	c, r := place.column + dx, place.row + dy
	if !inside(c, r) {
		pop_place(g)
	} else if !camp_wall(c, r) {
		place.column, place.row = c, r
	}
}

// The berry kind lying at a cell of the eating screen.
meal_at :: proc(p: ^Player, column, row: int) -> (berry: Color, ok: bool) {
	index := 0
	for kind in p.food_order[:p.food_kinds] {
		if p.foods[kind] <= 0 {
			continue
		}
		if column == index / 6 * 2 + 2 && row == index % 6 * 2 + 2 {
			return kind, true
		}
		index += 1
	}
	return
}

// Each berry eaten counts for its food value, and what is over the meal's size is wasted. Leaving a meal
// half eaten puts off the next one by just as much as was eaten; eating nothing costs health.
walk_eating :: proc(g: ^Game, place: ^Place, dx, dy: int) {
	p := &g.player
	c, r := place.column + dx, place.row + dy
	size := meal_size(p)
	if !inside(c, r) {
		if place.fed > 0 {
			p.hunger -= MEAL_MINUTES * place.fed / size
		} else {
			p.hunger -= MEAL_MINUTES
			p.starvation += 1
		}
		pop_place(g)
		return
	}
	if is_border(c, r) && !(c == 0 && r == MAP_SIZE - 2) {
		return
	}
	place.column, place.row = c, r
	if berry, ok := meal_at(p, c, r); ok {
		p.foods[berry] -= 1
		p.starvation = max(0, p.starvation - i32(berry)) // crimson heals 0, silver 7
		place.fed += food_value(berry)
		if place.fed >= size {
			p.hunger -= MEAL_MINUTES
			pop_place(g)
		}
	}
}

// ---- Shops ----
//
// The first room has a price board, and its four doors are on the top two rows: Buy and Sell, then Bed and
// Leave. The other rooms have both doors on the second row, just above the goods.

SHOP_ENTRANCE :: Place{kind = .Shop, column = 8, row = 1}
SPOT_COLUMNS :: 6
MAX_SPOTS :: 36

// The two count rooms fill from the right, where the player comes in beside the Buy or Sell door.
spot_position :: proc(kind: Place_Kind, index: int) -> (column, row: int) {
	column = index % SPOT_COLUMNS * 2 + 2
	if is_count_room(kind) {
		column = MAP_SIZE - 1 - column
	}
	return column, index / SPOT_COLUMNS * 2 + 3
}

spot_at :: proc(kind: Place_Kind, column, row: int) -> int {
	column := MAP_SIZE - 1 - column if is_count_room(kind) else column
	if column < 2 || row < 3 || column > 12 || row > 13 || column % 2 != 0 || row % 2 != 1 {
		return -1
	}
	return (row - 3) / 2 * SPOT_COLUMNS + column / 2 - 1
}

is_count_room :: proc(kind: Place_Kind) -> bool {
	return kind == .Shop_Buy_Count || kind == .Shop_Sell_Count
}

// Each berry is priced in turn, so a batch costs the same as buying one at a time.
buy_price :: proc(city: ^City, berry: Color, count: i32) -> (total: i32) {
	supply := city.supply[berry]
	for i in 1 ..= count {
		total += (PRICES[berry] * (city.demand[berry] + i) + supply - 1) / supply
	}
	return
}

// Half the going rate, rounded down for each berry: crimson and copper fetch nothing at a new shop.
sell_price :: proc(city: ^City, berry: Color, count: i32) -> (total: i32) {
	for i in 1 ..= count {
		total += PRICES[berry] * city.demand[berry] / (2 * (city.supply[berry] + i))
	}
	return
}

can_buy :: proc(g: ^Game, city: ^City, berry: Color) -> bool {
	return g.player.money >= buy_price(city, berry, 1)
}

// The goods on the floor of the current shop room.
shop_spot :: proc(g: ^Game, place: ^Place, index: int) -> (berry: Color, ok: bool) {
	if index < 0 {
		return
	}
	city := player_city(g)
	#partial switch place.kind {
	case .Shop_Buy, .Shop_Sell:
		position := 0
		for kind in Color {
			offered := can_buy(g, city, kind) if place.kind == .Shop_Buy else g.player.foods[kind] > 0
			if !offered {
				continue
			}
			if position == index {
				return kind, true
			}
			position += 1
		}
	case .Shop_Buy_Count, .Shop_Sell_Count:
		return place.berry, index < shop_count(g, place)
	}
	return
}

shop_count :: proc(g: ^Game, place: ^Place) -> int {
	if place.kind == .Shop_Sell_Count {
		return int(min(g.player.foods[place.berry], MAX_SPOTS))
	}
	city := player_city(g)
	count: i32 = 1
	for count < MAX_SPOTS && g.player.money >= buy_price(city, place.berry, count + 1) {
		count += 1
	}
	return int(count)
}

shop_can_buy :: proc(g: ^Game) -> bool {
	city := player_city(g)
	for berry in Color {
		if can_buy(g, city, berry) {
			return true
		}
	}
	return false
}

shop_can_sell :: proc(g: ^Game) -> bool {
	for count in g.player.foods {
		if count > 0 {
			return true
		}
	}
	return false
}

shop_door :: proc(g: ^Game, place: ^Place, c, r: int) -> bool {
	LAST :: MAP_SIZE - 1
	if place.kind == .Shop {
		switch {
		case c == 0 && r == 1:
			return shop_can_buy(g)
		case c == LAST && r == 1:
			return shop_can_sell(g)
		case c == 0 && r == 2:
			return g.player.money >= BED_PRICE
		}
		return c == LAST && r == 2
	}
	return r == 2 && (c == 0 || c == LAST && is_count_room(place.kind) && place.picked != 0)
}

walk_shop :: proc(g: ^Game, place: ^Place, dx, dy: int) {
	c, r := place.column + dx, place.row + dy
	if !inside(c, r) {
		if place.kind != .Shop {
			if c >= MAP_SIZE {
				trade(g, place)
			}
			place^ = SHOP_ENTRANCE
		} else if r == 1 {
			place^ = {kind = .Shop_Buy if c < 0 else .Shop_Sell, column = CENTER, row = 2}
		} else if c < 0 {
			g.player.money -= BED_PRICE
			sleep(&g.player)
			place^ = SHOP_ENTRANCE
		} else {
			pop_place(g)
		}
		return
	}
	if is_border(c, r) && !shop_door(g, place, c, r) {
		return
	}
	index := spot_at(place.kind, c, r)
	berry, ok := shop_spot(g, place, index)
	if !ok {
		place.column, place.row = c, r
		return
	}
	#partial switch place.kind {
	case .Shop_Buy:
		place^ = {kind = .Shop_Buy_Count, column = MAP_SIZE - 3, row = 2, berry = berry}
	case .Shop_Sell:
		place^ = {kind = .Shop_Sell_Count, column = MAP_SIZE - 3, row = 2, berry = berry}
	case .Shop_Buy_Count, .Shop_Sell_Count:
		place.picked |= 1 << uint(index)
	}
}

trade :: proc(g: ^Game, place: ^Place) {
	city := player_city(g)
	p := &g.player
	count: i32
	for i in 0 ..< shop_count(g, place) {
		count += i32(place.picked >> uint(i) & 1)
	}
	berry := place.berry
	#partial switch place.kind {
	case .Shop_Buy_Count:
		p.money -= buy_price(city, berry, count)
		city.demand[berry] += count
		add_food(p, berry, count)
	case .Shop_Sell_Count:
		p.money += sell_price(city, berry, count)
		city.supply[berry] += count
		p.foods[berry] -= count
	}
}
