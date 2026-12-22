extends RefCounted
## Optional routes, unlocked by individual story wins. Trials use a fixed
## hull, support and weapon, with no camp or mid-run purchases.
const C = preload("res://scripts/coast.gd")
const J = C.Job
const E = C.Event
const F = preload("res://scripts/siege.gd").Foe
const GROUPS := {
	J.MEDIC:["1 13 31 2 11 23 11 4 13", "3 12 41 13 21 3 21 13 11"],
	J.GLASS:["11 7 31 13 21 2 31 13 1","11 13 21 3 21 73 13 2 11 31"],
	J.CLOCK:["21 3 13 11 4 33 11 21 4","13 23 71 9 11 4 31 9 12"],
	J.TWINS:["13 3 21 41 11 23 1 31","12 11 4 21 73 31 13 2 33"],
	J.SLALOM:["11 3 21 11 23 4 3 11 31"],
	J.RETURN:["13 1 11 21 3 31 21 1 4"]
}

static func plan(r) -> String:
	var c = r.coast
	var leg: int = r.leg
	r.duration = 120 if c.job in C.KITS else 90
	match c.job:
		J.MEDIC:
			c.plan = [[2,E.AID,246],[12,E.BOAT,433],[22,E.GATE,256],[32,E.AID,487],[44,E.BOAT,285],
				[52,E.MINE,377],[62,E.AID,280],[75,E.BOAT,437]]
			if leg:
				c.plan.insert(4,[38,E.AID,251])
		J.GLASS:
			c.plan = [[14,E.GATE,271],[31,E.MINE,377],[57,E.GATE,457],[75,E.MINE,377]]
			for at in [4,23,39,49,66,79]:
				r.schedule.append({"at":at,"type":F.RAM,"role":"glass","height":237 if at%2 else 458})
				if leg and at in [23,66]:
					r.schedule.append({"at":at+1.6,"type":F.RAM,"role":"glass","height":371})
		J.CLOCK:
			for i in 5:
				c.plan.append([3+17*i,E.VANE,235 if (i+leg)%2 else 463])
				if i<4:
					c.plan.append([11+17*i,E.MINE if i%2 else E.GATE,312])
		J.TWINS:
			c.plan = [[3,E.FLAG,240],[14,E.FLAG,474],[24,E.RESCUE,260],[37,E.RESCUE,476],
				[47,E.GATE,254],[56,E.RESCUE,268],[71,E.RESCUE,473],[80,E.GATE,471]]
			if leg:
				c.plan[0]=[3,E.RESCUE,476]
				c.plan[1]=[14,E.RESCUE,263]
		J.RANGE:
			# Six pairs converge on a line from the cannon. Use the downtime
			# for crossings. Marking a gate does not consume ammunition.
			for i in 6:
				var at := 3+19*i
				for back in 2:
					r.schedule.append({"at":at,"type":F.ORE,"role":"target","back":back,
						"slope":[-0.18,0.12,0.03,-0.13,0.16,-0.06][i]})
				c.plan.append([at+7,E.MINE if i%2 else E.GATE,262 if i%4==0 else 441])
				c.plan.append([at+14,E.GATE if i%2 else E.MINE,234 if i%3==0 else 502])
			return ""
		J.SLALOM:
			for i in 16:
				c.plan.append([1+7.4*i,E.GATE,[231,422,503,270,483,209,396,270][i%8]])
		J.RETURN:
			for i in 18:
				r.schedule.append({"at":3+6.53*i,"type":F.MISSILE,"role":"mailrocket",
					"height":244 if i%2 else 500})
			c.plan = [[23,E.MINE,377],[65,E.MINE,377],[91,E.MINE,377]]
	return GROUPS[c.job][leg]

static func mark(r,obj: Dictionary):
	var c = r.coast
	var d: Dictionary = c.log
	match obj.kind:
		E.AID: d.kits += 1
		E.BOAT:
			if d.kits==0:
				r.effect.emit("miss",obj.p,0)
				return
			d.kits -= 1
			c.found += 1
			r.effect.emit("free",obj.p,0)
		E.VANE:
			d.sand += 8.0
			r.effect.emit("gate",obj.p,0)
		E.FLAG:
			d.boats[int(obj.p.y>365)]=3
			r.effect.emit("free",obj.p,0)
		E.RESCUE:
			r.effect.emit("shield",obj.p,0)
	r.charge = mini(100,r.charge+7)
	r.effect.emit("pickup",obj.p,0)

static func hint(r) -> String:
	var c = r.coast
	for o in c.obstacles:
		if o.marked: continue
		match o.kind:
			E.AID: return "Забери аптечку"
			E.BOAT: return "Передай лекарство лодке" if c.log.kits else "Запас пуст. Ищи аптечки"
			E.FLAG: return "Коснись сигнального огня, чтобы найти лодку"
			E.RESCUE: return "Сбей налётчика на верхнем пути" if o.p.y<365 else "Защити нижний путь"
			E.VANE: return "Разверни флюгер • +8 секунд"
			E.GATE: return "Открой ворота для всей связки"
	if c.job==J.RANGE:
		if c.found==12: return "Все мишени сбиты! Пройди последний участок"
		if r.foes.size() and r.foes.front().t<1.6:
			return "Подожди, пока мишени выстроятся в ряд"
		return "Натяни и отпусти • Пробей сразу две мишени" if r.foes.size() else "Береги болты • Следующая пара впереди"
	if c.job==J.RETURN and r.foes.any(func(e):return e.kind==F.MISSILE):
		return "Целься в ракету, чтобы вернуть её отправителю"
	if c.job==J.GLASS and r.foes.any(func(e):return e.kind==F.RAM):
		return "Останови таран! Он целится в лампы"
	return ""
