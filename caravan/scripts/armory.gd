extends RefCounted
## Aiming is shared, but every weapon has its own trigger and hit model.
enum Gun { FALCON, BOLT, SHOT, ICE }
const PERKS := [
	["Старт −16%","Заряд ×2"],
	["Взрыв","Три цели"],
	["Узкий сноп","Веером"],
	["Стужа","Осколки"]]
const TIPS := [
	["Держи прицел на цели","Переводи огонь после победы"],
	["Зажми до звона и отпусти","Пробивает врагов насквозь"],
	["Подпусти рой поближе","Дробь слабеет вдали"],
	["Замедляет первым ударом","Снова бей по льду"]]

static func windup(r) -> float:
	return (0.32 if r.perk==0 else 0.44) * r.reload/0.264

static func bolt(r):
	if r.trigger and r.volley <= 0 and r.draw_time >= windup(r):
		if r.settling > 0:
			r._acquire()
		r._fire()

static func fire(r, src: Vector2, dir: Vector2, shot: Dictionary):
	if r.gun == Gun.BOLT:
		if r.coast and r.coast.job==r.Coast.Job.RANGE:
			if r.bolts>=9:
				return
			r.coast.log.bolts += 1
		shot.power = roundi(shot.power*2.7)
		shot.v = dir*1620
		shot.pierced = []
		shot.blast = r.perk==0
		r.charge = mini(100,r.charge+2)
		r.volley = r.reload*0.8
		r.bolts += 1
		r.shots.append(shot)
	elif r.gun == Gun.ICE:
		shot.frost = true
		shot.power = roundi(shot.power*1.12)
		r.volley = r.reload*1.14
		r.shots.append(shot)
	elif r.gun == Gun.SHOT:
		r.volley = r.reload*2.52
		var pack := {"bees":0}
		for i in range(-2,3):
			var pellet := shot.duplicate()
			pellet.cloud = pack
			pellet.range = 0.0
			pellet.v = dir.rotated(i*(0.111 if r.perk==0 else 0.208))*1290
			pellet.power = roundi(shot.power*(1.13 if not i else 0.59))
			pellet.center = i==0
			if i:
				pellet.erase("key")
			r.shots.append(pellet)
	else:
		r.shots.append(shot)

static func contact(r, s: Dictionary, e: Dictionary) -> int:
	if s.get("frost",false) and s.focused:
		var repeat: bool = e.cold>0
		if e.kind not in r.Siege.BOSSES and e.kind not in r.Siege.PARTS and not e.has("role") and e.kind not in r.Siege.OBJECTS:
			e.cold=1.4 if r.perk==0 else .7
		if repeat and r.perk==1: return roundi(s.power*1.38)
		if e.kind in r.Siege.BOSSES: return roundi(s.power*1.16)
	if s.has("cloud"):
		var scale := clampf((827.0-s.range)/540.0,0.32,1.0)
		# Thin wings are vulnerable at close range. At a distance pellets scatter.
		if e.kind == r.Foe.BEE and s.focused and s.range<555:
			return maxi(12,s.power)
		if s.center and s.focused and (e.kind in r.Siege.BOSSES or e.kind in r.Siege.PARTS or e.kind==r.Foe.MORTAR or e.kind>=r.Foe.STONE):
			# Stationary targets never approach the cone. Give the centre
			# slug a reliable single hit even at a siege distance.
			return ceili(s.power*(1.65 if e.kind==r.Foe.MORTAR else 1.43 if r.perk else 1.35))
		if e.kind == r.Foe.MISSILE and is_same(s.get("key"),e):
			return maxi(12,s.power)
		return ceili(s.power*scale)
	return s.power

static func passed(r, s: Dictionary, e: Dictionary) -> bool:
	if s.has("cloud") and e.hp<=0 and e.kind==r.Foe.BEE:
		s.cloud.bees += 1
		if s.cloud.bees >= 3 and r.coast:
			r.coast.log.seals |= 4
	if not s.has("pierced"):
		return false
	s.pierced.append(e)
	if s.pierced.size() == 2 and r.coast:
		r.coast.log.seals |= 2
	return s.pierced.size() < (2 if r.perk==0 else 3)
