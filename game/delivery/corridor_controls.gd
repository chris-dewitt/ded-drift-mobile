extends Control
## Touch controls for the delivery tunnel (virtual buttons, per Chris):
##   left half: floating MOVE stick (left/right run, up/down ladders)
##   right: JUMP (hold for height), SPRINT (hold), ACTION (talk / interact)
##   top-right: PAUSE
## Keyboard fallback: A/D or arrows move, W/S ladders, Space jump, Shift sprint,
## E action, Esc pause. The CI bot drives the debug_* hooks.

const Screen := preload("res://game/ui/screen.gd")
const STICK_RADIUS := 80.0
const CYAN := Color(0.25, 0.92, 0.86)
const AMBER := Color(1.0, 0.70, 0.28)
const MAGENTA := Color(1.0, 0.28, 0.78)

var corridor  # the corridor scene (untyped to avoid a preload cycle)
var debug_move := Vector2.ZERO
var debug_jump_held := false
var debug_sprint := false
var _debug_jump_press := false

var _touches := {}  # index -> {"role", "start", "pos"}
var _jump_press := false
var _action := false
var _pause := false
var _tap := false
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func layout() -> Dictionary:
	var s := Screen.safe_rect(get_viewport())
	return {
		"jump": [Vector2(s.end.x - 115.0, s.end.y - 110.0), 76.0],
		"sprint": [Vector2(s.end.x - 280.0, s.end.y - 78.0), 52.0],
		"action": [Vector2(s.end.x - 115.0, s.end.y - 280.0), 54.0],
		"pause": Rect2(s.end.x - 96.0, s.position.y + 8.0, 84.0, 52.0),
		"stick_zone": Rect2(s.position.x, s.position.y + 120.0, s.size.x * 0.5, s.size.y - 120.0),
		"stick_hint": Vector2(s.position.x + 160.0, s.end.y - 140.0),
	}


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_press(t.index, t.position)
		else:
			_touches.erase(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _touches.has(d.index):
			var info: Dictionary = _touches[d.index]
			info["pos"] = d.position
			if info["role"] == "stick":
				var start: Vector2 = info["start"]
				var off := d.position - start
				if off.length() > STICK_RADIUS:
					info["start"] = d.position - off.normalized() * STICK_RADIUS
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := event as InputEventKey
		match k.physical_keycode:
			KEY_SPACE, KEY_W, KEY_UP:
				if k.physical_keycode == KEY_SPACE:
					_jump_press = true
				_tap = true
			KEY_E:
				_action = true
			KEY_ESCAPE, KEY_P:
				_pause = true


func _press(index: int, pos: Vector2) -> void:
	_tap = true
	var role := "none"
	var lay := layout()
	var pause_rect: Rect2 = lay["pause"]
	var zone: Rect2 = lay["stick_zone"]
	if pause_rect.grow(12.0).has_point(pos):
		role = "pause"
		_pause = true
	elif _hit(lay["jump"], pos):
		role = "jump"
		_jump_press = true
	elif _hit(lay["sprint"], pos):
		role = "sprint"
	elif _hit(lay["action"], pos):
		role = "action"
		_action = true
	elif zone.has_point(pos):
		role = "stick"
	_touches[index] = {"role": role, "start": pos, "pos": pos}


func _hit(spec: Array, pos: Vector2) -> bool:
	var c: Vector2 = spec[0]
	var r: float = spec[1]
	return pos.distance_to(c) < r * 1.3


func _role_held(role: String) -> bool:
	for info in _touches.values():
		if info["role"] == role:
			return true
	return false


func move_vector() -> Vector2:
	if debug_move != Vector2.ZERO:
		return debug_move
	for info in _touches.values():
		if info["role"] == "stick":
			var off: Vector2 = info["pos"] - info["start"]
			var v := (off / STICK_RADIUS).limit_length(1.0)
			# a little deadzone, and full speed from 60% deflection
			return Vector2(clampf(v.x / 0.6, -1.0, 1.0) if absf(v.x) > 0.18 else 0.0,
				clampf(v.y / 0.6, -1.0, 1.0) if absf(v.y) > 0.35 else 0.0)
	var k := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		k.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		k.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		k.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		k.y += 1.0
	return k


func jump_held() -> bool:
	return debug_jump_held or _role_held("jump") or Input.is_physical_key_pressed(KEY_SPACE)


func sprint_held() -> bool:
	return debug_sprint or _role_held("sprint") or Input.is_physical_key_pressed(KEY_SHIFT)


func consume_jump_press() -> bool:
	var j := _jump_press or _debug_jump_press
	_jump_press = false
	_debug_jump_press = false
	return j


func press_jump_for_bot() -> void:
	_debug_jump_press = true


func consume_action() -> bool:
	var a := _action
	_action = false
	return a


func consume_pause() -> bool:
	var p := _pause
	_pause = false
	return p


func consume_tap() -> bool:
	var t := _tap
	_tap = false
	return t


func inject_tap() -> void:
	_tap = true


func _draw() -> void:
	if corridor == null:
		return
	var lay := layout()
	var pr: Rect2 = lay["pause"]
	draw_rect(pr, Color(0, 0, 0, 0.45))
	draw_rect(pr, Color(CYAN, 0.8), false, 2.0)
	draw_rect(Rect2(pr.get_center() + Vector2(-11, -12), Vector2(7, 24)), CYAN)
	draw_rect(Rect2(pr.get_center() + Vector2(4, -12), Vector2(7, 24)), CYAN)
	if not corridor.is_playing():
		return
	var drew_stick := false
	for info in _touches.values():
		if info["role"] == "stick":
			var start: Vector2 = info["start"]
			var pos: Vector2 = info["pos"]
			draw_arc(start, STICK_RADIUS, 0.0, TAU, 40, Color(CYAN, 0.5), 2.0, true)
			draw_circle(start + (pos - start).limit_length(STICK_RADIUS), 32.0, Color(CYAN, 0.25))
			drew_stick = true
	if not drew_stick:
		var hint: Vector2 = lay["stick_hint"]
		draw_arc(hint, STICK_RADIUS, 0.0, TAU, 40, Color(CYAN, 0.18), 2.0, true)
		draw_string(_font, hint + Vector2(-STICK_RADIUS, 7), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, STICK_RADIUS * 2.0, 18, Color(CYAN, 0.35))
	_button(lay["jump"], "JUMP", CYAN, _role_held("jump"))
	_button(lay["sprint"], "SPRINT", AMBER, _role_held("sprint"))
	var near: bool = corridor.npc_near()
	_button(lay["action"], "TALK" if near else "ACTION", MAGENTA if near else Color(MAGENTA, 0.45), _role_held("action"))


func _button(spec: Array, label: String, col: Color, held: bool) -> void:
	var c: Vector2 = spec[0]
	var r: float = spec[1]
	draw_circle(c, r, Color(0, 0, 0, 0.55))
	draw_circle(c, r, Color(col, 0.32 if held else 0.08))
	draw_arc(c, r, 0.0, TAU, 44, Color(col, 0.15), 9.0, true)
	draw_arc(c, r, 0.0, TAU, 44, col, 3.0 if held else 2.0, true)
	draw_string(_font, c + Vector2(-r, 7), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, Color(1, 1, 1) if held else col)
