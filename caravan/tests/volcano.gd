extends SceneTree
# 0.6.0 showcase. A completed local wardrobe, real 60 Hz simulation, 30 fps movie.
# Pre-roll simulates the approach between shots without recording the empty travel.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
const C = Profile.Coast
var game
var frame := 0
var sim_tick := 0
var path := "user://volcano-%d.cfg"%Time.get_ticks_usec()

func _initialize():
	await process_frame
	game=preload("res://main.tscn").instantiate()
	var captain := Profile.new(path)
	for job in C.STORY+C.SIDE.keys(): captain.mark(job,7)
	captain.seals=63
	for i in Profile.Orders.JOBS.size():
		captain.complete_order(i,0,7)
	captain.relics=63
	captain.levels=[3,3,3]
	captain.wallet=5250
	for tab in 3:
		for id in Profile.Style.PRICES[tab]: captain.equip(tab,id,true)
	captain.looks=[[1,3,2],[4,2,1],[11,4,4]]
	game.captain=captain
	root.add_child(game)
	game.set_process(false)
	game._action("skins")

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
		38: game._action("slot_1")
		75: game._action("slot_2")
		116: cut(C.Job.FEINT,4.35,[4,2,1])
		211: cut(C.Job.SLIDE,4.0,[1,7,5],2)
		307: cut(C.Job.CHAINFALL,265.25,[8,6,5])
		473: cut(C.Job.TUNNEL,4.0,[6,8,3])
		570: cut(C.Job.CROSSFIRE,4.25,[10,3,4])
		679: cut(C.Job.NARROWS,4.2,[7,5,6])
		778: cut(C.Job.CALDERA,289.0,[11,9,4])
		967:
			for suffix in ["",".bak"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
			game.queue_free()
			game=null
			return true
	fly()
	fly()
	return false
