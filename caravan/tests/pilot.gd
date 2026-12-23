extends RefCounted
# Test-only pilot. Chooses responses and a target from visible events.
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")

static func marker(r: Run) -> Vector2:
	for obj in r.coast.obstacles:
		if obj.kind == Coast.Event.STAFF and not obj.get("ready",false): continue
		if obj.kind != Coast.Event.MINE and not obj.marked and Coast.MARK_LIMIT <= obj.p.x and obj.p.x < 1040:
			return obj.p
	return Vector2.ZERO

static func priority(r: Run) -> Vector2:
	var signal_at := marker(r)
	if signal_at != Vector2.ZERO:
		return signal_at
	if Coast.salt(r.coast.job):
		for e in r.foes:
			if e.kind>=Run.Foe.SCARAB and not e.get("submerged",false) and e.hp>0 and e.p.x<1170 and not Run.Siege.protected(e) and not Run.Salt.false_target(e):
				return e.p
	for e in r.foes:
		if e.kind==Run.Foe.MISSILE and e.p.x<1180 and r.coast.job==Coast.Job.RETURN:
			return e.p
	for e in r.foes:
		if e.hp>0 and e.p.x<1190 and (e.kind in [Run.Foe.RUNE,Run.Foe.ANCHOR,Run.Foe.MIRROR,Run.Foe.WALL] or e.get("role","")=="front"):
			return e.p
	return enemy(r)

static func enemy(r: Run) -> Vector2:
	var target := Vector2(1190,0)
	for e in r.foes:
		if e.kind>=Run.Foe.SCARAB and (e.get("submerged",false) or Run.Salt.false_target(e)): continue
		if e.p.x < target.x and e.hp > 0 and e.kind!=Run.Foe.DECOY and not Run.Siege.protected(e):
			target = e.p
	return target if target.y > 0 else Vector2.ZERO

static func burst(r: Run) -> bool:
	var bees := 0
	for e in r.foes:
		if e.kind == Run.Foe.BEE and e.p.x < 1300 and e.hp > 0:
			bees += 1
	if r.charge < 100 or r.coast.job==Coast.Job.RETURN:
		return false
	if r.coast.job == Coast.Job.SWARM and r.coast.swarm_best < 3:
		return bees >= 3
	return r.foes.size() >= 3 or not r.hook.is_empty() or r.next == r.schedule.size() or r.threats.size() >= 2

static func direct(r: Run, response_delay := 0.0):
	if r.gun==1 and r.trigger and r.draw_time>=Run.Armory.windup(r):
		r.stop_shooting()
	if r.can_dodge() and r.window-r.remaining >= response_delay:
		if r.gong()!=Vector2.ZERO:
			r.steer(r.gong())
			r.stop_shooting()
			return
		r.dodge()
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
	if r.coast.job==Coast.Job.RANGE:
		if not r.foes.is_empty() and r.foes.front().t<2.1: return
		if not r.shots.is_empty(): return
		if r.trigger:
			r.stop_shooting()
			return
	var target := priority(r)
	if target != Vector2.ZERO:
		r.steer(target)
	else:
		r.stop_shooting()
	if burst(r):
		r.sun()
