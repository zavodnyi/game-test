extends "res://tests/commissions.gd"
const Mooring = preload("res://scripts/mooring.gd")
const Economy = Run.Economy

func _initialize():
	var path := "user://ledger-%d.cfg"%Time.get_ticks_usec()
	var p := Profile.new(path)
	var game = preload("res://main.tscn").instantiate()
	p.music=false
	p.sound=false
	game.captain=p
	root.add_child(game)
	var previous := 0
	for j in C.STORY+C.SIDE.keys():
		var base := Run.new([0,0,0],3,false,j)
		var full := Run.new([7,7,7],3,false,j)
		expect(base.rank==full.rank and base.schedule==full.schedule,"shop does not buff pirates %d"%j)
		if j in C.STORY:
			expect(base.rank>=previous and base.rank<=7,"non-decreasing threat")
			previous=base.rank
		var raider := base._spawn(Run.Foe.RAIDER)
		expect(raider.max==full._spawn(Run.Foe.RAIDER).max,"fixed enemy HP")
		full.phase=Run.Phase.MISSED
		full.gold=888
		full.time=30
		expect(Economy.payment(full,100)==0,"passive defeat earns nothing")
		full.active_gold=700
		expect(Economy.payment(full,0)==35 and Economy.video(full)==0,"loss rate cap")
		full.phase=Run.Phase.DELIVERED
		expect(Economy.video(full)==150,"video cap")
	expect(previous==6 and Economy.tier(C.Job.LAMP)==7 and Economy.tier(C.Job.DOVE)==7,"highest threat reserved for optional raids")
	game._begin(1,0)
	var r: Run = game.trip
	r.gold=250
	r.hp=56
	r._finish_leg()
	p.camp=Mooring.capture(r)
	p.camp.choice=Run.Mod.FREIGHT
	p.wallet=254
	r.choose(Run.Mod.FREIGHT)
	r.time=100
	r.active_gold=34
	r.gold+=34
	r.phase=Run.Phase.WRECK
	game._finish()
	game._finish()
	expect(p.wallet==271 and game.bonus==0 and not p.camp.is_empty(),"paid second leg once")
	expect(p.buy(0) and p.save(),"failed fight can fund an upgrade")
	game.captain=Profile.new(path)
	p=game.captain
	game._continue()
	r=game.trip
	expect(r.hp==68 and r.max_hp==112 and r.cargo==1,"apply new upgrade before camp card")
	expect(r.active_gold==0 and r.gold==270,"checkpoint excludes salvage")
	r.phase=Run.Phase.WRECK
	game._finish()
	expect(p.wallet==1,"instant checkpoint death cannot pay again")
	game._continue()
	r=game.trip
	r.active_gold=60
	r.gold+=60
	r.time=100
	r.phase=Run.Phase.WRECK
	game._finish()
	expect(p.wallet==31,"new activity pays again")
	game._continue()
	r=game.trip
	r.phase=Run.Phase.DELIVERED
	game._finish()
	expect(p.wallet==31+270+C.FIRST_CLEAR[0] and p.camp.is_empty(),"original gold paid once")
	var bank := p.wallet
	var runs := p.runs
	game._begin(3,-1,false,-1,true)
	r=game.trip
	var first_place := r.place()
	for frame in 60*210:
		if r.phase!=Run.Phase.SAILING or r.wave>=4: break
		if frame%15==0:
			if r.can_dodge(): r.dodge()
			var target := r._nearest()
			if not target.is_empty(): r.steer(target.p)
			if r.foes.size()>=3: r.sun()
		r.step(1./60)
	expect(r.wave>=3 and r.place()!=first_place and r.score>0,"continuous survival after admiral")
	expect(r.endless and r.gold==0 and Economy.payment(r,100)==0 and Economy.video(r)==0,"score only")
	game._action("quit")
	game._on_reward("earned")
	var copy := Profile.new(path)
	expect(copy.wallet==bank and copy.runs==runs and not game.bonus and copy.high_score==r.score,"save score, no gold")
	game._begin(42,-1,false,0)
	r=game.trip
	r.active_gold=200
	r.time=88
	expect(Economy.payment(r,200)==0 and Economy.video(r)==0,"contract independent of salvage")
	game.queue_free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print(total," checks, ",failures," failures")
	quit(1 if failures else 0)
