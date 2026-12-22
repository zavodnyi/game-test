extends RefCounted
## Seven free standalone flights. Only the highlighted order pays gold.
## UTC days never depend on the player's time zone. Freeze at takeoff.
const C = preload("res://scripts/coast.gd")
const F = preload("res://scripts/siege.gd").Foe
const J = C.Job
const E = C.Event
const REWARD := 180
const DURATION := 90
const NAMES := ["Караван росы","Выкуп в ущелье","Огненная почта","Лобовая атака","Последняя минута","Звон глубин","Хрупкий груз"]
const JOBS := [J.WATER,J.BRIDGE,J.RETURN,J.RAMS,J.CLOCK,J.CRYSTAL,J.GLASS]
const GUNS := [0,1,0,1,2,0,2]
const WINGS := [1,0,1,2,0,1,2]
const BIOMES := [[C.Place.PORT,C.Place.WELLS],[C.Place.AQUEDUCT,C.Place.WALL],
	[C.Place.BEACON,C.Place.FORT],[C.Place.ROCKS,C.Place.MINE],
	[C.Place.SUN,C.Place.NIGHT],[C.Place.SHRINE,C.Place.CAVES],[C.Place.BAZAAR,C.Place.NIGHT]]
const GROUPS := [
	"1 21 3 11 13 3 2 4 21 1 11 33 12 3 4 13 1 23 3 11",
	"1 3 11 7 3 1 3 21 1 2 1 13 9 11 2 1 13 1 3 21",
	"1 13 1 3 21 1 11 3 2 1 13 3 1 9 1 2 3 11 3 1",
	"11 1 3 21 3 1 11 3 2 1 7 1 11 3 21 3 1 11 3 1",
	"33 1 23 1 11 3 13 4 1 23 3 1 7 13 2 11 3 23 1 33",
	"1 3 1 3 11 2 1 3 1 11 2 1 3 1 3 11 1 3 1 3",
	"1 13 3 11 2 3 1 21 3 1 33 11 9 1 3 21 1 13 3 11"]

static func today() -> int:
	return floori(Time.get_unix_time_from_system()/86400.0)

static func featured(day: int) -> int:
	return posmod(day+3,JOBS.size())

static func seed_for(index: int, day: int) -> int:
	return 55007 + index*571 + day*11

static func plan(r):
	var i: int = r.order
	var c = r.coast
	r.duration = DURATION
	c.plan = []
	var groups: PackedStringArray = GROUPS[i].split(" ")
	for n in groups.size():
		var at := 0.6+n*4.38
		for digit in groups[n]:
			r.schedule.append({"at":at,"type":digit.to_int()})
			at+=0.68
	match c.job:
		J.WATER:
			for n in 8:
				c.plan.append([3+n*11,E.FLASK,[237,480,338,465][n%4]])
		J.BRIDGE,J.CRYSTAL:
			for n in 6:
				r.schedule.append({"at":3+n*14,"type":F.CAGE if c.job==J.BRIDGE else F.CRYSTAL,"height":248 if n%2 else 480})
		J.RETURN:
			for n in 18:
				r.schedule.append({"at":3+n*4.77,"type":F.MISSILE,"role":"mailrocket","height":238 if n%2 else 493})
		J.RAMS:
			for n in 4:
				for side in 2:
					r.schedule.append({"at":6+22*n+side*0.4,"type":F.RAM,"role":"engine" if not side else "rear","height":245 if n%2 else 487})
		J.CLOCK:
			c.log.sand=51.0
			for n in 9:
				c.plan.append([2+n*9.5,E.VANE,245 if n%2 else 475])
		J.GLASS:
			for n in 10:
				r.schedule.append({"at":4+n*8.52,"type":F.RAM,"role":"glass","height":235 if n%2 else 475})
	# A second landscape and a counter-attack halfway through the run.
	# Avoid replacing any of the authored objectives with random spawns.
	for beat in 4:
		var at := 45.5+beat*10
		var wave: String = ["333","73","19","9","133","11","3"][i]
		for code in wave:
			r.schedule.append({"at":at,"type":int(code),"height":240 if beat%2 else 482})
			at+=0.43
	for at in [19,58]:
		c.plan.append([at,E.MINE,377])
	c.plan.sort_custom(func(a,b):return a[0]<b[0])
