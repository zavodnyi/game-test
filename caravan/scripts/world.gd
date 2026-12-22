extends "res://scripts/paint.gd"

var run: Run
var sparks: Array[Dictionary] = []
var rumble := 0.0
const SCENERY := [OASIS, preload("res://art/cliffs.png"), preload("res://art/gates.png")]

func start(voyage: Run):
	run = voyage
	run.effect.connect(animate)
	sparks.clear()
	rumble = 0

func animate(kind: String, at: Vector2, amount: int):
	if kind == "hurt":
		rumble = 0.21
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
	draw_texture_rect(SCENERY[run.leg],Rect2(area.position-Vector2(12+scroll,12),bg),false)
	# Wind and flecks accelerate near the camera.
	for i in 116:
		var y := 213 + fmod(97.67*i, 485)
		var x := fposmod(i*173.7 - t*(53+y*0.36),2300) - 460
		var length := (i%7+1)*1.7 if i%4 else 36.0 + i%29
		var col := Color("ae502934") if i%3 else Color("fff5c768")
		draw_line(Vector2(x,y), Vector2(x+length,y-0.6), col, 1.0 + y*0.002)
	for i in 18:
		var x := fposmod(i*470.4 - t*323,2560)-590
		var p := Vector2(x, 653 + i%6*11)
		draw_line(p,p+Vector2(32+i%4*12, -1),Color("fff1be67"), 2.5)
		if run.leg == 2:
			jewel(Vector2(x,297+190*sin(i+t*0.9)), 3.0+1.6*sin(i+4*t), Color("fff38884"))

func _hover(p: Vector2, w: float, enemy: bool, phase: float):
	var sign_x := 1.0 if enemy else -1.0
	var foot := p + Vector2(0, w * 0.48)
	draw_set_transform(foot,0,Vector2(1,0.154))
	draw_circle(Vector2.ZERO,w*0.47,Color("703a3542"))
	draw_circle(Vector2.ZERO,w*0.34,Color("602d342a"))
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		var u := fposmod(i*0.243 + phase*1.72, 1.0)
		var dust := foot + Vector2(sign_x*w*(0.1+u*0.8),w*(sin(i*4.5)*.045 - u*u*0.11))
		draw_circle(dust,w*(.03+.048*u),Color(1.0,0.91,0.69,0.52*(1-u)))
	if not enemy:
		for i in 3:
			draw_circle(p + Vector2(w*.06,w*.37), w*(0.18-i*.045), Color(0.13,0.97,1,0.14))

func _convoy(t: float):
	var ship := run.ship()
	var end := ship
	for i in 1+run.cargo:
		var tow := Vector2(73-8*i, 282 - 32*run.cargo + 115*i + sin(1.55*t-i)*13)
		var w := 137.0 if i == 0 else 109.0
		draw_line(tow,end,Color("7b4636"),5)
		draw_line(tow,end,Color("ffcc70"),2)
		_hover(tow,w,false,t-i*0.1)
		unit(0,tow,w,0.055*sin(2.3*t+i))
		if i > 0:
			icon(5,tow+Vector2(-20,25),44)
		end = tow
	var kick := maxf(0.0,run.volley-run.reload+0.12)*63.0
	_hover(ship,271,false,t)
	unit(-1, ship - Vector2(kick,0), 271, sin(1.8*t)*0.036-kick*0.007,
		Color(1,.51,.42) if run.hull_time > 0.1 else Color.WHITE)
	if run.trigger:
		var dest := run.target()
		var dir := run.muzzle().direction_to(dest)
		for i in range(1,8):
			var q := run.muzzle().lerp(dest, i/8.0)
			draw_circle(q,2.4,Color("fffccdc9"))
		draw_line(dest+dir*31,dest+dir*46,PAPER,3)

func _enemy(e: Dictionary):
	var w: float = e.r*2.52
	var p: Vector2 = e.p
	var boss: bool = e.kind == Run.Foe.ADMIRAL
	var aggro: bool = boss or (e.kind == Run.Foe.SORCERER and e.casts < 2)
	_hover(p,w,true,e.t)
	if aggro and e.cd < 0.65:
		draw_line(p,run.ship(),Color("ab1f7237"),6)
		draw_circle(p+Vector2(-e.r*.76,0), 28.0-20.0*e.cd, Color("fdb5ffde"))
	var tint := Color("88eeff") if e.cold > 0 else Color.WHITE
	if e.hit > 0.04:
		tint = Color(1.7,1.35,1.1)
	unit(e.kind,p+Vector2(45*e.hit,0),w, sin(e.t*3.1+e.phase)*0.07 + 0.7*e.hit,tint)
	if not boss and (e.hp < e.max or e.kind == Run.Foe.RAM):
		meter(Rect2(p.x-37,p.y-w*0.5-11,74,15),float(e.hp)/e.max,RED)
	if e.kind == Run.Foe.BEE and p.x < 812:
		text("!",p.x,p.y-57,31,RED,6)

func _effects():
	for f in sparks:
		var u: float = f.age/f.life
		var p: Vector2 = f.p
		var flash := pow(1.0-u, 2)
		var tone := RED if f.type == "hurt" else MINT if f.type == "sun" else GOLD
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
		if f.value and f.type != "hit" and u < 0.88:
			var y := p.y - 43 - 74*u
			var coin: bool = f.type == "kill"
			text(("+" if coin else "−")+str(f.value),p.x,y,27,GOLD if coin else RED,6)
			if coin:
				icon(0,Vector2(p.x+36,y),27)

func _draw():
	if not run:
		return
	var t := run.journey
	_desert(t)
	_convoy(t)
	for e in run.foes:
		_enemy(e)
	if run.trigger:
		var dest := run.target()
		var r := 35.0 if run.lock.is_empty() or run.lock.hp <= 0 else float(run.lock.r)+9
		for i in 4:
			var a := PI*i*.5 + 0.45
			draw_arc(dest,r,a,a+.68,12,DARK,6,true)
			draw_arc(dest,r,a,a+.68,12,PAPER,3,true)
		draw_circle(dest,3,Color("fff7a2"))
	for ball in run.threats:
		draw_line(ball.p,ball.p-ball.v*0.15, Color("b82bf991"),16)
		draw_circle(ball.p,24, Color("991b9961"))
		draw_circle(ball.p,16, Color("762378"))
		draw_circle(ball.p,12, Color("f04fe8"))
		draw_circle(ball.p,7, Color("fff2fc"))
	for ball in run.shots:
		draw_line(ball.p,ball.p-ball.v*0.043,Color("ff7a0bcb"),14)
		draw_line(ball.p,ball.p-ball.v*0.038,Color("fff8a1"),6)
		draw_circle(ball.p,12,DARK)
		draw_circle(ball.p,9,Color("ff933f"))
		draw_circle(ball.p,6,PAPER)
	_effects()
	if run.hull_time > 0:
		draw_rect(bounds(), Color(1,0.05,0,0.42*run.hull_time))
