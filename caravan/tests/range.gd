extends SceneTree
# Passive, lane spam and manual pilots. Only public combat inputs are sent.
# -- [style] [seeds] [gun] [rank] [first internal ID] [last ID] [perk] [alternate]
const Run = preload("res://scripts/voyage.gd")
const C = Run.Coast
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
const F = Run.Foe

static func tap(r, to: Vector2):
	r.steer(to)
	r.stop_shooting()

static func fly(r: Run,style: String,frame: int,random: RandomNumberGenerator):
	var exact := style=="precise"
	var slow := style=="slow"
	var casual := style in ["mixed","slow"]
	if frame%15==0:
		if r.can_dodge():
			if r.gong()!=Vector2.ZERO and style in ["mixed","precise"]:
				if exact or random.randf()>=.20:
					var offset := Vector2.ZERO if exact else Vector2(random.randf_range(-85,85),random.randf_range(-85,85))
					tap(r,r.gong()+offset)
				return
			elif r.hook.is_empty() or r.hook.has("attack") or style in ["hold","spam"]:
				r.dodge()
			elif r.knot()!=Vector2.ZERO:
				tap(r,r.knot())
			elif r.remaining<0.24:
				r.dodge()
		if Pilot.burst(r) and r.coast.job!=C.Job.RETURN:
			r.sun()
	if style=="hold":
		if frame==0 or not r.trigger:
			r.steer(Vector2(830,370))
		return
	if style=="spam":
		if frame%30==0:
			r.stop_shooting()
			r.steer(Vector2(457,r.ship().y))
		return
	if r.coast.job==C.Job.RANGE:
		if not r.foes.is_empty() and r.foes.front().t<2.1: return
		if not r.shots.is_empty(): return
	if r.gun==1 and r.trigger and r.draw_time>=Run.Armory.windup(r):
		r.stop_shooting()
	if frame%(20 if exact else 60 if slow else 45 if casual else 33)!=0:
		return
	var to := Pilot.priority(r)
	var error := 0.0 if exact else 120.0 if slow else 105.0 if casual else 81.0
	if not exact and random.randf() < (0.25 if slow else 0.20 if casual else 0.12):
		r.stop_shooting()
		return
	if to==Vector2.ZERO:
		r.stop_shooting()
		return
	if r.gun==1 and r.trigger:
		return
	if Pilot.marker(r) != Vector2.ZERO:
		error *= 0.68
	elif r.coast.job==C.Job.DEPARTURE and r.coast.intercepted<2:
		if not r.threats.is_empty():
			to = r.threats[0].p
			error *= 0.32
			r.sun()
		elif exact:
			for e in r.foes:
				if e.kind==F.SORCERER and e.casts==0:
					r.stop_shooting()
					return
	r.steer(to+Vector2(random.randf_range(-error,error),random.randf_range(-error,error)))

static func trial(job:int,style:String,seed_id:int,gun:int,levels:Array,wing:int,perk:int,alternate:bool,skipper:=0) -> Run:
	var random := RandomNumberGenerator.new()
	random.seed = seed_id*9179+job
	var r := Run.new(levels,seed_id,false,job,wing,gun,perk,0,-1,-1,false,skipper)
	for frame in 60*420:
		if r.phase==Run.Phase.CAMP:
			var mod := r.offers[1] if r.hp*2 < r.max_hp and r.offers[1]==Run.Mod.REPAIR else r.offers[0]
			r.choose(mod,(job==C.Job.SILK) != alternate)
		if r.phase!=Run.Phase.SAILING:
			break
		fly(r,style,frame,random)
		r.step(1./60)
	return r

func _initialize():
	var args := OS.get_cmdline_user_args()
	var style := args[0]
	var gun := args[2].to_int()
	var rank := args[3].to_int()
	print("style,seed,job,gun,perk,wing,stars,hp,time,gold,seals,phase,goal,levels")
	for i in args[1].to_int():
		for j in range(int(args[4]),int(args[5])+1):
			if j in C.KITS and args.has("open_only"): continue
			var r := trial(j,style,i+1,gun,[rank,rank,rank],i%3,int(args[6]),args.has("alternate"))
			print("%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%s,%s"%[style,i+1,j,r.gun,r.perk,r.wing,r.stars(),r.hp,roundi(r.journey),r.gold,r.coast.log.seals,r.phase,r.coast.counter(),str(rank)])
	quit()
