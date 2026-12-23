extends "res://tests/chart.gd"
# Touch navigation and capture the playable salt missions with their actual schedules.
const J=Coast.Job
const F=Pilot.Run.Foe

func verify(ok:bool,what:String):
	if not ok:
		issues+=1
		printerr("FAIL ",what)

func _initialize():
	await process_frame
	var file:="user://tide-%d.cfg"%Time.get_ticks_usec()
	var p:=Profile.new(file)
	p.wallet=12300
	p.sound=false
	p.music=false
	game=preload("res://main.tscn").instantiate()
	game.captain=p
	root.add_child(game)
	game.demo=true
	await snap("title07")
	await click("practice")
	await snap("salt-map")
	await click("captains")
	await snap("captains")
	await click("skipper1")
	await click("arsenal")
	await click("gun3")
	await click("trait31")
	await snap("weapons07")
	await click("skins")
	for n in range(12,18):
		await click("fitting_%d"%n)
		await click("equip")
		verify(game.trial_look[0]==n,"trial vessel")
	await snap("fleet07")
	await click("category_2")
	await click("fitting_11")
	await click("equip")
	await click("dock_back")
	await click("sail")
	verify(game.trip.gun==3 and game.trip.perk==1 and game.trip.skipper==1 and game.trip.skin==17 and game.trip.wake==11,"trial configuration")
	verify(p.wallet==12300 and p.skipper==0 and p.gun==0 and p.skin==0 and not p.runs,"trial isolated")
	await click("pause")
	await click("quit")
	await click("chart")
	await click("index")
	await snap("index07")
	for page in [8,9,10,11]:
		await click("map_%d"%page)
		await snap("sea-page%d"%page)
		verify(Coast.sheet(game.selected)==page,"atlas")
		await click("index")
	await click("map_8")
	await click("home")
	for j in Coast.STORY: p.mark(j,7)
	p.levels=[5,6,6]
	p.relics=Profile.Style.ALL_RELICS
	await click("yard")
	await snap("yard07")
	await click("upgrade0")
	await click("buy")
	verify(p.wallet==7850 and p.levels[0]==6,"upgrade 6")
	await click("log")
	await click("relics")
	await click("next_album")
	await snap("relics-II")
	await click("next_album")
	await click("relic_17")
	await snap("relics-III")
	verify(game.relic_id==17,"album III")
	await click("relic_skin")
	await click("equip")
	verify(p.outfit()[2]==11,"wake reward")
	await click("arsenal")
	await click("gun3")
	await click("trait31")
	await click("captains")
	await click("skipper1")
	await click("skins")
	await click("fitting_17")
	await click("purchase")
	await click("cancel_style")
	verify(p.wallet==7850,"cancel")
	await click("purchase")
	await click("buy_style")
	var saved:=Profile.new(file)
	verify(saved.wallet==2900 and saved.skipper==1 and saved.traits[3]==1 and saved.gun==3 and saved.skin==17,"save captain and ship")
	game.set_process(false)
	for j in range(J.FLATS,Coast.COUNT):
		p.skin=12+(j-J.FLATS)%6
		game._begin(1,j)
		var r=game.trip
		var stage:=0
		for i in 60*360:
			if game.page==game.Page.STOP: game._action("pick0")
			if game.page==game.Page.FORK: game._action("assault")
			if game.page!=game.Page.SAIL:break
			if i%20==0: Pilot.direct(r)
			game._process(1./60)
			if i==251: await snap("salt-%d"%j)
			if r.leg and j in Coast.BOSS_JOBS and not stage:
				for e in r.foes:
					if e.kind==F.GEM and e.t>.12:
						stage=1
						await snap("boss-%d"%j)
						break
		verify(r.stars()!=0,"play %d"%j)
		verify(j not in Coast.BOSS_JOBS or stage==1,"boss captured")
	for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	game.queue_free()
	print("Issues ",issues)
	quit(1 if issues else 0)
