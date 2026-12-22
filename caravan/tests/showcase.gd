extends SceneTree
# In-engine demo reel. Real simulation, fixed input, isolated save. Between shots
# advance the same simulation without drawing or emitting the skipped audio.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
var game
var frame := 0
var sim_tick := 0
var scarlet := "scarlet" in OS.get_cmdline_user_args()
var slot := "user://reel-%d.cfg" % Time.get_ticks_usec()

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot)
	for i in Profile.Coast.STORY:
		if i == (Profile.Coast.Job.KEEP if scarlet else Profile.Coast.Job.CORSAIR): break
		game.captain.mark(i,7)
	game.captain.wallet = 1620
	root.add_child(game)
	game.set_process(false)
	if scarlet:
		game.selected = 6
		game._go(game.Page.CHART)

func fly():
	if game.page == game.Page.STOP:
		game._action("pick0")
	if game.page == game.Page.FORK:
		if scarlet and frame>=320 and frame<369:
			game._process(1.0/60)
			return
		game._action("assault" if game.selected==7 else "detour")
	if game.page == game.Page.SAIL:
		if sim_tick%20 == 0:
			Pilot.direct(game.trip,0.65 if scarlet else 0.72)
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
	if scarlet:
		match frame:
			46: cut(6,9.9)
			181: cut(7,8.35)
			300: cut(7,32.8)
			394: cut(9,32.45)
			519: cut(10,11.45)
			661: cut(8,49.8)
			834: cut(11,52.4)
			1022: cut(11,62.15)
	else:
		match frame:
			1: cut(0,44.0)
			156: cut(1,1.3)
			308: cut(2,10.6)
			469: cut(3,8.0)
			619: cut(5,62.2)
			795: cut(5,84.2)
	if frame == (1170 if scarlet else 967):
		print("Final star mask ",game.trip.stars())
		for suffix in ["",".bak"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
		game.queue_free()
		game = null
		return true
	fly()
	fly()
	return false
