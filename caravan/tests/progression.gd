extends SceneTree
# Full profiles. No ads or shortcuts. Always buy gun, hull and gem in rotation.
const Pilot = preload("res://tests/range.gd")
const C = Pilot.C
const Profile = Pilot.Profile
const Run = Pilot.Run
const Mooring = preload("res://scripts/mooring.gd")

func _initialize():
	var args := OS.get_cmdline_user_args()
	var start := int(args[0]) if args.size() else 1
	var count := int(args[1]) if args.size()>1 else 6
	var failures := 0
	print("profile,id,gun,attempt,seconds,stars,gold,bank,hull,gun_level,sun,resumed")
	for n in range(start,start+count):
		var p := Profile.new("user://career%d_%d.cfg"%[Time.get_ticks_usec(),n])
		var buy := 0
		# Optional stress test. Buy the complete cherry blossom set before
		# any combat upgrades, using just the regular campaign purse.
		var wishlist := [[0,6],[1,8],[2,3]] if args.has("sakura") else []
		for j in C.STORY + C.SIDE.keys():
			if not p.available(j):
				failures+=1
				break
			var gun := 0
			if j in [C.Job.RAMS,C.Job.LIGHT,C.Job.KEEP,C.Job.BATTERY,C.Job.STING,C.Job.GLASS]:
				gun=1
			elif j in [C.Job.SILK,C.Job.TWINS,C.Job.LOOP,C.Job.MEDIC]:
				gun=2
			assert(p.has_arm(gun))
			for attempt in 5:
				var seed_id := n+attempt*149
				var r := Run.new(p.levels,seed_id,false,j,(n-1)%3,gun,0,p.skin)
				r.flag=p.outfit()[1]
				r.wake=p.outfit()[2]
				var resumed := not p.camp.is_empty()
				if resumed:
					Mooring.restore(r,p.camp)
				var elapsed := r.journey
				var random := RandomNumberGenerator.new()
				random.seed = seed_id*9179+j
				for frame in 60*360:
					if r.phase==Run.Phase.CAMP:
						p.camp = Mooring.capture(r)
						p.camp.choice = r.offers[1] if r.hp*2 < r.max_hp and r.offers[1]==Run.Mod.REPAIR else r.offers[0]
						p.camp.fork = (j==C.Job.SILK or (j in C.FORKS and n%2==0))
						r.choose(p.camp.choice,p.camp.fork)
					if r.phase!=Run.Phase.SAILING: break
					Pilot.fly(r,"mixed",frame,random)
					r.step(1./60)
				var gold := 0
				if r.stars():
					gold=r.gold+p.mark(j,r.stars())
					p.camp={}
				elif p.camp.is_empty():
					gold=r.gold
				elif attempt%2:
					p.camp={}
				p.complete(gold,bool(r.stars()))
				while not wishlist.is_empty() and p.equip(wishlist[0][0],wishlist[0][1],true):
					wishlist.pop_front()
				while wishlist.is_empty() and p.buy([1,0,2][buy%3]): buy+=1
				print("%d,%d,%d,%d,%.3f,%d,%d,%d,%d,%d,%d,%d"%[n,j,r.gun,attempt+1,r.journey-elapsed,r.stars(),gold,p.wallet,p.levels[0],p.levels[1],p.levels[2],int(resumed)])
				if r.stars(): break
			if not p.stars[j]:
				failures+=1
				break
		if not wishlist.is_empty(): failures+=1
	print("Incomplete: ",failures)
	quit(1 if failures else 0)
