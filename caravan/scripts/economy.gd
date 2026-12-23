extends RefCounted
## Rules shared between combat, settlement, the chart and the balance audit.
## An old level always keeps its strength, whatever the current loadout.
const C = preload("res://scripts/coast.gd")
const F = preload("res://scripts/siege.gd").Foe
const COSTS := [270,640,1150,2100,3700,4450,5700]
const SALVAGE_PER_MINUTE := 70
const VIDEO_LIMIT := 150
const LEVELS := [0,0,0,1,1,1,2,2,2,2,3,3,3,3,3,4,4,4,4,4,4,5,5,5,5,5,5,5,5,6,6,6,6,6,6,6]

static func tier(job: int) -> int:
	if job<0 or job in C.KITS: return 0
	var pos := C.STORY.find(C.SIDE.get(job,job))
	if pos<0: return 0
	return mini(7 if C.salt(job) else 5,LEVELS[pos]+int(job in C.SIDE))

static func armor(kind: int,hp: int,rank: int) -> int:
	# Leave weak points, hazards and single-shot intercept windows intact.
	if kind in [F.RAIDER,F.SORCERER,F.GUARD,F.DART,F.RAM]:
		return roundi(hp*(1.+rank*.032))
	if kind in [F.SCORPION,F.QUEEN,F.DRAGON,F.LEVIATHAN,F.EMPRESS,F.MANTA]:
		return roundi(hp*(1.+rank*.018))
	return hp

static func impact(damage: int,rank: int) -> int:
	return roundi(damage*(1.+rank*.06))

static func salvage(r) -> int:
	# Count only targeted combat in this attempt. Banked cargo and kills
	# made before a saved camp cannot be collected again by reloading it.
	if r.endless or r.order>=0 or r.active_gold<=0: return 0
	var cap := floori(r.time*SALVAGE_PER_MINUTE/60.)
	return mini(cap,r.active_gold/2)

static func payment(r, first: int) -> int:
	if r.endless or r.order>=0: return 0
	if r.phase!=r.Phase.DELIVERED:
		return salvage(r)
	return r.gold+first

static func video(r) -> int:
	if r.endless or r.order>=0 or r.phase!=r.Phase.DELIVERED: return 0
	return mini(VIDEO_LIMIT,r.gold/2)

# Late ranks improve the margin for error only slightly.
static func hull(level:int) -> int:
	return 100+12*mini(5,level)+6*maxi(0,level-5)

static func sun(level:int) -> int:
	return 34+7*mini(5,level)+3*maxi(0,level-5)
