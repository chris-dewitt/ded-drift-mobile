extends Node2D
## Delivery tunnel: an early-90s-console platformer through the Nova Soma
## delivery wing, six rooms, ~2-3 minutes. Style over speed: chips (with
## chain multipliers), secret caches, power-ups and few hits make the stars.
## Ends on a tally screen that pays the chapter into the debt.

const CorridorBody := preload("res://game/delivery/corridor_body.gd")
const Rooms := preload("res://game/delivery/corridor_rooms.gd")
const CorridorControls := preload("res://game/delivery/corridor_controls.gd")
const CorridorBot := preload("res://game/delivery/corridor_bot.gd")
const CrtOverlay := preload("res://game/ui/crt_overlay.gd")
const Screen := preload("res://game/ui/screen.gd")
const Neon := preload("res://game/ui/neon.gd")
const Fmt := preload("res://game/core/fmt.gd")
const BaxLines := preload("res://game/bax/bax_lines.gd")

enum Phase { PLAYING, WIPE, TALLY }

const TILE := 40.0
const TITLE_SCENE := "res://game/ui/title_screen.tscn"
const MAX_HITS := 5
const CHAIN_WINDOW := 1.5
const INVULN := 1.3
const POWER_TIME := 15.0
const LASER_PERIOD := 2.8
const VENT_PERIOD := 3.0
const VENT_REACH := 3
const DRONE_SPEED := 70.0
const PAR_TIME := 150.0
const WIPE_TIME := 0.9

const AMBER := Color(1.0, 0.70, 0.28)
const CYAN := Color(0.25, 0.92, 0.86)
const MAGENTA := Color(1.0, 0.28, 0.78)
const RED := Color(1.0, 0.30, 0.26)
const GREEN := Color(0.4, 1.0, 0.5)
const DIM := Color(0.55, 0.60, 0.68)
const WHITE := Color(1, 1, 1)
const GOLD := Color(1.0, 0.85, 0.3)

## Per-chapter palette so repeat deliveries feel different.
const THEMES := [
	{"wall": Color(0.22, 0.24, 0.32), "hi": Color(0.42, 0.46, 0.6), "bg": Color(0.05, 0.06, 0.1), "accent": CYAN},
	{"wall": Color(0.30, 0.20, 0.16), "hi": Color(0.55, 0.38, 0.28), "bg": Color(0.08, 0.04, 0.04), "accent": AMBER},
	{"wall": Color(0.16, 0.26, 0.2), "hi": Color(0.3, 0.5, 0.38), "bg": Color(0.03, 0.07, 0.05), "accent": GREEN},
]


class TileQuery:
	var grid: Array = []  # Array of PackedStringArray-like strings
	var open_walls := {}  # broken crates: Vector2i -> true
	var TILE := 40.0

	func char_at(cx: int, cy: int) -> String:
		if cy < 0 or cy >= grid.size():
			return "."
		var row: String = grid[cy]
		if cx < 0 or cx >= row.length():
			return "#"
		if open_walls.has(Vector2i(cx, cy)):
			return "."
		return row[cx]

	func solid(cx: int, cy: int) -> bool:
		var c := char_at(cx, cy)
		return c == "#" or c == "=" or c == "?" or c == "B" or c == "q"

	func oneway(cx: int, cy: int) -> bool:
		return char_at(cx, cy) == "-"

	func ladder(cx: int, cy: int) -> bool:
		return char_at(cx, cy) == "H"


var run: Node
var audio: Node
var controls: CorridorControls
var bot: CorridorBot  # set by tests / autopilot to play hands-free
var player := CorridorBody.new()
var tiles := TileQuery.new()
var camera: Camera2D

var phase: Phase = Phase.PLAYING
var room_index := 0
var room: Dictionary = {}
var room_w := 0
var elapsed := 0.0
var room_time := 0.0
var wipe_t := 0.0

# stats across the whole tunnel
var chips := 0
var chips_total := 0
var chip_credits := 0
var secrets := 0
var secrets_total := 0
var hits_taken := 0
var chain := 0
var chain_max := 0
var failed := false
var tally := {}

# per-room entities
var chip_cells := {}  # Vector2i -> true (still there)
var caches := {}  # Vector2i -> true
var blocks := {}  # Vector2i -> "kind" for ?-blocks, "used" once hit
var drones: Array = []  # {pos: Vector2, dir: float, alive: bool}
var lasers: Array = []  # {cx, top, bottom, phase}
var vents: Array = []  # {cx, cy, phase}
var springs := {}  # Vector2i -> squash timer
var checkpoint := Vector2.ZERO
var checkpoint_cells := {}  # Vector2i -> lit
var exit_cell := Vector2i.ZERO
var npc_cell := Vector2i(-99, -99)
var npc_line := ""
var flying_chips: Array = []  # [pos, vel, age] magnet / burst chips

# power-ups
var hardhat := false
var magboots := 0.0
var stimsoles := 0.0

var _invuln := 0.0
var _chain_t := 0.0
var _bax := ""
var _bax_age := 99.0
var _speech := ""
var _speech_age := 99.0
var _plate_age := 0.0
var _squash := 0.0
var _run_cycle := 0.0
var _sparks: Array = []  # [pos, vel, age, color]
var _font: Font
var _rng := RandomNumberGenerator.new()
var _total_chips_seen := 0


func _ready() -> void:
	run = get_node("/root/RunState")
	audio = get_node_or_null("/root/Audio")
	_font = ThemeDB.fallback_font
	_rng.randomize()
	for r in Rooms.ROOMS:
		for line in r["map"]:
			chips_total += String(line).count("o")
			secrets_total += String(line).count("$")
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	controls = CorridorControls.new()
	controls.corridor = self
	layer.add_child(controls)
	add_child(CrtOverlay.new())
	if audio != null:
		audio.set_mood("chase")
		audio.set_thrust(false)
		audio.set_hull(100.0)
	_load_room(0)


func theme() -> Dictionary:
	return THEMES[int(run.meta["chapters_completed"]) % THEMES.size()]


func is_playing() -> bool:
	return phase == Phase.PLAYING


# --- queries for the bot / tests ----------------------------------------------------------

func is_solid(cx: int, cy: int) -> bool:
	return tiles.solid(cx, cy)


func is_floor(cx: int, cy: int) -> bool:
	return tiles.solid(cx, cy) or tiles.oneway(cx, cy)


func is_spike(cx: int, cy: int) -> bool:
	return tiles.char_at(cx, cy) == "^"


func laser_active_at(cx: int) -> bool:
	for l in lasers:
		if int(l["cx"]) == cx and _laser_on(l):
			return true
	return false


func vent_active_at(cx: int) -> bool:
	for v in vents:
		if int(v["cx"]) == cx and _vent_on(v):
			return true
	return false


func drone_ahead(pos: Vector2, dist: float) -> bool:
	for d in drones:
		if not d["alive"]:
			continue
		var dp: Vector2 = d["pos"]
		if dp.x > pos.x and dp.x - pos.x < dist and absf(dp.y - pos.y) < TILE * 1.5:
			return true
	return false


func npc_near() -> bool:
	if npc_cell.x < 0:
		return false
	return player.pos.distance_to(_cell_feet(npc_cell)) < TILE * 1.8


# --- rooms ---------------------------------------------------------------------------------------

func _load_room(i: int) -> void:
	room_index = i
	room = Rooms.ROOMS[i]
	var grid: Array = room["map"]
	tiles.grid = grid
	tiles.open_walls.clear()
	room_w = String(grid[0]).length()
	chip_cells.clear()
	caches.clear()
	blocks.clear()
	drones.clear()
	lasers.clear()
	vents.clear()
	springs.clear()
	checkpoint_cells.clear()
	flying_chips.clear()
	npc_cell = Vector2i(-99, -99)
	npc_line = String(room.get("npc", ""))
	for cy in grid.size():
		var line: String = grid[cy]
		for cx in line.length():
			var c := line[cx]
			var cell := Vector2i(cx, cy)
			match c:
				"P":
					checkpoint = _cell_feet(cell)
				"o":
					chip_cells[cell] = true
				"$":
					caches[cell] = true
				"?":
					blocks[cell] = "chips"
				"d":
					drones.append({"pos": _cell_feet(cell), "dir": -1.0, "alive": true})
				"L":
					var bottom := cy + 1
					while bottom < grid.size() - 1 and not tiles.solid(cx, bottom):
						bottom += 1
					lasers.append({"cx": cx, "top": cy, "bottom": bottom, "phase": float(cx) * 0.37})
				"v":
					vents.append({"cx": cx, "cy": cy, "phase": float(cx) * 0.29})
				"S":
					springs[cell] = 0.0
				"C":
					checkpoint_cells[cell] = false
				"E":
					exit_cell = cell
				"N":
					npc_cell = cell
	for pu in room.get("powerups", []):
		blocks[Vector2i(int(pu[0]), int(pu[1]))] = String(pu[2])
	player = CorridorBody.new()
	player.pos = checkpoint
	player.speed_boost = 1.25 if stimsoles > 0.0 else 1.0
	player.jump_boost = 1.12 if stimsoles > 0.0 else 1.0
	room_time = 0.0
	_plate_age = 0.0
	camera.position = Vector2(clampf(player.pos.x, 0, room_w * TILE), 360.0)
	camera.reset_smoothing()
	if i == 0:
		_say(BaxLines.pick(BaxLines.CORRIDOR_START))
	else:
		_say(BaxLines.pick(BaxLines.CORRIDOR_ROOM))


func door_rect() -> Rect2:
	return Rect2(exit_cell.x * TILE - 10.0, (exit_cell.y - 1) * TILE, TILE + 20.0, TILE * 2.0)


func _cell_feet(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE, (cell.y + 1) * TILE)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(cell.x * TILE, cell.y * TILE, TILE, TILE)


# --- frame loop ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if controls.consume_pause() and phase == Phase.PLAYING:
		get_tree().change_scene_to_file(TITLE_SCENE)  # quitting the tunnel forfeits it, like flight
		return
	_bax_age += delta
	_speech_age += delta
	_plate_age += delta
	match phase:
		Phase.PLAYING:
			var dt := minf(delta, 1.0 / 30.0)
			step(dt)
		Phase.WIPE:
			wipe_t += delta
			if wipe_t >= WIPE_TIME * 0.5 and wipe_t - delta < WIPE_TIME * 0.5:
				_load_room(room_index + 1)
			if wipe_t >= WIPE_TIME:
				phase = Phase.PLAYING
		Phase.TALLY:
			wipe_t += delta
			if controls.consume_tap() and wipe_t > 1.6:
				get_tree().change_scene_to_file(TITLE_SCENE)
	var view := get_viewport_rect().size
	var target_x := player.pos.x + player.vel.x * 0.25
	var half := view.x * 0.5
	camera.position.x = lerpf(camera.position.x, clampf(target_x, half, maxf(half, room_w * TILE - half)), minf(1.0, 8.0 * delta))
	camera.position.y = 360.0
	queue_redraw()
	controls.queue_redraw()


## One simulation step (also called directly by tests).
func step(dt: float) -> void:
	elapsed += dt
	room_time += dt
	_invuln = maxf(0.0, _invuln - dt)
	_chain_t = maxf(0.0, _chain_t - dt)
	if _chain_t <= 0.0:
		chain = 0
	_squash = move_toward(_squash, 0.0, dt * 4.0)
	magboots = maxf(0.0, magboots - dt)
	if stimsoles > 0.0:
		stimsoles = maxf(0.0, stimsoles - dt)
		if stimsoles <= 0.0:
			player.speed_boost = 1.0
			player.jump_boost = 1.0
	var move := controls.move_vector()
	var jump_press := controls.consume_jump_press()
	var jump_held := controls.jump_held()
	var sprint := controls.sprint_held()
	if bot != null:
		var b: Dictionary = bot.think(self, dt)
		move = b["move"]
		jump_press = jump_press or b["jump_press"]
		jump_held = b["jump_held"]
		sprint = b["sprint"]
	if controls.consume_action() and npc_near():
		_speech = npc_line
		_speech_age = 0.0
		_sfx("ui_tap")
	var was_sprinting := player.sprinting
	var ev: Dictionary = player.step(dt, move, jump_press, jump_held, sprint, tiles)
	if absf(player.vel.x) > 10.0 and player.on_ground:
		_run_cycle += dt * absf(player.vel.x) / 30.0
	if ev["jumped"]:
		_squash = -0.25
		_sfx("ui_tap", -6.0, 0.7)
	if ev["landed"]:
		_squash = 0.3
	if ev["bump"]:
		_bump(ev["bump_cell"])
	if was_sprinting or player.sprinting:
		_smash_crates()
	_check_springs()
	_collect()
	_update_drones(dt)
	_check_hazards()
	_update_flying_chips(dt)
	_update_sparks(dt)
	# checkpoints
	for cell in checkpoint_cells.keys():
		if not checkpoint_cells[cell] and player.pos.distance_to(_cell_feet(cell)) < TILE:
			checkpoint_cells[cell] = true
			checkpoint = _cell_feet(cell)
			_say(BaxLines.pick(BaxLines.CORRIDOR_CHECKPOINT))
			_sfx("jump_ready")
	# fell out of the room
	if player.pos.y > 18 * TILE + 120.0:
		_hurt(true)
	# exit door: touching the drawn door counts
	if player.rect().intersects(door_rect()):
		_exit_room()


func _bump(cell: Vector2i) -> void:
	if not blocks.has(cell) or blocks[cell] == "used":
		return
	var kind: String = blocks[cell]
	blocks[cell] = "used"
	tiles.grid = tiles.grid  # (blocks stay solid; drawn as used)
	var top := Vector2((cell.x + 0.5) * TILE, cell.y * TILE)
	_sfx("pickup", 0.0, 1.3)
	match kind:
		"chips":
			for i in 5:
				flying_chips.append([top, Vector2(_rng.randf_range(-120, 120), -_rng.randf_range(250, 420)), 0.0])
		"hardhat":
			hardhat = true
			_say(BaxLines.pick(BaxLines.CORRIDOR_HARDHAT))
		"magboots":
			magboots = POWER_TIME
			_say(BaxLines.pick(BaxLines.CORRIDOR_MAGBOOTS))
		"stimsoles":
			stimsoles = POWER_TIME
			player.speed_boost = 1.25
			player.jump_boost = 1.12
			_say(BaxLines.pick(BaxLines.CORRIDOR_STIMS))
	_burst(top, 10, GOLD)


func _smash_crates() -> void:
	var r := player.rect().grow(4.0)
	for cy in range(int(floor(r.position.y / TILE)), int(floor(r.end.y / TILE)) + 1):
		for cx in range(int(floor(r.position.x / TILE)), int(floor(r.end.x / TILE)) + 1):
			if tiles.char_at(cx, cy) == "B":
				tiles.open_walls[Vector2i(cx, cy)] = true
				_burst(Vector2((cx + 0.5) * TILE, (cy + 0.5) * TILE), 14, AMBER)
				_sfx("hit", -4.0, 1.3)
				for i in 2:
					flying_chips.append([Vector2((cx + 0.5) * TILE, cy * TILE), Vector2(_rng.randf_range(-100, 100), -300), 0.0])


func _check_springs() -> void:
	for cell in springs.keys():
		var r := _cell_rect(cell)
		if player.vel.y >= 0.0 and r.has_point(player.pos - Vector2(0, 4)):
			player.launch_spring()
			springs[cell] = 0.3
			_squash = -0.35
			_sfx("snap", -2.0, 1.8)
		springs[cell] = maxf(0.0, float(springs[cell]) - 1.0 / 60.0)


func _collect() -> void:
	var body := player.rect().grow(4.0)
	var reach := TILE * 3.0 if magboots > 0.0 else 0.0
	for cell in chip_cells.keys():
		var centre := Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE)
		if body.has_point(centre) or body.grow(8.0).has_point(centre):
			chip_cells.erase(cell)
			_add_chip(centre)
		elif reach > 0.0 and centre.distance_to(player.pos - Vector2(0, 25)) < reach:
			chip_cells.erase(cell)
			flying_chips.append([centre, Vector2.ZERO, 0.0, true])
	for cell in caches.keys():
		var centre := Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE)
		if body.grow(6.0).has_point(centre):
			caches.erase(cell)
			secrets += 1
			for i in 10:
				_add_chip(centre, false)
			_burst(centre, 30, GOLD)
			_say(BaxLines.pick(BaxLines.CORRIDOR_SECRET))
			_sfx("exploit")


func _add_chip(at: Vector2, counts_total := true) -> void:
	chips += 1
	chain += 1
	_chain_t = CHAIN_WINDOW
	chain_max = maxi(chain_max, chain)
	var mult := chain_mult()
	chip_credits += 10 * mult
	if counts_total:
		_total_chips_seen += 1
	_burst(at, 4, CYAN)
	_sfx("pickup", -6.0, 1.0 + mult * 0.08)
	if chain == 15:
		_say(BaxLines.pick(BaxLines.CORRIDOR_CHAIN))


func chain_mult() -> int:
	return mini(5, 1 + chain / 3)


func _update_flying_chips(dt: float) -> void:
	for i in range(flying_chips.size() - 1, -1, -1):
		var f: Array = flying_chips[i]
		var pos: Vector2 = f[0]
		var vel: Vector2 = f[1]
		f[2] = float(f[2]) + dt
		if f.size() > 3:  # magnet: home in on the courier
			vel = (player.pos - Vector2(0, 25) - pos).normalized() * 520.0
		else:
			vel.y += 1400.0 * dt
		pos += vel * dt
		f[0] = pos
		f[1] = vel
		var grab := float(f[2]) > 0.25 and player.rect().grow(10.0).has_point(pos)
		if grab:
			_add_chip(pos, f.size() > 3)
			flying_chips.remove_at(i)
		elif float(f[2]) > 2.5:
			flying_chips.remove_at(i)


func _update_drones(dt: float) -> void:
	for d in drones:
		if not d["alive"]:
			continue
		var pos: Vector2 = d["pos"]
		var dir: float = d["dir"]
		var ahead := int(floor((pos.x + dir * 16.0) / TILE))
		var row := int(floor((pos.y - 1.0) / TILE))
		if tiles.solid(ahead, row) or not tiles.solid(ahead, row + 1) and not tiles.oneway(ahead, row + 1):
			dir = -dir
		pos.x += dir * DRONE_SPEED * dt
		d["pos"] = pos
		d["dir"] = dir
		var hit := Rect2(pos.x - 16, pos.y - 30, 32, 30)
		if player.rect().intersects(hit):
			if player.vel.y > 80.0 and player.pos.y < pos.y - 14.0:
				d["alive"] = false
				player.bounce(620.0)
				_burst(pos - Vector2(0, 15), 20, RED)
				_sfx("explode", -6.0, 1.6)
				for i in 3:
					flying_chips.append([pos - Vector2(0, 20), Vector2(_rng.randf_range(-140, 140), -350), 0.0])
				_say(BaxLines.pick(BaxLines.CORRIDOR_STOMP))
			else:
				_hurt(false)


func _laser_on(l: Dictionary) -> bool:
	return fmod(elapsed + float(l["phase"]), LASER_PERIOD) < LASER_PERIOD * 0.5


func _vent_on(v: Dictionary) -> bool:
	return fmod(elapsed + float(v["phase"]), VENT_PERIOD) < 1.1


func _check_hazards() -> void:
	var r := player.rect().grow(-3.0)
	# spikes
	for cy in range(int(floor(r.position.y / TILE)), int(floor(r.end.y / TILE)) + 1):
		for cx in range(int(floor(r.position.x / TILE)), int(floor(r.end.x / TILE)) + 1):
			if tiles.char_at(cx, cy) == "^" and r.intersects(Rect2(cx * TILE + 6, cy * TILE + 18, TILE - 12, TILE - 18)):
				_hurt(false)
				return
	for l in lasers:
		if _laser_on(l):
			var beam := Rect2(float(l["cx"]) * TILE + 14, float(l["top"]) * TILE, 12, (float(l["bottom"]) - float(l["top"])) * TILE)
			if r.intersects(beam):
				_hurt(false)
				return
	for v in vents:
		if _vent_on(v):
			var plume := Rect2(float(v["cx"]) * TILE + 4, (float(v["cy"]) - VENT_REACH + 1) * TILE, TILE - 8, VENT_REACH * TILE)
			if r.intersects(plume):
				_hurt(false)
				return


func _hurt(fell: bool) -> void:
	if _invuln > 0.0 and not fell:
		return
	_invuln = INVULN
	if hardhat and not fell:
		hardhat = false
		_say(BaxLines.pick(BaxLines.CORRIDOR_HARDHAT_SAVE))
		_sfx("snap", 0.0, 1.4)
		player.bounce(400.0)
		return
	hits_taken += 1
	chain = 0
	_sfx("hit")
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(120)
	if fell:
		player.pos = checkpoint
		player.vel = Vector2.ZERO
	else:
		player.vel = Vector2(-player.facing * 260.0, -420.0)
	if hits_taken >= MAX_HITS:
		failed = true
		_say(BaxLines.pick(BaxLines.CORRIDOR_FAIL))
		_finish()
	else:
		_say(BaxLines.pick(BaxLines.CORRIDOR_HIT))


func _exit_room() -> void:
	_sfx("warp", -4.0, 1.4)
	if room_index >= Rooms.ROOMS.size() - 1:
		_finish()
		return
	phase = Phase.WIPE
	wipe_t = 0.0


func _finish() -> void:
	phase = Phase.TALLY
	wipe_t = 0.0
	var punctual := elapsed <= PAR_TIME and not failed
	var result: Dictionary = run.finish_delivery({"chip_credits": chip_credits, "secrets": secrets,
		"failed": failed, "punctual": punctual})
	tally = result
	tally["stars"] = stars()
	tally["punctual"] = punctual
	_sfx("release" if not failed else "deny")
	if audio != null:
		audio.set_mood("title")


## Style over speed: finish, collect, explore, don't get hurt.
func stars() -> int:
	if failed:
		return 0
	var s := 1
	if chips_total > 0 and float(_total_chips_seen) / float(chips_total) >= 0.7:
		s += 1
	if secrets >= 1 and hits_taken <= 2:
		s += 1
	return s


func _say(line: String) -> void:
	_bax = line
	_bax_age = 0.0


func _sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if audio != null:
		audio.play(sound, volume_db, pitch)


func _burst(at: Vector2, n: int, col: Color) -> void:
	for i in n:
		_sparks.append([at, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 240.0), 0.0, col])


func _update_sparks(dt: float) -> void:
	for i in range(_sparks.size() - 1, -1, -1):
		var s: Array = _sparks[i]
		s[0] = Vector2(s[0]) + Vector2(s[1]) * dt
		s[1] = Vector2(s[1]) * 0.94 + Vector2(0, 300.0 * dt)
		s[2] = float(s[2]) + dt
		if float(s[2]) > 0.6:
			_sparks.remove_at(i)


# --- drawing --------------------------------------------------------------------------------------

func _draw() -> void:
	var view := get_viewport_rect().size
	var cam := camera.get_screen_center_position()
	var left := cam.x - view.x * 0.5
	var th := theme()
	_draw_background(left, view, th)
	var c0 := maxi(0, int(floor(left / TILE)) - 1)
	var c1 := mini(room_w - 1, int(floor((left + view.x) / TILE)) + 1)
	for cy in tiles.grid.size():
		for cx in range(c0, c1 + 1):
			_draw_tile(cx, cy, tiles.char_at(cx, cy), th)
	for l in lasers:
		_draw_laser(l)
	for v in vents:
		_draw_vent(v)
	for cell in chip_cells.keys():
		_draw_chip(Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE), 1.0)
	for cell in caches.keys():
		_draw_cache(Vector2((cell.x + 0.5) * TILE, (cell.y + 0.5) * TILE))
	for f in flying_chips:
		_draw_chip(Vector2(f[0]), 0.8)
	for d in drones:
		if d["alive"]:
			_draw_drone(Vector2(d["pos"]), float(d["dir"]))
	if npc_cell.x >= 0:
		_draw_npc(_cell_feet(npc_cell))
	_draw_courier()
	for s in _sparks:
		var a := 1.0 - float(s[2]) / 0.6
		var p: Vector2 = s[0]
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(Color(s[3]), a))
	# HUD is drawn in screen space on top
	draw_set_transform(Vector2(left, 0))
	_draw_hud(view)
	draw_set_transform(Vector2.ZERO)


func _draw_background(left: float, view: Vector2, th: Dictionary) -> void:
	var bg: Color = th["bg"]
	draw_rect(Rect2(left - 10, 0, view.x + 20, 720), bg)
	# far layer: windows onto space with distant billboards
	var far := left * 0.25
	var span := 520.0
	var start := floorf((left - far) / span) - 1.0
	for i in range(int(start), int(start) + int(view.x / span) + 3):
		var x := i * span + far
		var win := Rect2(x + 60, 90, 300, 170)
		draw_rect(win, Color(0.01, 0.01, 0.03))
		for k in 14:
			var sx := win.position.x + fmod(float(k * 97 + i * 31), win.size.x)
			var sy := win.position.y + fmod(float(k * 53 + i * 17), win.size.y)
			draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, 0.6))
		if i % 2 == 0:
			var ad := Rect2(win.position.x + 30, win.position.y + 40, 240, 70)
			var flick := 0.6 + 0.4 * sin(elapsed * 3.0 + i)
			draw_rect(ad, Color(MAGENTA, 0.1 * flick))
			draw_rect(ad, Color(MAGENTA, 0.6 * flick), false, 2.0)
			var slogans := ["DELIVER WITH A SMILE", "YOUR DEBT IS SAFE WITH US", "NO LOITERING. NO HOPE.", "THANK YOU, COURIER"]
			draw_string(_font, ad.position + Vector2(0, 44), slogans[absi(i) % slogans.size()], HORIZONTAL_ALIGNMENT_CENTER,
				ad.size.x, 18, Color(MAGENTA, flick))
		draw_rect(win, Color(th["hi"], 0.5), false, 4.0)
	# mid layer: pipes and server racks
	var mid := left * 0.55
	var pspan := 260.0
	var pstart := floorf((left - mid) / pspan) - 1.0
	for i in range(int(pstart), int(pstart) + int(view.x / pspan) + 3):
		var x := i * pspan + mid
		draw_rect(Rect2(x, 300, 18, 300), Color(th["wall"], 0.55))
		draw_rect(Rect2(x - 4, 300 + (i % 3) * 60, 26, 10), Color(th["hi"], 0.4))
		if i % 2 == 0:
			var rack := Rect2(x + 60, 360, 90, 240)
			draw_rect(rack, Color(0.04, 0.045, 0.06, 0.9))
			for k in 10:
				var on := fmod(elapsed * 2.0 + k * 0.7 + i, 3.0) > 1.0
				draw_circle(Vector2(rack.position.x + 14 + (k % 3) * 28, rack.position.y + 16 + (k / 3) * 22), 3.0,
					Color(th["accent"], 0.8) if on else Color(th["accent"], 0.15))
	draw_line(Vector2(left, 640), Vector2(left + view.x, 640), Color(0, 0, 0, 0.5), 2.0)


func _draw_tile(cx: int, cy: int, c: String, th: Dictionary) -> void:
	var r := Rect2(cx * TILE, cy * TILE, TILE, TILE)
	var wall: Color = th["wall"]
	var hi: Color = th["hi"]
	match c:
		"#", "%":
			draw_rect(r, wall if c == "#" else wall.lightened(0.06))
			# brickwork + chunky outline + top highlight if exposed
			draw_line(r.position + Vector2(0, 20), r.position + Vector2(40, 20), Color(0, 0, 0, 0.25), 2.0)
			var off := 0.0 if cy % 2 == 0 else 20.0
			draw_line(r.position + Vector2(10 + off, 0), r.position + Vector2(10 + off, 20), Color(0, 0, 0, 0.25), 2.0)
			draw_line(r.position + Vector2(30 - off, 20), r.position + Vector2(30 - off, 40), Color(0, 0, 0, 0.25), 2.0)
			if not tiles.solid(cx, cy - 1) and tiles.char_at(cx, cy - 1) != "%":
				draw_rect(Rect2(r.position, Vector2(TILE, 6)), hi)
				draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(TILE, 2)), Color(0, 0, 0, 0.35))
			if c == "%":
				draw_line(r.position + Vector2(8, 8), r.position + Vector2(20, 26), Color(1, 1, 1, 0.12), 1.0)
				draw_line(r.position + Vector2(20, 26), r.position + Vector2(30, 18), Color(1, 1, 1, 0.12), 1.0)
		"=":
			draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(TILE, 18)), Color(0.35, 0.38, 0.45))
			draw_rect(Rect2(r.position + Vector2(0, 4), Vector2(TILE, 4)), Color(0.6, 0.64, 0.72))
			draw_line(r.position + Vector2(2, 22), r.position + Vector2(20, 6), Color(0.2, 0.22, 0.28), 2.0)
			draw_line(r.position + Vector2(20, 6), r.position + Vector2(38, 22), Color(0.2, 0.22, 0.28), 2.0)
			draw_circle(r.position + Vector2(6, 14), 2.0, Color(0.7, 0.72, 0.8))
			draw_circle(r.position + Vector2(34, 14), 2.0, Color(0.7, 0.72, 0.8))
		"-":
			draw_rect(Rect2(r.position, Vector2(TILE, 6)), Color(th["accent"], 0.75))
			draw_line(r.position + Vector2(0, -14), r.position + Vector2(TILE, -14), Color(th["accent"], 0.35), 2.0)
			draw_line(r.position + Vector2(10, -14), r.position + Vector2(10, 0), Color(th["accent"], 0.35), 2.0)
		"H":
			draw_line(r.position + Vector2(8, 0), r.position + Vector2(8, TILE), Color(0.75, 0.6, 0.3), 3.0)
			draw_line(r.position + Vector2(32, 0), r.position + Vector2(32, TILE), Color(0.75, 0.6, 0.3), 3.0)
			for k in 3:
				draw_line(r.position + Vector2(8, 6 + k * 13), r.position + Vector2(32, 6 + k * 13), Color(0.75, 0.6, 0.3), 3.0)
		"^":
			for k in 4:
				var x := r.position.x + k * 10.0
				var tri := PackedVector2Array([Vector2(x, r.end.y), Vector2(x + 5, r.position.y + 18), Vector2(x + 10, r.end.y)])
				draw_colored_polygon(tri, Color(0.75, 0.78, 0.85))
				draw_circle(Vector2(x + 5, r.position.y + 19), 1.5, RED)
		"?":
			var used: bool = blocks.get(Vector2i(cx, cy), "") == "used"
			draw_rect(r, Color(0.35, 0.3, 0.25) if used else GOLD.darkened(0.15))
			draw_rect(r, Color(0, 0, 0), false, 3.0)
			if not used:
				var bob := sin(elapsed * 5.0) * 2.0
				draw_string(_font, r.position + Vector2(0, 30 + bob), "?", HORIZONTAL_ALIGNMENT_CENTER, TILE, 28, Color(0.25, 0.1, 0.0))
				for p in [Vector2(5, 5), Vector2(35, 5), Vector2(5, 35), Vector2(35, 35)]:
					draw_circle(r.position + p, 2.0, Color(0.3, 0.15, 0.0))
		"B":
			draw_rect(r, Color(0.45, 0.3, 0.15))
			draw_rect(r, Color(0, 0, 0), false, 3.0)
			draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), Color(0.25, 0.15, 0.05), 3.0)
			draw_line(r.position + Vector2(36, 4), r.position + Vector2(4, 36), Color(0.25, 0.15, 0.05), 3.0)
			draw_line(r.position + Vector2(14, 10), r.position + Vector2(22, 22), Color(0, 0, 0, 0.6), 1.0)
		"S":
			var sq: float = springs.get(Vector2i(cx, cy), 0.0)
			var h := 22.0 - sq * 30.0
			for k in 4:
				var y := r.end.y - 4 - k * (h / 4.0)
				draw_line(Vector2(r.position.x + 8, y), Vector2(r.end.x - 8, y - h / 8.0), Color(0.8, 0.8, 0.85), 2.0)
			draw_rect(Rect2(r.position.x + 4, r.end.y - 6 - h, TILE - 8, 6), RED)
		"C":
			var lit: bool = checkpoint_cells.get(Vector2i(cx, cy), false)
			draw_line(r.position + Vector2(12, 4), r.position + Vector2(12, TILE), Color(0.7, 0.7, 0.75), 3.0)
			var flag := PackedVector2Array([r.position + Vector2(12, 4), r.position + Vector2(36 + sin(elapsed * 6.0) * 2.0, 12), r.position + Vector2(12, 20)])
			draw_colored_polygon(flag, GREEN if lit else DIM)
		"E":
			var door := door_rect()
			draw_rect(door, Color(0.03, 0.04, 0.05))
			draw_rect(door, Color(th["accent"], 0.4 + 0.3 * sin(elapsed * 4.0)), false, 4.0)
			draw_string(_font, Vector2(door.position.x - 20, door.position.y - 8), "DELIVERY" if room_index == Rooms.ROOMS.size() - 1 else "EXIT",
				HORIZONTAL_ALIGNMENT_CENTER, door.size.x + 40, 14, th["accent"])
			draw_polyline(PackedVector2Array([door.get_center() + Vector2(-8, -10), door.get_center() + Vector2(6, 0), door.get_center() + Vector2(-8, 10)]),
				Color(th["accent"], 0.8), 3.0)


func _draw_laser(l: Dictionary) -> void:
	var x := float(l["cx"]) * TILE + TILE * 0.5
	var top := float(l["top"]) * TILE
	var bottom := float(l["bottom"]) * TILE
	draw_rect(Rect2(x - 12, top, 24, TILE * 0.8), Color(0.3, 0.3, 0.35))
	draw_rect(Rect2(x - 12, top, 24, TILE * 0.8), Color(0, 0, 0), false, 2.0)
	if _laser_on(l):
		var w := 6.0 + sin(elapsed * 40.0) * 1.5
		draw_line(Vector2(x, top + TILE * 0.8), Vector2(x, bottom), Color(RED, 0.25), w * 3.0)
		draw_line(Vector2(x, top + TILE * 0.8), Vector2(x, bottom), RED, w)
		draw_line(Vector2(x, top + TILE * 0.8), Vector2(x, bottom), Color(1, 0.8, 0.8), 2.0)
	else:
		var warn := fmod(elapsed + float(l["phase"]), LASER_PERIOD) > LASER_PERIOD * 0.85
		var y := top + TILE * 0.8
		while y < bottom:
			draw_line(Vector2(x, y), Vector2(x, y + 6), Color(RED, 0.6 if warn else 0.2), 2.0)
			y += 14.0


func _draw_vent(v: Dictionary) -> void:
	var r := _cell_rect(Vector2i(int(v["cx"]), int(v["cy"])))
	draw_rect(Rect2(r.position.x + 4, r.end.y - 10, TILE - 8, 10), Color(0.3, 0.32, 0.36))
	for k in 3:
		draw_line(Vector2(r.position.x + 10 + k * 10, r.end.y - 9), Vector2(r.position.x + 10 + k * 10, r.end.y - 1), Color(0, 0, 0), 2.0)
	if _vent_on(v):
		for k in 10:
			var t := fmod(elapsed * 2.0 + k * 0.1, 1.0)
			var p := Vector2(r.get_center().x + sin(k * 1.7 + elapsed * 6.0) * 10.0, r.end.y - 10 - t * VENT_REACH * TILE)
			draw_circle(p, 6.0 + t * 10.0, Color(0.9, 0.9, 0.95, 0.35 * (1.0 - t)))
	elif fmod(elapsed + float(v["phase"]), VENT_PERIOD) > VENT_PERIOD - 0.6:
		draw_circle(Vector2(r.get_center().x, r.end.y - 14), 4.0, Color(0.9, 0.9, 0.95, 0.4))


func _draw_chip(c: Vector2, s: float) -> void:
	var spin := absf(cos(elapsed * 4.0 + c.x * 0.05))
	var pts := PackedVector2Array()
	for k in 7:
		var a := k * TAU / 6.0
		pts.append(c + Vector2(cos(a) * 9.0 * s * maxf(spin, 0.2), sin(a) * 9.0 * s))
	draw_colored_polygon(pts, Color(CYAN, 0.35))
	draw_polyline(pts, CYAN, 2.0)


func _draw_cache(c: Vector2) -> void:
	var bob := sin(elapsed * 3.0) * 3.0
	var r := Rect2(c + Vector2(-14, -12 + bob), Vector2(28, 24))
	draw_rect(r.grow(6.0), Color(GOLD, 0.15 + 0.1 * sin(elapsed * 6.0)))
	draw_rect(r, GOLD.darkened(0.2))
	draw_rect(r, Color(0, 0, 0), false, 2.0)
	draw_string(_font, r.position + Vector2(0, 18), "DATA", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color(0.2, 0.1, 0.0))


func _draw_drone(p: Vector2, dir: float) -> void:
	var body := Rect2(p + Vector2(-16, -30), Vector2(32, 24))
	draw_rect(body, Color(0.12, 0.06, 0.06))
	draw_rect(body, RED, false, 2.0)
	var eye := p + Vector2(dir * 7.0, -18)
	draw_circle(eye, 5.0, Color(0, 0, 0))
	draw_circle(eye, 3.0, Color(1.0, 0.3 + 0.2 * sin(elapsed * 10.0), 0.2))
	for k in 2:
		var a := elapsed * 20.0 + k * PI
		draw_line(p + Vector2(-12, -32), p + Vector2(-12 + cos(a) * 10.0, -34), Color(0.8, 0.8, 0.85), 2.0)
		draw_line(p + Vector2(12, -32), p + Vector2(12 + cos(a) * 10.0, -34), Color(0.8, 0.8, 0.85), 2.0)
	draw_line(p + Vector2(-10, -6), p + Vector2(-14, 0), Color(0.7, 0.7, 0.75), 2.0)
	draw_line(p + Vector2(10, -6), p + Vector2(14, 0), Color(0.7, 0.7, 0.75), 2.0)


func _draw_npc(feet: Vector2) -> void:
	var bob := sin(elapsed * 2.5) * 1.5
	var body := Rect2(feet + Vector2(-13, -46 + bob), Vector2(26, 34))
	draw_rect(body, Color(0.25, 0.35, 0.5))
	draw_rect(body, Color(0, 0, 0), false, 2.0)
	draw_circle(feet + Vector2(0, -54 + bob), 11.0, Color(0.85, 0.7, 0.55))
	draw_rect(Rect2(feet + Vector2(-12, -66 + bob), Vector2(24, 6)), AMBER)
	var blink := fmod(elapsed, 3.0) > 2.85
	if not blink:
		draw_circle(feet + Vector2(-4, -55 + bob), 1.5, Color(0, 0, 0))
		draw_circle(feet + Vector2(4, -55 + bob), 1.5, Color(0, 0, 0))
	draw_line(feet + Vector2(-8, -12), feet + Vector2(-8, 0), Color(0.2, 0.2, 0.25), 4.0)
	draw_line(feet + Vector2(8, -12), feet + Vector2(8, 0), Color(0.2, 0.2, 0.25), 4.0)
	if npc_near():
		draw_string(_font, feet + Vector2(-10, -84 + sin(elapsed * 6.0) * 3.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 26, MAGENTA)


## The courier: helmet with visor, jacket, cargo backpack, 4-frame-feel run
## cycle, squash and stretch, blinks while invulnerable.
func _draw_courier() -> void:
	if _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0:
		return
	var f := player.facing
	var p := player.pos
	var sy := 1.0 + _squash * (-1.0 if _squash > 0.0 else 1.0)
	var sx := 1.0 / sy
	var xf := Transform2D(0.0, Vector2(sx * f, sy), 0.0, p)
	var cyc := _run_cycle
	var moving := absf(player.vel.x) > 20.0 and player.on_ground
	var leg := sin(cyc) * 10.0 if moving else 0.0
	if not player.on_ground:
		leg = 6.0
	# legs
	draw_line(xf * Vector2(-4, -18), xf * Vector2(-4 + leg, -1), Color(0.15, 0.15, 0.2), 5.0)
	draw_line(xf * Vector2(4, -18), xf * Vector2(4 - leg, -1), Color(0.15, 0.15, 0.2), 5.0)
	draw_line(xf * Vector2(-4 + leg - 3, -1), xf * Vector2(-4 + leg + 5, -1), Color(0.05, 0.05, 0.05), 5.0)
	draw_line(xf * Vector2(4 - leg - 3, -1), xf * Vector2(4 - leg + 5, -1), Color(0.05, 0.05, 0.05), 5.0)
	# cargo backpack
	var pack := PackedVector2Array([xf * Vector2(-16, -40), xf * Vector2(-6, -40), xf * Vector2(-6, -20), xf * Vector2(-16, -20)])
	draw_colored_polygon(pack, Color(0.35, 0.28, 0.18))
	draw_polyline(pack + PackedVector2Array([pack[0]]), Color(0, 0, 0), 2.0)
	draw_circle(xf * Vector2(-11, -30), 2.0, CYAN if int(elapsed * 3.0) % 2 == 0 else Color(CYAN, 0.3))
	# jacket
	var torso := PackedVector2Array([xf * Vector2(-8, -40), xf * Vector2(9, -40), xf * Vector2(8, -18), xf * Vector2(-7, -18)])
	draw_colored_polygon(torso, AMBER.darkened(0.25))
	draw_polyline(torso + PackedVector2Array([torso[0]]), Color(0, 0, 0), 2.0)
	var arm := -leg * 0.8
	draw_line(xf * Vector2(2, -36), xf * Vector2(4 + arm, -24), AMBER.darkened(0.4), 5.0)
	# helmet + visor
	draw_circle(xf * Vector2(1, -49), 11.0, Color(0.85, 0.86, 0.9) if not hardhat else GOLD)
	draw_arc(xf * Vector2(1, -49), 11.0, 0.0, TAU, 20, Color(0, 0, 0), 2.0)
	var visor := PackedVector2Array([xf * Vector2(3, -54), xf * Vector2(12, -52), xf * Vector2(12, -45), xf * Vector2(3, -45)])
	draw_colored_polygon(visor, CYAN)
	draw_line(xf * Vector2(6, -52), xf * Vector2(9, -51), Color(1, 1, 1, 0.8), 1.5)
	if hardhat:
		draw_rect(Rect2(xf * Vector2(-12, -60) - Vector2(0, 0), Vector2(26, 4)), GOLD)
	if stimsoles > 0.0:
		draw_circle(xf * Vector2(-4 + leg, -1), 4.0, Color(GREEN, 0.6))
		draw_circle(xf * Vector2(4 - leg, -1), 4.0, Color(GREEN, 0.6))
	if magboots > 0.0:
		draw_arc(p + Vector2(0, -25), 30.0 + sin(elapsed * 8.0) * 3.0, 0.0, TAU, 24, Color(MAGENTA, 0.35), 2.0)
	if player.sprinting:
		for k in 3:
			draw_line(p + Vector2(-f * (16 + k * 8), -10 - k * 12), p + Vector2(-f * (34 + k * 8), -10 - k * 12), Color(1, 1, 1, 0.35), 2.0)


func _draw_hud(view: Vector2) -> void:
	var safe := Screen.safe_rect(get_viewport())
	var th := theme()
	draw_rect(Rect2(0, 0, view.x, safe.position.y + 50.0), Color(0, 0, 0, 0.55))
	var x := safe.position.x + 16.0
	var y := safe.position.y + 32.0
	# hits as helmets
	for i in MAX_HITS:
		var c := Vector2(x + 14 + i * 26, y - 8)
		var alive := i < MAX_HITS - hits_taken
		draw_circle(c, 9.0, Color(0.85, 0.86, 0.9) if alive else Color(0.25, 0.25, 0.3))
		draw_rect(Rect2(c + Vector2(1, -4), Vector2(7, 6)), CYAN if alive else Color(0.15, 0.15, 0.2))
	if hardhat:
		draw_string(_font, Vector2(x + 145, y), "+HARDHAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD)
	# chips + chain
	draw_string(_font, Vector2(x + 250, y), "CHIPS %d   CR +%s" % [chips, Fmt.cr(chip_credits)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CYAN)
	if chain_mult() > 1 and _chain_t > 0.0:
		var pulse := 1.0 + 0.15 * sin(elapsed * 20.0)
		draw_string(_font, Vector2(x + 520, y), "x%d CHAIN" % chain_mult(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * pulse), GOLD)
	draw_string(_font, Vector2(safe.position.x, y), "%d/%d  %s" % [room_index + 1, Rooms.ROOMS.size(), room["name"]],
		HORIZONTAL_ALIGNMENT_CENTER, safe.size.x + 300.0, 16, DIM)
	draw_string(_font, Vector2(safe.end.x - 260, y), "SECRETS %d/%d" % [secrets, secrets_total], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	# power-up timers
	var py := safe.position.y + 64.0
	for pu in [["MAG-BOOTS", magboots, MAGENTA], ["STIM SOLES", stimsoles, GREEN]]:
		var left_t: float = pu[1]
		if left_t > 0.0:
			draw_string(_font, Vector2(x, py), "%s %ds" % [pu[0], ceili(left_t)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, pu[2])
			py += 20.0
	# Bax on the wrist comm
	if _bax != "" and _bax_age < 4.5:
		var box := Rect2(safe.position.x + 16.0, py + 4.0, minf(520.0, safe.size.x * 0.44), 60.0)
		draw_rect(box, Color(0, 0, 0, 0.7))
		draw_rect(box, AMBER, false, 1.5)
		draw_string(_font, box.position + Vector2(10, 20), "BAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
		draw_multiline_string(_font, box.position + Vector2(50, 20), _bax.substr(0, int(_bax_age * 50.0)),
			HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 60.0, 15, 3, WHITE)
	# NPC speech
	if _speech != "" and _speech_age < 5.0:
		var sb := Rect2(view.x * 0.25, safe.position.y + 140.0, view.x * 0.5, 70.0)
		draw_rect(sb, Color(0.05, 0.02, 0.05, 0.9))
		draw_rect(sb, MAGENTA, false, 2.0)
		draw_multiline_string(_font, sb.position + Vector2(14, 26), _speech, HORIZONTAL_ALIGNMENT_LEFT, sb.size.x - 28.0, 17, 3, WHITE)
	# room name plate
	if _plate_age < 2.2 and phase == Phase.PLAYING:
		var a := clampf(_plate_age / 0.2, 0.0, 1.0) * clampf((2.2 - _plate_age) / 0.4, 0.0, 1.0)
		var plate := Rect2(view.x * 0.5 - 260, 200, 520, 70)
		draw_rect(plate, Color(0, 0, 0, 0.7 * a))
		draw_rect(plate, Color(th["accent"], a), false, 3.0)
		draw_string(_font, plate.position + Vector2(0, 46), String(room["name"]), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 32, Color(th["accent"], a))
	if phase == Phase.WIPE:
		var k := wipe_t / WIPE_TIME
		var radius := view.length() * (1.0 - k * 2.0 if k < 0.5 else (k - 0.5) * 2.0)
		_draw_iris(view, maxf(radius, 0.0))
	elif phase == Phase.TALLY:
		_draw_tally(view, safe)


## Iris wipe between rooms: black everywhere except a shrinking/growing circle.
func _draw_iris(view: Vector2, radius: float) -> void:
	var c := view * 0.5
	var steps := 48
	for i in steps:
		var a0 := i * TAU / steps
		var a1 := (i + 1) * TAU / steps
		var outer := view.length()
		var quad := PackedVector2Array([c + Vector2.from_angle(a0) * radius, c + Vector2.from_angle(a0) * outer,
			c + Vector2.from_angle(a1) * outer, c + Vector2.from_angle(a1) * radius])
		draw_colored_polygon(quad, Color(0, 0, 0))


func _draw_tally(view: Vector2, safe: Rect2) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.01, 0.02, minf(0.92, wipe_t * 2.0)))
	var col := GOLD if not failed else RED
	var title := "DELIVERY COMPLETE" if not failed else "ESCORTED OUT BY SECURITY"
	draw_string(_font, Vector2(0, safe.position.y + 80), title, HORIZONTAL_ALIGNMENT_CENTER, view.x, 44, col)
	var s: int = tally.get("stars", 0)
	for i in 3:
		var c := Vector2(view.x * 0.5 + (i - 1) * 70.0, safe.position.y + 130.0)
		var lit := i < s and wipe_t > 0.4 + i * 0.25
		_star(c, 26.0, GOLD if lit else Color(0.2, 0.2, 0.25))
	var lines := [
		["Dock grade (%s)" % tally.get("grade", "FIRM"), tally.get("base", 0)],
		["Approach rings", tally.get("dock_bonus", 0)],
		["Chips x%d  (best chain %d)" % [chips, chain_max], tally.get("chip_credits", 0)],
		["Secret caches %d/%d" % [secrets, secrets_total], tally.get("secret_credits", 0)],
		["Union Punctuality Bonus", tally.get("punctual_credits", 0)],
		["Run credits", tally.get("run_credits", 0)],
	]
	var y := safe.position.y + 190.0
	for i in lines.size():
		if wipe_t < 0.6 + i * 0.18:
			break
		draw_string(_font, Vector2(view.x * 0.25, y), String(lines[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, WHITE)
		draw_string(_font, Vector2(view.x * 0.25, y), "+%s CR" % Fmt.cr(int(lines[i][1])), HORIZONTAL_ALIGNMENT_RIGHT, view.x * 0.5, 20, CYAN)
		y += 30.0
	if failed:
		draw_string(_font, Vector2(0, y + 6), "Half pay. Security confiscated the rest as 'escort fees'.", HORIZONTAL_ALIGNMENT_CENTER, view.x, 16, RED)
		y += 26.0
	if wipe_t > 1.8:
		draw_string(_font, Vector2(0, y + 30), "PAID TO DEBT: %s CR" % Fmt.cr(int(tally.get("payout", 0))), HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, GOLD)
		draw_string(_font, Vector2(0, y + 64), "Debt remaining: %s CR" % Fmt.cr(int(tally.get("debt", 0))), HORIZONTAL_ALIGNMENT_CENTER, view.x, 18, DIM)
		var pulse := 0.5 + 0.5 * sin(elapsed * 4.0 + wipe_t * 4.0)
		draw_string(_font, Vector2(0, safe.end.y - 30), "TAP TO CONTINUE", HORIZONTAL_ALIGNMENT_CENTER, view.x, 26, Color(CYAN, 0.5 + 0.5 * pulse))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + k * PI / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
