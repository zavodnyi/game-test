extends SceneTree
# Regression tests for the two new bosses, objective seals and campaign migration.
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Siege = Run.Siege
const Foe = Run.Foe
const Profile = preload("res://scripts/profile.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func voyage(job: int) -> Run:
	var r := Run.new([0,0,0],16,false,job,Coast.Ally.ENGINEER)
	r.schedule = [{"at":180.0,"type":Foe.BEE}]
	return r

func strike(r: Run,e: Dictionary):
	r._strike({"p":e.p,"key":e,"power":200,"focused":true})

func saves():
	var path := "user://scarlet-%d.cfg" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("ship","gold",638)
	cfg.set_value("ship","part0",3)
	for j in 6:
		cfg.set_value("coast","job%d"%j,7)
	check(cfg.save(path)==OK,"fixture")
	var p := Profile.new(path)
	check(p.total_stars()==18 and p.unlocked()==6 and p.levels[0]==3 and p.wallet==638,"upgrade from 0.2.2")
	check(p.mark(11,7)==0 and p.stars[11]==0,"no skipping")
	for j in Coast.STORY.slice(12):
		check(p.mark(j,1)==Coast.FIRST_CLEAR[j] and p.mark(j,7)==0,"pay once "+str(j))
	check(p.save() and Profile.new(path).total_stars()==90,"all stars persist")
	var game = preload("res://main.tscn").instantiate()
	game.captain = p
	p.music = false
	p.sound = false
	root.add_child(game)
	game._action("practice")
	check(not game.practice,"no shortcut outside test APK")
	game.demo = true
	game._action("practice")
	game._action("map_3")
	game._action("job10")
	game._action("escort")
	game._action("wing2")
	game._action("sail")
	check(game.practice and game.trip.max_hp==124 and game.trip.coast.job==10 and game.trip.wing==2,"practice loadout")
	game.trip.phase = Run.Phase.DELIVERED
	game.trip.gold = 1200
	game._finish()
	check(game.bonus==0 and p.wallet==638 and p.wing==Coast.Ally.SHIELD and p.runs==0,"practice cannot farm rewards")
	game._action("chart")
	check(game.selected==Coast.Job.SAPPERS and game.practice,"practice next")
	game._action("home")
	check(not game.practice and game.page==game.Page.HOME,"leave practice")
	game.queue_free()
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func routes():
	for job in Coast.OBJECTIVES:
		for risky in [true,false]:
			var r := Run.new([0,0,0],122,false,job)
			var total := 0
			for i in 2:
				for event in r.schedule:
					total += int(event.type==Siege.TIMED[job][0])
				if i==0:
					r._finish_leg()
					r.hp = 60
					r.choose(Run.Mod.FREIGHT,risky)
			check(total==Coast.OBJECTIVES[job][2],"guaranteed objectives "+str(job))
			if job in Coast.FORKS:
				check(r.coast.risky==risky and r.hp==(60 if risky else 80),"risk or repairs")
				check(r.coast.waves(1)!=Coast.SQUADS[job][1] if risky else r.coast.waves(1)==Coast.SQUADS[job][1],"alternative squads")
			r.coast.found = total
			r._finish_leg()
			check(r.stars()==7 and r.gold==200+(85 if r.coast.risky else 0),"freight and route award")
		var fail := voyage(job)
		fail.leg = 1
		fail.coast.found = Coast.OBJECTIVES[job][1]-1
		fail._finish_leg()
		check(fail.phase==Run.Phase.MISSED and fail.stars()==0,"no delivery without goal")
	var r := voyage(Coast.Job.ORE)
	r._finish_leg()
	r.choose(Run.Mod.FREIGHT,true)
	r._finish_leg()
	check(r.gold==40 and r.phase==Run.Phase.MISSED,"no freight or risk on failure")

func targets():
	var r := voyage(Coast.Job.BRIDGE)
	var cage := r._spawn(Foe.CAGE,890)
	r.charge = 100
	r.sun()
	r._strike({"p":cage.p,"power":200,"focused":true})
	check(cage.hp==cage.max and cage.sealed,"no flare or stray shot")
	strike(r,cage)
	check(r.coast.found==1 and cage.hp<=0,"freed")
	var shield := r._spawn(Foe.GUARD,910)
	r._hit(shield,25,true)
	check(shield.armor==0 and shield.hp==shield.max,"armor breaks before hull")
	r = voyage(Coast.Job.ORE)
	var boulder := r._spawn(Foe.ORE,845)
	var nearby := r._spawn(Foe.RAIDER,810)
	nearby.p.y = boulder.p.y
	strike(r,boulder)
	check(nearby.hp<=0 and r.coast.found==1,"ore shrapnel")
	for late in [true,false]:
		r = voyage(Coast.Job.CRYSTAL)
		Siege.enter(r,{"type":Foe.CRYSTAL,"height":230})
		strike(r,r.foes[0])
		r.journey += 4.1 if late else 3.9
		strike(r,r.foes[1])
		check(r.coast.found==int(not late),"pair deadline")
	r = voyage(Coast.Job.BATTERY)
	var turret := r._spawn(Foe.MORTAR,1020)
	Siege.launch(r,Vector2(807,365))
	strike(r,r.foes[1])
	check(r.shots.size()==1 and r.shots[0].has("counter"),"rocket redirected")
	for i in 32:
		r.step(1./60)
	check(turret.sealed and turret.hp==turret.max,"ricochet cannot break seal")
	strike(r,turret)
	check(r.coast.found==1,"mortar destroyed")
	var late := r._spawn(Foe.MORTAR,1030)
	late.t = Siege.MORTAR_TIME
	r.step(1./60)
	check(late.hp==0 and r.coast.found==1,"retreat not credited")

func bosses():
	for kind in [Foe.SCORPION,Foe.KEEP]:
		var keep: bool = kind==Foe.KEEP
		var r := voyage(Coast.Job.KEEP if keep else Coast.Job.STING)
		var boss := r._spawn(kind,1030)
		r.step(1./60)
		r._hit(boss,100,true)
		check(boss.hp==boss.max and Siege.protected(boss),"shield blocks hits")
		if keep:
			check(r.foes.size()==3,"two cannons")
			strike(r,r.foes[1])
			check(Siege.protected(boss) and boss.shields==1,"one pod left")
			strike(r,r.foes[2])
			r._hit(boss,380,true)
			check(not Siege.protected(boss) and boss.hp==boss.max-380,"weak point exposed")
			check(boss.open==Siege.BOILER_TIME and r.coast.openings==1,"boiler first cycle")
			boss.open = 0.01
			r.step(1./60)
			check(boss.shields==2 and r.foes.size()==3,"defenses return")
		else:
			check(r.foes.size()==1 and r.gong()==Vector2.ZERO,"no turrets or early gong")
			for cycle in 2:
				boss.cd=0
				r.step(1./60)
				var lure := r.gong()
				check(lure.x>0 and (lure.y<365)==(cycle==0),"gong alternates")
				r.steer(lure)
				r.stop_shooting()
				check(not r.can_dodge() and Siege.protected(boss),"wait for impact")
				for k in 45: r.step(1./60)
				check(not Siege.protected(boss) and r.hp==100 and r.coast.stings==0,"sting redirected into rock")
				if cycle==0:
					r._hit(boss,ceili(boss.max*.5),true)
					r.step(1./60)
					check(Siege.protected(boss),"armour returns at half health")
		for avoid in [true,false]:
			boss.casts = 0
			boss.cd = 0.01
			r._move_enemy(boss,1./60)
			check(r.can_dodge(),"windup")
			if avoid:
				check(r.dodge(),"dodge accepted")
			for i in 138:
				r._hook_step(1./60)
			check(r.hp==(100 if avoid else 73) and r.danger.is_empty(),"exactly one strike or dodge")
		boss.escape = 0.01
		r.step(1./60)
		check(r.phase==Run.Phase.MISSED and r.coast.escaped and r.stars()==0,"boss escapes")

func _initialize():
	await process_frame
	saves()
	routes()
	targets()
	bosses()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
