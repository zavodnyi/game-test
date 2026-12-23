extends RefCounted

const Coast = preload("res://scripts/coast.gd")
const LIMIT := 7
const Economy = preload("res://scripts/economy.gd")
const COSTS := Economy.COSTS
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
var high_score := 0
var music := true
var sound := true
const ARMS := ["Сокол","Баллиста","Картечница","Ледокол"]
const CAPTAINS := ["Зара","Мира"]
var skipper := 0
const Style = preload("res://scripts/fittings.gd")
const Orders = preload("res://scripts/orders.gd")
const SKINS = Style.SHIPS
const FEATS := ["Три перехвата подряд","Две цели одним болтом","Три летуна одним залпом",
	"Доведи торговца с 75%","Шёлк без ремонта","Корсар без захвата"]
var gun := 0
var traits := [0,0,0,0]
var seals := 0
var purchases := [0,0,0]
var relics := 0
var orders := 0
var order_stars := [0,0,0,0,0,0,0]
var last_paid := -1
var slot := 0
var looks := [[0,0,0],[0,1,1],[0,0,7]]
var skin: int:
	get: return looks[slot][0]
	set(value): looks[slot][0]=value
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
	gun = clampi(int(cfg.get_value("dock","gun",0)),0,3)
	skipper=clampi(int(cfg.get_value("dock","skipper",0)),0,1) if stars[Coast.Job.KEEP] else 0
	if not has_arm(gun):
		gun = 0
	for i in traits.size():
		traits[i] = clampi(int(cfg.get_value("dock","perk%d"%i,0)),0,1)
	relics = int(cfg.get_value("album","relics",0)) & Style.ALL_RELICS
	last_paid = int(cfg.get_value("album","paid",-1))
	for i in order_stars.size():
		var mask := int(cfg.get_value("album","order%d"%i,0)) & 7
		if mask & 1:
			order_stars[i] = mask
			orders |= 1<<i
	for tab in purchases.size():
		purchases[tab] = int(cfg.get_value("looks","purchases%d"%tab,0))
	slot = clampi(int(cfg.get_value("looks","active",0)),0,looks.size()-1)
	looks[0][0] = clampi(int(cfg.get_value("dock","skin",0)),0,3)
	for n in looks.size():
		for tab in Style.TABS.size():
			var id := int(cfg.get_value("looks","slot%d_%d"%[n,tab],looks[n][tab]))
			looks[n][tab] = id if Style.owns(self,tab,id) else 0
	var saved = cfg.get_value("dock","camp",{})
	if saved is Dictionary and saved.get("v",0)==1 and saved.get("job",-1) in range(Coast.COUNT) and available(saved.job) and saved.has("state"):
		camp = saved
	wallet = maxi(0, int(cfg.get_value("ship", "gold", 0)))
	wins = maxi(0, int(cfg.get_value("ship", "wins", 0)))
	runs = maxi(wins, int(cfg.get_value("ship", "runs", wins)))
	best = maxi(0, int(cfg.get_value("ship", "best", 0)))
	high_score = maxi(0, int(cfg.get_value("ship", "survival", 0)))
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
	cfg.set_value("album","relics",relics)
	cfg.set_value("album","paid",last_paid)
	for i in order_stars.size():
		cfg.set_value("album","order%d"%i,order_stars[i])
	cfg.set_value("looks","active",slot)
	for tab in purchases.size():
		cfg.set_value("looks","purchases%d"%tab,purchases[tab])
		for n in looks.size():
			cfg.set_value("looks","slot%d_%d"%[n,tab],looks[n][tab])
	cfg.set_value("dock","seals",seals)
	cfg.set_value("dock","camp",camp)
	cfg.set_value("dock","skipper",skipper)
	for i in traits.size():
		cfg.set_value("dock","perk%d"%i,traits[i])
	for i in stars.size():
		cfg.set_value("coast","job%d"%i,stars[i])
	cfg.set_value("ship", "gold", wallet)
	cfg.set_value("ship", "wins", wins)
	cfg.set_value("ship", "runs", runs)
	cfg.set_value("ship", "best", best)
	cfg.set_value("ship", "survival",high_score)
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

func rank_limit() -> int:
	if stars[Coast.Job.MIRAGE]:return 7
	if stars[Coast.Job.KEEP]:return 6
	return 5

func increase(part:int) -> String:
	if levels[part]<5: return PARTS[part][1]
	return ["+6 к прочности","+1 к урону ядра","+3 к урону вспышки"][part]

func buy(part: int) -> bool:
	if part < 0 or part >= levels.size() or levels[part] >= rank_limit():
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
	return id == 0 or (id == 1 and stars[Coast.Job.MAIL] != 0) or (id == 2 and stars[Coast.Job.TENT] != 0) or (id==3 and stars[Coast.Job.KEEP]!=0)

func has_skin(id: int) -> bool:
	return Style.owns(self,Style.Section.SHIP,id)

func outfit() -> Array:
	return looks[slot].duplicate()

func equip(tab: int, id: int, purchase := false) -> bool:
	if not Style.valid(tab,id): return false
	var price := Style.price(tab,id)
	var owned := Style.owns(self,tab,id)
	if purchase:
		if owned or price<=0 or price>wallet: return false
		wallet -= price
		purchases[tab] |= 1<<id
	elif not owned:
		return false
	looks[slot][tab]=id
	return true

func contract_stars() -> int:
	var total := 0
	for mask in order_stars:
		total += Style.count(mask)
	return total

func complete_order(index: int, day: int, mask: int) -> int:
	if index<0 or index>=order_stars.size() or not (mask & 1):
		return 0
	order_stars[index] |= mask & 7
	orders |= 1<<index
	if index!=Orders.featured(day) or day<=last_paid:
		return 0
	last_paid=day
	wallet+=Orders.REWARD
	return Orders.REWARD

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
	return Coast.Job.MANTA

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
