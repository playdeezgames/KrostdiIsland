package main

// Simulated players for balance work. They press real keys and know only the screens they have seen.
//   odin build tools/sim -collection:krostdi=src -out:build/sim -o:speed
//   build/sim <policy> <first seed> <lives> [start 0-3, default 3: nothing] [days, default 20] > build/lives.jsonl; python3 tools/sim/summary.py build/lives.jsonl
// A 20-day life takes about 3 seconds. Policies: 0 forager (no towns), 1 shopper, 2 quester, 3 quester told
// where the tent is, 4 shopper told where the tent is, 5 casual (forgets a screen after 12 hours away),
// 6 casual without quests. All but 5 and 6 have perfect memory, which no person has.

import "core:fmt"
import "core:os"
import "core:strconv"
import game "krostdi:game"
N :: 240
cap_days: i32 = 20
g: game.Game
Goal :: enum {None, Berry, Bush, Tent, Town, Deliver, Explore}
b: struct {
	policy: int,
	seen: [16][16]bool,
	looked: [16][16]i32, // game minute the screen was last seen
	tent: [2]int, tent_known: bool,
	town_done: [game.MAX_CITIES]i32, // minute of the last visit, -1 never
	presses, shop_presses, room_presses: int,
	first_berry, first_town, first_sale, tent_found: i32,
	meals, missed, berries, bought, sold: int,
	quest_b, quest_p, beds, tents, shops, towns, taken: int,
	spent, earned, quest_money, max_money: i32,
	bank5, bank10, bank20: i32,
	lost_starve, lost_sleep: i32,
	stuck: bool,
	nights: int,
	minutes_in_trees: i32,
	explored: int,
	hp, stock, cash: [61]i32,
	visited: [16][16]bool,
	visited_count: int,
	meal_screens_late: int,
}
delta := [4][2]int{{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
land :: proc(x, y: int) -> ^game.Land {return &g.atlas[x / 15][y / 15].cells[x % 15][y % 15]}
seen :: proc(x, y: int) -> bool {return b.seen[x / 15][y / 15]}
minutes := [game.Terrain]i32{.Water = 0, .Grass = 2, .Path = 1, .Tree = 5, .Bush = 5}
dist: [N * N]i32
from: [N * N]i8
buckets: [6][dynamic]int
food :: proc() -> int {n := 0; for c, k in g.player.foods {n += int(c * game.food_value(k))}; return n}
size :: proc() -> int {return int(game.meal_size(&g.player))}
// Meals' worth of food in hand.
meals_held :: proc() -> int {return food() / size()}

press :: proc(dx, dy: int) {
	p := &g.player
	s0, d0 := p.starvation, p.sleep_deprivation
	kind := game.top_place(&g).kind
	m0 := p.game
	n0 := food()
	game.press(&g, dx, dy)
	b.presses += 1
	#partial switch kind {
	case .Island: if game.player_land(&g).terrain == .Tree {b.minutes_in_trees += p.game - m0}
		if food() > n0 {b.berries += 1; if b.first_berry < 0 {b.first_berry = p.game}}
	case .Shop, .Shop_Buy, .Shop_Buy_Count, .Shop_Sell, .Shop_Sell_Count: b.shop_presses += 1
	case .Town: 
	case: b.room_presses += 1
	}
	if p.starvation > s0 {b.lost_starve += 1; b.missed += 1}
	if p.sleep_deprivation > d0 {b.lost_sleep += 1}
	b.max_money = max(b.max_money, p.money)
	day := p.game / 1440
	if day <= 60 {b.hp[day] = game.health(p); b.stock[day] = i32(food()); b.cash[day] = p.money}
	if day <= 5 {b.bank5 = p.money}
	if day <= 10 {b.bank10 = p.money}
	if day <= 20 {b.bank20 = p.money}
	if game.top_place(&g).kind == .Island {look()}
}
look :: proc() {
	p := &g.player
	a, r := p.atlas_column, p.atlas_row
	if !b.seen[a][r] {
		b.seen[a][r] = true; b.explored += 1
		for x in 0 ..< 15 {for y in 0 ..< 15 {
			if g.atlas[a][r].cells[x][y].item == .Tent && !b.tent_known {b.tent = {a * 15 + x, r * 15 + y}; b.tent_known = true; if b.tent_found < 0 {b.tent_found = p.game}}
		}}
	}
	b.looked[a][r] = p.game
	if !b.visited[a][r] {b.visited[a][r] = true; b.visited_count += 1}
	if b.policy >= 5 { // the casual player forgets places after twelve hours away
		for &col, i in b.seen {for &sn, j in col {
			if sn && p.game - b.looked[i][j] > 720 {
				sn = false
				if c := g.atlas[i][j].city; c >= 0 {b.town_done[c] = -1}
				if b.tent_known && b.tent.x / 15 == i && b.tent.y / 15 == j {b.tent_known = false}
			}
		}}
	}
}
// Cheapest walk in minutes over seen land; the first step into an unseen screen is allowed as a goal only.
search :: proc(goal: proc(x, y: int) -> bool, limit: i32 = max(i32)) -> (tx, ty: int, cost: i32, ok: bool) {
	for &d in dist {d = max(i32)}
	for &k in buckets {clear(&k)}
	p := &g.player
	sx, sy := p.atlas_column * 15 + p.column, p.atlas_row * 15 + p.row
	dist[sy * N + sx] = 0; from[sy * N + sx] = -1
	append(&buckets[0], sy * N + sx)
	empty := 0
	for t: i32 = 0; empty < 6; t += 1 {
		k := &buckets[t % 6]
		if len(k) == 0 {empty += 1; continue}
		empty = 0
		for i := 0; i < len(k); i += 1 {
			q := k[i]
			if dist[q] != t {continue}
			x, y := q % N, q / N
			if (x != sx || y != sy) && goal(x, y) {return x, y, t, true}
			if t > limit {return}
			if !seen(x, y) {continue}
			for d, j in delta {
				nx, ny := x + d.x, y + d.y
				if nx < 0 || ny < 0 || nx >= N || ny >= N {continue}
				at := land(nx, ny)
				// the edge of the next screen cannot be seen; bots step and find out (water costs them a press)
				if at.terrain == .Water {continue}
				if at.item == .Town && !goal(nx, ny) && seen(nx, ny) {continue}
				if at.item == .Tent && !goal(nx, ny) {continue}
				m := minutes[at.terrain] if seen(nx, ny) else 1
				nq := ny * N + nx
				if t + m < dist[nq] {dist[nq] = t + m; from[nq] = i8(j); append(&buckets[(t + m) % 6], nq)}
			}
		}
		clear(k)
	}
	return
}
walk_to :: proc(tx, ty: int, all := true) {
	path := make([dynamic]int, context.temp_allocator)
	x, y := tx, ty
	for from[y * N + x] >= 0 {j := int(from[y * N + x]); append(&path, j); x -= delta[j].x; y -= delta[j].y}
	for i := len(path) - 1; i >= 0; i -= 1 {
		if game.top_place(&g).kind != .Island || !g.player.alive {return}
		a, r := g.player.atlas_column, g.player.atlas_row
		press(delta[path[i]].x, delta[path[i]].y)
		if !all {return}
		if a != g.player.atlas_column || r != g.player.atlas_row {return} // look again on every new screen
	}
}
line :: proc(dx, dy, n: int) {k := game.top_place(&g).kind; for _ in 0 ..< n {if game.top_place(&g).kind != k || !g.player.alive {return}; press(dx, dy)}}

eat :: proc() {
	p := &g.player
	if game.top_place(&g).fed == 0 {b.meals += 1}
	// the plainest single berry that finishes the meal, or else the most filling one
	best := -1
	need := game.meal_size(p) - game.top_place(&g).fed
	for c, k in p.foods {if c > 0 && game.food_value(k) >= need {best = int(k); break}}
	if best < 0 {for c, k in p.foods {if c > 0 {best = int(k)}}}
	at := game.top_place(&g)
	if best < 0 {
		if at.row < 13 {
			if at.column % 2 == 0 {line(1, 0, 1)}
			line(0, 1, 13 - at.row)
		}
		line(-1, 0, at.column + 1)
		return
	}
	for c in 0 ..< 15 {for r in 0 ..< 15 {
		if k, ok := game.meal_at(p, c, r); ok && int(k) == best {
			if at.column == c && at.row == r { // off and on again
				press(-1, 0); press(1, 0)
				return
			}
			if at.column % 2 == 0 {press(-1, 0)} // columns 1, 3 ... hold no berries
			line(0, -1, at.row - 1)
			line(-1 if at.column > c - 1 else 1, 0, abs(at.column - (c - 1)))
			line(0, 1, r - 1)
			line(1, 0, 1)
			return
		}
	}}
}
town_from: [15][15]i8
town_walk :: proc(tc, tr: int) -> bool {
	city := game.player_city(&g)
	q := make([dynamic][2]int, context.temp_allocator)
	for &c in town_from {for &v in c {v = -1}}
	append(&q, [2]int{city.column, city.row}); town_from[city.column][city.row] = 9
	for i := 0; i < len(q); i += 1 {
		if q[i] == {tc, tr} {break}
		for d, j in delta {
			n := q[i] + d
			if n.x < 0 || n.y < 0 || n.x > 14 || n.y > 14 || town_from[n.x][n.y] >= 0 {continue}
			at := city.cells[n.x][n.y]
			if at.brick || at.item == .Sign || at.item == .House && n != {tc, tr} {continue}
			town_from[n.x][n.y] = i8(j); append(&q, n)
		}
	}
	if town_from[tc][tr] < 0 {return false}
	path := make([dynamic]int, context.temp_allocator)
	at := [2]int{tc, tr}
	for town_from[at.x][at.y] != 9 {j := int(town_from[at.x][at.y]); append(&path, j); at -= delta[j]}
	#reverse for j in path {press(delta[j].x, delta[j].y)}
	return true
}
enter_shop :: proc() -> bool {
	if game.top_place(&g).kind == .Shop {return true}
	city := game.player_city(&g)
	town_walk(city.shop_column, city.shop_row)
	if game.top_place(&g).kind != .Shop {return false}
	b.shops += 1
	return true
}
leave_shop :: proc() {if game.top_place(&g).kind == .Shop {line(0, 1, 1); line(1, 0, 7)}}
trade :: proc(sell: bool, kind: game.Color, count: int) -> bool {
	if !enter_shop() {return false}
	if sell && !game.shop_can_sell(&g) || !sell && !game.shop_can_buy(&g) {return false}
	line(1 if sell else -1, 0, 7 if sell else 9)
	place := game.top_place(&g)
	spot := -1
	for i in 0 ..< 36 {if k, ok := game.shop_spot(&g, place, i); ok && k == kind {spot = i}}
	if spot < 0 {line(-1, 0, 8); return false}
	c, r := game.spot_position(place.kind, spot)
	if r > 3 { // down an empty column
		line(-1 if c - 1 < place.column else 1, 0, abs(c - 1 - place.column)); line(0, 1, r - 2); line(1, 0, 1)
	} else {line(-1 if c < place.column else 1, 0, abs(c - place.column)); line(0, 1, 1)}
	place = game.top_place(&g)
	n := min(count, 6, game.shop_count(&g, place))
	for j in 0 ..< n {if j > 0 {line(-1, 0, 2)}; press(0, 1)}
	m := g.player.money
	line(1, 0, 3 + 2 * (n - 1))
	if sell {b.earned += g.player.money - m; b.sold += n; if b.first_sale < 0 {b.first_sale = g.player.game}} else {b.spent += m - g.player.money; b.bought += n}
	return true
}
buy_bed :: proc() -> bool {
	if g.player.money < game.BED_PRICE || !enter_shop() {return false}
	line(0, 1, 1); line(-1, 0, 9)
	b.nights += 1
	return true
}
leave_town :: proc() {
	city := game.player_city(&g)
	d: [2]int
	c, r := 7, 7
	switch city.gate {case 1: r = 0; d = {0, -1}; case 2: c = 14; d = {1, 0}; case 4: r = 14; d = {0, 1}; case 8: c = 0; d = {-1, 0}}
	town_walk(c, r); press(d.x, d.y)
}
house_visit :: proc(h: int) {
	city := game.player_city(&g)
	p := &g.player
	m := p.money
	if !town_walk(city.houses[h].column, city.houses[h].row) {return}
	if game.top_place(&g).kind == .Quest {
		door := game.quest_door(&g, game.top_place(&g))
		if door == .None {line(-1, 0, 8); return}
		if door == .Take {b.taken += 1}
		line(1, 0, 8)
		if door == .Give {b.quest_b += 1}
	} else if game.top_place(&g).kind == .Thanks {b.quest_p += 1}
	if game.top_place(&g).kind == .Thanks {
		b.quest_money += p.money - m
		// a bed is worth it when more than half a day awake, or already short of sleep, and there is food for it
		if (p.awake > 720 || p.sleep_deprivation > 0) && meals_held() >= 2 {b.beds += 1; line(1, 0, 8)} else {line(-1, 0, 8)}
	}
}
visit_town :: proc() {
	p := &g.player
	ci := int(game.player_screen(&g).city)
	city := game.player_city(&g)
	b.towns += 1
	if b.first_town < 0 {b.first_town = p.game}
	b.town_done[ci] = p.game
	if b.policy >= 2 && b.policy != 4 && b.policy != 6 {
		if p.parcel.carried {
			q := game.quest_of(&g, p.parcel.city, p.parcel.house)
			if q.city == ci {house_visit(q.house)}
		}
		for h in 0 ..< city.house_count {
			if !game.has_errand(&g, ci, h) {continue}
			q := game.quest_of(&g, ci, h)
			can := q.kind == .Parcel && !p.parcel.carried || q.kind == .Berries && p.foods[q.berry] >= q.count
			// a player has to go in and read it
			if can || b.town_done[ci] == p.game || true {house_visit(h)}
			if !p.alive {return}
		}
	}
	// a bed when one is due and there is food for afterwards
	for n := 0; n < 3 && (p.awake > 900 || p.sleep_deprivation > 0) && (meals_held() >= 1 || p.money >= game.BED_PRICE + 6 * i32(size())); n += 1 {if !buy_bed() {break}}
	if p.awake > 900 && p.money < game.BED_PRICE {
		for n := 0; n < 4 && p.money < game.BED_PRICE && meals_held() > 3; n += 1 {
			kind := game.Color.Silver
			found := false
			for k in game.Color {if p.foods[k] > 0 && game.sell_price(city, k, 1) > 1 {kind = k; found = true}}
			if !found || !trade(true, kind, 2) {break}
		}
		if p.money >= game.BED_PRICE {buy_bed()}
	}
	// keep five days' food; sell better berries the shop pays well for
	for n := 0; n < 12 && meals_held() > 15; n += 1 {
		kind := game.Color.Silver
		found := false
		for k in game.Color {if p.foods[k] > 0 && game.sell_price(city, k, 1) > 0 {kind = k; found = true}}
		if !found || !trade(true, kind, min(int(p.foods[kind]), (food() - 15 * size()) / int(game.food_value(kind)) + 1)) {break}
	}
	// stock up to four days' food with whatever feeds most for the money, keeping enough for a bed
	for n := 0; n < 20 && meals_held() < 12; n += 1 {
		best := game.Color.Crimson
		for k in game.Color {if game.buy_price(city, k, 1) * game.food_value(best) < game.buy_price(city, best, 1) * game.food_value(k) {best = k}}
		keep: i32 = game.BED_PRICE if meals_held() >= 2 else 0
		price := game.buy_price(city, best, 1)
		if p.money - keep < price {break}
		if !trade(false, best, min(6, int((p.money - keep) / price), (12 * size() - food()) / int(game.food_value(best)) + 1)) {break}
	}
	leave_shop()
	if game.top_place(&g).kind == .Town {leave_town()}
}
berry_goal :: proc(x, y: int) -> bool {p := &g.player; return x / 15 == p.atlas_column && y / 15 == p.atlas_row && land(x, y).item == .Berries}
tent_goal :: proc(x, y: int) -> bool {return x == b.tent.x && y == b.tent.y}
bush_goal :: proc(x, y: int) -> bool { // a bush on a screen not looked at for a day
	return seen(x, y) && land(x, y).terrain == .Bush && g.player.game - b.looked[x / 15][y / 15] > 1500
}
new_town_goal :: proc(x, y: int) -> bool {return seen(x, y) && land(x, y).item == .Town && b.town_done[g.atlas[x / 15][y / 15].city] < 0}
any_town_goal :: proc(x, y: int) -> bool {return seen(x, y) && land(x, y).item == .Town && g.player.game - b.town_done[g.atlas[x / 15][y / 15].city] > 60}
deliver_goal :: proc(x, y: int) -> bool {
	q := game.quest_of(&g, g.player.parcel.city, g.player.parcel.house)
	c := &g.cities[q.city]
	return x / 15 == c.atlas_column && y / 15 == c.atlas_row && (land(x, y).item == .Town || !seen(x, y))
}
unseen_goal :: proc(x, y: int) -> bool {return !seen(x, y)}
act :: proc() {
	p := &g.player
	if game.top_place(&g).kind == .Eating {eat(); return}
	if game.top_place(&g).kind == .Camp {b.tents += 1; line(-1, 0, 5); line(0, 1, 8); return}
	if game.top_place(&g).kind == .Town {visit_town(); return}
	if x, y, _, ok := search(berry_goal, 120); ok {walk_to(x, y); return}
	if b.tent_known {
		x, y, cost, ok := search(tent_goal)
		if ok && (p.awake + cost > 1300 && p.awake + cost < 1440 + 200 || p.sleep_deprivation > 0 && meals_held() >= 2) && meals_held() >= 1 {walk_to(x, y); return}
		if !ok && (b.policy == 3 || b.policy == 4) && p.awake > 900 { // told where it is, but the way there is not seen yet: head for it
			if x2, y2, ok2 := toward(b.tent.x, b.tent.y); ok2 {walk_to(x2, y2); return}
		}
	}
	towns := b.policy > 0
	if towns && p.money >= game.BED_PRICE && meals_held() >= 1 && (p.awake > 1200 || p.sleep_deprivation > 0) {
		if x, y, _, ok := search(any_town_goal, 500); ok {walk_to(x, y); return}
	}
	if towns && p.money >= 8 && meals_held() < 4 {if x, y, _, ok := search(any_town_goal, 500); ok {walk_to(x, y); return}}
	if meals_held() < 6 {if x, y, _, ok := search(bush_goal, 240); ok {walk_to(x, y); return}}
	if p.parcel.carried {
		if x, y, _, ok := search(deliver_goal); ok {walk_to(x, y); return}
		q := game.quest_of(&g, p.parcel.city, p.parcel.house)
		c := &g.cities[q.city]
		if x, y, ok := toward(c.atlas_column * 15 + 7, c.atlas_row * 15 + 7); ok {walk_to(x, y); return}
	}
	if towns {if x, y, _, ok := search(new_town_goal, 40); ok {walk_to(x, y); return}}
	if x, y, _, ok := search(unseen_goal); ok {walk_to(x, y); return}
	if x, y, _, ok := search(bush_goal); ok {walk_to(x, y); return}
	if towns {if x, y, _, ok := search(any_town_goal); ok {walk_to(x, y); return}}
	// nothing to do: wait by walking
	press(1, 0); press(-1, 0)
	if p.game == last_game {idle += 1; if idle > 50 {b.stuck = true}} else {idle = 0}
	last_game = p.game
}
last_game: i32
idle: int
// The unseen edge that brings us nearest to a place, counting the walk.
toward :: proc(tx, ty: int) -> (x, y: int, ok: bool) {
	search(proc(x, y: int) -> bool {return false})
	best := max(i32)
	for i in 0 ..< N * N {
		if dist[i] == max(i32) || dist[i] == 0 {continue}
		cx, cy := i % N, i / N
		if seen(cx, cy) {continue}
		v := dist[i] + i32(abs(cx - tx) + abs(cy - ty)) * 2
		if v < best {best = v; x, y, ok = cx, cy, true}
	}
	return
}
main :: proc() {
	policy, _ := strconv.parse_int(os.args[1])
	first, _ := strconv.parse_int(os.args[2])
	count, _ := strconv.parse_int(os.args[3])
	start := game.Start.Nothing
	if len(os.args) > 4 {v, _ := strconv.parse_int(os.args[4]); start = game.Start(v)}
	if len(os.args) > 5 {v, _ := strconv.parse_int(os.args[5]); cap_days = i32(v)}
	for seed in first ..< first + count {
		game.init_game(&g, u32(seed), start)
		b = {}
		b.policy = policy
		for &t in b.town_done {t = -1}
		b.first_berry, b.first_town, b.first_sale, b.tent_found = -1, -1, -1, -1
		if (policy == 3 || policy == 4) {
			for a in 0 ..< 16 {for r in 0 ..< 16 {for x in 0 ..< 15 {for y in 0 ..< 15 {if g.atlas[a][r].cells[x][y].item == .Tent {b.tent = {a * 15 + x, r * 15 + y}; b.tent_known = true; b.tent_found = 0}}}}}
		}
		look()
		p := &g.player
		for p.alive && p.game < cap_days * 1440 && !b.stuck && b.presses < 400000 {act(); free_all(context.temp_allocator)}
		fmt.printf(`{{"pol":%d,"seed":%d,"alive":%v,"game":%d,"starve":%d,"sleep":%d,"first_berry":%d,"first_town":%d,"first_sale":%d,"tent":%d,"meals":%d,"missed":%d,"berries":%d,"bought":%d,"sold":%d,"qb":%d,"qp":%d,"taken":%d,"beds":%d,"tents":%d,"shops":%d,"towns":%d,"spent":%d,"earned":%d,"qmoney":%d,"money":%d,"presses":%d,"shop_presses":%d,"room_presses":%d,"tree":%d,"screens":%d,"lost_starve":%d,"lost_sleep":%d,"stuck":%v,"nights":%d,"start":%d,`, policy, seed, p.alive, p.game, p.starvation, p.sleep_deprivation, b.first_berry, b.first_town, b.first_sale, b.tent_found, b.meals, b.missed, b.berries, b.bought, b.sold, b.quest_b, b.quest_p, b.taken, b.beds, b.tents, b.shops, b.towns, b.spent, b.earned, b.quest_money, p.money, b.presses, b.shop_presses, b.room_presses, b.minutes_in_trees, b.visited_count, b.lost_starve, b.lost_sleep, b.stuck, b.nights, int(start))
		last := min(p.game / 1440, 60)
		for name, w in ([3]string{"hp", "stock", "cash"}) {
			fmt.printf(`"%s":[`, name)
			for d in 0 ..= last {v := [3]i32{b.hp[d], b.stock[d], b.cash[d]}; fmt.printf("%s%d", "," if d > 0 else "", v[w])}
			fmt.print("]", "}\n" if w == 2 else ",", sep = "")
		}
	}
}
