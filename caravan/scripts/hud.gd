extends "res://scripts/panels.gd"

const Profile = preload("res://scripts/profile.gd")
const ARENA = preload("res://art/arena.png")
const ISLANDS = preload("res://art/islands.png")
const SAIL := Color("f5ac30")
const SEA := Color("097a7c")
const LIGHT_BLUE := Color("ace0dd")
const LAMP := Color("ffdfa0")
const LIGHT_INK := Color("314363")
const SUN_BUTTON := Vector2(1168,587)
const DODGE_ZONE := Rect2(31,548,280,136)
const STOPS := [Vector2(165,399), Vector2(342,251), Vector2(537,403),
		Vector2(727,200), Vector2(910,393), Vector2(1100,223)]
const CRAGS := [Vector2(146,410), Vector2(322,229), Vector2(532,392),
	Vector2(773,211), Vector2(949,404), Vector2(1122,199)]
const ACTION_ART := {"chart":Badge.MAP,"start":Badge.HELM,"yard":Badge.ANVIL,"sail":Badge.SWORDS}
enum Page { HOME, HELP, SAIL, STOP, PAUSE, TALLY, YARD, CONFIRM, CHART, ESCORT, FORK, ARSENAL, LOG, SKINS, REPLACE, INDEX }
var dock_from := Page.HOME
var trial_gun := 0
var selected := 0
var first_award := 0
var page := Page.HOME
var captain := Profile.new()
var trip: Run
var phase_time := 0.0
var targets := {}
var pressed := {}
var pending := -1
var timer := 0.0
var toast := ""
var toast_time := 0.0
var bonus := 0
var ad_wait := false
var demo := false
var practice := false
var trial_wing := 0
var scarlet_help := false
var awarded := false
var ad_available := false
var storm := false

func zone(action: String, rect: Rect2):
	targets[action] = rect

func button(action: String, title: String, x: float, y: float, width: float, h := 76.0, bg := SEA, px := 29):
	var rect := Rect2(x-width/2,y-h/2,width,h)
	var with_icon := action in ACTION_ART and (page == Page.HOME or action == "sail")
	var touch := rect.grow(3)
	if with_icon:
		touch = touch.grow_side(SIDE_LEFT,h*.52-9)
	zone(action,touch)
	var down := pressed.values().has(action)
	var bright := bg == SAIL
	var style := Finish.AMBER if bright else Finish.LAGOON if bg == SEA else Finish.NAVY
	if down:
		rect.position.y += 4
		y += 4
	var tone := Color("988d93") if bg == LIGHT_INK else Color.WHITE
	if not down:
		trim(Rect2(rect.position+Vector2(0,5),rect.size),style,Color("200e17ca"))
	trim(rect,style,tone * (0.79 if down else 1.0))
	var inset := h*(0.62 if style != Finish.NAVY else 0.53)
	if with_icon:
		var at := Vector2(rect.position.x+9,y)
		badge(ACTION_ART[action],at,h*1.04)
		x += 8
	px = fitted(title,px,width-inset*2-(16 if with_icon else 0))
	text(title,x,y-1,px,Color("482124") if bright else PAPER,0 if bright else 4)

func circle_button(key: String, at: Vector2, symbol: Badge):
	zone(key,Rect2(at-Vector2(39,39),Vector2(78,78)))
	var down := pressed.values().has(key)
	badge(symbol,at+Vector2(0,3 if down else 0),65 if down else 72)

func _wallet(x: float, y: float, amount: int):
	trim(Rect2(x-84,y-27,175,54),Finish.PLAQUE)
	icon(0,Vector2(x-62,y),54)
	text(str(amount),x+9,y,fitted(str(amount),24,103),GOLD)

func _settings(x: float,y: float):
	circle_button("music", Vector2(x,y),Badge.MUSIC if captain.music else Badge.SILENCE)
	circle_button("audio", Vector2(x+86,y),Badge.SOUND if captain.sound else Badge.MUTE)

func _logo():
	var x := 267.0
	for i in [-1,1]:
		var a := Vector2(x+i*46,167)
		var b := Vector2(x+i*148,167)
		draw_line(a,b, LAMP,3,true)
		jewel(b,6,GOLD)
	icon(7,Vector2(x,167+sin(timer*1.6)*3),89)
	for i in 2:
		var s := ["КАРАВАН","СОЛНЦА"][i] as String
		var y := 260.0+79*i
		var size := 92 if i == 0 else 96
		text(s,x,y+6,size,Color("993a1b"),14,SERIF)
		text(s,x,y,size,Color("ffcc54") if i else PAPER,6,SERIF,Color("693119"))
	for d in [-1,1]:
		draw_line(Vector2(x+d*20,401),Vector2(x+d*130,401),Color("d79d49"),2)
	jewel(Vector2(x,401),8,GOLD)

func _home():
	background(COVER)
	var x := 267.0
	_logo()
	button("chart","Кампания",x,472,368,80,SAIL,34)
	button("start","Рейс в бурю" if storm else "Большой рейс",x,568,338,70,SEA,27)
	button("yard","Верфь",x,653,275,65,BASE,26)
	_settings(64,58)
	circle_button("help",Vector2(236,58),Badge.HELP)
	_wallet(1160,54,captain.wallet)
	if demo:
		button("practice","Проба 0.4",1130,136,208,60,BASE,24)
	circle_button("log", Vector2(967,57), Badge.BOOK)
	if not captain.camp.is_empty():
		button("continue","С привала  •  "+Coast.number(captain.camp.job),721,56,238,63,SAIL,23)
	if captain.wins:
		button("difficulty","Обычный рейс" if storm else "Буря  +180",464,56,238,60,BASE,22)
	if captain.runs:
		trim(Rect2(865,638,389,57),Finish.PLAQUE)
		var line := "Доставок  %d    •    Рекорд  %d" % [captain.wins,captain.best]
		text(line,1059,666,fitted(line,21,315),PAPER)

func _marker(at: Vector2, i: int, unlocked: bool):
	var focus := i == selected
	var boss := i in [Coast.Job.CORSAIR,Coast.Job.STING,Coast.Job.KEEP]
	var key := "job%d"%i
	var down := pressed.values().has(key)
	var size := (117.0 if boss else 103.0) + (15.0 if focus else 0.0)
	var pos := at + Vector2(0,3 if down else 0)
	var diameter := size - (6 if down else 0)
	var tint := Color.WHITE if unlocked else Color("a8a5ba")
	medallion(i,pos+Vector2(0,5),diameter+5,Color("1d142be0"))
	if focus:
		draw_circle(pos,diameter*.5+7+3*sin(timer*4),Color("fff9af99"),true,-1,true)
		draw_arc(pos,diameter*.5+3,0,TAU,64,PAPER,4,true)
	medallion(i,pos,diameter,tint)
	var num := pos + Vector2(-.37,-.34)*diameter
	badge(Badge.DIAL,num,45)
	text(Coast.number(i),num.x,num.y,20,PAPER,2)
	if focus and unlocked:
		badge(Badge.ARROW,pos+Vector2(0,-diameter*.5-19+sin(timer*4)*4),42)
	if not unlocked:
		badge(Badge.LOCK,pos+Vector2(.33,.31)*diameter,46)
	elif not practice and (captain.stars[i] or focus):
		var star_pos := pos+Vector2(0,diameter*.44)
		trim(Rect2(star_pos-Vector2(66,19),Vector2(132,47)),Finish.RIBBON)
		stars(star_pos+Vector2(0,1),captain.stars[i],31)
	zone(key,Rect2(at-Vector2(72,73),Vector2(144,157)))

func _chart():
	var region := Coast.sheet(selected)
	var jobs: Array = Coast.PAGES[region]
	var cliffs := Coast.cliffs(selected)
	if region==4:
		draw_texture_rect(ARENA,bounds(),false)
	elif region==0 or cliffs:
		draw_texture_rect(SCARLET if cliffs else CHART,bounds(),false)
	else:
		draw_texture_rect_region(ISLANDS,bounds(),Rect2(0,1 if region==1 else 667,1182,660))
	for j in 17:
		var light := sin(2.5*timer+j*4.4)
		var here := Vector2(1126+fmod(j*123.7,145.0),399+fmod(j*58.1,100))
		if light > 0:
			jewel(here,light*4.8,Color(PAPER,light))
	var open := practice or captain.available(selected)
	var pos: Array[Vector2] = []
	var points: Array = CRAGS if cliffs else STOPS
	if region==3:
		points = [Vector2(168,313),Vector2.ZERO,Vector2(470,284),Vector2(806,331),Vector2.ZERO,Vector2(1101,274)]
	elif region==4:
		points = [Vector2(243,351),Vector2.ZERO,Vector2.ZERO,Vector2(643,245),Vector2.ZERO,Vector2(1045,347)]
	for j in jobs.size():
		var v: Vector2 = points[roundi(j*5.0/(jobs.size()-1))]
		var at: Vector2 = bounds().position+v*get_viewport_rect().size/Vector2(1280,720)
		pos.append(Vector2(at.x,clampf(at.y,222,402)))
	for i in range(1,pos.size() if region<3 else 1):
		var a := pos[i-1]
		var b := pos[i]
		var n := maxi(2,roundi(a.distance_to(b)/21.0))
		for j in range(1,n):
			var t := float(j)/n
			var dot := a.lerp(b,t)+Vector2(0,29*sin(PI*t))
			draw_circle(dot,5.5,Color("422330da"),true,-1,true)
			draw_circle(dot,3.8,GOLD if practice or captain.available(jobs[i]) else Color("decbb9"),true,-1,true)
	for i in pos.size():
		_marker(pos[i],jobs[i],practice or captain.available(jobs[i]))
	zone("home",Rect2(24,16,81,81))
	badge(Badge.DIAL,Vector2(65,57),76)
	supply(0,Vector2(65,55),66)
	_wallet(1150,55,captain.wallet)
	panel(Rect2(349,14,582,87),Finish.PLAQUE)
	text(Coast.PAGE_NAMES[region],561,56,32,PAPER,0,SERIF)
	badge(Badge.MAP,Vector2(386,56),52)
	zone("index",Rect2(352,14,574,85))
	circle_button("previous",Vector2(165,56),Badge.BACK)
	zone("region",Rect2(262,17,78,78))
	_sprite(BADGES,GLYPHS[Badge.BACK],Vector2(301,56),72,PI,Color.WHITE)
	text("%d/%d"%[region+1,Coast.PAGES.size()],233,56,18,PAPER,4)
	circle_button("log",Vector2(983,56),Badge.BOOK)
	if practice:
		text("ПРОБА",815,57,26,GOLD)
	else:
		badge(Badge.STAR,Vector2(769,57),39)
		text("%d / %d"%[captain.total_stars(),Coast.COUNT*3],834,57,21,GOLD)
	var award: int = Coast.FIRST_CLEAR[selected]
	panel(Rect2(40,501,1200,195))
	text(Coast.LABELS[selected],335,546,34,GOLD)
	text(Coast.TASKS[selected],335,599,fitted(Coast.TASKS[selected],24,501))
	var special: String = Coast.MASTERY[selected]
	badge(Badge.STAR,Vector2(335-SANS.get_string_size(special,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x*.5-12,649),26)
	text(special,346,649,20,LIGHT_BLUE)
	var wing := trial_wing if practice else captain.wing
	var gun := trial_gun if practice else captain.gun
	var fixed := selected in Coast.KITS
	if fixed:
		gun=Coast.KITS[selected]
		wing=Coast.Ally.SHIELD
	for k in 2:
		var y := 558+79*k
		var r := Rect2(615,y-36,275,72)
		var key := "escort" if k else "arsenal"
		trim(r,Finish.LAGOON if k else Finish.NAVY)
		if k: crew(wing,Vector2(666,y),78)
		else: weapon(gun,Vector2(666,y),78)
		text((Coast.CREW[wing] if k else Profile.ARMS[gun])+("" if fixed else "  ›"),786,y,21,PAPER)
		if not fixed:
			zone(key,r)
	if fixed:
		text("Заданный комплект",1055,556,19,MINT)
	elif practice:
		text("Без наград",1055,556,24,MINT)
	elif captain.stars[selected]:
		stars(Vector2(1056,561),captain.stars[selected],42)
	else:
		icon(0,Vector2(949,558),36)
		text("+%d за победу"%award,1072,558,23,GOLD)
	if not open:
		button("current","К заданию "+Coast.number(Coast.SIDE.get(selected,captain.unlocked())),1055,626,251,72,SEA,24)
	else:
		button("sail","В бой" if practice else "В путь",1055,626,250,72,SAIL,31)

func _escort():
	draw_texture_rect(SCARLET if Coast.cliffs(selected) else CHART,bounds(),false)
	veil()
	circle_button("chart",Vector2(65,57),Badge.BACK)
	text("Корабль сопровождения",640,76,57,GOLD,7,SERIF)
	text("Выбери помощника на этот рейс",640,138,25,PAPER,4)
	for i in 3:
		var x := 264+376*i
		var active := i == (trial_wing if practice else captain.wing)
		var rect := Rect2(x-173,188,346,455)
		panel(rect,Finish.JADE_PANEL if active else Finish.INK_PANEL)
		crew(i,Vector2(x,304+sin(timer*2+i)*5),196)
		text(Coast.CREW[i],x,432,32,GOLD)
		var lines: Array = Coast.PERKS[i]
		text(lines[0],x,481,22)
		text(lines[1],x,515,20,LIGHT_BLUE)
		var key := "wing%d"%i
		button(key,"В строю" if active else "Выбрать",x,582,218,63,SEA if active else SAIL,24)
		zone(key,rect)

func veil():
	draw_rect(bounds(),Color("0a1429b5"))

func _workshop():
	background(COVER)
	veil()
	_wallet(1150,53,captain.wallet)
	circle_button("home",Vector2(68,58),Badge.BACK)
	text("Верфь",640,76,71,GOLD,8,SERIF)
	button("arsenal","Орудия",425,147,202,59,SEA,23)
	button("log","Журнал",640,147,202,59,BASE,23)
	button("skins","Облики",855,147,202,59,BASE,23)
	for i in 3:
		var part: Array = Profile.PARTS[i]
		var rank: int = captain.levels[i]
		var x := 281 + i * 359
		panel(Rect2(x-162,199,324,418))
		icon(part[2], Vector2(x,294),141)
		text(part[0],x,401,32,GOLD)
		text(part[1],x,449,22)
		for j in 5:
			badge(Badge.STAR,Vector2(x-68+j*34,494),29,Color.WHITE if j < rank else EMPTY_STAR)
		if rank < Profile.LIMIT:
			var price: int = Profile.COSTS[rank]
			button("upgrade%d"%i,"   "+str(price),x,555,218,65,SAIL if captain.wallet >= price else LIGHT_INK,26)
			icon(0,Vector2(x-57,555),37)
		else:
			text("Максимум",x,557,24,MINT)
	if page == Page.CONFIRM:
		veil()
		targets.clear()
		panel(Rect2(326,159,628,402))
		var price: int = Profile.COSTS[captain.levels[pending]]
		text("Улучшить корабль?",640,230,46,GOLD,0,SERIF)
		text(Profile.PARTS[pending][0]+"   •   "+Profile.PARTS[pending][1],640,302,26)
		text("Цена  %d     Остаток  %d" % [price,captain.wallet-price],640,371,24,LIGHT_BLUE)
		button("cancel","Отмена",503,476,223,70)
		button("buy","Купить",777,476,223,70,SAIL)

func _help():
	background(COVER)
	veil()
	panel(Rect2(194,64,892,594))
	text("Алые скалы" if scarlet_help else "Как играть",640,132,52,GOLD,0,SERIF)
	var guides := [
		[1,"Коснись врага или задержи на нём прицел.","Золотой прицел даёт очередь. После рывка целься снова."],
		[7,"Сбивай фиолетовые заряды ядрами.","Зарядил солнце? Коснись его для вспышки."],
		[3,"Мина или крюк? Жми «Уворот» слева внизу.","Успей до конца шкалы. Стрельбу можно продолжать."],
		[5,"Наводи прицел на кольца, фляги и огни.","Через отмеченные ворота караван пройдёт сам."]]
	if scarlet_help:
		guides = [
			[4,"Белая метка требует прицельного выстрела.","Сломай замок клетки или разбей золотую жилу."],
			[10,"Целься в ракету, чтобы вернуть её врагу.","Вспышка уничтожает ракеты без ответного удара."],
			[9,"Разбей оба кристалла с разницей до 4 секунд.","Каждая пара даёт ещё 24% заряда солнца."],
			[7,"Сбей обереги скорпиона или пушки крепости.","Ударь по открытой цели. Жми «Уворот» по сигналу."]]
	for i in guides.size():
		var y := 202+i*93
		if scarlet_help:
			scarlet(guides[i][0],Vector2(284,y+9),84)
		else:
			icon(guides[i][0],Vector2(284,y+9),68)
		text(guides[i][1],689,y-9,24)
		text(guides[i][2],689,y+25,22,LIGHT_BLUE)
	button("guide","К управлению" if scarlet_help else "Алые скалы",471,594,299,65,SEA,24)
	button("home","Понятно",804,594,286,65,SAIL)

func _response():
	if not trip.danger.is_empty():
		var rect := DODGE_ZONE.grow(-9)
		var ready := trip.can_dodge()
		var tone := GOLD if ready else MINT
		var centre := rect.get_center()
		var danger_name: String = "МИНА" if trip.hook.is_empty() else trip.hook.get("attack","Крюк").to_upper()
		var fraction := clampf(trip.remaining / trip.window,0,1)
		panel(rect,Finish.DANGER if ready else Finish.JADE_PANEL)
		text(danger_name if ready else "МАНЁВР",centre.x,centre.y-34,18,tone,2)
		text("УВОРОТ" if ready else "УСПЕЛИ!",centre.x,centre.y-1,33,PAPER,4)
		for d in [-1,1]:
			var x: float = centre.x+d*(92+5*sin(timer*17))
			var v := Vector2(x,centre.y)
			draw_polyline(PackedVector2Array([v+Vector2(d*10,-12),v,v+Vector2(d*10,12)]),tone,5,true)
		meter(Rect2(rect.position.x+22,centre.y+25,rect.size.x-44,18),fraction if ready else 1.0,tone)
		return
	if trip.coast:
		trim(Rect2(48,609,258,73),Finish.NAVY)
		crew(trip.wing,Vector2(92,642),65)
		text(Coast.CREW[trip.wing],201,635,19)
		var cycle: float = [1.48,16,10][trip.wing]
		meter(Rect2(136,651,129,15),1.0-trip.wing_timer/cycle,MINT)

func _hud():
	trim(Rect2(46,27,269,60),Finish.NAVY)
	icon(3,Vector2(64,60),77)
	var hp_fraction := float(trip.hp)/trip.max_hp
	var tone := RED if hp_fraction <= 0.3 else GOLD if hp_fraction < 0.6 else Color("21c994")
	meter(Rect2(100,39,194,36),hp_fraction,tone)
	if trip.loss_time > 0.0:
		# Hold the lost segment briefly and ease it away behind the current HP.
		var w := 186.0 * minf(trip.lost_hp,trip.max_hp-trip.hp) / trip.max_hp
		w *= smoothstep(0.0,0.65,trip.loss_time)
		if w > 1:
			draw_rect(Rect2(104+186*hp_fraction,43,w,28),Color("ff693d"))
		text("−%d" % trip.lost_hp,352,56,30,Color(PAPER,minf(1,trip.loss_time*4)),7,SANS,Color("921b24"))
	text("%d / %d" % [trip.hp,trip.max_hp],196,56,22,PAPER,4)
	trim(Rect2(395,17,490,75),Finish.PLAQUE)
	text("%d / %d   •   %s"%[trip.leg+1,trip.legs(),trip.title()],640,45,24)
	var span := 414.0/trip.legs()
	for i in trip.legs():
		var x := 441+i*span
		var f := 1.0 if i<trip.leg else trip.progress() if i==trip.leg else 0.0
		box(Rect2(x,68,span-14,7),Color("47566b"),4)
		if f > 0.01:
			box(Rect2(x,68,(span-14)*f,7),GOLD,4)
	if practice:
		trim(Rect2(944,28,194,54),Finish.NAVY)
		text("Испытание" if trip.coast.job in Coast.KITS else "Проба • ур. 2",1041,55,20,GOLD)
	else:
		_wallet(1044,55,trip.gold)
	circle_button("pause", Vector2(1197,56),Badge.PAUSE)
	_response()
	var ready := trip.charge == Run.SUN_MAX
	zone("sun",Rect2(SUN_BUTTON - Vector2(69,69),Vector2(138,138)))
	badge(Badge.DIAL,SUN_BUTTON,140)
	draw_arc(SUN_BUTTON,51,-PI/2,-PI/2+TAU*(trip.charge/100.0),60,GOLD if ready else MINT,8,true)
	icon(7,SUN_BUTTON,95+7*sin(timer*5) if ready else 81,Color.WHITE if ready else Color("a29992"))
	if not ready:
		text("%d%%"%trip.charge,SUN_BUTTON.x,SUN_BUTTON.y,26,PAPER,7)
	text("Вспышка",SUN_BUTTON.x,670,21,PAPER,5)
	var boss := false
	for e in trip.foes:
		if e.kind in Run.Siege.BOSSES:
			boss = true
			trim(Rect2(395,96,490,52),Finish.NAVY)
			meter(Rect2(428,105,429,34),float(e.hp)/e.max,Color("cf3b56"))
			if trip.coast:
				medallion(trip.coast.job,Vector2(411,122),61)
			var title: String = Run.Siege.TITLES[e.kind]
			var line := "%s  •  %d"%[title,e.hp]
			if e.has("escape"):
				line += "  •  %d с"%ceili(e.escape)
			text(line,645,122,fitted(line,20,398),RED.lightened(.5) if e.get("escape",70)<12 else PAPER,4)
	if trip.coast and not boss:
		var done: bool = trip.coast.mastered() if trip.coast.job in [0,3,5,8,11] else trip.coast.success()
		trim(Rect2(484,95,312,48),Finish.NAVY)
		text(trip.coast.counter(),640,119,fitted(trip.coast.counter(),21,254),MINT if done else GOLD,2)
		if trip.coast.job==Coast.Job.CLOCK:
			supply(8,Vector2(489,116),59)
		if trip.coast.job==Coast.Job.RANGE:
			for n in range(9-trip.bolts):
				jewel(Vector2(554+n*21.5,145),6,GOLD)
	var encounter := _siege_tip()
	if trip.can_dodge():
		if trip.knot()!=Vector2.ZERO:
			_hint("Бей в узел! Верни крюк Корсару")
		elif trip.coast and trip.coast.job < 2:
			_hint("Жми «Уворот» слева, пока горит шкала")
	elif encounter:
		_hint(encounter)
	elif trip.gun==1 and trip.leg==0 and trip.time<4:
		_hint("Держи до звона и отпусти, чтобы выпустить болт")
	elif boss and trip.reacquire > 0:
		_hint("Босс сменил курс! Наведи прицел снова")
	elif trip.leg == 0 and trip.time < 5:
		var hint := "Для очереди задержи прицел на враге"
		if trip.coast:
			hint = Coast.HINTS[trip.coast.job]
		_hint(hint)
	elif trip.leg == 0 and trip.time < 10 and trip.coast and Coast.cliffs(trip.coast.job):
		_hint("Белые метки? Сначала наведи прицел точно на цель")
	elif trip.leg == 0 and trip.time < 10 and (not trip.coast or trip.coast.job==0):
		_hint("Сбивай фиолетовые заряды, чтобы зарядить солнце")
	elif trip.trigger and trip.settling <= 0 and not trip.aimed() and trip.foes.size() and trip.leg==0 and trip.time<20:
		_hint("Переведи прицел на врага для новой очереди")
	elif ready and trip.leg == 0 and trip.time < 19:
		_hint("Вспышка поражает всех врагов")
	elif trip.leg > 0 and trip.time < 2.5:
		if trip.coast and trip.coast.job in Coast.FORKS:
			_hint(trip.coast.fork_title() + ("  •  +%d за победу"%Coast.RISK_BONUS if trip.coast.risky else "  •  Ремонт"))
			return
		_hint("Пиратов больше  •  Груз +%d" % (trip.cargo * Run.FREIGHT_VALUE) if trip.cargo else "Пираты приближаются")

func _siege_tip() -> String:
	if not trip.coast:
		return ""
	if not Coast.cliffs(trip.coast.job):
		return Run.Dispatch.hint(trip)
	for e in trip.foes:
		if e.kind == Run.Foe.CRYSTAL and e.pair.deadline > 0:
			return "Второй кристалл!  %.1f с" % maxf(0,e.pair.deadline-trip.journey)
		if e.get("escape",70) < 12:
			return "До ухода босса  %d с!  "%ceili(e.escape) + ("Пробей защиту" if e.shields else "Бей по цели")
		if e.kind == Run.Foe.SCORPION:
			return "Разбей обереги щита  •  Осталось %d" % e.shields if e.shields else "Щит снят! Стреляй по скорпиону"
		if e.kind == Run.Foe.KEEP:
			if e.shields:
				return "Сбей обе пушки  •  Осталось %d" % e.shields
			return "Бей в котёл!  %.1f с   •   Открытие %d" % [e.open,trip.coast.openings]
	return ""

func _hint(s: String):
	var w := SANS.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x + 59
	w = minf(w+18,752.0)
	trim(Rect2(640-w*.5,622,w,59),Finish.PLAQUE)
	text(s,640,651,fitted(s,22,w-72))

func _camp():
	veil()
	text("Привал",640,77,69,GOLD,8,SERIF)
	if trip.coast and not practice:
		button("home","В порт",1140,58,203,62,BASE,24)
		text("Рейс сохранён" if not captain.camp.is_empty() else "",1140,112,18,MINT,4)
	text("Выбери одно усиление или возьми груз до конца пути" if not practice else "Пробный бой  •  Уровень всех улучшений 2",640,148,26,PAPER,4)
	for i in 3:
		var x := 288 + 352*i
		var id := trip.offers[i]
		var m: Array = Run.MODS[id]
		var r := Rect2(x-156,202,312,406)
		var rich := id == Run.Mod.FREIGHT
		var key := "pick%d"%i
		panel(r,Finish.JADE_PANEL if rich else Finish.INK_PANEL)
		icon(m[2],Vector2(x,302+4*sin(phase_time*3+i)),142)
		text(m[0],x,406,29,GOLD if rich else MINT)
		text(m[1].split("\n")[0],x,457,22)
		text(m[1].split("\n")[1],x,489,22)
		button(key,"Рискнуть" if rich else "Выбрать",x,551,215,62,SAIL if rich else SEA,25)
		zone(key,r)
	var onward: String = Coast.TASKS[trip.coast.job] if trip.coast else "Впереди  •  "+Run.NAMES[trip.leg+1]
	if trip.coast and trip.coast.job==Coast.Job.WATER:
		var reserve := trip.coast.found
		text("Вода  %d / 5    •    Корпус  %d / %d"%[reserve,trip.hp,trip.max_hp],402,656,24,PAPER,5)
		if trip.hp<trip.max_hp and reserve>=2 and not trip.coast.log.mended:
			button("water","2 фляги за ремонт +35",916,655,403,62,SEA,22)
		else:
			text("Доставь не меньше пяти фляг",916,655,21,GOLD,4)
	else:
		text(onward,640,664,24,PAPER,5)

func _fork():
	veil()
	circle_button("camp",Vector2(65,57),Badge.BACK)
	text("Развилка",640,78,63,GOLD,7,SERIF)
	text("Выбрано  •  "+Run.MODS[pending][0],640,145,24,PAPER,4)
	for side in 2:
		var data: Array = Coast.FORKS[trip.coast.job][side]
		var x := 386+508*side
		var r := Rect2(x-227,184,454,442)
		panel(r,Finish.INK_PANEL if side else Finish.JADE_PANEL)
		if side == 0:
			crew(2,Vector2(x,275+sin(timer*2)*4),161)
		else:
			scarlet(data[3],Vector2(x,275+sin(timer*2)*4),154)
		text(data[0],x,377,33,GOLD if side else MINT)
		text(data[1],x,420,22,PAPER)
		text(data[2],x,452,22,PAPER)
		text("+%d монет за победу"%Coast.RISK_BONUS if side else "Стальной ствол" if trip.coast.job==Coast.Job.SILK else "Ремонт до %d ед."%Coast.DETOUR_HEAL,x,498,23,GOLD if side else MINT)
		var key := "assault" if side else "detour"
		button(key,"Рискнуть" if side else "Выбрать",x,564,255,66,SAIL if side else SEA,25)
		zone(key,r)
	text("Прочность  %d / %d"%[trip.hp,trip.max_hp],640,674,23,PAPER,4)

func _pause():
	veil()
	panel(Rect2(387,114,506,499))
	text("Пауза",640,190,57,GOLD,0,SERIF)
	_settings(597,291)
	button("resume","Продолжить",640,407,358,79,SAIL)
	button("quit","Завершить рейс",640,504,358,68,SEA,26)
	if not captain.camp.is_empty() and trip.coast and trip.coast.job not in Coast.KITS and not practice:
		button("home","В порт с привала",640,574,329,56,BASE,22)

func _result():
	veil()
	var won := trip.phase == Run.Phase.DELIVERED
	panel(Rect2(291,50,698,621))
	if trip.coast:
		_story_result(won)
		return
	icon(5 if won else 2,Vector2(640,146),135)
	text("Караван прибыл!" if won else "Рейс окончен",640,257,51,GOLD,0,SERIF)
	text("Пиратов побеждено  %d    •    Участок  %d / 3" % [trip.defeated,trip.leg+1],640,323,23)
	if trip.cargo:
		text(("Включая груз на %d монет" % (trip.cargo * Run.FREIGHT_VALUE)) if won else "Дополнительный груз потерян",640,365,22,LIGHT_BLUE)
	elif won and captain.wins == 1:
		text("В порту открыт сложный рейс «Буря»",640,365,22,MINT)
	elif won and trip.storm:
		text("Включая 180 монет за бурю",640,365,22,MINT)
	icon(0,Vector2(556,428),61)
	text("+%d" % (trip.gold+ (bonus if awarded else 0)),673,427,49,GOLD)
	_payout()
	if not ad_wait:
		button("home","В порт",481,597,258,71,SEA)
		button("start","Ещё рейс",799,597,258,71,SAIL)

func _story_result(won: bool):
	var mission: int = trip.coast.job
	var missed := trip.phase == Run.Phase.MISSED
	var title := "Задание выполнено!" if won else "Цель не выполнена" if missed else "Рейс окончен"
	if won and mission == Coast.Job.CORSAIR:
		title = "Открыты Алые скалы!" if first_award else "Берег свободен!"
	if won and mission == Coast.Job.KEEP:
		title = "Крепость пала!"
	text(title,640,108,49,GOLD,0,SERIF)
	text(Coast.LABELS[mission],640,167,28,PAPER)
	if won:
		var mask := trip.stars()
		var criteria := ["Финиш","Прочность от 60%","Мастерство"]
		for i in 3:
			var x := 640+(i-1)*207
			var earned := bool(mask & (1<<i))
			var pulse := clampf((phase_time-i*.12)*3,0,1)
			var size := 88.0+sin(pulse*PI)*11 if earned else 72.0
			badge(Badge.STAR,Vector2(x,242),size,Color.WHITE if earned else EMPTY_STAR)
			text(criteria[i],x,312,20,MINT if earned else LIGHT_BLUE)
		if practice:
			text(Coast.MASTERY[mission],640,362,22,LIGHT_BLUE)
		elif first_award or trip.coast.risky:
			var rewards := PackedStringArray()
			if first_award:
				rewards.append("Первая победа +%d"%first_award)
			if trip.coast.risky:
				rewards.append("Риск +%d"%Coast.RISK_BONUS)
			if trip.cargo:
				rewards.append("Груз +%d"%Run.FREIGHT_VALUE)
			text("   •   ".join(rewards),640,362,21,MINT)
		elif not trip.coast.mastered():
			text(Coast.MASTERY[mission],640,362,22,LIGHT_BLUE)
		else:
			text("Побеждено врагов  %d"%trip.defeated,640,362,22,LIGHT_BLUE)
	else:
		icon(2,Vector2(640,243),111)
		text(Coast.TASKS[mission],640,324,24)
		text(trip.coast.counter(),640,368,23,LIGHT_BLUE)
	if not won and not practice and mission not in Coast.KITS and not captain.camp.is_empty():
		text("Золото осталось на привале",640,443,25,MINT)
		text("Повтори второй участок или начни заново с карты",640,499,20,LIGHT_BLUE)
	elif practice:
		text("Пробный бой",640,438,33,GOLD)
		text("Пробные бои не влияют на прогресс",640,496,23,PAPER)
	else:
		icon(0,Vector2(555,428),60)
		text("+%d" % (trip.gold+(bonus if awarded else 0)),673,427,47,GOLD)
		_payout()
	if not ad_wait:
		button("retry","С привала" if not captain.camp.is_empty() and not practice and mission not in Coast.KITS else "Повторить",481,597,258,71,SEA if won else SAIL,26)
		button("chart","К карте",799,597,258,71,SAIL if won else SEA)

func _payout():
	if awarded:
		text("Бонус за видео получен",640,506,25,MINT)
	elif ad_wait:
		text("Загрузка видео…",640,506,25,LIGHT_BLUE)
	elif bonus and ad_available:
		button("reward",("Тест • " if demo else "")+"За видео +%d монет"%bonus,640,505,456,65,SEA,24)

func _draw():
	targets.clear()
	match page:
		Page.HOME: _home()
		Page.INDEX: _index()
		Page.ARSENAL,Page.LOG,Page.SKINS: _dock()
		Page.REPLACE:
			background(COVER)
			veil()
			panel(Rect2(280,143,720,438))
			text("Начать новый рейс?",640,224,45,GOLD,0,SERIF)
			text("Сохранён привал в задании",640,296,24)
			text(Coast.LABELS[captain.camp.job],640,340,29,MINT)
			text("Новый старт сотрёт этот привал и его груз.",640,395,22)
			button("continue","С привала",484,487,290,74,SAIL,26)
			button("replace","Сначала",800,487,290,74,SEA,26)
			circle_button("chart",Vector2(64,58),Badge.BACK)
		Page.CHART: _chart()
		Page.ESCORT: _escort()
		Page.YARD, Page.CONFIRM: _workshop()
		Page.HELP: _help()
		Page.SAIL: _hud()
		Page.STOP: _camp()
		Page.FORK: _fork()
		Page.TALLY: _result()
		Page.PAUSE: _pause()
	if toast_time > 0:
		var w := SANS.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+51
		trim(Rect2(640-w/2-14,648,w+28,60),Finish.PLAQUE)
		text(toast,640,677,23)

func _dock():
	background(COVER)
	veil()
	circle_button("dock_back",Vector2(64,58),Badge.BACK)
	_wallet(1150,55,captain.wallet)
	for i in 3:
		var active: bool = page == [Page.ARSENAL,Page.LOG,Page.SKINS][i]
		button(["arsenal","log","skins"][i],["Орудия","Журнал","Облики"][i],374+i*266,64,245,69,SAIL if active else BASE,27)
	match page:
		Page.ARSENAL:
			text("Выбери орудие и одно свойство. Менять их можно бесплатно." if not practice else "Пробный бой  •  Все орудия доступны",640,146,23,PAPER,4)
			for i in 3:
				var active := i==(trial_gun if practice else captain.gun)
				var x := 247+i*393
				var owned := practice or captain.has_arm(i)
				panel(Rect2(x-186,191,372,491),Finish.JADE_PANEL if active else Finish.INK_PANEL)
				weapon(i,Vector2(x,293+sin(timer*1.6+i)*4),175)
				text(Profile.ARMS[i],x,395,31,GOLD)
				for k in 2:
					text(Run.Armory.TIPS[i][k],x,436+30*k,19,PAPER if k==0 else LIGHT_BLUE)
				if owned:
					for k in 2:
						var label: String = Run.Armory.PERKS[i][k]
						var chosen: bool = captain.traits[i]==k
						var a := x-81+k*162
						if practice:
							if chosen: text(label,x,529,21,MINT)
						else:
							button("trait%d%d"%[i,k],label,a,528,156,58,SAIL if chosen else BASE,17)
					button("gun%d"%i,"Установлено" if active else "Выбрать",x,608,266,67,SEA if active else SAIL,24)
				else:
					badge(Badge.LOCK,Vector2(x,530),52)
					text("Пройди задание",x,588,21,LIGHT_BLUE)
					text("«"+Coast.LABELS[Coast.Job.MAIL if i==1 else Coast.Job.TENT]+"»",x,620,21,GOLD)
		Page.LOG:
			var done := 0
			for i in 6:
				var unlocked := bool(captain.seals & (1<<i))
				done += int(unlocked)
				var x := 367+(i%2)*549
				var y := 260+(i/2)*148
				panel(Rect2(x-263,y-67,526,134),Finish.JADE_PANEL if unlocked else Finish.INK_PANEL)
				stamp([13,11,4,1,2,15][i],Vector2(x-184,y),105,Color.WHITE if unlocked else EMPTY_STAR)
				var label: String = Profile.FEATS[i]
				text(label,x+55,y-16,fitted(label,23,344),GOLD if unlocked else PAPER)
				text("Получено" if unlocked else ["Сбей заряды выстрелами","Баллиста","Картечница","Бирюзовый тент","Шёлк или сталь","Красный корсар"][i],x+55,y+21,19,MINT if unlocked else LIGHT_BLUE)
			text("Печати капитана   •   %d / 6"%done,640,145,29,GOLD,4)
			text("Собери все печати, чтобы получить облик «Рассвет над портом»",640,666,21,PAPER,4)
		Page.SKINS:
			text("Меняются парус и след корабля. Характеристики сохраняются.",640,145,23,PAPER,4)
			for i in 4:
				var x := 193+i*298
				var active := captain.skin==i
				panel(Rect2(x-145,200,290,451),Finish.JADE_PANEL if active else Finish.INK_PANEL)
				vessel(i,Vector2(x,351+5*sin(timer*2+i)),216)
				var name: String = Profile.SKINS[i]
				text(name,x,493,fitted(name,23,243),GOLD)
				if captain.has_skin(i):
					button("skin_%d"%i,"Выбран" if active else "Выбрать",x,565,226,65,SEA if active else SAIL,24)
				else:
					badge(Badge.LOCK,Vector2(x,543),43)
					text(["","Шёлк без ремонта","Корсар без захвата","Все шесть печатей"][i],x,598,19,LIGHT_BLUE)

func _index():
	background(ARENA)
	veil()
	circle_button("chart",Vector2(65,57),Badge.BACK)
	text("Путевой атлас",640,76,62,GOLD,7,SERIF)
	for i in Coast.PAGES.size():
		var jobs: Array = Coast.PAGES[i]
		var y := 185+104*i
		var active := Coast.sheet(selected)==i
		var rect := Rect2(205,y-47,870,94)
		trim(rect,Finish.LAGOON if active else Finish.NAVY)
		medallion(jobs.back(),Vector2(269,y),85)
		text(Coast.PAGE_NAMES[i],507,y,27,GOLD if active else PAPER)
		var count := 0
		for j in jobs:
			if captain.stars[j]: count+=1
		var kind := "Сюжет" if i<3 else "Жители" if i==3 else "Турнир"
		text(kind,777,y,22,LIGHT_BLUE)
		text("Проба" if practice else "%d / %d"%[count,jobs.size()],947,y,24,MINT)
		zone("map_%d"%i,rect)
	text("Загляни к жителям за поручениями или испытай орудия на турнире",640,679,21,PAPER,4)
