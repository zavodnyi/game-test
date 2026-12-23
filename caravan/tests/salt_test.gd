extends "res://tests/commissions.gd"
# Exercise failure paths that a perfect pilot will never reach.
const Mooring = preload("res://scripts/mooring.gd")
const F = Run.Foe

func shoot(r:Run,e:Dictionary):
	e.sealed=false
	e.targeted=true
	r._hit(e,999,true)

func node(r:Run,role:String,number:=0) -> Dictionary:
	for e in r.foes:
		if e.hp>0 and e.get("role","")==role and (not number or e.seq==number):
			return e
	return {}

func test_wards(job:int):
	var r:=Run.new([5,5,5],7,false,job,C.Ally.GUNNER)
	var b:=r._spawn(Run.Salt.COMMANDERS[job])
	b.p=Vector2(1036,365)
	r.Salt.wards(r,b)
	shoot(r,b)
	expect(b.hp==b.max,"boss armour")
	var bank:=r.gold
	match job:
		J.LEVIATHAN:
			shoot(r,node(r,"plate",1))
			expect(b.shields==3 and r.gold==bank and r.threats.size()==1,"wrong plate fires back")
			for i in [3,2,1]:
				shoot(r,node(r,"plate",i))
				expect(b.shields==i-1,"one lock per plate")
		J.MIRAGE:
			shoot(r,node(r,"phantom"))
			expect(b.shields==1 and r.coast.log.copies==1 and r.charge==11 and r.gold==bank and not r.active_gold,"false target is never paid")
			shoot(r,node(r,"shadow"))
			expect(node(r,"phantom").is_empty(),"copies vanish")
		J.MANTA:
			expect(node(r,"tail").is_empty(),"mirror before tail")
			shoot(r,node(r,"reflect"))
			expect(b.shields==1 and r.coast.log.rays==1,"ray reflected")
			shoot(r,node(r,"tail"))
	expect(not b.shields and b.open>0,"timed vulnerability")
	r._hit(b,b.hp/2+1,true)
	r.Salt.boss(r,b,.02)
	expect(b.shields>0 and b.round==2,"second phase")
	r.Salt.wards(r,b)
	var part:Dictionary=r.foes.back()
	r.Salt.move(r,part,9.,9.)
	expect(r.hp<r.max_hp and r.coast.log.burns==1,"unanswered cast")
	b.escape=0.
	r.Salt.boss(r,b,.02)
	expect(r.phase==Run.Phase.MISSED,"no infinite boss farm")

func test_crew():
	var r:=Run.new([7,7,7],1,false,J.SHELL,C.Ally.SHIELD,3,1)
	var enemy:=r._spawn(F.RAIDER)
	var shot:={"frost":true,"focused":true,"power":100}
	expect(r.Armory.contact(r,shot,enemy)==100 and is_equal_approx(enemy.cold,.7),"short chill")
	expect(r.Armory.contact(r,shot,enemy)==138,"shards")
	var monster:=r._spawn(F.MANTA)
	r.Armory.contact(r,shot,monster)
	expect(not monster.cold,"no ice lock on bosses")
	r._parried()
	expect(is_equal_approx(r.precision,1.6),"Zara window")
	r.skipper=1
	expect(not r.dodge() and not r.ice_wake,"no barrier without warning")
	r._alert(enemy,.7)
	expect(r.dodge() and is_equal_approx(r.ice_wake,2.5) and not r.dodge(),"Mira window")
	r._finish_leg()
	var checkpoint:=Mooring.capture(r)
	var back:=Run.new([7,7,7],1,false,J.SHELL)
	Mooring.restore(back,checkpoint)
	expect(back.skipper==1 and back.gun==3 and back.perk==1 and back.ice_wake==r.ice_wake,"captain checkpoint")
	for key in ["ice_wake","precision","skipper"]: checkpoint.state.erase(key)
	var old:=Run.new([5,5,5],1,false,J.SHELL)
	Mooring.restore(old,checkpoint)
	expect(not old.ice_wake and not old.precision and old.skipper==0,"legacy checkpoint")
	for j in C.KITS:
		var trial:=Run.new([7,7,7],7,false,j,1,3,1,0,-1,-1,false,1)
		expect(trial.skipper==-1 and trial.max_hp==100 and trial.perk==0,"fixed challenge")
	for order in Profile.Orders.JOBS.size():
		var daily:=Run.new([7,7,7],7,false,-1,1,3,1,0,order,1,false,1)
		expect(daily.skipper==-1 and daily.max_hp==100 and daily.perk==0,"fixed contract")

func _initialize():
	var path:="user://salt-%d.cfg"%Time.get_ticks_usec()
	var cfg:=ConfigFile.new()
	cfg.set_value("coast","order",C.STORY.slice(0,24))
	for j in C.STORY.slice(0,23): cfg.set_value("coast","job%d"%j,7)
	cfg.set_value("ship","part0",5)
	cfg.set_value("ship","gold",12000)
	cfg.set_value("album","relics",63)
	cfg.set_value("dock","gun",2)
	cfg.set_value("dock","perk2",1)
	expect(cfg.save(path)==OK,"fixture")
	var p:=Profile.new(path)
	expect(p.total_stars()==69 and p.relics==63 and p.gun==2 and p.traits==[0,0,1,0],"0.6 import")
	expect(not p.has_arm(3) and not p.buy(0) and p.wallet==12000,"before keep")
	p.mark(J.KEEP,1)
	expect(p.has_arm(3) and p.unlocked()==J.FLATS and p.buy(0) and not p.buy(0) and p.wallet==7550,"after keep")
	for j in range(J.FLATS,J.MIRAGE+1): p.mark(j,1)
	expect(p.buy(0) and p.levels[0]==7 and p.wallet==1850 and not p.buy(0),"after empress")
	expect(p.save() and Profile.new(path).levels[0]==7,"persist")
	for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	for j in Run.Salt.COMMANDERS:test_wards(j)
	test_crew()
	print(total," checks, ",failures," failures")
	quit(1 if failures else 0)
