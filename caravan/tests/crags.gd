extends "res://tests/commissions.gd"
# Counterplay, timed routes, new silhouettes and save compatibility.
const F = Run.Foe
const Ravine = Run.Ravine

func _initialize():
	var order := C.STORY + C.SIDE.keys()
	var sheets := []
	for page in C.PAGES: sheets.append_array(page)
	expect(order.size()==sheets.size() and order.size()==C.COUNT and order.all(func(job): return sheets.count(job)==1), "atlas route")
	for j in C.COUNT:
		expect(sheets.count(j)==1 and not C.LABELS[j].is_empty(), "unique mission %d"%j)
	var legacy := "user://legacy05-%d.cfg"%Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("coast","order",[0,1,12,2,3,13,14,15,16,17,4,5,6,7,8,9,10,11])
	for job in C.STORY.slice(0,13):
		cfg.set_value("coast","job%d"%job,7)
	cfg.set_value("ship","gold",651)
	cfg.set_value("looks","slot0_0",4)
	expect(cfg.save(legacy)==OK,"fixture")
	var profile := Profile.new(legacy)
	expect(profile.available(J.ORE) and profile.available(J.SLIDE),"old and new routes open")
	expect(profile.total_stars()==39 and profile.wallet==651 and profile.skin==4,"preserve profile")
	expect(not profile.equip(0,10) and not profile.equip(0,11),"boss outfits locked")
	for job in C.STORY:
		profile.mark(job,1)
		if job==J.CHAINFALL:
			expect(profile.equip(0,10) and not profile.equip(0,11),"queen trophy")
	expect(profile.equip(0,11) and profile.save() and Profile.new(legacy).skin==11,"dragon trophy")
	for suffix in ["",".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy+suffix))
	for j in Ravine.LEGS:
		for variant in [false,true]:
			var r := Run.new([0,0,0],32,false,j)
			var sources := 0
			for i in r.legs():
				if i: r.choose(r.offers[0],variant)
				expect(r.place() in C.Place.values(),"valid region")
				for e in r.schedule:
					if e.get("role","") in ["slide","hunter","chain","lock","fuse","gold","tug","crack","bank","front","practice"]: sources+=1
				for e in r.coast.plan:
					if e[1] in [E.COVER,E.PENNANT]: sources+=1
				if i+1<r.legs(): r._finish_leg()
			var count: int = {J.SLIDE:16,J.SAPPERS:16,J.CHAINFALL:14,J.CALDERA:6,J.NARROWS:10,J.SCOUT:14,J.CROSSFIRE:14}.get(j,12)
			expect(sources==count,"guaranteed objects %s"%C.LABELS[j])
	for boss_kind in [F.DRAGON,F.QUEEN]:
		var r := Run.new([0,0,0],7,false,J.CALDERA if boss_kind==F.DRAGON else J.CHAINFALL,0)
		var boss := r._spawn(boss_kind,1034)
		r._hit(boss,999,true)
		expect(boss.hp==boss.max,"closed shield stops cannon")
		for i in 2:
			boss.cd=0
			Ravine.boss(r,boss,1./60)
			var target: Dictionary = r.foes.back()
			expect(target.kind==(F.MIRROR if boss_kind==F.DRAGON else F.ANCHOR),"correct defense")
			expect(target.sealed and target.base==boss,"marked defense")
			target.sealed=false
			r._hit(target,999,true)
			expect(boss.shields==1-i,"one layer per strike")
		r._hit(boss,ceili(boss.max*.5),true)
		Ravine.boss(r,boss,1./60)
		expect(boss.round==2 and boss.shields==2,"shield restored at half")
		boss.escape=.01
		Ravine.boss(r,boss,1./60)
		expect(r.phase==Run.Phase.MISSED and not r.stars(),"boss escaped")
	var tunnel := Run.new([0,0,0],7,false,J.TUNNEL)
	var rune := tunnel._spawn(F.RUNE)
	var start: float = rune.p.y
	rune.sealed=false
	tunnel._hit(rune,99,true)
	expect(rune.p.y==730-start and rune.sealed and tunnel.coast.found==0,"retarget lock")
	tunnel._hit(rune,99,true)
	expect(rune.hp>0,"stray pellet")
	rune.sealed=false
	tunnel._hit(rune,99,true)
	expect(tunnel.coast.found==1,"door cleared")
	var trial := Run.new([0,0,0],17,false,J.BANK)
	var mirror := trial._spawn(F.MIRROR)
	mirror.role="bank"
	mirror.sealed=false
	trial._hit(mirror,99,true)
	expect(trial.coast.found==0 and trial.shots[0].has("bounce"),"actual ricochet in flight")
	for i in 60: trial.step(1./60)
	expect(trial.coast.found==1,"wall damaged exactly once")
	var bridge := Run.new([0,0,0],1,false,J.SAPPERS,0)
	var bomb := {"kind":E.FUSE,"p":Vector2(500,477),"bridge":true,"marked":false}
	bridge._mark(bomb)
	expect(bridge.coast.found==1 and bridge.coast.log.piers==2,"last moment defuse")
	Ravine.miss(bridge,bomb)
	Ravine.miss(bridge,bomb)
	expect(bridge.phase==Run.Phase.MISSED and bridge.hp>0,"both piers lost")
	var feint := Run.new([0,0,0],5,false,J.FEINT)
	var fake := feint._spawn(F.DECOY)
	fake.sealed=false
	feint._hit(fake,100,true)
	expect(feint.coast.log.false_hits==1 and feint.charge==10,"decoy penalty")
	print(total," checks, ",failures," failures")
	quit(1 if failures else 0)
