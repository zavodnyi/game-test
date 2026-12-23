extends "res://tests/chart.gd"
# Exercise the new equipment and the gold-free mode via the game's touch controls.
func verify(ok: bool, msg: String):
	if not ok:
		issues+=1
		printerr("FAIL ",msg)

func _initialize():
	await process_frame
	var file := "user://summit-%d.cfg"%Time.get_ticks_usec()
	var p := Profile.new(file)
	p.wallet=162
	p.sound=false
	p.music=false
	game=preload("res://main.tscn").instantiate()
	game.captain=p
	root.add_child(game)
	await snap("fresh")
	await click("skins")
	await click("fitting_10")
	await snap("queen-locked")
	verify(not game.targets.has("equip"),"boss trophy locked")
	await click("dock_back")
	game.demo=true
	await snap("practice-home")
	await click("practice")
	await click("index")
	await snap("twelve-pages")
	for i in Coast.PAGES.size():
		await click("map_%d"%i)
		await snap("atlas%d"%i)
		await click("index")
	await click("map_2")
	await click("log")
	await click("skins")
	for i in range(1,12):
		await click("fitting_%d"%i)
		await click("equip")
		verify(game.trial_look[0]==i and p.skin==0,"preview ship %d"%i)
	await click("category_1")
	await click("fitting_9")
	await click("equip")
	await click("category_2")
	await click("fitting_4")
	await click("equip")
	await click("category_0")
	await snap("volcano-ship")
	await click("dock_back")
	await click("job27")
	await click("sail")
	verify(game.trip.skin==11 and game.trip.flag==9 and game.trip.wake==4,"in-flight outfit")
	game.set_process(false)
	for i in 273: game._process(1./60)
	await snap("trial-queen")
	await click("pause")
	await click("quit")
	await click("chart")
	await click("home")
	await click("modes")
	await click("survival")
	var r=game.trip
	for i in 60*100:
		if i%15==0:
			if r.can_dodge(): r.dodge()
			var target: Dictionary = r._nearest()
			if not target.is_empty(): r.steer(target.p)
			if r.foes.size()>=3: r.sun()
		game._process(1./60)
		if r.wave==1 and r.time>4 or game.page!=game.Page.SAIL: break
	await snap("survival")
	verify(r.endless and r.score>0 and r.gold==0 and r.wave==1,"continuous scoring")
	await click("pause")
	await click("quit")
	await snap("survival-result")
	verify(p.wallet==162 and p.high_score==r.score and not game.targets.has("reward"),"no survival gold")
	await click("home")
	await click("chart")
	await click("sail")
	game._begin(1,0)
	for frame in 60*30:
		if frame%20==0: Pilot.direct(game.trip)
		game._process(1./60)
	await snap("before-salvage")
	await click("pause")
	await click("quit")
	await snap("salvage")
	verify(p.wallet>162 and p.wallet<=197 and game.bonus==0,"combat salvage credited")
	await click("yard")
	verify(game.page==game.Page.YARD,"yard after failed attempt")
	for suffix in ["",".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print("Issues ",issues)
	quit(1 if issues else 0)
