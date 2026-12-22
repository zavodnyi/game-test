extends "res://scripts/paint.gd"
## Shared coordinates for hit circles, artwork and the two moving hardpoints.
const Foe = Run.Foe
const Siege = Run.Siege
const BRIGADE = preload("res://art/brigade.png")
const TERRAIN := [preload("res://art/ridge.png"),preload("res://art/spire.png"),preload("res://art/forge.png")]
const ART := {Foe.GUARD:0,Foe.MORTAR:1,Foe.DART:2,Foe.ORE:3,Foe.CAGE:4,Foe.CRYSTAL:9,
	Foe.SCORPION:6,Foe.KEEP:7,Foe.NODE:9,Foe.GUN:8,Foe.MISSILE:10}
var run: Run

func _cliffs(canvas: Rect2, t: float, scene: int, light: Color):
	var biome := scene-Coast.Place.AQUEDUCT
	var sheet: Texture2D = TERRAIN[biome/2]
	var half := sheet.get_height()/2.0
	var tint := Color.WHITE
	if run.coast.risky:
		tint = Color(1.0,0.82,0.8)
	elif run.leg > 0 and run.coast.job in Coast.FORKS:
		tint = Color(.83,.94,1.0)
	draw_texture_rect_region(sheet,canvas,Rect2(0,half*(biome%2)+3,sheet.get_width(),half-6),tint*light)
	var water := scene in [Coast.Place.AQUEDUCT,Coast.Place.SHRINE]
	if water:
		_shimmer(t,scene)
	var tone: Color = [Color("cafff8"),GOLD,MINT,Color("ffd19b"),Color("c3f4ff"),Color("ff833f")][biome]
	for i in 64:
		var speed := 63.0 + 1.65*i
		var x := fposmod(197.41*i-t*speed,2400)-530
		var y := 282+fposmod(73.55*i,520)+sin(t*2+i)*6
		var at := Vector2(x,y)
		if water or scene == Coast.Place.CAVES:
			draw_line(at,at+Vector2(12+i%15,0),Color(tone,0.18),1.2)
		elif scene == Coast.Place.FOUNDRY or scene == Coast.Place.MINE:
			at.y = 755-fposmod(93*i+t*speed*0.81,603)
			draw_line(at,at+Vector2(4,4),Color(tone,.52),2.6)
		else:
			draw_line(at,at+Vector2(31+i%42,1),Color(tone,.23),2.0)
		if i%4==0:
			jewel(at,2.7+sin(t*3+i)*1.8,Color(tone,.8))
	# Out-of-focus rocks in the near plane slide faster than the horizon.
	if scene in [Coast.Place.MINE,Coast.Place.FOUNDRY,Coast.Place.WALL]:
		for i in 4:
			var x := fposmod(i*660.0-t*346,2640)-623
			gear(0,Vector2(x,bounds().end.y+78),245+20*sin(i),-.18,Color("6d3c65"))

func _shimmer(t: float, scene: int):
	var bright := Color("fff8e4") if scene != Coast.Place.FORT else Color("ffac73")
	for i in 45:
		var light := sin(i*14.1+t*3.1)
		var x := fposmod(i*130.7 - (t*67),2400)-520
		var y := 304 + fmod(97.67*i,417) + 4*light
		if light > .1:
			var at := Vector2(x,y)
			draw_line(at-Vector2(light*13,0),at+Vector2(light*13,0),Color(bright,light*.55),2.1)
			if i%2 == 0:
				jewel(at,4.6*light,Color(bright,light*.8))

func _connectors():
	for e in run.foes:
		var p: Vector2 = e.p
		if e.kind in Siege.PARTS:
			var tone := MINT if e.kind == Foe.NODE else GOLD
			draw_line(p,e.base.p,Color(DARK,.66),12,true)
			draw_line(p,e.base.p,Color(tone,.7),4,true)
			jewel(p.lerp(e.base.p,fposmod(e.t*1.35,1.0)),8,PAPER)
		elif e.kind == Foe.CAGE:
			var tip := Vector2(p.x+38*sin(e.t*2),bounds().position.y-1)
			draw_line(tip,p,DARK,6,true)
			draw_dashed_line(tip,p,GOLD,3,7,true)
		elif e.kind == Foe.CRYSTAL and e.top and e.pair.deadline == 0:
			for other in run.foes:
				if other.kind==Foe.CRYSTAL and not other.top and is_same(other.pair,e.pair):
					draw_line(p,other.p,Color("04294ed0"),8,true)
					draw_dashed_line(p,other.p,MINT,4,10,true)
					jewel(p.lerp(other.p,.5+.4*sin(3*run.journey)),9,PAPER)

func _cliff_enemy(e: Dictionary, tint: Color):
	var p: Vector2 = e.p
	var w: float = e.r*2.35
	var angle: float = sin(e.t*2.7+e.phase)*.055
	var tint_ring := GOLD
	var t := run.journey
	var shake := Vector2(57*e.hit,0)
	match e.kind:
		Foe.MISSILE:
			draw_line(p+Vector2(29,0),p+Vector2(99,0),Color("ff482f90"),13)
			angle = -.0011*e.vel.y
			w = 110
		Foe.CAGE:
			angle = .12*sin(e.t*2)
		Foe.ORE:
			angle = -t*.63
		Foe.DART:
			if e.dash>0:
				draw_line(p,p-e.vel*.12,Color("a7fffb9a"),15,true)
			angle += .14*sin(26*t)
		Foe.GUARD:
			if e.armor>0:
				draw_arc(p,69,2.07,4.21,36,Color("102d5c"),11,true)
				draw_arc(p,69,2.07,4.21,36,Color("7feeff"),6,true)
		Foe.MORTAR,Foe.GUN:
			if e.cd < .76:
				draw_dashed_line(p,run.ship(),Color("fc3b3877"),4,18,true)
				draw_circle(p-Vector2(36,8),40-e.cd*28,Color("fc3b3888"))
			if e.kind == Foe.MORTAR:
				draw_arc(p,78,-PI/2,-PI/2+TAU*(1.0-e.t/Siege.MORTAR_TIME),44,RED if e.t>6 else GOLD,4,true)
		Foe.CRYSTAL:
			tint_ring = MINT
			if e.pair.deadline > 0:
				var left := clampf((e.pair.deadline-run.journey)/Siege.LINK_TIME,0,1)
				draw_circle(p,66,Color("35185680"))
				draw_arc(p,66,-PI/2,-PI/2+TAU*left,44,PAPER if left>.35 else RED,8,true)
		Foe.SCORPION,Foe.KEEP:
			w = 319 if e.kind == Foe.KEEP else 295
			angle *= .38
			if Siege.protected(e):
				draw_circle(p,w*.54,Color("4aecff29"))
				draw_arc(p,w*.53,0,TAU,72,Color("70ffff99"),5,true)
				for i in 4:
					var a := i*PI*.5+t*.91
					draw_arc(p,w*.53,a,a+.63,24,Color("dcfffb"),4,true)
			if e.kind == Foe.KEEP:
				for i in 11:
					var u := fposmod(i*.182+t*.65,1.0)
					draw_circle(p+Vector2(58+72*u+15*sin(i),-83-70*u),9+u*13,Color(.16,.1,.23,(1-u)*.58))
	if e.kind in Siege.OBJECTS:
		draw_circle(p,e.r+11,Color("09254188"))
		draw_arc(p,e.r+9+3*sin(t*4.2),0,TAU,40,Color(tint_ring,.87),3,true)
	if e.kind in [Foe.GUARD,Foe.MORTAR,Foe.DART]:
		var place := run.place()
		var deep := place in [Coast.Place.MINE,Coast.Place.FOUNDRY,Coast.Place.CAVES,Coast.Place.VOLCANO,Coast.Place.FORT]
		_sprite(BRIGADE,Rect2(512*ART[e.kind],512 if deep else 0,512,512),p+shake,w*1.12,angle,tint)
	else:
		scarlet(ART[e.kind],p+shake,w,angle,tint)
	if e.kind == Foe.KEEP and not Siege.protected(e):
		draw_circle(p,80+sin(t*7)*4,Color("ff75004f"))
		scarlet(11,p+shake,125+9*sin(t*7))
		draw_arc(p,76,-PI/2,-PI/2+TAU*e.open/Siege.BOILER_TIME,48,GOLD,7,true)
	if e.get("sealed",false):
		# A broken crosshair on a fresh target indicates a direct shot is needed.
		for i in 4:
			var a := PI*i*.5
			var offset := Vector2.from_angle(a)
			var at: Vector2 = p + offset*(e.r+16+sin(t*5)*3)
			draw_line(at-offset*8,at+offset*7,DARK,7)
			draw_line(at-offset*7,at+offset*6,PAPER,4)
	elif e.kind not in Siege.BOSSES and (e.hp < e.max or e.kind in Siege.PARTS):
		meter(Rect2(p.x-38,p.y-e.r-27,76,15),float(e.hp)/e.max,RED)

func _trap(attack: String, p: Vector2, origin: Vector2):
	var laser := attack=="Луч"
	var tone := Color("ff5026") if laser else Color("3bd79b")
	var pulse := absf(sin(run.journey*10))
	if run.hook.windup > 0 and not run.hook.has("lure"):
		draw_rect(Rect2(bounds().position.x,p.y-55,p.x-bounds().position.x,110),Color(tone,.15+.17*pulse))
		for y in [-55,55]:
			draw_dashed_line(Vector2(bounds().position.x,p.y+y),p+Vector2(0,y),tone,4,20)
		text(attack.to_upper()+"!",605,p.y,31,PAPER,6,SANS,Color("951829"))
	if laser:
		draw_circle(p,23+12*pulse,Color(tone,.67))
		draw_circle(p,12+6*pulse,PAPER)
	else:
		draw_line(p,origin,DARK,13,true)
		draw_dashed_line(p,origin,tone,8,7,true)
		scarlet(9,p,82,-PI*.5)

func _special_effect(kind: String,p: Vector2,u: float) -> bool:
	match kind:
		"counter":
			text("Рикошет!",p.x,p.y-40-54*u,24,Color(MINT,1-u*u),5)
			draw_arc(p,24+96*u,0,TAU,32,Color(MINT,1-u),5,true)
		"beam":
			draw_line(Vector2(bounds().position.x,p.y),Vector2(1005,p.y),Color(RED,pow(1-u,5)),96)
			draw_line(Vector2(bounds().position.x,p.y),Vector2(1005,p.y),Color(PAPER,pow(1-u,6)),33)
		"free","ore","pair","exposed","link":
			var words := {"free":"Спасён!", "ore":"Руда +1","pair":"Пара +1", "exposed":"Открыто!", "link":"Ещё один!"}
			if kind == "free":
				scarlet(5,p+Vector2(-94*u,-80*u),105,.1*u,Color(1,1,1,1-u*u))
			elif kind == "ore":
				draw_arc(p,70+155*(1-pow(1-u,4)),0,TAU,50,Color(GOLD,pow(1-u,2)),7,true)
			text(words[kind],p.x,p.y-68-u*44,25,Color(PAPER,1-u*u),5)
		"shell":
			draw_arc(p,115+68*u,0,TAU,48,Color(MINT,1-u),8,true)
		"unlock","shatter":
			for j in 8:
				var dir := Vector2.from_angle(PI*.25*j)
				jewel(p+dir*(47+99*u),8*(1-u),Color(MINT,1-u))
		_: return false
	return true
