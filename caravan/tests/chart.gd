extends SceneTree
# Navigate the real buttons, complete all missions on a clean save and reopen the chart.
const Pilot = preload("res://tests/pilot.gd")
const Profile = preload("res://scripts/profile.gd")
var game
var out := OS.get_environment("CARAVAN_CAPTURE")
var issues := 0

func snap(name: String):
	game.queue_redraw()
	game.sea.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	if out != "" and root.get_texture().get_image().save_png(out.path_join(name+".png")) != OK:
		issues += 1
	print(name,"  ",game.page)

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
	var path := "user://chart-test-%d.cfg" % Time.get_ticks_usec()
	game.captain = Profile.new(path)
	game.captain.music = false
	game.captain.sound = false
	root.add_child(game)
	await snap("title")
	await click("chart")
	await snap("map")
	await click("job3")
	if game.selected != 0:
		issues += 1
	await click("job0")
	game.set_process(false)
	for job in 6:
		if game.selected != job:
			issues += 1
		await click("escort")
		if job == 1: await snap("crew")
		await click("wing%d"%(job%3))
		if job == 3: await snap("halfway")
		await click("sail")
		if game.page != game.Page.SAIL:
			issues += 1
			break
		# Use an identical schedule across device sizes.
		game._begin(1,job)
		var r = game.trip
		var hook_seen := false
		var mine_seen := false
		var response_seen := false
		var turn_seen := false
		var damage_seen := false
		for frame in 10000:
			if game.page == game.Page.STOP:
				await snap("stop%d"%job)
				await click("pick0")
			if game.page != game.Page.SAIL: break
			if frame%20 == 0: Pilot.direct(r)
			game._process(1.0/60)
			if frame in [247,737,1300]:
				await snap("level%d-%d"%[job+1,frame])
			if r.loss_time > 0.8 and not damage_seen:
				damage_seen = true
				await snap("hurt%d"%job)
			if r.reacquire>0 and not turn_seen:
				turn_seen = true
				await snap("turn%d"%job)
			if job == 0 and r.can_dodge() and not mine_seen:
				mine_seen = true
				await snap("mine")
			if job == 5 and not r.hook.is_empty() and not hook_seen:
				hook_seen = true
				await snap("grapple")
			if job == 5 and not r.hook.is_empty() and r.hook.evaded and not response_seen:
				response_seen = true
				await snap("sidestep")
		if (job==0 and not mine_seen) or (job==5 and not response_seen):
			issues += 1
		if game.page != game.Page.TALLY or r.stars()!=7:
			issues += 1
			printerr("Mission ",job," stars ",r.stars()," HP ",r.hp)
		await snap("result%d"%job)
		await click("chart")
	if Profile.new(path).total_stars() != 18:
		issues += 1
	await snap("cleared")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	game.queue_free()
	await process_frame
	await process_frame
	print("Issues ",issues)
	quit(1 if issues else 0)
