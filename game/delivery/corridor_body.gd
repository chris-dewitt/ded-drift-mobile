extends RefCounted
## Courier platformer kinematics for the delivery tunnels. Hand-rolled (not
## the flight physics): momentum run with skid, sprint after a sustained run,
## variable-height jump (hold for height, tap for a hop), coyote time, jump
## buffering, ladders, one-way catwalks. Pure logic over a tile query object,
## so tests and the CI bot can drive it without a scene.
##
## The tile query must provide: solid(cx, cy) -> bool, oneway(cx, cy) -> bool,
## ladder(cx, cy) -> bool, and TILE (pixels).

const W := 26.0
const H := 50.0
const RUN_SPEED := 300.0
const SPRINT_SPEED := 430.0
const SPRINT_CHARGE := 0.6  # seconds at full run before sprint unlocks
const GROUND_ACCEL := 2300.0
const AIR_ACCEL := 1500.0
const SKID := 2900.0
const GRAVITY_HOLD := 2400.0
const GRAVITY_FALL := 4300.0
const MAX_FALL := 950.0
const JUMP_VELOCITY := 900.0
const SPRING_VELOCITY := 1500.0
const COYOTE := 0.10
const BUFFER := 0.13
const CLIMB_SPEED := 190.0

var pos := Vector2.ZERO  # centre of the feet
var vel := Vector2.ZERO
var on_ground := false
var on_ladder := false
var facing := 1.0
var sprinting := false
var speed_boost := 1.0  # Stim Soles
var jump_boost := 1.0
var _coyote := 0.0
var _buffer := 0.0
var _charge := 0.0
var _jumping := false  # rising from a held jump (light gravity)
var _spring := false  # spring launches ignore jump-cut gravity


func rect() -> Rect2:
	return Rect2(pos.x - W * 0.5, pos.y - H, W, H)


## Events from one step: "landed", "jumped", "bump" (with "bump_cell"), "skid".
func step(dt: float, move: Vector2, jump_pressed: bool, jump_held: bool, sprint_held: bool, tiles) -> Dictionary:
	var ev := {"landed": false, "jumped": false, "bump": false, "bump_cell": Vector2i.ZERO, "skid": false}
	var t: float = tiles.TILE
	_buffer = BUFFER if jump_pressed else maxf(0.0, _buffer - dt)
	_coyote = COYOTE if on_ground else maxf(0.0, _coyote - dt)

	# ladders: grab when pressing up/down over a ladder tile
	var cx := int(floor(pos.x / t))
	var mid_cy := int(floor((pos.y - H * 0.5) / t))
	var touching_ladder: bool = tiles.ladder(cx, mid_cy) or tiles.ladder(cx, int(floor((pos.y + 2.0) / t)))
	if touching_ladder and absf(move.y) > 0.5 and not on_ladder:
		on_ladder = true
		pos.x = (cx + 0.5) * t
	if on_ladder and _buffer > 0.0:
		# jump off the ladder
		on_ladder = false
		vel.y = -JUMP_VELOCITY * 0.85 * jump_boost
		_buffer = 0.0
		_jumping = true
		ev["jumped"] = true
	elif on_ladder and not touching_ladder:
		on_ladder = false
	if on_ladder:
		vel.x = 0.0
		vel.y = move.y * CLIMB_SPEED
		_move_y(vel.y * dt, tiles, ev)
		return ev

	# horizontal: momentum, skid, sprint charge
	var target := move.x * RUN_SPEED * speed_boost
	if absf(move.x) > 0.6 and on_ground and absf(vel.x) >= RUN_SPEED * 0.95 * speed_boost:
		_charge += dt
	elif absf(move.x) < 0.3 or signf(move.x) != signf(vel.x):
		_charge = 0.0
	sprinting = sprint_held and _charge >= SPRINT_CHARGE
	if sprinting:
		target = signf(move.x) * SPRINT_SPEED * speed_boost
	var accel := GROUND_ACCEL if on_ground else AIR_ACCEL
	if absf(move.x) > 0.1:
		facing = signf(move.x)
		if on_ground and signf(vel.x) != 0.0 and signf(vel.x) != signf(move.x) and absf(vel.x) > 120.0:
			vel.x = move_toward(vel.x, target, SKID * dt)
			ev["skid"] = true
		else:
			vel.x = move_toward(vel.x, target, accel * dt)
	elif on_ground:
		vel.x = move_toward(vel.x, 0.0, SKID * dt)

	# jump (buffered + coyote)
	if _buffer > 0.0 and _coyote > 0.0:
		vel.y = -JUMP_VELOCITY * jump_boost
		_buffer = 0.0
		_coyote = 0.0
		_jumping = true
		_spring = false
		on_ground = false
		ev["jumped"] = true
	if _jumping and (not jump_held or vel.y >= 0.0):
		_jumping = false
	var g := GRAVITY_HOLD if (_jumping or _spring) else GRAVITY_FALL
	if vel.y >= 0.0:
		_spring = false
	vel.y = minf(vel.y + g * dt, MAX_FALL)

	_move_x(vel.x * dt, tiles)
	var was_ground := on_ground
	on_ground = false
	_move_y(vel.y * dt, tiles, ev)
	if on_ground and not was_ground:
		ev["landed"] = true
	return ev


func launch_spring() -> void:
	vel.y = -SPRING_VELOCITY
	_spring = true
	_jumping = false
	on_ground = false


func bounce(strength := 650.0) -> void:
	vel.y = -strength
	_spring = true
	on_ground = false


func _move_x(dx: float, tiles) -> void:
	if dx == 0.0:
		return
	var t: float = tiles.TILE
	pos.x += dx
	var r := rect()
	var top := int(floor((r.position.y + 1.0) / t))
	var bottom := int(floor((r.end.y - 1.0) / t))
	if dx > 0.0:
		var col := int(floor(r.end.x / t))
		for cy in range(top, bottom + 1):
			if tiles.solid(col, cy):
				pos.x = col * t - W * 0.5 - 0.01
				vel.x = 0.0
				return
	else:
		var col := int(floor(r.position.x / t))
		for cy in range(top, bottom + 1):
			if tiles.solid(col, cy):
				pos.x = (col + 1) * t + W * 0.5 + 0.01
				vel.x = 0.0
				return


func _move_y(dy: float, tiles, ev: Dictionary) -> void:
	var t: float = tiles.TILE
	var old_feet := pos.y
	pos.y += dy
	var r := rect()
	var left := int(floor((r.position.x + 1.0) / t))
	var right := int(floor((r.end.x - 1.0) / t))
	if dy > 0.0:
		var row := int(floor(pos.y / t))
		for cx in range(left, right + 1):
			var land: bool = tiles.solid(cx, row) or (tiles.oneway(cx, row) and old_feet <= row * t + 0.5)
			if land:
				pos.y = row * t
				vel.y = 0.0
				on_ground = true
				if on_ladder:
					on_ladder = false
				return
	elif dy < 0.0:
		var row := int(floor(r.position.y / t))
		for cx in range(left, right + 1):
			if tiles.solid(cx, row):
				pos.y = (row + 1) * t + H
				vel.y = 0.0
				_jumping = false
				ev["bump"] = true
				ev["bump_cell"] = Vector2i(int(floor(pos.x / t)), row)
				return
