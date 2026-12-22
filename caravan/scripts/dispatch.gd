extends RefCounted
## Scripted routes of the Amber Coast. The two legs have independent formations,
## signals and scene changes. Every mandatory target has a fixed time slot.
const Extra = preload("res://scripts/commissions.gd")
const C = preload("res://scripts/coast.gd")
const J = C.Job
const E = C.Event
const F = preload("res://scripts/siege.gd").Foe
const LENGTH := {
	J.DEPARTURE:[42,48],J.PASS:[60,60],J.WATER:[75,75],J.SWARM:[80,85],
	J.RAMS:[90,105],J.DANCE:[100,110],J.LOOP:[100,110],J.LIGHT:[120,120],
	J.MAIL:[73,77],J.TENT:[80,100],J.SILK:[85,95],J.CORSAIR:[121,149]}
const WAVES := {
	J.DEPARTURE:["1 11 3 21 1 2 13 1 31 11", "2 11 3 21 11 31 4 2 13 11"],
	J.PASS:["11 21 1 31 13 2 3 11 41 2","13 1 23 11 3 21 41 12 33"],
	J.WATER:["3 11 2 41 13 2 31 4 12","2 7 11 33 12 41 13 31 2 41"],
	J.SWARM:["13 3 11 33 4 31 21 33","23 11 13 33 4 13 31 23 13 7"],
	J.RAMS:["1 13 31 7 22 13 31 21 11", "7 13 22 13 11 31 2 71 21 33"],
	J.DANCE:["2 3 12 21 73 11 22 33 31 11","13 22 7 13 21 23 33 71 24 11"],
	J.LOOP:["1 13 41 21 7 12 13 211 9 2 73","14 3 41 1 13 71 4 31 11"],
	J.LIGHT:["21 31 12 4 13 2 11 7 9 33 12","13 41 7 13 21 73 31 92 11 22 13 4"],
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
	c.plan = []
	var roster: String
	if id in C.SIDE:
		roster = Extra.plan(r)
		if roster.is_empty():
			return
	else:
		r.duration = LENGTH[id][leg]
		roster = WAVES[id][leg]
	var end: float = r.duration-5.0
	match id:
		J.DEPARTURE:
			if not second:
				c.log.merchant = 100
			else:
				c.plan = [[15,E.MINE,377]]
				for at in [4,12,23,31,41]:
					r.schedule.append({"at":at,"type":F.SORCERER,"role":"sniper"})
		J.PASS:
			for i in 4:
				var lane: int = [248,461,311,503][3-i if second else i]
				c.plan.append([3+14*i,E.GATE,lane])
				if second:
					r.schedule.append({"at":6+14*i,"type":F.RAIDER,"height":730-lane,"role":"ambush"})
		J.WATER:
			c.plan = [[2,E.FLASK,260],[14,E.MINE,377],[22,E.FLASK,462],[36,E.FLASK,310],[48,E.MINE,377],[61,E.FLASK,509]]
			if second:
				for obj in c.plan:
					if obj[1]==E.FLASK:
						obj[2] = 730-obj[2]
		J.SWARM:
			c.plan = [[13,E.MINE,377],[47,E.MINE,377]]
			for at in [4,31,54]:
				r.schedule.append({"at":at,"type":F.BEE,"role":"scout"})
			for at in [21,40,67]:
				for i in range(-2,3 if second else 2):
					r.schedule.append({"at":at+0.07*(i+2),"type":F.BEE,"height":380+i*75,"role":"hive"})
		J.RAMS:
			c.plan = [[13,E.GATE,278],[43,E.MINE,377],[69,E.GATE,466]]
			for at in ([6,31,57,79] if not second else [9,56]):
				r.schedule.append({"at":at,"type":F.RAM,"role":"engine","height":262 if not second else 380})
				if second:
					r.schedule.append({"at":at+0.3,"type":F.RAM,"role":"rear","height":505})
		J.DANCE:
			for at in [6,27,51,83]:
				c.plan.append([at,E.STAFF,230 if (at+leg)%2==0 else 492])
				if at in [27,51]:
					c.plan.append([at+10,E.MINE,377])
		J.LOOP:
			c.plan = [[5,E.MAST,268],[22,E.MINE,377],[37,E.MAST,446],[56,E.GATE,416],[78,E.MAST,247]]
			if second:
				if c.risky:
					roster = "22 21 13 32 2 73 11 12 22 23"
				for at in [15,45,68,85,93,99]:
					r.schedule.append({"at":at,"type":F.RAM if c.risky==(at>=85) else F.SORCERER})
		J.LIGHT:
			for at in [6,47,92]:
				c.plan.append([at,E.LANTERN,246 if (at+leg)%2 else 465])
				c.plan.append([at+15,E.GATE if at==47 else E.MINE,307])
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
	var spacing: float = {J.RETURN:4.7,J.SLALOM:4.05,J.GLASS:3.3,J.DEPARTURE:3.85,J.PASS:3.32,J.MAIL:3.22,J.SWARM:4.08,J.RAMS:2.85,
		J.DANCE:2.78,J.LOOP:2.94 if c.risky else 2.74,J.LIGHT:2.7,J.CORSAIR:3.36}.get(id,2.93)
	var count := roundi(end/spacing)
	var offset: int = r.rng.randi_range(0,groups.size()-1)
	for i in count:
		var at: float = 0.3 + i*end/count + r.rng.randf_range(-0.2,0.2)
		var group := groups[(i+offset)%groups.size()]
		if not i and not leg and id==J.DEPARTURE:
			group = "1"
		# Do not hide a five-bee formation behind a second random swarm.
		if id==J.SWARM and absf(at-67.0)<3.2:
			continue
		if id==J.LOOP and second and at>84:
			group = "12" if not c.risky else "41"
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
		"target":
			e.slope=event.slope
			e.rear=event.back==1
			e.p.x=1155+event.back*178
			e.p.y=389+(e.p.x-381)*e.slope
			e.hp=1
			e.max=1
			e.sealed=false
		"sniper":
			# Show a tracer from a distant raider aiming at the trader.
			var start := Vector2(1150,260 if e.lane<360 else 440)
			var dir := start.direction_to(Vector2(366,446))
			r.threats.append({"p":start,"v":dir*237,"damage":13,"salvo":{"hit":false},"trader":true})
			e.hp=0
			r.effect.emit("magic",start,0)
		"ambush":
			e.p.x=990
		"scout":
			e.hp = 22
			e.max = 22
		"engine","rear":
			if r.order>=0 and role=="engine":
				e.sealed=true
			e.hp = 60
			e.max = 60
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
	match e.get("role",""):
		"scout":
			if not e.casts:
				var added := mini(20,100-r.charge)
				r.charge += added
				r.effect.emit("parry",e.p,added)
		"engine","rear":
			c.found += 1
			if e.p.x>728:
				c.log.fast += 1
		"battery":
			c.log.battery += 1
	if c.job == J.SILK and r.leg and not c.risky and e.kind==F.GUARD:
		c.log.breach += 1

static func mark(r,obj: Dictionary):
	var c = r.coast
	var d: Dictionary = c.log
	if obj.kind>=E.AID:
		Extra.mark(r,obj)
		return
	match obj.kind:
		E.STAFF:
			c.found += 1
			d.chain += 1
			d.best = maxi(d.best,d.chain)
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
	if kind==E.STAFF:
		c.log.chain = 0
		r._impact(19)
	if kind==E.MAST:
		c.log.mast = maxi(0,c.log.mast-1)
		r._impact(14)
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
	if c.job in C.SIDE:
		return Extra.hint(r)
	var t: float = r.time
	for obj in c.obstacles:
		if obj.marked:
			continue
		match obj.kind:
			E.FLASK: return "Собери воду • Доставь не меньше пяти фляг"
			E.STAFF: return "Целься в жезл после передачи!" if not obj.get("ready",false) else "Прерви ритуал! Жми на жезл"
			E.MAST: return "Уничтожь бомбу над мачтой"
			E.LANTERN: return "Включи свет, затем выстрели в батарею"
			E.CHAIN: return "Сбей цепь якоря, чтобы освободить торговца"
			E.LETTER: return "Скорее! Поймай письмо по сургучной печати"
			E.HARPOON: return "Сбей гарпун!" if obj.p.x>740 else "Перебей натянутый трос!"
			E.FUSE: return "Попади в горящий фитиль!"
			E.RIGGING: return "Отбей налёт на крепления шёлка!"
			E.SAIL: return "Попади в парус, чтобы ослабить флагман"
			E.GATE: return "Наведи прицел на замок ворот"
	for e in r.foes:
		match e.get("role",""):
			"engine","rear":
				if r.order>=0: return "Сними щит! Наведи баллисту на передний таран"
				return "По двигателям! Останови таран до разгона"
			"scout": return "Сбей разведчицу до сигнала • +20% к вспышке"
			"battery": return "Батарея в луче! Стреляй по ней"
	match c.job:
		J.DEPARTURE:
			if c.log.aims<3: return "Коснись трёх разных врагов в правой части экрана"
			if r.leg and t<8: return "Защити торговца! Целься в летящие заряды"
		J.LOOP:
			if r.leg and t>83: return "Подкрепление из каньона!" if c.risky else "Маги идут из дюн!"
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
