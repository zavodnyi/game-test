extends RefCounted

## Fixed-step combat. Coordinates use a 1280 × 720 landscape playfield.
signal effect(kind: String, at: Vector2, amount: int)

enum Phase { SAILING, CAMP, DELIVERED, WRECK }
enum Foe { TRADER, RAIDER, SORCERER, BEE, RAM, ADMIRAL }
enum Mod { GUN, BURST, ICE, SPREAD, REPAIR, RAPID, FREIGHT }
const NAMES := ["Янтарный берег", "Алые скалы", "Врата Солнца"]
const HP := [0, 23, 34, 12, 72, 540]
const SPEED := [0, 159, 122, 224, 96, 93]
const RADIUS := [0, 47, 49, 42, 63, 107]
const IMPACT := [0, 12, 11, 16, 23, 0]
const COINS := [0, 3, 5, 3, 7, 45]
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

func _init(levels: Array = [0, 0, 0], route_seed: int = 0, challenge := false):
	storm = challenge
	if route_seed:
		rng.seed = route_seed
	else:
		rng.randomize()
	max_hp = 100 + levels[0] * 12
	hp = max_hp
	power = 12 + levels[1]
	charge = 35
	solar_damage = 34 + levels[2] * 7
	_plan_leg()

func _plan_leg() -> void:
	time = 0.0
	next = 0
	schedule.clear()
	var at := 0.1
	var formations: Array = WAVES[leg].duplicate()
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
			at += rng.randf_range(0.52, 0.85)
		at += rng.randf_range(1.52, 2.35) * (0.62 if storm else 1.0)
	for index in cargo:
		for j in 3:
			schedule.append({"at": 4.0 + index * 6 + j * 0.8, "type": [4, 3, 1][j]})
	schedule.sort_custom(func(a, b): return a.at < b.at)

func progress() -> float:
	if phase == Phase.CAMP or phase == Phase.DELIVERED:
		return 1.0
	return clampf((next - foes.size()) / float(schedule.size()), 0.0, 0.99)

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
	stop_shooting()
	shots.clear()
	gold += 20
	if leg == 2:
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
	return Vector2(231.0 + 13.0 * sin(journey * 0.79), 392.0 + 28.0 * sin(journey * 1.17))

func muzzle() -> Vector2:
	return ship() + Vector2(124, 12)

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
	threats.clear()
	for e in foes:
		if e.p.x < 1330:
			_hit(e, solar_damage, false)
	effect.emit("sun", muzzle(), 0)

func _spawn(type: int, x := 1355.0) -> void:
	var lane := rng.randi_range(0, 3)
	if lane == last_lane:
		lane = (lane + rng.randi_range(1, 3)) % 4
	last_lane = lane
	var y := 202.0 + lane * 118 + rng.randf_range(-22, 22)
	if type == Foe.ADMIRAL:
		y = 367
	var life: int = HP[type] + (leg * 5 if type == Foe.RAM else 0)
	if storm:
		life = ceili(life * 1.26)
	foes.append({"kind":type, "p":Vector2(x,y), "r":RADIUS[type], "lane":y,
		"vel":Vector2.ZERO, "hp":life, "max":life, "t":0.0, "phase":rng.randf_range(0, TAU),
		"cold":0.0, "hit":0.0, "cd":1.1, "casts":0, "hold":rng.randf_range(810,1020)})

func _move_enemy(e: Dictionary, dt: float) -> void:
	var type: int = e.kind
	var boss := type == Foe.ADMIRAL
	var prev: Vector2 = e.p
	e.hit = maxf(e.hit - dt, 0)
	e.cold = maxf(e.cold - dt, 0)
	var delta := dt * (0.50 if e.cold > 0 else 1.0)
	e.t += delta
	var speed: float = SPEED[type] * (1.0 + 0.09 * leg + (0.18 if storm else 0.0))
	var waypoint: float = 1020 if boss else e.hold
	if (boss or (type == Foe.SORCERER and e.casts < 2)) and prev.x < waypoint:
		e.cd -= delta
		if e.cd <= 0:
			var start: Vector2 = prev - Vector2(e.r * 0.72, 0)
			var dir := start.direction_to(ship())
			var angles := [-0.18, 0.0, 0.18] if boss else [0.0]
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
	e.p.y = lerpf(ship().y, e.lane + wave * (133 if boss else 32), anchor)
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
	hp = maxi(0, hp - damage)
	hull_time = 0.24
	effect.emit("hurt", ship(), damage)
	if hp == 0:
		stop_shooting()
		phase = Phase.WRECK

func _strike(s: Dictionary) -> bool:
	for orb in threats:
		if s.p.distance_squared_to(orb.p) < 33 * 33:
			threats.erase(orb)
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

func step(dt: float) -> void:
	if phase != Phase.SAILING:
		return
	time += dt
	journey += dt
	hull_time = maxf(0, hull_time - dt)
	volley -= dt
	while next < schedule.size() and time >= schedule[next].at:
		_spawn(schedule[next].type)
		next += 1
	var escort := -1
	for e in foes:
		if e.hp <= 0:
			continue
		_move_enemy(e, dt)
		if e.kind == Foe.ADMIRAL and e.casts in [2,4,6,8] and e.get("last_escort",0) != e.casts:
			e.last_escort = e.casts
			escort = Foe.RAIDER if e.casts % 4 else Foe.BEE
	if escort >= 0:
		_spawn(escort, 935)
	if trigger and volley <= 0:
		_fire()
	for i in range(shots.size()-1, -1, -1):
		var s := shots[i]
		s.p += s.v * dt
		if not Rect2(-20,-20,1440,770).has_point(s.p) or _strike(s):
			shots.remove_at(i)
	for i in range(foes.size()-1, -1, -1):
		var e := foes[i]
		if e.hp <= 0:
			foes.remove_at(i)
		elif e.p.x <= ship().x + 74 + e.r:
			foes.remove_at(i)
			e.hp = 0
			_impact(IMPACT[e.kind])
			if phase == Phase.WRECK:
				return
	for i in range(threats.size()-1, -1, -1):
		var orb := threats[i]
		orb.p += orb.v * dt
		if orb.p.x < ship().x + 98:
			if absf(orb.p.y - ship().y) < 122:
				_impact(9)
			threats.remove_at(i)
			if phase == Phase.WRECK:
				return
	if next == schedule.size() and foes.is_empty() and threats.is_empty():
		_finish_leg()
