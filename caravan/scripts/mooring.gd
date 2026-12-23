extends RefCounted
## Only the empty battlefield at camp can be saved. Regenerate the next
## leg from both native RNG states and the selected upgrade, no live objects.
const HULL := ["leg","hp","max_hp","charge","solar_damage","power","reload","volley","journey",
	"altitude","tilt","tow_y","wing_timer","repair_delay","last_lane","gold","defeated","cargo",
	"gun","perk","skin","wing","bolts","flag","wake","found_relics","skipper","precision","ice_wake"]
const ROUTE := ["passed","found","intercepted","swarm_best","hooked","stings","openings","risky"]

static func capture(r) -> Dictionary:
	assert(r.phase==r.Phase.CAMP and r.coast)
	var data := {"v":1,"job":r.coast.job,"state":{},"route":{},"offers":r.offers.duplicate(),
		"rng":r.rng.state,"timing":r.coast.timing.state,"log":r.coast.log.duplicate(true),
		"choice":-1,"fork":false}
	for key in HULL:
		data.state[key] = r.get(key)
	for key in ROUTE:
		data.route[key] = r.coast.get(key)
	return data

static func restore(r, data: Dictionary, levels := []):
	r.phase = r.Phase.CAMP
	for key in HULL:
		if data.state.has(key):
			r.set(key, data.state[key])
	for key in ROUTE:
		r.coast.set(key, data.route[key])
	r.coast.log.merge(data.log,true)
	r.offers.assign(data.offers)
	r.rng.state = data.rng
	r.coast.timing.state = data.timing
	# A campaign checkpoint precedes the choice. Apply only the difference
	# bought at the yard since it was captured, then apply its modifier once.
	if levels.size()==3:
		var extra := maxi(0,r.Economy.hull(levels[0])-r.max_hp)
		r.max_hp+=extra
		r.hp+=extra
		r.power=maxi(r.power,12+levels[1])
		r.solar_damage=maxi(r.solar_damage,r.Economy.sun(levels[2]))
	if data.choice in r.offers:
		r.choose(data.choice,data.fork)
