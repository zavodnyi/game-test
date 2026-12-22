extends RefCounted

## Fixed-step combat. Coordinates use a 1280 × 720 landscape playfield.
signal effect(kind: String, at: Vector2, amount: int)

const Coast = preload("res://scripts/coast.gd")
enum Phase { SAILING, CAMP, DELIVERED, WRECK, MISSED }
enum Foe { TRADER, RAIDER, SORCERER, BEE, RAM, ADMIRAL, CORSAIR }
enum Mod { GUN, BURST, ICE, SPREAD, REPAIR, RAPID, FREIGHT }
const NAMES := ["Янтарный берег", "Алые скалы", "Врата Солнца"]
const HP := [0, 23, 34, 12, 72, 540, 860]
const SPEED := [0, 159, 122, 224, 96, 93, 120]
const RADIUS := [0, 47, 49, 42, 63, 107, 113]
const IMPACT := [0, 12, 11, 16, 23, 0, 0]
const COINS := [0, 3, 5, 3, 7, 45, 70]
const FREIGHT_VALUE := 95
const STORM_VALUE := 180
const SUN_MAX := 100
# Digit = enemy class. Groups enter in staggered formations from different heights.
const WAVES := [
	["1", "11", "13", "21", "113", "41", "213"],
	["31", "211", "43", "331", "241", "1331", "224"],
	["413", "221", "4331", "1243", "3132", "5"],
]
const MODS := [
	["Литое ядро", "+40% к урону\nкаждого выстрела", 1],
	["Огненный след", "Взрыв задевает\nсоседние цели", 4],
	["Синий лёд", "Попадание замедляет\nврага на 50%", 8],
	["Картечь", "Два боковых ядра\nс половиной урона", 6],
	["Ремонт", "Восстановить до\n50 ед. прочности", 2],
	["Быстрый фитиль", "Перезарядка пушки\nна 25% быстрее", 7],
	["Ценный груз", "+95 монет за победу\nБольше пиратов", 5],
]
const LOW := 536.0
const HIGH := 192.0
const HEIGHT_SPEED := 410.0
var coast: Coast
var wing: int
var wing_timer := 0.0
var altitude := 377.0
var requested := 377.0
var tilt := 0.0
var tow_y := 377.0
var piloting := false
var hook: Dictionary = {}
var rng := RandomNumberGenerator.new()
var storm := false
var phase := Phase.SAILING
var leg := 0
var hp: int
var max_hp: int
var hull_time := 0.0
var time := 0.0
var journey := 0.0
var gold := 0
var defeated := 0
var cargo := 0
var power: int
var charge: int
var solar_damage: int
var volley := 0.0
var reload := 0.264
var trigger := false
var aim := Vector2.ZERO
var lock: Dictionary = {}
var foes: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var threats: Array[Dictionary] = []
var schedule: Array[Dictionary] = []
var offers: Array[int] = []
var installed: Array[int] = []
var next := 0
var last_lane := -1

func _init(levels: Array = [0, 0, 0], route_seed: int = 0, challenge := false, job := -1, support := Coast.Ally.SHIELD):
	if job >= 0 and job < Coast.COUNT:
		coast = Coast.new(job)
	wing = support if coast else -1
	storm = challenge and not coast
	if route_seed:
		rng.seed = route_seed
	else:
		rng.randomize()
	max_hp = 100 + levels[0] * 12
	hp = max_hp
	power = 12 + levels[1]
	charge = 65 if coast and coast.job == Coast.Job.SWARM else 35
	solar_damage = 34 + levels[2] * 7
	_plan_leg()

func legs() -> int:
	return 2 if coast else 3

func place() -> int:
	return Coast.PLACES[coast.job] if coast else leg

func title() -> String:
	return Coast.LABELS[coast.job] if coast else NAMES[leg]

func stars() -> int:
	if not coast or phase != Phase.DELIVERED:
		return 0
	return 1 | (2 if hp * 5 >= max_hp * 3 else 0) | (4 if coast.mastered() else 0)

func _plan_leg() -> void:
	time = 0.0
	next = 0
	schedule.clear()
	var at := 0.1
	var formations: Array = WAVES[leg].duplicate()
	if coast:
		coast.start_leg()
		formations = Coast.SQUADS[coast.job][leg].duplicate()
	# Keep the introductory encounter and the boss in place.
	for i in range(1, formations.size() - 2, 2):
		if rng.randf() < 0.5:
			var tmp = formations[i]
			formations[i] = formations[i+1]
			formations[i+1] = tmp
	for group: String in formations:
		if storm and group != "5":
			group += ["1","2","3"][rng.randi_range(0,2)]
		for code in group:
			schedule.append({"at": at, "type": code.to_int()})
			if coast and coast.job == Coast.Job.SWARM and group.begins_with("333"):
				at += 0.23
			else:
				at += rng.randf_range(0.52, 0.85)
		at += rng.randf_range(1.52, 2.35) * (0.62 if storm else 1.0)
	for index in cargo:
		for j in 3:
			schedule.append({"at": 4.0 + index * 6 + j * 0.8, "type": [4, 3, 1][j]})
	schedule.sort_custom(func(a, b): return a.at < b.at)

func progress() -> float:
	if phase == Phase.CAMP or phase == Phase.DELIVERED:
		return 1.0
	var fraction := clampf((next - foes.size()) / float(schedule.size()), 0.0, 0.99)
	if coast and not coast.settled(leg):
		var last: float = Coast.EVENTS[coast.job][leg].back()[0]
		fraction = minf(fraction, time / (last + 5.7))
	return fraction

func choose(mod: int) -> void:
	if phase != Phase.CAMP or not offers.has(mod):
		return
	match mod:
		Mod.GUN: power = roundi(power * 1.4)
		Mod.RAPID: reload *= 0.75
		Mod.REPAIR: hp = mini(max_hp, hp + 50)
		Mod.FREIGHT: cargo += 1
	installed.append(mod)
	offers.clear()
	leg += 1
	phase = Phase.SAILING
	_plan_leg()

func _finish_leg() -> void:
	release_controls()
	shots.clear()
	gold += 20
	if leg == legs()-1:
		if coast and not coast.success():
			phase = Phase.MISSED
			return
		phase = Phase.DELIVERED
		gold += cargo * FREIGHT_VALUE + 65 + (STORM_VALUE if storm else 0)
		return
	phase = Phase.CAMP
	var pool := [Mod.GUN, Mod.BURST, Mod.ICE, Mod.SPREAD]
	for m in installed:
		pool.erase(m)
	offers.assign([pool[rng.randi_range(0, pool.size() - 1)],
		Mod.REPAIR if hp < max_hp - 17 else Mod.RAPID, Mod.FREIGHT])

func ship() -> Vector2:
	return Vector2(268.0 + 8.0 * sin(journey * 0.79), altitude + 6.0 * sin(journey * 1.8))

func lift(y: float):
	if phase == Phase.SAILING:
		piloting = true
		requested = clampf(y, HIGH, LOW)

func hold_height():
	piloting = false
	requested = altitude

func release_controls():
	hold_height()
	stop_shooting()

func _fly(dt: float):
	var before := altitude
	altitude = move_toward(altitude, requested, HEIGHT_SPEED * dt)
	tilt = lerpf(tilt,(altitude-before)/(HEIGHT_SPEED*dt),minf(1,dt*10))
	tow_y = lerpf(tow_y,altitude,minf(dt*4.3,1.0))

func escort() -> Vector2:
	var y := tow_y - 19 + 5 * sin(journey*1.6)
	if cargo:
		y = clampf(y,226,480 if cargo == 2 else LOW)
	return Vector2(105,y)

func _nearest() -> Dictionary:
	var nearest := {}
	var x := 1230.0
	for e in foes:
		if e.hp > 0 and e.p.x < x:
			nearest = e
			x = e.p.x
	return nearest

func _support(dt: float):
	if wing < 0:
		return
	wing_timer = maxf(0,wing_timer - dt)
	if wing_timer > 0:
		return
	if wing == Coast.Ally.ENGINEER and hp < max_hp:
		wing_timer = 10
		var amount := mini(6,max_hp-hp)
		hp += amount
		effect.emit("heal",escort(),amount)
	if wing == Coast.Ally.GUNNER:
		var e := _nearest()
		if e.is_empty():
			return
		var origin := escort() + Vector2(50,-22)
		var dest: Vector2 = e.p + e.vel * (origin.distance_to(e.p) / 1150.0)
		shots.append({"p":origin, "v":origin.direction_to(dest)*1150,"power":9, "ally":true})
		effect.emit("fire",origin,0)
		wing_timer = 1.48

func _assist():
	# Aim assistance only fires while holding the helm. Manual aim is faster.
	var e := _nearest()
	if not e.is_empty():
		lock = e
		_fire()
		volley = reload * 1.52
		lock = {}

func muzzle() -> Vector2:
	return ship() + Vector2(113, 12)

func steer(to: Vector2) -> void:
	if phase != Phase.SAILING:
		return
	trigger = true
	aim = to
	lock = {}
	var distance := 112.0
	for e in foes:
		var candidate: float = to.distance_to(e.p) - e.r * 0.45
		if candidate < distance:
			distance = candidate
			lock = e
	# Short taps may arrive and end before the next simulation tick.
	if volley <= 0.0:
		_fire()

func stop_shooting() -> void:
	trigger = false
	lock = {}

func target() -> Vector2:
	if not lock.is_empty() and lock.hp > 0:
		return lock.p
	return aim

func _fire() -> void:
	volley = reload
	var src := muzzle()
	var dest := target()
	if not lock.is_empty() and lock.hp > 0:
		dest += lock.vel * (dest.distance_to(src) / 1290.0)
	var dir := (dest - src).normalized()
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	shots.append({"p":src, "v":dir * 1290, "power":power})
	if Mod.SPREAD in installed:
		for angle in [-0.16, 0.16]:
			shots.append({"p":src, "v":dir.rotated(angle) * 1240, "power":ceili(power * 0.5)})
	effect.emit("fire", src, 0)

func sun() -> void:
	if phase != Phase.SAILING or charge < SUN_MAX:
		return
	charge = 0
	var downed := 0
	# The same flare triggers a different response from each support ship.
	if wing == Coast.Ally.SHIELD:
		wing_timer = 0
		effect.emit("barrier",escort(),0)
	elif wing == Coast.Ally.ENGINEER and hp < max_hp:
		var repair := mini(8,max_hp-hp)
		hp += repair
		effect.emit("heal",escort(),repair)
	if coast:
		coast.intercepted += threats.size()
	threats.clear()
	for e in foes:
		if e.p.x < 1330 and e.hp > 0:
			_hit(e, solar_damage + (12 if wing == Coast.Ally.GUNNER else 0), false)
			if e.kind == Foe.BEE and e.hp <= 0:
				downed += 1
	if coast:
		coast.swarm_best = maxi(coast.swarm_best,downed)
	effect.emit("sun", muzzle(), 0)

func _spawn(type: int, x := 1355.0) -> void:
	var lane := rng.randi_range(0, 3)
	if lane == last_lane:
		lane = (lane + rng.randi_range(1, 3)) % 4
	last_lane = lane
	var y := 202.0 + lane * 118 + rng.randf_range(-22, 22)
	if type in [Foe.ADMIRAL,Foe.CORSAIR]:
		y = 367
	var life: int = HP[type] + (leg * 5 if type == Foe.RAM else 0)
	if storm:
		life = ceili(life * 1.26)
	foes.append({"kind":type, "p":Vector2(x,y), "r":RADIUS[type], "lane":y,
		"vel":Vector2.ZERO, "hp":life, "max":life, "t":0.0, "phase":rng.randf_range(0, TAU),
		"cold":0.0, "hit":0.0, "cd":1.1, "casts":0, "hold":rng.randf_range(810,1020)})

func _move_enemy(e: Dictionary, dt: float) -> void:
	var type: int = e.kind
	var boss := type in [Foe.ADMIRAL,Foe.CORSAIR]
	var prev: Vector2 = e.p
	e.hit = maxf(e.hit - dt, 0)
	e.cold = maxf(e.cold - dt, 0)
	var delta := dt * (0.50 if e.cold > 0 else 1.0)
	e.t += delta
	var speed: float = SPEED[type] * (1.0 + 0.09 * leg + (0.18 if storm else 0.0))
	var waypoint: float = 1020 if boss else e.hold
	if (boss or (type == Foe.SORCERER and e.casts < 2)) and prev.x < waypoint:
		e.cd -= delta
		# Ice slows the captain's casting clock, but the hook has its own travel
		# time. It must not be rearmed twice within the same cast.
		if type == Foe.CORSAIR and hook.is_empty() and e.casts % 2 == 0 and e.cd < 1.05 and e.get("last_hook",-1) != e.casts:
			e.last_hook = e.casts
			hook = {"p":Vector2(prev.x-98,ship().y),"windup":1.05,"boss":e}
			effect.emit("warning",prev,0)
		if e.cd <= 0:
			var start: Vector2 = prev - Vector2(e.r * 0.72, 0)
			var dir := start.direction_to(ship())
			var angles := [-0.18, 0.0, 0.18] if boss else [0.0]
			if type == Foe.CORSAIR:
				if e.casts % 2 == 0:
					angles = []
				elif e.hp * 2 < e.max:
					angles = [-0.42,-0.21,0.0,0.21,0.42]
			for a in angles:
				threats.append({"p":start, "v":dir.rotated(a) * (287 if boss else 224)})
			e.casts += 1
			e.cd = (1.9 if e.hp > e.max * 0.5 else 1.48) if boss else 3.2
			effect.emit("magic", start, 0)
	else:
		if type == Foe.BEE and prev.x < 784:
			speed *= 1.48
		e.p.x -= speed * delta
	var wave := sin(e.t * (1.27 if boss else 2.25) + e.phase)
	var anchor := clampf((prev.x - 345.0) / 540.0, 0, 1)
	# Attackers commit to a line before impact. A last-second dodge can save a hull.
	if not boss and prev.x < 618 and not e.has("line"):
		e.line = ship().y
	var heading: float = e.get("line",ship().y)
	if type == Foe.CORSAIR and not hook.is_empty():
		heading = hook.p.y
		anchor = 0
	e.p.y = move_toward(prev.y,lerpf(heading,e.lane + wave * (133 if boss else 32),anchor),dt*404)
	e.vel = (e.p - prev) / dt

func _hit(e: Dictionary, damage: int, cannon: bool) -> void:
	if e.hp <= 0:
		return
	e.hp -= damage
	e.hit = 0.105
	if cannon and Mod.ICE in installed:
		e.cold = 1.4
	if e.hp <= 0:
		gold += COINS[e.kind]
		defeated += 1
		if cannon:
			charge = mini(SUN_MAX, charge + 9)
		effect.emit("kill", e.p, COINS[e.kind])
	else:
		effect.emit("hit", e.p, damage)
		if cannon:
			charge = mini(SUN_MAX, charge + 1)

func _impact(damage: int) -> void:
	if wing == Coast.Ally.SHIELD and wing_timer <= 0:
		wing_timer = 16
		effect.emit("shield",ship(),0)
		return
	hp = maxi(0, hp - damage)
	hull_time = 0.24
	effect.emit("hurt", ship(), damage)
	if hp == 0:
		release_controls()
		phase = Phase.WRECK

func _strike(s: Dictionary) -> bool:
	for orb in threats:
		if s.p.distance_squared_to(orb.p) < 33 * 33:
			threats.erase(orb)
			if coast:
				coast.intercepted += 1
			charge = mini(SUN_MAX, charge + 5)
			effect.emit("hit", s.p, 0)
			return true
	for e in foes:
		if e.hp <= 0 or s.p.distance_to(e.p) > e.r + 10:
			continue
		_hit(e, s.power, true)
		if Mod.BURST in installed:
			effect.emit("blast", e.p, 0)
			for other in foes:
				if other != e and other.p.distance_to(e.p) < 162.0:
					_hit(other, roundi(s.power * 0.68), false)
		return true
	return false

func _hook_step(dt: float):
	if hook.is_empty() or phase != Phase.SAILING:
		return
	var boss: Dictionary = hook.boss
	if boss.hp <= 0:
		hook.clear()
		return
	if hook.windup > 0:
		hook.windup -= dt
		return
	hook.p.x -= dt * 790
	if hook.p.x < ship().x + 38:
		if absf(hook.p.y - ship().y) < 85:
			coast.hooked += 1
			_impact(23)
		hook.clear()

func _crossings(dt: float):
	coast.scroll(leg,time,dt)
	var lead := ship()
	for i in range(coast.obstacles.size()-1,-1,-1):
		var obj := coast.obstacles[i]
		var p: Vector2 = obj.p
		var distance := absf(lead.y - p.y)
		match obj.kind:
			Coast.Event.GATE:
				if p.x <= lead.x and not obj.leading:
					obj.leading = true
					obj.safe = distance <= Coast.GATE_ROOM
				if p.x > escort().x:
					continue
				if obj.safe and absf(escort().y-p.y) <= Coast.GATE_ROOM:
					coast.passed += 1
					effect.emit("gate",lead,0)
				else:
					_impact(16)
			Coast.Event.MINE:
				if p.x > lead.x + 30:
					continue
				if distance < Coast.MINE_RADIUS:
					effect.emit("blast",p,0)
					_impact(16)
			_:
				if p.distance_to(lead) < Coast.CATCH_RADIUS:
					coast.found += 1
					charge = mini(SUN_MAX,charge+12)
					effect.emit("pickup",p,0)
				elif p.x > lead.x - Coast.CATCH_RADIUS:
					continue
				else:
					effect.emit("miss",p,0)
		coast.obstacles.remove_at(i)

func step(dt: float) -> void:
	if phase != Phase.SAILING:
		return
	time += dt
	journey += dt
	hull_time = maxf(0, hull_time - dt)
	volley -= dt
	_fly(dt)
	if coast:
		_crossings(dt)
		_hook_step(dt)
		if phase == Phase.WRECK:
			return
		_support(dt)
	while next < schedule.size() and time >= schedule[next].at:
		_spawn(schedule[next].type)
		next += 1
	var escort := -1
	for e in foes:
		if e.hp <= 0:
			continue
		_move_enemy(e, dt)
		if e.kind in [Foe.ADMIRAL,Foe.CORSAIR] and e.casts in [2,4,6,8] and e.get("last_escort",0) != e.casts:
			e.last_escort = e.casts
			escort = Foe.RAIDER if e.casts % 4 else Foe.BEE
	if escort >= 0:
		_spawn(escort, 935)
	if volley <= 0:
		if trigger:
			_fire()
		elif piloting:
			_assist()
	for i in range(shots.size()-1, -1, -1):
		var s := shots[i]
		s.p += s.v * dt
		if not Rect2(-20,-20,1440,770).has_point(s.p) or _strike(s):
			shots.remove_at(i)
	for i in range(foes.size()-1, -1, -1):
		var e := foes[i]
		if e.hp <= 0:
			foes.remove_at(i)
		elif e.p.x <= ship().x + 54 + e.r:
			foes.remove_at(i)
			e.hp = 0
			if absf(e.p.y-ship().y) < 56+e.r:
				_impact(IMPACT[e.kind])
			else:
				effect.emit("dodge",e.p,0)
			if phase == Phase.WRECK:
				return
	for i in range(threats.size()-1, -1, -1):
		var orb := threats[i]
		orb.p += orb.v * dt
		if orb.p.x < ship().x + 98:
			if absf(orb.p.y - ship().y) < 87:
				_impact(9)
			threats.remove_at(i)
			if phase == Phase.WRECK:
				return
	if next == schedule.size() and foes.is_empty() and threats.is_empty():
		hook.clear()
		if not coast or coast.settled(leg):
			_finish_leg()
