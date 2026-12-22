extends SceneTree
# Regression tests for simultaneous actions, steering, camp and 0.1 saves.
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Profile = preload("res://scripts/profile.gd")
var failures := 0
var checks := 0
var game
var slot := "user://dodge-%d.cfg" % Time.get_ticks_usec()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func touch(id: int, p: Vector2, down: bool, cancelled := false):
	var e := InputEventScreenTouch.new()
	e.position = p + game.position
	e.index = id
	e.pressed = down
	e.canceled = cancelled
	game._input(e)

func drag(id: int, p: Vector2):
	var e := InputEventScreenDrag.new()
	e.position = p + game.position
	e.index = id
	game._input(e)

func migrate() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("ship","wins",1)
	cfg.set_value("ship","gold",737)
	cfg.set_value("ship","part1",2)
	cfg.set_value("audio","sound",false)
	check(cfg.save(slot) == OK,"create 0.1 profile")
	var profile := Profile.new(slot)
	check(profile.wallet == 737 and profile.wins == 1 and profile.levels == [0,2,0],"0.1 ship")
	check(not profile.sound and profile.total_stars()==0 and profile.unlocked()==0,"0.1 preferences")
	check(profile.mark(3,7)==0 and profile.total_stars()==0,"no future rewards")
	check(profile.mark(0,0)==0 and profile.unlocked()==0,"loss cannot unlock")
	check(profile.mark(0,3)==Coast.FIRST_CLEAR[0] and profile.unlocked()==1,"first completion")
	check(profile.mark(0,5)==0 and profile.stars[0]==7,"merge bonus stars")
	profile.wing = Coast.Ally.ENGINEER
	check(profile.save(),"write save")
	var reload := Profile.new(slot)
	check(reload.stars[0]==7 and reload.wing == Coast.Ally.ENGINEER and reload.wallet==737,"read save")
	return true

func controls() -> bool:
	game._begin(16,0)
	var r: Run = game.trip
	var button: Vector2 = game.DODGE_ZONE.get_center()
	touch(2,button,true)
	check(not r.trigger and not r.dodge(),"a held thumb cannot prepare a dodge")
	r._spawn(Run.Foe.RAM,910)
	var enemy: Dictionary = r.foes.front()
	# Isolate touch timing from the randomly selected arrival lane.
	enemy.lane = Run.CRUISE
	enemy.p = Vector2(843,Run.CRUISE)
	touch(1,enemy.p,true)
	check(game.pointer == 1 and r.trigger and r.aimed() and r.shots.size()==1,"touch starts focused fire")
	var previous_aim := r.aim
	drag(1,enemy.p + Vector2(3,3))
	check(r.aim == previous_aim and r.aimed(),"filter stationary touch jitter")
	var mine := {"kind":Coast.Event.MINE,"p":Vector2(607,377)}
	r.coast.obstacles.append(mine)
	game._process(1.0/60)
	check(r.can_dodge() and r.remaining>1.3 and not mine.evaded,"mine warns before impact")
	touch(2,button,false)
	check(not mine.evaded,"no buffered dodge on release")
	touch(2,button,true)
	check(not r.can_dodge() and mine.evaded and not r.dodge(),"one response on press")
	check(game.pointer==1 and r.aimed(),"keep aim while dodging")
	for i in 20:
		game._process(1.0/60)
	check(r.altitude < 250 and r.tow_y > r.altitude and r.shots.size() == 1 and enemy.hp == 60,"manoeuvre and continuous fire")
	touch(2,button,false)
	drag(1,Vector2(330,310))
	check(r.aim==Vector2(330,310) and not r.aimed(),"drag releases target")
	r.charge = 100
	game.zone("sun",Rect2(1100,518,140,140))
	touch(2,game.SUN_BUTTON,true)
	touch(2,game.SUN_BUTTON,false)
	check(r.charge == 0 and r.trigger and game.pointer==1,"flare with second finger")
	touch(1,Vector2.ZERO,false,true)
	check(not r.trigger and game.pointer == -1,"cancel shot")
	for i in 110:
		game._process(1.0/60)
	check(r.hp==r.max_hp and r.danger.is_empty() and r.altitude==Run.CRUISE,"return after mine")
	r.volley=0
	r.shots.clear()
	touch(0,Vector2(186,360),true)
	game._process(1.0/60)
	check(r.shots.is_empty() and not r.trigger,"no automatic main cannon")
	touch(0,Vector2.ZERO,false)
	touch(1,Vector2(810,370),true)
	var danger := {"p":r.ship()}
	r._alert(danger,1.5)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var remaining := r.remaining
	game._process(.1)
	check(game.page == game.Page.PAUSE and game.pointer == -1 and not r.trigger,"release on interruption")
	check(r.remaining==remaining and not danger.evaded,"response window frozen on pause")
	game._action("resume")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	game._input(key)
	check(danger.evaded,"keyboard dodge")
	r.phase = Run.Phase.DELIVERED
	r.coast.intercepted = 2
	r.gold = 12
	var cash: int = game.captain.wallet
	game._finish()
	game._finish()
	check(game.captain.wallet==cash+12+Coast.FIRST_CLEAR[0],"pay first clear once")
	var persisted := Profile.new(game.captain.path)
	check(persisted.total_stars()==3 and persisted.wallet==game.captain.wallet,"persist clear")
	game._begin(16,0)
	game.trip.phase = Run.Phase.DELIVERED
	game.trip.gold = 12
	game._finish()
	check(game.captain.wallet==persisted.wallet+12 and not game.first_award,"replay credit")
	return true

func obstacles() -> bool:
	var r := Run.new([0,0,0],4,false,1,Coast.Ally.GUNNER)
	var gate := {"kind":Coast.Event.GATE,"p":Vector2(870,235),"marked":false,"leading":false,"safe":true}
	r.coast.obstacles.append(gate)
	r.steer(gate.p)
	r.stop_shooting()
	check(gate.marked and r.course==235,"signal changes course")
	for i in 220:
		r._fly(1./60)
		r._crossings(1./60)
	check(r.coast.passed==1 and r.course==Run.CRUISE,"both ships passed one marked gate")
	r.coast.obstacles.append({"kind":Coast.Event.GATE,"p":Vector2(265,377),"marked":false,"leading":false,"safe":true})
	r._crossings(.016)
	check(r.coast.passed==1 and r.coast.obstacles[0].leading,"wait for escort")
	r._crossings(.78)
	check(r.hp==84 and r.coast.passed==1,"unmarked gate fails even at correct height")
	r.coast.passed = 4
	r.leg = 1
	r._finish_leg()
	check(r.phase==Run.Phase.MISSED and not r.stars(),"failed quota")
	r = Run.new([0,0,0],1,false,2,Coast.Ally.SHIELD)
	var flask := {"kind":Coast.Event.FLASK,"p":Vector2(630,210),"marked":false}
	r.coast.obstacles.append(flask)
	r.steer(flask.p)
	r.steer(flask.p)
	r._crossings(.016)
	r._crossings(.016)
	check(r.coast.found==1 and r.charge==47,"unique capture")
	r._impact(16)
	check(r.hp==100 and r.wing_timer==16,"block")
	r._impact(16)
	check(r.hp==84,"shield cooldown")
	r.charge = 100
	r.sun()
	check(not r.wing_timer,"restore shield")
	r = Run.new([0,0,0],1,false,2,Coast.Ally.ENGINEER)
	r._impact(20)
	for i in 90:
		r.step(1./60)
	check(r.hp==80 and r.repair_delay>0,"engineer waits after damage")
	for i in 36:
		r.step(1./60)
	check(r.hp==86 and r.wing_timer>9,"repair once")
	r.charge = 100
	r.sun()
	check(r.hp==94,"repair flare")
	r = Run.new([0,0,0],1,false,5,Coast.Ally.GUNNER)
	r._spawn(Run.Foe.CORSAIR,910)
	r.charge = 100
	r.sun()
	check(r.foes[0].hp==Run.HP[Run.Foe.CORSAIR]-46,"gunner flare")
	r.hook={"boss":r.foes.front(),"windup":0.0,"p":r.ship()}
	r._hook_step(.016)
	check(r.hp==77 and r.coast.hooked==1 and r.hook.is_empty(),"grapple damages once")
	r.hook={"boss":r.foes.front(),"windup":0.0,"p":r.ship()}
	r._alert(r.hook,.01)
	check(r.dodge(),"last instant response")
	r._hook_step(.016)
	check(r.hp==77 and r.coast.hooked==1,"grapple dodge")
	var boss: Dictionary = r.foes.front()
	boss.cold = 4.0
	for tick in 130:
		r._move_enemy(boss,1.0/60)
		r._hook_step(1.0/60)
	check(boss.casts==0 and boss.last_hook==0 and r.hook.is_empty(),"ice cannot duplicate a hook")
	return true

func cannon() -> bool:
	var r := Run.new([0,0,0],16,false,0,Coast.Ally.ENGINEER)
	r._spawn(Run.Foe.BEE,880)
	r._spawn(Run.Foe.RAM,980)
	r.steer(r.foes.front().p)
	check(r.shots[0].power==12 and r.shots[0].focused,"aimed damage")
	r._hit(r.foes.front(),12,true)
	r.shots.clear()
	for i in 30:
		r.step(1./60)
	check(not r.aimed() and r.trigger and r.shots.is_empty(),"no automatic next target")
	r.steer(r.foes.front().p)
	check(not r.aimed() and r.shots.is_empty(),"drag needs brief focus")
	for frame in 6:
		r.step(1./60)
	check(r.aimed() and r.shots.size()==1,"manual retarget resumes volley")
	r.release_controls()
	r.shots.clear()
	r.volley=0
	r.steer(Vector2(650,105))
	for i in 18:
		r.step(1./60)
	check(r.shots.size()==1 and r.shots[0].power==6,"one unfocused shot")
	r.charge=35
	var at := Vector2(700,300)
	r.threats.append({"p":at})
	r._strike({"p":at,"power":6})
	check(r.charge==47 and r.coast.intercepted==1,"intercept charges the sun")
	r.threats.append({"p":at})
	r._strike({"p":at,"power":9,"ally":true})
	check(r.charge==47 and r.coast.intercepted==1,"ally does not earn interception mastery")
	r.installed=[Run.Mod.ICE,Run.Mod.BURST]
	r._strike({"p":r.foes.front().p,"power":9,"ally":true})
	check(r.charge==47 and r.foes.front().cold==0.0,"ally cannon has no player upgrades or charge")
	r._strike({"p":r.foes.front().p,"power":12})
	check(r.charge==48 and r.foes.front().cold>0,"player cannon upgrades")
	r.coast.obstacles.append({"kind":Coast.Event.MINE,"p":r.ship()})
	r._crossings(.016)
	check(r.hp==84 and not r.dodge(),"missed mine hits once, no late dodge")
	return true

func incoming() -> bool:
	# Ask the actual opponents to cast and place each volley at the hull.
	for job in [0,1,2,3,4,5,-1]:
		var r := Run.new([0,0,0],2,false,job,Coast.Ally.GUNNER)
		var boss: bool = job in [5,-1]
		var kind := Run.Foe.SORCERER
		if boss:
			kind = Run.Foe.CORSAIR if job==5 else Run.Foe.ADMIRAL
		r._spawn(kind,930)
		var e: Dictionary = r.foes.front()
		e.cd = 0
		e.hold = 1100
		e.casts = int(boss)
		r._move_enemy(e,1./60)
		var damage := 20 if boss else 13 if job<2 else 16
		damage=Run.Economy.impact(damage,r.rank)
		check(r.threats.size()==(3 if boss else 2 if job==4 else 1),"volley "+str(job))
		for ball in r.threats:
			ball.p = r.ship()
		r.step(1./60)
		check(r.hp==100-damage and r.lost_hp==damage and r.loss_time>0,"single burst damage "+str(job))
		r._impact(16)
		check(r.hp==100-damage-16 and r.lost_hp==damage+16,"separate hits add up")
		r.hp = 5
		r.loss_time = 0
		r._impact(damage)
		check(r.lost_hp==5 and r.phase==Run.Phase.WRECK,"no overkill in HUD")
	return true

func tracking() -> bool:
	var r := Run.new([0,0,0],2,false,0,Coast.Ally.ENGINEER)
	r._spawn(Run.Foe.RAM,1000)
	var e: Dictionary = r.foes[0]
	r.steer(Vector2(640,350))
	r.shots.clear()
	r.volley=0
	for frame in 40:
		r.steer(Vector2(940,180+frame*10))
		r.step(1./60)
	check(not r.aimed() and r.shots.is_empty(),"sweeping never acquires targets")
	r.stop_shooting()
	for frame in 10:
		r.step(1./60)
	check(r.shots.is_empty() and not r.trigger,"lift cancels pending acquisition")
	r.steer(Vector2(640,350))
	r.shots.clear()
	r.volley=0
	for frame in 8:
		r.steer(e.p)
		r.step(1./60)
	check(r.aimed() and r.shots.size()==1,"tracking an enemy works while dragging")
	for kind in [Run.Foe.ADMIRAL,Run.Foe.CORSAIR]:
		r = Run.new([0,0,0],2,false,5,Coast.Ally.ENGINEER)
		r._spawn(kind,1090)
		e = r.foes.front()
		for turn in [1,2]:
			r.stop_shooting()
			r.steer(e.p)
			check(r.aimed(),"boss can be targeted")
			r._hit(e,ceili(e.max / 3.0),true)
			r.step(1./60)
			check(e.turns==turn and r.trigger and not r.aimed() and r.reacquire>0,"boss breaks aim")
			r.shots.clear()
			for i in 30:
				r.step(1./60)
			check(r.shots.is_empty(),"holding after manoeuvre cannot restart fire")
		r.stop_shooting()
		r.steer(e.p)
		r._hit(e,4,true)
		r.step(1./60)
		check(r.aimed() and e.turns==2,"no repeated break after final turn")
	return true

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot+".run")
	game.captain.sound = false
	game.captain.music = false
	root.add_child(game)
	for id in ["migrate","controls","obstacles","cannon","incoming","tracking"]:
		check(call(id)==true, id + " completed")
	for suffix in ["",".bak",".run",".run.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	game.queue_free()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
