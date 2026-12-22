extends "res://scripts/paint.gd"

const Profile = preload("res://scripts/profile.gd")
const SAIL := Color("f5ac30")
const SEA := Color("097a7c")
const LIGHT_BLUE := Color("ace0dd")
const LAMP := Color("ffdfa0")
const LIGHT_INK := Color("314363")
const SUN_BUTTON := Vector2(109,595)
enum Page { HOME, HELP, SAIL, STOP, PAUSE, TALLY, YARD, CONFIRM }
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
	button("start","В бурю" if storm else "В путь",x,487,340,86,SAIL,37)
	button("yard","Верфь",x,594,291,70)
	_settings(64,58)
	circle_button("help",Vector2(236,58),"?")
	_wallet(1160,54,captain.wallet)
	if captain.wins:
		button("difficulty","Обычный рейс" if storm else "Буря  +180",464,56,238,60,BASE,22)
	if captain.runs:
		text("Доставок  %d    •    Рекорд  %d" % [captain.wins,captain.best],x,675,20,PAPER,4)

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
	text("Как играть",640,132,52,GOLD,0,SERIF)
	var guides := [
		[1,"Удерживай палец на враге, чтобы стрелять.","Веди по экрану, чтобы сменить цель."],
		[7,"Вспышка бьёт по всем и гасит вражеские заряды.","Когда солнце загорится, нажми на него."],
		[5,"На привале выбери улучшение или груз.","Груз привлекает пиратов и окупится на финише."]]
	for i in 3:
		var y := 223 + i*116
		icon(guides[i][0],Vector2(289,y+9),78)
		text(guides[i][1],689,y-9,24)
		text(guides[i][2],689,y+28,23,LIGHT_BLUE)
	button("home","Понятно",640,585,286,72,SAIL)

func _hud():
	box(Rect2(49,31,255,52),BASE,25,GOLD,2)
	icon(3,Vector2(64,60),77)
	meter(Rect2(100,39,194,36),float(trip.hp)/trip.max_hp,Color("21c994") if trip.hp>31 else RED)
	text("%d / %d" % [trip.hp,trip.max_hp],196,56,22,PAPER,4)
	box(Rect2(409,24,462,64),Color("19233bea"),25,Color("ffde89"),2)
	text("%d / 3   •   %s"%[trip.leg+1, Run.NAMES[trip.leg]],640,45,24)
	for i in 3:
		var x := 441+i*138
		var f := 1.0 if i<trip.leg else trip.progress() if i==trip.leg else 0.0
		box(Rect2(x,68,124,7),Color("47566b"),4)
		if f > 0.01:
			box(Rect2(x,68,124*f,7),GOLD,4)
	_wallet(1044,55,trip.gold)
	circle_button("pause", Vector2(1207,56),"pause")
	var ready := trip.charge == Run.SUN_MAX
	zone("sun",Rect2(SUN_BUTTON - Vector2(69,69),Vector2(138,138)))
	draw_circle(SUN_BUTTON,64,DARK)
	draw_arc(SUN_BUTTON,56,-PI/2,-PI/2+TAU*(trip.charge/100.0),60,GOLD if ready else MINT,8,true)
	icon(7,SUN_BUTTON,95+7*sin(timer*5) if ready else 81,Color.WHITE if ready else Color("a29992"))
	if not ready:
		text("%d%%"%trip.charge,109,593,26,PAPER,7)
	text("Вспышка",109,675,21,PAPER,5)
	for e in trip.foes:
		if e.kind==Run.Foe.ADMIRAL:
			meter(Rect2(425,107,430,33),float(e.hp)/e.max,Color("d14762"))
			text("Адмирал  •  %d" % e.hp,640,123,20,PAPER,4)
	if trip.leg == 0 and trip.time < 8 and trip.defeated < 2:
		_hint("Удерживай палец на враге, чтобы стрелять")
	elif ready and trip.leg == 0:
		_hint("Нажми на солнце, чтобы ударить по всем")
	elif trip.leg > 0 and trip.time < 2.5:
		_hint("Пиратов больше  •  Груз +%d" % (trip.cargo * Run.FREIGHT_VALUE) if trip.cargo else "Пираты приближаются")
	elif trip.leg == 0 and trip.time > 9 and trip.time < 14:
		_hint("Вражеские заряды можно сбить ядром")

func _hint(s: String):
	var w := SANS.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x + 59
	box(Rect2(640-w*.5,624,w,56),Color("122435ea"),25,Color("ffc671"),2)
	text(s,640,651,22)

func _camp():
	veil()
	text("Привал",640,77,69,GOLD,8,SERIF)
	text("Выбери одно усиление или возьми груз до конца пути",640,148,26,PAPER,4)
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
	text("Впереди  •  "+Run.NAMES[trip.leg+1],640,664,24,PAPER,5)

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
	if awarded:
		text("Бонус за видео получен",640,506,25,MINT)
	elif ad_wait:
		text("Загрузка видео…",640,506,25,LIGHT_BLUE)
	elif bonus and ad_available:
		button("reward",("Тест • " if demo else "")+"За видео +%d монет"%bonus,640,505,456,65,SEA,24)
	if not ad_wait:
		button("home","В порт",481,597,258,71,SEA)
		button("start","Ещё рейс",799,597,258,71,SAIL)

func _draw():
	targets.clear()
	match page:
		Page.HOME: _home()
		Page.YARD, Page.CONFIRM: _workshop()
		Page.HELP: _help()
		Page.SAIL: _hud()
		Page.STOP: _camp()
		Page.TALLY: _result()
		Page.PAUSE: _pause()
	if toast_time > 0:
		var w := SANS.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+51
		box(Rect2(640-w/2,648,w,60),DARK,22,GOLD,2)
		text(toast,640,677,23)
