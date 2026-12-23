extends "res://scripts/summit_world.gd"

const SEA_RIVALS:={Foe.RAIDER:0,Foe.SORCERER:1,Foe.BEE:2,Foe.GUARD:3,Foe.DART:4,Foe.RAM:5}

func _salt_scenery(canvas:Rect2,t:float,scene:int,light:Color):
	draw_texture_rect(tex(LANDSCAPES[scene]),canvas,false,light)
	draw_rect(canvas,Color("0b29542d"))
	# Ice drifts faster near the camera. Keep the central sight line clear.
	for i in 16:
		var s:=fposmod(i*2.559,1.)
		var x:=fposmod(i*533.73-t*(31+s*107),2230.)-490
		var y:=581+125*s+8*sin(i+t)
		var p:=Vector2(x,y)
		draw_line(p-Vector2(72*s,0),p+Vector2(172*s,0),Color("7adff671"),3,true)
		if i%3==0:legend(4,p,46+94*s,.10*sin(t+i),Color(.66,.93,1,.76))
	for i in 44:
		var p:=Vector2(fposmod(i*779.31-t*35,1970.)-325,146+fposmod(225.93*i+t*18,615))
		jewel(p,2.1+sin(t*3+i),Color("d8ffffb1"))
	if run.coast and run.coast.job in [Coast.Job.HAZE,Coast.Job.LAMP,Coast.Job.ADRIFT]:
		for i in 10:
			var a:=Vector2(fposmod(i*441.-t*(54+i*2),2270.)-400,175+fmod(i*219.,385.))
			draw_set_transform(a,0.,Vector2(1.,.29))
			for j in 6:
				draw_circle(Vector2.ZERO,328-40*j,Color("c4e7fd0b"))
			draw_set_transform(Vector2.ZERO)

func _true_shadow(p:Vector2):
	draw_set_transform(p+Vector2(0,59),0.,Vector2(1.,.24))
	draw_circle(Vector2.ZERO,67,Color("070426eb"),true,-1,true)
	draw_arc(Vector2.ZERO,67,0,TAU,42,Color("91feff"),4,true)
	draw_set_transform(Vector2.ZERO)

func _salt_enemy(e:Dictionary,tint:Color):
	var p:Vector2=e.p
	var a:float=.055*sin(e.t*3.2)+e.hit*.28
	var role:String=e.get("role","")
	if e.kind in SEA_RIVALS:
		square(tex("tides"),SEA_RIVALS[e.kind],p,e.r*2.69,a,tint)
		if e.get("armor",0)>0:
			draw_arc(p,72,PI*.55,PI*1.45,35,MINT,8,true)
		if e.hp<e.max or e.kind==Foe.RAM:
			meter(Rect2(p-Vector2(41,e.r+18),Vector2(82,14)),float(e.hp)/e.max,RED)
		return
	if e.kind in Siege.BOSSES:
		var shade:=Color("69f9ff") if e.shields else RED
		draw_arc(p,145,0,TAU,72,Color(shade,.17),15,true)
		if e.shields:
			for i in 4:
				var s:float=e.t*.76+i*PI*.5
				draw_arc(p,145,s,s+1.26,30,Color(shade,.9),4,true)
		legend(e.kind-Foe.LEVIATHAN,p,315+9*sin(e.t*3),a,tint)
		if not e.shields:
			draw_arc(p,147,-PI/2,-PI/2+TAU*clampf(e.open/8.8,0,1),58,GOLD,5,true)
		return
	if e.kind==Foe.GEM:
		var b:Vector2=e.base.p
		var left:float=clampf(e.cd/5.,0.,1.)
		var warn:=RED if e.cd<1.5 else GOLD
		match role:
			"plate":
				var active:bool=e.seq==e.base.shields
				draw_line(p,b,Color("a1ffff7c"),4,true)
				legend(5,p,121 if active else 96,a,Color.WHITE if active else Color("4976a9"))
				if active:
					draw_arc(p,61+sin(7*e.t)*4,0,TAU,40,GOLD,5,true)
					text(str(4-e.seq),p.x,p.y,31,PAPER,6)
			"shadow","phantom":
				if role=="shadow": _true_shadow(p)
				legend(1,p,121,a,tint)
			"reflect":
				draw_line(b,p,Color(RED,.45),14,true)
				draw_line(b,p,PAPER,3,true)
				draw_dashed_line(p,run.ship(),Color("ff988bbc"),4,16)
				legend(3,p,140,a,tint)
			"tail":
				draw_line(b,p,Color(MINT,.56),8,true)
				legend(4,p,105,0,tint)
		draw_arc(p,60,-PI/2,-PI/2+TAU*left,40,warn,4,true)
		return
	if e.kind==Foe.DIVER and e.submerged:
		draw_set_transform(p,0.,Vector2(1.,.36))
		for j in 3:
			draw_arc(Vector2.ZERO,28+fmod(49.*e.t+j*18,62.),0,TAU,48,Color("edfaffd4"),4,true)
		draw_set_transform(Vector2.ZERO)
		jewel(p,11,RED)
		return
	match e.kind:
		Foe.DOUBLE:
			if role=="glass":
				legend(3,p,123,a,Color("89a0da"))
				return
			if role=="truth": _true_shadow(p)
			square(tex("tides"),1,p,146,a,tint)
		Foe.TORPEDO:
			var v:Vector2=e.vel.normalized()
			draw_line(p,p-v*128,Color("80fcff78"),12,true)
			draw_line(p,p-v*95,PAPER,4,true)
			if role=="mist":
				tint.a=.50+.5*pow(cos(e.t*4.2),2)
			square(tex("tides"),2,p,132,a,tint)
			jewel(p-Vector2(49,0),9+4*sin(e.t*10),RED)
		Foe.FLOE:
			square(tex("navigators"),3 if role=="boat" else 5,p,135,a,tint)
			legend(4,p+Vector2(0,18),122,0.,Color(1,1,1,.8))
		Foe.SCARAB,Foe.DIVER:
			square(tex("tides"),0 if e.kind==Foe.SCARAB else 4,p,150,a,tint)
			if e.kind==Foe.SCARAB: frost_icon(0,p+Vector2(42,-42),48)
		Foe.LENS:
			if role=="cage":
				square(tex("navigators"),5,p,129,a,tint)
				legend(5,p+Vector2(0,29),59)
			else:
				legend(3 if e.left==2 else 4,p,126,a,tint)
				if e.left==1:
					draw_line(Vector2(p.x,730-p.y),p,Color("bfffffb6"),5,true)
	var col:=MINT if e.left==1 and e.kind==Foe.LENS else GOLD
	draw_arc(p,66,-.48,1.,22,col,4,true)
	draw_arc(p,66,PI-.48,PI+1.,22,col,4,true)

func _salt_pickup(o:Dictionary,t:float):
	var p:Vector2=o.p
	if o.kind==Coast.Event.VENT:
		var hazard:=Vector2(p.x,730-p.y)
		var line:=PackedVector2Array()
		for k in 9:
			line.append(hazard+Vector2(19*sin(k*7.7),19*k-67))
		draw_polyline(line,Color("03244a"),11,true)
		draw_polyline(line,RED,4,true)
		var f:=clampf(1.0-(p.x-350)/620,0,1)
		for k in 10:
			var h:=fposmod(t*1.58+k*.112,1.)
			var tip:=hazard+Vector2((k-5)*10*h*f,66-238*f*h)
			draw_line(hazard+Vector2(0,65),tip,Color("aafaff80"),7,true)
			jewel(tip,6,PAPER)
	if o.kind in [Coast.Event.ARCH,Coast.Event.VENT]:
		draw_arc(p,77,0,TAU,48,Color("002f57d4"),15,true)
		draw_arc(p,77,0,TAU,48,MINT if o.marked else Color("82eaff"),6,true)
		for side in [-1,1]:
			legend(4,p+Vector2(0,side*90),80,0. if side==1 else PI)
		if not o.marked: frost_icon(0,p,60+4*sin(t*4))
		return
	draw_circle(p,57,Color("091f43a8"))
	draw_arc(p,56,0,TAU,42,MINT,4,true)
	match o.kind:
		Coast.Event.WATER:crew(5,p,86)
		Coast.Event.MARKET:treasure(12,p,88)
		Coast.Event.NOTE:treasure(13,p,96)
		Coast.Event.WICK:square(tex("navigators"),4,p,100,.1*sin(t*5))
		Coast.Event.DINGHY:square(tex("navigators"),3,p,105)

func _skipper_effect(t:float):
	if run.ice_wake>0:
		for i in 8:
			var at:=run.ship()+Vector2(-i*36-18,56+15*sin(t*6+i*.6))
			legend(4,at,61-4*i,-.12*i,Color(1,1,1,minf(1,run.ice_wake*2.)))
	if run.precision>0:
		draw_arc(run.muzzle(),33,t*7,t*7+4.5,26,Color(GOLD,minf(1,run.precision*2.)),4,true)
	if run.coast and run.coast.job==Coast.Job.LEVIATHAN:
		var a:=Vector2(123,499+sin(t*2)*8)
		square(tex("navigators"),3,a,123)
		meter(Rect2(a+Vector2(-42,54),Vector2(84,13)),run.coast.log.iceboat*.25,MINT)
