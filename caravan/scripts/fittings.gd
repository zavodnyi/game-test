extends RefCounted
## Permanent wardrobe IDs. Derive earned items from existing achievements on
## every profile, including upgrades from 0.4.x. Only shop purchases need bits.
const C = preload("res://scripts/coast.gd")
const J = C.Job
enum Section { SHIP, FLAG, WAKE }
const TABS := ["Корабли","Вымпелы","Следы"]
const SHIPS := ["Солнечный","Бирюзовый шёлк","Алый крюк","Рассвет над портом",
	"Карп удачи","Звёздный курс","Цвет сакуры","Нефритовый змей","Полярная сова","Феникс",
	"Гроза Рады","Горное пламя",
	"Парус Миры","Дворец миражей","Солнце Зары","Полярная крепость","Серебряный кит","Призрак солончаков"]
const FLAGS := ["Без вымпела","Полдень","Месяц","Сабли","Корона","Кобра","Снежинка","Полюс","Сакура","Звёздный адмирал"]
const WAKES := ["Родной след","Морская пена","Звездопад","Лепестки","Пламя","Иней","Северное сияние","Без следа","Сердечки","Горсть золота","Пепел скал","Грани света"]
const NAMES := [SHIPS,FLAGS,WAKES]
const PRICES := [{6:850,14:2800,17:4950},{6:520,8:320},{3:380,9:650}]
const STARS := [{4:12,5:36,9:72},{2:6,7:24},{2:18,4:48,6:60}]
const RELICS := ["Эликсир весны","Огонь гавани","Песок вечности","Кольца братьев","Шёлк султана","Крюк Корсара",
	"Чёрная жила","Верный вымпел","Якорь Рады","Дубовый щит","Яйцо вулкана","Рог дракона",
	"Звёздная соль","Печать почты","Перо мира","Свет в тумане","Личное зеркало","Слеза манты"]
const ROUTES := [J.MEDIC,J.GLASS,J.CLOCK,J.TWINS,J.SILK,J.CORSAIR,
	J.QUARRY,J.SCOUT,J.FREEDOM,J.REFUGE,J.SAPPERS,J.CALDERA,
	J.CARGO,J.LETTER,J.DOVE,J.LAMP,J.PRISM,J.MANTA]
const HINTS := [
	"После привала ищи флакон вверху.",
	"После привала поймай фонарь внизу.",
	"После привала забери часы вверху.",
	"После привала ищи кольца внизу.",
	"Выбери шёлк и подбери свёрток вверху.",
	"Верни крюк выстрелом в золотой узел.",
	"Привези все двенадцать слитков.","Пройди все сигналы без ошибки.",
	"Уведи все баржи из-под обстрела.","Пробей каждый завал на пути.",
	"Довези обе опоры целыми.","Отрази пламя без ожогов.",
	"Обменяй всю воду на двенадцать мешков.","Найди все двенадцать частей письма.",
	"Выпусти всех птиц.","Не дай погаснуть ни одному огню.",
	"Открой все шлюзы лучом.","Верни все лучи без ожогов."]
const LORE := [
	"Одна капля пробуждает сады над гаванью.",
	"Эта лампа светит даже в песчаную бурю.",
	"Часы идут вспять, когда ветер восточный.",
	"Каждый брат слышит звон второго кольца.",
	"Из этого шёлка сшили парус для Зары.",
	"На рукояти вырезан герб старого порта.",
	"В глубине камня ещё светится лава.","Этим флагом предупреждали об обмане.",
	"Разбитое звено осталось у штурмана.","Щит сколотили из досок старого моста.",
	"Скорлупа дрожит перед извержением.","Оставь его у огня и услышишь рёв.",
	"Кристаллы складываются в карту звёзд.","Печать спасли из тайника с письмами.",
	"Голубь бросил перо над палубой.","Фонарь помнит путь через любую мглу.",
	"Смотри под углом, и увидишь невидимое.","Внутри камня плещется целое море."]
const ALL_RELICS := (1<<18)-1

static func page_count(bits:int,chapter:int) -> int:
	return count((bits>>(chapter*6))&63)

# The coast timeline keeps this window clear of mandatory objects.
const SPAWNS := {J.MEDIC:[27,238],J.GLASS:[35,478],J.CLOCK:[33,238],J.TWINS:[31,478],J.SILK:[40,238]}

static func valid(tab: int, id: int) -> bool:
	return tab >= 0 and tab < NAMES.size() and id >= 0 and id < NAMES[tab].size()

static func price(tab: int, id: int) -> int:
	return PRICES[tab].get(id,0) if valid(tab,id) else 0

static func count(bits: int) -> int:
	var n := 0
	while bits > 0:
		n += bits & 1
		bits >>= 1
	return n

static func owns(p, tab: int, id: int) -> bool:
	if not valid(tab,id): return false
	if id==0: return true
	if price(tab,id)>0: return bool(p.purchases[tab] & (1<<id))
	if id in STARS[tab]: return p.total_stars() >= STARS[tab][id]
	match tab:
		Section.SHIP:
			match id:
				1: return bool(p.seals & 16)
				2: return bool(p.seals & 32)
				3: return p.seals == 63
				7: return page_count(p.relics,0)==6
				8: return count(p.orders) >= 3
				10: return bool(p.stars[J.CHAINFALL])
				11: return bool(p.stars[J.CALDERA])
				12: return bool(p.stars[J.KEEP])
				13: return bool(p.stars[J.MIRAGE])
				15: return bool(p.stars[J.LEVIATHAN])
				16: return bool(p.stars[J.MANTA])
		Section.FLAG:
			match id:
				1: return true
				3: return bool(p.stars[J.CORSAIR])
				4: return p.orders==127
				5: return bool(p.stars[J.STING])
				9: return p.contract_stars()==21
		Section.WAKE:
			match id:
				1,7: return true
				5: return p.orders!=0
				8: return (p.relics & 15)==15
				10,11: return page_count(p.relics,id-9)==6
	return false

static func requirement(p, tab: int, id: int) -> String:
	if id in STARS[tab]:
		return "Звёзды кампании  %d / %d" % [p.total_stars(),STARS[tab][id]]
	match tab:
		Section.SHIP:
			match id:
				1: return "Доставь шёлк без ремонта"
				2: return "Победи Корсара без захвата"
				3: return "Печати капитана  %d / 6" % count(p.seals)
				7: return "Реликвии берега  %d / 6" % page_count(p.relics,0)
				8: return "Разные контракты  %d / 3" % count(p.orders)
				10: return "Победи Раду в «Горячих цепях»"
				11: return "Победи змея в «Пасти вулкана»"
				12: return "Освободи путь в Соляное море"
				13: return "Срази Королеву миражей"
				15: return "Одолей Ледяного левиафана"
				16: return "Победи Зеркальную манту"
		Section.FLAG:
			match id:
				3: return "Победи Красного корсара"
				4: return "Разные контракты  %d / 7" % count(p.orders)
				5: return "Победи Нефритового скорпиона"
				9: return "Звёзды контрактов  %d / 21"%p.contract_stars()
		Section.WAKE:
			if id==5: return "Выполни любой контракт"
			if id in [10,11]: return "Реликвии • %s  %d / 6"%[C.REGIONS[id-9],page_count(p.relics,id-9)]
			if id==8: return "Реликвии жителей  %d / 4" % count(p.relics & 15)
	return ""

static func unlocks(p) -> Array:
	var keys := []
	for tab in NAMES.size():
		for i in NAMES[tab].size():
			if owns(p,tab,i): keys.append(NAMES[tab][i])
	return keys

static func relic(r) -> int:
	if not r.coast or r.order>=0 or r.phase!=r.Phase.DELIVERED: return -1
	var id := ROUTES.find(r.coast.job)
	if id<0: return -1
	if id>=6: return id if r.coast.mastered() else -1
	if r.coast.job==J.CORSAIR:
		return id if r.coast.log.returned>0 else -1
	return id if r.coast.log.treasure else -1
