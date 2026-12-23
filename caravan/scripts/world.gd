extends "res://scripts/salt_world.gd"

var sparks: Array[Dictionary] = []
var rumble := 0.0
const SILK = preload("res://art/silk.png")
const LAGOON = preload("res://art/ocean.png")
const FORT = preload("res://art/fort.png")
const SCENERY := [OASIS, preload("res://art/cliffs.png"), preload("res://art/gates.png")]

func start(voyage: Run):
	run = voyage
	run.effect.connect(animate)
	sparks.clear()
	rumble = 0

func animate(kind: String, at: Vector2, amount: int):
	if kind == "hurt":
		rumble = clampf(0.14 + amount*0.005,0.18,0.26)
	elif kind == "sun":
		rumble = 0.14
	sparks.append({"type":kind, "p":at, "value":amount, "age":0.0,
		"life":0.16 if kind == "fire" else 0.32 if kind == "hit" else 0.76})

func update(dt: float):
	rumble = maxf(rumble-dt,0)
	var cam := Vector2(sin(run.journey*182),cos(run.journey*129))*rumble*36
	position = (get_viewport_rect().size*0.5-CENTRE+cam).round()
	for i in range(sparks.size() - 1,-1,-1):
		sparks[i].age += dt
		if sparks[i].age > sparks[i].life:
			sparks.remove_at(i)
	queue_redraw()

func _desert(t: float):
	var area := bounds()
	var bg := Vector2(maxf(area.size.x,1480)+28, area.size.y + 24)
	var scroll := (bg.x-area.size.x-24) * (0.50-0.44*cos(t*0.095))
	var canvas := Rect2(area.position-Vector2(12+scroll,12),bg)
	var alpha := 1.0
	if run.order>=0 and run.time>=45. and run.time<46.2:
		# Fade the scenery only, keeping targets and HUD fully visible.
		_landscape(canvas,t,Run.Orders.BIOMES[run.order][0],Color.WHITE)
		alpha=smoothstep(45.,46.2,run.time)
	elif run.order<0 and run.coast and run.coast.job in Run.Ravine.ARENAS and run.time>=90. and run.time<91.2:
		_landscape(canvas,t,Coast.PLACES[run.coast.job],Color.WHITE)
		alpha=smoothstep(90.,91.2,run.time)
	_landscape(canvas,t,run.place(),Color(Color.WHITE,alpha))

func _landscape(canvas: Rect2,t: float,scene: int,light: Color):
	if scene>=Coast.Place.SALT:
		_salt_scenery(canvas,t,scene,light)
		return
	var water := scene in [Coast.Place.WELLS,Coast.Place.BEACON,Coast.Place.FORT]
	if scene in [Coast.Place.BAZAAR,Coast.Place.NIGHT]:
		draw_texture_rect_region(SILK,canvas,Rect2(0,668 if scene==Coast.Place.NIGHT else 1,1182,660),light)
		_shimmer(t,scene)
		for j in 35:
			jewel(Vector2(fposmod(j*175.71-t*43,1920)-240,150+10*j+sin(t+j)*30),3+sin(t+j),Color("fff1a7be"))
		return
	if scene in [Coast.Place.TERRACE,Coast.Place.VOLCANO]:
		_summit(canvas,t,scene,light)
		return
	if scene >= Coast.Place.AQUEDUCT:
		_cliffs(canvas,t,scene,light)
		return
	if scene <= Coast.Place.SUN:
		draw_texture_rect(SCENERY[scene],canvas,false,light)
	else:
		var texture := LAGOON if scene <= Coast.Place.BEACON else FORT
		var second := scene in [Coast.Place.BEACON,Coast.Place.FORT]
		draw_texture_rect_region(texture,canvas,Rect2(0,668 if second else 1,1182,660),light)
		if water:
			_shimmer(t,scene)
		else:
			for i in 16:
				var p := Vector2(fposmod(i*160.4-92*t,2250)-450,305 + sin(i+2*t)*42+i*24)
				jewel(p,2.2+sin(t+i)*1.5,Color("fff3a6cd"))
	# Wind and flecks accelerate near the camera.
	for i in 116:
		var y := 213 + fmod(97.67*i, 485)
		var x := fposmod(i*173.7 - t*(53+y*0.36),2300) - 460
		var length := (i%7+1)*1.7 if i%4 else 36.0 + i%29
		if water and y < 298:
			continue
		var col := Color("ae502934") if i%3 else Color("fff5c768")
		if water:
			col = Color("fffdf94c")
		draw_line(Vector2(x,y), Vector2(x+length,y-0.6), col, 1.0 + y*0.002)
	for i in 18:
		var x := fposmod(i*470.4 - t*323,2560)-590
		var p := Vector2(x, 653 + i%6*11)
		draw_line(p,p+Vector2(32+i%4*12, -1),Color("fff1be67"), 2.5)
		if scene == Coast.Place.SUN:
			jewel(Vector2(x,297+190*sin(i+t*0.9)), 3.0+1.6*sin(i+4*t), Color("fff38884"))

func _hover(p: Vector2, w: float, enemy: bool, phase: float, dust_count := 9):
	var sign_x := 1.0 if enemy else -1.0
	var foot := p + Vector2(0, w * 0.48)
	draw_set_transform(foot,0,Vector2(1,0.154))
	draw_circle(Vector2.ZERO,w*0.47,Color("703a3542"))
	draw_circle(Vector2.ZERO,w*0.34,Color("602d342a"))
	draw_set_transform(Vector2.ZERO)
	for i in dust_count:
		var u := fposmod(i*0.243 + phase*1.72, 1.0)
		var dust := foot + Vector2(sign_x*w*(0.1+u*0.8),w*(sin(i*4.5)*.045 - u*u*0.11))
		draw_circle(dust,w*(.03+.048*u),Color(1.0,0.91,0.69,0.52*(1-u)))
	if not enemy:
		for i in 3:
			draw_circle(p + Vector2(w*.06,w*.37), w*(0.18-i*.045), Color(0.13,0.97,1,0.14))

func _convoy(t: float):
	var ship := run.ship()
	# Each freight hold has its own vertical berth. Keep lines behind the fleet.
	for i in 1+run.cargo:
		var tow := run.escort() + Vector2(0, [0,-94,94][i])
		draw_line(tow,ship,Color("7b4636"),5)
		draw_line(tow,ship,Color("ffcc70"),2)
	for i in 1+run.cargo:
		var tow := run.escort() + Vector2(0, [0,-94,94][i])
		var w := 125.0 if i == 0 else 94.0
		_hover(tow,w,false,t-i*0.1)
		if i == 0 and run.wing >= 0:
			crew(run.wing,tow,w,.04*sin(t*2.7)+run.tilt*.08)
		else:
			if run.coast and Coast.cliffs(run.coast.job):
				scarlet(5,tow,w*1.17,.055*sin(t*2.3))
			else:
				unit(0,tow,w,0.055*sin(2.3*t+i))
		if i > 0:
			icon(5,tow+Vector2(-20,25),44)
	if run.wing == Coast.Ally.SHIELD and run.wing_timer <= 0:
		draw_arc(ship,141,-1.23,1.23,42,Color("60fff64d"),13,true)
		draw_arc(ship,141,-1.23,1.23,42,Color("c4ffffcc"),3,true)
		for j in 3:
			var angle := fposmod(t*1.1 + j*.82,2.46)-1.23
			jewel(ship+Vector2.from_angle(angle)*141,4,MINT)
	if run.coast:
		var d := run.coast.log
		if run.coast.job==Coast.Job.TWINS:
			for i in 2:
				if not d.boats[i]: continue
				var boat := Vector2(102,242+235*i+sin(t*1.6+i)*7)
				draw_line(ship,boat,Color("70442e"),4,true)
				passenger(4,boat,118,0.07*sin(t+i),Color.WHITE if i==0 else Color("ffcfb3"))
				meter(Rect2(boat-Vector2(39,70),Vector2(78,14)),d.boats[i]/3.,MINT)
		if run.coast.job==Coast.Job.SLALOM:
			unit(0,run.escort()-Vector2(76,0),84,0.08*sin(t*2.7))
		if run.coast.job==Coast.Job.GLASS:
			for i in d.lamps:
				gear(3,run.escort()+Vector2(-55+27*i,62),48)
		if d.merchant>0:
			var merchant := Vector2(158,clampf(run.tow_y+125,345,529)+5*sin(t*2))
			draw_line(merchant,ship,Color("d6a64c"),4)
			passenger(4,merchant,132,sin(t*1.7)*0.07)
			meter(Rect2(merchant-Vector2(45,76),Vector2(90,14)),d.merchant*.01,MINT)
		if run.coast.job==Coast.Job.SILK and run.coast.risky:
			stamp(2,run.escort()+Vector2(0,66),57)
	var kick := maxf(0.0,run.volley-run.reload+0.12)*63.0
	_hover(ship,249,false,t,0 if run.wake==7 else 4)
	flagship(run.skin,run.flag,run.wake, ship - Vector2(kick,0), 249, sin(1.8*t)*0.036-kick*0.007+run.tilt*.14,t,
		Color(1,.51,.42) if run.hull_time > 0.1 else Color.WHITE)
	if run.gun:
		var pivot := ship+Vector2(83-kick,DECKS[run.skin])
		var angle := clampf((run.target()-pivot).angle(),-0.7,0.7) if run.trigger else -0.07
		weapon(run.gun,pivot,96,angle)
	if run.aimed():
		var dest := run.target()
		var dir := run.muzzle().direction_to(dest)
		for i in range(1,8):
			var q := run.muzzle().lerp(dest, i/8.0)
			draw_circle(q,2.4,Color("fffccdc9"))
		draw_line(dest+dir*31,dest+dir*46,PAPER,3)

func _enemy(e: Dictionary):
	var w: float = e.r*2.52
	var p: Vector2 = e.p
	var boss: bool = e.kind in [Run.Foe.ADMIRAL,Run.Foe.CORSAIR]
	var aggro: bool = boss or (e.kind == Run.Foe.SORCERER and e.casts < 2)
	if e.kind<Foe.STONE and e.kind not in [Foe.CAGE,Foe.CRYSTAL,Foe.MISSILE,Foe.NODE,Foe.GUN]:
		_hover(p,w,true,e.t)
	if aggro and e.cd < 0.65 and run.hook.is_empty():
		draw_line(p,run.ship(),Color("ab1f7237"),6)
		draw_circle(p+Vector2(-e.r*.76,0), 28.0-20.0*e.cd, Color("fdb5ffde"))
	var tint := Color("d8f6ff") if e.cold > 0 else Color.WHITE
	if e.cold > 0:
		draw_circle(p,e.r+6,Color("65dffb65"))
		draw_arc(p,e.r+7,0,TAU,32,Color("acffffdb"),3,true)
	if e.hit > 0.04:
		tint = Color(1.7,1.35,1.1)

	if e.kind>=Foe.SCARAB or (run.place()>=Coast.Place.SALT and e.kind in SEA_RIVALS):
		_salt_enemy(e,tint)
		return
	if boss and e.get("turn",0) > 0:
		var side := 1.0 if e.flank == Run.HIGH else -1.0
		for i in range(-2,3):
			var a := p + Vector2(32*i,side*(49+8*abs(i)))
			draw_line(a,a+Vector2(0,side*(114-10*abs(i))),Color("ffebb2a9"),4,true)
	if e.get("role","")=="target":
		stamp(11,p,116)
		return
	if e.get("role","") in ["engine","rear","scout","glass"]:
		var warning: bool = e.p.x<728
		var tone := RED if warning else GOLD
		draw_arc(p,e.r+18,0,TAU,40,tone,4,true)
		if e.get("sealed",false):
			draw_arc(p,e.r+25,2.1,4.2,32,INK,10,true)
			draw_arc(p,e.r+25,2.1,4.2,32,MINT,5,true)
		if e.get("role","")=="scout":
			text("!",p.x,p.y-78,28,GOLD,6)
		else:
			draw_dashed_line(Vector2(728,218),Vector2(728,546),RED,3,14)
			if not warning:
				supply(7,p+Vector2(0,47),59)
	if e.get("role","")=="battery":
		draw_colored_polygon(PackedVector2Array([p+Vector2(92,-396),p+Vector2(165,-390),p+Vector2(47,30),p-Vector2(58,-33)]),Color("fff1a96e"))
	if e.kind >= Foe.STONE:
		_summit_enemy(e,tint)
		return
	if e.kind >= Foe.GUARD:
		_cliff_enemy(e,tint)
		return
	if e.get("role","")=="courier":
		passenger(5,p,163,0.04*sin(e.t*3),tint)
		stamp(0,p-Vector2(0,90),55)
	elif e.kind == Run.Foe.CORSAIR:
		crew(3,p+Vector2(45*e.hit,0),w*1.16,.045*sin(e.t*2.1)+.5*e.hit,tint)
	elif e.kind in [Foe.RAIDER,Foe.SORCERER,Foe.BEE,Foe.RAM]:
		_raider(e,w,tint)
	else:
		unit(e.kind,p+Vector2(45*e.hit,0),w, sin(e.t*3.1+e.phase)*0.07 + 0.7*e.hit,tint)
	if not boss and (e.hp < e.max or e.kind == Run.Foe.RAM):
		meter(Rect2(p.x-37,p.y-w*0.5-11,74,15),float(e.hp)/e.max,RED)
	if e.kind == Run.Foe.BEE and p.x < 812:
		text("!",p.x,p.y-57,31,RED,6)

func _passage(p: Vector2, height: float, marked: bool):
	# A constant central opening is shared with the two hull collision checks.
	var top := p.y-height
	var bottom := p.y+height
	var upper := bounds().position.y-35
	var lower := bounds().end.y+35
	draw_texture_rect_region(ROCKS,Rect2(p.x-112,upper,224,top-upper+9),GEAR_RECTS[1])
	draw_texture_rect_region(ROCKS,Rect2(p.x-115,bottom-10,230,lower-bottom+10),GEAR_RECTS[0])
	var tint := MINT if marked or p.x >= Coast.MARK_LIMIT else RED
	draw_circle(p,50,Color("10334bd1"))
	draw_arc(p,47,0,TAU,32,tint,5,true)
	if marked:
		var check := PackedVector2Array([p+Vector2(-21,-1),p+Vector2(-5,15),p+Vector2(22,-16)])
		draw_polyline(check,MINT,8,true)
	else:
		jewel(p,12,tint)
		for j in 4:
			var dir := Vector2.from_angle(j*PI/2)
			draw_line(p+dir*27,p+dir*54,tint,5,true)

func _obstacles(t: float):
	for obj in run.coast.obstacles:
		var p: Vector2 = obj.p
		var pulse := sin(4.4*t)
		match obj.kind:
			Coast.Event.GATE:
				_passage(p, Coast.GATE_ROOM+22,obj.marked)
			Coast.Event.MINE:
				draw_circle(p,64+4*pulse,Color("fb303a42"))
				draw_arc(p,54+3*pulse,0,TAU,44,Color("ff5845d6"),3,true)
				crew(4,p,101,sin(2.2*t)*.15)
				if obj.has("evaded") and not obj.evaded:
					text("!",p.x,p.y-77,29,PAPER,5,SANS,RED)
			_:
				if obj.kind>Coast.Event.MINE:
					_signal_object(obj,t)
					continue
				var water: bool = obj.kind == Coast.Event.FLASK
				var tint := MINT if water else GOLD
				draw_circle(p,55+5*pulse,Color(tint,.34))
				draw_circle(p,45,Color("22365ca6"))
				draw_arc(p,46,0,TAU,36,tint,3,true)
				if water:
					crew(5,p,78+4*pulse,sin(t*3)*.10)
				else:
					gear(3,p,84+4*pulse,sin(t*3)*.12)
				for j in 3:
					jewel(p+Vector2.from_angle(j*2.09+t*.97)*(55+pulse*5),5.0,PAPER)

func _signal_object(obj: Dictionary, t: float):
	var p: Vector2 = obj.p
	if obj.kind>=Coast.Event.ARCH:
		_salt_pickup(obj,t)
		return
	if obj.kind>=Coast.Event.INGOT or obj.get("bridge",false):
		_route_marker(obj,t)
		return
	var tone := MINT if obj.kind in [Coast.Event.LETTER,Coast.Event.CHAIN] else GOLD
	match obj.kind:
		Coast.Event.RELIC:
			if obj.marked: return
			draw_circle(p,55,Color("22153bcb"))
			treasure(Run.Style.ROUTES.find(run.coast.job),p,91,sin(t*3)*0.07)
			tone=Color("ffbaff")
		Coast.Event.AID:
			supply(1,p,96)
		Coast.Event.BOAT:
			passenger(4,p,138)
		Coast.Event.VANE:
			supply(2,p,95,0.12*sin(t*6))
		Coast.Event.FLAG:
			draw_line(p,p+Vector2(0,210),Color("ffbf64ae"),10,true)
			supply(3,p,108,0.1*sin(t*4))
			jewel(p-Vector2(0,57),16,PAPER)
		Coast.Event.RESCUE:
			var dest := Vector2(102,242 if p.y<365 else 477)
			draw_dashed_line(p,dest,RED,4,14)
			passenger(6,p,137)
		Coast.Event.STAFF:
			var other := Vector2(p.x,730-p.y)
			draw_dashed_line(p,other,Color("dbaaee"),6,13)
			for at in [p,other]:
				unit(2,at+Vector2(0,21),126,0,Color("f6aeff"))
			supply(4,p,93)
			if not obj.get("ready",false):
				draw_line(p,p.lerp(other,clampf((1350-p.x)/280.,0,1)),MINT,10,true)
				return
		Coast.Event.MAST:
			passenger(6,p+Vector2(-20,25),160)
			supply(5,p,82)
			draw_dashed_line(p,run.ship()-Vector2(0,100),RED,4,12)
		Coast.Event.LETTER:
			stamp(0,p,97)
		Coast.Event.CHAIN:
			passenger(4,p+Vector2(45,-51),165)
			draw_dashed_line(p,p+Vector2(0,210),DARK,9,13)
			supply(6,p,84)
		Coast.Event.FUSE,Coast.Event.RIGGING:
			passenger(6,p+Vector2(-31,45),159,sin(t*3)*0.1)
		Coast.Event.HARPOON:
			draw_dashed_line(p,run.escort()+Vector2(0,113),GOLD,4,10)
			gear(2,p,98)
		Coast.Event.SAIL:
			crew(3,p+Vector2(0,48),187)
	draw_arc(p,52+3*sin(t*7),0,TAU,40,DARK,9,true)
	draw_arc(p,52+3*sin(t*7),0,TAU,40,tone,5,true)
	for j in 4:
		jewel(p+Vector2.from_angle(PI*j/2+t)*(53+3*sin(t*7)),7,PAPER)

func _grapple():
	if run.hook.is_empty():
		return
	var p: Vector2 = run.hook.p
	var origin: Vector2 = run.hook.boss.p - Vector2(81,0)
	if run.hook.has("gong"):
		var bell: Vector2 = run.hook.gong
		if run.hook.has("lure"):
			draw_dashed_line(p,bell,GOLD,4,10,true)
			treasure(6,bell,141,.13*sin(run.journey*36))
			_trap("Жало",p,origin)
			return
		if run.gong()!=Vector2.ZERO:
			gear(0,bell+Vector2(0,53),118)
			draw_circle(bell,69,Color("221630b0"))
			draw_arc(bell,68,-PI/2,-PI/2+TAU*(run.hook.windup/1.5),52,GOLD,6,true)
			treasure(6,bell,116+sin(11*run.journey)*7)
	if run.hook.has("attack"):
		_trap(run.hook.attack,p,origin)
		return
	if run.hook.windup > 0:
		var s := absf(sin(run.journey*10))
		draw_rect(Rect2(0,p.y-64,p.x,128),Color(1,.08,.04,.16 + .10*s))
		for y in [-64,64]:
			draw_dashed_line(Vector2(0,p.y+y),p+Vector2(0,y),Color("ff7144"),4,21)
		text("КРЮК!",627,p.y,31,PAPER,6,SANS,Color("921025"))
	else:
		draw_line(p,origin,DARK,10,true)
		draw_dashed_line(p,origin,GOLD,5,12)
	gear(2,p,102,.05*sin(run.journey*18))
	var node := run.knot()
	if node!=Vector2.ZERO:
		draw_circle(node,46,INK)
		draw_arc(node,47,0,TAU,48,GOLD,7,true)
		stamp(15,node,87)
		text("ВЕРНИ КРЮК",node.x,node.y-73,23,GOLD,5)

func _effects():
	for f in sparks:
		var u: float = f.age/f.life
		var p: Vector2 = f.p
		var flash := pow(1.0-u, 2)
		var tone := MINT if f.type == "sun" else GOLD
		if f.type=="bird":
			square(NAVIGATORS,5,p+Vector2(184*u,-92*u),97-19*u,-.25,Color(1,1,1,1-u*u))
			continue
		if f.type == "warning" or _special_effect(f.type,p,u):
			continue
		if _summit_effect(f.type,p,u): continue
		if f.type=="gong":
			for j in 3:
				draw_arc(p,40+u*116+j*18,0,TAU,56,Color(GOLD,1-u),5,true)
			continue
		if f.type=="treasure":
			treasure(f.value,p.lerp(Vector2(1020,75),u*u),98-52*u,u*.45,Color(1,1,1,1-u*u))
			continue
		if f.type=="rebound":
			var q := p+Vector2(1130*u,-76*sin(u*PI))
			draw_line(q-Vector2(86,0),q,MINT,9,true)
			scarlet(10,q,97,PI)
			continue
		if f.type == "turn":
			draw_arc(p,78+116*u,0,TAU,48,Color(GOLD,flash),7,true)
			continue
		if f.type == "hurt":
			var origin := p + Vector2(74,0)
			draw_arc(origin,24+102*(1-flash),-1.6,1.6,32,Color(RED,flash),14*flash+1,true)
			for j in 9:
				var dir := Vector2.from_angle(-1.6+j*0.4)
				var q := origin+dir*(35+(85+j%3*17)*(1-flash))
				draw_line(q,q+dir*(22*flash),Color(PAPER if j%2 else RED,flash),5,true)
			continue
		if f.type == "signal_ray":
			if u < .38:
				draw_line(run.muzzle(),p,Color(MINT,.9-2*u),7-12*u,true)
				draw_arc(p,39+u*100,0,TAU,32,Color(PAPER,1-2*u),5,true)
			continue
		if f.type == "parry":
			if f.value:
				text("+%d%%"%f.value,p.x,p.y-40-48*u,24,Color(MINT,1-u*u),5)
			draw_arc(p,26+u*62,0,TAU,36,Color(MINT,flash),6,true)
			continue
		if f.type in ["pickup","gate","shield","heal","dodge","miss","barrier"]:
			var words := {"pickup":"+1", "gate":"Чисто!", "shield":"Щит", "heal":"+%d"%f.value,
				"dodge":"Уворот", "miss":"Мимо", "barrier":"Щит готов"}
			var color := RED if f.type == "miss" else MINT
			text(words[f.type],maxf(68,p.x),p.y-84-u*69,27,Color(color,1.0-u*u),5)
			if f.type != "miss":
				draw_arc(p,42+u*100,0,TAU,54,Color(MINT,flash),7.0*flash+1,true)
			continue
		if f.type in ["sun","blast"]:
			var spread := 1180.0 if f.type == "sun" else 165.0
			var r := spread*(1.0-flash)
			draw_arc(p,r,0,TAU,80,Color(tone,1-u),10.0*(1-u)+1,true)
			draw_arc(p,r*.90,0,TAU,80,Color(PAPER,flash),5,true)
		var strength := 66.0 if f.type == "kill" else 39.0
		draw_circle(p,strength*flash,Color(tone,0.4*flash))
		draw_circle(p,strength*0.55*flash,Color(PAPER,flash))
		for j in 9:
			var dir := Vector2.from_angle(2.4*j+1)
			var q := p + dir*(0.68+0.08*j)*strength*(1.0-flash) + Vector2(0,u*u*27)
			draw_line(q,q+dir*(1-u)*14,Color(tone,1-u),4*flash+0.1)
		if f.type == "kill" and u < 0.88:
			var y := p.y - 43 - 74*u
			text("+"+str(f.value),p.x,y,27,GOLD,6)
			if not run.endless: icon(0,Vector2(p.x+36,y),27)

func _draw():
	if not run:
		return
	var t := run.journey
	_desert(t)
	if run.coast:
		_obstacles(t)
		if Coast.cliffs(run.coast.job):
			_connectors()
	_convoy(t)
	_skipper_effect(t)
	for e in run.foes:
		_enemy(e)
	_grapple()
	if run.trigger:
		var dest := run.target()
		if run.gun==1:
			var f := minf(1,run.draw_time/Run.Armory.windup(run))
			var origin := run.muzzle()
			draw_dashed_line(origin,origin+origin.direction_to(dest)*1350,Color(MINT,.65),3,18)
			draw_arc(dest,68,-PI*.5,TAU*f-PI*.5,40,MINT if f>=1 else GOLD,7,true)
			if f>=1: text("Отпусти",dest.x,dest.y-87,19,MINT,5)
		elif run.gun==2:
			var spread := 0.222 if not run.perk else .416
			for side in [-1,1]:
				var aim := run.muzzle().direction_to(dest).rotated(spread*side)
				draw_dashed_line(run.muzzle(),run.muzzle()+aim*493,Color(GOLD,.61),2,17)
		var focused := run.aimed()
		var r := float(run.lock.r)+11 if focused else 35.0
		var tint := GOLD if focused else PAPER
		for i in 4:
			var a := PI*i*.5 + 0.45
			draw_arc(dest,r,a,a+.68,12,DARK,6,true)
			draw_arc(dest,r,a,a+.68,12,tint,4,true)
			if focused:
				var dir := Vector2.from_angle(a+.34)
				draw_line(dest+dir*(r-5),dest+dir*(r+10),tint,5,true)
		if run.settling > 0:
			draw_arc(dest,r+5,-PI/2,-PI/2+TAU*(1.0-run.settling/Run.FOCUS_TIME),24,GOLD,4,true)
		draw_circle(dest,3,Color("fff7a2"))
	for ball in run.threats:
		if ball.get("jade",false):
			draw_line(ball.p,ball.p-ball.v*.14,Color("3bf3be94"),16)
			draw_circle(ball.p,21,Color("0c3d48"))
			draw_circle(ball.p,17,MINT)
			jewel(ball.p,13,PAPER)
			continue
		draw_line(ball.p,ball.p-ball.v*0.15, Color("b82bf991"),16)
		draw_circle(ball.p,24, Color("991b9961"))
		if ball.damage == Run.BOSS_SHOT:
			draw_arc(ball.p,19,0,TAU,20,Color("ff973f"),4,true)
		draw_circle(ball.p,16, Color("762378"))
		draw_circle(ball.p,12, Color("f04fe8"))
		draw_circle(ball.p,7, Color("fff2fc"))
	for ball in run.shots:
		if ball.has("frost"):
			draw_line(ball.p,ball.p-ball.v*.048,Color("51ddff9a"),12,true)
			jewel(ball.p,16,MINT)
			jewel(ball.p,10,PAPER)
			continue
		if ball.has("bounce"):
			_device(4,ball.bounce,108)
			draw_line(ball.p,ball.p-ball.v*.13,MINT,12,true)
			draw_line(ball.p,ball.p-ball.v*.12,PAPER,5,true)
			jewel(ball.p,14,GOLD)
			continue
		if ball.has("counter"):
			draw_line(ball.p,ball.p-ball.v*.096,MINT,14,true)
			scarlet(10,ball.p,98,ball.v.angle()+PI,Color(.7,1.35,1.15))
			continue
		if ball.has("pierced"):
			var dir: Vector2 = ball.v.normalized()
			draw_line(ball.p,ball.p-dir*95,Color(MINT,.6),10,true)
			draw_line(ball.p,ball.p-dir*59,PAPER,5,true)
			jewel(ball.p,12,GOLD)
			continue
		if ball.has("ally"):
			draw_line(ball.p,ball.p-ball.v*.056,Color("1bbcbaae"),12)
			draw_circle(ball.p,9,MINT)
			draw_circle(ball.p,5,PAPER)
			continue
		if not ball.get("focused",true):
			draw_line(ball.p,ball.p-ball.v*.032,Color("fff1bcbf"),7)
			draw_circle(ball.p,7,PAPER)
			continue
		draw_line(ball.p,ball.p-ball.v*0.043,Color("ff7a0bcb"),14)
		draw_line(ball.p,ball.p-ball.v*0.038,Color("fff8a1"),6)
		draw_circle(ball.p,12,DARK)
		draw_circle(ball.p,9,Color("ff933f"))
		draw_circle(ball.p,6,PAPER)
	_effects()
	if run.hull_time > 0:
		draw_rect(bounds(), Color(1,0.05,0,0.42*run.hull_time))
