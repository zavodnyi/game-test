extends "res://tests/chart.gd"
# Exercise the exact touch regions the player sees, using an isolated wallet.
const Orders = Profile.Orders
const RangeTest = preload("res://tests/range.gd")

func verify(condition: bool, what: String):
	if not condition:
		issues+=1
		printerr("FAIL ",what)

func _initialize():
	await process_frame
	game=preload("res://main.tscn").instantiate()
	var path := "user://atelier-%d.cfg"%Time.get_ticks_usec()
	var p := Profile.new(path)
	p.wallet=1800
	p.sound=false
	p.music=false
	game.captain=p
	root.add_child(game)
	await snap("atelier-home")
	await click("skins")
	await snap("atelier-start")
	await click("fitting_9")
	await snap("phoenix-locked")
	verify(not game.targets.has("equip") and not game.targets.has("purchase"),"cannot bypass stars")
	await click("fitting_6")
	await snap("sakura")
	await click("purchase")
	await snap("purchase")
	verify(p.wallet==1800 and p.skin==0,"preview and prompt are free")
	await click("cancel_style")
	verify(not p.has_skin(6),"cancel purchase")
	await click("purchase")
	await click("buy_style")
	game._action("buy_style")
	verify(p.wallet==950 and p.skin==6,"pay once")
	await click("category_1")
	await click("fitting_8")
	await click("purchase")
	await click("buy_style")
	await snap("flags")
	await click("category_2")
	await click("fitting_3")
	await click("purchase")
	await click("buy_style")
	await snap("trails")
	# Let the last particle in each preview shrink close to zero at several phases.
	for n in [110,122,128,134,144,148,152]:
		game.timer=n/30.0
		await process_frame
		await RenderingServer.frame_post_draw
	var copy := Profile.new(path)
	verify(copy.wallet==250 and copy.outfit()==[6,8,3],"mixed look survives restart")
	await click("fitting_9")
	verify(not game.targets.has("purchase"),"insufficient funds")
	await click("slot_1")
	await snap("slot-two")
	verify(p.outfit()==[0,1,1],"independent second slot")
	await click("slot_0")
	await click("relics")
	await snap("relic-page")
	await click("relic_4")
	await click("locate")
	verify(game.selected==0 and game.page==game.Page.CHART,"locked route leads to playable job")
	await click("home")
	await click("orders")
	await snap("contracts")
	await click("order_3")
	await snap("paired-order")
	await click("launch")
	verify(game.trip.order==3 and game.trip.gun==1,"launch selected order")
	await click("pause")
	await click("quit")
	await snap("order-loss")
	await click("orders")
	await click("home")
	for i in Orders.JOBS.size(): p.complete_order(i,0,7)
	p.wallet=250
	p.relics=63
	p.seals=63
	for j in Coast.STORY+Coast.SIDE.keys(): p.mark(j,7)
	await click("skins")
	await click("fitting_9")
	await click("equip")
	await click("category_1")
	await click("fitting_4")
	await click("equip")
	await click("category_2")
	await click("fitting_4")
	await click("equip")
	await click("category_0")
	await snap("phoenix")
	await click("category_1")
	await click("fitting_9")
	await click("equip")
	await snap("admiral")
	await click("relics")
	await snap("complete-album")
	await click("relic_skin")
	await snap("serpent")
	await click("dock_back")
	game.demo=true
	await snap("atelier-demo")
	await click("practice")
	await click("log")
	await click("skins")
	for part in [[0,8],[1,6],[2,5]]:
		await click("category_%d"%part[0])
		await click("fitting_%d"%part[1])
		await click("equip")
	await click("category_0")
	await snap("trial-ice")
	await click("dock_back")
	await click("index")
	await click("map_2")
	await click("job8")
	await click("sail")
	verify([game.trip.skin,game.trip.flag,game.trip.wake]==[8,6,5] and p.outfit()==[9,9,4] and p.wallet==250,"temporary trial look")
	game.set_process(false)
	# The touch path and trial outfit were checked above. Replay the same
	# two-leg encounter as chart.gd so pacing cannot depend on a random seed.
	game._begin(1,Coast.Job.STING)
	var r=game.trip
	var seen := false
	for i in 150*60: # The full victory sequence takes 8061 ticks with this seed.
		if game.page==game.Page.STOP: game._action("pick0")
		if game.page!=game.Page.SAIL: break
		if i%20==0: Pilot.direct(r)
		game._process(1.0/60)
		if r.gong()!=Vector2.ZERO and not seen:
			seen=true
			await snap("gong")
		if i==228: await snap("ice-flight")
	await snap("trial-complete")
	verify(seen and r.stars()==7,"scorpion cleared")
	await click("chart")
	await click("home")
	verify(not game.practice,"leave practice")
	await click("orders")
	await click("order_%d"%Orders.featured(Orders.today()))
	await click("launch")
	var run=game.trip
	var rng := RandomNumberGenerator.new()
	for frame in 6000:
		if game.page!=game.Page.SAIL: break
		RangeTest.fly(run,"precise",frame,rng)
		game._process(1./60)
		if frame==1350: await snap("featured-flight")
	await snap("featured-result")
	verify(run.stars()!=0 and p.wallet==430,"day reward")
	await click("retry")
	game.trip.phase=game.Run.Phase.DELIVERED
	game._finish()
	verify(p.wallet==430 and game.trip.gold==0 and p.total_stars()==171,"no duplicate payment")
	game.queue_free()
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Issues ",issues)
	quit(1 if issues else 0)
