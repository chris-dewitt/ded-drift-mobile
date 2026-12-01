extends RefCounted
## Procedural CRT portraits for terminal NPCs, drawn in vector neon inside a
## scanlined screen. They talk (mouth moves while their line types out), show
## mood (-2 hostile .. +2 friendly) and react to what you just said:
##   angry -> shake    pleased -> sparkles    shocked -> glitch    amused -> "HA"

const Neon := preload("res://game/ui/neon.gd")


static func draw(ci: CanvasItem, rect: Rect2, face: String, color: Color, talking: bool, time: float,
		mood := 0.0, react := "", react_age := 99.0) -> void:
	ci.draw_rect(rect, Color(0.02, 0.025, 0.03))
	# faint grid behind the face
	var gx := rect.position.x
	while gx < rect.end.x:
		ci.draw_line(Vector2(gx, rect.position.y), Vector2(gx, rect.end.y), Color(color, 0.05), 1.0)
		gx += 16.0
	var c := rect.get_center() + Vector2(0, 10)
	var k := clampf(1.0 - react_age / 0.5, 0.0, 1.0)
	if react == "angry":
		c.x += sin(react_age * 70.0) * 7.0 * k
	elif react == "shocked" or fmod(time, 5.3) > 5.1:
		c.x += sin(time * 90.0) * (6.0 if react == "shocked" else 3.0) * maxf(k, 0.3)
	var mouth := (0.5 + 0.5 * sin(time * 22.0)) if talking else 0.0
	match face:
		"gary":
			_gary(ci, c, color, mouth, time, mood)
		"tk9":
			_tk9(ci, c, color, mouth, time, mood)
		"kress":
			_kress(ci, c, color, mouth, time, mood)
		"mira":
			_mira(ci, c, color, mouth, time, mood)
		"felix":
			_felix(ci, c, color, mouth, time, mood)
	# reactions on top
	if react == "pleased" and react_age < 0.9:
		for i in 5:
			var a := i * TAU / 5.0 + react_age * 3.0
			var p := c + Vector2.from_angle(a) * (60.0 + react_age * 30.0)
			_sparkle(ci, p, 5.0 * (1.0 - react_age / 0.9), Color(1, 1, 0.7))
	elif react == "amused" and react_age < 1.0:
		ci.draw_string(ThemeDB.fallback_font, c + Vector2(40, -60 - react_age * 30.0), "HA", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 20, Color(color, 1.0 - react_age))
	elif react == "shocked" and react_age < 0.6:
		for i in 4:
			var gy := rect.position.y + fposmod(time * 900.0 + i * 47.0, rect.size.y)
			ci.draw_rect(Rect2(rect.position.x, gy, rect.size.x, 3.0), Color(color, 0.35))
	var y := rect.position.y
	while y < rect.end.y:
		ci.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, 0.35), 1.0)
		y += 3.0
	ci.draw_rect(rect, Color(color, 0.12), false, 8.0)
	ci.draw_rect(rect, color, false, 2.0)


static func _sparkle(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	ci.draw_line(p + Vector2(-s, 0), p + Vector2(s, 0), col, 1.5)
	ci.draw_line(p + Vector2(0, -s), p + Vector2(0, s), col, 1.5)


static func _ellipse(c: Vector2, rx: float, ry: float, n := 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## A mouth that smiles (mood > 0) or frowns (mood < 0), opening while talking.
static func _mouth(ci: CanvasItem, c: Vector2, w: float, col: Color, mood: float, open: float) -> void:
	if open > 0.05:
		var o := _ellipse(c, w * 0.8, 1.0 + open * 7.0, 16)
		ci.draw_colored_polygon(o, Color(0, 0, 0))
		ci.draw_polyline(o, col, 1.5)
		return
	var curve := mood * 2.2
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-w, -curve * 0.6), c + Vector2(-w * 0.4, curve * 0.5),
		c + Vector2(w * 0.4, curve * 0.5), c + Vector2(w, -curve * 0.6)]), col, 1.6)


## Eyebrows: angry tilt inward-down at low mood, raised at high mood.
static func _brows(ci: CanvasItem, c: Vector2, col: Color, mood: float, spread := 18.0, y := -16.0) -> void:
	var tilt := -mood * 2.5
	for sx in [-1.0, 1.0]:
		var inner := c + Vector2(6.0 * sx, y + tilt)
		var outer := c + Vector2((spread + 8.0) * sx, y - tilt * 0.4 - maxf(0.0, mood) * 1.5)
		ci.draw_line(inner, outer, col, 2.5)


static func _gary(ci: CanvasItem, c: Vector2, col: Color, mouth: float, time: float, mood: float) -> void:
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-80, 85), c + Vector2(-50, 55), c + Vector2(50, 55), c + Vector2(80, 85)]), col, 2.0)
	Neon.body(ci, _ellipse(c, 48, 54), col, Color(0.06, 0.05, 0.04), 2.0)
	# union cap
	Neon.body(ci, PackedVector2Array([c + Vector2(-50, -28), c + Vector2(-44, -62), c + Vector2(44, -62), c + Vector2(50, -28), c + Vector2(-50, -28)]), col, Color(0.12, 0.08, 0.03), 2.0)
	Neon.line(ci, c + Vector2(-50, -28), c + Vector2(70, -24), col, 2.0)
	ci.draw_string(ThemeDB.fallback_font, c + Vector2(-16, -38), "404", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
	_brows(ci, c, col, mood)
	var blink := fmod(time, 4.0) > 3.85
	for sx in [-1.0, 1.0]:
		var e := c + Vector2(18 * sx, -6)
		if blink:
			ci.draw_line(e + Vector2(-7, 0), e + Vector2(7, 0), col, 2.0)
		else:
			Neon.glow_dot(ci, e, 3.0, col)
	# five o'clock shadow
	for i in 9:
		ci.draw_circle(c + Vector2(-24 + i * 6, 40 + (i % 2) * 3), 0.9, Color(col, 0.35))
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-22, 22), c + Vector2(-8, 14), c + Vector2(0, 17), c + Vector2(8, 14), c + Vector2(22, 22)]), col, 3.0)
	_mouth(ci, c + Vector2(0, 31), 10.0, col, mood, mouth)


static func _tk9(ci: CanvasItem, c: Vector2, col: Color, mouth: float, time: float, mood: float) -> void:
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-70, 85), c + Vector2(-40, 60), c + Vector2(40, 60), c + Vector2(70, 85)]), col, 2.0)
	var head := PackedVector2Array([c + Vector2(-46, -50), c + Vector2(46, -50), c + Vector2(52, 40), c + Vector2(-52, 40), c + Vector2(-46, -50)])
	Neon.body(ci, head, col, Color(0.03, 0.06, 0.07), 2.0)
	Neon.line(ci, c + Vector2(0, -50), c + Vector2(0, -74), col, 1.5)
	Neon.glow_dot(ci, c + Vector2(0, -76), 3.0, Color(1.0, 0.3, 0.3) if int(time * 2.0) % 2 == 0 else col)
	# rivets
	for p in [Vector2(-40, -42), Vector2(40, -42), Vector2(-44, 32), Vector2(44, 32)]:
		ci.draw_circle(c + p, 2.0, Color(col, 0.6))
	ci.draw_rect(Rect2(c + Vector2(-36, -20), Vector2(72, 16)), Color(0, 0, 0))
	ci.draw_rect(Rect2(c + Vector2(-36, -20), Vector2(72, 16)), col, false, 1.5)
	# eye colour = mood: red hostile, amber neutral, green friendly
	var eye := Color(1.0, 0.3, 0.3).lerp(Color(1.0, 0.75, 0.25), clampf(mood + 2.0, 0.0, 2.0) / 2.0)
	if mood > 0.0:
		eye = Color(1.0, 0.75, 0.25).lerp(Color(0.4, 1.0, 0.5), mood / 2.0)
	var eye_x := sin(time * (2.2 if mood > -1.0 else 6.0)) * 28.0
	Neon.glow_dot(ci, c + Vector2(eye_x, -12), 5.0, eye)
	for k in 4:
		var w := 30.0 if mouth <= 0.0 else 16.0 + mouth * 24.0 * (1.0 if k % 2 == 0 else 0.6)
		ci.draw_line(c + Vector2(-w * 0.5, 14 + k * 6), c + Vector2(w * 0.5, 14 + k * 6), Color(col, 0.9), 2.0)
	ci.draw_string(ThemeDB.fallback_font, c + Vector2(-46, 56), "TK-9", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col, 0.7))


static func _kress(ci: CanvasItem, c: Vector2, col: Color, mouth: float, time: float, mood: float) -> void:
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-78, 85), c + Vector2(-30, 58), c + Vector2(0, 75), c + Vector2(30, 58), c + Vector2(78, 85)]), col, 2.0)
	Neon.body(ci, _ellipse(c + Vector2(0, 4), 36, 56), col, Color(0.06, 0.03, 0.05), 2.0)
	Neon.line(ci, c + Vector2(-64, -36), c + Vector2(64, -40), col, 2.5)
	Neon.body(ci, PackedVector2Array([c + Vector2(-38, -37), c + Vector2(-30, -72), c + Vector2(0, -64), c + Vector2(30, -72), c + Vector2(38, -39), c + Vector2(-38, -37)]), col, Color(0.08, 0.03, 0.06), 2.0)
	_brows(ci, c, col, mood, 14.0, -18.0)
	for sx in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(14 * sx - 8, -8), c + Vector2(14 * sx + 8, -10), col, 2.5)
	# lipstick smirk that grows with mood
	var smirk := 2.0 + mood * 2.0
	var m := PackedVector2Array([c + Vector2(-14, 30), c + Vector2(2, 32 + mouth * 6.0), c + Vector2(16, 30 - smirk)])
	Neon.polyline(ci, m, col, 2.0)
	var tip := c + Vector2(34, 32)
	ci.draw_line(c + Vector2(14, 28), tip, Color(0.9, 0.9, 0.9), 3.0)
	Neon.glow_dot(ci, tip, 2.5, Color(1.0, 0.45, 0.1) if fmod(time, 1.7) > 0.4 else Color(1.0, 0.8, 0.3))
	for k in 3:
		var t := fmod(time * 0.6 + k * 0.33, 1.0)
		var p := tip + Vector2(sin(t * 9.0 + k) * 8.0, -t * 60.0)
		ci.draw_circle(p, 3.0 + t * 6.0, Color(0.8, 0.8, 0.9, 0.18 * (1.0 - t)))


static func _mira(ci: CanvasItem, c: Vector2, col: Color, mouth: float, time: float, mood: float) -> void:
	# scrubs collar + stethoscope
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-78, 85), c + Vector2(-34, 58), c + Vector2(0, 72), c + Vector2(34, 58), c + Vector2(78, 85)]), col, 2.0)
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-26, 60), c + Vector2(-20, 80), c + Vector2(0, 86), c + Vector2(20, 80), c + Vector2(26, 60)]), Color(0.75, 0.8, 0.85), 1.5)
	ci.draw_circle(c + Vector2(0, 88), 4.0, Color(0.75, 0.8, 0.85))
	Neon.body(ci, _ellipse(c, 40, 52), col, Color(0.04, 0.06, 0.05), 2.0)
	# hair bun with a pencil through it
	Neon.body(ci, _ellipse(c + Vector2(0, -56), 18, 13), col, Color(0.05, 0.09, 0.06), 1.6)
	ci.draw_line(c + Vector2(-24, -66), c + Vector2(22, -46), Color(1.0, 0.85, 0.3), 2.0)
	_brows(ci, c, col, mood, 14.0, -20.0)
	# round glasses
	for sx in [-1.0, 1.0]:
		var e := c + Vector2(16 * sx, -6)
		Neon.ring(ci, e, 10.0, Color(col, 0.9), 1.2, 20)
		Neon.glow_dot(ci, e, 2.5, col)
	ci.draw_line(c + Vector2(-6, -6), c + Vector2(6, -6), col, 1.2)
	_mouth(ci, c + Vector2(0, 28), 9.0, col, mood, mouth)


static func _felix(ci: CanvasItem, c: Vector2, col: Color, mouth: float, time: float, mood: float) -> void:
	Neon.polyline(ci, PackedVector2Array([c + Vector2(-70, 85), c + Vector2(-40, 58), c + Vector2(40, 58), c + Vector2(70, 85)]), col, 2.0)
	var jitter := Vector2(sin(time * 37.0), cos(time * 41.0)) * (1.5 - mood * 0.5)
	var h := c + jitter
	Neon.body(ci, _ellipse(h, 38, 50), col, Color(0.07, 0.065, 0.03), 2.0)
	# beanie
	Neon.body(ci, PackedVector2Array([h + Vector2(-40, -26), h + Vector2(-32, -60), h + Vector2(32, -60), h + Vector2(40, -26), h + Vector2(-40, -26)]), col, Color(0.14, 0.12, 0.04), 2.0)
	for i in 6:
		ci.draw_line(h + Vector2(-34 + i * 13, -58), h + Vector2(-36 + i * 13, -28), Color(col, 0.3), 1.0)
	# darting eyes
	var dart := sin(time * 7.0) * 6.0 * (1.0 - clampf(mood, 0.0, 2.0) * 0.4)
	for sx in [-1.0, 1.0]:
		var e := h + Vector2(15 * sx, -8)
		ci.draw_circle(e, 7.0, Color(0.95, 0.95, 0.85))
		ci.draw_circle(e + Vector2(dart, 0), 2.8, Color(0, 0, 0))
	_brows(ci, h, col, mood - 1.0, 14.0, -22.0)
	# wobbly mouth
	if mouth > 0.05:
		_mouth(ci, h + Vector2(0, 26), 9.0, col, mood, mouth)
	else:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(h + Vector2(-12 + i * 4, 26 + sin(time * 20.0 + i) * 1.5 - mood * (1.0 if i in [0, 6] else 0.0)))
		Neon.polyline(ci, pts, col, 1.6)
	# sweat drops (fewer as he calms down)
	var drops := 3 - int(clampf(mood + 1.0, 0.0, 3.0))
	for i in drops:
		var t := fmod(time * 0.8 + i * 0.37, 1.0)
		var p := h + Vector2(34 + i * 4, -30 + t * 40.0)
		ci.draw_circle(p, 2.5, Color(0.5, 0.8, 1.0, 1.0 - t))
