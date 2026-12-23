extends SceneTree
# Counterbalance captain and weapon choice. Every pair gets the same six
# seeds, aim errors, escorts, rank V equipment and default fork.
const Gunnery = preload("res://tests/range.gd")
const C = Gunnery.C

func _initialize():
	var gun:=int(OS.get_cmdline_user_args()[0])
	var invalid:=0
	print("job,seed,wing,captain,gun,perk,stars,hp,seconds,gold")
	for job in range(C.Job.FLATS,C.Job.FACET):
		for n in 6:
			for pilot in 2:
				for perk in 2:
					var r:=Gunnery.trial(job,"mixed",n+1,gun,[5,5,5],n%3,perk,false,pilot)
					if r.phase in [Gunnery.Run.Phase.CAMP,Gunnery.Run.Phase.SAILING]:
						invalid+=1
					var pay:=Gunnery.Run.Economy.payment(r,0)
					print("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d"%[job,n+1,n%3,r.skipper,r.gun,r.perk,r.stars(),r.hp,roundi(r.journey),pay])
	quit(1 if invalid else 0)
