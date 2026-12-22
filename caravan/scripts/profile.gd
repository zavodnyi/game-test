extends RefCounted

const Coast = preload("res://scripts/coast.gd")
const LIMIT := 5
const COSTS := [270, 640, 1150, 1950, 3200]
const PARTS := [
	["Обшивка", "+12 к прочности", 3],
	["Орудие", "+1 к урону ядра", 1],
	["Самоцвет", "+7 к урону вспышки", 7]
]
# Completion, hull and mastery are independent bits. Perfecting a mission
# later never removes a previously earned star or repeats a first-clear award.
var stars := PackedInt32Array()
var wing := Coast.Ally.SHIELD
var wallet := 0
var levels := [0, 0, 0]
var wins := 0
var runs := 0
var best := 0
var music := true
var sound := true
var path: String

func _init(filename := "user://caravan.cfg"):
	path = filename
	stars.resize(Coast.COUNT)
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK and cfg.load(path + ".bak") != OK:
		return
	wing = clampi(int(cfg.get_value("coast","wing",wing)),0,Coast.CREW.size()-1)
	for i in stars.size():
		var mask := int(cfg.get_value("coast","job%d"%i,0)) & 7
		stars[i] = mask if mask & 1 else 0
	wallet = maxi(0, int(cfg.get_value("ship", "gold", 0)))
	wins = maxi(0, int(cfg.get_value("ship", "wins", 0)))
	runs = maxi(wins, int(cfg.get_value("ship", "runs", wins)))
	best = maxi(0, int(cfg.get_value("ship", "best", 0)))
	music = bool(cfg.get_value("audio", "music", true))
	sound = bool(cfg.get_value("audio", "sound", true))
	for i in levels.size():
		levels[i] = clampi(int(cfg.get_value("ship", "part%d" % i, 0)), 0, LIMIT)

func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("coast","wing",wing)
	for i in stars.size():
		cfg.set_value("coast","job%d"%i,stars[i])
	cfg.set_value("ship", "gold", wallet)
	cfg.set_value("ship", "wins", wins)
	cfg.set_value("ship", "runs", runs)
	cfg.set_value("ship", "best", best)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sound", sound)
	for i in levels.size():
		cfg.set_value("ship", "part%d" % i, levels[i])
	if cfg.save(path + ".tmp") != OK:
		return false
	var full := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) and ConfigFile.new().load(path) == OK:
		if DirAccess.rename_absolute(full, full + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(full + ".tmp", full) == OK

func buy(part: int) -> bool:
	if part < 0 or part >= levels.size() or levels[part] >= LIMIT:
		return false
	var price: int = COSTS[levels[part]]
	if wallet < price:
		return false
	wallet -= price
	levels[part] += 1
	return true

func complete(gold: int, win: bool):
	wallet += gold
	runs += 1
	wins += int(win)
	best = maxi(best, gold)

func unlocked() -> int:
	for i in stars.size():
		if not stars[i] & 1:
			return i
	return Coast.COUNT - 1

func total_stars() -> int:
	var total := 0
	for mask in stars:
		for i in 3:
			total += (mask >> i) & 1
	return total

func mark(job: int, mask: int) -> int:
	if job < 0 or job > unlocked() or not mask & 1:
		return 0
	var award: int = 0 if stars[job] else Coast.FIRST_CLEAR[job]
	stars[job] |= mask & 7
	return award
