extends SceneTree
# Defending with the prompt and the flare must not substitute for choosing targets.
const Run = preload("res://scripts/voyage.gd")
const Pilot = preload("res://tests/pilot.gd")
const Coast = preload("res://scripts/coast.gd")
var failures := 0

func trial(job: int, parked: bool, wing: int, seed_id: int, rank: int) -> bool:
	var r := Run.new([rank,rank,rank],seed_id,false,job,wing)
	for tick in 60*420:
		if r.phase == Run.Phase.CAMP:
			r.choose(r.offers[0])
		if r.phase != Run.Phase.SAILING:
			return r.phase == Run.Phase.DELIVERED
		if tick%30==0:
			if parked and not r.trigger:
				r.steer(Vector2(740,377))
			if r.can_dodge():
				r.dodge()
			if Pilot.burst(r):
				r.sun()
		r.step(1./60)
	failures += 1
	return false

func _initialize():
	for rank in [0,7]:
		for j in Coast.COUNT:
			var wins := [0,0]
			for h in 2:
				for wing in Coast.CREW.size():
					for s in range(1,5):
						wins[h] += int(trial(j,bool(h),wing,s,rank))
			print("rank ",rank," job ",j+1," defense only, fixed aim wins ",wins)
			if wins.max()>0:
				failures += 1
	print(4*Coast.CREW.size()*Coast.COUNT*4," runs, ",failures," failures")
	quit(1 if failures else 0)
