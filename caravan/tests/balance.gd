extends SceneTree
# Play the actual fixed-step campaign. The aim RNG is separate from enemy RNG.
# godot --headless --script tests/balance.gd -- [rank] [seeds] [comma-separated styles] [cargo] [scarlet|forks] [assault]
const Profile = preload("res://scripts/profile.gd")
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Pilot = preload("res://tests/pilot.gd")
const STYLES := ["dodge","signals","park","line","slow","mixed","regular","precise","no_dodge"]

# Ticks between decisions, probability of skipping one and aim error on each axis.
const PROFILES := {"slow":[54,0.25,130.0],"mixed":[45,0.20,105.0],"regular":[33,0.125,85.0]}
var timeouts := 0
var assault := false

func simulate(job: int, wing: int, seed_id: int, levels: Array, style: String, freight: bool) -> Run:
	var r := Run.new(levels,seed_id,false,job,wing)
	var finger := RandomNumberGenerator.new()
	finger.seed = 7919 * seed_id + job
	var profile: Array = PROFILES.get(style,PROFILES.regular)
	var interval: int = profile[0]
	var skip: float = profile[1]
	var error: float = profile[2]
	for tick in 60 * 360:
		if r.phase == Run.Phase.CAMP:
			r.choose(r.offers[2 if freight else 0],assault)
		if r.phase != Run.Phase.SAILING:
			break
		# Same dodge timing and flare decisions in every aiming comparison.
		if tick % 30 == 0:
			if r.can_dodge() and style != "no_dodge":
				if r.gong()!=Vector2.ZERO and style in ["signals","slow","mixed","regular","precise"]:
					r.steer(r.gong())
					r.stop_shooting()
				else:
					r.dodge()
			if Pilot.burst(r):
				r.sun()
		match style:
			"signals":
				if tick % 30 == 0 and Pilot.marker(r) != Vector2.ZERO:
					r.steer(Pilot.marker(r))
					r.stop_shooting()
			"park":
				if not r.trigger:
					r.steer(Vector2(740,377))
			"line":
				if tick % 30 == 0:
					r.stop_shooting()
					r.steer(Vector2(426,r.muzzle().y))
			"slow","mixed","regular","no_dodge":
				if tick % interval == 0:
					var missed := finger.randf() < skip
					var drift := Vector2(finger.randf_range(-error,error),finger.randf_range(-error,error))
					var target := Pilot.priority(r)
					if target == Vector2.ZERO or missed:
						r.stop_shooting()
					else:
						r.steer(target + drift)
			"precise":
				if tick % 20 == 0:
					var target := Pilot.priority(r)
					if target == Vector2.ZERO:
						r.stop_shooting()
					else:
						r.steer(target)
		r.step(1.0/60)
	if r.phase == Run.Phase.SAILING:
		timeouts += 1
	return r

func trial(job: int, wing: int, seed_id: int, rank: int, style: String, freight: bool):
	var r := simulate(job,wing,seed_id,[rank,rank,rank],style,freight)
	print("trial,%d,%d,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [
		rank, int(freight), style, job+1, wing, seed_id, int(r.phase==Run.Phase.DELIVERED),
		int(r.stars()==7), roundi(r.hp*100.0/r.max_hp), r.gold, r.defeated, roundi(r.journey), int(r.phase==Run.Phase.SAILING)])

# Simulate a clean profile buying the cannon, hull and gem in rotation.
# Start each job on the same seed. A retry gets a fresh set of waves.
func career(wing: int, seed_id: int, video: bool):
	var profile := Profile.new("user://balance-%d.cfg" % Time.get_ticks_usec())
	var upgrades := 0
	for job in Coast.STORY:
		for attempt in 4:
			var r := simulate(job,wing,seed_id+8*attempt,profile.levels,"mixed",false)
			var win := r.phase==Run.Phase.DELIVERED
			var gold := r.gold + (profile.mark(job,r.stars()) if win else 0)
			profile.complete(gold,win)
			if video:
				profile.wallet += gold/2
			print("career,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [int(video),wing,seed_id,
				job+1,attempt+1,int(win),profile.levels[0],profile.levels[1],profile.levels[2],gold,profile.wallet,roundi(r.journey)])
			while profile.buy([1,0,2][upgrades%3]):
				upgrades += 1
			if win:
				break
			if attempt == 3:
				return

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.has("career"):
		print("format,bonus,wing,seed,mission,attempt,win,hull,gun,gem,gold,wallet_before_shop,seconds")
		for video in [false,true]:
			for wing in Coast.CREW.size():
				for i in range(1,9):
					career(wing,i,video)
		quit(1 if timeouts else 0)
		return
	var rank := int(args[0]) if args.size() > 0 else 0
	var seeds := int(args[1]) if args.size() > 1 else 4
	var styles := PackedStringArray(STYLES)
	if args.size() > 2:
		styles = args[2].split(",")
	var freight := args.has("cargo")
	assault = args.has("assault")
	print("format,rank,cargo,style,mission,wing,seed,win,perfect,hp_pct,gold,kills,seconds,timeout")
	for style in styles:
		assert(style in STYLES)
		for job in Coast.STORY:
			if args.has("scarlet") and not Coast.cliffs(job): continue
			if args.has("forks") and job not in Coast.FORKS:
				continue
			for wing in Coast.CREW.size():
				for i in range(1,seeds+1):
					trial(job,wing,i,rank,style,freight)
	quit(1 if timeouts else 0)
