extends SceneTree
# Compare a fixed thumb on the helm and steering with the same automatic cannon.
const Run = preload("res://scripts/voyage.gd")
const Pilot = preload("res://tests/pilot.gd")
const Coast = preload("res://scripts/coast.gd")
var failures := 0

func trial(job: int, moving: bool, wing: int, seed_id: int) -> int:
	var r := Run.new([0,0,0],seed_id,false,job,wing)
	for tick in 12000:
		if r.phase == Run.Phase.CAMP:
			r.choose(r.offers[0])
		if r.phase != Run.Phase.SAILING:
			return r.stars()
		if tick%30==0:
			r.lift(Pilot.course(r) if moving else 377.0)
			if moving and Pilot.burst(r):
				r.sun()
		r.step(1./60)
	failures += 1
	return -1

func _initialize():
	for j in Coast.COUNT:
		var wins := [0,0]
		var perfect := [0,0]
		for h in 2:
			for wing in Coast.CREW.size():
				for s in range(1,5):
					var mask := trial(j,bool(h),wing,s)
					wins[h] += int(mask > 0)
					perfect[h] += int(mask == 7)
		print("job ",j+1," fixed,helm wins ",wins," mastery ",perfect)
		if wins[1]==0 or (j in [Coast.Job.PASS,Coast.Job.WATER,Coast.Job.LIGHT] and wins[0]>0):
			failures += 1
	print(2*Coast.CREW.size()*Coast.COUNT*4," runs, ",failures," failures")
	quit(1 if failures else 0)
