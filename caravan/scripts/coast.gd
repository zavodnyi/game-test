extends RefCounted
## Each trip has two legs with a stop for supplies. Gates and pickups follow a
## separate authored timeline. A random enemy wave can never replace an objective.
enum Job { DEPARTURE, PASS, WATER, SWARM, LIGHT, CORSAIR, BRIDGE, ORE, STING, BATTERY, CRYSTAL, KEEP, MAIL, TENT, SILK, RAMS, DANCE, LOOP,
	MEDIC, GLASS, CLOCK, TWINS, RANGE, SLALOM, RETURN,
	SLIDE, FEINT, CHAINFALL, TUNNEL, SAPPERS, CALDERA, QUARRY, SCOUT, FREEDOM, REFUGE, BANK, NARROWS, CROSSFIRE,
	FLATS, TWILIGHT, SHELL, LEVIATHAN, EDGE, SPRINGS, MIRAGE, DIVERS, THAW, PRISM, HAZE, MANTA, CARGO, LETTER, DOVE, LAMP, FACET, CRACK, ADRIFT }
enum Ally { GUNNER, SHIELD, ENGINEER }
enum Event { GATE, FLASK, LANTERN, MINE, LETTER, CHAIN, HARPOON, FUSE, RIGGING, SAIL, STAFF, MAST, AID, BOAT, VANE, FLAG, RESCUE, RELIC, INGOT, PENNANT, RAFT, COVER, ARCH, VENT, DINGHY, WATER, MARKET, NOTE, WICK }
enum Place { PORT, ROCKS, SUN, WELLS, BEACON, HIVE, FORT, AQUEDUCT, MINE, SHRINE, WALL, CAVES, FOUNDRY, BAZAAR, NIGHT, TERRACE, VOLCANO, SALT, ICE, PALACE }
# Values of Job are permanent save keys. Only STORY defines their order.
const STORY := [0,1,12,2,3,13,14,15,16,17,4,5,6,25,7,26,8,27,9,28,10,29,30,11,38,39,40,41,42,43,44,45,46,47,48,49]
const PAGES := [[0,1,12,2,3,13],[14,15,16,17,4,5],[6,25,7,26,8,27],[9,28,10,29,30,11],
	[18,19,20,21],[22,23,24],[31,32,33,34],[35,36,37],
	[38,39,40,41,42,43],[44,45,46,47,48,49],[50,51,52,53],[54,55,56]]
const PAGE_ORDER := [0,1,2,3,8,9,4,5,6,7,10,11]
const PAGE_NAMES := ["Янтарный берег  I","Янтарный берег  II","Алые скалы  I","Алые скалы  II",
	"Дела берега","Кубок берега","Дела скал","Кубок скал","Соляное море  I","Соляное море  II","Дела моря","Кубок моря"]
const SIDE := {Job.MEDIC:Job.MAIL,Job.GLASS:Job.TENT,Job.CLOCK:Job.RAMS,Job.TWINS:Job.LOOP,
	Job.RANGE:Job.MAIL,Job.SLALOM:Job.PASS,Job.RETURN:Job.LIGHT,
	Job.QUARRY:Job.SLIDE,Job.SCOUT:Job.FEINT,Job.FREEDOM:Job.CHAINFALL,Job.REFUGE:Job.SAPPERS,
	Job.BANK:Job.TUNNEL,Job.NARROWS:Job.BATTERY,Job.CROSSFIRE:Job.CALDERA,
	Job.CARGO:Job.FLATS,Job.LETTER:Job.SHELL,Job.DOVE:Job.MIRAGE,Job.LAMP:Job.HAZE,
	Job.FACET:Job.PRISM,Job.CRACK:Job.SHELL,Job.ADRIFT:Job.HAZE}
const KITS := {Job.RANGE:1,Job.SLALOM:2,Job.RETURN:0,Job.BANK:0,Job.NARROWS:1,Job.CROSSFIRE:2,Job.FACET:0,Job.CRACK:3,Job.ADRIFT:1}
const COUNT := Job.ADRIFT + 1
const BOSS_JOBS := [Job.CORSAIR,Job.STING,Job.KEEP,Job.CHAINFALL,Job.CALDERA,Job.LEVIATHAN,Job.MIRAGE,Job.MANTA]

static func sheet(id: int) -> int:
	for i in PAGES.size():
		if id in PAGES[i]:
			return i
	return 0

static func number(id: int) -> String:
	if id in KITS:
		return "И%d"%(KITS.keys().find(id)+1)
	if id in SIDE:
		return "П%d"%(id-Job.CARGO+9 if id>=Job.CARGO else id-Job.QUARRY+5 if id>=Job.QUARRY else id-Job.MEDIC+1)
	return str(STORY.find(id)+1)

static func cliffs(id: int) -> bool:
	return (id >= Job.BRIDGE and id <= Job.KEEP) or (id>=Job.SLIDE and id<Job.FLATS)

static func salt(id: int) -> bool:
	return id>=Job.FLATS and id<COUNT

const PER_REGION := 6
const REGIONS := ["Янтарный берег","Алые скалы","Соляное море"]
const DETOUR_HEAL := 20
const RISK_BONUS := 85
# The choice applies to the second leg only, independently of the camp card.
const FORKS := {
	Job.EDGE: [
		["Белая дуга","Арки на зеркальной глади","Ремонт у ледокола",0],
		["Путь гейзеров","Обходи трещины","Остерегайся ныряльщиков",0]],
	Job.TUNNEL: [
		["Акведук","Два замка в воротах","Обход через водопады",0],
		["Шахта","Три замка в воротах","Короткие очереди по рунам",2]],
	Job.QUARRY: [
		["Каменоломня","Глыбы без охраны","Мастерская у причала",0],
		["Золотой карьер","Слитки под охраной","Берегись щитоносцев",0]],
	Job.LOOP: [
		["Каньон","Впереди тараны", "У выхода жди магов",0],
		["Дюны","Маги и засады", "У выхода жди тараны",3]],
	Job.SILK: [
		["Сталь","Против щитоносцев", "Урон орудия +20%",0],
		["Шёлк","Убереги тюк от налётов", "Без ремонта за звезду",3]],
	Job.ORE: [
		["Верхний рудник", "На пути щитоносцы.", "Шахтёры починят корабль.", 0],
		["Золотая шахта", "Засада из мортир", "и быстрых перехватчиков.", 1]],
	Job.BATTERY: [
		["Обход стены", "Вдоль реки дежурят маги.", "В порту есть мастерская.", 3],
		["Прямой штурм", "Щитоносцы и тараны", "прикрывают мортиры.", 0]]
}
const HINTS := [
	"Для очереди задержи прицел на враге","Наводи прицел на зелёные кольца ворот",
	"Наведи прицел на флягу, чтобы забрать её","Прибереги вспышку для стаи летунов",
	"Отмечай прицелом огни и кольца ворот","Отмечай ворота. У крепости жди крюк!",
	"Стреляй по клеткам, чтобы освободить пленников",
	"Разбивай жилы. Осколки заденут врагов рядом",
	"После рывка перехватчика наведи прицел снова",
	"Целься в ракету, чтобы отправить её обратно",
	"Разбей оба кристалла с разницей до 4 секунд",
	"Сбивай ракеты и береги вспышку для пушек",
	"Ищи красный вымпел. Сбей парус и коснись письма",
	"Сбей цепь. Защити бирюзовый тент и грузы",
	"На привале выбери груз или стальное усиление",
	"Бей по двигателям до красной черты",
	"Следи за передачей жезла. Нажми на сияющий камень",
	"Следи за мачтой. На привале будет развилка",
	"Сначала забери аптечку, потом коснись лодки",
	"Тараны разбивают лампы. Бей по двигателям",
	"Разверни флюгеры, чтобы вернуть запас времени",
	"Сбей сигнальную ракету, чтобы найти лодку",
	"Дождись совмещения мишеней и отпусти тетиву",
	"Наводи прицел на замки перед воротами",
	"Отражай ракеты точным выстрелом. Вспышка их сжигает",
	"Разбей глыбу до золотой черты",
	"Бей по стрелку с пером. Кукла отнимет заряд",
	"Разбей якоря. Под щитом Рада неуязвима",
	"Бей по зелёным замкам по порядку",
	"Сбей подрывника до сброса бомбы",
	"Заряди зеркала выстрелом по сверкающему стеклу",
	"Расколи глыбу и коснись слитка",
	"Коснись зелёного флага. Красный обманет",
	"Сбей якорь и коснись освобождённой баржи",
	"Расчищай путь ударами по трещинам",
	"Бей в зеркало. Луч пробьёт камень за ним",
	"Дождись линии и пробей оба тарана",
	"Коснись щита вне красной линии огня",
	"Веди прицел к ледяной арке заранее",
	"У настоящего мага видна тёмная тень",
	"Два попадания подряд расколют лёд",
	"Прикрой ледокол. У змея бей по яркой пластине",
	"Следи за трещинами. Целься в безопасный проход",
	"Уведи корабль от трещины к синей метке",
	"Ищи тень. Отражения лишат заряда",
	"Следи за кругами. Бей сразу после всплытия",
	"Разбей ледяную клетку и коснись лодки",
	"Выстрели в зеркало, затем в отражённый луч",
	"Следи за вспышками торпед в тумане",
	"Отрази луч, сбей кристалл на хвосте и атакуй",
	"Забери воду и обменяй её у соляной лавки",
	"Разбей тайник. Коснись письма, пока оно летит",
	"Бей по замкам в порядке золотых меток",
	"Лови огни. Пропущенный огонь гасит фитиль",
	"Сбей золотую грань, затем голубую",
	"Заморозь жука, расколи его вторым выстрелом",
	"Защищай льдину. Бей по летящим торпедам"]
const LABELS := ["Первый караван", "Сухое русло", "Три колодца", "Рой в полдень", "Последний маяк", "Красный корсар",
	"В тени моста", "Золотые жилы", "Жало нефрита", "Огневые точки", "Хрустальный грот", "Крепость на ходу", "Почтовый вымпел","Бирюзовый тент","Шёлк или сталь","Каменный нос","Пляска ковров","Петля в песке",
	"Лекарь в пути","Стеклодув","Песчаные часы","Братья по ветру","Один выстрел","Слалом","Возврат отправителю",
	"Каменная лавина","Ложная тревога","Горячие цепи","Тоннель","Подрывники","Пасть вулкана","Груз каменотёса","Сигнальщик","Отбитый молот","Запасной пролёт","Отскок","Узкое горло","По обе стороны",
	"Белая гладь",
	"Двойники",
	"Ледяное стекло",
	"Ледяной левиафан",
	"По тонкой кромке",
	"Бурлящая соль",
	"Королева миражей",
	"Мёртвая зыбь",
	"Колёса во льду",
	"Преломление",
	"Через туман",
	"Зеркальная манта",
	"Соль для порта",
	"Письмо подо льдом",
	"Крылья на привязи",
	"Ночная смена",
	"Чистая грань",
	"Треск льда",
	"Без руля"]
const PLACES := [Place.PORT, Place.ROCKS, Place.WELLS, Place.HIVE, Place.BEACON, Place.FORT,
	Place.AQUEDUCT, Place.MINE, Place.SHRINE, Place.WALL, Place.CAVES, Place.FOUNDRY, Place.SUN, Place.BAZAAR, Place.NIGHT, Place.ROCKS, Place.NIGHT, Place.SUN,
	Place.WELLS, Place.NIGHT, Place.SUN, Place.BAZAAR, Place.ROCKS, Place.AQUEDUCT, Place.BEACON,
	Place.ROCKS,Place.TERRACE,Place.WALL,Place.CAVES,Place.AQUEDUCT,Place.FOUNDRY,Place.MINE,Place.TERRACE,Place.WALL,Place.ROCKS,Place.CAVES,Place.WALL,Place.FOUNDRY,
	17,
	19,
	18,
	17,
	17,
	18,
	19,
	17,
	18,
	19,
	17,
	18,
	17,
	18,
	19,
	19,
	19,
	18,
	17]
const TASKS := [
	"Выбери три цели и прикрой груз.",
	"Отметь прицелом 5 из 8 ворот.",
	"Доставь 5 из 8 фляг воды.",
	"Отбей налёт крылатых хищников.",
	"Зажги 4 огня и разбей 3 батареи.",
	"Победи корсара у крепости.",
	"Освободи 4 из 6 пленников.",
	"Разбей 5 из 8 золотых жил.",
	"Бей в гонг и победи скорпиона.",
	"Уничтожь 4 из 6 мортир.",
	"Разбей 4 из 6 пар кристаллов.",
	"Разбей пушки и взорви котёл.",
	"Останови курьера и забери письмо.",
	"Доведи торговца до причала.",
	"Защити тюк или прорви заслон.",
	"Останови 5 из 8 таранов.",
	"Прерви 5 из 8 ритуалов.",
	"Сохрани хотя бы одну снасть.",
	"Передай аптечки четырём лодкам.",
	"Доставь хрупкие лампы.",
	"Долети, пока не кончился песок.",
	"Спаси обе лодки и доведи до порта.",
	"12 мишеней, только 9 болтов.",
	"Открой 14 из 16 ворот.",
	"Верни 12 ракет противнику.",
	"Разбей 11 из 16 глыб.",
	"Сбей 8 из 12 стрелков.",
	"Разоружи Раду и потопи флагман.",
	"Открой 9 из 12 ворот.",
	"Сохрани хотя бы одну опору.",
	"Победи дракона Огненной горы.",
	"Доставь 8 из 12 слитков.",
	"Пройди 10 из 14 сигналов.",
	"Освободи 8 из 12 барж.",
	"Пробей 9 из 12 завалов.",
	"Пробей 9 стен рикошетом.",
	"Останови 14 из 20 таранов.",
	"Укройся от 10 из 14 залпов.",
	"Проведи караван через 10 арок.",
	"Сбей 8 магов среди двойников.",
	"Расколи 10 ледяных панцирей.",
	"Разбей броню и победи змея.",
	"Обойди 9 выбросов соли.",
	"Избеги 11 выбросов.",
	"Одолей королеву и двойников.",
	"Останови 10 ныряльщиков.",
	"Спаси 8 из 12 лодок.",
	"Открой 9 шлюзов лучом.",
	"Перехвати 11 торпед.",
	"Победи Зеркальную манту.",
	"Обменяй воду на 8 мешков.",
	"Собери 8 частей письма.",
	"Выпусти 9 белых голубей.",
	"Не дай фонарю погаснуть.",
	"Настрой 9 отражателей.",
	"Разбей 11 панцирей.",
	"Перехвати 13 торпед."]
const MASTERY := [
	"Сбей два заряда ядром или вспышкой", "Пройди все восемь ворот",
	"Доставь все восемь фляг", "Срази трёх летунов одной вспышкой",
	"Собери все шесть огней", "Ни разу не попади под крюк",
	"Выпусти всех шестерых", "Собери руду из всех восьми жил",
	"Увернись от каждого удара жала", "Уничтожь все шесть мортир",
	"Разбей все шесть пар", "Взорви котёл за два открытия",
	"Поймай письмо до второго столба", "Сохрани 75% прочности торговца",
	"Доставь шёлк без ремонта", "Сбей три тарана до разгона",
	"Прерви три ритуала подряд", "Не дай задеть мачту",
	"Доставь ещё одну аптечку","Сохрани все пять ламп","Сохрани 20 секунд в запасе",
	"Проведи обе лодки без урона","Ни одного промаха","Пройди все ворота","Полная вспышка на финише",
	"Расколи 10 глыб до черты",
	"Сбей 10 стрелков без обманок",
	"Перехвати три якоря подряд",
	"Открой все ворота",
	"Обе опоры целы",
	"Отрази пламя без промаха",
	"Собери все 12 слитков",
	"Не пропусти ни одного сигнала",
	"Спаси все 12 барж",
	"Пройди все 12 завалов",
	"Разбей все 12 стен",
	"Пробей 6 пар одним болтом",
	"Избеги всех 14 залпов",
	"Пройди все 14 арок",
	"Ни разу не задень иллюзию",
	"Расколи 12 панцирей",
	"Сбереги все секции ледокола",
	"Пройди все 12 участков",
	"Пройди все 14 гейзеров",
	"Не попади ни в одну копию",
	"Сбей 6 за первые 2,5 с",
	"Освободи все 12 лодок",
	"Открой все 12 шлюзов",
	"Перехвати все 14 торпед",
	"Отрази каждый луч манты",
	"Привези 12 мешков соли",
	"Собери все 12 обрывков",
	"Выпусти всех 12 голубей",
	"Сохрани полный фитиль",
	"Не ошибись ни разу",
	"Разбей 12 без пропуска",
	"Перехвати все 16 торпед"]
const CREW := ["Канонерка", "Страж", "Механик"]
const PERKS := [
	["9 урона каждые 1,5 с", "Вспышка бьёт на 12 сильнее"],
	["Щит раз в 16 секунд", "Вспышка возвращает щит"],
	["Ремонт 6 ед. за 10 секунд", "Вспышка чинит ещё 8 ед."]
]
const FIRST_CLEAR := [60,75,90,105,120,160,135,150,200,165,180,240,100,150,165,170,180,185,170,180,195,205,140,150,175,
	170,185,260,195,210,310,195,200,215,220,180,185,200,
	225,
	240,
	250,
	335,
	255,
	265,
	360,
	275,
	280,
	290,
	300,
	420,
	245,
	250,
	270,
	290,
	200,
	215,
	225]
# Scarlet Cliffs use formation-driven legs instead of the coast clock.
const SQUADS := [
	[],[],[],[],[],[],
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
	[],[],[],[],[],[],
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
var log := {"copies":0,"wick":4,"iceboat":4,"water":0,"quick":0,"frost_chain":0,"frost_best":0,"rays":0,"false_hits":0,"piers":2,"chain_best":0,"reflections":0,"burns":0,"doubles":0,
	"treasure":false,"aims":0,"kits":0,"lamps":5,"sand":138.0,"boats":[0,0],"bolts":0,"missed":0,"full":false,
	"early":false,"merchant":0,"silk":3,"mended":false,"sails":0,"breach":0,
	"fast":0,"chain":0,"best":0,"mast":3,"battery":0,"returned":0,"counter":0,"streak":0,"seals":0}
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
	plan = EVENTS[job][leg].duplicate(true) if job>=Job.BRIDGE and job<=Job.KEEP else []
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
		if job==Job.SLALOM and not obj.marked and obj.p.x>MARK_LIMIT:
			obj.p.y=clampf(obj.p.y+sin(elapsed*3.5)*dt*135,202,520)
		if obj.kind==Event.STAFF and obj.p.x<1070 and not obj.has("ready"):
			obj.ready = true
			obj.p.y = 730-obj.p.y

func settled() -> bool:
	return obstacles.is_empty() and index == plan.size()

func success() -> bool:
	if salt(job):
		if job==Job.LAMP: return log.wick>0
		if job==Job.LEVIATHAN: return log.iceboat>0
		return found>=SALT_GOALS[job-Job.FLATS][1]
	if job in OBJECTIVES:
		return found >= OBJECTIVES[job][1]
	match job:
		Job.SLIDE: return found>=11
		Job.FEINT: return found>=8
		Job.CHAINFALL: return true
		Job.TUNNEL: return found>=9
		Job.SAPPERS: return log.piers>0
		Job.CALDERA: return true
		Job.QUARRY: return found>=8
		Job.SCOUT: return found>=10
		Job.FREEDOM: return found>=8
		Job.REFUGE: return found>=9
		Job.BANK: return found>=9
		Job.NARROWS: return found>=14
		Job.CROSSFIRE: return found>=10
		Job.MEDIC: return found>=4
		Job.GLASS: return log.lamps>0
		Job.CLOCK: return log.sand>0
		Job.TWINS: return log.boats.min()>0
		Job.RANGE: return found==12
		Job.SLALOM: return passed>=14
		Job.RETURN: return log.counter>=12
		Job.DEPARTURE: return log.merchant > 0 and log.aims>=3
		Job.RAMS, Job.DANCE: return found >= 5
		Job.LOOP: return log.mast > 0
		Job.MAIL: return found > 0
		Job.TENT: return log.merchant > 0
		Job.SILK: return log.silk > 0 if risky else log.breach >= 4
		Job.PASS: return passed >= 5
		Job.WATER: return found >= 5
		Job.LIGHT: return found >= 4 and log.battery >= 3
	return true

func mastered() -> bool:
	if salt(job):
		match job:
			Job.LAMP: return log.wick==4
			Job.LEVIATHAN: return log.iceboat==4
			Job.MANTA: return log.burns==0 and log.rays>=2
			Job.MIRAGE,Job.TWILIGHT,Job.FACET: return log.copies==0
			Job.DIVERS: return log.quick>=6
			Job.CRACK: return log.frost_best>=12
		return found>=SALT_GOALS[job-Job.FLATS][2]
	if job in OBJECTIVES:
		return found == OBJECTIVES[job][2]
	match job:
		Job.SLIDE: return log.fast>=10
		Job.FEINT: return found>=10 and log.false_hits==0
		Job.CHAINFALL: return log.chain_best>=3
		Job.TUNNEL: return found==12
		Job.SAPPERS: return log.piers==2
		Job.CALDERA: return log.burns==0 and log.reflections>=2
		Job.QUARRY: return found==12
		Job.SCOUT: return found==14
		Job.FREEDOM: return found==12
		Job.REFUGE: return found==12
		Job.BANK: return found==12
		Job.NARROWS: return log.doubles>=6
		Job.CROSSFIRE: return found==14
		Job.DEPARTURE: return intercepted >= 2
		Job.MEDIC: return log.kits>0
		Job.GLASS: return log.lamps==5
		Job.CLOCK: return log.sand>=20
		Job.TWINS: return log.boats.min()==3
		Job.RANGE: return log.missed==0
		Job.SLALOM: return passed==16
		Job.RETURN: return log.full
		Job.RAMS: return log.fast >= 3
		Job.DANCE: return log.best >= 3
		Job.LOOP: return log.mast == 3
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
	if salt(job):
		var data: Array = SALT_GOALS[job-Job.FLATS]
		match job:
			Job.LAMP: return "Фитиль %d/4"%log.wick
			Job.LEVIATHAN: return "Ледокол %d/4"%log.iceboat
			Job.MIRAGE: return "Ложные цели %d"%log.copies
			Job.MANTA: return "Лучи %d • Ожоги %d"%[log.rays,log.burns]
			Job.DIVERS: return "Сбито %d/10 • Быстро %d/6"%[found,log.quick]
			Job.CARGO: return "Соль %d/8 • Вода %d"%[found,log.water]
			Job.CRACK: return "Сбито %d/11 • Серия %d/12"%[found,log.frost_best]
		return "%s %d/%d"%[data[0],found,data[2] if success() else data[1]]
	if job in OBJECTIVES:
		var goal: Array = OBJECTIVES[job]
		return "%s  %d / %d" % [goal[0],found,goal[2] if success() else goal[1]]
	match job:
		Job.SLIDE: return "Глыбы %d/11 • Рано %d/10"%[found,log.fast]
		Job.FEINT: return "Стрелки %d/8 • Ложные %d"%[found,log.false_hits]
		Job.CHAINFALL: return "Цепь %d • Лучшая %d/3"%[log.chain,log.chain_best]
		Job.TUNNEL: return "Ворота %d/9"%found
		Job.SAPPERS: return "Опоры %d/2 • Сбито %d"%[log.piers,found]
		Job.CALDERA: return "Отражено %d • Ожоги %d"%[log.reflections,log.burns]
		Job.QUARRY: return "Слитки %d/8"%found
		Job.SCOUT: return "Сигналы %d/10"%found
		Job.FREEDOM: return "Баржи %d/8"%found
		Job.REFUGE: return "Завалы %d/9"%found
		Job.BANK: return "Рикошеты %d/9"%found
		Job.NARROWS: return "Тараны %d/14 • Пары %d/6"%[found,log.doubles]
		Job.CROSSFIRE: return "Укрытия %d/10"%found
		Job.DEPARTURE: return "Прицел  %d / 3"%log.aims if log.aims<3 else "Заряды %d/2 • Груз %d%%" % [mini(intercepted,2),log.merchant]
		Job.PASS: return "Ворота  %d / %d" % [passed,5 if passed<5 else 8]
		Job.WATER: return "Фляги  %d / %d" % [found,5 if found<5 else 8]
		Job.SWARM: return "Летуны за вспышку  %d / 3" % swarm_best
		Job.LIGHT: return "Огни %d/6  •  Батареи %d/3" % [found,log.battery]
		Job.RAMS: return "Тараны %d/5  •  Рано %d/3"%[found,log.fast]
		Job.DANCE: return "Ритуалы %d/5  •  Серия %d"%[found,log.chain]
		Job.LOOP: return "Снасти %d/3"%log.mast
		Job.CORSAIR: return "Паруса  %d / 3" % log.sails
		Job.MEDIC: return "Запас %d  •  Лодки %d/4"%[log.kits,found]
		Job.GLASS: return "Лампы  %d / 5"%log.lamps
		Job.CLOCK: return "Песок  %d с"%ceili(log.sand)
		Job.TWINS: return "Лодки  %d/3 • %d/3"%log.boats
		Job.RANGE: return "Цели %d/12  •  Болты %d"%[found,9-log.bolts]
		Job.SLALOM: return "Ворота %d / 16"%passed
		Job.RETURN: return "Отражено %d / 12"%log.counter
		Job.MAIL: return "Письмо у нас" if found else "Перехвати письмо"
		Job.TENT: return "Торговец  %d%%" % log.merchant if log.merchant else "Освободи торговца"
		Job.SILK: return "Крепления  %d / 3"%log.silk if risky else "Заслон  %d / 4"%log.breach
		Job.STING: return "Удары жала  %d" % stings
		Job.KEEP: return "Открытия котла  %d" % openings
	return ""

const SALT_GOALS := [
	["Арки", 10, 14],
	["Маги", 8, 12],
	["Панцири", 10, 12],
	["Защита", 0, 0],
	["Проходы", 9, 12],
	["Обходы", 11, 14],
	["Обманки", 0, 0],
	["Ныряльщики", 10, 6],
	["Лодки", 8, 12],
	["Шлюзы", 9, 12],
	["Торпеды", 11, 14],
	["Отражено", 0, 0],
	["Мешки", 8, 12],
	["Письма", 8, 12],
	["Птицы", 9, 12],
	["Фитиль", 0, 0],
	["Грани", 9, 12],
	["Панцири", 11, 12],
	["Торпеды", 13, 16]]
