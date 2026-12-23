extends "res://scripts/paint.gd"
## Shared painted UI. Numbers, labels, meters and hit areas stay in game units.
const TRIM = preload("res://art/frames.png")
const BADGES = preload("res://art/buttons.png")
const MEDALS = preload("res://art/medallions.png")

enum Finish { INK_PANEL, JADE_PANEL, AMBER, LAGOON, NAVY, DANGER, PLAQUE, RIBBON }
enum Badge { BACK, PAUSE, MUSIC, SOUND, HELP, SILENCE, MUTE, DIAL,
	MAP, HELM, ANVIL, SWORDS, LOCK, ARROW, STAR, BOOK }
# UVs are deliberately inset from neighbouring sprites, including the mip gutters.
const FACES := [
	Rect2(25,62,583,560), Rect2(644,62,585,560),
	Rect2(18,672,591,185), Rect2(640,672,596,185),
	Rect2(18,884,590,160), Rect2(640,884,596,160),
	Rect2(12,1072,605,134), Rect2(633,1072,609,163)
]
const GLYPHS := [
	Rect2(24,8,298,291), Rect2(327,8,296,291), Rect2(627,8,298,291), Rect2(929,8,298,291),
	Rect2(24,306,298,293), Rect2(327,306,296,293), Rect2(627,306,298,293), Rect2(929,306,298,293),
	Rect2(21,605,301,298), Rect2(325,605,298,298), Rect2(627,605,298,298), Rect2(928,605,302,298),
	Rect2(38,915,252,313), Rect2(323,915,247,313), Rect2(579,919,303,296), Rect2(879,917,372,315)
]
const MEDAL_CELL := 362
const EMPTY_STAR := Color("9289aa")

# Scale only the centre and straight edges. Cast corner pieces keep their shape
# on the long map footer, compact HUD strips and tall shipyard cards.
func trim(rect: Rect2, skin: Finish, shade := Color.WHITE):
	var src: Rect2 = FACES[skin]
	var corner := Vector2(115,43)
	var zoom := minf(rect.size.y / src.size.y, rect.size.x / 550.0)
	if skin in [Finish.INK_PANEL,Finish.JADE_PANEL]:
		corner = Vector2(174,172)
		zoom = clampf(minf(rect.size.x,rect.size.y)/710.0,0.22,0.46)
	elif skin == Finish.PLAQUE:
		zoom = minf(zoom,0.45)
	draw_set_transform(rect.position, 0, Vector2.ONE*zoom)
	RenderingServer.canvas_item_add_nine_patch(get_canvas_item(),Rect2(Vector2.ZERO,rect.size/zoom),
		src,TRIM.get_rid(),corner,corner,RenderingServer.NINE_PATCH_STRETCH,
		RenderingServer.NINE_PATCH_STRETCH,true,shade)
	draw_set_transform(Vector2.ZERO)

func panel(rect: Rect2, skin := Finish.INK_PANEL):
	trim(Rect2(rect.position+Vector2(0,5),rect.size),skin,Color("190d20c5"))
	trim(rect,skin)

func badge(id: Badge, at: Vector2, width: float, tint := Color.WHITE):
	_sprite(BADGES,GLYPHS[id],at,width,0.0,tint)

func medallion(id: int, at: Vector2, size: float, tint := Color.WHITE):
	if Coast.salt(id):
		var emblem:int=[0,1,2,4,3,8,5,9,3,7,10,6,13,9,14,15,7,12,11][id-Coast.Job.FLATS]
		frost_icon(emblem,at,size,tint)
		return
	if id>=Coast.Job.SLIDE:
		trophy(id-Coast.Job.SLIDE,at,size,tint)
		return
	if id>=12:
		stamp(id-12 if id<=16 else id-11,at,size,tint)
		return
	var uv := Rect2((id%4)*MEDAL_CELL,(id/4)*MEDAL_CELL,MEDAL_CELL,MEDAL_CELL)
	_sprite(MEDALS,uv,at,size,0.0,tint)

func stars(center: Vector2, mask: int, size: float):
	for i in 3:
		var at := center + Vector2((i-1)*size*1.04,-size*.12 if i==1 else 0)
		badge(Badge.STAR,at,size,Color.WHITE if mask & (1<<i) else EMPTY_STAR)

func fitted(s: String, px: int, width: float) -> int:
	while px > 15 and SANS.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width:
		px -= 1
	return px
