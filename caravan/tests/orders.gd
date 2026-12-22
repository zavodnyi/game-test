extends SceneTree
# Seven orders x N dates x four input styles with fixed gear and no upgrades.
const Gunnery = preload("res://tests/range.gd")
const Run = Gunnery.Run
const Orders = Run.Orders

func _initialize():
	var errors := 0
	var args := OS.get_cmdline_user_args()
	var trials := int(args[0]) if args.size() else 12
	print("style,date,contract,gun,stars,hp,time,goal")
	for mode in ["precise","mixed","hold","spam"]:
		for n in trials:
			var day := 20901+n
			for i in Orders.JOBS.size():
				var r := Run.new([5,5,5],33,false,-1,0,2,1,7,i,day)
				var aim_rng := RandomNumberGenerator.new()
				aim_rng.seed=day*11+i
				for frame in 60*108:
					if r.phase!=Run.Phase.SAILING: break
					Gunnery.fly(r,mode,frame,aim_rng)
					r.step(1./60)
				var stars := r.stars()
				if r.phase in [Run.Phase.SAILING,Run.Phase.CAMP] or (mode=="precise" and not stars) or (mode in ["hold","spam"] and stars):
					errors+=1
				print("%s,%d,%d,%d,%d,%d,%d,%s"%[mode,day,i,r.gun,stars,r.hp,roundi(r.journey),r.coast.counter()])
	print("Failures: ",errors)
	quit(1 if errors else 0)
