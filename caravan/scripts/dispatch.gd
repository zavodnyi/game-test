extends RefCounted
## Scripted routes of the Amber Coast. The two legs have independent formations,
## signals and scene changes. Every mandatory target has a fixed time slot.
const C = preload("res://scripts/coast.gd")
const J = C.Job
const E = C.Event
const F = preload("res://scripts/siege.gd").Foe
const LENGTH := {J.MAIL:[73,77],J.TENT:[80,100],J.SILK:[85,95],J.CORSAIR:[121,149]}
const WAVES := {
	J.MAIL:["1 13 3 21 11 3 13 31 4 11 1 32", "11 3 21 13 2 31 13 21 333 12 3 41"],
	J.TENT:["11 21 31 2 11 13 31 21 4 13", "3 13 2 111 12 41 13 31 23 11 3 23"],
	J.SILK:["7 11 3 21 13 4 33 12 31 2 7 11", "7 13 17 2 3 71 4 3 7 12 13 7 31 2 71"],
	J.CORSAIR:["11 33 13 21 41 11 73 21 31 4 12 7 3 41 13 22", "17 133 43 21 7 23 211 42 13 71 41 233 31 7 12"]
}

static func plan(r):
	var c = r.coast
	var id: int = c.job
	var leg: int = r.leg
	var second := leg == 1
	r.duration = LENGTH[id][leg]
	c.plan = []
	var end: float = r.duration-5.0
	var roster: String = WAVES[id][leg]
	match id:
		J.MAIL:
			if not second:
				c.plan = [[12,E.GATE,242],[33,E.MINE,377],[60,E.GATE,462]]
				r.schedule.append({"at":21,"type":F.RAIDER,"role":"courier","height":251})
				r.schedule.append({"at":21,"type":F.RAIDER,"height":475})
			else:
				c.plan = [[11,E.GATE,510],[37,E.MINE,377],[52,E.GATE,248],[66,E.MINE,377]]
				if not c.found:
					r.schedule.append({"at":23,"type":F.RAIDER,"role":"courier","height":459})
				else:
					r.schedule.append({"at":24,"type":F.DART,"height":260})
		J.TENT:
			if not second:
				c.plan = [[4,E.CHAIN,246],[21,E.CHAIN,426],[32,E.HARPOON,467],[47,E.HARPOON,224],[63,E.GATE,267],[72,E.HARPOON,378]]
			else:
				c.plan = [[4,E.GATE,251],[19,E.GATE,485],[33,E.FUSE,244],[46,E.FUSE,418],[58,E.FUSE,300],[71,E.HARPOON,493]]
				for at in [78,84,86,92]:
					r.schedule.append({"at":at,"type":F.MISSILE,"height":254 if at%4==0 else 480,"role":"pier"})
		J.SILK:
			if not second:
				c.plan = [[10,E.GATE,225],[24,E.MINE,377],[42,E.GATE,475],[68,E.MINE,377]]
			elif c.risky:
				roster = "13 3 21 31 33 11 42 31 23 2 33 4 1 31"
				c.plan = [[6,E.RIGGING,250],[18,E.FUSE,445],[32,E.MINE,377],[49,E.RIGGING,398],[60,E.RIGGING,241],[75,E.FUSE,480],[88,E.FUSE,297]]
			else:
				c.plan = [[16,E.MINE,377],[33,E.GATE,481],[56,E.GATE,260],[81,E.MINE,377]]
		J.CORSAIR:
			if not second:
				c.plan = [[7,E.GATE,238],[23,E.SAIL,465],[37,E.MINE,377],[56,E.SAIL,210],[71,E.GATE,468],[84,E.MINE,377],[98,E.SAIL,430],[111,E.GATE,290]]
			else:
				end = r.duration-32
				c.plan = [[8,E.MINE,377],[21,E.GATE,458],[42,E.FUSE,466],[61,E.FUSE,216],[78,E.MINE,377],[99,E.FUSE,392]]
				r.schedule.append({"at":end+5,"type":F.CORSAIR,"role":"captain"})
	var groups := roster.split(" ")
	var spacing := 3.22 if id==J.MAIL else 2.67 if id==J.CORSAIR else 2.93
	var count := roundi(end/spacing)
	var offset: int = r.rng.randi_range(0,groups.size()-1)
	for i in count:
		var at: float = 0.3 + i*end/count + r.rng.randf_range(-0.2,0.2)
		var group := groups[(i+offset)%groups.size()]
		# Keep space around a precision objective.
		for event in c.plan:
			if absf(at-event[0])<1.6:
				group = group.left(1)
		for code in group:
			r.schedule.append({"at":at,"type":code.to_int()})
			at += r.rng.randf_range(0.52,0.79)

static func enter(r,e: Dictionary,event: Dictionary):
	var role: String = event.get("role","")
	if role.is_empty():
		return
	e.role = role
	match role:
		"courier":
			e.sealed = true
			e.hp = 34
			e.max = 34
		"captain":
			e.hp += (3-r.coast.log.sails)*85
			e.max = e.hp

static func down(r,e: Dictionary):
	var c = r.coast
	if e.get("role","") == "courier":
		c.obstacles.append({"kind":E.LETTER,"p":Vector2(maxf(1020,e.p.x),e.p.y),"marked":false})
		r.effect.emit("free",e.p,0)
	if c.job == J.SILK and r.leg and not c.risky and e.kind==F.GUARD:
		c.log.breach += 1

static func mark(r,obj: Dictionary):
	var c = r.coast
	var d: Dictionary = c.log
	match obj.kind:
		E.LETTER:
			c.found = 1
			d.early = not r.leg
		E.CHAIN:
			if not d.merchant:
				d.merchant = 100
				r.effect.emit("free",obj.p,0)
		E.SAIL:
			d.sails += 1
	r.charge = mini(100,r.charge+7)
	r.effect.emit("pickup",obj.p,0)

static func miss(r,kind: int):
	var c = r.coast
	if kind in [E.HARPOON,E.FUSE,E.RIGGING]:
		if c.job==J.TENT:
			hurt_merchant(r)
		elif c.job==J.SILK:
			c.log.silk = maxi(0,c.log.silk-1)
			r._impact(13)
		else:
			r._impact(18)

static func hurt_merchant(r):
	var d: Dictionary = r.coast.log
	d.merchant = maxi(0,d.merchant-20)
	r.effect.emit("miss",r.escort()+Vector2(70,94),0)

static func hint(r) -> String:
	var c = r.coast
	var t: float = r.time
	for obj in c.obstacles:
		if obj.marked:
			continue
		match obj.kind:
			E.CHAIN: return "Сбей цепь якоря, чтобы освободить торговца"
			E.LETTER: return "Скорее! Поймай письмо по сургучной печати"
			E.HARPOON: return "Сбей гарпун!" if obj.p.x>740 else "Перебей натянутый трос!"
			E.FUSE: return "Попади в горящий фитиль!"
			E.RIGGING: return "Отбей налёт на крепления шёлка!"
			E.SAIL: return "Попади в парус, чтобы ослабить флагман"
			E.GATE: return "Наведи прицел на замок ворот"
	match c.job:
		J.MAIL:
			if t>16 and t<30 and c.found==0:
				return "Целься в корабль с красным вымпелом"
			if r.leg and t<6:
				return "Разведчик заметил засаду у маяка" if c.found else "Второй шанс! Перехвати курьера у маяка"
		J.SILK:
			if t<6 and r.leg:
				return "Следи за креплениями шёлка" if c.risky else "Пробей заслон четырёх щитоносцев"
		J.TENT:
			if r.leg and t>=72:
				return "Швартовка! Перехватывай ракеты"
		J.CORSAIR:
			if r.leg and t>114:
				return "Увернись или попади в золотой узел на тросе"
	return ""
