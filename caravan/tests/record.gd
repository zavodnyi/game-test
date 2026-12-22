extends SceneTree
# Scripted single-player run using touch events. Capture using Godot Movie Maker.
var game
var down := false
var last_page := -1
var last_leg := -1

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = game.Profile.new("user://recording.cfg")
	game.captain.wallet = 0
	game.captain.runs = 0
	game.captain.wins = 0
	game.captain.levels = [0,0,0]
	game.captain.music = true
	game.captain.sound = true
	root.add_child(game)

func touch(pos: Vector2, held: bool, index: int):
	var e := InputEventScreenTouch.new()
	e.position = pos + game.position
	e.pressed = held
	e.index = index
	game._input(e)

func press(key: String):
	if game.targets.has(key):
		var pos: Vector2 = game.targets[key].get_center()
		touch(pos,true,1)
		touch(pos,false,1)

func _process(_delta):
	if game == null: return false
	var frame := Engine.get_process_frames()
	var leg: int = -1 if not game.trip else game.trip.leg
	if last_page != game.page or leg != last_leg:
		print("frame ",frame," page ", game.page," leg ",leg)
		last_page = game.page
		last_leg = leg
	if game.page == game.Page.HOME and game.phase_time > 2.0:
		press("start")
		game._begin(37)
	elif game.page == game.Page.SAIL:
		var r = game.trip
		if frame % 16 == 0:
			var p := Vector2(1290,0)
			for e in r.foes:
				if e.p.x < p.x and e.p.x < 1090: p = e.p
			if p.x == 1290:
				if down: touch(p,false,0)
				down = false
			elif down:
				var drag := InputEventScreenDrag.new()
				drag.position = p + game.position
				drag.index = 0
				game._input(drag)
			else:
				touch(p,true,0)
				down = true
			if r.charge == 100 and (r.foes.size() >= 3 or (r.leg==2 and r.next == r.schedule.size())):
				press("sun")
	elif game.page == game.Page.STOP:
		down = false
		if game.phase_time > 2.35:
			press("pick2" if leg == 0 else "pick0")
	elif game.page == game.Page.TALLY and game.phase_time > 2.8:
		print("result ",game.trip.phase, " HP ", game.trip.hp, " gold ",game.trip.gold)
		return true
	return frame >= 3900
