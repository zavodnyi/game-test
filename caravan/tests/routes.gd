extends SceneTree
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Pilot = preload("res://tests/pilot.gd")
var failures := 0
var count := 0

func trial(job: int, support: int, seed_value: int, reaction: int, objectives: bool, cargo: bool, risky := false) -> Array:
	var r := Run.new([0,0,0],seed_value,false,job,support)
	for frame in 60*420:
		if r.phase == Run.Phase.CAMP:
			r.choose(r.offers[2 if cargo else 0],risky)
		if r.phase != Run.Phase.SAILING:
			return [r.phase==Run.Phase.DELIVERED, r.hp, r.stars(), r.gold, frame/60, r.coast.counter()]
		if frame % reaction == 0:
			if objectives:
				Pilot.direct(r)
			else:
				r.steer(Pilot.enemy(r))
				if r.can_dodge():
					r.dodge()
				if Pilot.burst(r):
					r.sun()
		r.step(1.0/60)
	failures += 1
	printerr("TIMEOUT ",job," / ",support," seed ",seed_value)
	return [false,0,0,0,200,"timeout"]

func _initialize():
	for job in Coast.STORY:
		var enemy_only := 0
		var perfect := 0
		var wins := 0
		var seconds := 0
		var income := 0
		var best: Array = []
		for wing in 3:
			var wing_best := 0
			for i in range(1,9):
				var r = trial(job,wing,i,18+i*2,true,i%2==0,job==Coast.Job.SILK)
				count += 1
				wins += int(r[0])
				perfect += int(r[2] == 7)
				wing_best += int(r[2] == 7)
				income += r[3]
				seconds += r[4]
			best.append(wing_best)
		for i in range(1,5):
			var fixed := trial(job,Coast.Ally.SHIELD,i,22,false,false)
			enemy_only += int(fixed[0])
			count += 1
		print("mission ",job+1," wins ",wins,"/24 perfect ",perfect," by wing ",best,
			" enemies only ",enemy_only,"/4 seconds ",seconds/24," gold ",income/24)
		if best.min() == 0 or wins < 16 or (job in [1,2,4] and enemy_only):
			failures += 1
		if job in Coast.FORKS:
			var hard_wins := 0
			var hard_perfect := 0
			for wing in Coast.CREW.size():
				var wing_best := 0
				for i in range(1,9):
					var r := trial(job,wing,i,18+i*2,true,i%2==0,job!=Coast.Job.SILK)
					hard_wins += int(r[0])
					wing_best += int(r[2]==7)
					count += 1
				hard_perfect += wing_best
				if wing_best==0 and job!=Coast.Job.SILK:
					failures += 1
			print("risky ",job+1," wins ",hard_wins,"/24 perfect ",hard_perfect)
	print(count," runs, ",failures," failures")
	quit(1 if failures else 0)
