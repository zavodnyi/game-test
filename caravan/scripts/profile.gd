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
const ARMS := ["Сокол","Баллиста","Картечница"]
const SKINS := ["Солнечный","Бирюзовый шёлк","Алый крюк","Рассвет над портом"]
const FEATS := ["Три перехвата подряд","Две цели одним болтом","Три осы одним залпом",
	"Доведи торговца с 75%","Шёлк без ремонта","Корсар без захвата"]
var gun := 0
var traits := [0,0,0]
var seals := 0
var skin := 0
var camp := {}
var access := []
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
	# When new jobs are inserted, the next old destination stays available.
	var old_order: Array = cfg.get_value("coast","order",[0,1,2,3,4,5,6,7,8,9,10,11])
	access = cfg.get_value("coast","access",[])
	for pos in range(1,old_order.size()):
		var job: int = old_order[pos]
		var prev: int = old_order[pos-1]
		if job in Coast.STORY and prev in Coast.STORY and stars[prev] and not stars[job] and job not in access:
			access.append(job)
	seals = int(cfg.get_value("dock","seals",0)) & 63
	if stars[Coast.Job.CORSAIR] & 4:
		seals |= 32
	gun = clampi(int(cfg.get_value("dock","gun",0)),0,2)
	if not has_arm(gun):
		gun = 0
	for i in 3:
		traits[i] = clampi(int(cfg.get_value("dock","perk%d"%i,0)),0,1)
	skin = clampi(int(cfg.get_value("dock","skin",0)),0,3)
	if not has_skin(skin):
		skin = 0
	var saved = cfg.get_value("dock","camp",{})
	if saved is Dictionary and saved.get("v",0)==1 and saved.get("job",-1) in range(Coast.COUNT) and available(saved.job) and saved.has("state"):
		camp = saved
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
	cfg.set_value("coast","order",Coast.STORY)
	cfg.set_value("coast","access",access)
	cfg.set_value("dock","gun",gun)
	cfg.set_value("dock","skin",skin)
	cfg.set_value("dock","seals",seals)
	cfg.set_value("dock","camp",camp)
	for i in 3:
		cfg.set_value("dock","perk%d"%i,traits[i])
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

func has_arm(id: int) -> bool:
	return id == 0 or (id == 1 and stars[Coast.Job.MAIL] != 0) or (id == 2 and stars[Coast.Job.TENT] != 0)

func has_skin(id: int) -> bool:
	return id==0 or (id==1 and seals&16!=0) or (id==2 and seals&32!=0) or (id==3 and seals==63)

func available(job: int) -> bool:
	if job < 0 or job >= stars.size():
		return false
	if job in Coast.SIDE:
		return stars[Coast.SIDE[job]] != 0
	var at := Coast.STORY.find(job)
	return at == 0 or stars[job] != 0 or job in access or (at > 0 and stars[Coast.STORY[at-1]] != 0)

func unlocked() -> int:
	# Continue the furthest open stretch, then suggest any inserted jobs.
	for pos in range(Coast.STORY.size()-1,-1,-1):
		var job: int = Coast.STORY[pos]
		if not stars[job] and available(job):
			return job
	return Coast.Job.KEEP

func total_stars() -> int:
	var total := 0
	for mask in stars:
		for i in 3:
			total += (mask >> i) & 1
	return total

func mark(job: int, mask: int) -> int:
	if not available(job) or not mask & 1:
		return 0
	var award: int = 0 if stars[job] else Coast.FIRST_CLEAR[job]
	stars[job] |= mask & 7
	return award
