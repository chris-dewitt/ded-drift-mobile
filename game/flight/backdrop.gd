extends RefCounted
## "Futuristic corporate hellscape" backdrop, drawn in world space with
## parallax: industrial smog, floating arcology slabs with lit windows and
## blinking spires, and flickering corporate ad billboards.
## An element with parallax p appears to move at p x the camera's speed.

const SLOGANS := [
	["NOVA SOMA", "DEBT IS A JOURNEY"],
	["LOCAL 404", "WE REPO SO YOU DON'T HAVE TO"],
	["CLONE TODAY", "PAY FOREVER"],
	["SOMACOLA", "TASTE THE COMPLIANCE"],
	["NOVA SOMA FINANCIAL", "YOUR LIFE. OUR ASSET."],
	["DECANT-U", "2ND BODY 50% OFF*"],
	["COMPLIANCE IS FREEDOM", "REPORT IRREGULAR COURIERS"],
	["KRESS & SON", "NO QUESTIONS. SOME ANSWERS."],
	["GARY'S REPO & SON", "WE TAKE IT ALL. EVEN THE CUP HOLDER."],
	["CLONEBANK", "YOUR MEMORIES, OUR COLLATERAL"],
	["KRELLBORN SALVAGE", "WE FIND THINGS. FIRST."],
	["SOMACOLA ZERO", "ZERO SUGAR. ZERO RIGHTS."],
	["RECALL NOTICE: BAX-7", "UNIT MAY EXHIBIT 'FEELINGS'"],
	["DEBT CONSOLIDATION", "ONE BIG DEBT. SO SIMPLE."],
	["NOVA SOMA INSURANCE", "WE COVER EVERYTHING BUT YOU"],
	["THE ROOST", "LAST BAR BEFORE THE VOID"],
]
const BANNERS := [
	"NOVA SOMA: DEBT IS A JOURNEY",
	"TODAY ONLY: 0% APR FOR 0 DAYS",
	"LOST A LIMB? DECANT-U HAS SPARES",
	"LOCAL 404 IS HIRING. BRING YOUR OWN HARPOON",
	"SOMACOLA: NOW LEGALLY A BEVERAGE",
	"REPORT UNLICENSED OPTIMISM",
]
const SMOG_COLORS := [Color(0.55, 0.08, 0.45), Color(0.05, 0.38, 0.45), Color(0.45, 0.22, 0.05)]
const NEON := [Color(1.0, 0.28, 0.78), Color(0.25, 0.92, 0.86), Color(1.0, 0.70, 0.28)]


static func generate(sector: int, world: Rect2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9000 + sector * 77
	var smog := []
	for i in 7:
		smog.append({
			"pos": Vector2(rng.randf_range(-800, world.size.x * 0.4 + 800), rng.randf_range(-400, world.size.y * 0.4 + 400)),
			"r": rng.randf_range(260.0, 520.0),
			"color": SMOG_COLORS[i % SMOG_COLORS.size()],
		})
	var slabs := []
	for i in 9:
		var w := rng.randf_range(90.0, 180.0)
		var h := rng.randf_range(260.0, 620.0)
		var windows := []
		for _k in int(w * h / 1800.0):
			windows.append(Vector3(rng.randf_range(8, w - 12), rng.randf_range(20, h - 10), rng.randf()))
		slabs.append({
			"pos": Vector2(rng.randf_range(-200, world.size.x * 0.55), rng.randf_range(-100, world.size.y * 0.55)),
			"size": Vector2(w, h),
			"windows": windows,
			"spire": rng.randf_range(40.0, 140.0),
			"blink": rng.randf() * TAU,
		})
	var boards := []
	var order := range(SLOGANS.size())
	for i in 5:
		var pick: int = order[(sector * 3 + i) % order.size()]
		boards.append({
			"pos": Vector2(rng.randf_range(100, world.size.x * 0.7), rng.randf_range(80, world.size.y * 0.7)),
			"text": SLOGANS[pick],
			"color": NEON[(i + sector) % NEON.size()],
			"phase": rng.randf() * 10.0,
		})
	var traffic := []
	for i in 5:
		traffic.append({
			"y": rng.randf_range(0.12, 0.88),
			"speed": rng.randf_range(18.0, 46.0) * (1.0 if i % 2 == 0 else -1.0),
			"len": rng.randf_range(150.0, 300.0),
			"phase": rng.randf(),
			"kind": "ad" if i == 2 or i == 4 else "freighter",
			"text": BANNERS[(sector + i) % BANNERS.size()],
			"color": NEON[i % NEON.size()],
		})
	return {"smog": smog, "slabs": slabs, "boards": boards, "traffic": traffic}


static func _place(anchor: Vector2, centre: Vector2, parallax: float) -> Vector2:
	return anchor + centre * (1.0 - parallax)


static func draw(ci: CanvasItem, data: Dictionary, centre: Vector2, view: Vector2, time: float, font: Font) -> void:
	var screen := Rect2(centre - view * 0.5, view).grow(200.0)
	# Smog (very far)
	for s in data["smog"]:
		var p := _place(s["pos"], centre, 0.12)
		var r: float = s["r"]
		if not screen.grow(r).has_point(p):
			continue
		var c: Color = s["color"]
		for k in 5:
			ci.draw_circle(p, r * (1.0 - k * 0.17), Color(c, 0.035))
	_draw_traffic(ci, data.get("traffic", []), centre, view, time, font)
	# Arcology slabs (far)
	for slab in data["slabs"]:
		var p := _place(slab["pos"], centre, 0.28)
		var size: Vector2 = slab["size"]
		if not screen.intersects(Rect2(p, size).grow(150.0)):
			continue
		ci.draw_rect(Rect2(p, size), Color(0.035, 0.04, 0.06))
		ci.draw_rect(Rect2(p, size), Color(0.18, 0.2, 0.28, 0.6), false, 1.5)
		for wdw in slab["windows"]:
			var lit: bool = fmod(wdw.z * 50.0 + time * 0.05, 1.0) > 0.25
			if lit:
				var wc := Color(1.0, 0.75, 0.35, 0.55) if wdw.z > 0.4 else Color(0.3, 0.9, 0.9, 0.45)
				ci.draw_rect(Rect2(p + Vector2(wdw.x, wdw.y), Vector2(5, 3)), wc)
		var spire_top := p + Vector2(size.x * 0.5, -float(slab["spire"]))
		ci.draw_line(p + Vector2(size.x * 0.5, 0), spire_top, Color(0.25, 0.27, 0.35), 2.0)
		if sin(time * 2.5 + float(slab["blink"])) > 0.3:
			ci.draw_circle(spire_top, 4.0, Color(1.0, 0.2, 0.2, 0.9))
			ci.draw_circle(spire_top, 10.0, Color(1.0, 0.2, 0.2, 0.15))
	# Billboards (mid)
	for b in data["boards"]:
		var p := _place(b["pos"], centre, 0.5)
		var rect := Rect2(p, Vector2(420, 130))
		if not screen.intersects(rect):
			continue
		var c: Color = b["color"]
		var t := time + float(b["phase"])
		var flicker := 1.0
		if fmod(t, 7.0) > 6.6:
			flicker = 0.25 if int(t * 30.0) % 2 == 0 else 1.0
		ci.draw_rect(rect, Color(c.r * 0.08, c.g * 0.08, c.b * 0.08, 0.85))
		ci.draw_rect(rect, Color(c, 0.12 * flicker), false, 10.0)
		ci.draw_rect(rect, Color(c, 0.9 * flicker), false, 2.0)
		var lines: Array = b["text"]
		ci.draw_string(font, rect.position + Vector2(0, 58), lines[0], HORIZONTAL_ALIGNMENT_CENTER,
			rect.size.x, 38, Color(c, flicker))
		ci.draw_string(font, rect.position + Vector2(0, 98), lines[1], HORIZONTAL_ALIGNMENT_CENTER,
			rect.size.x, 20, Color(1, 1, 1, 0.75 * flicker))
		for k in 6:  # scan bars rolling over the ad
			var y := rect.position.y + fposmod(t * 40.0 + k * 22.0, rect.size.y)
			ci.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, 0.25), 2.0)


## Distant traffic: freight haulers and ad drones crossing the sky on their own
## schedule. Anchored to the view so there's always something moving.
static func _draw_traffic(ci: CanvasItem, traffic: Array, centre: Vector2, view: Vector2, time: float, font: Font) -> void:
	var top_left := centre - view * 0.5
	var span := view.x + 700.0
	for tr in traffic:
		var speed: float = tr["speed"]
		var x := top_left.x - 350.0 + fposmod(float(tr["phase"]) * span + time * speed, span)
		var y := top_left.y + float(tr["y"]) * view.y + sin(time * 0.3 + float(tr["phase"]) * 9.0) * 6.0
		var dir := 1.0 if speed > 0.0 else -1.0
		var c: Color = tr["color"]
		if tr["kind"] == "freighter":
			var length: float = tr["len"]
			var hull := Rect2(x - length * 0.5, y - 9.0, length, 18.0)
			ci.draw_rect(hull, Color(0.06, 0.065, 0.08, 0.9))
			ci.draw_rect(hull, Color(0.3, 0.32, 0.4, 0.5), false, 1.0)
			var boxes := int(length / 22.0)
			for k in boxes:
				var bc: Color = [Color(0.5, 0.2, 0.15), Color(0.15, 0.35, 0.45), Color(0.5, 0.42, 0.15)][(k * 7 + int(length)) % 3]
				ci.draw_rect(Rect2(hull.position.x + 6.0 + k * 20.0, y - 17.0, 18.0, 8.0), Color(bc, 0.7))
			var stern := hull.position.x if dir > 0.0 else hull.end.x
			ci.draw_circle(Vector2(stern, y), 5.0 + sin(time * 20.0) * 1.5, Color(1.0, 0.5, 0.15, 0.35))
			if fmod(time + float(tr["phase"]) * 3.0, 1.4) < 0.2:
				ci.draw_circle(Vector2(hull.position.x + length * 0.5, y - 18.0), 2.0, Color(1.0, 0.25, 0.2))
		else:
			var text: String = tr["text"]
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20.0
			var drone := Vector2(x, y)
			var banner_x := x - w - 30.0 if dir > 0.0 else x + 30.0
			ci.draw_line(drone, Vector2(banner_x + (w if dir > 0.0 else 0.0), y), Color(0.6, 0.6, 0.7, 0.4), 1.0)
			ci.draw_circle(drone, 5.0, Color(0.08, 0.08, 0.1))
			ci.draw_arc(drone, 7.0, time * 8.0, time * 8.0 + 2.0, 8, Color(c, 0.7), 1.5)
			var banner := Rect2(banner_x, y - 11.0, w, 22.0)
			ci.draw_rect(banner, Color(c.r * 0.12, c.g * 0.12, c.b * 0.12, 0.85))
			ci.draw_rect(banner, Color(c, 0.8), false, 1.0)
			ci.draw_string(font, banner.position + Vector2(10, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(c, 0.95))

