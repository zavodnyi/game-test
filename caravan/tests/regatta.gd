extends SceneTree
# 0.5.0 showcase. A completed local wardrobe, real 60 Hz simulation, 30 fps movie.
# Pre-roll simulates the approach between shots without recording the empty travel.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
const C = Profile.Coast
var game
var frame := 0
var sim_tick := 0
var path := "user://regatta-%d.cfg"%Time.get_ticks_usec()

func _initialize():
	await process_frame
	game=preload("res://main.tscn").instantiate()
	var captain := Profile.new(path)
	for job in C.STORY+C.SIDE.keys(): captain.mark(job,7)
	captain.seals=63
	for i in Profile.Orders.JOBS.size():
		captain.complete_order(i,0,7)
	captain.relics=62
	captain.wallet=5250
	for tab in 3:
		for id in Profile.Style.PRICES[tab]: captain.equip(tab,id,true)
	captain.looks=[[4,2,1],[6,8,3],[8,6,5]]
	game.captain=captain
	root.add_child(game)
	game.set_process(false)
	game._action("skins")

func fly():
	if game.page==game.Page.STOP: game._action("pick0")
	if game.page==game.Page.SAIL:
		var r = game.trip
		if sim_tick%20==0:
			if r.gun==1 and r.trigger: r.stop_shooting()
			else: Pilot.direct(r,0.65)
		sim_tick+=1
	game._process(1./60)

func cut(job:int,elapsed:float,look:Array,contract := -1):
	var p=game.captain
	p.looks[p.slot]=look
	p.sound=false
	game._begin(1,job,false,contract)
	sim_tick=0
	for i in roundi(elapsed*60): fly()
	if job==C.Job.STING:
		while game.trip.gong()==Vector2.ZERO and sim_tick<6000 and game.page==game.Page.SAIL:
			fly()
	p.sound=true
	game.mixer.sync(p,false)
	print("Shot ",frame," job ",job," t ",game.trip.journey," page ",game.page)

func _process(_dt):
	if not game: return false
	frame+=1
	match frame:
		35: game._action("slot_1")
		71: game._action("category_1")
		109: game._action("category_2")
		151: cut(C.Job.MEDIC,116.25,[6,8,3])
		277:
			print("Treasure collected ",game.trip.coast.log.treasure)
			game.captain.relics=63
			game._action("relics")
		346: game._action("relic_skin")
		371:
			game._action("equip")
			game._action("category_1")
			game._action("fitting_5")
			game._action("equip")
		405:
			game.order_index=3
			game._go(game.Page.ORDERS)
		469: cut(-1,5.75,[7,5,6],3)
		602: cut(-1,43.6,[5,7,2],2)
		719: cut(C.Job.STING,43.,[8,6,5])
		868:
			game.captain.slot=2
			game.captain.looks[2]=[9,9,4]
			game._action("skins")
		967:
			for suffix in ["",".bak"]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
			game.queue_free()
			game=null
			return true
	fly()
	fly()
	return false
