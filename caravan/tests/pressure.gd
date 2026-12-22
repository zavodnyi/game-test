extends SceneTree
# Compare repeated gestures with an aimed run. Launch with
# godot --headless --script tests/pressure.gd -- rank seeds [styles] [markers]
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Pilot = preload("res://tests/pilot.gd")
const STYLES := ["park","taps","shake","sweep","zigzag","orbit","slow_sweep","slow_orbit","aim","boss"]
var timeouts := 0
var support := true

func trial(job: int, wing: int, seed_id: int, rank: int, style: String, help_markers: bool):
	var r := Run.new([rank,rank,rank],seed_id,false,job,wing)
	var tally := {"damage":0,"hits":0,"blocked":0,"repaired":0,"boss":false,"parries":0}
	r.effect.connect(func(kind: String, _at: Vector2, value: int):
		match kind:
			"parry":
				if tally.boss: tally.parries += 1
			"hurt":
				tally.damage += value
				tally.hits += 1
			"shield": tally.blocked += 1
			"heal": tally.repaired += value
	)
	var last := Vector2.ZERO
	for tick in 60 * 180:
		if r.phase == Run.Phase.CAMP:
			r.choose(r.offers[0])
		if r.phase != Run.Phase.SAILING:
			break
		# Give even the blind gestures perfect timing on defense and flares.
		if support and tick%30==0:
			if r.can_dodge():
				r.dodge()
			if Pilot.burst(r):
				r.sun()
			if help_markers and Pilot.marker(r) != Vector2.ZERO:
				r.steer(Pilot.marker(r))
				r.stop_shooting()
		var p := Vector2.ZERO
		match style:
			"park":
				if not r.trigger: p = Vector2(740,377)
			"taps":
				if tick%17==0:
					r.stop_shooting()
					p = Vector2(620,377)
			"shake":
				p = Vector2(610+16*sin(tick*0.4),377)
			"sweep":
				p = Vector2(835,180+pingpong(tick*11,390))
			"zigzag":
				p = Vector2(475+pingpong(tick*17,625),377)
			"orbit":
				p = Vector2(820+230*cos(tick*0.10),375+172*sin(tick*0.10))
			"slow_sweep":
				p = Vector2(835,184+pingpong(tick*3.1,360))
			"slow_orbit":
				p = Vector2(800+195*cos(tick*0.018),375+166*sin(tick*0.018))
			"aim","boss":
				if not tally.boss and tick%30==0:
					p = Pilot.priority(r)
					if style=="boss":
						for e in r.foes:
							if e.kind==Run.Foe.CORSAIR and e.p.x < 1180:
								p = e.p
								tally.boss = true
					if p==Vector2.ZERO:
						r.stop_shooting()
		if p != Vector2.ZERO and (not r.trigger or last.distance_squared_to(p)>=64):
			r.steer(p)
			last = p
		r.step(1./60)
	if r.phase == Run.Phase.SAILING: timeouts += 1
	print("trial,%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [style,rank,int(help_markers),job+1,wing,seed_id,int(r.phase==Run.Phase.DELIVERED),int(r.stars()==7),r.hp,tally.damage,tally.hits,tally.blocked,tally.repaired,roundi(r.journey),tally.parries])

func _initialize():
	var args := OS.get_cmdline_user_args()
	var first := Coast.PER_REGION if args.has("scarlet") else 0
	var rank := int(args[0]) if args.size()>0 else 0
	var seeds := int(args[1]) if args.size()>1 else 4
	var styles := args[2].split(",") if args.size()>2 and args[2]!="all" else PackedStringArray(STYLES)
	var markers := args.has("markers")
	support = not args.has("raw")
	print("format,style,rank,markers,job,wing,seed,win,perfect,hp,damage,hits,blocked,repaired,duration,boss_parries")
	for style in styles:
		assert(style in STYLES)
		for j in range(first,Coast.COUNT):
			if style=="boss" and j!=Coast.Job.CORSAIR: continue
			for wing in Coast.CREW.size():
				for i in range(1,seeds+1):
					trial(j,wing,i,rank,style,markers)
	quit(1 if timeouts else 0)
