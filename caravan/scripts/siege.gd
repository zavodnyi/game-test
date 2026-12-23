extends RefCounted
## Scripted encounters of the Scarlet Cliffs. All clocks run on the voyage's
## fixed combat tick, including the second crystal and the exposed boiler.
const Coast = preload("res://scripts/coast.gd")
enum Foe {
	TRADER, RAIDER, SORCERER, BEE, RAM, ADMIRAL, CORSAIR,
	GUARD, MORTAR, DART, ORE, CAGE, CRYSTAL, SCORPION, KEEP, NODE, GUN, MISSILE,
	STONE, SAPPER, ARCHER, DECOY, ANCHOR, QUEEN, DRAGON, RUNE, MIRROR, WALL,
	SCARAB, DIVER, DOUBLE, TORPEDO, FLOE, LENS, LEVIATHAN, EMPRESS, MANTA, GEM
}
const BOSSES := [Foe.ADMIRAL, Foe.CORSAIR, Foe.SCORPION, Foe.KEEP,Foe.QUEEN,Foe.DRAGON,
	Foe.LEVIATHAN,Foe.EMPRESS,Foe.MANTA]
const TITLES := {Foe.ADMIRAL:"Адмирал", Foe.CORSAIR:"Красный корсар",
	Foe.SCORPION:"Нефритовый скорпион", Foe.KEEP:"Крепость на ходу",
	Foe.QUEEN:"Рада, хозяйка цепей",Foe.DRAGON:"Огненный змей",
	Foe.LEVIATHAN:"Ледяной левиафан",Foe.EMPRESS:"Королева миражей",Foe.MANTA:"Зеркальная манта"}
const OBJECTS := [Foe.CAGE, Foe.ORE, Foe.CRYSTAL,Foe.DECOY,Foe.RUNE,Foe.WALL,Foe.MIRROR,Foe.ANCHOR,
	Foe.SCARAB,Foe.DIVER,Foe.DOUBLE,Foe.TORPEDO,Foe.FLOE,Foe.LENS,Foe.GEM]
const SEALS := [Foe.CAGE, Foe.ORE, Foe.CRYSTAL, Foe.NODE, Foe.GUN, Foe.MORTAR,
	Foe.STONE,Foe.ANCHOR,Foe.ARCHER,Foe.DECOY,Foe.SAPPER,Foe.WALL,Foe.RUNE,Foe.MIRROR,
	Foe.SCARAB,Foe.DIVER,Foe.DOUBLE,Foe.TORPEDO,Foe.FLOE,Foe.LENS,Foe.GEM]
const PARTS := [Foe.NODE, Foe.GUN]
const LINK_TIME := 4.0
const BOILER_TIME := 10.5
const SIEGE_LIMIT := 70.0
const SHIELD_HP := 22
const MORTAR_TIME := 10.0
const TIMED := {
	Coast.Job.BRIDGE:[Foe.CAGE, [1.4,11.0,22.0]],
	Coast.Job.ORE:[Foe.ORE, [1.0,8.0,15.0,22.0]],
	Coast.Job.BATTERY:[Foe.MORTAR, [0.4,11.0,22.0]],
	Coast.Job.CRYSTAL:[Foe.CRYSTAL, [1.2,11.5,22.0]]
}

static func plan(r):
	if not r.coast or not TIMED.has(r.coast.job):
		return
	var spec: Array = TIMED[r.coast.job]
	var high: bool = r.leg == 0
	for at in spec[1]:
		r.schedule.append({"at":at, "type":spec[0], "height":236 if high else 487})
		high = not high

static func enter(r, event: Dictionary):
	var e: Dictionary = r._spawn(event.type)
	if event.has("height"):
		e.lane = event.height
		e.p.y = e.lane
	r.Dispatch.enter(r,e,event)
	if e.kind>=Foe.SCARAB: r.Salt.enter(r,e)
	if event.get("role","") in ["front","back"]:
		e.hp=31
		e.max=31
		e.sealed=event.role=="front"
		e.p.x=1190
	if e.kind == Foe.CRYSTAL:
		# Only the two halves reference this state. No reference cycle.
		var pair := {"deadline":0.0}
		var twin: Dictionary = r._spawn(Foe.CRYSTAL)
		twin.lane = 730 - e.lane
		twin.p.y = twin.lane
		e.pair = pair
		twin.pair = pair
		e.top = e.lane < twin.lane
		twin.top = not e.top

static func setup(e: Dictionary):
	if e.kind in SEALS:
		e.sealed = true
	match e.kind:
		Foe.GUARD: e.armor = SHIELD_HP
		Foe.MORTAR:
			e.cd = 1.0
			e.hold = 1020
			e.lane = clampf(e.lane,228,482)
		Foe.DART:
			e.lane = clampf(e.lane,230,485)
			e.dash = 0.0
		Foe.SCORPION, Foe.KEEP:
			e.p.y = 370
			e.lane = 370
			e.escape = SIEGE_LIMIT
			e.shields = 2
			e.open = 0.0
			e.round = 0
			e.cd = 2.8

static func protected(e: Dictionary) -> bool:
	return e.get("shields",0) > 0

static func reset_aim(r,e: Dictionary):
	if is_same(r.lock,e) or is_same(r.candidate,e):
		r.lock = {}
		r.candidate = {}
		r.settling = 0.0

static func launch(r,origin: Vector2):
	var missile: Dictionary = r._spawn(Foe.MISSILE,origin.x)
	missile.p = origin
	missile.lane = origin.y
	r.effect.emit("rocket",origin,0)

static func deploy(r, boss: Dictionary):
	boss.round += 1
	boss.shields = 2
	boss.open = 0.0
	reset_aim(r,boss)
	if boss.kind==Foe.SCORPION:
		boss.shields=1
		boss.casts=0
		boss.cd=1.6
		r.effect.emit("shell",boss.p,0)
		return
	for side in [-1,1]:
		var part: Dictionary = r._spawn(Foe.GUN,boss.p.x-155)
		part.base = boss
		part.side = side
		part.cd = 1.8 if side == -1 else 3.2
		part.p.y = boss.p.y + side*124
	r.effect.emit("shell",boss.p,0)

static func advance_boss(r,e: Dictionary,dt: float):
	if e.p.x > 1030:
		e.p.x = maxf(1030,e.p.x-dt*172)
		return
	e.escape = maxf(0,e.escape-dt)
	if e.escape == 0:
		r.coast.escaped = true
		r.release_controls()
		r.phase = r.Phase.MISSED
		return
	var keep: bool = e.kind == Foe.KEEP
	var y := 364.0 + sin(e.t*1.1)*(31 if keep else 63)
	if e.round == 0 or (not keep and e.round == 1 and e.hp*2 <= e.max and r.hook.is_empty()):
		deploy(r,e)
	if keep and not protected(e):
		e.open -= dt
		if e.open <= 0:
			deploy(r,e)
	e.p.y = y
	e.cd -= dt
	if e.cd > 0:
		return
	var origin: Vector2 = e.p - Vector2(102,0)
	# Fully independent attacks. The beam and sting have separate wind-ups
	# and are the only dodge prompts during these battles.
	var enraged: bool = e.hp*2 <= e.max
	if e.casts % 3 == 0:
		var wait := 1.45 if keep else 1.5 if protected(e) else 1.25
		r.hook = {"p":Vector2(origin.x,r.ship().y),"windup":wait,"boss":e,
			"attack":"Луч" if keep else "Жало"}
		if not keep and protected(e):
			r.hook.gong = Vector2(684,235 if e.round==1 else 494)
		r._alert(r.hook,wait + (0.0 if keep else (origin.x-r.ship().x-38)/1150.0))
	elif keep:
		if not protected(e):
			launch(r,origin+Vector2(0,92 if e.casts%2 else -92))
			if enraged:
				launch(r,origin+Vector2(0,-92 if e.casts%2 else 92))
		else:
			r._spawn(Foe.GUARD if enraged else Foe.RAIDER,980)
	elif e.casts%3 == 1:
		var dir := origin.direction_to(r.ship())
		var salvo := {"hit":false}
		for angle in [-0.13,0,0.13]:
			r.threats.append({"p":origin, "v":dir.rotated(angle)*308,
				"damage":20, "salvo":salvo, "jade":true})
		r.effect.emit("magic",origin,0)
	else:
		r._spawn(Foe.DART,1050)
		if enraged:
			r._spawn(Foe.DART,1245)
	e.casts += 1
	e.cd = 1.99 if enraged else 2.4

static func move(r,e: Dictionary,dt: float,delta: float,speed: float):
	var before: Vector2 = e.p
	match e.kind:
		Foe.SCORPION,Foe.KEEP:
			advance_boss(r,e,dt)
		Foe.NODE,Foe.GUN:
			e.p = e.base.p + Vector2(-170+16*sin(2*e.t), e.side*(124+16*sin(e.t*2)))
			if e.kind == Foe.GUN:
				e.cd -= delta
				if e.cd <= 0:
					launch(r,e.p-Vector2(44,0))
					e.cd = 3.4
		Foe.CAGE,Foe.CRYSTAL:
			e.p.x -= speed * dt
			e.p.y = e.lane+sin(e.t*1.75)*23
			if e.kind == Foe.CRYSTAL and e.pair.deadline > 0 and r.journey > e.pair.deadline:
				e.hp = 0
				r.effect.emit("miss",e.p,0)
		Foe.ORE:
			e.p.x -= speed*delta
			# A vein stays embedded in its cliff, above or below the ship.
			e.p.y = e.lane+sin(e.t*1.9)*18
		Foe.MISSILE:
			e.p.x -= (speed+minf(125,e.t*94))*delta
			e.p.y = move_toward(e.p.y,r.ship().y,delta*178)
		Foe.MORTAR:
			if e.p.x > e.hold:
				e.p.x = maxf(e.hold,e.p.x-speed*dt)
			else:
				e.cd -= delta
				if e.cd <= 0:
					launch(r,e.p-Vector2(50,0))
					e.cd = 2.75
			e.p.y = e.lane+sin(e.t*1.7)*16
			if e.t >= MORTAR_TIME:
				e.hp = 0
				r.effect.emit("miss",e.p,0)
		Foe.GUARD,Foe.DART:
			var dart: bool = e.kind == Foe.DART
			var boost := 1.0
			if dart:
				e.dash = maxf(0,e.dash-dt)
				if e.casts == 0 and e.p.x < 970:
					e.casts = 1
					e.lane = 730-e.lane
					e.dash = 0.34
					reset_aim(r,e)
					r.effect.emit("turn",e.p,0)
				boost = 0.34 if e.dash > 0 else 1.38 if e.p.x < 725 else 1.0
			elif e.armor == 0:
				boost = 1.35
			e.p.x -= speed*boost*delta
			var flank := 1 if e.lane > 365 else -1
			var y := lerpf(r.ship().y+flank*(e.r+15),e.lane+18*sin(e.t*2.7),clampf((e.p.x-415)/447.0,0,1))
			e.p.y = move_toward(e.p.y,y,dt*(820 if dart else 430))
	e.vel = (e.p-before)/dt

static func broken(r,e: Dictionary):
	match e.kind:
		Foe.NODE,Foe.GUN:
			e.base.shields -= 1
			r.effect.emit("shatter",e.p,0)
			if not protected(e.base):
				if e.kind == Foe.GUN:
					e.base.open = BOILER_TIME
					r.coast.openings += 1
				r.effect.emit("exposed",e.base.p,0)
		Foe.CAGE:
			r.coast.found += 1
			r.effect.emit("free",e.p,0)
		Foe.MORTAR:
			if r.coast.job == Coast.Job.BATTERY:
				r.coast.found += 1
			r.effect.emit("shatter",e.p,0)
		Foe.ORE:
			r.coast.found += 1
			r.effect.emit("ore",e.p,0)
			for other in r.foes:
				if other.hp>0 and other.kind not in OBJECTS and other.p.distance_to(e.p) < 225:
					r._hit(other,48,false)
		Foe.CRYSTAL:
			if e.pair.deadline == 0:
				e.pair.deadline = r.journey + LINK_TIME
				r.effect.emit("link",e.p,0)
			elif r.journey <= e.pair.deadline:
				r.coast.found += 1
				r.charge = mini(100,r.charge+24)
				r.effect.emit("pair",e.p,0)
		Foe.MISSILE:
			r.coast.intercepted += 1
			r.effect.emit("blast",e.p,0)


# An aimed hit redirects a rocket. An incidental hit or a flare only destroys it.
static func countershot(r, source: Vector2):
	var nearest := {}
	var distance := INF
	for e in r.foes:
		if e.hp <= 0 or e.kind in OBJECTS or e.kind == Foe.MISSILE or protected(e) or e.p.x > 1290:
			continue
		var d := source.distance_to(e.p)
		if d < distance:
			distance = d
			nearest = e
	if nearest.is_empty():
		r.effect.emit("rebound",source,0)
		r.charge = mini(100,r.charge+12)
		r.effect.emit("parry",source,12)
		return
	r.shots.append({"p":source,"v":source.direction_to(nearest.p)*1020,
		"power":56,"counter":nearest,"focused":true})
	r.effect.emit("counter",source,0)
