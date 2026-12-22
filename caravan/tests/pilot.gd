extends RefCounted
# Test-only pilot. Chooses an altitude and a target from visible events.
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")

static func course(r: Run) -> float:
	if not r.hook.is_empty():
		return 208.0 if r.hook.p.y > 368 else 527.0
	for obj in r.coast.obstacles:
		if obj.p.x > 1190: continue
		if obj.kind == Coast.Event.MINE:
			return 490.0 if obj.p.y <= 360 else 228.0
		return obj.p.y
	return r.requested

static func priority(r: Run) -> Vector2:
	var target := Vector2(1190,0)
	for e in r.foes:
		if e.p.x < target.x and e.hp > 0:
			target = e.p
	return target if target.y > 0 else Vector2.ZERO

static func burst(r: Run) -> bool:
	var bees := 0
	for e in r.foes:
		if e.kind == Run.Foe.BEE and e.p.x < 1300 and e.hp > 0:
			bees += 1
	if r.charge < 100:
		return false
	if r.coast.job == Coast.Job.SWARM and r.coast.swarm_best < 3:
		return bees >= 3
	return r.foes.size() >= 3 or not r.hook.is_empty() or r.next == r.schedule.size() or r.threats.size() >= 2

static func direct(r: Run):
	# Let the sorcerers in the tutorial show their attack before firing.
	if r.coast.job == Coast.Job.DEPARTURE and r.coast.intercepted < 2:
		var wait := false
		for e in r.foes:
			if e.kind == Run.Foe.SORCERER and e.casts == 0:
				wait = true
		if wait and r.threats.is_empty():
			r.release_controls()
			return
		if not r.threats.is_empty():
			r.steer(r.threats[0].p)
			r.sun()
			return
	r.lift(course(r))
	var target := priority(r)
	if target != Vector2.ZERO:
		r.steer(target)
	else:
		r.stop_shooting()
	if burst(r):
		r.sun()
