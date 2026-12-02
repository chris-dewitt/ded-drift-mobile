extends "res://tests/test_case.gd"
## Bax's voice rules (docs/BAX_VOICE.md in the original): big pools, unique
## lines, short enough for a phone, and no line repeats within three picks.

const BaxLines := preload("res://game/bax/bax_lines.gd")

const POOLS := ["SECTOR_START", "IDLE", "SLINGSHOT", "FAST", "CLOSE_CALL", "SUSTAINED_FIRE", "FIRST_KILL",
	"BARGE_SPOTTED", "CLAMPED", "SNAPPED", "STUNNED", "HULL_LOW", "PANIC", "CORE", "JUMP_READY", "JUMP_CLAMPED",
	"WARP", "PATCH", "SCRAP", "RAIDERS", "RAIDER_KILL", "DRONES", "DRONE_KILL", "ALERTED",
	"GARY_SPOTTED", "GARY_CLAMPED", "GARY_SNAPPED", "GARY_STUNNED", "KRELLBORN", "NOVA_SOMA", "DRONE_PA", "HINT",
	"CORRIDOR_START", "CORRIDOR_ROOM", "CORRIDOR_CHECKPOINT", "CORRIDOR_HARDHAT", "CORRIDOR_HARDHAT_SAVE",
	"CORRIDOR_MAGBOOTS", "CORRIDOR_STIMS", "CORRIDOR_SECRET", "CORRIDOR_CHAIN", "CORRIDOR_STOMP", "CORRIDOR_HIT",
	"CORRIDOR_FAIL"]


func test_pools_are_big_unique_and_short() -> void:
	var script: Script = BaxLines
	var consts: Dictionary = script.get_script_constant_map()
	for name in POOLS:
		assert_true(consts.has(name), "pool %s exists" % name)
		if not consts.has(name):
			continue
		var pool: Array = consts[name]
		assert_true(pool.size() >= 6, "%s has >= 6 lines (%d)" % [name, pool.size()])
		var seen := {}
		for line in pool:
			assert_false(seen.has(line), "%s has no duplicate lines" % name)
			seen[line] = true
			assert_true(String(line).length() <= 120, "%s line fits a phone: %s" % [name, line])


func test_pick_never_repeats_within_three() -> void:
	var history: Array = []
	for _i in 200:
		var line := BaxLines.pick(BaxLines.IDLE)
		assert_false(line in history.slice(maxi(0, history.size() - 3)), "no repeat within three picks")
		history.append(line)


func test_sector_start_formats() -> void:
	assert_true(BaxLines.sector_start(3).contains("3"), "sector number is filled in")
	assert_false(BaxLines.sector_start(1).contains("%d"), "first sector line has no placeholder")
