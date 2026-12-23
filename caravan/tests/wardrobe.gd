extends SceneTree
# Migration, wardrobe, economy and collection regression tests in a private save.
const Gunnery = preload("res://tests/range.gd")
const Ship = Gunnery.Run
const C = Ship.Coast
const Profile = Gunnery.Profile
const Style = Profile.Style
const Orders = Profile.Orders
const Camp = preload("res://scripts/mooring.gd")
var checks := 0
var faults := 0

func expect(ok: bool, label: String):
	checks += 1
	if not ok:
		faults += 1
		printerr("FAIL ",label)

func _initialize():
	var path := "user://wardrobe-%d.cfg"%Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("ship","gold",849)
	cfg.set_value("dock","skin",1)
	cfg.set_value("dock","seals",16)
	for id in 4: cfg.set_value("coast","job%d"%C.STORY[id],7)
	cfg.save(path)
	var p := Profile.new(path)
	expect(p.outfit()==[1,0,0] and p.has_skin(4) and p.total_stars()==12,"0.4.x import with seals and stars")
	expect(not p.equip(0,6,true) and not p.equip(0,6) and p.wallet==849,"wallet below price")
	expect(not p.equip(0,9,true) and not p.equip(2,8) and not p.equip(-1,0) and not p.equip(0,12),"locked or unknown")
	for tab in 3:
		for id in Style.NAMES[tab].size():
			expect(Style.owns(p,tab,id) or Style.price(tab,id)>0 or Style.requirement(p,tab,id)!="","explain every unlock")
	p.wallet=10470
	for tab in 3:
		for id in Style.PRICES[tab]:
			expect(p.equip(tab,id,true) and not p.equip(tab,id,true),"single payment")
	expect(p.wallet==0 and p.outfit()==[17,8,9],"shop total")
	p.slot=1
	expect(p.equip(0,6) and p.equip(1,6) and p.equip(2,3) and p.save(),"reuse purchases")
	p=Profile.new(path)
	expect(p.slot==1 and p.outfit()==[6,6,3] and p.looks[0]==[17,8,9] and p.looks[2]==[0,0,7],"separate slots")
	var run := Ship.new([1,0,2],118,false,C.Job.MEDIC,1,1,0,p.skin)
	run.flag=6
	run.wake=3
	run.found_relics=1
	run._finish_leg()
	p.camp=Camp.capture(run)
	var before := p.camp.duplicate(true)
	var day := 21000
	var featured := Orders.featured(day)
	expect(p.complete_order(featured,day,0)==0 and p.contract_stars()==0 and p.last_paid==-1,"lost")
	expect(p.complete_order((featured+1)%7,day,5)==0 and p.orders!=0,"other contract")
	expect(p.complete_order(featured,day,3)==180 and p.complete_order(featured,day,5)==0 and p.order_stars[featured]==7,"merge independent stars")
	expect(p.wallet==180 and not p.has_skin(8) and p.total_stars()==12 and p.runs==0,"separate boards")
	p.slot=2
	expect(p.save(),"daily saved")
	p=Profile.new(path)
	expect(p.complete_order(featured,day,7)==0 and p.complete_order(featured,day-7,7)==0,"replay or old date")
	expect(p.complete_order(Orders.featured(day+1),day+1,7)==180 and p.wallet==360,"reset")
	expect(before==p.camp,"contract leaves camp intact")
	var other := Ship.new([0,0,0],100,false,C.Job.MEDIC)
	Camp.restore(other,p.camp)
	expect([other.skin,other.flag,other.wake,other.found_relics]==[6,6,3,1],"resume the outfit at launch")
	other.choose(other.offers[0])
	expect(not other.coast.plan.any(func(x):return x[1]==C.Event.RELIC),"no repeat spawn")
	for n in Orders.JOBS.size():
		p.complete_order(n,day,1)
		var order := Ship.new([5,5,5],23,true,-1,2,1,1,8,n,day)
		expect(order.gun==Orders.GUNS[n] and order.wing==Orders.WINGS[n] and order.perk==0 and order.max_hp==100 and order.power==12 and not order.storm,"fixed equipment")
		expect(order.place()==Orders.BIOMES[n][0] and order.legs()==1 and order.duration==90,"opening landscape")
		order.time=45
		expect(order.place()==Orders.BIOMES[n][1] and Style.relic(order)==-1,"second landscape")
	expect(p.has_skin(8) and Style.owns(p,1,4) and not Style.owns(p,1,9),"owl and crown only")
	for n in Orders.JOBS.size(): p.complete_order(n,day,7)
	expect(p.contract_stars()==21 and Style.owns(p,1,9),"admiral")
	for j in C.STORY+C.SIDE.keys(): p.mark(j,7)
	p.seals=63
	for n in Style.ROUTES.size():
		var job: int = Style.ROUTES[n]
		var voyage := Gunnery.trial(job,"precise",1,0,[0,0,0],1,0,false)
		expect(voyage.stars()==7 and Style.relic(voyage)==n,"obtain %s at sea"%Style.RELICS[n])
		voyage.phase=Ship.Phase.WRECK
		expect(Style.relic(voyage)==-1,"lost at sea")
		p.relics |= 1<<n
	var steel := Gunnery.trial(C.Job.SILK,"precise",1,0,[0,0,0],1,0,true)
	expect(Style.relic(steel)==-1,"steel detour")
	expect(p.save(),"save all")
	p=Profile.new(path)
	expect(p.total_stars()==171 and p.contract_stars()==21 and Style.unlocks(p).size()==40,"entire collection")
	var accessible := 0
	for hull in Style.SHIPS.size():
		for pennant in Style.FLAGS.size():
			for wake in Style.WAKES.size():
				if p.equip(0,hull) and p.equip(1,pennant) and p.equip(2,wake) and p.outfit()==[hull,pennant,wake]:
					accessible+=1
	expect(accessible==2160 and p.wallet==360,"all combinations selectable at no extra cost")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print(checks," checks, ",faults," failures")
	quit(1 if faults else 0)
