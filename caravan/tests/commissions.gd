extends SceneTree
# Boundary checks complement the complete flight tests in chart.gd and range.gd.
const Run = preload("res://scripts/voyage.gd")
const Profile = preload("res://scripts/profile.gd")
const C = Run.Coast
const J = C.Job
const E = C.Event

var total := 0
var failures := 0

func expect(ok: bool, what: String):
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)

func drop(r: Run, kind: int, y := 260):
	r._mark({"kind":kind, "p":Vector2(650,y)})

func _initialize():
	var p := Profile.new("user://contract-%d.cfg" % Time.get_ticks_usec())
	for id in C.SIDE:
		expect(not p.available(id) and p.mark(id,7)==0, "locked side job %d" % id)
	for story in C.STORY:
		p.mark(story,7)
		for id in C.SIDE:
			if C.SIDE[id] == story:
				expect(p.available(id) and p.mark(id,1)==C.FIRST_CLEAR[id], "first reward %d" % id)
				expect(p.mark(id,7)==0 and p.stars[id]==7, "improve without second reward %d" % id)
	expect(p.total_stars()==171, "all stars")
	for id in C.KITS:
		var r := Run.new([5,5,5],7,false,id,C.Ally.ENGINEER,2,1,2)
		expect(r.gun==C.KITS[id] and r.perk==0 and r.wing==C.Ally.SHIELD, "fixed equipment %d" % id)
		expect(r.legs()==1 and r.max_hp==100 and r.solar_damage==34 and r.power==12, "equal terms %d" % id)

	var targets := Run.new([0,0,0],1,false,J.RANGE)
	expect(targets.schedule.filter(func(e): return e.get("role")=="target").size()==12, "six pairs of targets")
	var medic := Run.new([0,0,0],1,false,J.MEDIC)
	drop(medic,E.BOAT)
	expect(medic.coast.found==0, "cannot deliver from empty stock")
	for i in 4:
		drop(medic,E.AID)
		drop(medic,E.BOAT)
	expect(medic.coast.success() and not medic.coast.mastered(), "enough for four deliveries")
	drop(medic,E.AID)
	expect(medic.coast.mastered(), "medicine in reserve")
	var glass := C.new(J.GLASS,1)
	glass.log.lamps=1
	expect(glass.success() and not glass.mastered(), "last lamp")
	glass.log.lamps=0
	expect(not glass.success(), "all lamps lost")
	var clock := Run.new([0,0,0],1,false,J.CLOCK)
	clock.coast.log.sand=12.0
	drop(clock,E.VANE)
	expect(clock.coast.mastered(), "vane restores 8 seconds")
	clock.coast.log.sand=0.01
	clock.step(1./60)
	expect(clock.phase==Run.Phase.MISSED, "out of sand")
	var twins := Run.new([0,0,0],1,false,J.TWINS)
	drop(twins,E.FLAG)
	drop(twins,E.FLAG)
	expect(not twins.coast.success(), "same channel twice")
	drop(twins,E.FLAG,474)
	expect(twins.coast.mastered(), "both channels")
	var slalom := C.new(J.SLALOM,1)
	slalom.passed=13
	expect(not slalom.success(), "one gate short")
	slalom.passed=14
	expect(slalom.success() and not slalom.mastered(), "gate threshold")
	var counter := Run.new([0,0,0],1,false,J.RETURN)
	counter.coast.log.counter=12
	counter.charge=99
	counter._finish_leg()
	expect(counter.phase==Run.Phase.DELIVERED and not counter.coast.mastered(), "charge sampled at finish")
	print(total," checks, ",failures," failures")
	quit(1 if failures else 0)
