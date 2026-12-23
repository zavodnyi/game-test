extends RefCounted

## Fixed-step combat. Coordinates use a 1280 × 720 landscape playfield.
signal effect(kind: String, at: Vector2, amount: int)

const Coast = preload("res://scripts/coast.gd")
enum Phase { SAILING, CAMP, DELIVERED, WRECK, MISSED }
const Siege = preload("res://scripts/siege.gd")
const Foe = Siege.Foe
enum Mod { GUN, BURST, ICE, SPREAD, REPAIR, RAPID, FREIGHT }
const NAMES := ["Янтарный берег", "Алые скалы", "Врата Солнца"]
# Indices follow Siege.Foe. Keep legacy IDs stable across save versions.
const HP := [0, 23, 34, 12, 72, 540, 860, 38, 72, 26, 34, 24, 21, 730, 665, 65, 83, 12, 46,36,35,1,25,780,880,12,12,23,
	11,23,12,12,18,11,790,760,875,12]
const SPEED := [0, 159, 122, 224, 96, 93, 120, 132, 192, 186, 128, 112, 108, 172, 172, 0, 0, 204, 140,132,123,123,177,182,182,79,128,109,
	153,170,152,214,119,122,175,180,185,0]
const RADIUS := [0, 47, 49, 42, 63, 107, 113, 56, 63, 47, 57, 57, 49, 108, 118, 47, 54, 36, 61,52,55,50,53,115,116,59,61,62,
	57,51,55,48,62,54,112,112,122,49]
const IMPACT := [0, 12, 11, 16, 23, 0, 0, 22, 0, 17, 18, 0, 0, 0, 0, 0, 0, 19, 25,16,15,0,24,0,0,19,17,23,
	19,21,17,21,14,16,0,0,0,0]
const COINS := [0, 3, 5, 3, 7, 45, 70, 6, 9, 5, 9, 7, 4, 82, 105, 4, 0, 0, 7,7,6,0,6,115,125,6,7,8,
	8,8,6,7,7,9,130,140,165,0]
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
const HEIGHT_SPEED := 500.0
const CRUISE := 377.0
const INTERCEPT_CHARGE := 12
const FOCUS_TIME := 0.10
const DRAG_SLOP := 8.0
const REPAIR_DELAY := 2.0
const BOSS_SHOT := 20
const MAGE_SHOT := 16
const TRAINING_SHOT := 13
const Armory = preload("res://scripts/armory.gd")
const Gun = Armory.Gun
const Economy = preload("res://scripts/economy.gd")
const SURVIVAL := [Coast.Place.WELLS,Coast.Place.HIVE,Coast.Place.TERRACE,Coast.Place.ROCKS,
	Coast.Place.BAZAAR,Coast.Place.FORT,Coast.Place.NIGHT,Coast.Place.VOLCANO,
	Coast.Place.SALT,Coast.Place.ICE,Coast.Place.PALACE]
var endless := false
var wave := 0
var score := 0
var rank := 0
# Never save the salvage counter with the camp.
var active_gold := 0
const Salt = preload("res://scripts/salt.gd")
var skipper := 0
var precision := 0.0
var ice_wake := 0.0
const Ravine = preload("res://scripts/ravine.gd")
var shelter := 0.0
const Dispatch = preload("res://scripts/dispatch.gd")
var gun := 0
var perk := 0
const Style = preload("res://scripts/fittings.gd")
const Orders = preload("res://scripts/orders.gd")
var skin := 0
var flag := 0
var wake := 0
var found_relics := 0
var order := -1
var order_day := -1
var bolts := 0
var draw_time := 0.0
var fresh_lock := false
var duration := 0.0
var coast: Coast
var wing: int
var wing_timer := 0.0
var altitude := CRUISE
var course := CRUISE
# A response is tied to one specific mine or hook, never a global invulnerability.
var danger: Dictionary = {}
var dodge_y := CRUISE
var window := 0.0
var remaining := 0.0
var tilt := 0.0
var tow_y := CRUISE
var hook: Dictionary = {}
var rng := RandomNumberGenerator.new()
var storm := false
var phase := Phase.SAILING
var leg := 0
var hp: int
var max_hp: int
var hull_time := 0.0
var lost_hp := 0
var loss_time := 0.0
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
var candidate: Dictionary = {}
var tracking_offset := Vector2.ZERO
var settling := 0.0
var repair_delay := 0.0
var reacquire := 0.0
var lock: Dictionary = {}
var foes: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var threats: Array[Dictionary] = []
var schedule: Array[Dictionary] = []
var offers: Array[int] = []
var installed: Array[int] = []
var next := 0
var last_lane := -1

func _init(levels: Array = [0, 0, 0], route_seed: int = 0, challenge := false, job := -1, support := Coast.Ally.SHIELD, arm := 0, trait_id := 0, outfit := 0, contract := -1, day := -1, survival := false, pilot := 0):
	skipper = -1 if contract>=0 or job in Coast.KITS else pilot
	if contract>=0 and contract<Orders.JOBS.size():
		order = contract
		order_day = day
		job = Orders.JOBS[order]
		route_seed = Orders.seed_for(order,day)
		arm = Orders.GUNS[order]
		trait_id = 0
		levels = [0,0,0]
		support = Orders.WINGS[order]
	elif job in Coast.KITS:
		arm = Coast.KITS[job]
		trait_id = 0
		levels = [0,0,0]
		support = Coast.Ally.SHIELD
	gun = arm
	perk = trait_id
	skin = outfit
	if route_seed:
		rng.seed = route_seed
	else:
		rng.randomize()
	if job >= 0 and job < Coast.COUNT:
		coast = Coast.new(job,rng.seed)
	wing = support if coast else -1
	endless = survival and not coast
	storm = challenge and not coast and not endless
	rank = Economy.tier(job) if order<0 else 0
	max_hp = Economy.hull(levels[0])
	hp = max_hp
	power = 12 + levels[1]
	charge = 65 if coast and coast.job == Coast.Job.SWARM else 35
	solar_damage = Economy.sun(levels[2])
	_plan_leg()

func legs() -> int:
	return 1 if order>=0 or (coast and coast.job in Coast.KITS) else 2 if coast else 3

func place() -> int:
	if endless: return SURVIVAL[wave%SURVIVAL.size()]
	if order>=0: return Orders.BIOMES[order][int(time>=45)]
	if not coast:
		return leg
	if Coast.salt(coast.job): return Salt.place(self)
	if coast.job>=Coast.Job.SLIDE: return Ravine.place(self)
	if leg:
		match coast.job:
			Coast.Job.MEDIC: return Coast.Place.AQUEDUCT
			Coast.Job.GLASS: return Coast.Place.BAZAAR
			Coast.Job.CLOCK: return Coast.Place.ROCKS
			Coast.Job.TWINS: return Coast.Place.BEACON
			Coast.Job.DEPARTURE: return Coast.Place.BAZAAR
			Coast.Job.DANCE: return Coast.Place.HIVE
			Coast.Job.LOOP: return Coast.Place.NIGHT if coast.risky else Coast.Place.ROCKS
			Coast.Job.MAIL: return Coast.Place.BEACON
			Coast.Job.SILK: return Coast.Place.BAZAAR if coast.risky else Coast.Place.ROCKS
	if coast.job==Coast.Job.CORSAIR and not leg:
		return Coast.Place.WELLS
	return Coast.PLACES[coast.job]

func title() -> String:
	if endless: return "Волна %d"%(wave+1)
	if order>=0: return Orders.NAMES[order]
	return Coast.LABELS[coast.job] if coast else NAMES[leg]

func stars() -> int:
	if not coast or phase != Phase.DELIVERED:
		return 0
	return 1 | (2 if hp * 5 >= max_hp * 3 else 0) | (4 if coast.mastered() else 0)

# Wave transitions never visit the shop, camp or payment code.
func _survival_wave():
	var at := .25
	var pairs := ["11","3","21","31","2","4","13","31","11","21"]
	rank=mini(12,wave)
	for i in 9+mini(6,wave):
		var group: String = pairs[rng.randi_range(0,pairs.size()-1)]
		if wave>=3 and i%3==1: group+="3" if i%2 else "1"
		for code in group:
			schedule.append({"at":at,"type":code.to_int()})
			at+=.51
		at+=maxf(.75,2.1-.14*wave)
	if wave%3==2:
		schedule.append({"at":at+1.5,"type":Foe.ADMIRAL})

func _plan_leg() -> void:
	time = 0.0
	next = 0
	schedule.clear()
	active_gold=0
	if endless:
		_survival_wave()
		return
	var at := 0.1
	var formations: Array = WAVES[leg].duplicate()
	if coast:
		coast.start_leg(leg)
		if order>=0:
			Orders.plan(self)
			schedule.sort_custom(func(a,b):return a.at<b.at)
			return
		if Coast.salt(coast.job):
			Salt.plan(self)
			formations=[]
		elif coast.job>=Coast.Job.SLIDE:
			Ravine.plan(self)
			formations=[]
		elif coast.job in Dispatch.LENGTH or coast.job in Coast.SIDE:
			Dispatch.plan(self)
			if leg and coast.job in Style.SPAWNS and (coast.job!=Coast.Job.SILK or coast.risky):
				var rid := Style.ROUTES.find(coast.job)
				if not (found_relics & (1<<rid)):
					var data: Array = Style.SPAWNS[coast.job]
					coast.plan.append([data[0],Coast.Event.RELIC,data[1]])
					coast.plan.sort_custom(func(a,b):return a[0]<b[0])
			formations = []
		else:
			formations = coast.waves(leg)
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
			var kind := code.to_int()
			if code == "S":
				kind = Foe.SCORPION
			elif code == "K":
				kind = Foe.KEEP
			schedule.append({"at": at, "type": kind})
			if coast and coast.job == Coast.Job.SWARM and group.begins_with("333"):
				at += 0.23
			else:
				at += rng.randf_range(0.52, 0.85)
		at += rng.randf_range(1.52, 2.35) * (0.62 if storm else 1.0)
	for index in cargo:
		var raid := [4,3,1]
		if coast and coast.job >= Coast.Job.WATER:
			raid.append(3)
		for j in raid.size():
			schedule.append({"at": 4.0 + index * 6 + j * 0.8, "type":raid[j]})
	Siege.plan(self)
	if coast and coast.job in Ravine.OLD_PASS: Ravine.approach(self)
	schedule.sort_custom(func(a, b): return a.at < b.at)

func progress() -> float:
	if phase == Phase.CAMP or phase == Phase.DELIVERED:
		return 1.0
	if duration > 0:
		return clampf(time/duration,0,0.99)
	var fraction := clampf((next - foes.size()) / float(schedule.size()), 0.0, 0.99)
	if coast and not coast.settled():
		var last: float = coast.plan.back()[0]
		fraction = minf(fraction, time / (last + 5.7))
	return fraction

func water_repair() -> bool:
	if phase!=Phase.CAMP or not coast or coast.job!=Coast.Job.WATER or coast.found<2 or hp>=max_hp or coast.log.mended:
		return false
	coast.found-=2
	coast.log.mended = true
	hp = mini(max_hp,hp+35)
	return true

func choose(mod: int, risky := false) -> void:
	if phase != Phase.CAMP or not offers.has(mod):
		return
	if coast and coast.job in Coast.FORKS:
		coast.risky = risky
		if coast.job==Coast.Job.SILK:
			if not risky:
				power = roundi(power*1.2)
			coast.log.mended = mod==Mod.REPAIR
		elif not risky:
			hp = mini(max_hp,hp+Coast.DETOUR_HEAL)
	match mod:
		Mod.GUN: power = roundi(power * 1.4)
		Mod.RAPID: reload *= 0.75
		Mod.REPAIR: hp = mini(max_hp, hp + 50)
		Mod.FREIGHT: cargo += 1
	installed.append(mod)
	offers.clear()
	leg += 1
	loss_time = 0.0
	hull_time = 0.0
	reacquire = 0.0
	phase = Phase.SAILING
	_plan_leg()

func _finish_leg() -> void:
	release_controls()
	shots.clear()
	course = CRUISE
	if endless:
		wave+=1
		score+=100*wave
		hp=mini(max_hp,hp+12)
		_plan_leg()
		effect.emit("gate",ship(),0)
		return
	gold += 20
	if leg == legs()-1:
		if coast:
			coast.log.full = charge==SUN_MAX
		if coast and not coast.success():
			phase = Phase.MISSED
			return
		phase = Phase.DELIVERED
		if coast and coast.risky:
			gold += Coast.RISK_BONUS
		gold += cargo * FREIGHT_VALUE + 65 + (STORM_VALUE if storm else 0)
		return
	phase = Phase.CAMP
	var pool := [Mod.GUN, Mod.BURST, Mod.ICE, Mod.SPREAD]
	if gun == Gun.SHOT:
		pool.erase(Mod.SPREAD)
	for m in installed:
		pool.erase(m)
	offers.assign([pool[rng.randi_range(0, pool.size() - 1)],
		Mod.REPAIR if hp < max_hp - 17 else Mod.RAPID, Mod.FREIGHT])

func ship() -> Vector2:
	return Vector2(268.0 + 8.0 * sin(journey * 0.79), altitude + 6.0 * sin(journey * 1.8))

func release_controls():
	draw_time = 0
	stop_shooting()

func gong() -> Vector2:
	if hook.has("gong") and not hook.has("lure") and hook.windup>0 and can_dodge():
		return hook.gong
	return Vector2.ZERO

func knot() -> Vector2:
	if not hook.is_empty() and not hook.has("attack") and can_dodge() and coast and coast.job==Coast.Job.CORSAIR and hook.windup<=0.20 and hook.p.x>430:
		return hook.p.lerp(hook.boss.p,0.44)
	return Vector2.ZERO

func _alert(hazard: Dictionary, seconds: float):
	danger = hazard
	danger.evaded = false
	window = seconds
	remaining = seconds
	effect.emit("warning",hazard.p,0)

func can_dodge() -> bool:
	return phase == Phase.SAILING and not danger.is_empty() and not danger.evaded

func dodge() -> bool:
	if not can_dodge():
		return false
	danger.evaded = true
	if skipper==1: ice_wake=2.5
	dodge_y = HIGH if danger.p.y >= (HIGH+LOW)*0.5 else LOW
	effect.emit("dodge",ship(),0)
	return true

func _fly(dt: float):
	if shelter>0:
		shelter-=dt
		if shelter<=0: course=CRUISE
	var before := altitude
	var requested := course
	var glide := coast!=null and coast.job in [Coast.Job.FLATS,Coast.Job.EDGE] and danger.is_empty()
	if not danger.is_empty():
		remaining = maxf(0,remaining-dt)
		if danger.evaded:
			requested = dodge_y
	altitude = move_toward(altitude, requested, (850 if not danger.is_empty() else 209.0 if glide else HEIGHT_SPEED) * dt)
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
		if e.hp > 0 and e.p.x < x and e.kind not in Siege.OBJECTS and not Siege.protected(e) and not e.get("sealed",false):
			nearest = e
			x = e.p.x
	return nearest

func _support(dt: float):
	if wing < 0:
		return
	wing_timer = maxf(0,wing_timer - dt)
	if wing_timer > 0:
		return
	if wing == Coast.Ally.ENGINEER and hp < max_hp and repair_delay <= 0:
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

func muzzle() -> Vector2:
	return ship() + Vector2(113, 12)

# Taps fire immediately. After a drag, let the pointer settle on a new
# target once. Nothing scans for further targets under a stationary finger.
func steer(to: Vector2) -> void:
	if phase != Phase.SAILING:
		return
	# Select at input time, before the enemy has travelled during the delay.
	var tapped := not trigger
	trigger = true
	aim = to
	var previous := candidate
	candidate = {}
	var reach := 122.0 if coast and coast.job <= Coast.Job.PASS else 110.0
	if coast and Coast.salt(coast.job): reach=96.0
	var distance := clampf((to.x-505)*0.56,30,reach)
	for e in foes:
		if e.get("submerged",false): continue
		var offset: float = to.distance_to(e.p) - e.r * 0.32
		if e.hp > 0 and offset < distance:
			distance = offset
			candidate = e
	if not tapped and aimed() and is_same(candidate,lock) and to.distance_to(lock.p) <= lock.r:
		candidate = {}
		return
	lock = {}
	if tapped:
		_acquire()
		return
	# Following a moving target also counts as steady aim in its own frame.
	if not candidate.is_empty():
		var offset: Vector2 = to - candidate.p
		if is_same(previous,candidate) and offset.length() <= candidate.r and offset.distance_to(tracking_offset) < 11:
			return
		tracking_offset = offset
	settling = FOCUS_TIME

func _acquire():
	var to := aim
	settling = 0
	var bell := gong()
	if bell!=Vector2.ZERO and to.distance_to(bell)<82.0:
		# The sting continues travelling to the gong. It cannot hit the crew
		# after the sound cue, even if the player immediately changes target.
		hook.lure = bell
		hook.windup = minf(hook.windup,0.18)
		danger = {}
		candidate = {}
		effect.emit("signal_ray",bell,0)
		effect.emit("gong",bell,0)
		return
	var node := knot()
	if node!=Vector2.ZERO and to.distance_to(node)<77:
		var boss: Dictionary = hook.boss
		danger = {}
		hook = {}
		coast.log.returned += 1
		effect.emit("signal_ray",node,0)
		effect.emit("counter",boss.p,0)
		_hit(boss,135,true)
		return
	if not candidate.is_empty() and candidate.hp > 0:
		fresh_lock = candidate != lock
		lock = candidate
		if coast and coast.job==Coast.Job.DEPARTURE and not lock.get("chosen",false) and lock.p.x>575 and to.x>530:
			lock.chosen=true
			coast.log.aims += 1
			if coast.log.aims<=3:
				effect.emit("signal_ray",lock.p,0)
	candidate = {}
	if coast:
		for obj in coast.obstacles:
			if obj.kind==Coast.Event.STAFF and not obj.get("ready",false):
				continue
			if obj.kind == Coast.Event.MINE or obj.marked or obj.p.x < Coast.MARK_LIMIT:
				continue
			var offset := to.distance_to(obj.p)
			if offset <= Coast.MARK_RADIUS and (lock.is_empty() or offset <= to.distance_to(lock.p)):
				_mark(obj)
				break
	# A well-placed tap can intercept an orb even in front of a marked enemy.
	for orb in threats:
		if to.distance_to(orb.p) <= 52 and (lock.is_empty() or to.distance_to(orb.p) < to.distance_to(lock.p)):
			aim = orb.p + orb.v * (muzzle().distance_to(orb.p) / 1500.0)
			lock = {}
			break
	if aimed():
		reacquire = 0
	if volley <= 0.0 and gun != Gun.BOLT:
		_fire()

func _mark(obj: Dictionary):
	obj.marked = true
	effect.emit("signal_ray",obj.p,0)
	if obj.kind>=Coast.Event.ARCH:
		Salt.mark(self,obj)
		return
	if obj.kind>=Coast.Event.INGOT:
		Ravine.mark(self,obj)
		return
	if obj.get("bridge",false):
		coast.found+=1
		effect.emit("shatter",obj.p,0)
		return
	if obj.kind==Coast.Event.RELIC:
		coast.log.treasure=true
		effect.emit("treasure",obj.p,Style.ROUTES.find(coast.job))
		return
	if obj.kind==Coast.Event.LANTERN and coast.job==Coast.Job.LIGHT:
		var battery := _spawn(Foe.MORTAR,1155)
		battery.role = "battery"
		battery.lane = 730-obj.p.y
		battery.p.y = battery.lane
	if obj.kind>Coast.Event.MINE:
		Dispatch.mark(self,obj)
	elif obj.kind == Coast.Event.GATE:
		course = obj.p.y
	else:
		coast.found += 1
		charge = mini(SUN_MAX,charge+12)
		effect.emit("pickup",obj.p,0)

func aimed() -> bool:
	return not lock.is_empty() and lock.hp > 0

func stop_shooting() -> void:
	if gun==Gun.BOLT and not (coast and coast.job==Coast.Job.RANGE and foes.is_empty()):
		Armory.bolt(self)
	draw_time = 0
	candidate = {}
	settling = 0.0
	trigger = false
	lock = {}

func target() -> Vector2:
	if aimed():
		return lock.p
	return aim

func _fire() -> void:
	volley = reload
	var src := muzzle()
	var dest := target()
	if aimed():
		dest += lock.vel * (dest.distance_to(src) / (1620.0 if gun==Gun.BOLT else 1290.0))
	var dir := (dest - src).normalized()
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	# Blind fire can intercept magic, but lacks the punch of a tracked volley.
	var damage := power if aimed() else roundi(power * 0.5)
	var shot := {"p":src, "v":dir * 1290, "power":damage, "focused":aimed()}
	if aimed() and (lock.get("sealed",false) or lock.kind == Foe.MISSILE or lock.kind>=Foe.SCARAB):
		shot.key = lock
	Armory.fire(self,src,dir,shot)
	if precision>0: volley*=.84
	if gun==Gun.FALCON and perk==0 and fresh_lock and aimed():
		volley *= 0.84
	fresh_lock = false
	if Mod.SPREAD in installed:
		for angle in [-0.16, 0.16]:
			shots.append({"p":src, "v":dir.rotated(angle) * 1240, "power":ceili(damage * 0.5)})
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

func _spawn(type: int, x := 1355.0) -> Dictionary:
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
	elif coast and coast.job >= Coast.Job.SWARM and type == Foe.RAM:
		life += 14
	if rank:
		life=Economy.armor(type,life,rank)
	foes.append({"kind":type, "p":Vector2(x,y), "r":RADIUS[type], "lane":y,
		"vel":Vector2.ZERO, "hp":life, "max":life, "t":0.0, "phase":rng.randf_range(0, TAU),
		"cold":0.0, "hit":0.0, "cd":1.1, "casts":0, "hold":rng.randf_range(810,1020)})
	if coast and type == Foe.SORCERER:
		var caster: Dictionary = foes.back()
		# Teach interceptions before introducing the split shot near the fort.
		caster.hold = 1180 if coast.job == Coast.Job.DEPARTURE else 1090
		caster.cd = 0.32 if coast.job == Coast.Job.DEPARTURE else 0.65

	if type >= Foe.GUARD:
		Siege.setup(foes.back())
		if type>=Foe.SCARAB: Salt.prepare(foes.back())
		elif type>=Foe.STONE: Ravine.prepare(self,foes.back())
	return foes.back()

func _move_enemy(e: Dictionary, dt: float) -> void:
	var type: int = e.kind
	var boss := type in [Foe.ADMIRAL,Foe.CORSAIR]
	var prev: Vector2 = e.p
	e.hit = maxf(e.hit - dt, 0)
	e.cold = maxf(e.cold - dt, 0)
	var delta := dt * (0.50 if e.cold > 0 else 1.0)
	e.t += delta
	var speed: float = SPEED[type] * (1.0 + 0.09 * leg + (0.18 if storm else 0.0))
	if coast and coast.job >= Coast.Job.WATER:
		speed *= 1.12 if coast.job < Coast.Job.LIGHT else 1.22
	if type in [Foe.RAIDER,Foe.BEE,Foe.RAM,Foe.SORCERER]:
		speed*=1.+.009*rank
	if e.get("role","")=="target":
		e.p.x-=93.0*dt
		e.p.y=389+(e.p.x-381)*e.slope
		if e.get("rear",false):
			e.p.y += (150 if e.slope<0 else -150)*maxf(0,1.0-e.t/2.5)
		e.vel=(e.p-prev)/dt
		return
	if type>=Foe.SCARAB:
		Salt.move(self,e,dt,delta)
		return
	if type>=Foe.STONE:
		Ravine.move(self,e,dt,delta)
		return
	if e.get("role","") in ["front","back"]:
		var slope: float = -.231 if e.lane<365 else .231
		e.p.x-=(137. if e.p.x>701 else 215.)*delta
		e.p.y=muzzle().y+slope*(e.p.x-muzzle().x)
		e.vel=(e.p-prev)/dt
		return
	if type >= Foe.GUARD:
		Siege.move(self,e,dt,delta,SPEED[type]*(1.+.009*rank) if type in [Foe.GUARD,Foe.DART] else SPEED[type])
		return
	if e.get("role","") in ["engine","rear"]:
		# Two engines line up in the same lane before the final rush.
		if order>=0:
			# Pairs attack down different diagonals. Line up a bolt with
			# the leader before both engines turn into the ship.
			var slope: float = -0.216 if e.lane<365 else 0.216
			e.p.y = muzzle().y+slope*(e.p.x-muzzle().x)
		else:
			e.p.y = move_toward(prev.y,389.0,dt*144.0)
		e.p.x -= (126.0 if prev.x>728 else 286.0)*delta
		e.vel=(e.p-prev)/dt
		return
	if e.get("role","")=="scout" and e.casts==0 and e.p.x<762:
		e.casts=1
		for i in 2:
			_spawn(Foe.BEE,1144+i*90)
		effect.emit("warning",e.p,0)
	var waypoint: float = 1020 if boss else e.hold
	if (boss or (type == Foe.SORCERER and e.casts < 2)) and prev.x < waypoint:
		e.cd -= delta
		# Ice slows the captain's casting clock, but the hook has its own travel
		# time. It must not be rearmed twice within the same cast.
		if boss and hook.is_empty() and e.casts % 4 == 0 and e.cd < 1.05 and e.get("last_hook",-1) != e.casts:
			e.last_hook = e.casts
			hook = {"p":Vector2(prev.x-98,ship().y),"windup":1.05,"boss":e}
			_alert(hook,hook.windup + (hook.p.x - ship().x - 38)/790.0)
		if e.cd <= 0:
			var start: Vector2 = prev - Vector2(e.r * 0.72, 0)
			var dir := start.direction_to(ship())
			var angles := [-0.18, 0.0, 0.18] if boss else [0.0]
			if type == Foe.SORCERER and coast and coast.job >= Coast.Job.LIGHT and e.casts == 0:
				angles = [-0.085,0.085]
			if boss and e.casts % 4 == 0:
				angles = []
			elif type == Foe.CORSAIR and e.hp * 2 < e.max:
				angles = [-0.42,-0.21,0.0,0.21,0.42]
			var damage := BOSS_SHOT if boss else MAGE_SHOT
			if not boss and coast and coast.job <= Coast.Job.PASS:
				damage = TRAINING_SHOT
			# One burst can clip the hull more than once. Cap its total damage.
			var salvo := {"hit":false}
			for a in angles:
				threats.append({"p":start, "v":dir.rotated(a) * (287 if boss else 224),
					"damage":damage, "salvo":salvo})
			e.casts += 1
			e.cd = (1.9 if e.hp > e.max * 0.5 else 1.48) if boss else 3.2
			effect.emit("magic", start, 0)
	else:
		if type == Foe.BEE and prev.x < 784:
			speed *= 1.48
		if type == Foe.RAM and coast and coast.job >= Coast.Job.SWARM:
			speed *= 1.20
		e.p.x -= speed * delta
	var wave := sin(e.t * (1.27 if boss else 2.25) + e.phase)
	var anchor := clampf((prev.x - 345.0) / 540.0, 0, 1)
	# Attackers keep their side of the hull on the final approach instead of
	# all passing through the same point in front of the cannon.
	var heading := ship().y
	if not boss:
		if e.has("line"):
			heading = e.line
		else:
			heading += (1 if e.lane >= CRUISE else -1) * (e.r + 26)
			heading = clampf(heading,164,554)
			if prev.x < 618:
				e.line = heading
	if boss and hook.is_empty():
		_change_course(e)
	if boss and not hook.is_empty():
		heading = hook.p.y
		anchor = 0
	elif boss and e.get("turn",0.0) > 0:
		e.turn -= dt
		heading = e.flank
		anchor = 0
	e.p.y = move_toward(prev.y,lerpf(heading,e.lane + wave * (133 if boss else 32),anchor),dt*404)
	e.vel = (e.p - prev) / dt

# Two visible manoeuvres, at two-thirds and one-third of the boss hull.
# Finish a grapple first so the warning always remains on its original line.
func _change_course(e: Dictionary):
	var turns: int = e.get("turns",0)
	if turns >= 2 or e.hp*3 > e.max*(2-turns):
		return
	e.turns = turns + 1
	e.turn = 0.72
	e.flank = HIGH if e.p.y > CRUISE else LOW
	if is_same(lock,e) or is_same(candidate,e):
		candidate = {}
		settling = 0.0
		lock = {}
		reacquire = 2.0
	effect.emit("turn",e.p,0)

func _hit(e: Dictionary, damage: int, cannon: bool) -> void:
	if e.hp <= 0:
		return
	if e.get("submerged",false) or Siege.protected(e) or e.get("sealed",false) or (e.kind in Siege.OBJECTS and not cannon):
		return
	if e.kind == Foe.GUARD and e.armor > 0:
		e.armor = maxi(0,e.armor-damage)
		e.hit = 0.1
		effect.emit("shatter" if e.armor==0 else "hit",e.p,0)
		return
	e.hp -= damage
	e.hit = 0.105
	if cannon and Mod.ICE in installed:
		e.cold = 1.4
	if e.hp <= 0:
		if e.kind>=Foe.SCARAB and Salt.next_target(self,e): return
		if Ravine.next_lock(self,e): return
		if e.kind>=Foe.SCARAB and Salt.false_target(e): return
		if endless:
			score+=COINS[e.kind]*10
		else:
			gold += COINS[e.kind]
			if cannon and e.get("targeted",false): active_gold+=COINS[e.kind]
		if e.kind not in Siege.OBJECTS and e.kind not in Siege.PARTS and e.kind != Foe.MISSILE:
			defeated += 1
		if e.get("role","")=="target":
			coast.found += 1
			effect.emit("shatter",e.p,0)
		elif e.kind >= Foe.GUARD:
			Siege.broken(self,e)
		if coast:
			Dispatch.down(self,e)
			if e.kind>=Foe.SCARAB: Salt.down(self,e)
			elif e.kind>=Foe.STONE or coast.job==Coast.Job.NARROWS: Ravine.down(self,e)
		if cannon and e.kind!=Foe.DECOY and not Salt.false_target(e):
			charge = mini(SUN_MAX, charge + 6)
		if e.kind not in Siege.OBJECTS and COINS[e.kind] > 0:
			effect.emit("kill", e.p, COINS[e.kind]*(10 if endless else 1))
	else:
		effect.emit("hit", e.p, damage)
		if cannon:
			charge = mini(SUN_MAX, charge + 1)

func _impact(damage: int) -> void:
	if coast:
		coast.log.streak = 0
	if wing == Coast.Ally.SHIELD and wing_timer <= 0:
		wing_timer = 16
		effect.emit("shield",ship(),0)
		return
	var loss := mini(hp,damage)
	if loss_time < 0.65:
		lost_hp = 0
	lost_hp += loss
	loss_time = 1.0
	hp -= loss
	repair_delay = REPAIR_DELAY
	hull_time = 0.32
	effect.emit("hurt", ship(), loss)
	if hp == 0:
		release_controls()
		phase = Phase.WRECK

func _parried():
	if skipper==0: precision=1.6
	if coast:
		coast.log.streak += 1
		if coast.log.streak >= 3:
			coast.log.seals |= 1

func _strike(s: Dictionary) -> bool:
	for orb in threats:
		if s.p.distance_squared_to(orb.p) < 33 * 33:
			threats.erase(orb)
			if not s.has("ally"):
				if coast:
					coast.intercepted += 1
				_parried()
				var added := mini(INTERCEPT_CHARGE+(12 if gun==Gun.FALCON and perk else 0),SUN_MAX-charge)
				charge += added
				effect.emit("parry", s.p, added)
			else:
				effect.emit("hit", s.p, 0)
			return true
	for e in foes:
		if e.hp <= 0 or s.p.distance_to(e.p) > e.r + 10:
			continue
		if s.has("pierced") and s.pierced.has(e):
			continue
		# A lock is opened by the aimed cannonball fired at this exact target.
		# Stray shots pass through so a prisoner never blocks an interception.
		if e.get("role","")=="target":
			if not s.has("pierced"):
				continue
			# The training boards can be hit along the firing line without a lock.
			s.focused = true
		if e.kind>=Foe.SCARAB and (e.get("submerged",false) or Siege.protected(e) or (e.kind in Siege.OBJECTS and not is_same(s.get("key"),e))):
			continue
		if e.get("sealed",false):
			if not is_same(s.get("key"),e):
				continue
			e.sealed = false
			effect.emit("unlock",e.p,0)
		if e.kind in Siege.OBJECTS and not s.get("focused",false):
			continue
		if s.get("focused",false): e.targeted=true
		_hit(e, Armory.contact(self,s,e), not s.has("ally"))
		if e.kind==Foe.MISSILE and e.hp<=0 and is_same(s.get("key"),e):
			Siege.countershot(self,e.p)
			coast.log.counter += 1
			_parried()
		if not s.has("ally") and (Mod.BURST in installed or s.get("blast",false)):
			effect.emit("blast", e.p, 0)
			for other in foes:
				if other != e and other.p.distance_to(e.p) < 162.0:
					_hit(other, roundi(s.power * (0.68 if Mod.BURST in installed else .36)), false)
		if e.get("role","")=="back" and s.has("pierced") and not s.pierced.is_empty() and s.pierced[0].get("role","")=="front" and e.hp<=0:
			coast.log.doubles+=1
		if Armory.passed(self,s,e):
			continue
		return true
	return false

func _hook_step(dt: float):
	if hook.is_empty() or phase != Phase.SAILING:
		return
	var boss: Dictionary = hook.boss
	if boss.hp <= 0:
		danger = {}
		hook = {}
		return
	if hook.windup > 0:
		hook.windup -= dt
		return
	if hook.has("lure"):
		hook.p = hook.p.move_toward(hook.lure,dt*1020)
		if hook.p==hook.lure:
			boss.shields=0
			boss.cd=1.85
			gold+=8
			effect.emit("shatter",hook.p,0)
			effect.emit("exposed",boss.p,0)
			hook={}
		return
	var attack: String = hook.get("attack","Крюк")
	if attack == "Луч":
		hook.p.x = ship().x
		effect.emit("beam",hook.p,0)
	else:
		hook.p.x -= dt * (1150 if attack=="Жало" else 790)
	if hook.p.x < ship().x + 38:
		if not hook.get("evaded",false):
			if attack == "Жало":
				coast.stings += 1
			elif coast and attack == "Крюк":
				coast.hooked += 1
			_impact(23 if attack=="Крюк" else 27)
		danger = {}
		hook = {}

func _crossings(dt: float):
	coast.scroll(time,dt)
	var lead := ship()
	for i in range(coast.obstacles.size()-1,-1,-1):
		var obj := coast.obstacles[i]
		var p: Vector2 = obj.p
		match obj.kind:
			Coast.Event.ARCH,Coast.Event.VENT:
				if p.x>escort().x: continue
				Salt.passage(self,obj)
			Coast.Event.GATE:
				if p.x <= lead.x and not obj.leading:
					obj.leading = true
					obj.safe = obj.marked and absf(lead.y - p.y) <= Coast.GATE_ROOM
				if p.x > escort().x:
					continue
				course = CRUISE
				if obj.safe and absf(escort().y-p.y) <= Coast.GATE_ROOM:
					coast.passed += 1
					effect.emit("gate",lead,0)
				else:
					_impact(16)
			Coast.Event.MINE:
				var until := (p.x-lead.x-30) / Coast.FLIGHT_SPEED
				if not obj.has("evaded"):
					obj.p.y = lead.y
					if until <= (1.85 if coast.job < 2 else 1.35):
						_alert(obj,until)
				if until > 0:
					continue
				danger = {}
				if not obj.evaded:
					effect.emit("blast",obj.p,0)
					_impact(16)
			_:
				if not obj.marked:
					if p.x >= Coast.MARK_LIMIT:
						continue
					if obj.kind==Coast.Event.RESCUE:
						var boat := int(obj.p.y>365)
						coast.log.boats[boat]=maxi(0,coast.log.boats[boat]-1)
					if obj.kind>=Coast.Event.ARCH: Salt.miss(self,obj)
					elif not Ravine.miss(self,obj): Dispatch.miss(self,obj.kind)
					effect.emit("miss",p,0)
		coast.obstacles.remove_at(i)

func step(dt: float) -> void:
	if phase != Phase.SAILING:
		return
	time += dt
	journey += dt
	precision=maxf(0,precision-dt)
	ice_wake=maxf(0,ice_wake-dt)
	if coast and coast.job==Coast.Job.CLOCK:
		coast.log.sand = maxf(0,coast.log.sand-dt)
		if not coast.log.sand:
			release_controls()
			phase = Phase.MISSED
			return
	hull_time = maxf(0, hull_time - dt)
	loss_time = maxf(0,loss_time-dt)
	repair_delay = maxf(0,repair_delay-dt)
	reacquire = maxf(0,reacquire-dt)
	volley -= dt
	if trigger and gun==Gun.BOLT:
		var when := Armory.windup(self)
		if draw_time<when and draw_time+dt>=when:
			effect.emit("pickup",muzzle(),0)
		draw_time += dt
	_fly(dt)
	_hook_step(dt)
	if phase == Phase.WRECK:
		return
	if coast:
		_crossings(dt)
		if phase != Phase.SAILING:
			return
		_support(dt)
	while next < schedule.size() and time >= schedule[next].at:
		Siege.enter(self,schedule[next])
		next += 1
	var escort := -1
	# New weapon pods and rockets start on the next tick.
	for i in foes.size():
		var e := foes[i]
		if e.hp <= 0:
			continue
		_move_enemy(e, dt)
		if phase != Phase.SAILING:
			return
		if e.kind in [Foe.ADMIRAL,Foe.CORSAIR] and e.casts in [2,4,6,8] and e.get("last_escort",0) != e.casts:
			e.last_escort = e.casts
			escort = Foe.RAIDER if e.casts % 4 else Foe.BEE
	if escort >= 0:
		_spawn(escort, 935)
	if settling > 0:
		settling -= dt
		if settling <= 0.00001:
			_acquire()
	if volley <= 0 and trigger and aimed() and gun!=Gun.BOLT:
		_fire()
	for i in range(shots.size()-1, -1, -1):
		var s := shots[i]
		if s.has("bounce"):
			s.p=s.p.move_toward(s.bounce,s.v.length()*dt)
			if s.p==s.bounce:
				coast.found+=1
				effect.emit("shatter",s.p,0)
				shots.remove_at(i)
			continue
		if s.has("counter") and s.counter.hp > 0:
			s.v = s.p.direction_to(s.counter.p)*1020
		s.p += s.v * dt
		if s.has("cloud"):
			s.range += 1290*dt
		if not Rect2(-20,-20,1440,770).has_point(s.p) or _strike(s):
			if coast and coast.job==Coast.Job.RANGE and s.has("pierced") and s.pierced.is_empty():
				coast.log.missed += 1
			shots.remove_at(i)
	for i in range(foes.size()-1, -1, -1):
		var e := foes[i]
		if e.hp <= 0:
			foes.remove_at(i)
		elif e.p.x <= ship().x + 54 + e.r:
			foes.remove_at(i)
			e.hp = 0
			if e.get("role","")=="target":
				effect.emit("miss",e.p,0)
				release_controls()
				phase = Phase.MISSED
				return
			elif e.kind>=Foe.SCARAB:
				Salt.missed_enemy(self,e)
			elif e.kind>=Foe.STONE and Ravine.collision(self,e):
				pass
			elif e.get("role","")=="glass":
				coast.log.lamps=maxi(0,coast.log.lamps-1)
				_impact(18)
			elif e.kind in [Foe.CAGE,Foe.CRYSTAL]:
				effect.emit("miss",e.p,0)
			elif e.get("role","")=="pier":
				Dispatch.hurt_merchant(self)
			elif absf(e.p.y-ship().y) < 56+e.r:
				_impact(Economy.impact(IMPACT[e.kind],rank))
			else:
				effect.emit("dodge",e.p,0)
			if phase == Phase.WRECK:
				return
	for i in range(threats.size()-1, -1, -1):
		var orb := threats[i]
		orb.p += orb.v * dt
		if orb.p.x < ship().x + 98:
			if ice_wake>0 and not orb.get("trader",false):
				effect.emit("shatter",orb.p,0)
			elif orb.get("trader",false):
				Dispatch.hurt_merchant(self)
			elif absf(orb.p.y - ship().y) < 87:
				if not orb.salvo.hit:
					orb.salvo.hit = true
					_impact(Economy.impact(orb.damage,rank))
			threats.remove_at(i)
			if phase == Phase.WRECK:
				return
	if coast and coast.job==Coast.Job.RANGE and bolts>=9 and shots.is_empty() and coast.found<12:
		release_controls()
		phase = Phase.MISSED
		return
	if next == schedule.size() and foes.is_empty() and threats.is_empty():
		if not hook.is_empty():
			danger = {}
			hook = {}
		if not coast or (coast.settled() and (time>=duration or coast.job==Coast.Job.CORSAIR and leg==1)):
			_finish_leg()
