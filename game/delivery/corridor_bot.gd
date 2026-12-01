extends RefCounted
## A scripted courier that plays the delivery tunnel: runs right with sprint,
## jumps walls, gaps, spikes, drones and active vents, waits out live lasers,
## and backs off for a running jump if it gets stuck. Used by CI (every room
## must be finishable) and by the Android autopilot.

var _stuck_t := 0.0
var _last_x := 0.0
var _backoff := 0.0


## Returns {"move": Vector2, "jump_press": bool, "jump_held": bool, "sprint": bool}.
func think(c, dt: float) -> Dictionary:
	var p = c.player
	var t: float = c.TILE
	var cx := int(floor(p.pos.x / t))
	var row := int(floor((p.pos.y - 1.0) / t))  # the tile row the feet are in
	var out := {"move": Vector2(1, 0), "jump_press": false, "jump_held": not p.on_ground, "sprint": true}

	if absf(p.pos.x - _last_x) < 1.0 and p.on_ground:
		_stuck_t += dt
	else:
		_stuck_t = 0.0
	_last_x = p.pos.x
	if _backoff > 0.0:
		_backoff -= dt
		out["move"] = Vector2(-1, 0)
		out["sprint"] = false
		return out
	if _stuck_t > 0.6:
		_stuck_t = 0.0
		_backoff = 0.35
		return out

	# overshot the exit (e.g. jumped past it off a catwalk): walk back to it
	var exit_x: float = (float(c.exit_cell.x) + 0.5) * t
	if p.pos.x > exit_x + t:
		out["move"] = Vector2(-1, 0)
		out["jump_held"] = false
		return out

	# wait out a live laser or vent just ahead
	for dx in [1, 2]:
		if c.laser_active_at(cx + dx) or c.vent_active_at(cx + dx):
			if p.on_ground:
				out["move"] = Vector2.ZERO
				out["jump_held"] = false
				return out

	if not p.on_ground:
		return out
	var wall: bool = c.is_solid(cx + 1, row) or c.is_solid(cx + 1, row - 1)
	var gap: bool = not c.is_floor(cx + 1, row + 1) and not c.is_floor(cx + 2, row + 1)
	var spikes: bool = c.is_spike(cx + 1, row) or c.is_spike(cx + 2, row)
	var drone: bool = c.drone_ahead(p.pos, 2.6 * t)
	if wall or gap or spikes or drone:
		out["jump_press"] = true
		out["jump_held"] = true
	return out
