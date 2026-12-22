extends RefCounted
## Each trip has two legs with a stop for supplies. Gates and pickups follow a
## separate authored timeline. A random enemy wave can never replace an objective.
enum Job { DEPARTURE, PASS, WATER, SWARM, LIGHT, CORSAIR }
enum Ally { GUNNER, SHIELD, ENGINEER }
enum Event { GATE, FLASK, LANTERN, MINE }
enum Place { PORT, ROCKS, SUN, WELLS, BEACON, HIVE, FORT }
const COUNT := 6
const LABELS := ["Первый караван", "Сухое русло", "Три колодца", "Рой в полдень", "Последний маяк", "Красный корсар"]
const PLACES := [Place.PORT, Place.ROCKS, Place.WELLS, Place.HIVE, Place.BEACON, Place.FORT]
const TASKS := [
	"Доведи караван до перевала.",
	"Проведи связку через 5 из 8 ворот.",
	"Собери 5 из 8 фляг с водой.",
	"Отбей налёт механических ос.",
	"Собери 4 из 6 огней для маяка.",
	"Победи корсара у крепости."
]
const MASTERY := [
	"Сбей два заряда ядром или вспышкой", "Пройди все восемь ворот",
	"Доставь все восемь фляг", "Срази трёх ос одной вспышкой",
	"Собери все шесть огней", "Ни разу не попади под крюк"
]
const CREW := ["Канонерка", "Страж", "Механик"]
const PERKS := [
	["Огонь каждые 1,5 с", "Вспышка бьёт на 12 сильнее"],
	["Щит раз в 16 секунд", "Вспышка возвращает щит"],
	["Ремонт 6 ед. за 10 секунд", "Вспышка чинит ещё 8 ед."]
]
const FIRST_CLEAR := [60,75,90,105,120,160]
# Same enemy codes as the original voyage. The final group of mission 6
# contains a single captain so that reinforcements follow the boss's rhythm.
const SQUADS := [
	[["1","11","3","21","31","2","113","211","41","22"], ["11","21","13","2","41","32","231","211","42","221"]],
	[["13","1","12","31","22","11","4","13","23","41"], ["21","4","13","11","31","24","32","11","24","41"]],
	[["2","11","21","3","42","11","31","23","22","114"], ["31","12","24","21","33","221","113","14","23","224"]],
	[["31","133","33","4","33333","23","31","13","33333","21"], ["33","433","21","333333","23","331","13","33333","23","43"]],
	[["21","23","4","131","42","13","231","14","22","214"], ["13","22","431","23","24","31","113","223","44","221"]],
	[["11","31","22","41","431","22","113","24","313","42","224"], ["231","44","22","341","211","42","6"]]
]
# Triples are [activation second, obstacle type, altitude of its safe centre].
const EVENTS := [
	[[],[]],
	[
		[[1,0,320],[8,0,490],[15,0,235],[22,0,440]],
		[[1,0,500],[8,0,225],[15,0,415],[22,0,260]]
	],
	[
		[[1,1,285],[8,1,505],[11,3,510],[15,1,240],[22,1,465]],
		[[1,1,485],[5,3,495],[8,1,220],[15,1,450],[18,3,443],[22,1,300]]
	],
	[
		[[2,3,360],[9,3,225],[17,3,505],[26,3,350]],
		[[2,3,480],[8,3,310],[14,3,185],[21,3,450],[29,3,375]]
	],
	[
		[[1,2,490],[6,0,265],[10,2,255],[15,3,255],[19,2,520],[24,0,370]],
		[[1,0,250],[5,2,220],[9,3,245],[13,2,470],[18,0,285],[23,2,245],[26,3,290]]
	],
	[
		[[1,0,480],[6,3,470],[10,0,265],[16,3,255],[22,0,475],[27,3,455]],
		[[1,3,315],[7,3,505],[11,3,225]]
	]
]
const FLIGHT_SPEED := 224.0
const GATE_ROOM := 103.0
const CATCH_RADIUS := 91.0
const MINE_RADIUS := 77.0

var job: int
var obstacles: Array[Dictionary] = []
var index := 0
var passed := 0
var found := 0
var intercepted := 0
var swarm_best := 0
var hooked := 0

func _init(id: int):
	job = id

func start_leg():
	obstacles.clear()
	index = 0

func scroll(leg: int, elapsed: float, dt: float):
	var plan: Array = EVENTS[job][leg]
	while index < plan.size() and elapsed >= plan[index][0]:
		var data: Array = plan[index]
		obstacles.append({"kind":data[1],"p":Vector2(1350,data[2]),"leading":false,"safe":true})
		index += 1
	for obj in obstacles:
		obj.p.x -= FLIGHT_SPEED * dt

func settled(leg: int) -> bool:
	return obstacles.is_empty() and index == EVENTS[job][leg].size()

func success() -> bool:
	match job:
		Job.PASS: return passed >= 5
		Job.WATER: return found >= 5
		Job.LIGHT: return found >= 4
	return true

func mastered() -> bool:
	match job:
		Job.DEPARTURE: return intercepted >= 2
		Job.PASS: return passed == 8
		Job.WATER: return found == 8
		Job.SWARM: return swarm_best >= 3
		Job.LIGHT: return found == 6
		Job.CORSAIR: return hooked == 0
	return false

func counter() -> String:
	match job:
		Job.DEPARTURE: return "Перехваты  %d / 2" % mini(intercepted,2)
		Job.PASS: return "Ворота  %d / %d" % [passed,5 if passed<5 else 8]
		Job.WATER: return "Фляги  %d / %d" % [found,5 if found<5 else 8]
		Job.SWARM: return "Осы за вспышку  %d / 3" % swarm_best
		Job.LIGHT: return "Огни  %d / %d" % [found,4 if found<4 else 6]
		Job.CORSAIR: return "Захваты  %d" % hooked
	return ""
