extends Node
## Autoload "RunState": the current run (sector, hull, run credits) plus meta
## progression (debt, clones, chapters), which persists to user://meta.json
## through SaveSchema. Mid-sector checkpoints are not implemented yet (M.3).

const SaveSchema := preload("res://game/core/save_schema.gd")

const HULL_MAX := 100.0
const SECTORS := 5
const DEATH_FEES := [0, 6000, 9000, 13000, 18000, 24000]  # by sector reached
const CHAPTER_PAYOUT := 30000
## A terminal arrives after a random 2 or 3 jumps (Chris, Dec 1).
const TERMINAL_GAP_MIN := 2
const TERMINAL_GAP_MAX := 3

var save_path := "user://meta.json"
var meta: Dictionary = SaveSchema.default_meta()
var sector := 1
var hull := HULL_MAX
var credits := 0
## Where to go after a terminal: "flight" (next sector) or "dock" (chapter's
## five sectors done: dock + delivery tunnel next).
var after_terminal := "flight"
## Dock landing grade carried into the tunnel tally: SILK / FIRM / ROUGH.
var dock_grade := "FIRM"
var dock_bonus := 0  # credits from flying the approach rings
## Set by a terminal security alarm: next sector's barges start hunting at once.
var barges_alerted := false
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	load_meta()


## Called from the title screen. Full hull, no run credits, and the sector
## you died on (or sector 1 after a finished chapter).
func start_run() -> void:
	hull = HULL_MAX
	credits = 0


func complete_sector() -> Dictionary:
	var cleared := sector
	meta["jumps"] = int(meta["jumps"]) + 1
	meta["terminal_in"] = int(meta["terminal_in"]) - 1
	var terminal := int(meta["terminal_in"]) <= 0
	if terminal:
		meta["terminal_in"] = rng.randi_range(TERMINAL_GAP_MIN, TERMINAL_GAP_MAX)
	if sector < SECTORS:
		sector += 1
		after_terminal = "flight"
		save_meta()
		return {"chapter": false, "sector": cleared, "terminal": terminal}
	# Five sectors survived: the chapter pays out after the dock + delivery tunnel.
	after_terminal = "dock"
	save_meta()
	return {"chapter": true, "sector": cleared, "terminal": terminal}


const GRADE_MULT := {"SILK": 1.2, "FIRM": 1.0, "ROUGH": 0.85}
const CHIP_CREDITS := 10
const SECRET_BONUS := 750
const PUNCTUAL_BONUS := 1500


## Tally for a finished delivery tunnel. Pays the chapter into the debt and
## resets the run for the next chapter. stats: chips, chip_credits, secrets,
## hits_taken, failed (bool), punctual (bool).
func finish_delivery(stats: Dictionary) -> Dictionary:
	var base := int(round(CHAPTER_PAYOUT * float(GRADE_MULT.get(dock_grade, 1.0))))
	var chip_cr := int(stats.get("chip_credits", 0))
	var secret_cr := int(stats.get("secrets", 0)) * SECRET_BONUS
	var punctual_cr := PUNCTUAL_BONUS if stats.get("punctual", false) else 0
	var subtotal := base + chip_cr + secret_cr + punctual_cr + dock_bonus
	if stats.get("failed", false):
		subtotal = subtotal / 2  # escorted out by security: half pay
	var payout := subtotal + credits
	meta["debt"] = int(meta["debt"]) - payout
	meta["chapters_completed"] = int(meta["chapters_completed"]) + 1
	sector = 1
	credits = 0
	hull = HULL_MAX
	var summary := {"base": base, "grade": dock_grade, "chip_credits": chip_cr, "secret_credits": secret_cr,
		"punctual_credits": punctual_cr, "dock_bonus": dock_bonus, "run_credits": payout - subtotal,
		"failed": stats.get("failed", false), "payout": payout}
	dock_grade = "FIRM"
	dock_bonus = 0
	save_meta()
	summary["debt"] = int(meta["debt"])
	return summary


func die() -> Dictionary:
	var fee: int = DEATH_FEES[clampi(sector, 1, SECTORS)]
	meta["debt"] = int(meta["debt"]) + fee
	meta["clones"] = int(meta["clones"]) + 1
	credits = 0
	hull = HULL_MAX
	save_meta()
	return {"fee": fee, "clone": int(meta["clones"]), "debt": int(meta["debt"]), "retry_sector": sector}


## Which NPC answers the next terminal (rotates through the roster).
func terminal_index() -> int:
	return int(meta["terminals"])


## Apply a finished terminal's results. Numbers come from the rule engine.
func finish_terminal(credit_delta: int, debt_delta: int, hull_delta: float, alarm: bool) -> void:
	credits = maxi(0, credits + credit_delta)
	meta["debt"] = int(meta["debt"]) + debt_delta
	hull = clampf(hull + hull_delta, 1.0, HULL_MAX)
	meta["terminals"] = int(meta["terminals"]) + 1
	barges_alerted = barges_alerted or alarm
	save_meta()


## Atomic write: temp file, then rename over the real save.
func save_meta() -> bool:
	meta = SaveSchema.sanitize_meta(meta)
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("meta save failed: %s" % FileAccess.get_open_error())
		return false
	f.store_string(SaveSchema.to_json(meta))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		push_warning("meta save rename failed: %s" % err)
		return false
	return true


func load_meta() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var result := SaveSchema.parse(FileAccess.get_file_as_string(save_path))
	meta = result["meta"]
	if not result["ok"]:
		push_warning("meta save rejected (%s); starting fresh" % result["error"])
