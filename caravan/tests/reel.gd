extends SceneTree
# 30 fps capture. Real combat ticks, scripted input. Skip travel between cuts.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
const C = Profile.Coast
var game
var frame := 0
var sim_tick := 0
var slot := "user://reel-%d.cfg" % Time.get_ticks_usec()

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot)
	for job in C.STORY: game.captain.mark(job,7)
	game.captain.seals=63
	game.captain.wallet=2015
	root.add_child(game)
	game.set_process(false)
	game.selected=C.Job.RAMS
	game._go(game.Page.CHART)

func fly():
	if game.page==game.Page.STOP: game._action("pick0")
	if game.page==game.Page.FORK: game._action("assault")
	if game.page==game.Page.SAIL:
		var r = game.trip
		if r.knot()!=Vector2.ZERO:
			r.stop_shooting()
			r.steer(r.knot())
			r.stop_shooting()
		if sim_tick%20==0:
			if r.gun==1 and r.trigger: r.stop_shooting()
			elif r.coast.job==C.Job.CORSAIR and not r.hook.is_empty():
				r.steer(r.hook.boss.p)
			else:
				Pilot.direct(r,0.65)
		sim_tick += 1
	game._process(1.0/60)

func cut(job:int, elapsed:float, gun:int, skin:int):
	game.selected = job
	game.captain.wing=job%3
	game.captain.gun=gun
	game.captain.skin=skin
	game.captain.sound=false
	game._begin(1,job)
	sim_tick=0
	for tick in roundi(elapsed*60): fly()
	game.captain.sound=true
	game.mixer.sync(game.captain,false)
	print("Shot ",frame," job ",job," t ",game.trip.journey," page ",game.page)

func _process(_dt):
	if not game: return false
	frame += 1
	match frame:
		52: game._action("arsenal")
		110: cut(C.Job.MAIL,20.7,0,0)
		218: cut(C.Job.TENT,45.3,0,1)
		318: cut(C.Job.RAMS,97.9,1,2)
		418: cut(C.Job.SWARM,19.65,2,3)
		508: cut(C.Job.DANCE,25.9,0,3)
		611:
			game.selected=C.Job.CLOCK
			game._go(game.Page.CHART)
		667: cut(C.Job.TWINS,35.9,2,1)
		754: cut(C.Job.CORSAIR,244.4,0,2)
		900:
			game._go(game.Page.SKINS)
		967:
			for suffix in ["",".bak"]:
				if FileAccess.file_exists(slot+suffix):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
			game.queue_free()
			game = null
			return true
	fly()
	fly()
	return false
