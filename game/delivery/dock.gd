extends Node2D
## Delivery dock: the hand-off between flight and the delivery tunnel.
##   APPROACH  steer (left thumb, up/down) through approach rings for bonus credits
##   ALIGN     tap ALIGN when the gauge needle is centred
##   BURN      hold BURN ~1.2 s for the retro burn
##   DOCKED    clamps lock, landing graded SILK / FIRM / ROUGH, tap to enter the tunnel

const ShipArt := preload("res://game/flight/ship_art.gd")
const Neon := preload("res://game/ui/neon.gd")
const Backdrop := preload("res://game/flight/backdrop.gd")
const CrtOverlay := preload("res://game/ui/crt_overlay.gd")
const Screen := preload("res://game/ui/screen.gd")
const BaxLines := preload("res://game/bax/bax_lines.gd")
const Fmt := preload("res://game/core/fmt.gd")

enum Stage { APPROACH, ALIGN, BURN, DOCKED }

const CORRIDOR_SCENE := "res://game/delivery/corridor.tscn"
const APPROACH_TIME := 9.0
const RING_BONUS := 250
const BURN_TARGET := 1.2
const ALIGN_TIMEOUT := 7.0

const AMBER := Color(1.0, 0.70, 0.28)
const CYAN := Color(0.25, 0.92, 0.86)
const RED := Color(1.0, 0.30, 0.26)
const DIM := Color(0.55, 0.60, 0.68)
const WHITE := Color(1, 1, 1)
const GREEN := Color(0.4, 1.0, 0.5)

const BAX_GRADE := {
	"SILK": ["SILK landing! Not a scratch! Somebody write this down!", "Smooth as butter. Expensive butter. SILK!",
		"That's a SILK dock, mate. Dock control's never seen us so polite."],
	"FIRM": ["FIRM. Solid. Like a handshake from a nervous accountant.", "Firm landing. No complaints. Well. Minor ones.",
		"That'll do. Clamps are on, paint's mostly still there."],
	"ROUGH": ["ROUGH. We parked like we stole it. We sort of did.", "Ouch. Dock control's writing us up. Again.",
		"That landing's going on our insurance. We don't have insurance. Even better."],
}
const DOCK_CONTROL := {
	"SILK": "DOCK CONTROL: Beautiful approach, courier. Have you considered a career in being employed?",
	"FIRM": "DOCK CONTROL: Acceptable. Please proceed to the delivery wing. Do not touch the art.",
	"ROUGH": "DOCK CONTROL: We felt that in accounting. Damages added to your file.",
}

var run: Node
var audio: Node
var stage: Stage = Stage.APPROACH
var t := 0.0
var stage_t := 0.0
var ship_y := 0.0
var ship_vy := 0.0
var rings: Array = []  # {x: float (world offset), y: float, hit: bool}
var rings_hit := 0
var needle := 0.0
var align_offset := 1.0
var burn_held := false
var burn_time := 0.0
var grade := "ROUGH"
var bax_line := ""
var control_line := ""
var debug_target_y := -1.0  # test / autopilot hook

var _touches := {}  # index -> role
var _target_y := 0.0
var _align_rect := Rect2()
var _burn_rect := Rect2()
var _font: Font
var _backdrop := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	run = get_node("/root/RunState")
	audio = get_node_or_null("/root/Audio")
	_font = ThemeDB.fallback_font
	_rng.randomize()
	_backdrop = Backdrop.generate(5, Rect2(0, 0, 3600, 2100))
	var view := get_viewport_rect().size
	ship_y = view.y * 0.5
	_target_y = ship_y
	for i in 5:
		rings.append({"x": 700.0 + i * 520.0, "y": view.y * _rng.randf_range(0.28, 0.72), "hit": false})
	add_child(CrtOverlay.new())
	if audio != null:
		audio.set_mood("calm")
		audio.set_hull(100.0)
	bax_line = "Delivery dock, mate. Fly the rings for a tip, then park her gentle."


func _process(delta: float) -> void:
	t += delta
	stage_t += delta
	var view := get_viewport_rect().size
	match stage:
		Stage.APPROACH:
			var target := debug_target_y if debug_target_y >= 0.0 else _target_y
			ship_vy = move_toward(ship_vy, clampf((target - ship_y) * 4.0, -420.0, 420.0), 1600.0 * delta)
			ship_y = clampf(ship_y + ship_vy * delta, view.y * 0.18, view.y * 0.82)
			var ship_x := view.x * 0.25
			for r in rings:
				var rx: float = float(r["x"]) - _scroll() + view.x * 0.25
				if not r["hit"] and absf(rx - ship_x) < 14.0 and absf(float(r["y"]) - ship_y) < 62.0:
					r["hit"] = true
					rings_hit += 1
					_sfx("pickup", 0.0, 1.0 + rings_hit * 0.08)
			if stage_t >= APPROACH_TIME:
				_enter(Stage.ALIGN)
				run.dock_bonus = rings_hit * RING_BONUS
				bax_line = "Rings: %d of 5. Now tap ALIGN when the needle's centred." % rings_hit
				_sfx("jump_ready")
		Stage.ALIGN:
			needle = sin(stage_t * 2.6) * (1.0 + stage_t * 0.05)
			ship_y = move_toward(ship_y, view.y * 0.5, 200.0 * delta)
			if stage_t > ALIGN_TIMEOUT:
				press_align()  # dithered too long: rough alignment
		Stage.BURN:
			if burn_held:
				burn_time += delta
			elif burn_time > 0.0:
				_finish_burn()
			if burn_time > BURN_TARGET * 2.2:
				_finish_burn()
		Stage.DOCKED:
			pass
	queue_redraw()


func _scroll() -> float:
	return minf(stage_t if stage == Stage.APPROACH else APPROACH_TIME, APPROACH_TIME) * 310.0


func _enter(s: Stage) -> void:
	stage = s
	stage_t = 0.0


func press_align() -> void:
	if stage != Stage.ALIGN:
		return
	align_offset = absf(needle)
	_enter(Stage.BURN)
	burn_time = 0.0
	bax_line = "Aligned! Now HOLD BURN. Let go at about a second. Gentle."
	_sfx("ui_tap")


func set_burn(held: bool) -> void:
	if stage != Stage.BURN:
		return
	if held and not burn_held:
		_sfx("warp", -10.0, 0.6)
	burn_held = held


func _finish_burn() -> void:
	burn_held = false
	var burn_err := absf(burn_time - BURN_TARGET)
	if align_offset < 0.18 and burn_err < 0.18:
		grade = "SILK"
	elif align_offset < 0.45 and burn_err < 0.40:
		grade = "FIRM"
	else:
		grade = "ROUGH"
	run.dock_grade = grade
	_enter(Stage.DOCKED)
	bax_line = BaxLines.pick(BAX_GRADE[grade])
	control_line = DOCK_CONTROL[grade]
	_sfx("clamp")
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(200 if grade == "ROUGH" else 80)


func go_to_tunnel() -> void:
	get_tree().change_scene_to_file(CORRIDOR_SCENE)


func _sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if audio != null:
		audio.play(sound, volume_db, pitch)


# --- input --------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_press(e.index, e.position)
		else:
			if _touches.get(e.index, "") == "burn":
				set_burn(false)
			_touches.erase(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _touches.get(d.index, "") == "steer":
			_target_y = d.position.y
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k := event as InputEventKey
		if k.keycode == KEY_SPACE:
			if stage == Stage.ALIGN:
				press_align()
			elif stage == Stage.BURN:
				set_burn(true)
			elif stage == Stage.DOCKED and stage_t > 1.0:
				go_to_tunnel()
	elif event is InputEventKey and not event.is_pressed():
		var k := event as InputEventKey
		if k.keycode == KEY_SPACE:
			set_burn(false)


func _press(index: int, pos: Vector2) -> void:
	if stage == Stage.DOCKED:
		if stage_t > 1.0:
			go_to_tunnel()
		return
	if stage == Stage.ALIGN and _align_rect.grow(20.0).has_point(pos):
		press_align()
		_touches[index] = "align"
	elif stage == Stage.BURN and _burn_rect.grow(20.0).has_point(pos):
		set_burn(true)
		_touches[index] = "burn"
	elif pos.x < get_viewport_rect().size.x * 0.5:
		_touches[index] = "steer"
		_target_y = pos.y


# --- drawing --------------------------------------------------------------------------------

func _draw() -> void:
	var view := get_viewport_rect().size
	var safe := Screen.safe_rect(get_viewport())
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.015, 0.018, 0.028))
	Backdrop.draw(self, _backdrop, Vector2(900.0 + _scroll() * 0.3, 900.0), view, t, _font)
	var station_x := view.x * 1.25 - _scroll() * 0.42
	_draw_station(Vector2(station_x, view.y * 0.5), view)
	if stage == Stage.APPROACH:
		for r in rings:
			var rx: float = float(r["x"]) - _scroll() + view.x * 0.25
			if rx < -80.0 or rx > view.x + 80.0:
				continue
			var col := GREEN if r["hit"] else CYAN
			var ry: float = r["y"]
			draw_arc(Vector2(rx, ry), 62.0, PI * 0.5, PI * 1.5, 24, Color(col, 0.9), 4.0, true)
			Neon.ring(self, Vector2(rx, ry), 62.0, Color(col, 0.35), 2.0, 40)
			draw_arc(Vector2(rx, ry), 62.0, -PI * 0.5, PI * 0.5, 24, Color(col, 0.9), 4.0, true)
	var ship_x := view.x * 0.25
	if stage == Stage.DOCKED:
		ship_x = lerpf(view.x * 0.25, view.x * 0.62, clampf(stage_t / 1.2, 0.0, 1.0))
	var tilt := clampf(ship_vy / 900.0, -0.35, 0.35) if stage == Stage.APPROACH else 0.0
	var xf := Transform2D(tilt, Vector2(2.4, 2.4), 0.0, Vector2(ship_x, ship_y))
	ShipArt.draw_courier(self, xf, t, AMBER, stage == Stage.APPROACH, stage == Stage.BURN and burn_held, false)
	if stage == Stage.BURN and burn_held:
		for i in 6:
			var a := _rng.randf_range(-0.4, 0.4)
			draw_line(Vector2(ship_x + 50, ship_y) + Vector2.from_angle(a) * 10.0,
				Vector2(ship_x + 50, ship_y) + Vector2.from_angle(a) * (40.0 + burn_time * 40.0), Color(CYAN, 0.6), 2.0)
	_draw_ui(view, safe)


func _draw_station(c: Vector2, view: Vector2) -> void:
	var body := Rect2(c.x - 140.0, c.y - view.y * 0.62, 900.0, view.y * 1.24)
	draw_rect(body, Color(0.05, 0.055, 0.07))
	draw_rect(body, Color(0.3, 0.32, 0.42, 0.7), false, 3.0)
	for i in 14:
		var y := body.position.y + 30.0 + i * (body.size.y - 60.0) / 14.0
		draw_line(Vector2(body.position.x, y), Vector2(body.end.x, y), Color(0.2, 0.22, 0.3, 0.5), 1.0)
		for k in 8:
			if fmod(i * 0.37 + k * 0.61 + t * 0.03, 1.0) > 0.3:
				draw_rect(Rect2(body.position.x + 160.0 + k * 80.0, y + 6.0, 10.0, 6.0), Color(AMBER, 0.6))
	# docking bay mouth
	var bay := Rect2(c.x - 140.0, c.y - 70.0, 160.0, 140.0)
	draw_rect(bay, Color(0.0, 0.0, 0.0))
	var glow := 0.4 + 0.3 * sin(t * 3.0)
	draw_rect(bay, Color(CYAN, glow), false, 4.0)
	for k in 5:
		var y := bay.position.y + 14.0 + k * 28.0
		draw_line(Vector2(bay.position.x - 40, y), Vector2(bay.position.x - 8, y), Color(AMBER if int(t * 4.0 + k) % 5 == 0 else DIM, 0.8), 3.0)
	# giant sign
	var sign_r := Rect2(c.x + 60.0, c.y - 210.0, 420.0, 90.0)
	draw_rect(sign_r, Color(0.08, 0.02, 0.07))
	draw_rect(sign_r, Color(1.0, 0.28, 0.78, 0.9), false, 3.0)
	draw_string(_font, Vector2(sign_r.position.x, sign_r.position.y + 42), "NOVA SOMA", HORIZONTAL_ALIGNMENT_CENTER,
		sign_r.size.x, 36, Color(1.0, 0.28, 0.78))
	draw_string(_font, Vector2(sign_r.position.x, sign_r.position.y + 74), "DELIVERY WING · NO LOITERING", HORIZONTAL_ALIGNMENT_CENTER,
		sign_r.size.x, 16, WHITE)


func _draw_ui(view: Vector2, safe: Rect2) -> void:
	var title := {Stage.APPROACH: "APPROACH // fly the rings", Stage.ALIGN: "ALIGN // tap when centred",
		Stage.BURN: "RETRO BURN // hold ~1.2 s", Stage.DOCKED: "DOCKED"}
	draw_rect(Rect2(0, 0, view.x, safe.position.y + 44.0), Color(0, 0, 0, 0.6))
	draw_string(_font, Vector2(safe.position.x + 16, safe.position.y + 30), String(title[stage]), HORIZONTAL_ALIGNMENT_LEFT,
		-1, 22, AMBER)
	draw_string(_font, Vector2(safe.end.x - 260, safe.position.y + 30), "RINGS %d/5   +%s CR" % [rings_hit,
		Fmt.cr(rings_hit * RING_BONUS)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CYAN)
	# Bax
	if bax_line != "":
		var box := Rect2(safe.position.x + 16.0, safe.position.y + 56.0, minf(560.0, safe.size.x * 0.5), 66.0)
		draw_rect(box, Color(0, 0, 0, 0.7))
		draw_rect(box, AMBER, false, 1.5)
		draw_string(_font, box.position + Vector2(10, 20), "BAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
		draw_multiline_string(_font, box.position + Vector2(52, 20), bax_line, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 62.0,
			16, 3, WHITE)
	if stage == Stage.APPROACH and stage_t < 3.0:
		draw_string(_font, Vector2(0, safe.end.y - 40), "LEFT THUMB: drag up / down to steer through the rings",
			HORIZONTAL_ALIGNMENT_CENTER, view.x, 20, Color(CYAN, 0.8))
	if stage == Stage.ALIGN or stage == Stage.BURN:
		var g := Rect2(view.x * 0.3, safe.end.y - 170.0, view.x * 0.4, 26.0)
		draw_rect(g, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(g.get_center().x - g.size.x * 0.09, g.position.y, g.size.x * 0.18, g.size.y), Color(GREEN, 0.25))
		draw_rect(g, CYAN, false, 1.5)
		var nx := g.get_center().x + clampf(needle if stage == Stage.ALIGN else align_offset, -1.2, 1.2) * g.size.x * 0.5
		draw_line(Vector2(nx, g.position.y - 8), Vector2(nx, g.end.y + 8), AMBER, 4.0)
	_align_rect = Rect2(safe.end.x - 260.0, safe.end.y - 190.0, 220.0, 120.0)
	_burn_rect = _align_rect
	if stage == Stage.ALIGN:
		_button(_align_rect, "ALIGN", CYAN, false)
	elif stage == Stage.BURN:
		_button(_burn_rect, "HOLD BURN", AMBER, burn_held)
		var fill := clampf(burn_time / (BURN_TARGET * 2.0), 0.0, 1.0)
		var bar := Rect2(_burn_rect.position.x, _burn_rect.end.y + 8.0, _burn_rect.size.x, 10.0)
		draw_rect(bar, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bar.position.x + bar.size.x * 0.5 - bar.size.x * 0.06, bar.position.y, bar.size.x * 0.12, bar.size.y), Color(GREEN, 0.4))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), AMBER)
	elif stage == Stage.DOCKED:
		var col := GREEN if grade == "SILK" else (AMBER if grade == "FIRM" else RED)
		var k := clampf(stage_t / 0.25, 0.0, 1.0)
		var sc := lerpf(2.5, 1.0, k * k)
		draw_set_transform(Vector2(view.x * 0.5, view.y * 0.42), -0.12, Vector2(sc, sc))
		draw_rect(Rect2(-170, -50, 340, 100), Color(col, 0.12))
		draw_rect(Rect2(-170, -50, 340, 100), Color(col, k), false, 6.0)
		draw_string(_font, Vector2(-170, 22), grade, HORIZONTAL_ALIGNMENT_CENTER, 340, 64, Color(col, k))
		draw_set_transform(Vector2.ZERO)
		draw_multiline_string(_font, Vector2(view.x * 0.2, view.y * 0.62), control_line, HORIZONTAL_ALIGNMENT_CENTER,
			view.x * 0.6, 18, 3, CYAN)
		if stage_t > 1.0:
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			draw_string(_font, Vector2(0, safe.end.y - 30), "TAP TO ENTER THE DELIVERY TUNNEL", HORIZONTAL_ALIGNMENT_CENTER,
				view.x, 26, Color(CYAN, 0.5 + 0.5 * pulse))


func _button(r: Rect2, label: String, col: Color, held: bool) -> void:
	draw_rect(r, Color(0, 0, 0, 0.6))
	draw_rect(r, Color(col, 0.35 if held else 0.12))
	draw_rect(r, col, false, 3.0)
	draw_string(_font, Vector2(r.position.x, r.get_center().y + 10), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28,
		WHITE if held else col)
