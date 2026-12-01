extends RefCounted
## Ship art for flight: every hull is a filled body with neon trim, panel lines,
## lights and moving parts. All shapes are in local space (nose = +X) and get
## placed with a Transform2D. Called from the flight scene's _draw().

const Neon := preload("res://game/ui/neon.gd")

const AMBER := Color(1.0, 0.70, 0.28)
const CYAN := Color(0.25, 0.92, 0.86)
const MAGENTA := Color(1.0, 0.28, 0.78)
const RED := Color(1.0, 0.30, 0.26)
const GREEN := Color(0.35, 1.0, 0.45)
const WHITE := Color(1, 1, 1)
const RUST := Color(0.55, 0.26, 0.09, 0.85)
const HAZARD := Color(1.0, 0.82, 0.15)


static func _poly(xf: Transform2D, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(xf * p)
	return out


static func _closed(xf: Transform2D, pts: Array) -> PackedVector2Array:
	var out := _poly(xf, pts)
	out.append(out[0])
	return out


static func _mirror(pts: Array) -> Array:
	var out := []
	for i in range(pts.size() - 1, -1, -1):
		var p: Vector2 = pts[i]
		out.append(Vector2(p.x, -p.y))
	return out


# --- the player's rusted courier ------------------------------------------------------------

static func draw_courier(ci: CanvasItem, xf: Transform2D, t: float, trim: Color, thrusting: bool,
		retro: bool, overdrive: bool) -> void:
	var wing := [Vector2(-1, -7), Vector2(-11, -19), Vector2(-17, -19), Vector2(-13, -7)]
	var hull := [Vector2(25, 0), Vector2(15, -5), Vector2(3, -7.5), Vector2(-11, -7.5), Vector2(-15, -4),
		Vector2(-15, 4), Vector2(-11, 7.5), Vector2(3, 7.5), Vector2(15, 5)]
	# engine flames first (under the hull)
	if thrusting:
		var f := 9.0 + 5.0 * sin(t * 47.0)
		for y in [-13.0, 13.0]:
			Neon.polyline(ci, _poly(xf, [Vector2(-17, y - 2.5), Vector2(-17 - f, y), Vector2(-17, y + 2.5)]),
				CYAN if not overdrive else WHITE, 1.6)
		Neon.polyline(ci, _poly(xf, [Vector2(-15, -2.5), Vector2(-15 - f * 0.7, 0), Vector2(-15, 2.5)]), CYAN, 1.2)
	# wings
	for w in [wing, _mirror(wing)]:
		Neon.body(ci, _closed(xf, w), Color(trim, 0.75), Color(0.075, 0.08, 0.095), 1.4)
	# engine pods on the wings
	for y in [-13.0, 13.0]:
		var pod := [Vector2(-6, y - 2.6), Vector2(-17, y - 2.6), Vector2(-17, y + 2.6), Vector2(-6, y + 2.6)]
		Neon.body(ci, _closed(xf, pod), Color(CYAN, 0.55), Color(0.05, 0.06, 0.07), 1.1)
		ci.draw_circle(xf * Vector2(-17, y), 1.8, Color(CYAN, 0.6 + 0.4 * float(thrusting)))
	# fuselage
	Neon.body(ci, _closed(xf, hull), trim, Color(0.10, 0.11, 0.13), 2.0)
	# rust patches + panel lines: this ship has history
	ci.draw_colored_polygon(_poly(xf, [Vector2(-3, -7), Vector2(-8, -5), Vector2(-6, -2), Vector2(-1, -4)]), RUST)
	ci.draw_colored_polygon(_poly(xf, [Vector2(8, 5), Vector2(4, 6.5), Vector2(3, 3.5)]), RUST)
	for x in [4.0, -6.0]:
		ci.draw_line(xf * Vector2(x, -7), xf * Vector2(x, 7), Color(trim, 0.28), 1.0)
	ci.draw_line(xf * Vector2(-11, 0), xf * Vector2(2, 0), Color(trim, 0.2), 1.0)
	# canopy with a sliding glint
	var canopy := [Vector2(17, -3), Vector2(9, -4.2), Vector2(6.5, 0), Vector2(9, 4.2), Vector2(17, 3)]
	ci.draw_colored_polygon(_poly(xf, canopy), Color(CYAN, 0.28))
	Neon.polyline(ci, _closed(xf, canopy), CYAN, 1.2)
	var g := fmod(t * 0.6, 1.0)
	ci.draw_line(xf * Vector2(9 + g * 7, -3), xf * Vector2(8 + g * 7, 3), Color(1, 1, 1, 0.5 * (1.0 - g)), 1.0)
	# antenna + nav lights (red port, green starboard, white tail strobe)
	ci.draw_line(xf * Vector2(-10, -4), xf * Vector2(-17, -8), Color(trim, 0.6), 1.0)
	ci.draw_circle(xf * Vector2(-17, -8), 1.2, trim)
	var blink := fmod(t, 1.2) < 0.25
	if blink:
		Neon.glow_dot(ci, xf * Vector2(-17, -19), 1.6, RED)
		Neon.glow_dot(ci, xf * Vector2(-17, 19), 1.6, GREEN)
	if fmod(t + 0.6, 1.5) < 0.08:
		Neon.glow_dot(ci, xf * Vector2(-15, 0), 2.0, WHITE)
	if retro:
		for y in [-5.0, 5.0]:
			Neon.line(ci, xf * Vector2(18, y), xf * Vector2(27, y * 1.8), CYAN, 1.2)


# --- Local 404 repo barge -----------------------------------------------------------------------

static func draw_barge(ci: CanvasItem, xf: Transform2D, t: float, col: Color, clamped: bool, stunned: bool) -> void:
	var hull := [Vector2(50, -16), Vector2(42, -31), Vector2(-30, -31), Vector2(-50, -21),
		Vector2(-50, 21), Vector2(-30, 31), Vector2(42, 31), Vector2(50, 16)]
	# exhaust glow
	if not stunned:
		for y in [-14.0, 0.0, 14.0]:
			var fl := 5.0 + 3.0 * sin(t * 30.0 + y)
			ci.draw_circle(xf * Vector2(-52 - fl * 0.4, y), 3.0 + fl * 0.3, Color(1.0, 0.45, 0.1, 0.35))
	Neon.body(ci, _closed(xf, hull), col, Color(0.13, 0.065, 0.05), 2.6)
	# hazard stripes on the bow
	for k in 6:
		var y0 := -28.0 + k * 9.5
		var stripe := [Vector2(42, y0), Vector2(48, y0 + 4), Vector2(48, y0 + 8), Vector2(42, y0 + 4)]
		ci.draw_colored_polygon(_poly(xf, stripe), HAZARD if k % 2 == 0 else Color(0.05, 0.05, 0.05))
	# hull plating seams
	for x in [-30.0, -10.0, 12.0, 32.0]:
		ci.draw_line(xf * Vector2(x, -31), xf * Vector2(x, 31), Color(col, 0.22), 1.0)
	# bridge with lit windows
	var bridge := [Vector2(10, -13), Vector2(-22, -13), Vector2(-22, 13), Vector2(10, 13)]
	Neon.body(ci, _closed(xf, bridge), Color(col, 0.6), Color(0.08, 0.04, 0.035), 1.4)
	for k in 5:
		var lit := fmod(t * 0.7 + k * 0.37, 1.0) > 0.15
		if lit:
			ci.draw_rect(Rect2(xf * Vector2(-18 + k * 6, -9), Vector2(3, 3)), Color(AMBER, 0.9))
	# union badge
	ci.draw_circle(xf * Vector2(-38, 0), 9.0, Color(0.05, 0.03, 0.02))
	Neon.ring(ci, xf * Vector2(-38, 0), 9.0, AMBER, 1.2, 20)
	ci.draw_string(ThemeDB.fallback_font, xf * Vector2(-38, 0) + Vector2(-11, 5), "404", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 11, AMBER)
	# crane claws: open while hunting, shut when clamped
	var spread := 4.0 if clamped else 14.0 + 3.0 * sin(t * 3.0)
	for s in [-1.0, 1.0]:
		var arm := [Vector2(48, 10 * s), Vector2(62, (10 + spread) * s), Vector2(74, (4 + spread * 0.5) * s),
			Vector2(70, 2 * s)]
		Neon.polyline(ci, _poly(xf, arm), col, 2.2)
	# rotating amber beacon on the roof
	var beacon := xf * Vector2(-6, 0)
	var ang := t * 5.0
	Neon.glow_dot(ci, beacon, 3.0, AMBER)
	var beam := PackedVector2Array([beacon, beacon + Vector2.from_angle(ang - 0.25) * 60.0,
		beacon + Vector2.from_angle(ang + 0.25) * 60.0])
	ci.draw_colored_polygon(beam, Color(AMBER, 0.10 if not stunned else 0.0))
	# running lights along the hull
	if fmod(t, 0.9) < 0.45:
		for x in [-26.0, 0.0, 26.0]:
			ci.draw_circle(xf * Vector2(x, -31), 1.6, RED)
			ci.draw_circle(xf * Vector2(x, 31), 1.6, RED)


# --- Krellborn raider -------------------------------------------------------------------------------

static func draw_raider(ci: CanvasItem, xf: Transform2D, t: float) -> void:
	var wing := [Vector2(5, -5), Vector2(-3, -23), Vector2(-9, -21), Vector2(-7, -14), Vector2(-15, -15),
		Vector2(-12, -6)]
	var body := [Vector2(27, 0), Vector2(11, -5), Vector2(-12, -6), Vector2(-18, 0), Vector2(-12, 6), Vector2(11, 5)]
	var fl := 6.0 + 4.0 * sin(t * 45.0)
	for y in [-3.5, 3.5]:
		Neon.line(ci, xf * Vector2(-17, y), xf * Vector2(-17 - fl, y), Color(MAGENTA, 0.85), 1.4)
	for w in [wing, _mirror(wing)]:
		Neon.body(ci, _closed(xf, w), Color(MAGENTA, 0.85), Color(0.09, 0.02, 0.07), 1.4)
	Neon.body(ci, _closed(xf, body), MAGENTA, Color(0.11, 0.03, 0.08), 1.8)
	# teal racing stripe + skull nose art
	ci.draw_line(xf * Vector2(-10, 0), xf * Vector2(8, 0), Color(CYAN, 0.6), 2.0)
	var skull := xf * Vector2(15, 0)
	ci.draw_circle(skull, 3.2, Color(0.95, 0.95, 0.9))
	ci.draw_circle(skull + xf.basis_xform(Vector2(0.6, -1.2)), 0.9, Color(0, 0, 0))
	ci.draw_circle(skull + xf.basis_xform(Vector2(0.6, 1.2)), 0.9, Color(0, 0, 0))
	Neon.glow_dot(ci, xf * Vector2(4, 0), 1.8, RED)


# --- Nova Soma compliance drone ----------------------------------------------------------------------

static func draw_drone(ci: CanvasItem, pos: Vector2, t: float, radius: float) -> void:
	# rotor ring
	for k in 3:
		var a := t * 9.0 + k * TAU / 3.0
		ci.draw_arc(pos, radius * 1.55, a, a + 0.8, 10, Color(RED, 0.55), 2.0, true)
	var hexagon := PackedVector2Array()
	for k in 7:
		hexagon.append(pos + Vector2.from_angle(k * TAU / 6.0 + t * 0.6) * radius)
	Neon.body(ci, hexagon, Color(RED, 0.9), Color(0.07, 0.03, 0.03), 1.5)
	# antennae
	for s in [-1.0, 1.0]:
		ci.draw_line(pos + Vector2(radius * 0.4 * s, -radius * 0.8), pos + Vector2(radius * 0.7 * s, -radius * 1.5),
			Color(RED, 0.7), 1.0)
	# pulsing Nova Soma eye
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	ci.draw_circle(pos, radius * 0.45, Color(0.02, 0.0, 0.0))
	Neon.glow_dot(ci, pos, 2.0 + pulse * 2.0, Color(1.0, 0.25 + pulse * 0.3, 0.2))
