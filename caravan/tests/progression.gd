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
	print("profile,id,gun,attempt,seconds,stars,gold,bank,hull,gun_level,sun,resumed,first,video,spent,tier,active,seconds_leg,raw,stage,title,mode")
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
			if C.salt(j):
				gun=(n+j)%4
				p.skipper=n%2
			assert(p.has_arm(gun))
			for attempt in 6:
				var seed_id := n+attempt*149
				var r := Run.new(p.levels,seed_id,false,j,(n-1)%3,gun,0,p.skin,-1,-1,false,p.skipper)
				r.flag=p.outfit()[1]
				r.wake=p.outfit()[2]
				var resumed := not p.camp.is_empty()
				if resumed:
					Mooring.restore(r,p.camp,p.levels)
				var elapsed := r.journey
				var random := RandomNumberGenerator.new()
				random.seed = seed_id*9179+j
				for frame in 60*420:
					if r.phase==Run.Phase.CAMP:
						p.camp = Mooring.capture(r)
						p.camp.choice = r.offers[1] if r.hp*2 < r.max_hp and r.offers[1]==Run.Mod.REPAIR else r.offers[0]
						p.camp.fork = (j==C.Job.SILK or (j in C.FORKS and n%2==0))
						r.choose(p.camp.choice,p.camp.fork)
					if r.phase!=Run.Phase.SAILING: break
					Pilot.fly(r,"mixed",frame,random)
					r.step(1./60)
				var before := p.wallet
				var raw := r.gold
				var first := p.mark(j,r.stars()) if r.stars() else 0
				var gold := Profile.Economy.payment(r,first)
				if r.stars():
					p.camp={}
				elif attempt%2 and j not in C.KITS:
					p.camp={}
				r.gold=gold
				var video := Profile.Economy.video(r) if args.has("video") else 0
				p.complete(gold,bool(r.stars()))
				p.wallet+=video
				while not wishlist.is_empty() and p.equip(wishlist[0][0],wishlist[0][1],true):
					wishlist.pop_front()
				while wishlist.is_empty() and p.buy([1,0,2][buy%3]): buy+=1
				var mode := "trial" if j in C.KITS else "side" if j in C.SIDE else "story"
				print("%d,%d,%d,%d,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.3f,%d,%s,%s,%s"%[
					n,j,r.gun,attempt+1,r.journey-elapsed,r.stars(),gold,p.wallet,p.levels[0],p.levels[1],p.levels[2],
					int(resumed),first,video,before+gold+video-p.wallet,r.rank,r.active_gold,r.time,raw,C.number(j),C.LABELS[j],mode])
				if r.stars(): break
			if not p.stars[j]:
				failures+=1
				break
		if not wishlist.is_empty(): failures+=1
	print("Incomplete: ",failures)
	quit(1 if failures else 0)
