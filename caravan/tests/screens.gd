extends SceneTree
# Automated visual/smoke test. Optional screenshot path via CARAVAN_CAPTURE.
var game
var out := OS.get_environment("CARAVAN_CAPTURE")
var issues := 0

func snap(name: String):
	await process_frame
	await RenderingServer.frame_post_draw
	if out != "":
		var image := root.get_texture().get_image()
		if image.save_png(out.path_join(name+".png")) != OK:
			issues += 1
	print(name," ",game.page)

func click(key: String):
	if not game.targets.has(key):
		printerr("Target missing: ",key)
		issues += 1
		return
	var xy: Vector2 = game.targets[key].get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = xy + game.position
		game._input(e)
	await process_frame
	await RenderingServer.frame_post_draw

func _initialize():
	await process_frame
	game = preload("res://main.tscn").instantiate()
	var path := "user://visual-%d.cfg"%Time.get_ticks_usec()
	game.captain = game.Profile.new(path)
	game.captain.wallet = 541
	game.captain.levels = [0,0,0]
	game.captain.runs = 0
	game.captain.music = false
	game.captain.sound = false
	game.captain.wins = 0
	root.add_child(game)
	await snap("home")
	await click("help")
	await snap("help")
	await click("guide")
	await snap("scarlet-help")
	await click("guide")
	await snap("summit-help")
	await click("guide")
	await snap("coins-help")
	await click("guide")
	await click("home")
	await click("yard")
	await snap("yard")
	await click("upgrade0")
	await snap("confirm")
	await click("cancel")
	if game.captain.wallet != 541: issues += 1
	await click("upgrade0")
	await click("buy")
	if game.captain.wallet != 271: issues += 1
	await click("home")
	await click("modes")
	await snap("modes")
	await click("start")
	game._begin(37)
	game.set_process(false)
	var r = game.trip
	for i in 190:
		game._process(1.0/60)
	await snap("start")
	await click("pause")
	if r.trigger or game.page != game.Page.PAUSE: issues += 1
	await snap("pause")
	await click("resume")
	for leg in 3:
		for i in 4500:
			if game.page != game.Page.SAIL: break
			if i%32 == 0:
				var p := Vector2(1140,315)
				for e in r.foes:
					if e.p.x < p.x: p = e.p
				r.steer(p)
				if r.foes.size() >= 3: r.sun()
			game._process(1.0/60)
			if i in [479,1002]:
				await snap("leg%d-%d"%[leg,i])
			if leg == 2 and r.next == r.schedule.size() and i%180 == 0:
				await snap("boss%d"%i)
		if leg < 2:
			await snap("camp%d"%leg)
			await click("pick2" if leg == 0 else "pick0")
	await snap("result")
	if game.page != game.Page.TALLY or r.phase != r.Phase.DELIVERED:
		issues += 1
	await click("start")
	for i in 2220:
		game._process(1.0/60)
	await snap("lost")
	if game.page != game.Page.TALLY or game.trip.phase != r.Phase.WRECK:
		issues += 1
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Issues ",issues)
	quit(1 if issues else 0)
