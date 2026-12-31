// Plays the original JavaScript and the built wasm side by side: the same random numbers, the same keys,
// and the play area (not the panel beside it) compared pixel for pixel. It covers what the port still shares
// with the original: the island, walking, towns, bushes, the tent and the first week's one-berry meals. The
// bot stays out of shops and quest houses, and each island ends after a week, when meals begin to grow.
// The tag faithful-2014 is the last version that matched in everything. Needs tools/build.sh first.
// Usage: node tools/parity.mjs [islands] [keys per island] [first seed]
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import zlib from "node:zlib";

const ROOT = path.resolve(import.meta.dirname, "..");
const ORIGINAL = path.join(ROOT, "original");
const [ISLANDS = 40, KEYS = 6000, FIRST = 1] = process.argv.slice(2).map(Number);
const W = 160, H = 120;

// ---- The original, with a stand-in canvas that draws one pixel per art pixel ----

// Reads a PNG as 8 by 8 RGBA (the art is drawn at 4x).
function readPng(file) {
	const data = fs.readFileSync(file);
	let at = 8, head, colors, alpha;
	const parts = [];
	while (at < data.length) {
		const length = data.readUInt32BE(at), type = data.toString("latin1", at + 4, at + 8);
		const body = data.subarray(at + 8, at + 8 + length);
		if (type === "IHDR") head = body;
		if (type === "PLTE") colors = body;
		if (type === "tRNS") alpha = body;
		if (type === "IDAT") parts.push(body);
		at += length + 12;
	}
	const width = head.readUInt32BE(0), height = head.readUInt32BE(4), depth = head[8], kind = head[9];
	if (width !== 32 || height !== 32 || head[12]) throw Error("unexpected PNG: " + file);
	const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[kind], bits = depth * channels;
	const bpp = Math.max(1, bits >> 3), stride = Math.ceil(width * bits / 8);
	const raw = zlib.inflateSync(Buffer.concat(parts)), rows = Buffer.alloc(stride * height);
	for (let y = 0; y < height; y++) {
		const filter = raw[y * (stride + 1)];
		for (let x = 0; x < stride; x++) {
			const a = x >= bpp ? rows[y * stride + x - bpp] : 0, b = y ? rows[(y - 1) * stride + x] : 0;
			const c = x >= bpp && y ? rows[(y - 1) * stride + x - bpp] : 0;
			const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
			const guess = [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][filter];
			rows[y * stride + x] = raw[y * (stride + 1) + 1 + x] + guess;
		}
	}
	const out = new Uint8Array(8 * 8 * 4);
	for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) {
		const row = y * 4 * stride, o = (y * 8 + x) * 4;
		if (kind === 3) {
			const bit = x * 4 * depth;
			const i = (rows[row + (bit >> 3)] >> (8 - depth - (bit & 7))) & ((1 << depth) - 1);
			out.set([colors[i * 3], colors[i * 3 + 1], colors[i * 3 + 2], alpha && i < alpha.length ? alpha[i] : 255], o);
		} else if (depth === 8 && (kind === 6 || kind === 2)) {
			const i = row + x * 4 * channels;
			out.set([rows[i], rows[i + 1], rows[i + 2], kind === 6 ? rows[i + 3] : 255], o);
		} else throw Error(`unhandled PNG type ${kind}/${depth}: ${file}`);
	}
	return new Uint32Array(out.buffer);
}

let state = 0; // mulberry32, as in src/game/world.odin
function random() {
	state = (state + 0x6D2B79F5) >>> 0;
	let t = state;
	t = Math.imul(t ^ (t >>> 15), t | 1);
	t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
	return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

const canvasPixels = new Uint32Array(W * H), pixels = Buffer.from(canvasPixels.buffer);
const canvas = {
	drawImage(image, x, y) {
		x /= 4; y /= 4;
		if (image === images.empty) return;
		for (let i = 0; i < 64; i++) {
			if (image[i] >>> 24) canvasPixels[(y + (i >> 3)) * W + x + (i & 7)] = image[i];
		}
	},
};
const js = vm.createContext({ console });
vm.runInContext("Math", js).random = random;
const page = fs.readFileSync(path.join(ORIGINAL, "index.html"), "utf8");
const scripts = [...page.matchAll(/src="\.\/(scripts\/(?!main)[^"]+)"/g)].map((m) => m[1]);
vm.runInContext(scripts.map((f) => fs.readFileSync(path.join(ORIGINAL, f), "utf8")).join("\n;\n"), js);
const old = vm.runInContext("gameController", js), terrains = vm.runInContext("gameTerrains", js);
const names = vm.runInContext("gameImages", js), images = {};
for (const name in names) images[name] = readPng(path.join(ORIGINAL, names[name]));
// The one bug of the original that the port does not keep: see "Fixed" in QUIRKS.md.
vm.runInContext('gameEffects.silverbox.image = "silverbox"', js);
old.context = canvas;
old.imageManager = { images };

// ---- The port ----

const window = {};
vm.runInNewContext(fs.readFileSync(path.join(ROOT, "build/web/odin.js"), "utf8"),
	{ window, console, WebAssembly, TextDecoder, TextEncoder, performance, navigator: {}, document: {}, Math, Date });
const wasm = await WebAssembly.compile(fs.readFileSync(path.join(ROOT, "build/web/game.wasm")));
const memory = new window.odin.WasmMemoryInterface();
const imports = window.odin.setupDefaultImports(memory, null);
async function boot() {
	const instance = await WebAssembly.instantiate(wasm, imports);
	memory.setExports(instance.exports);
	if (instance.exports.memory) memory.setMemory(instance.exports.memory);
	instance.exports._start();
	return instance.exports;
}
let port = await boot();

// ---- The bot, which reads the original's state ----

const DIRECTIONS = [[37, -1, 0], [38, 0, -1], [39, 1, 0], [40, 0, 1]];
const pick = (list) => list[Math.floor(Math.random() * list.length)];

// The first key of a shortest path to any goal, or null. Breadth first; first[] holds the key each cell was
// reached by leaving the start with.
const first = new Uint8Array(240 * 240), queue = new Int32Array(240 * 240);
function route(size, x, y, open, goal) {
	first.fill(0, 0, size * size);
	first[y * size + x] = 1;
	queue[0] = y * size + x;
	for (let i = 0, count = 1; i < count; i++) {
		const cx = queue[i] % size, cy = Math.floor(queue[i] / size);
		for (const [key, dx, dy] of DIRECTIONS) {
			const nx = cx + dx, ny = cy + dy, id = ny * size + nx;
			if (nx < 0 || ny < 0 || nx >= size || ny >= size || first[id]) continue;
			const via = i ? first[queue[i]] : key;
			if (goal(nx, ny)) return via;
			if (!open(nx, ny)) { first[id] = 1; continue; }
			first[id] = via;
			queue[count++] = id;
		}
	}
	return null;
}

const seen = { meals: 0, "towns entered": 0, camps: 0, "sleep points recovered": 0, deaths: 0 };
const note = (what) => { seen[what] = (seen[what] || 0) + 1; };
let aim = null;

// Whether a key would walk into a house, shop or not.
function entersHouse(key) {
	const city = old.controllers[0].city;
	if (!city) return false;
	const [, dx, dy] = DIRECTIONS.find((d) => d[0] === key);
	const at = city.map.columns[city.playerX + dx]?.rows[city.playerY + dy];
	return at !== undefined && at.item.endsWith("house");
}

function chooseKey() {
	for (;;) {
		const key = nextKey();
		if (!entersHouse(key)) return key;
		old.controllers[0].goal = undefined;
	}
}

function nextKey() {
	if (Math.random() < 0.08) return pick(DIRECTIONS)[0];
	const top = old.controllers[0];
	let key = null;
	if (top === old) {
		const p = old.player, size = 240;
		const cell = (x, y) => old.atlas.columns[Math.floor(x / 15)].rows[Math.floor(y / 15)].columns[x % 15].rows[y % 15];
		if (!aim || Math.random() < 0.004) aim = pick(["berries", "berries", "berries", "bush", "town", "tent"]);
		const wanted = (x, y) => {
			const at = cell(x, y);
			return aim === "bush" ? at.terrain === "bush" && at.item === "none" : at.item.endsWith(aim);
		};
		key = route(size, p.atlasColumn * 15 + p.mapColumn, p.atlasRow * 15 + p.mapRow,
			(x, y) => cell(x, y).terrain !== "water", wanted);
		if (key === null) aim = null;
	} else {
		// Any room: aim at a random thing in it, or at a way out.
		const map = top.city ? top.city.map : top.map;
		const x = top.city ? top.city.playerX : top.playerX, y = top.city ? top.city.playerY : top.playerY;
		if (top.seenRoom !== top.room) {
			top.seenRoom = top.room;
			top.goal = undefined;
		}
		if (top.goal === undefined || Math.random() < 0.05) {
			const goals = [null];
			map.columns.forEach((c, cx) => c.rows.forEach((at, cy) => { if (at.item !== "none") goals.push([cx, cy]); }));
			const doors = [];
			for (let i = 0; i < 15; i++) for (const [dx, dy] of [[0, i], [14, i], [i, 0], [i, 14]]) {
				if (!terrains[map.columns[dx].rows[dy].terrain].passable()) continue;
				doors.push([dx, dy]);
			}
			top.goal = (Math.random() < 0.6 && pick(goals)) || pick(doors) || null;
			top.leave = top.goal && doors.some((d) => d[0] === top.goal[0] && d[1] === top.goal[1]);
		}
		const goal = top.goal;
		if (goal && goal[0] === x && goal[1] === y) {
			if (top.leave) key = x === 0 ? 37 : x === 14 ? 39 : y === 0 ? 38 : 40;
			top.goal = undefined;
		} else if (goal) {
			key = route(15, x, y, (cx, cy) => {
				const at = map.columns[cx].rows[cy];
				return terrains[at.terrain].passable() && (at.item === "none" || /house|tent/.test(at.item));
			}, (cx, cy) => cx === goal[0] && cy === goal[1]);
			// Goods are bumped into, not walked onto: one bump, then a new aim.
			if (Math.abs(goal[0] - x) + Math.abs(goal[1] - y) === 1 && !top.city && !top.leave) top.goal = undefined;
		}
	}
	return key ?? pick(DIRECTIONS)[0];
}

function compare(where) {
	const at = port.platform_draw();
	const got = Buffer.from(port.memory ? port.memory.buffer : memory.memory.buffer, at, W * H * 4);
	if (got.equals(pixels)) return;
	const first = pixels.findIndex((v, i) => v !== got[i] && (i >> 2) % W < H) >> 2;
	if (first < 0) return; // only the panel differs
	throw Error(`frames differ ${where}: first at cell ${(first % W) >> 3}, ${Math.floor(first / W) >> 3}`);
}

let warned = false, frames = 0, reloads = 0;
for (let n = 0; n < ISLANDS; n++) {
	const seed = (FIRST + n) * 2654435761 >>> 0;
	state = seed;
	aim = null;
	warned = false;
	old.controllers = [];
	old.pushController(old);
	old.initGame();
	port.platform_new_game(seed);
	compare(`on island ${n} at the start`);
	// Half the bots start with berries, so all meals are covered too. An edited save carries them in.
	if (n % 2 === 1) {
		const kinds = ["crimson", "copper", "gold", "jade", "turquoise", "azure", "amethyst", "silver"];
		for (const kind of kinds) old.player.foods[kind + "berries"] = 40;
		const count = port.platform_save();
		const view = new Int32Array(memory.memory.buffer, port.platform_save_ptr(), port.platform_save_max());
		const numbers = Array.from(view.subarray(0, count));
		numbers.splice(16, 1, // the number of kinds, then each kind with its count
			 8, ...kinds.flatMap((_, i) => [i, 40]));
		view.set(numbers);
		if (port.platform_load(numbers.length) !== 1) throw Error("the edited save was refused");
		old.updatePlayerStats();
	}
	for (let k = 0; k < KEYS && old.player.alive && old.player.counters.game < 7 * 24 * 60 - 60; k++) {
		const key = chooseKey(), [, dx, dy] = DIRECTIONS.find((d) => d[0] === key);
		const before = old.controllers.length, starved = old.player.counters.starvation, dep = old.player.counters.sleepDeprivation;
		// The original's town names go at the next key, but wait behind a meal.
		if (old.controllers.length === 1 || old.controllers[0].city) {
			port.platform_tick(10000);
			warned = false;
		}
		old.handleKey(key);
		port.platform_press(dx, dy);
		if ((port.platform_alive() === 1) !== old.player.alive) throw Error("alive differs");
		// When health goes, the port writes why over the map, and the original does not.
		if (old.player.counters.starvation > starved || old.player.counters.sleepDeprivation > dep) {
			note("health lost");
			warned = true;
		}
		if (warned) continue;
		frames++;
		compare(`on island ${n} (seed ${seed}) after key ${k}`);
		if (old.controllers.length > before) {
			const top = old.controllers[0];
			note(top.city ? "towns entered" : top.playerX === 7 ? "camps" : "meals");
		}
		if (old.player.counters.sleepDeprivation < dep) note("sleep points recovered");
		if (old.controllers.length > 2) note("frames three places deep");
		// Now and then: save, start the program afresh, load, and carry on.
		if (Math.random() < 0.01) {
			const count = port.platform_save();
			const numbers = new Int32Array(memory.memory.buffer, port.platform_save_ptr(), count).slice();
			port = await boot();
			new Int32Array(memory.memory.buffer, port.platform_save_ptr(), count).set(numbers);
			if (port.platform_load(count) !== (old.player.alive ? 1 : 0)) throw Error("load gave the wrong answer");
			if (!old.player.alive) break;
			compare(`on island ${n} after a reload at key ${k}`);
			reloads++;
		}
	}
	if (!old.player.alive) note("deaths");
}
if (pixels.some((v, i) => i % 4 === 3 && v !== 255)) throw Error("the original leaves see-through pixels");
console.log(`parity ok: ${ISLANDS} islands, ${frames} keys, the play area always the same; ${reloads} save and reload checks`);
console.log(JSON.stringify(seen));
