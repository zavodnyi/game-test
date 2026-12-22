extends "res://scripts/cliff_world.gd"
## Drawn silhouettes identify each region. Attack cues, hit circles and
## the short flash of an aimed hit stay identical across the campaign.
const TRIBES = preload("res://art/tribes.png")
const OUTLAWS = preload("res://art/outlaws.png")
const ENGINES = preload("res://art/engines.png")
const OUTLAW := {
	Foe.DRAGON:Rect2(0,0,496,512),Foe.QUEEN:Rect2(497,0,526,512),
	Foe.ANCHOR:Rect2(1024,0,512,512),Foe.STONE:Rect2(0,512,500,512),
	Foe.SAPPER:Rect2(504,512,519,512),Foe.ARCHER:Rect2(1024,512,512,512)}
const GADGETS := [
	Rect2(0,21,436,397),Rect2(447,0,395,416),Rect2(847,43,398,355),
	Rect2(9,448,410,343),Rect2(430,426,372,355),Rect2(814,482,430,244),
	Rect2(18,800,400,408),Rect2(449,810,291,395),Rect2(773,815,479,393)]
const CLANS := [0,2,1,0,0,1,3,2,3,2,2,2,3,1,1,0,3]
const MODULE := {Foe.DECOY:0,Foe.MIRROR:1,Foe.RUNE:2,Foe.WALL:4}

func _device(id: int,p: Vector2,w: float,angle:=0.,tint:=Color.WHITE):
	_sprite(ENGINES,GADGETS[id],p,w,angle,tint)

func _summit(canvas: Rect2,t: float,scene: int,light: Color):
	var lava := scene==Coast.Place.VOLCANO
	draw_texture_rect_region(CALDERA,canvas,Rect2(0,630 if lava else 2,1254,621),light)
	if not lava:
		_shimmer(t,scene)
		return
	for i in 45:
		var age := fposmod(t*(.13+.012*(i%7))+i*.263,1.)
		var p := Vector2(fposmod(i*193.7-165*age,2220)-460,762-age*595)
		jewel(p,2+1.6*sin(i+5*t),Color(GOLD,light.a*(1.-age)))
		draw_line(p,p+Vector2(4,11),Color(RED,light.a*.6*(1.-age)),1.6)

func _raider(e: Dictionary, w: float, tint: Color):
	var clan: int = CLANS[run.place()]
	var role: int = e.kind-Foe.RAIDER
	var p: Vector2 = e.p
	var a: float = sin(e.t*3.1+e.phase)*.07+.7*e.hit
	if e.kind==Foe.BEE:
		a+=.094*sin(e.t*19)
		draw_line(p+Vector2(w*.33,3),p+Vector2(w*.77,4),Color(GOLD,.47),4,true)
	elif e.kind==Foe.RAM:
		a*=.4
		if e.get("role","") in ["front","back"]:
			draw_dashed_line(p,run.muzzle(),Color(GOLD,.6),3,10)
	var frame := Rect2(role*313.5+2,clan*313.5+2,309,309)
	_sprite(TRIBES,frame,p+Vector2(45*e.hit,0),w*1.12,a,tint)
	if e.kind==Foe.SORCERER and e.casts<2 and e.cd<.65:
		jewel(p-Vector2(w*.34,0),20-17*e.cd,Color("ffa7ff"))

func _dial(p: Vector2, radius: float, left: float, tone: Color):
	draw_arc(p,radius,0,TAU,48,Color(INK,.83),8,true)
	draw_arc(p,radius,-PI*.5,TAU*clampf(left,.001,1.)-PI*.5,48,tone,5,true)

func _boss_veil(e: Dictionary):
	var p: Vector2 = e.p
	if e.shields==0:
		_dial(p,145,e.open/8.5,GOLD)
		return
	var tone := MINT if e.kind==Foe.DRAGON else GOLD
	draw_circle(p,149,Color(tone,.16))
	draw_arc(p,149,0,TAU,72,Color(tone,.67),5,true)
	for k in 3:
		var a := run.journey*1.33+k*TAU/3
		draw_arc(p,149,a,a+.58,22,PAPER,5,true)
	for i in 2:
		var q := p+Vector2((i-.5)*53,-139)
		draw_circle(q,25,DARK)
		if i<e.shields:
			if e.kind==Foe.QUEEN: trophy(13,q,50)
			else: _device(1,q,46)
		else:
			draw_arc(q,23,0,TAU,25,tone,2,true)

func _summit_enemy(e: Dictionary, tint: Color):
	var p: Vector2 = e.p
	var role: String = e.get("role","")
	var size: float = e.r*2.52
	var a: float = .076*sin(e.t*3)
	var other := Vector2(p.x,730-p.y)
	var left: float
	match e.kind:
		Foe.QUEEN,Foe.DRAGON:
			size=303
			a*=.5
			_boss_veil(e)
		Foe.ARCHER,Foe.DECOY:
			size=151
			if e.kind==Foe.ARCHER and e.cd-e.t<=.85:
				draw_dashed_line(p,run.ship(),Color(RED,.78),4,16,true)
				jewel(p-Vector2(66,0),13,GOLD)
		Foe.SAPPER:
			_dial(p,e.r+22,e.cd/3.45,GOLD if e.cd>1.3 else RED)
		Foe.STONE:
			a=-e.t*1.67
			if role=="slide":
				var start := Vector2(Run.Ravine.LINE,180)
				draw_dashed_line(start,start+Vector2(0,383),Color(DARK,.63),6,16)
				draw_dashed_line(start,start+Vector2(0,383),GOLD,3,16)
		Foe.ANCHOR:
			if e.has("base"):
				draw_line(p,e.base.p,DARK,10,true)
				draw_dashed_line(p,e.base.p,GOLD,5,11,true)
			if role=="tug":
				_device(5,other,148)
				draw_dashed_line(p,other,GOLD,4,8)
		Foe.RUNE,Foe.WALL:
			draw_line(Vector2(p.x,145),Vector2(p.x,575),Color(INK,.74),44)
			if e.left>1: _device(MODULE[e.kind],other,113,0.,Color(.49,.48,.56))
			draw_circle(p,66,Color(INK,.86))
			draw_arc(p,66,0,TAU,42,MINT,5,true)
			text(str(e.left),p.x,p.y-83,24,MINT,5)
		Foe.MIRROR:
			if role=="flame":
				left=e.cd/(2.75 if e.base.round==1 else 2.15)
				draw_line(e.base.p,p,Color(RED,.65),10,true)
				draw_dashed_line(p,run.ship(),Color(RED,.62),5,16,true)
				jewel(e.base.p.lerp(p,1.-left),17,GOLD)
				_dial(p,79,left,GOLD if left>.41 else RED)
			elif role=="bank":
				var wall := Vector2(1202,other.y)
				draw_dashed_line(p,wall,MINT,5,12,true)
				_device(4,wall,108)
	var center := p+Vector2(43*e.hit,0)
	if MODULE.has(e.kind):
		_device(MODULE[e.kind],center,size*.92,a,tint)
	else:
		_sprite(OUTLAWS,OUTLAW[e.kind],center,size,a,tint)
	if role=="gold":
		_device(3,p+Vector2(6,5),61,a)
	elif e.kind==Foe.MIRROR:
		jewel(p+Vector2.from_angle(e.t*3)*40,9+4*sin(11*e.t),PAPER)
	if e.get("sealed",false) and e.kind not in [Foe.DECOY,Foe.ARCHER]:
		for i in 4:
			var dir := Vector2.from_angle(PI*(i+.5)*.5)
			var at: Vector2 = p+dir*(e.r+15)
			draw_line(at-dir*7,at+dir*6,DARK,7)
			draw_line(at-dir*6,at+dir*5,PAPER,4)
	elif e.hp<e.max and e.kind not in Siege.BOSSES:
		meter(Rect2(p.x-38,p.y-e.r-27,76,15),float(e.hp)/e.max,RED)

func _route_marker(obj: Dictionary,t: float):
	var p: Vector2 = obj.p
	var other := Vector2(p.x,730-p.y)
	var tone := MINT
	match obj.kind:
		Coast.Event.INGOT:
			tone=GOLD
			_device(3,p,89,.1*sin(t*4))
		Coast.Event.RAFT:
			_device(5,p,133,.05*sin(t*4))
		Coast.Event.PENNANT:
			_device(6,other,101,.05*sin(t*5),Color(2.4,.13,.28))
			draw_arc(other,55,0,TAU,40,RED,4,true)
			text("×",other.x+36,other.y-38,35,RED,5)
			_device(6,p,103,.05*sin(t*5))
		Coast.Event.COVER:
			draw_line(Vector2(-280,other.y),other,Color(RED,.26),91)
			draw_dashed_line(Vector2(-280,other.y),other,RED,4,17)
			_device(8,other,143)
			trophy(15,p,100)
		Coast.Event.FUSE:
			tone=RED
			_device(7,p,89,.08*sin(t*7))
	draw_arc(p,56+3*sin(t*6),0,TAU,40,INK,10,true)
	draw_arc(p,56+3*sin(t*6),0,TAU,40,tone,5,true)

func _summit_effect(kind: String,p: Vector2,u: float) -> bool:
	match kind:
		"mirror","fracture":
			draw_arc(p,58+u*73,0,TAU,48,Color(MINT if kind=="mirror" else GOLD,1.-u),5,true)
			for k in 7:
				jewel(p+Vector2.from_angle(k*TAU/7)*(55+98*u),10*(1.-u),PAPER)
		"reflect","flame":
			var to := run.ship() if kind=="flame" else Vector2(1034,365)
			draw_line(p,to,Color(RED if kind=="flame" else MINT,pow(1-u,3)),28,true)
			draw_line(p,to,Color(PAPER,pow(1-u,4)),10,true)
		_: return false
	return true
