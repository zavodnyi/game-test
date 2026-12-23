extends RefCounted
## Salt Sea combat. Each mission gets guaranteed windows interleaved with
## escorts. Keep the two RNG streams independent of ship stats and purchases.
const C = preload("res://scripts/coast.gd")
const S = preload("res://scripts/siege.gd")
const J = C.Job
const F = S.Foe
const E = C.Event
const P = C.Place
const COMMANDERS := {J.LEVIATHAN:F.LEVIATHAN,J.MIRAGE:F.EMPRESS,J.MANTA:F.MANTA}
# Seconds per leg, number of windows per leg, formations, second landscape.
const ROUTES := [
	[92,7,"13 1 11 3 19 7 11 4",P.ICE],
	[94,6,"9 11 21 3 7 13 11 4",P.SALT],
	[96,6,"7 9 13 1 14 31 11 3",P.PALACE],
	[98,6,"3 11 9 13 7 1 14 19",P.ICE],
	[96,6,"11 3 13 7 41 21 9 17",P.SALT],
	[94,7,"13 71 1 19 7 3 21 11",P.SALT],
	[99,6,"31 11 2 7 13 1 19 3",P.PALACE],
	[100,7,"7 31 1 13 11 2 71 9",P.ICE],
	[96,6,"1 7 11 3 13 9 21 4",P.PALACE],
	[102,6,"31 1 9 11 7 14 3 17",P.ICE],
	[99,7,"3 11 7 41 13 1 21 9",P.PALACE],
	[105,6,"11 7 9 31 14 3 21 1",P.SALT],
	[88,6,"1 13 9 7 3 4 11 1",P.PALACE],
	[90,6,"11 3 19 7 11 1 31 9",P.SALT],
	[94,6,"1 4 3 71 1 21 7 13",P.ICE],
	[92,7,"3 9 11 13 7 1 21 19",P.PALACE],
	[145,12,"9 1 3 11 1 7 13 3",P.ICE],
	[150,14,"3 11 1 7 9 1 13 3",P.SALT],
	[152,16,"1 9 11 3 7 1 3 13",P.PALACE]]

static func place(r) -> int:
	var id:int=r.coast.job
	if r.leg or (id in C.KITS and r.time>r.duration*.5):
		return ROUTES[id-J.FLATS][3]
	return C.PLACES[id]

static func plan(r):
	var c=r.coast
	var j:int=c.job
	var row:Array=ROUTES[j-J.FLATS]
	var leg:int=r.leg
	var fight:bool=leg==1 and j in COMMANDERS
	r.duration=float(row[0])
	var end:float=r.duration-(24. if fight else 0.)
	var count:int=row[1]-(2 if fight else 0)
	var span:float=(end-6.)/count
	var groups:PackedStringArray=row[2].split(" ")
	var shift:int=c.timing.randi_range(0,7)
	var add:Callable=r.Ravine.add
	add.call(r,.1,F.RAIDER,359)
	for n in count:
		var at:=2.8+n*span
		var y:=238 if (shift+n+leg)%4 in [0,3] else 485
		var gap:=2.8
		match j:
			J.FLATS: c.plan.append([at,E.ARCH,y])
			J.TWILIGHT,J.MIRAGE:
				add.call(r,at,F.DOUBLE,y,"truth")
				add.call(r,at,F.DOUBLE,730-y,"copy")
			J.SHELL,J.CRACK: add.call(r,at,F.SCARAB,y,"shell")
			J.LEVIATHAN: add.call(r,at,F.TORPEDO,y,"icebreaker")
			J.SPRINGS,J.EDGE:
				c.plan.append([at,E.ARCH if j==J.EDGE and leg and not c.risky else E.VENT,y])
				if j==J.EDGE and leg and c.risky:
					add.call(r,at+1.9,F.DIVER,730-y,"ambusher")
			J.DIVERS: add.call(r,at,F.DIVER,y,"diver")
			J.THAW,J.LETTER:
				add.call(r,at,F.FLOE,y,"boat" if j==J.THAW else "letter")
				gap=4.25
			J.PRISM,J.FACET,J.DOVE,J.MANTA:
				add.call(r,at,F.LENS,y,"cage" if j==J.DOVE else "prism")
				gap=3.8
			J.HAZE,J.ADRIFT: add.call(r,at,F.TORPEDO,y,"mist")
			J.CARGO:
				c.plan.append([at,E.WATER,y])
				c.plan.append([at+3.1,E.MARKET,730-y])
				gap=5.1
			J.LAMP: c.plan.append([at,E.WICK,y])
		var wave:=0
		var beat:=at+gap
		while beat<at+span-1.95:
			var group:String=groups[(shift+n*3+wave+leg)%8]
			if wave==1 and n%3==0 and j not in C.KITS:
				add.call(r,beat,F.DIVER,730-y,"ambusher")
			else:
				for k in group.length():
					r.schedule.append({"at":beat+k*.66,"type":group[k].to_int()})
			# Alternating aerial pincers leave a clear lane before the next objective.
			if wave==0 and (leg or n%2==0) and j not in C.KITS and (j not in [J.HAZE,J.EDGE] or n%3==0):
				add.call(r,beat+.96,F.SORCERER if n%2 else F.DART,730-y)
			if wave==1 and n%3==1 and j not in C.KITS and j!=J.HAZE:
				add.call(r,beat+.88,F.DART if leg else F.BEE,730-y)
			beat+=2.97 if j==J.HAZE else 2.66 if j==J.EDGE else 2.38 if leg else 2.76
			wave+=1
		if n%3==1 and j not in [J.ADRIFT,J.FLATS,J.SPRINGS,J.EDGE] and span>11:
			c.plan.append([at+span-6.3,E.MINE,377])
	if fight: add.call(r,end,COMMANDERS[j],365)
	else: add.call(r,end-5,F.DART if leg else F.RAIDER,366)
	c.plan.sort_custom(func(a,b):return a[0]<b[0])

static func prepare(e:Dictionary):
	e.left=2 if e.kind in [F.LENS,F.SCARAB] else 1
	if e.kind in S.BOSSES:
		e.escape=90.
		e.shields=1
		e.round=1
		e.open=0.
		e.cd=.35
		e.lane=365
		e.p.y=365
	if e.kind==F.DIVER: e.submerged=true
	if e.kind==F.GEM: e.cd=5.2

static func enter(r,e:Dictionary):
	if e.kind==F.DOUBLE and e.role=="copy":
		e.hp=1
		e.max=1
	elif e.kind==F.LENS:
		e.p.x=1160
		if r.coast.job==J.FACET:
			var lure:Dictionary=r.Ravine.summon(r,F.DOUBLE,Vector2(1160,730-e.lane),"glass")
			lure.max=1
			lure.hp=1

# Only references from the child to its parent are retained. The parent
# never holds the summons or the game, including when a voyage is abandoned.
static func wards(r,b:Dictionary):
	b.casts+=1
	var upper:bool=(b.casts+b.round)%2==0
	var y:=236 if upper else 490
	match b.kind:
		F.LEVIATHAN:
			b.shields=3
			for i in 3:
				var p:=Vector2(777-66*sin(i*PI*.5),230+136*i)
				var node:Dictionary=r.Ravine.summon(r,F.GEM,p,"plate")
				node.base=b
				node.seq=3-i if upper else i+1
				node.cd=7.6
		F.EMPRESS:
			b.shields=1
			var pick:int=r.coast.timing.randi_range(0,2)
			for i in 3:
				var node:Dictionary=r.Ravine.summon(r,F.GEM,Vector2(717,213+150*i),"shadow" if i==pick else "phantom")
				node.base=b
				node.cd=4.7 if b.round==1 else 3.9
		F.MANTA:
			b.shields=2
			var node:Dictionary=r.Ravine.summon(r,F.GEM,Vector2(684,y),"reflect")
			node.base=b
			node.cd=3.9 if b.round==1 else 3.25
	b.cd=12.
	r.effect.emit("warning",b.p,0)

static func clear_nodes(r,b:Dictionary):
	for e in r.foes:
		if e.kind==F.GEM and is_same(e.base,b):
			e.hp=0

static func boss(r,b:Dictionary,dt:float):
	b.p.x=maxf(1036,b.p.x-188*dt)
	if b.p.x>1036:return
	b.p.y=361+sin(b.t*1.35)*61
	b.escape-=dt
	if b.escape<=0:
		r.coast.escaped=true
		r.release_controls()
		r.phase=r.Phase.MISSED
		return
	if b.shields==0:
		b.open-=dt
		if b.open<=0 or (b.round==1 and b.hp*2<=b.max):
			if b.hp*2<=b.max: b.round=2
			b.shields=1
			b.cd=.3
			S.reset_aim(r,b)
			r.effect.emit("shell",b.p,0)
	b.cd-=dt
	if b.cd>0:return
	if b.shields: wards(r,b)
	else:
		b.casts+=1
		if b.kind==F.LEVIATHAN and b.casts%2:
			S.launch(r,b.p-Vector2(72,0))
		else:
			r.Ravine.volley(r,b,328. if b.round==1 else 385.)
		b.cd=2.28 if b.round==1 else 1.94

static func move(r,e:Dictionary,dt:float,delta:float):
	var old:Vector2=e.p
	if e.kind in S.BOSSES:
		boss(r,e,dt)
	elif e.kind==F.GEM:
		e.cd-=dt
		e.p.y=e.lane+sin(e.t*1.9)*14
		if e.role=="tail":
			e.p=e.base.p+Vector2(-127,92)
		if e.cd<=0:
			clear_nodes(r,e.base)
			e.base.cd=.55
			r.coast.log.burns+=1
			r.effect.emit("beam",e.base.p,0)
			r._impact(27 if e.base.round==2 else 21)
	else:
		e.p.x-=delta*r.SPEED[e.kind]*(1.18 if e.kind in [F.TORPEDO,F.LENS,F.DOUBLE] else 1.)
		if e.kind==F.DIVER:
			e.submerged=e.t<1.38
			if not e.submerged and e.t>2.5 and not e.casts:
				e.casts+=1
				r.Ravine.volley(r,e,349.)
		elif e.kind==F.TORPEDO:
			e.p.y=move_toward(e.p.y,r.altitude,dt*64)
		elif e.kind==F.DOUBLE and e.role=="truth" and not e.casts and e.t>2.1:
			e.casts+=1
			r.Ravine.volley(r,e,312.)
		elif e.kind==F.SCARAB and e.left==1 and e.t>e.cd:
			e.left=2
			e.sealed=true
			e.cold=0.
			r.effect.emit("shell",e.p,0)
		if e.kind in [F.SCARAB,F.DOUBLE,F.FLOE]:
			e.p.y=e.lane+sin(e.t*2.)*21
	e.vel=(e.p-old)/dt

static func false_target(e:Dictionary) -> bool:
	var role:String=e.get("role","")
	return role in ["phantom","copy","glass"] or (role=="plate" and e.seq!=e.base.shields)

static func next_target(r,e:Dictionary) -> bool:
	if false_target(e):
		r.coast.log.copies+=1
		r.charge=maxi(0,r.charge-24)
		r.effect.emit("miss",e.p,0)
		if e.role=="plate":
			e.hp=e.max
			e.sealed=true
			S.reset_aim(r,e)
			r.Ravine.volley(r,e,331.)
			return true
		return false
	if e.left==1: return false
	e.left=1
	e.hp=e.max
	e.sealed=true
	if e.kind==F.SCARAB:
		e.cold=1.6
		e.cd=e.t+1.3
		r.effect.emit("shatter",e.p,0)
	else:
		for copy in r.foes:
			if copy.get("role","")=="glass": copy.hp=0
		if e.role=="prism":r.effect.emit("beam",e.p,0)
		e.lane=730-e.lane
		e.p.y=e.lane
		e.vel=Vector2.ZERO
		S.reset_aim(r,e)
		r.effect.emit("unlock",e.p,0)
	return true

static func down(r,e:Dictionary):
	var c=r.coast
	var d:Dictionary=c.log
	if e.kind in S.BOSSES:
		clear_nodes(r,e)
		return
	if false_target(e):return
	if e.kind==F.GEM:
		var b:Dictionary=e.base
		b.shields-=1
		if e.role=="reflect":
			d.rays+=1
			r.effect.emit("beam",e.p,0)
			var tail:Dictionary=r.Ravine.summon(r,F.GEM,b.p+Vector2(-127,92),"tail")
			tail.base=b
			tail.cd=4.
		if not b.shields:
			clear_nodes(r,b)
			b.open=8.8 if b.kind!=F.EMPRESS else 7.3
			b.cd=1.4
			r.effect.emit("exposed",b.p,0)
		return
	if e.kind==F.FLOE:
		c.obstacles.append({"kind":E.DINGHY if e.role=="boat" else E.NOTE,"p":Vector2(1130,730-e.lane),"marked":false})
		r.effect.emit("free",e.p,0)
		return
	if e.role=="ambusher": return
	c.found+=1
	if e.kind==F.DIVER and e.t<=3.88: d.quick+=1
	if e.kind==F.SCARAB:
		d.frost_chain+=1
		d.frost_best=maxi(d.frost_best,d.frost_chain)
		r.effect.emit("fracture",e.p,0)
	if e.kind==F.TORPEDO:r._parried()
	if e.role=="cage": r.effect.emit("bird",e.p,0)
	if e.role=="prism": r.effect.emit("beam",e.p,0)

static func missed_enemy(r,e:Dictionary):
	if false_target(e): return
	if e.kind==F.SCARAB:r.coast.log.frost_chain=0
	if e.role=="icebreaker":
		r.coast.log.iceboat-=1
		if r.coast.log.iceboat==0:
			r.phase=r.Phase.MISSED
			r.release_controls()
	r._impact(r.Economy.impact(r.IMPACT[e.kind],r.rank))

static func mark(r,o:Dictionary):
	var c=r.coast
	if o.kind in [E.ARCH,E.VENT]:
		r.course=o.p.y
		return
	if o.kind==E.WATER: c.log.water+=1
	elif o.kind==E.MARKET:
		if not c.log.water:
			r.effect.emit("miss",o.p,0)
			return
		c.log.water-=1
		c.found+=1
	else: c.found+=1
	r.effect.emit("pickup",o.p,0)

static func passage(r,o:Dictionary):
	r.course=r.CRUISE
	if o.marked and absf(r.escort().y-o.p.y)<88:
		r.coast.found+=1
		r.effect.emit("gate",o.p,0)
	else:
		r._impact(23)
		r.effect.emit("blast",o.p,0)

static func miss(r,o:Dictionary):
	if o.kind==E.WICK:
		r.coast.log.wick-=1
		if r.coast.log.wick==0:
			r.release_controls()
			r.phase=r.Phase.MISSED

static func tip(r) -> String:
	for obj in r.coast.obstacles:
		if obj.marked:continue
		match obj.kind:
			E.NOTE: return "Поймай письмо"
			E.DINGHY: return "Коснись лодки"
			E.ARCH: return "Веди прицел к арке заранее"
			E.VENT: return "Наведи на синее кольцо вдали от трещины"
			E.WICK: return "Подбери огонь для фонаря"
			E.WATER: return "Запаси воду"
			E.MARKET: return "Обменяй воду на соль"
	for e in r.foes:
		if e.kind in S.BOSSES:
			if not e.shields:return "Защита снята! Огонь  •  %.1f с"%e.open
			if e.kind==F.LEVIATHAN: return "Стреляй по золотой пластине  •  %d/3"%(3-e.shields)
			if e.kind==F.EMPRESS:return "Ищи двойника с тёмной тенью"
			return "Стреляй в кристалл на хвосте" if e.shields==1 and e.cd>1 else "Бей в зеркало до удара луча"
		if e.kind in [F.SCARAB,F.LENS] and e.left==1: return "Расколи лёд вторым выстрелом" if e.kind==F.SCARAB else "Переведи прицел на вторую метку"
		if e.kind==F.DIVER:return "Жди кругов на воде" if e.submerged else "Огонь! Он на поверхности"
		if e.kind>=F.SCARAB:return C.HINTS[r.coast.job]
	return ""
