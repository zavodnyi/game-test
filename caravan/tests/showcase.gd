extends SceneTree
# In-engine demo reel. Real simulation, fixed input, isolated save. Between shots
# advance the same simulation without drawing or emitting the skipped audio.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
var game
var frame := 0
var sim_tick := 0
var slot := "user://reel-%d.cfg" % Time.get_ticks_usec()

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot)
	for i in 5:
		game.captain.mark(i,7)
	game.captain.wallet = 1620
	root.add_child(game)
	game.set_process(false)

func fly():
	if game.page == game.Page.STOP:
		game._action("pick0")
	if game.page == game.Page.SAIL:
		if sim_tick%20 == 0:
			Pilot.direct(game.trip)
		sim_tick += 1
	game._process(1.0/60)

func cut(job: int, elapsed: float):
	game.selected = job
	game.captain.wing = job%3
	game.captain.sound = false
	game._begin(1,job)
	sim_tick = 0
	for tick in roundi(elapsed*60): fly()
	game.captain.sound = true
	game.mixer.sync(game.captain,false)
	print("Shot ",frame," job ",job," t ",game.trip.journey)

func _process(_dt):
	if not game: return false
	frame += 1
	match frame:
		48:
			game._action("chart")
			game.selected = 1
		103: game._action("escort")
		158: game._action("wing1")
		189: cut(1,4.0)
		397: cut(2,7.4)
		600: cut(3,8.4)
		774: cut(4,3.8)
		1002: cut(5,64.7)
		1176: cut(5,81.0)
		1410:
			print("Final star mask ",game.trip.stars())
			game._action("chart")
		1470:
			for suffix in ["",".bak"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
			game.queue_free()
			game = null
			return true
	fly()
	fly()
	return false
