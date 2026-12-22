extends RefCounted
## Each trip has two legs with a stop for supplies. Gates and pickups follow a
## separate authored timeline. A random enemy wave can never replace an objective.
enum Job { DEPARTURE, PASS, WATER, SWARM, LIGHT, CORSAIR, BRIDGE, ORE, STING, BATTERY, CRYSTAL, KEEP, MAIL, TENT, SILK }
enum Ally { GUNNER, SHIELD, ENGINEER }
enum Event { GATE, FLASK, LANTERN, MINE, LETTER, CHAIN, HARPOON, FUSE, RIGGING, SAIL }
enum Place { PORT, ROCKS, SUN, WELLS, BEACON, HIVE, FORT, AQUEDUCT, MINE, SHRINE, WALL, CAVES, FOUNDRY, BAZAAR, NIGHT }
# Values of Job are permanent save keys. Only STORY defines their order.
const STORY := [0,1,12,2,3,13,14,4,5,6,7,8,9,10,11]
const PAGES := [[0,1,12,2,3,13],[14,4,5],[6,7,8,9,10,11]]
const PAGE_NAMES := ["Янтарный берег  I","Янтарный берег  II","Алые скалы"]
const SIDE := {}
const COUNT := Job.SILK + 1

static func sheet(id: int) -> int:
	for i in PAGES.size():
		if id in PAGES[i]:
			return i
	return 0

static func number(id: int) -> String:
	return str(STORY.find(id)+1)

static func cliffs(id: int) -> bool:
	return id >= Job.BRIDGE and id <= Job.KEEP

const PER_REGION := 6
const REGIONS := ["Янтарный берег","Алые скалы"]
const DETOUR_HEAL := 20
const RISK_BONUS := 85
# The choice applies to the second leg only, independently of the camp card.
const FORKS := {
	Job.SILK: [
		["Сталь","Против щитоносцев", "Урон орудия +20%",0],
		["Шёлк","Убереги тюк от налётов", "Без ремонта за звезду",3]],
	Job.ORE: [
		["Верхний рудник", "На пути щитоносцы.", "Шахтёры починят корабль.", 0],
		["Золотая шахта", "Засада из мортир", "и быстрых стрекоз.", 1]],
	Job.BATTERY: [
		["Обход стены", "Вдоль реки дежурят маги.", "В порту есть мастерская.", 3],
		["Прямой штурм", "Щитоносцы и тараны", "прикрывают мортиры.", 0]]
}
const HINTS := [
	"Для очереди задержи прицел на враге","Наводи прицел на зелёные кольца ворот",
	"Наведи прицел на флягу, чтобы забрать её","Прибереги вспышку для роя ос",
	"Отмечай прицелом огни и кольца ворот","Отмечай ворота. У крепости жди крюк!",
	"Стреляй по клеткам, чтобы освободить пленников",
	"Разбивай жилы. Осколки заденут врагов рядом",
	"После рывка стрекозы наведи прицел снова",
	"Целься в ракету, чтобы отправить её обратно",
	"Разбей оба кристалла с разницей до 4 секунд",
	"Сбивай ракеты и береги вспышку для пушек",
	"Ищи красный вымпел. Сбей парус и коснись письма",
	"Сбей цепь. Защити бирюзовый тент и грузы",
	"На привале выбери груз или стальное усиление"
]
const LABELS := ["Первый караван", "Сухое русло", "Три колодца", "Рой в полдень", "Последний маяк", "Красный корсар",
	"В тени моста", "Золотые жилы", "Жало нефрита", "Огневые точки", "Хрустальный грот", "Крепость на ходу", "Почтовый вымпел","Бирюзовый тент","Шёлк или сталь"]
const PLACES := [Place.PORT, Place.ROCKS, Place.WELLS, Place.HIVE, Place.BEACON, Place.FORT,
	Place.AQUEDUCT, Place.MINE, Place.SHRINE, Place.WALL, Place.CAVES, Place.FOUNDRY, Place.SUN, Place.BAZAAR, Place.NIGHT]
const TASKS := [
	"Доведи караван до перевала.",
	"Отметь прицелом 5 из 8 ворот.",
	"Наведи прицел на 5 из 8 фляг.",
	"Отбей налёт механических ос.",
	"Отметь прицелом 4 из 6 огней.",
	"Победи корсара у крепости.",
	"Освободи 4 из 6 пленников.",
	"Разбей 5 из 8 золотых жил.",
	"Сломай щит и победи скорпиона.",
	"Уничтожь 4 из 6 мортир.",
	"Разбей 4 из 6 пар кристаллов.",
	"Разбей пушки и взорви котёл.",
	"Останови курьера и забери письмо.",
	"Доведи торговца до причала.",
	"Защити тюк или прорви заслон."
]
const MASTERY := [
	"Сбей два заряда ядром или вспышкой", "Пройди все восемь ворот",
	"Доставь все восемь фляг", "Срази трёх ос одной вспышкой",
	"Собери все шесть огней", "Ни разу не попади под крюк",
	"Выпусти всех шестерых", "Собери руду из всех восьми жил",
	"Увернись от каждого удара жала", "Уничтожь все шесть мортир",
	"Разбей все шесть пар", "Взорви котёл за два открытия",
	"Поймай письмо до второго столба", "Сохрани 75% прочности торговца",
	"Доставь шёлк без ремонта"
]
const CREW := ["Канонерка", "Страж", "Механик"]
const PERKS := [
	["9 урона каждые 1,5 с", "Вспышка бьёт на 12 сильнее"],
	["Щит раз в 16 секунд", "Вспышка возвращает щит"],
	["Ремонт 6 ед. за 10 секунд", "Вспышка чинит ещё 8 ед."]
]
const FIRST_CLEAR := [60,75,90,105,120,160,135,150,200,165,180,240,100,150,165]
# Same enemy codes as the original voyage. The final group of mission 6
# contains a single captain so that reinforcements follow the boss's rhythm.
const SQUADS := [
	[["1","11","3","21","31","2","113","211","41","22"], ["11","21","13","2","41","32","231","211","42","221"]],
	[["13","1","12","31","22","11","4","13","23","41"], ["21","4","13","11","31","24","32","11","24","41"]],
	[["2","11","21","3","42","11","31","23","22","114"], ["31","12","24","21","33","221","113","14","23","224"]],
	[["31","133","33","4","33333","23","31","13","33333","21"], ["33","433","21","333333","23","331","13","33333","23","43"]],
	[["21","23","4","131","42","13","231","14","22","214"], ["13","22","431","23","24","31","113","223","44","221"]],
	[["11","31","22","41","431","22","113","24","313","42","224"], ["231","44","22","341","211","42","6"]],
	[["7","11","3","21","31","7","22","13","14","11"], ["13","71","2","21","13","43","71","32","111","23"]],
	[["31","11","22","7","133","21","43","11","71","12"], ["71","13","7","111","21","44","71","33","21","17"]],
	[["9","111","29","7","81","33","92","41","19","73"], ["19","71","22","39","81","S"]],
	[["1","11","7","13","21","41","19","31","7","13"], ["21","13","2","21","13","22","31","41","92","13"]],
	[["91","11","13","71","12","9","111","14","21","93"], ["91","7","12","33","81","91","72","32","41","19"]],
	[["87","9","111","24","73","19","81","32","74","23"], ["71","39","28","13","74","K"]]
]
const HIGH_RISK := {
	Job.ORE: ["89","17","92","13","81","74","29","73","71","89"],
	Job.BATTERY: ["71","43","13","7","14","19","73","41","11","47"]
}
const OBJECTIVES := {
	Job.BRIDGE: ["Спасено",4,6], Job.ORE: ["Жилы",5,8],
	Job.BATTERY: ["Мортиры",4,6], Job.CRYSTAL: ["Пары",4,6]
}
# [second, kind, height]. Mines track the convoy until the warning appears.
# Their approach time varies separately from formation / lane randomness.
const EVENTS := [
	[[],[[10,3,377]]],
	[
		[[1,0,320],[8,0,490],[15,0,235],[22,0,440]],
		[[1,0,500],[8,0,225],[11.5,3,377],[15,0,415],[22,0,260]]
	],
	[
		[[1,1,285],[8,1,505],[11,3,377],[15,1,240],[22,1,465]],
		[[1,1,485],[5,3,377],[8,1,220],[15,1,450],[18,3,377],[22,1,300]]
	],
	[
		[[7,3,377],[23,3,377]],
		[[15,3,377]]
	],
	[
		[[1,2,490],[6,0,265],[10,2,255],[15,3,377],[19,2,520],[24,0,370]],
		[[1,0,250],[5,2,220],[9,3,377],[13,2,470],[18,0,285],[23,2,245],[26,3,377]]
	],
	[
		[[1,0,480],[7,3,377],[12,0,265],[17,3,377],[23,0,475]],
		[[6,3,377]]
	],
	[[[6,0,292],[18,0,468]],[[6,0,485],[18,0,267]]],
	[[[13,3,377]],[[10,3,377]]],
	[[[12,3,377],[23,3,377]],[]],
	[[[15,3,377]],[[5,3,377],[20,3,377]]],
	[[],[]],
	[[[8,3,377],[20,3,377]],[]]
]
const FLIGHT_SPEED := 224.0
const MARK_RADIUS := 88.0
const MARK_LIMIT := 470.0
const GATE_ROOM := 103.0

# Scalar route state is saved at a safe stop with the two RNG states.
var log := {"early":false,"merchant":0,"silk":3,"mended":false,"sails":0,"breach":0,
	"returned":0,"counter":0,"streak":0,"seals":0}
var timing := RandomNumberGenerator.new()
var plan: Array = []
var job: int
var obstacles: Array[Dictionary] = []
var index := 0
var passed := 0
var found := 0
var intercepted := 0
var swarm_best := 0
var hooked := 0
var risky := false
var stings := 0
var escaped := false
var openings := 0

func waves(leg: int) -> Array:
	if leg == 1 and risky:
		return HIGH_RISK[job].duplicate()
	return SQUADS[job][leg].duplicate()

func fork_title() -> String:
	return FORKS[job][int(risky)][0]

func _init(id: int, route_seed: int):
	job = id
	timing.seed = route_seed

func start_leg(leg: int):
	obstacles.clear()
	index = 0
	plan = EVENTS[job][leg].duplicate(true) if job < EVENTS.size() else []
	for event in plan:
		if event[1] == Event.MINE:
			# On the pass wait until both ships have cleared the preceding gate.
			event[0] += timing.randf_range(-0.45 if job == Job.PASS else -1.75,1.75)

func scroll(elapsed: float, dt: float):
	while index < plan.size() and elapsed >= plan[index][0]:
		var data: Array = plan[index]
		obstacles.append({"kind":data[1],"p":Vector2(1350,data[2]),"marked":false,"leading":false,"safe":true})
		index += 1
	for obj in obstacles:
		obj.p.x -= FLIGHT_SPEED * dt

func settled() -> bool:
	return obstacles.is_empty() and index == plan.size()

func success() -> bool:
	if job in OBJECTIVES:
		return found >= OBJECTIVES[job][1]
	match job:
		Job.MAIL: return found > 0
		Job.TENT: return log.merchant > 0
		Job.SILK: return log.silk > 0 if risky else log.breach >= 4
		Job.PASS: return passed >= 5
		Job.WATER: return found >= 5
		Job.LIGHT: return found >= 4
	return true

func mastered() -> bool:
	if job in OBJECTIVES:
		return found == OBJECTIVES[job][2]
	match job:
		Job.DEPARTURE: return intercepted >= 2
		Job.MAIL: return log.early
		Job.TENT: return log.merchant >= 75
		Job.SILK: return risky and log.silk > 0 and not log.mended
		Job.PASS: return passed == 8
		Job.WATER: return found == 8
		Job.SWARM: return swarm_best >= 3
		Job.LIGHT: return found == 6
		Job.CORSAIR: return hooked == 0
		Job.STING: return stings == 0
		Job.KEEP: return openings in [1,2]
	return false

func counter() -> String:
	if escaped:
		return "Босс ушёл из боя"
	if job in OBJECTIVES:
		var goal: Array = OBJECTIVES[job]
		return "%s  %d / %d" % [goal[0],found,goal[2] if success() else goal[1]]
	match job:
		Job.DEPARTURE: return "Перехваты  %d / 2" % mini(intercepted,2)
		Job.PASS: return "Ворота  %d / %d" % [passed,5 if passed<5 else 8]
		Job.WATER: return "Фляги  %d / %d" % [found,5 if found<5 else 8]
		Job.SWARM: return "Осы за вспышку  %d / 3" % swarm_best
		Job.LIGHT: return "Огни  %d / %d" % [found,4 if found<4 else 6]
		Job.CORSAIR: return "Паруса  %d / 3" % log.sails
		Job.MAIL: return "Письмо у нас" if found else "Перехвати письмо"
		Job.TENT: return "Торговец  %d%%" % log.merchant if log.merchant else "Освободи торговца"
		Job.SILK: return "Крепления  %d / 3"%log.silk if risky else "Заслон  %d / 4"%log.breach
		Job.STING: return "Удары жала  %d" % stings
		Job.KEEP: return "Открытия котла  %d" % openings
	return ""
