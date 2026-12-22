extends SceneTree
# Navigate the real buttons, complete all missions on a clean save and reopen the chart.
const Pilot = preload("res://tests/pilot.gd")
const Coast = preload("res://scripts/coast.gd")
const Profile = preload("res://scripts/profile.gd")
var game
var out := OS.get_environment("CARAVAN_CAPTURE")
var issues := 0

func check_touches():
	# A badge hanging off the left edge of an action is also part of the button.
	for key in game.targets:
		var rect: Rect2 = game.targets[key]
		if not game.bounds().encloses(rect):
			printerr("Target outside screen: ",key)
			issues += 1
		for other in game.targets:
			if key < other and rect.intersects(game.targets[other]):
				printerr("Overlapping targets: ",key," ",other)
				issues += 1
	if game.page == game.Page.HOME and game._button_at(Vector2(68,472)) != "chart":
		issues += 1
	if game.page == game.Page.CHART:
		if "sail" in game.targets and game._button_at(Vector2(916,626)) != "sail":
			issues += 1
		for id in Coast.PAGES[Coast.sheet(game.selected)]:
			if not game.targets.has("job%d"%id):
				issues += 1

func snap(name: String):
	game.queue_redraw()
	game.sea.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check_touches()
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
	if "practice" in game.targets:
		issues += 1
	game.demo = true
	await snap("demo-title")
	await click("log")
	await snap("log")
	await click("skins")
	await snap("skins")
	await click("arsenal")
	await snap("arsenal")
	await click("dock_back")
	await click("practice")
	await click("index")
	await click("map_3")
	await click("job11")
	await snap("practice")
	await click("sail")
	if not game.practice or game.trip.coast.job!=11 or game.trip.max_hp!=124:
		issues += 1
	await click("pause")
	await click("quit")
	await snap("trial-end")
	if game.captain.runs or game.bonus or game.captain.wallet or "reward" in game.targets:
		issues += 1
	await click("chart")
	await click("home")
	game.demo = false
	await click("chart")
	await snap("map")
	await click("index")
	await snap("atlas")
	await click("map_0")
	await click("job3")
	if game.selected != 0:
		issues += 1
	await click("region")
	await snap("locked")
	if game.targets.has("sail"):
		issues += 1
	await click("current")
	await click("job0")
	game.set_process(false)
	for job in Coast.STORY + Coast.SIDE.keys():
		if job == 6:
			await snap("new-region")
		if job==Coast.Job.MEDIC:
			await click("region")
			await snap("commissions")
		if job==Coast.Job.RANGE:
			await snap("trials")
		if game.selected != job:
			issues += 1
		if job not in Coast.KITS:
			await click("escort")
			if job == 1: await snap("crew")
			await click("wing%d"%(job%3))
		elif "escort" in game.targets:
			issues+=1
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
		var seen := {}
		for frame in 25200:
			if game.page == game.Page.STOP:
				await snap("stop%d"%job)
				await click("pick0")
				if job in Coast.FORKS:
					await snap("fork%d"%job)
					await click("camp")
					await click("pick0")
					await click("detour" if job==Coast.Job.BATTERY else "assault")
			if game.page != game.Page.SAIL: break
			if frame%20 == 0: Pilot.direct(r)
			game._process(1.0/60)
			if frame in [247] or (job>=12 and frame in [1430,2080]):
				await snap("level%d-%d"%[job+1,frame])
			if Coast.cliffs(job):
				for unit in r.foes:
					if unit.p.x < 1040 and unit.kind >= 7 and not seen.has(unit.kind):
						seen[unit.kind] = true
						await snap("foe%d"%unit.kind)
				if r.coast.openings>0 and not seen.has("core"):
					seen.core = true
					await snap("core")
				if not r.hook.is_empty() and not hook_seen:
					hook_seen = true
					await snap("attack%d"%job)
				if game._siege_tip().begins_with("Второй") and not seen.has("link"):
					seen.link = true
					await snap("link")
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
	if Profile.new(path).total_stars() != 3*Coast.COUNT:
		issues += 1
	await snap("perfect-trials")
	await click("previous")
	await snap("perfect-commissions")
	await click("index")
	await click("map_3")
	await snap("cleared")
	for k in [10,11,30]:
		await click("job%d"%k)
		if game.selected != k:
			issues += 1
	await click("previous")
	await snap("coast-cleared")
	await click("region")
	if game.selected != Coast.Job.KEEP:
		issues += 1
	await click("arsenal")
	await snap("weapons")
	await click("trait11")
	await click("gun1")
	await click("skins")
	await snap("victory-skins")
	await click("fitting_2")
	await click("equip")
	await click("log")
	await snap("victory-log")
	await click("dock_back")
	await click("sail")
	game.trip.steer(Vector2(859,229))
	for n in 105: game._process(1./60)
	await snap("aim")
	if game.trip.gun!=1 or game.trip.perk!=1 or game.trip.skin!=2:
		issues += 1
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	game.queue_free()
	await process_frame
	await process_frame
	print("Issues ",issues)
	quit(1 if issues else 0)
