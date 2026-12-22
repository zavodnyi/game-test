extends SceneTree

const Run = preload("res://scripts/voyage.gd")
var failures := 0

func check(test: bool, label: String) -> void:
	if not test:
		failures += 1
		printerr("FAILED ",label)

func simulate(identifier: int, reaction: int, greed: bool, storm := false, rank := 0, defend := false) -> Array:
	var run = Run.new([rank,rank,rank], identifier, storm)
	for n in 180 * 60:
		if run.phase == Run.Phase.CAMP:
			var option: int = run.offers[2 if greed else (1 if run.hp < 60 else 0)]
			run.choose(option)
			run.choose(option)
			run.stop_shooting()
		if run.phase != Run.Phase.SAILING:
			return [run.hp > 0, run.hp, run.gold, run.leg, n / 60.0]
		if reaction > 0 and n % reaction == 0:
			if defend and run.can_dodge():
				run.dodge()
			var nearest := 1280.0
			var to := Vector2.ZERO
			for e in run.foes:
				if e.p.x < nearest:
					nearest = e.p.x
					to = e.p
			if nearest < 1280:
				run.steer(to)
				if run.foes.size() >= 3 or (run.leg == 2 and run.next == run.schedule.size()):
					run.sun()
			else:
				run.stop_shooting()
		run.step(1.0/60)
	check(false, "level took over 180 s")
	return [false, 0, 0, 0, 180]

func _initialize():
	for reaction in [0, 18, 38, 60, 84]:
		for greed in [false, true]:
			var wins := 0
			var cash := 0
			var life := 0
			var secs := 0
			for i in range(1,13):
				var r = simulate(i, reaction, greed)
				wins += int(r[0])
				cash += int(r[2])
				life += int(r[1])
				secs += int(r[4])
			print("reac=",reaction,"/60s freight=",greed," victories=",wins,"/12 avg coins=",cash/12," HP=",life/12," s=",secs/12)
			if reaction == 0:
				check(wins == 0, "idle")
			if reaction == 18 and not greed:
				check(wins == 12, "first trip without upgrades")
	# The Admiral's hook now breaks a reckless two-cargo run. Check the same
	# waves with the full controls available to an attentive player.
	var defended := 0
	for i in range(1,13):
		defended += int(simulate(i,18,true,false,0,true)[0])
	print("two cargos, active defense ",defended,"/12")
	check(defended == 12,"two deliveries without upgrades using dodge")
	for rank in [0,2,5]:
		for greed in [false,true]:
			var wins := 0
			for i in range(1,13):
				var r = simulate(i,38,greed,true,rank)
				wins += int(r[0])
			print("storm rank=", rank,"/5 freight=",greed," victories=",wins,"/12")
			if rank == 5:
				check(wins>=10, "fully upgraded storm")
	quit(1 if failures else 0)
