extends SceneTree
const Run = preload("res://scripts/voyage.gd")
const C = Run.Coast
const J = C.Job
const F = Run.Foe
var total := 0
var failures := 0

func expect(ok:bool,what:String):
	total+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func trip(id:int,gun:=0)->Run:
	return Run.new([0,0,0],17,false,id,C.Ally.SHIELD,gun)

func _initialize():
	var water := trip(J.WATER)
	water.coast.found=4
	water.hp=46
	water._finish_leg()
	expect(water.water_repair() and water.hp==81 and water.coast.found==2 and not water.water_repair(),"exchange once at the well")
	var dance := trip(J.DANCE)
	dance.coast.scroll(6.1,1.0)
	var obj := dance.coast.obstacles[0]
	dance.steer(obj.p)
	expect(not obj.marked,"wait for transfer")
	dance.coast.scroll(7.5,0.5)
	dance.stop_shooting()
	dance.steer(obj.p)
	expect(obj.marked and dance.coast.log.chain==1,"break ritual")
	Run.Dispatch.miss(dance,C.Event.STAFF)
	expect(dance.coast.log.chain==0,"reset ritual chain")
	for risk in [false,true]:
		var loop := trip(J.LOOP)
		loop._finish_leg()
		loop.choose(loop.offers[0],risk)
		expect(loop.place()==(C.Place.NIGHT if risk else C.Place.ROCKS),"geography follows choice")
		Run.Dispatch.miss(loop,C.Event.MAST)
		expect(loop.coast.success() and not loop.coast.mastered(),"damaged mast")
		for i in 2: Run.Dispatch.miss(loop,C.Event.MAST)
		expect(not loop.coast.success(),"mast loss")
	var light := trip(J.LIGHT)
	light._mark({"kind":C.Event.LANTERN,"p":Vector2(669,255)})
	expect(light.foes.size()==1 and light.foes[0].sealed,"reveal shore battery")
	var swarm := trip(J.SWARM,2)
	swarm.schedule.clear()
	for i in range(-1,2):
		var bee := swarm._spawn(F.BEE,880)
		bee.p.y = swarm.muzzle().y+i*58
		bee.lane = bee.p.y
		bee.phase = -0.75
	swarm.steer(swarm.foes[1].p)
	for frame in 26: swarm.step(1./60)
	expect(swarm.coast.log.seals&4!=0,"three bees with a single volley")
	var siege := trip(J.CORSAIR)
	siege.coast.log.sails=2
	var boss := siege._spawn(F.CORSAIR)
	Run.Dispatch.enter(siege,boss,{"role":"captain"})
	expect(boss.hp==Run.HP[F.CORSAIR]+85,"pursuit affects boss")
	var mail := trip(J.MAIL)
	mail._finish_leg()
	mail.choose(mail.offers[0])
	expect(mail.schedule.any(func(e):return e.get("role")=="courier"),"second chance")
	for path in [false,true]:
		var silk := trip(J.SILK)
		silk._finish_leg()
		silk.choose(Run.Mod.FREIGHT,path)
		expect(silk.coast.success()==path,"steel requires kills")
		if not path:
			expect(silk.schedule.filter(func(e):return e.type==F.GUARD).size()>=4,"enough guards")
	print(total," checks, ",failures," failures")
	quit(1 if failures else 0)
