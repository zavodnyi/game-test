extends SceneTree
# Replay one continuous touch through the actual input handler. The white
# fingertip is an overlay for the comparison video only, outside the game.
const Profile = preload("res://scripts/profile.gd")
var game
var trace := Node2D.new()
var samples := PackedVector2Array()
var frame := 0
var slot := "user://swipe-%d.cfg" % Time.get_ticks_usec()

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	game.captain = Profile.new(slot)
	game.captain.wing = 0
	root.add_child(game)
	game.set_process(false)
	game._begin(3,0)
	root.add_child(trace)
	trace.draw.connect(draw_touch)

func draw_touch():
	if not is_instance_valid(game) or game.page != game.Page.SAIL or samples.size() < 2:
		return
	var end := samples[-1]
	for i in range(1,samples.size()):
		var opacity := float(i)/samples.size()
		trace.draw_line(samples[i-1],samples[i],Color(1,1,1,opacity*0.68),4*opacity,true)
	trace.draw_circle(end,24,Color("08294c80"))
	trace.draw_arc(end,21,0,TAU,40,Color.WHITE,4,true)
	trace.draw_circle(end,9,Color.WHITE)

func _process(_dt):
	if not game: return false
	for i in 2:
		var tick := frame*2+i
		if game.page == game.Page.SAIL:
			var p: Vector2 = game.position + Vector2(820+230*cos(tick*0.10),375+172*sin(tick*0.10))
			if tick==0:
				var press := InputEventScreenTouch.new()
				press.pressed = true
				press.position = p
				game._input(press)
			else:
				var drag := InputEventScreenDrag.new()
				drag.position = p
				game._input(drag)
			samples.append(p)
			if samples.size() > 17: samples.remove_at(0)
		game._process(1.0/60)
	trace.queue_redraw()
	frame += 1
	if frame < 648: return false
	print("GESTURE hp=",game.trip.hp," kills=",game.trip.defeated," t=",game.trip.journey)
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	game.queue_free()
	trace.queue_free()
	game = null
	return true
