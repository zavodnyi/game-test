extends SceneTree
# 0.7.0 showcase. A completed local wardrobe, real 60 Hz simulation, 30 fps movie.
# Pre-roll simulates the approach between shots without recording the empty travel.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
const C = Profile.Coast
var game
var frame := 0
var sim_tick := 0
var path := "user://tidefilm-%d.cfg"%Time.get_ticks_usec()

func _initialize():
	await process_frame
	game=preload("res://main.tscn").instantiate()
	var captain := Profile.new(path)
	for job in C.STORY+C.SIDE.keys(): captain.mark(job,7)
	captain.seals=63
	for i in Profile.Orders.JOBS.size():
		captain.complete_order(i,0,7)
	captain.relics=Profile.Style.ALL_RELICS
	captain.levels=[5,5,5]
	captain.wallet=20000
	for tab in 3:
		for id in Profile.Style.PRICES[tab]: captain.equip(tab,id,true)
	captain.looks=[[12,3,2],[14,2,1],[17,4,4]]
	game.captain=captain
	root.add_child(game)
	game.set_process(false)
	game._action("captains")

func fly():
	if game.page==game.Page.STOP: game._action("pick0")
	if game.page==game.Page.FORK: game._action("detour")
	if game.page==game.Page.SAIL:
		var r = game.trip
		if sim_tick%20==0:
			Pilot.direct(r,0.5)
		sim_tick+=1
	game._process(1./60)

func cut(job:int,elapsed:float,look:Array,gun := 0):
	var p=game.captain
	p.looks[p.slot]=look
	p.sound=false
	p.gun=gun
	game._begin(1,job)
	sim_tick=0
	for i in roundi(elapsed*60): fly()
	if game.page!=game.Page.SAIL:
		printerr("FAIL pre-roll ",job)
		quit(1)
	p.sound=true
	game.mixer.sync(p,false)
	print("Shot ",frame," job ",job," t ",game.trip.journey," page ",game.page)

func _process(_dt):
	if not game: return false
	frame+=1
	match frame:
		48: game._action("skipper1")
		94: cut(C.Job.FLATS,3.54,[12,6,5],3)
		187: cut(C.Job.TWILIGHT,2.77,[13,2,1])
		276: cut(C.Job.LEVIATHAN,172.5,[15,7,5],3)
		441: cut(C.Job.SHELL,2.7,[14,4,2],3)
		542: cut(C.Job.MIRAGE,174.78,[13,8,3])
		710: cut(C.Job.DIVERS,3.66,[16,6,11])
		809: cut(C.Job.THAW,3.,[12,9,10],2)
		907: cut(C.Job.MANTA,186.63,[17,5,11],3)
		1110:
			for suffix in ["",".bak"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
			game.queue_free()
			game=null
			return true
	fly()
	fly()
	return false
