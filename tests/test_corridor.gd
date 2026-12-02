extends "res://tests/test_case.gd"

const CorridorBody := preload("res://game/delivery/corridor_body.gd")
const Rooms := preload("res://game/delivery/corridor_rooms.gd")


class Flat:
	## 40 px tiles: solid floor at row 10, a 2-high wall at column 20, a one-way catwalk at row 7, cols 30-34.
	var TILE := 40.0

	func solid(cx: int, cy: int) -> bool:
		return cy >= 10 or (cx == 20 and cy >= 8)

	func oneway(cx: int, cy: int) -> bool:
		return cy == 7 and cx >= 30 and cx <= 34

	func ladder(_cx: int, _cy: int) -> bool:
		return false


func _body(x := 100.0) -> CorridorBody:
	var b := CorridorBody.new()
	b.pos = Vector2(x, 400.0)
	b.on_ground = true
	return b


func _run(b: CorridorBody, frames: int, move := Vector2.ZERO, jump_press := false, jump_held := false,
		sprint := false) -> void:
	var tiles := Flat.new()
	for i in frames:
		b.step(1.0 / 120.0, move, jump_press and i == 0, jump_held, sprint, tiles)


func test_run_and_sprint_speeds() -> void:
	var b := _body()
	_run(b, 60, Vector2.RIGHT)
	assert_true(absf(b.vel.x - CorridorBody.RUN_SPEED) < 1.0, "reaches run speed, got %s" % b.vel.x)
	assert_false(b.sprinting, "sprint needs a sustained run first")
	var s := _body(-2000.0)
	var tiles := Flat.new()
	for i in 240:
		s.step(1.0 / 120.0, Vector2.RIGHT, false, false, true, tiles)
	assert_true(s.sprinting and s.vel.x > CorridorBody.RUN_SPEED + 50.0, "sprint unlocks after a sustained run")


func test_hold_jumps_higher_than_tap() -> void:
	var hold := _body()
	var tap := _body()
	var tiles := Flat.new()
	var peak_hold := 400.0
	var peak_tap := 400.0
	for i in 120:
		hold.step(1.0 / 120.0, Vector2.ZERO, i == 0, true, false, tiles)
		tap.step(1.0 / 120.0, Vector2.ZERO, i == 0, i < 2, false, tiles)
		peak_hold = minf(peak_hold, hold.pos.y)
		peak_tap = minf(peak_tap, tap.pos.y)
	var h_hold := 400.0 - peak_hold
	var h_tap := 400.0 - peak_tap
	assert_true(h_hold > 140.0 and h_hold < 200.0, "held jump ~4 tiles, got %s" % h_hold)
	assert_true(h_tap < h_hold * 0.7, "tap is a hop (%s vs %s)" % [h_tap, h_hold])
	assert_true(hold.on_ground, "lands again")


func test_coyote_time() -> void:
	var b := _body()
	b.pos.y = 200.0  # well above the floor: genuinely airborne
	b.on_ground = false
	b.step(1.0 / 120.0, Vector2.ZERO, false, false, false, Flat.new())
	var ev := b.step(1.0 / 120.0, Vector2.ZERO, true, true, false, Flat.new())
	assert_false(ev["jumped"], "no coyote once airborne for a while without ground")
	var c := _body()
	c.step(1.0 / 120.0, Vector2.ZERO, false, false, false, Flat.new())  # grounded: coyote armed
	c.on_ground = false
	var ev2 := c.step(1.0 / 120.0, Vector2.ZERO, true, true, false, Flat.new())
	assert_true(ev2["jumped"], "a late jump just after leaving the ground still works")


func test_walls_and_one_way_catwalks() -> void:
	var b := _body(700.0)
	_run(b, 120, Vector2.RIGHT)
	assert_true(b.pos.x < 20 * 40.0, "wall stops the courier")
	var up := _body(1280.0)  # under the catwalk (cols 30-34)
	var peak := 400.0
	var tiles := Flat.new()
	for i in 120:
		up.step(1.0 / 120.0, Vector2.ZERO, i == 0, true, false, tiles)
		peak = minf(peak, up.pos.y)
	assert_true(peak < 7 * 40.0, "jumps up through a one-way catwalk")
	assert_true(absf(up.pos.y - 7 * 40.0) < 1.0 and up.on_ground, "and lands on top of it")


func test_rooms_are_well_formed() -> void:
	assert_eq(Rooms.ROOMS.size(), 6, "six rooms")
	for r in Rooms.ROOMS:
		var grid: Array = r["map"]
		assert_eq(grid.size(), 18, "%s is 18 rows" % r["name"])
		var w := String(grid[0]).length()
		var flat := ""
		for row in grid:
			assert_eq(String(row).length(), w, "%s rows are equal width" % r["name"])
			flat += String(row)
		assert_eq(flat.count("P"), 1, "%s has a start" % r["name"])
		assert_eq(flat.count("E"), 1, "%s has an exit" % r["name"])
		assert_true(flat.count("o") >= 10, "%s has chips to chase" % r["name"])
