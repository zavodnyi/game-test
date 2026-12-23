extends SceneTree
const Profile = preload("res://scripts/profile.gd")
const Run = preload("res://scripts/voyage.gd")
const C = Run.Coast
const Save = preload("res://scripts/mooring.gd")
var checks := 0
var faults := 0
func verify(ok:bool,label:String):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		faults += 1

func _initialize():
	await process_frame
	var path := "user://dock-%d.cfg"%Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	for i in 12:
		cfg.set_value("coast","job%d"%i,7)
	cfg.set_value("ship","gold",541)
	cfg.save(path)
	var p := Profile.new(path)
	verify(p.total_stars()==36 and p.available(11) and p.available(12),"legacy route access")
	verify(p.has_skin(2) and not p.has_arm(2) and p.mark(5,7)==0,"legacy skin, no duplicate")
	for j in C.STORY:
		p.mark(j,7)
	verify(p.has_arm(1) and p.has_arm(2),"blueprints")
	p.gun = 1
	p.traits[1] = 1
	p.skin = 2
	var game = preload("res://main.tscn").instantiate()
	game.captain = p
	p.music = false
	p.sound = false
	root.add_child(game)
	for id in C.COUNT:
		var r := Run.new([0,2,1],11,false,id,1,1,1,2)
		if r.legs()==1: continue
		r.gold = 127
		r.hp = 74
		r.coast.found = 3
		r.coast.log.merchant = 81
		r._finish_leg()
		p.camp = Save.capture(r)
		p.save()
		var loaded := Profile.new(path)
		var fresh := Run.new([0,0,0],123,false,id)
		Save.restore(fresh,loaded.camp)
		verify(fresh.phase==Run.Phase.CAMP and fresh.offers==r.offers,"offers in save")
		p.camp.choice = r.offers[0]
		p.camp.fork = true
		p.save()
		r.choose(r.offers[0],true)
		var other := Run.new([0,0,0],122,false,id)
		Save.restore(other,Profile.new(path).camp)
		verify(other.hp==r.hp and other.gold==r.gold and other.gun==1 and other.skin==2 and other.perk==1 and other.coast.found==3 and other.coast.log.merchant==81,"camp cargo and loadout")
		verify(other.schedule==r.schedule and other.coast.plan==r.coast.plan and other.rng.state==r.rng.state and other.coast.timing.state==r.coast.timing.state,"identical hazards after resume "+str(id))
	var resumed_job: int = p.camp.job
	verify(resumed_job in C.SIDE and not p.stars[resumed_job],"fresh side job reward")
	game._continue()
	game.trip.phase = Run.Phase.WRECK
	game._finish()
	verify(p.wallet==541 and game.bonus==0 and not p.camp.is_empty(),"no death duplication")
	game._action("retry")
	game.trip.phase = Run.Phase.DELIVERED
	var gold:int = game.trip.gold
	game._finish()
	game._finish()
	verify(Profile.new(path).camp.is_empty() and p.wallet==541+gold+C.FIRST_CLEAR[resumed_job] and p.mark(resumed_job,7)==0,"successful resume paid once including the one-time bonus")
	var b := Run.new([0,0,0],1,false,0,1,1)
	b.steer(Vector2(830,366))
	b.draw_time=1.
	b.release_controls()
	verify(b.shots.is_empty(),"cancel drawn bolt")
	for x in [665,884,1045]:
		var foe := b._spawn(1,x)
		foe.p.y=b.muzzle().y
	b.steer(Vector2(660,b.muzzle().y))
	b.draw_time=1.
	b.stop_shooting()
	var shot := b.shots[0]
	for e in b.foes:
		shot.p=e.p
		if b._strike(shot): break
	verify(b.foes[0].hp<=0 and b.foes[1].hp<=0 and b.foes[2].hp>0 and b.coast.log.seals&2!=0,"one bolt two targets")
	var h := Run.new([0,0,0],3,false,C.Job.CORSAIR)
	var boss := h._spawn(Run.Foe.CORSAIR,910)
	h.hook={"boss":boss,"p":Vector2(638,377),"windup":0.0}
	h._alert(h.hook,0.42)
	h.steer(h.knot())
	verify(h.hook.is_empty() and boss.hp==boss.max-135 and h.coast.log.returned==1,"return hook")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	game.queue_free()
	print(checks," checks, ",faults," failures")
	quit(1 if faults else 0)
