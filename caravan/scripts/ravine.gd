extends RefCounted
## Scarlet Cliffs. Objective windows are authored independently from the escorts.
## Combat data at the camp lives in coast.log, never in the current wave.
const C = preload("res://scripts/coast.gd")
const S = preload("res://scripts/siege.gd")
const J = C.Job
const F = S.Foe
const E = C.Event
const P = C.Place
const LEGS := {
	J.SLIDE:[110,130],J.FEINT:[126,144],J.CHAINFALL:[140,136],
	J.TUNNEL:[140,145],J.SAPPERS:[150,155],J.CALDERA:[150,150],
	J.QUARRY:[120,120],J.SCOUT:[120,120],J.FREEDOM:[120,120],J.REFUGE:[120,120],
	J.BANK:[180],J.NARROWS:[180],J.CROSSFIRE:[180]}
const SECOND := {J.SLIDE:P.MINE,J.FEINT:P.NIGHT,J.CHAINFALL:P.TERRACE,J.TUNNEL:P.MINE,
	J.SAPPERS:P.WALL,J.CALDERA:P.VOLCANO,J.QUARRY:P.TERRACE,J.SCOUT:P.SHRINE,
	J.FREEDOM:P.BEACON,J.REFUGE:P.AQUEDUCT}
const ARENAS := {J.BANK:P.SHRINE,J.NARROWS:P.MINE,J.CROSSFIRE:P.VOLCANO}
const FORMATIONS := {
	J.SLIDE:"1 31 7 11 13 9 21 3 19 14",
	J.FEINT:"13 1 11 9 3 33 11 7 23 7",
	J.CHAINFALL:"11 7 9 2 31 13 7 14 21 3",
	J.TUNNEL:"9 17 2 31 1 13 11 9 14 7",
	J.SAPPERS:"11 13 4 19 1 33 7 21 9 73",
	J.CALDERA:"71 3 9 2 11 14 31 23 7 19",
	J.QUARRY:"3 1 9 31 1 11 4 13 7 1",
	J.SCOUT:"1 33 7 11 3 21 1 14 9 3",
	J.FREEDOM:"19 13 7 1 4 23 3 11 31 1",
	J.REFUGE:"7 3 14 11 33 1 9 2 7 19",
	J.BANK:"1 3 11 7 9 11 31 1 13 2",
	J.NARROWS:"11 7 3 11 2 31 1 7 9 13",
	J.CROSSFIRE:"19 1 31 11 7 13 4 1 33 3"}
const OLD_PASS := {
	J.BRIDGE:[F.RAIDER,F.BEE,F.GUARD,F.RAIDER,F.DART,F.BEE,F.RAM,F.RAIDER,F.GUARD],
	J.ORE:[F.RAIDER,F.STONE,F.DART,F.BEE,F.SORCERER,F.RAIDER,F.STONE,F.GUARD,F.BEE],
	J.STING:[F.DART,F.RAIDER,F.BEE,F.GUARD,F.DART,F.RAM,F.SORCERER,F.DART,F.RAIDER],
	J.BATTERY:[F.ARCHER,F.RAIDER,F.BEE,F.MISSILE,F.GUARD,F.RAIDER,F.MISSILE,F.ARCHER,F.BEE],
	J.CRYSTAL:[F.BEE,F.DART,F.ARCHER,F.RAM,F.RAIDER,F.GUARD,F.BEE,F.DART,F.ARCHER],
	J.KEEP:[F.SAPPER,F.GUARD,F.RAIDER,F.MISSILE,F.STONE,F.BEE,F.DART,F.SAPPER,F.GUARD]}
const LINE := 700.0

static func place(r) -> int:
	var job: int = r.coast.job
	if job in ARENAS and r.time>=90: return ARENAS[job]
	if r.leg:
		if job==J.TUNNEL and not r.coast.risky: return P.TERRACE
		if job==J.QUARRY and r.coast.risky: return P.FOUNDRY
		return SECOND[job]
	return C.PLACES[job]

static func add(r,t: float,kind: int,y: float,role := ""):
	r.schedule.append({"at":t,"type":kind,"height":y,"role":role})

# Old IDs retain their original targets, branches, stars and rewards. The new
# approach precedes the old stretch, never the boss or a lingering encounter.
static func approach(r):
	var job: int = r.coast.job
	for e in r.schedule: e.at+=30.
	for e in r.coast.plan: e[0]+=30.
	var wave: Array = OLD_PASS[job]
	for n in wave.size():
		var at: float = [0.2,2.4,6.6,9.3,12.6,15.2,18.6,22.4,25.3][n]
		var enemy: int = wave[(n+4*r.leg)%wave.size()]
		add(r,at,enemy,236 if (n+r.leg)%2 else 480)
	if job in [J.BRIDGE,J.STING]: r.coast.plan.push_front([12,E.GATE,470 if r.leg else 262])
	if job in [J.BATTERY,J.KEEP]: r.coast.plan.push_front([9,E.MINE,377])

static func plan(r):
	var c = r.coast
	var job: int = c.job
	var leg: int = r.leg
	r.duration=LEGS[job][leg]
	var end: float = r.duration
	if leg and job in [J.CHAINFALL,J.CALDERA]:
		end-=13
		add(r,end,F.QUEEN if job==J.CHAINFALL else F.DRAGON,366)
	var count: int = {J.SLIDE:8,J.CHAINFALL:7,J.SAPPERS:8,J.SCOUT:7,
		J.BANK:12,J.NARROWS:10,J.CROSSFIRE:14}.get(job,6)
	var span := (end-10.0)/count
	var groups: PackedStringArray = FORMATIONS[job].split(" ")
	var phase: int = c.timing.randi_range(0,groups.size()-1)
	for n in count:
		var at := 3.8+n*span
		var y := 243 if ((n+leg+phase)%4) in [0,3] else 484
		match job:
			J.SLIDE: add(r,at,F.STONE,y,"slide")
			J.FEINT:
				add(r,at,F.ARCHER,y,"hunter")
				add(r,at,F.DECOY,730-y)
			J.CHAINFALL: add(r,at,F.ANCHOR,y,"chain")
			J.TUNNEL: add(r,at,F.RUNE,y,"lock")
			J.SAPPERS: add(r,at,F.SAPPER,y,"fuse")
			J.CALDERA:
				if n%2==0: add(r,at,F.MIRROR,y,"practice")
				else: add(r,at,F.STONE,y,"cinder")
			J.QUARRY: add(r,at,F.STONE,y,"gold")
			J.SCOUT: c.plan.append([at,E.PENNANT,y])
			J.FREEDOM: add(r,at,F.ANCHOR,y,"tug")
			J.REFUGE: add(r,at,F.WALL,y,"crack")
			J.BANK: add(r,at,F.MIRROR,y,"bank")
			J.NARROWS:
				add(r,at,F.RAM,y,"front")
				add(r,at+.55,F.RAM,y,"back")
			J.CROSSFIRE: c.plan.append([at,E.COVER,y])
		# A gap before each precision event gives the player time to turn.
		# Encounters get a third wave and elite opposition on the second leg.
		var gap := 3.65 if job in [J.TUNNEL,J.REFUGE,J.QUARRY,J.FREEDOM] else 2.45
		var beat := at+gap
		var wave := 0
		while beat < at+span-2.0:
			var group: String = groups[(phase+3*n+wave+leg)%groups.size()]
			if leg and wave==1 and n%3==1:
				group = "71" if c.risky else "13"
			if job==J.QUARRY and c.risky and wave==0: group="7"
			if wave==0 and n%3==2 and job in [J.SAPPERS,J.REFUGE,J.CHAINFALL,J.CALDERA]:
				add(r,beat,F.ARCHER if n%2 else F.SAPPER,730-y)
			else:
				for k in group.length():
					r.schedule.append({"at":beat+k*.66,"type":group[k].to_int()})
			# Space out groups between pressure waves. Pairs arrive on
			# different lanes and ask for a deliberate change of target.
			if wave==0 and n%2==leg and job not in [J.SLIDE,J.SAPPERS,J.CHAINFALL] and (job!=J.FEINT or leg):
				add(r,beat+.84,F.MISSILE if n%4<2 else F.DART,730-y)
			if wave==1 and n%2==0 and (job!=J.SLIDE or leg):
				add(r,beat+1.12,F.DART if leg else F.BEE,730-y)
			if wave==2 and (leg or job in C.KITS) and job not in [J.CALDERA,J.SLIDE,J.SAPPERS,J.CHAINFALL]:
				add(r,beat+.44,F.SORCERER if n%2 else F.MISSILE,y)
			beat+=2.6 if leg or job in C.KITS else 3.06
			wave+=1
		if n%3==1 and span>14: c.plan.append([at+span-7,E.MINE,377])
	# The opening salvo and closing escort keep the whole journey playable.
	add(r,.15,F.RAIDER,359)
	add(r,end-7,F.GUARD if leg else F.RAIDER,265)
	add(r,end-5,F.DART if leg else F.BEE,475)
	c.plan.sort_custom(func(a,b):return a[0]<b[0])

static func prepare(r,e:Dictionary):
	match e.kind:
		F.QUEEN,F.DRAGON:
			e.escape=78.0
			e.round=1
			e.shields=2
			e.open=0.
			e.cd=1.15
			e.lane=365
		F.ARCHER: e.cd=1.9
		F.SAPPER: e.cd=3.45
		F.WALL,F.RUNE:
			e.left=3 if e.kind==F.RUNE and r.coast.risky else 2
			e.p.x=1155
		F.MIRROR: e.p.x=1090

static func summon(r,kind:int,at:Vector2,role:String) -> Dictionary:
	var e: Dictionary = r._spawn(kind,at.x)
	e.role=role
	e.p=at
	e.lane=at.y
	return e

static func volley(r,e:Dictionary,speed:float):
	var a: Vector2 = e.p-Vector2(45,0)
	var dir: Vector2 = a.direction_to(r.ship())
	# Adjacent streams in the same breath count as a single attack.
	var salvo := {"hit":false}
	for tilt in [-.15,0.,.15] if e.kind==F.DRAGON else [0.]:
		r.threats.append({"p":a,"v":dir.rotated(tilt)*speed,"damage":21,"salvo":salvo})
	r.effect.emit("magic",a,0)

static func boss(r,e:Dictionary,dt:float):
	e.p.x=maxf(1034,e.p.x-182*dt)
	if e.p.x>1034: return
	e.p.y=364+sin(e.t*1.52)*63
	e.escape-=dt
	if e.escape<=0:
		r.coast.escaped=true
		r.release_controls()
		r.phase=r.Phase.MISSED
		return
	var dragon: bool = e.kind==F.DRAGON
	if e.round==1 and e.hp*2<=e.max:
		e.round=2
		e.shields=2
		e.open=0.
		e.cd=.55
		S.reset_aim(r,e)
		r.effect.emit("shell",e.p,0)
	if not e.shields:
		e.open-=dt
		if e.open<=0:
			e.shields=2
			e.cd=.55
			S.reset_aim(r,e)
			r.effect.emit("shell",e.p,0)
	e.cd-=dt
	if e.cd>0: return
	e.casts+=1
	var y := 231 if e.casts%2 else 497
	if e.shields:
		if dragon:
			var glass := summon(r,F.MIRROR,Vector2(712,y),"flame")
			glass.base=e
			glass.cd=2.75 if e.round==1 else 2.15
			e.cd=glass.cd+.57
		else:
			var anchor := summon(r,F.ANCHOR,Vector2(941,y),"queen")
			anchor.base=e
			e.cd=3.15 if e.round==1 else 2.75
		r.effect.emit("warning",e.p,0)
	else:
		if e.casts%2: volley(r,e,324.)
		elif dragon: summon(r,F.STONE,Vector2(1030,y),"cinder")
		else: S.launch(r,Vector2(956,y))
		e.cd=2.65 if e.round==1 else 2.05

static func move(r,e:Dictionary,dt:float,delta:float):
	var old:Vector2=e.p
	var role:String=e.get("role","")
	match e.kind:
		F.QUEEN,F.DRAGON:
			boss(r,e,dt)
		F.DECOY,F.ARCHER:
			e.p.x-=158*delta
			e.p.y=e.lane+sin(e.t*2)*28
			if e.kind==F.ARCHER and e.t>e.cd:
				volley(r,e,416)
				e.cd+=2.2
		F.SAPPER:
			e.p.x-=132*delta
			e.p.y=e.lane+sin(e.t*2.35)*30
			e.cd-=delta
			if e.cd<=0:
				if role=="fuse":
					r.coast.obstacles.append({"kind":E.FUSE,"p":Vector2(982,e.p.y),"marked":false,"bridge":true})
				else: volley(r,e,380.)
				e.hp=0
				r.effect.emit("warning",e.p,0)
		F.STONE,F.ANCHOR:
			var speed := 140. if e.kind==F.STONE else 177.
			e.p.x-=delta*(speed if e.p.x>LINE else speed*1.62)
			var k := clampf((e.p.x-410.)/460.,0,1)
			e.p.y=lerpf(r.ship().y,e.lane+35*sin(e.t*2.4),k)
		F.RUNE,F.WALL:
			e.p.x-=(79 if e.kind==F.RUNE else 109)*dt
		F.MIRROR:
			if role=="flame":
				e.cd-=dt
				if e.cd<=0:
					r.coast.log.burns+=1
					r.effect.emit("flame",e.p,0)
					r._impact(29)
					e.hp=0
			else:
				e.p.x-=128*dt
				e.p.y=e.lane+20*sin(e.t*2.6)
	e.vel=(e.p-old)/dt

static func expose(r,b:Dictionary):
	if b.hp<=0 or b.shields==0: return
	b.shields-=1
	if b.shields==0:
		b.open=8.5
		b.cd=1.25
		r.effect.emit("exposed",b.p,0)
	else:
		r.effect.emit("shatter",b.p,0)

# Relocate the second weak point. An old lock, a flare or a stray pellet cannot
# open it. This is intentionally a second aiming action.
static func next_lock(r,e:Dictionary) -> bool:
	if e.kind not in [F.WALL,F.RUNE] or e.left<=1: return false
	e.left-=1
	e.p.y=730-e.p.y
	e.sealed=true
	e.hp=e.max
	e.hit=.1
	S.reset_aim(r,e)
	r.effect.emit("unlock",e.p,0)
	return true

static func down(r,e:Dictionary):
	var c = r.coast
	var d:Dictionary=c.log
	var role:String=e.get("role","")
	match e.kind:
		F.STONE:
			if role=="slide":
				c.found+=1
				if e.p.x>LINE: d.fast+=1
			elif role=="gold":
				c.obstacles.append({"kind":E.INGOT,"p":Vector2(maxf(1150,e.p.x),e.lane),"marked":false})
			r.effect.emit("fracture",e.p,0)
		F.DECOY:
			d.false_hits+=1
			r.charge=maxi(0,r.charge-25)
			r.effect.emit("miss",e.p,0)
		F.ARCHER:
			if role=="hunter": c.found+=1
		F.SAPPER:
			if role=="fuse": c.found+=1
		F.ANCHOR:
			if role=="tug":
				c.obstacles.append({"kind":E.RAFT,"p":Vector2(1120,730-e.p.y),"marked":false})
			else:
				d.chain+=1
				d.chain_best=maxi(d.chain_best,d.chain)
				if e.has("base"): expose(r,e.base)
			r.effect.emit("shatter",e.p,0)
		F.WALL,F.RUNE:
			c.found+=1
			r.effect.emit("gate",e.p,0)
		F.MIRROR:
			d.reflections+=1
			if e.has("base"): expose(r,e.base)
			if role=="bank":
				var wall := Vector2(1202,730-e.p.y)
				r.shots.append({"p":e.p,"v":e.p.direction_to(wall)*1120,"bounce":wall})
			r.effect.emit("mirror",e.p,0)
			if e.has("base"): r.effect.emit("reflect",e.p,0)
		F.RAM:
			if role in ["front","back"]: c.found+=1

static func collision(r,e:Dictionary) -> bool:
	if e.kind==F.DECOY: return true
	if e.kind==F.ANCHOR: r.coast.log.chain=0
	if e.kind in [F.STONE,F.ANCHOR,F.WALL,F.RUNE,F.MIRROR]:
		r._impact(r.Economy.impact(r.IMPACT[e.kind],r.rank))
		return true
	return false

static func miss(r,obj:Dictionary) -> bool:
	if obj.get("bridge",false):
		r.coast.log.piers=maxi(0,r.coast.log.piers-1)
		r._impact(23)
		if r.coast.log.piers==0 and r.hp>0:
			r.phase=r.Phase.MISSED
			r.release_controls()
		return true
	if obj.kind in [E.PENNANT,E.COVER]:
		r._impact(20)
		r.effect.emit("flame",obj.p,0)
		return true
	return obj.kind in [E.INGOT,E.RAFT]

static func mark(r,obj:Dictionary):
	if obj.kind in [E.PENNANT,E.COVER]:
		r.course=obj.p.y
		r.shelter=1.35
	r.coast.found+=1
	r.charge=mini(100,r.charge+5)
	if obj.kind==E.COVER: r.effect.emit("beam",Vector2(1034,730-obj.p.y),0)
	r.effect.emit("pickup",obj.p,0)

static func tip(r) -> String:
	for obj in r.coast.obstacles:
		if obj.get("bridge",false): return "Бомба! Коснись фитиля до удара"
		match obj.kind:
			E.INGOT: return "Слиток на свободе! Коснись его"
			E.RAFT: return "Коснись баржи и забери груз"
			E.COVER: return "Залп! Уведи караван к щиту"
			E.PENNANT: return "Коснись зелёного флага"
	for e in r.foes:
		if e.kind in [F.QUEEN,F.DRAGON]:
			if e.shields==0: return "Щит снят! Огонь по боссу  •  %.1f с"%e.open
			if e.kind==F.DRAGON: return "Отрази пламя выстрелом в зеркало  •  %d/2"%(2-e.shields)
			return "Сбей летящие якоря  •  %d/2"%(2-e.shields)
		if e.kind==F.RUNE or e.kind==F.WALL:
			return "Смени цель! Последний удар" if e.left==1 else "Бей по метке  •  Осталось %d"%e.left
		if e.kind==F.ARCHER and e.get("role","")=="hunter": return "Стреляй по лучнику с пером"
		if e.kind==F.MIRROR: return "Целься в зеркало"
	return ""
