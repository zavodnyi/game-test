extends Node2D
# All layout and hit rectangles use the same local coordinates.
const Run = preload("res://scripts/voyage.gd")
const SANS: Font = preload("res://art/RussoOne.ttf")
const SERIF: Font = preload("res://art/Alegreya.ttf")
const SAILS = preload("res://art/sails.png")
const GUNS = preload("res://art/guns.png")
const SUPPLIES = preload("res://art/supplies.png")
const STAMPS = preload("res://art/stamps.png")
const ITEMS = preload("res://art/items.png")
const SUNSHIP = preload("res://art/sunship.png")
const FLEET = preload("res://art/fleet.png")
const COVER = preload("res://art/cover.png")
const OASIS = preload("res://art/oasis.png")
const CENTRE := Vector2(640, 360)
const PAPER := Color("fff3cf")
const GOLD := Color("ffce59")
const DARK := Color("281829")
const INK := Color("182439")
const BASE := Color("132437")
const TEAL := Color("086f77")
const MINT := Color("77fbd5")
const RED := Color("f95545")
const ICON_RECTS := [
	Rect2(19,31,363,370), Rect2(402,46,417,351), Rect2(849,9,398,393),
	Rect2(30,420,352,389), Rect2(382,437,418,349), Rect2(834,426,407,379),
	Rect2(17,840,383,378), Rect2(405,805,439,425), Rect2(862,820,374,408)
]
var styles := {}

func bounds() -> Rect2:
	return Rect2(-position, get_viewport_rect().size)

func background(tex: Texture2D):
	var area := bounds()
	var size := Vector2(maxf(area.size.x, area.size.y * 16.0 / 9.0), area.size.y)
	draw_texture_rect(tex, Rect2(CENTRE - size / 2, size), false)

func text(s: String, x: float, y: float, px: int, color := PAPER, edge := 0, font := SANS, edge_color := DARK):
	var pos := Vector2(roundf(x - font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5),
		roundf(y + (font.get_ascent(px) - font.get_descent(px)) * 0.5))
	if edge > 0:
		draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, edge_color)
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func icon(id: int, pos: Vector2, width: float, tint := Color.WHITE):
	var r: Rect2 = ICON_RECTS[id]
	var size := r.size * width / maxf(r.size.x, r.size.y)
	draw_texture_rect_region(ITEMS, Rect2(pos - size * 0.5, size), r, tint)

func unit(id: int, pos: Vector2, w: float, angle: float, tint := Color.WHITE):
	draw_set_transform(pos, angle)
	var rect := Rect2(-w * 0.5, -w * 0.5, w, w)
	if id == -1:
		draw_texture_rect(SUNSHIP, rect, false, tint)
	else:
		var col := id % 3
		var row := id / 3
		draw_texture_rect_region(FLEET, rect, Rect2(512*col, 512*row, 512, 512), tint)
	draw_set_transform(Vector2.ZERO)

func box(rect: Rect2, fill: Color, radius := 16, stroke := Color.TRANSPARENT, border := 0):
	var key := [fill, radius, stroke, border]
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(radius)
		style.set_border_width_all(border)
		style.border_color = stroke
		styles[key] = style
	draw_style_box(styles[key], rect)

func jewel(at: Vector2, radius: float, fill := GOLD):
	if radius < 1.0:
		return
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*radius, at+Vector2.RIGHT*radius,
		at+Vector2.DOWN*radius, at+Vector2.LEFT*radius]), fill)

func meter(rect: Rect2, percent: float, tint: Color):
	box(rect,Color("1f1a2a"),14,Color("815741"),2)
	var w := maxf((rect.size.x - 8) * clampf(percent,0,1),0)
	if w > 1:
		box(Rect2(rect.position+Vector2(4,4), Vector2(w,rect.size.y-8)), tint, 9)
		box(Rect2(rect.position+Vector2(6,5), Vector2(maxf(w-4,0),3)), Color(1,1,1,0.28), 2)

const Coast = preload("res://scripts/coast.gd")
const SCARLET = preload("res://art/scarlet.png")
const ENEMIES = preload("res://art/enemies.png")
const BOSSES = preload("res://art/bosses.png")
const BOSS_RECTS := [
	Rect2(1,2,511,482), Rect2(516,2,566,482), Rect2(1096,2,439,482),
	Rect2(2,512,505,474), Rect2(515,512,534,474), Rect2(1072,512,452,474)
]
const CHART = preload("res://art/chart.png")
const CREW = preload("res://art/crew.png")
const ROCKS = preload("res://art/rocks.png")
const CREW_RECTS := [
	Rect2(6,5,499,500), Rect2(516,5,502,500), Rect2(1027,5,503,500),
	Rect2(2,518,542,501), Rect2(553,518,435,501), Rect2(1050,518,451,501)
]
const GEAR_RECTS := [
	Rect2(17,0,470,504), Rect2(552,3,420,498), Rect2(1045,56,460,428),
	Rect2(113,512,287,505), Rect2(519,516,499,492), Rect2(1072,542,433,409)
]

func _sprite(sheet: Texture2D, src: Rect2, at: Vector2, width: float, angle: float, tint: Color):
	var dims := src.size * width / maxf(src.size.x,src.size.y)
	draw_set_transform(at,angle)
	draw_texture_rect_region(sheet,Rect2(-dims*.5,dims),src,tint)
	draw_set_transform(Vector2.ZERO)

func crew(id: int, at: Vector2, width: float, angle := 0.0, tint := Color.WHITE):
	_sprite(CREW,CREW_RECTS[id],at,width,angle,tint)

func gear(id: int, at: Vector2, width: float, angle := 0.0, tint := Color.WHITE):
	_sprite(ROCKS,GEAR_RECTS[id],at,width,angle,tint)

func scarlet(id: int, at: Vector2, width: float, angle := 0.0, tint := Color.WHITE):
	if id < 6:
		_sprite(ENEMIES,Rect2(id%3*512,id/3*512,512,512),at,width,angle,tint)
	else:
		_sprite(BOSSES,BOSS_RECTS[id-6],at,width,angle,tint)

func stamp(id: int, pos: Vector2, width: float, color := Color.WHITE):
	# The final row contains five smaller badges.
	var cols := 4 if id<12 else 5
	var cell := 1254.0/cols
	var src := Rect2((id if id<12 else id-12)%cols*cell+1, 313.5*mini(id/4,3)+1, cell-2,311)
	_sprite(STAMPS,src,pos,width,0.0,color)

const FLOTILLA = preload("res://art/flotilla.png")
const LEGENDS = preload("res://art/legends.png")
const NAVIGATORS = preload("res://art/navigators.png")
const CURIOS = preload("res://art/curios.png")
const FROST_BADGES = preload("res://art/badges.png")
const SEAS := [preload("res://art/brine.png"),preload("res://art/grotto.png"),preload("res://art/mirage.png")]

func square(sheet:Texture2D,id:int,at:Vector2,w:float,angle:=0.,color:=Color.WHITE):
	_sprite(sheet,Rect2(id%3*512+1,id/3*512+1,510,510),at,w,angle,color)

func legend(id:int,at:Vector2,w:float,angle:=0.,color:=Color.WHITE):
	# A wing of the ray reaches slightly across the usual tile boundary.
	var frames:=[Rect2(0,0,510,512),Rect2(512,0,495,512),Rect2(1007,0,529,512)]
	if id<3: _sprite(LEGENDS,frames[id],at,w,angle,color)
	else: square(LEGENDS,id,at,w,angle,color)

func frost_icon(id:int,at:Vector2,w:float,color:=Color.WHITE):
	_sprite(FROST_BADGES,Rect2(id%4*313.5+2,id/4*313.5+2,309,309),at,w,0,color)

const FLAGSHIPS = preload("res://art/flagships.png")
const WINGS = preload("res://art/wings.png")
const CALDERA = preload("res://art/caldera.png")
const CRAG_BADGES = preload("res://art/achievements.png")
const SHIP_FRAMES := [Rect2(0,0,512,512),Rect2(512,0,512,512),Rect2(1024,0,512,512),
	Rect2(0,512,490,512),Rect2(490,512,534,512),Rect2(1024,512,512,512)]
# Each hull has its own engine nozzle, flagstaff and deck. Physics and
# the origin of aimed shots remain identical across all outfits.
const NOZZLES := [Vector2(0,.39),Vector2(0,.4),Vector2(-.37,.17),Vector2(0,.41),
	Vector2(-.28,.19),Vector2(-.19,.28),Vector2(0,.33),Vector2(-.33,.1),
	Vector2(-.3,.07),Vector2(-.35,.17),Vector2(-.34,.18),Vector2(-.28,.12),
	Vector2(-.4,.259),Vector2(-.41,.27),Vector2(-.41,.25),Vector2(-.41,.168),Vector2(-.41,.11),Vector2(-.40,.19)]
const STAFFS := [Vector2(-.21,-.35),Vector2(-.26,-.27),Vector2(-.2,-.32),Vector2(-.25,-.29),
	Vector2(-.23,-.27),Vector2(-.28,-.25),Vector2(-.28,-.24),Vector2(-.26,-.24),
	Vector2(-.28,-.22),Vector2(-.27,-.23),Vector2(-.25,-.31),Vector2(-.24,-.31),
	Vector2(-.24,-.26),Vector2(-.23,-.27),Vector2(-.2,-.26),Vector2(-.25,-.21),Vector2(-.19,-.24),Vector2(-.25,-.23)]
const DECKS := [12,47,5,16,5,14,12,25,-14,20,23,-12,28,30,22,12,8,19]

func vessel(id: int, pos: Vector2, width: float, angle := 0.0, color := Color.WHITE):
	if id>=12:
		square(FLOTILLA,id-12,pos,width,angle,color)
	elif id<6:
		_sprite(FLAGSHIPS,SHIP_FRAMES[id],pos,width,angle,color)
	else:
		_sprite(WINGS,Rect2(id%3*512,(id-6)/3*512,512,512),pos,width,angle,color)

func trophy(id: int, pos: Vector2, width: float, tint := Color.WHITE):
	_sprite(CRAG_BADGES,Rect2(id%4*313.5+2,id/4*313.5+2,309,309),pos,width,0.0,tint)

func passenger(id: int, pos: Vector2, width: float, angle := 0.0, color := Color.WHITE):
	_sprite(SAILS,Rect2((id-1)%3*512,(id-1)/3*512,512,512),pos,width,angle,color)

func weapon(id: int,pos: Vector2,w: float, angle:=0.0,color:=Color.WHITE):
	if id==3:
		square(NAVIGATORS,2,pos,w,angle,color)
		return
	# The bolt tip extends into the next column, above the scattergun carriage.
	var frames := [[Rect2(0,0,491,498)], [Rect2(492,0,552,276),Rect2(492,276,518,222)],
		[Rect2(1045,0,491,216),Rect2(1011,216,525,282)]]
	var origin: float = [248,766,1275][id]
	draw_set_transform(pos,angle,Vector2.ONE*w/527.0)
	for frame: Rect2 in frames[id]:
		draw_texture_rect_region(GUNS,Rect2(frame.position-Vector2(origin,251),frame.size),frame,color)
	draw_set_transform(Vector2.ZERO)

func supply(id: int, pos: Vector2, width: float, angle:=0.0):
	_sprite(SUPPLIES,Rect2(id%3*418+2,id/3*418+2,414,414),pos,width,angle,Color.WHITE)

const TREASURES = preload("res://art/keepsakes.png")
const PALETTES := [MINT, Color("7dfaff"), RED, GOLD, Color("56e5ff"), Color("d7acff"),
	Color("ff9fca"), Color("5bff8c"), Color("a6f2ff"), Color("ff793e"),Color("ff3e65"),Color("ffae45"),
	Color("8effff"),Color("e587ff"),GOLD,Color("3bc0ff"),Color("bbfaff"),Color("81ffaf")]

func treasure(id: int, pos: Vector2, width: float, angle := 0.0, tint := Color.WHITE):
	if id>=6:
		var frame:=Vector2(CURIOS.get_size())/Vector2(4,3)
		_sprite(CURIOS,Rect2(frame*Vector2((id-6)%4,(id-6)/4),frame).grow(-2),pos,width,angle,tint)
		return
	var tile := id+8
	_sprite(TREASURES,Rect2(tile%4*313.5+3, tile/4*313.5+2,307,309),pos,width,angle,tint)

func pennant(id: int, pos: Vector2, width: float, t: float, moving := false):
	# The admiral's flag is woven from the ice cloth, with prismatic
	# threads, gold embroidery and three twinkling stars.
	var admiral := id==9
	var n := 5 if admiral else id-1
	var src := Rect2(n%4*313.5+3, n/4*313.5+51,307,211)
	if not moving and not admiral:
		_sprite(TREASURES,src,pos,width,0.0,Color.WHITE)
		return
	# Fix the sewn edge to the pin. The ripple increases towards the loose tip.
	var size := src.size * width / src.size.x
	for i in 12:
		var u := i/12.0
		var wave := sin(6.7*u+5*t)*width*.054*(1-u) if moving else 0.0
		var shade := Color.from_hsv(fposmod(.7+.48*u+.09*t,1.),.78,1.3) if admiral else Color.WHITE
		var clip := Rect2(src.position+Vector2(u*src.size.x,0),Vector2(src.size.x/12.0,src.size.y))
		draw_texture_rect_region(TREASURES,Rect2(pos+Vector2((u-.5)*size.x,wave-size.y*.5),
			Vector2(size.x/12.0+0.65,size.y)),clip,shade)
	if admiral:
		var gem := pos+width*Vector2(.095,.012+.016*sin(4+t*5))
		draw_circle(gem,.197*width,GOLD,true,-1,true)
		draw_circle(gem,.173*width,Color("422562"),true,-1,true)
		badge_star(gem,width*.338,1.0)
		for k in [-1,1]:
			badge_star(gem+Vector2(-.32,.109*k)*width,width*(.108+.043*sin(4*t+k)),.98)

func wake_art(id: int, pos: Vector2, length: float, t: float, ship_id: int, sample := false):
	if id==7:
		if sample:
			draw_arc(pos-Vector2(length*.49,0),length*.24,0,TAU,32,LIGHT_SILVER,4,true)
			draw_line(pos+Vector2(-.66,.17)*length,pos+Vector2(-.32,-.17)*length,LIGHT_SILVER,4,true)
		return
	var unit_size := length*.073
	if id==6 or id==4:
		for lane in 3:
			var line := PackedVector2Array()
			for k in 18:
				var u := k/17.0
				line.append(pos+Vector2(-u*length,length*u*(0.09*sin(8*u+t*4+lane)-0.07*lane)))
			var col: Color = ([Color("7750f1"),Color("3bc0ff"),MINT] if id==6 else [RED,Color("ff8434"),GOLD])[lane]
			draw_polyline(line,Color(col,.68),unit_size*1.1,true)
	var count := 9 if sample else 15
	for j in count:
		var u := fposmod(t*(.66 if id==3 else 1.24)+j/float(count),1.)
		var pulse := .72+.27*sin(t*4.3+j*5.2)
		var fade := 1.0-u*u
		var size := unit_size*fade*(0.46+0.9*pulse)
		# Do not triangulate sub-pixel hearts/stars as the trail expires.
		if size<.8: continue
		var at := pos+Vector2(-length*u,length*(u*(.24*sin(j*91.0+u*7.0)-.12)))
		match id:
			1:
				draw_circle(at,size,Color("6feafe85"),true,-1,true)
				draw_arc(at,size,0,TAU,16,Color(PAPER,fade),1.6,true)
				draw_circle(at-Vector2.ONE*size*.34,size*.24,Color(1,1,1,fade))
			2:
				badge_star(at,size*3,fade)
			3:
				draw_set_transform(at,u*5+j,Vector2(.74,1.37))
				draw_circle(Vector2.ZERO,size,Color(Color("ff79b5"),fade),true,-1,true)
				draw_circle(Vector2.ONE*size*.28,size*.61,Color(Color("ffe3eb"),fade))
				draw_set_transform(Vector2.ZERO)
			5:
				for k in 3:
					var v := Vector2.from_angle(k*PI/3+u*PI)*size*1.2
					draw_line(at-v,at+v,Color(Color("b8faff"),fade),2.1,true)
			8:
				var c := Color(Color("ff507e"),fade)
				for k in [-1,1]:
					draw_circle(at+Vector2(k*size*.46,0),size*.55,c,true,-1,true)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-size,0),at+Vector2(size,0),at+Vector2(0,size*1.25)]),c)
			9: icon(0,at,size*2.7,Color(1,1,1,fade))
			10:
				draw_line(at,at+Vector2(1.7,-.9)*size,Color(RED,fade),size*.86,true)
				jewel(at,size*.88,Color(GOLD,fade))
			11: legend(4,at,size*4,u*4.,Color(1,1,1,fade))
			_:
				var hue: Color = PALETTES[ship_id] if id==0 else GOLD if id==4 else PAPER
				jewel(at,size,Color(hue,fade))
				jewel(at,size*.5,Color(1,1,1,fade))

const LIGHT_SILVER := Color("e2fff7")
func badge_star(at: Vector2, size: float, fade: float):
	var star := PackedVector2Array()
	for i in 10:
		star.append(at+Vector2.from_angle(i*PI*.2-PI*.5)*size*(.51 if i%2==0 else .25))
	draw_colored_polygon(star,Color(GOLD,fade))
	jewel(at,size*.22,Color(PAPER,fade))

func flagship(ship_id: int, flag_id: int, wake_id: int, at: Vector2, width: float, angle: float, t: float, shade := Color.WHITE):
	var crystal: Vector2 = at+NOZZLES[ship_id].rotated(angle)*width
	wake_art(wake_id,crystal,width*.68,t,ship_id)
	if flag_id>0:
		var top: Vector2 = STAFFS[ship_id]
		var pin := at+top.rotated(angle)*width
		var base := at+Vector2(top.x*.72,.16).rotated(angle)*width
		draw_line(base,pin-Vector2(0,width*.115),DARK,width*.022,true)
		draw_line(base,pin-Vector2(0,width*.115),GOLD,width*.012,true)
		jewel(pin-Vector2(0,width*.127),width*.025,GOLD)
		var w := width*.32
		pennant(flag_id,pin-Vector2(w*.46,0),w,t,true)
	vessel(ship_id,at,width,angle,shade)
