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

func vessel(id: int, pos: Vector2, width: float, angle := 0.0, color := Color.WHITE):
	if id==0:
		unit(-1,pos,width,angle,color)
	else:
		_sprite(SAILS,Rect2((id-1)%3*512,(id-1)/3*512,512,512),pos,width,angle,color)

func weapon(id: int,pos: Vector2,w: float, angle:=0.0,color:=Color.WHITE):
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
