extends SceneTree
# Regression tests for simultaneous actions, steering, camp and 0.1 saves.
const Run = preload("res://scripts/voyage.gd")
const Coast = preload("res://scripts/coast.gd")
const Profile = preload("res://scripts/profile.gd")
var failures := 0
var checks := 0
var game
var slot := "user://helm-%d.cfg" % Time.get_ticks_usec()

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
	touch(2,Vector2(185,60),true)
	touch(1,Vector2(941,370),true)
	check(game.helm == 2 and game.pointer == 1 and r.trigger and r.piloting,"two fingers")
	check(r.requested==Run.HIGH and r.aim==Vector2(941,370),"clamp top")
	drag(2,Vector2(567,705))
	drag(1,Vector2(330,310))
	check(r.requested==Run.LOW and r.aim==Vector2(330,310),"no finger swap across boundary")
	for i in 12:
		game._process(1.0/60)
	check(r.altitude > 429 and r.tow_y < r.altitude,"trailing escort")
	touch(2,Vector2.ZERO,false)
	var parked := r.altitude
	for i in 20:
		game._process(1.0/60)
	check(r.altitude==parked and r.trigger and not r.piloting,"hold height, keep fire")
	touch(1,Vector2.ZERO,false,true)
	check(not r.trigger and game.pointer == -1,"cancel shot")
	touch(0,Vector2(191,254),true)
	r.charge = 100
	game.zone("sun",Rect2(1100,518,140,140))
	touch(1,game.SUN_BUTTON,true)
	touch(1,game.SUN_BUTTON,false)
	check(r.charge == 0 and r.piloting and game.helm==0,"flare during movement")
	r.volley=0
	r.shots.clear()
	r._spawn(Run.Foe.BEE,915)
	game._process(1.0/60)
	check(r.shots.size()==1 and not r.trigger,"helm assist")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.page == game.Page.PAUSE and game.helm == -1 and not r.piloting,"release on interruption")
	game._action("resume")
	Input.action_press("rise")
	game._process(.1)
	Input.action_release("rise")
	game._process(.05)
	check(not r.piloting and r.altitude < parked,"keyboard actions")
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
	r.coast.obstacles.append({"kind":Coast.Event.GATE,"p":Vector2(265,377),"leading":false,"safe":true})
	r._crossings(.016)
	check(r.coast.passed==0 and r.coast.obstacles[0].leading,"wait for escort")
	r.tow_y = 195
	r._crossings(.78)
	check(r.hp==84 and not r.coast.passed,"escort clipped")
	r.coast.passed = 4
	r.leg = 1
	r._finish_leg()
	check(r.phase==Run.Phase.MISSED and not r.stars(),"failed quota")
	r = Run.new([0,0,0],1,false,2,Coast.Ally.SHIELD)
	r.coast.obstacles.append({"kind":Coast.Event.FLASK,"p":r.ship()})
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
	r._support(.05)
	r._support(.05)
	check(r.hp==86,"repair once")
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
	r.hook={"boss":r.foes.front(),"windup":0.0,"p":r.ship()+Vector2(0,160)}
	r._hook_step(.016)
	check(r.hp==77 and r.coast.hooked==1,"grapple dodge")
	var boss: Dictionary = r.foes.front()
	boss.cold = 4.0
	for tick in 130:
		r._move_enemy(boss,1.0/60)
		r._hook_step(1.0/60)
	check(boss.casts==0 and boss.last_hook==0 and r.hook.is_empty(),"ice cannot duplicate a hook")
	return true

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot+".run")
	game.captain.sound = false
	game.captain.music = false
	root.add_child(game)
	for id in ["migrate","controls","obstacles"]:
		check(call(id)==true, id + " completed")
	for suffix in ["",".bak",".run",".run.bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	game.queue_free()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
