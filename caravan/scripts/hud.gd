extends "res://scripts/paint.gd"

const Profile = preload("res://scripts/profile.gd")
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
enum Page { HOME, HELP, SAIL, STOP, PAUSE, TALLY, YARD, CONFIRM, CHART, ESCORT, FORK }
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
	zone(action, rect.grow(3))
	var down := pressed.values().has(action)
	var bright := bg == SAIL
	var border := Color("ffe692") if bright else Color("f0b857")
	var face := bg.lightened(0.13) if down else bg
	if down:
		rect.position.y += 4
		y += 4
	box(Rect2(rect.position+Vector2(0,6),rect.size).grow(2),DARK,22)
	box(Rect2(rect.position+Vector2(0,5),rect.size),Color("ad4a17") if bright else Color("153051"),21)
	box(rect.grow(2),DARK,23)
	box(rect,face,22,border,3)
	box(Rect2(rect.position+Vector2(6,5),Vector2(width-12, h*.44)),Color(1,1,1,.12),17)
	box(rect.grow(-7), Color.TRANSPARENT,16,Color(1,1,.8,.24),1)
	if bright and width > 230:
		for d in [-1,1]:
			jewel(Vector2(x+d*(width/2-26),y),6,Color("ae541a"))
	text(title,x,y-1,px,Color("482124") if bright else PAPER,0 if bright else 3)

func circle_button(key: String, at: Vector2, symbol: String):
	var x := at.x
	var y := at.y
	zone(key,Rect2(at-Vector2(39,39),Vector2(78,78)))
	draw_circle(at+Vector2(0,4),33,DARK)
	draw_circle(at,33,GOLD)
	draw_circle(at,30,TEAL if pressed.values().has(key) else BASE)
	match symbol:
		"pause":
			for i in [-1,1]:
				box(Rect2(x+8*i-4,y-13,8,26),PAPER,2)
		"back":
			draw_polyline(PackedVector2Array([at+Vector2(5,-13),at-Vector2(9,0),at+Vector2(5,13)]),PAPER,6,true)
		"audio","mute":
			draw_colored_polygon(PackedVector2Array([at+Vector2(-16,-5),at+Vector2(-10,-5),
				at+Vector2(-2,-13),at+Vector2(-2,13),at+Vector2(-10,5),at+Vector2(-16,5)]),PAPER)
			if symbol=="mute":
				for i in [-1,1]:
					draw_line(at+Vector2(5,i*6),at+Vector2(16,-i*6),RED,3,true)
			else:
				for r in [9,16]:
					draw_arc(at,r,-.86,.86,12,PAPER,3,true)
		"tune","off":
			draw_line(at+Vector2(-8,8),at+Vector2(-8,-11),PAPER,4,true)
			draw_line(at+Vector2(-9,-9),at+Vector2(12,-13),PAPER,6,true)
			draw_line(at+Vector2(10,-12),at+Vector2(10,5),PAPER,4,true)
			draw_circle(at+Vector2(-12,10),6,PAPER)
			draw_circle(at+Vector2(6,7),6,PAPER)
			if symbol == "off":
				draw_line(at+Vector2(-16,17),at+Vector2(16,-17),RED,4,true)
		_: text(symbol,x,y,34)

func _wallet(x: float, y: float, amount: int):
	box(Rect2(x-75,y-24,150,48),BASE,24,Color("e5a84f"),2)
	icon(0,Vector2(x-55,y),51)
	text(str(amount),x+14,y,24 if amount < 100000 else 19,GOLD)

func _settings(x: float,y: float):
	circle_button("music", Vector2(x,y),"tune" if captain.music else "off")
	circle_button("audio", Vector2(x+86,y),"audio" if captain.sound else "mute")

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
	button("start","Рейс в бурю" if storm else "Большой рейс",x,568,324,67,SEA,27)
	button("yard","Верфь",x,653,256,61,BASE,26)
	_settings(64,58)
	circle_button("help",Vector2(236,58),"?")
	_wallet(1160,54,captain.wallet)
	if demo:
		button("practice","Проба 0.3",1130,136,208,60,BASE,24)
	if captain.wins:
		button("difficulty","Обычный рейс" if storm else "Буря  +180",464,56,238,60,BASE,22)
	if captain.runs:
		box(Rect2(881,643,357,47),Color("14233ad9"),23)
		text("Доставок  %d    •    Рекорд  %d" % [captain.wins,captain.best],1059,666,21,PAPER)

func _marker(at: Vector2, i: int, unlocked: bool):
	var focus := i == selected
	var r := 42.0 if focus else 33.0
	var center := at
	if focus:
		draw_circle(at,56+sin(timer*4)*4,Color("fff1a074"))
		draw_arc(at,51+sin(timer*4)*3,0,TAU,54,PAPER,3,true)
		var pin := at + Vector2(0,-71+sin(3*timer)*4)
		jewel(pin,13,DARK)
		jewel(pin,10,GOLD)
	draw_circle(center+Vector2(0,5),r+4,DARK)
	draw_circle(center,r+3,DARK)
	draw_circle(center,r,GOLD if unlocked else Color("b1b3ac"))
	draw_circle(center,r-4,Color("b7442e") if i in [Coast.Job.CORSAIR,Coast.Job.STING,Coast.Job.KEEP] and unlocked else TEAL if unlocked else BASE)
	draw_arc(center,r-8,PI,TAU,32,Color("ffeaaf62"),3,true)
	if unlocked:
		text(str(i+1),at.x,at.y,33 if focus else 26,PAPER,4)
	else:
		draw_arc(at+Vector2(0,-4),9,PI,TAU,18,Color("c5c6bb"),4,true)
		box(Rect2(at+Vector2(-13,-5),Vector2(26,20)),Color("c5c6bb"),4)
		draw_circle(at+Vector2(0,4),3,BASE)
	if not practice and (captain.stars[i] or focus):
		box(Rect2(center+Vector2(-49,31),Vector2(98,36)),DARK,18,GOLD,2)
		stars(center+Vector2(0,49),captain.stars[i],29)
	zone("job%d"%i,Rect2(at-Vector2(56,56),Vector2(112,122)))

func chart_limit() -> int:
	return Coast.COUNT-1 if practice else captain.unlocked()

func _chart():
	var region := selected / Coast.PER_REGION
	var first := region * Coast.PER_REGION
	draw_texture_rect(SCARLET if region else CHART,bounds(),false)
	for j in 17:
		var light := sin(2.5*timer+j*4.4)
		var here := Vector2(1126+fmod(j*123.7,145.0),399+fmod(j*58.1,100))
		if light > 0:
			jewel(here,light*4.8,Color(PAPER,light))
	var open := chart_limit()
	var pos: Array[Vector2] = []
	for v in (CRAGS if region else STOPS):
		var at: Vector2 = bounds().position+v*get_viewport_rect().size/Vector2(1280,720)
		pos.append(Vector2(at.x,clampf(at.y,198,414)))
	for i in range(1,pos.size()):
		var a := pos[i-1]
		var b := pos[i]
		var n := maxi(2,roundi(a.distance_to(b)/21.0))
		for j in range(1,n):
			var t := float(j)/n
			var dot := a.lerp(b,t)+Vector2(0,29*sin(PI*t))
			draw_circle(dot,6,Color("422330da"))
			draw_circle(dot,4,GOLD if first+i<=open else Color("e6c6a9"))
	for i in pos.size():
		_marker(pos[i],first+i,first+i<=open)
	circle_button("home",Vector2(65,57),"back")
	_wallet(1150,55,captain.wallet)
	frame(Rect2(373,17,534,83),BASE,38)
	text(Coast.REGIONS[region],573,56,40,PAPER,0,SERIF)
	if practice:
		text("Выбери задание",233,57,23,PAPER,5)
	elif region == 0:
		button("region","Алые скалы  ›",239,56,225,59,BASE,21)
	else:
		button("region","‹  Янтарный берег",239,56,225,59,BASE,21)
	if practice:
		text("ПРОБА",815,57,26,GOLD)
	else:
		gear(5,Vector2(774,57),40)
		text("%d / %d"%[captain.total_stars(),Coast.COUNT*3],834,57,21,GOLD)
	var award: int = Coast.FIRST_CLEAR[selected]
	frame(Rect2(49,505,1182,185),BASE,27)
	text(Coast.LABELS[selected],335,546,34,GOLD)
	text(Coast.TASKS[selected],335,599,24)
	var special: String = Coast.MASTERY[selected]
	gear(5,Vector2(335-SANS.get_string_size(special,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x*.5-18,649),26)
	text(special,346,649,20,LIGHT_BLUE)
	var r := Rect2(611,529,286,136)
	box(r,TEAL if pressed.values().has("escort") else LIGHT_INK,19,LIGHT_BLUE,2)
	var wing := trial_wing if practice else captain.wing
	crew(wing,Vector2(675,594+sin(timer*2.7)*3),111)
	text(Coast.CREW[wing],799,573,23,PAPER)
	text("Сменить",799,618,21,MINT)
	zone("escort",r)
	if practice:
		text("Без наград",1055,556,24,MINT)
	elif captain.stars[selected]:
		stars(Vector2(1056,561),captain.stars[selected],42)
	else:
		icon(0,Vector2(949,558),36)
		text("+%d за победу"%award,1072,558,23,GOLD)
	if selected > open:
		button("current","К заданию %d"%(open+1),1055,626,251,72,SEA,24)
	else:
		button("sail","В бой" if practice else "В путь",1055,626,250,72,SAIL,31)

func _escort():
	draw_texture_rect(SCARLET if selected>=Coast.PER_REGION else CHART,bounds(),false)
	veil()
	circle_button("chart",Vector2(65,57),"back")
	text("Корабль сопровождения",640,76,57,GOLD,7,SERIF)
	text("Выбери помощника на этот рейс",640,138,25,PAPER,4)
	for i in 3:
		var x := 264+376*i
		var active := i == (trial_wing if practice else captain.wing)
		var rect := Rect2(x-173,188,346,455)
		frame(rect,Color("114354") if active else BASE,24,GOLD if active else LIGHT_BLUE)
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
	circle_button("home",Vector2(68,58),"back")
	text("Верфь",640,76,71,GOLD,8,SERIF)
	text("Улучшения остаются после каждого рейса",640,148,25,PAPER,4)
	for i in 3:
		var part: Array = Profile.PARTS[i]
		var rank: int = captain.levels[i]
		var x := 281 + i * 359
		frame(Rect2(x-162,199,324,418))
		icon(part[2], Vector2(x,294),141)
		text(part[0],x,401,32,GOLD)
		text(part[1],x,449,22)
		for j in 5:
			jewel(Vector2(x-68+j*34,494),10,GOLD if j < rank else LIGHT_INK)
		if rank < Profile.LIMIT:
			var price: int = Profile.COSTS[rank]
			button("upgrade%d"%i,"   "+str(price),x,555,218,65,SAIL if captain.wallet >= price else LIGHT_INK,26)
			icon(0,Vector2(x-57,555),37)
		else:
			text("Максимум",x,557,24,MINT)
	if page == Page.CONFIRM:
		veil()
		targets.clear()
		frame(Rect2(326,159,628,402))
		var price: int = Profile.COSTS[captain.levels[pending]]
		text("Улучшить корабль?",640,230,46,GOLD,0,SERIF)
		text(Profile.PARTS[pending][0]+"   •   "+Profile.PARTS[pending][1],640,302,26)
		text("Цена  %d     Остаток  %d" % [price,captain.wallet-price],640,371,24,LIGHT_BLUE)
		button("cancel","Отмена",503,476,223,70)
		button("buy","Купить",777,476,223,70,SAIL)

func _help():
	background(COVER)
	veil()
	frame(Rect2(194,64,892,594))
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
		frame(rect,Color("ae3226") if ready else TEAL,24,tone)
		text(danger_name if ready else "МАНЁВР",centre.x,centre.y-34,18,tone,2)
		text("УВОРОТ" if ready else "УСПЕЛИ!",centre.x,centre.y-1,33,PAPER,4)
		for d in [-1,1]:
			var x: float = centre.x+d*(92+5*sin(timer*17))
			var v := Vector2(x,centre.y)
			draw_polyline(PackedVector2Array([v+Vector2(d*10,-12),v,v+Vector2(d*10,12)]),tone,5,true)
		meter(Rect2(rect.position.x+22,centre.y+25,rect.size.x-44,18),fraction if ready else 1.0,tone)
		return
	if trip.coast:
		box(Rect2(53,615,248,61),Color("132437eb"),27,GOLD,2)
		crew(trip.wing,Vector2(92,642),65)
		text(Coast.CREW[trip.wing],201,635,19)
		var cycle: float = [1.48,16,10][trip.wing]
		meter(Rect2(136,651,129,15),1.0-trip.wing_timer/cycle,MINT)

func _hud():
	box(Rect2(49,31,255,52),BASE,25,GOLD,2)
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
	box(Rect2(409,24,462,64),Color("19233bea"),25,Color("ffde89"),2)
	text("%d / %d   •   %s"%[trip.leg+1,trip.legs(),trip.title()],640,45,24)
	var span := 414.0/trip.legs()
	for i in trip.legs():
		var x := 441+i*span
		var f := 1.0 if i<trip.leg else trip.progress() if i==trip.leg else 0.0
		box(Rect2(x,68,span-14,7),Color("47566b"),4)
		if f > 0.01:
			box(Rect2(x,68,(span-14)*f,7),GOLD,4)
	if practice:
		box(Rect2(957,31,168,48),BASE,24,GOLD,2)
		text("Проба • ур. 2",1041,55,20,GOLD)
	else:
		_wallet(1044,55,trip.gold)
	circle_button("pause", Vector2(1197,56),"pause")
	_response()
	var ready := trip.charge == Run.SUN_MAX
	zone("sun",Rect2(SUN_BUTTON - Vector2(69,69),Vector2(138,138)))
	draw_circle(SUN_BUTTON,64,DARK)
	draw_arc(SUN_BUTTON,56,-PI/2,-PI/2+TAU*(trip.charge/100.0),60,GOLD if ready else MINT,8,true)
	icon(7,SUN_BUTTON,95+7*sin(timer*5) if ready else 81,Color.WHITE if ready else Color("a29992"))
	if not ready:
		text("%d%%"%trip.charge,SUN_BUTTON.x,SUN_BUTTON.y,26,PAPER,7)
	text("Вспышка",SUN_BUTTON.x,670,21,PAPER,5)
	var boss := false
	for e in trip.foes:
		if e.kind in Run.Siege.BOSSES:
			boss = true
			meter(Rect2(425,107,430,33),float(e.hp)/e.max,Color("d14762"))
			var title: String = Run.Siege.TITLES[e.kind]
			var line := "%s  •  %d"%[title,e.hp]
			if e.has("escape"):
				line += "  •  %d с"%ceili(e.escape)
			text(line,640,123,20,RED.lightened(.5) if e.get("escape",70)<12 else PAPER,4)
	if trip.coast and not boss:
		var done: bool = trip.coast.mastered() if trip.coast.job in [0,3,5,8,11] else trip.coast.success()
		box(Rect2(497,98,286,43),Color("152440e8"),21)
		text(trip.coast.counter(),640,119,21,MINT if done else GOLD,2)
	var encounter := _siege_tip()
	if trip.can_dodge():
		if trip.coast and trip.coast.job < 2:
			_hint("Жми «Уворот» слева, пока горит шкала")
	elif encounter:
		_hint(encounter)
	elif boss and trip.reacquire > 0:
		_hint("Босс сменил курс! Наведи прицел снова")
	elif trip.leg == 0 and trip.time < 5:
		var hint := "Для очереди задержи прицел на враге"
		if trip.coast:
			hint = Coast.HINTS[trip.coast.job]
		_hint(hint)
	elif trip.leg == 0 and trip.time < 10 and trip.coast and trip.coast.job >= Coast.PER_REGION:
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
	if not trip.coast or trip.coast.job < Coast.PER_REGION:
		return ""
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
	box(Rect2(640-w*.5,624,w,56),Color("122435ea"),25,Color("ffc671"),2)
	text(s,640,651,22)

func _camp():
	veil()
	text("Привал",640,77,69,GOLD,8,SERIF)
	text("Выбери одно усиление или возьми груз до конца пути" if not practice else "Пробный бой  •  Уровень всех улучшений 2",640,148,26,PAPER,4)
	for i in 3:
		var x := 288 + 352*i
		var id := trip.offers[i]
		var m: Array = Run.MODS[id]
		var r := Rect2(x-156,202,312,406)
		var rich := id == Run.Mod.FREIGHT
		var key := "pick%d"%i
		frame(r, Color("543042") if rich else BASE,24,GOLD if rich else Color("7de0ce"))
		icon(m[2],Vector2(x,302+4*sin(phase_time*3+i)),142)
		text(m[0],x,406,29,GOLD if rich else MINT)
		text(m[1].split("\n")[0],x,457,22)
		text(m[1].split("\n")[1],x,489,22)
		button(key,"Рискнуть" if rich else "Выбрать",x,551,215,62,SAIL if rich else SEA,25)
		zone(key,r)
	var onward: String = Coast.TASKS[trip.coast.job] if trip.coast else "Впереди  •  "+Run.NAMES[trip.leg+1]
	text(onward,640,664,24,PAPER,5)

func _fork():
	veil()
	circle_button("camp",Vector2(65,57),"back")
	text("Развилка",640,78,63,GOLD,7,SERIF)
	text("Выбрано  •  "+Run.MODS[pending][0],640,145,24,PAPER,4)
	for side in 2:
		var data: Array = Coast.FORKS[trip.coast.job][side]
		var x := 386+508*side
		var r := Rect2(x-227,184,454,442)
		frame(r, Color("4a2438") if side else BASE,27,GOLD if side else MINT)
		if side == 0:
			crew(2,Vector2(x,275+sin(timer*2)*4),161)
		else:
			scarlet(data[3],Vector2(x,275+sin(timer*2)*4),154)
		text(data[0],x,377,33,GOLD if side else MINT)
		text(data[1],x,420,22,PAPER)
		text(data[2],x,452,22,PAPER)
		text("+%d монет за победу"%Coast.RISK_BONUS if side else "Ремонт до %d ед."%Coast.DETOUR_HEAL,x,498,23,GOLD if side else MINT)
		var key := "assault" if side else "detour"
		button(key,"Рискнуть" if side else "В обход",x,564,255,66,SAIL if side else SEA,25)
		zone(key,r)
	text("Прочность  %d / %d"%[trip.hp,trip.max_hp],640,674,23,PAPER,4)

func _pause():
	veil()
	frame(Rect2(387,114,506,499))
	text("Пауза",640,190,57,GOLD,0,SERIF)
	_settings(597,291)
	button("resume","Продолжить",640,407,358,79,SAIL)
	button("quit","Завершить рейс",640,515,358,69,SEA,26)

func _result():
	veil()
	var won := trip.phase == Run.Phase.DELIVERED
	frame(Rect2(291,50,698,621))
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
		stars(Vector2(640,243),trip.stars(),88)
		text("Финиш     •     Прочность от 60%     •     Мастерство",640,312,21,LIGHT_BLUE)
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
	if practice:
		text("Пробный бой",640,438,33,GOLD)
		text("Пробные бои не влияют на прогресс",640,496,23,PAPER)
	else:
		icon(0,Vector2(555,428),60)
		text("+%d" % (trip.gold+(bonus if awarded else 0)),673,427,47,GOLD)
		_payout()
	if not ad_wait:
		button("retry","Повторить",481,597,258,71,SEA if won else SAIL,26)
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
		box(Rect2(640-w/2,648,w,60),DARK,22,GOLD,2)
		text(toast,640,677,23)
