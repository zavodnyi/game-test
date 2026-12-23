extends "res://scripts/hud.gd"

const Mooring = preload("res://scripts/mooring.gd")
const World = preload("res://scripts/world.gd")
const Mixer = preload("res://scripts/audio.gd")
const STEP := 1.0 / 60
var sea := World.new()
var mixer := Mixer.new()
var video: Object
var pointer := -1
var last_point := Vector2.ZERO
var accumulator := 0.0
var unfocused := false
var entered := false
var settled := false

func _ready():
	# Keyboard equivalents for the two in-flight actions.
	for pair in [[&"dodge",[KEY_SHIFT,KEY_W,KEY_UP]],
			[&"flare",[KEY_SPACE]], [&"back",[KEY_ESCAPE,KEY_P]]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			for code in pair[1]:
				var key := InputEventKey.new()
				key.physical_keycode = code
				InputMap.action_add_event(pair[0],key)
	selected = captain.unlocked()
	sea.z_index = -1
	sea.top_level = true
	sea.visible = false
	add_child(sea)
	add_child(mixer)
	if Engine.has_singleton("CaravanBonus"):
		video = Engine.get_singleton("CaravanBonus")
		video.connect("video_result", _on_reward)
		ad_available = true
		demo = video.test_mode()
	get_viewport().size_changed.connect(_layout)
	_layout()
	entered = true
	_sound()

func _layout():
	position = (get_viewport_rect().size/2-CENTRE).round()
	sea.position = position
	sea.queue_redraw()
	queue_redraw()

func _go(next: Page):
	if next == Page.HOME:
		practice = false
	pressed.clear()
	pointer = -1
	if trip:
		trip.release_controls()
	page = next
	if page == Page.SAIL:
		var track := 0
		if trip.place() in [Coast.Place.WELLS,Coast.Place.BEACON,Coast.Place.BAZAAR,Coast.Place.NIGHT]:
			track = 1
		elif trip.place() in [Coast.Place.HIVE,Coast.Place.FORT]:
			track = 2
		elif trip.place() >= Coast.Place.SALT:
			track = 6 if trip.coast and trip.coast.job in Coast.BOSS_JOBS and trip.leg else 5
		elif trip.place() >= Coast.Place.AQUEDUCT:
			track = 4 if trip.place() in [Coast.Place.SHRINE,Coast.Place.FOUNDRY,Coast.Place.VOLCANO] else 3
		mixer.theme(track)
	elif page in [Page.CHART,Page.HOME]:
		mixer.theme(0)
	phase_time = 0.0
	targets.clear()
	sea.visible = page in [Page.SAIL, Page.STOP, Page.FORK, Page.PAUSE, Page.TALLY]
	sea.queue_redraw()
	queue_redraw()
	_sound()

func _sound():
	if entered:
		mixer.sync(captain,ad_wait or unfocused or page==Page.PAUSE)

func _notification(what: int):
	if not entered or not is_inside_tree():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			unfocused = true
			pressed.clear()
			if page == Page.SAIL:
				_go(Page.PAUSE)
			_sound()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			unfocused = false
			_sound()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()

func _begin(route_seed := 0, mission := -1, restore := false, contract := -1, endless := false):
	if practice:
		if not demo or mission < 0 or mission >= Coast.COUNT:
			return
	elif mission != -1 and not captain.available(mission):
		return
	first_award = 0
	new_relic = -1
	unlock_news = ""
	var look := _current_look()
	trip = Run.new(([5,5,5] if Coast.salt(mission) else [2,2,2]) if practice else captain.levels,route_seed,storm,mission,
		trial_wing if practice else captain.wing,
		trial_gun if practice else captain.gun, trial_traits[trial_gun] if practice else captain.traits[captain.gun],
		look[0],contract,Orders.today() if contract>=0 else -1,endless,trial_skipper if practice else captain.skipper)
	trip.flag=look[1]
	trip.wake=look[2]
	trip.found_relics=0 if practice else captain.relics
	if restore:
		Mooring.restore(trip,captain.camp,captain.levels)
	trip.effect.connect(_cue)
	sea.start(trip)
	accumulator = 0
	awarded = false
	settled = false
	toast_time = 0
	_go(Page.STOP if trip.phase==Run.Phase.CAMP else Page.SAIL)

func _continue():
	if not captain.camp.is_empty():
		practice = false
		selected = captain.camp.job
		_begin(1,selected,true)

func _choose(risk := false):
	if not practice and trip.coast and not captain.camp.is_empty():
		captain.camp.choice = pending
		captain.camp.fork = risk
		_save()
	trip.choose(pending,risk)
	_go(Page.SAIL)

func _cue(kind: String, _at: Vector2, _amount: int):
	match kind:
		"counter","parry","mirror","fracture": mixer.cue("pickup")
		"dodge": mixer.cue("gate")
		"pair","free": mixer.cue("rescue")
		"ore","link": mixer.cue("pickup")
		"exposed": mixer.cue("gate")
		"barrier","shell": mixer.cue("shield")
		_: mixer.cue(kind)

func _finish(abandon := false):
	if settled:
		return
	settled = true
	var victory := trip.phase == Run.Phase.DELIVERED
	if practice:
		bonus = 0
		_go(Page.TALLY)
		mixer.cue("win" if victory else "loss")
		return
	if trip.endless:
		bonus=0
		trip.gold=0
		captain.high_score=maxi(captain.high_score,trip.score)
		_save()
		_go(Page.TALLY)
		mixer.cue("loss")
		return
	var old := Style.unlocks(captain)
	if trip.order>=0:
		bonus = 0
		trip.gold=captain.complete_order(trip.order,trip.order_day,trip.stars())
		if victory:
			_save()
			_collect_news(old)
		_go(Page.TALLY)
		mixer.cue("win" if victory else "loss")
		return
	var news := ""
	if trip.coast:
		var job := trip.coast.job
		# A checkpoint holds the first half until victory. The new attempt
		# still earns salvage, independent of the stored wallet.
		if job not in Coast.KITS and (victory or abandon):
			captain.camp = {}
		var before := captain.seals
		captain.seals |= trip.coast.log.seals
		if victory and trip.coast.mastered():
			match job:
				Coast.Job.TENT: captain.seals |= 8
				Coast.Job.SILK: captain.seals |= 16
				Coast.Job.CORSAIR: captain.seals |= 32
		if before != captain.seals:
			news = "Новая печать в журнале!"
		if victory and not captain.stars[job] and job in Coast.SIDE.values():
			news = "В атласе открыты дополнительные задания"
		if victory and not captain.stars[job] and job in [Coast.Job.MAIL,Coast.Job.TENT]:
			news = "На верфи открыта " + ("баллиста!" if job==Coast.Job.MAIL else "картечница!")
		if victory and job==Coast.Job.KEEP and not captain.stars[job]:
			news="Открыты Мира, «Ледокол» и верфь VI"
		if victory and job==Coast.Job.MIRAGE and not captain.stars[job]:
			news="Открыта верфь VII"
	if victory and trip.coast:
		var item := Style.relic(trip)
		if item>=0 and not (captain.relics & (1<<item)):
			new_relic=item
			captain.relics |= 1<<item
		first_award = captain.mark(trip.coast.job,trip.stars())
	trip.gold=Run.Economy.payment(trip,first_award)
	_collect_news(old)
	captain.complete(trip.gold,victory)
	_save()
	bonus = Run.Economy.video(trip)
	_go(Page.TALLY)
	if news:
		_notify(news)
	mixer.cue("win" if victory else "loss")

func _collect_news(old: Array):
	var names := PackedStringArray()
	for item in Style.unlocks(captain):
		if not item in old:
			names.append(item)
	unlock_news = "\n".join(names)

func _apply_style(purchase: bool):
	if practice:
		if not purchase:
			trial_look[fitting_tab]=fitting_id
		return
	var old := captain.outfit()
	var coins: int = captain.wallet
	var bits: int = captain.purchases[fitting_tab]
	if not captain.equip(fitting_tab,fitting_id,purchase):
		return
	if not captain.save():
		captain.looks[captain.slot]=old
		captain.wallet=coins
		captain.purchases[fitting_tab]=bits
		_notify("Не удалось сохранить облик")
		return
	mixer.cue("buy" if purchase else "pickup")

func _save():
	if not captain.save():
		_notify("Не удалось сохранить прогресс")

func _notify(message: String):
	toast = message
	toast_time = 2.8

func _on_reward(result: String):
	if page != Page.TALLY or not ad_wait or awarded:
		return
	ad_wait = false
	_sound()
	if result == "earned":
		awarded = true
		captain.wallet += bonus
		_save()
		mixer.cue("buy")
	else:
		_notify("Видео пропущено" if result == "skipped" else "Видео недоступно. Награда за рейс сохранена")

func _process(dt: float):
	if unfocused:
		return
	timer += dt
	phase_time += dt
	toast_time -= dt
	if page == Page.SAIL:
		accumulator += minf(dt,0.12)
		while accumulator >= STEP and page == Page.SAIL:
			trip.step(STEP)
			accumulator -= STEP
			if trip.phase == Run.Phase.CAMP:
				if trip.coast and not practice:
					captain.camp = Mooring.capture(trip)
					_save()
				_go(Page.STOP)
				mixer.cue("camp")
			elif trip.phase in [Run.Phase.WRECK,Run.Phase.DELIVERED,Run.Phase.MISSED]:
				_finish()
		sea.update(dt)
	queue_redraw()

func _action(key: String):
	if ad_wait:
		return
	mixer.cue("tap")
	match key:
		"modes": _go(Page.MODES)
		"survival": _begin(0,-1,false,-1,true)
		"start": _begin()
		"practice":
			if demo and page == Page.HOME:
				practice = true
				trial_wing = captain.wing
				trial_gun = captain.gun
				trial_look = captain.outfit()
				trial_traits = captain.traits.duplicate()
				trial_skipper=captain.skipper
				selected = Coast.Job.FLATS
				_go(Page.CHART)
		"chart":
			if page == Page.HOME:
				selected = captain.unlocked()
			elif page == Page.TALLY and trip.coast:
				selected = trip.coast.job
				var order := Coast.STORY if selected in Coast.STORY else Coast.SIDE.keys()
				var at := order.find(selected)
				if trip.phase==Run.Phase.DELIVERED and at+1<order.size() and (practice or captain.available(order[at+1])):
					selected = order[at+1]
			_go(Page.CHART)
		"index": _go(Page.INDEX)
		"region","previous","map_0","map_1","map_2","map_3","map_4","map_5","map_6","map_7","map_8","map_9","map_10","map_11":
			toast_time = 0
			var pos:=Coast.PAGE_ORDER.find(Coast.sheet(selected))
			var idx:int=Coast.PAGE_ORDER[posmod(pos+(1 if key=="region" else -1),Coast.PAGES.size())]
			if key.begins_with("map_"):
				idx = key.get_slice("_",1).to_int()
			var jobs: Array = Coast.PAGES[idx]
			selected = jobs[0]
			for id in jobs:
				if practice or not captain.available(id): break
				selected = id
				if not captain.stars[id]: break
			_go(Page.CHART)
		"current":
			selected = Coast.SIDE.get(selected,captain.unlocked())
			_go(Page.CHART)
		"orders":
			if page==Page.HOME: order_index=Orders.featured(Orders.today())
			_go(Page.ORDERS)
		"launch":
			if page==Page.ORDERS: _begin(0,-1,false,order_index)
		"sail","retry":
			if page==Page.TALLY and trip.order>=0:
				_begin(0,-1,false,trip.order)
			elif not practice and not captain.camp.is_empty() and selected not in Coast.KITS:
				if key=="retry":
					_continue()
				else:
					_go(Page.REPLACE)
			else:
				_begin(0,selected)
		"continue": _continue()
		"replace":
			if page==Page.REPLACE:
				captain.camp = {}
				_save()
				_begin(0,selected)
		"skipper0","skipper1":
			var id:=key.right(1).to_int()
			if page==Page.CAPTAINS and (not id or practice or captain.stars[Coast.Job.KEEP]):
				if practice: trial_skipper=id
				else:
					captain.skipper=id
					_save()
				_go(Page.CHART if dock_from==Page.CHART else Page.ARSENAL)
		"arsenal","log","skins","relics","captains":
			if page in [Page.HOME,Page.CHART,Page.YARD]:
				dock_from = page
			if key=="skins":
				fitting_tab=0
				fitting_id=_current_look()[0]
			if key=="relics":
				for n in range(relic_id/6*6,relic_id/6*6+6):
					if not (captain.relics & (1<<n)):
						relic_id=n
						break
			_go({"arsenal":Page.ARSENAL,"log":Page.LOG,"skins":Page.SKINS,"relics":Page.RELICS,"captains":Page.CAPTAINS}[key])
		"locate":
			var job: int = Style.ROUTES[relic_id]
			if not practice and not captain.available(job):
				job=Coast.SIDE.get(job,job)
				while not captain.available(job):
					job=Coast.STORY[Coast.STORY.find(job)-1]
			selected=job
			_go(Page.CHART)
		"prev_album","next_album":
			relic_id=posmod(relic_id/6+(1 if key=="next_album" else -1),3)*6
		"relic_skin":
			fitting_tab=0 if relic_id<6 else 2
			fitting_id=7 if relic_id<6 else 9+relic_id/6
			_go(Page.SKINS)
		"equip":
			if page==Page.SKINS:
				_apply_style(false)
				_go(Page.SKINS)
		"purchase":
			if page==Page.SKINS and not practice and not Style.owns(captain,fitting_tab,fitting_id):
				var price := Style.price(fitting_tab,fitting_id)
				if price>0 and price<=captain.wallet: _go(Page.PURCHASE)
		"cancel_style": _go(Page.SKINS)
		"buy_style":
			if page==Page.PURCHASE:
				_apply_style(true)
				_go(Page.SKINS)
		"dock_back": _go(dock_from)
		"camp": _go(Page.STOP)
		"water":
			if page==Page.STOP and trip.water_repair():
				if not practice:
					captain.camp = Mooring.capture(trip)
					_save()
				mixer.cue("pickup")
		"detour","assault":
			if page == Page.FORK:
				_choose(key=="assault")
		"escort": _go(Page.ESCORT)
		"difficulty":
			storm = not storm
			_notify("Пираты сильнее. За победу +180 монет" if storm else "Обычный рейс")
		"help":
			guide_page = 0
			_go(Page.HELP)
		"guide": guide_page = (guide_page+1)%4
		"home": _go(Page.HOME)
		"yard","cancel": _go(Page.YARD)
		"pause": _go(Page.PAUSE)
		"quit":
			trip.phase = Run.Phase.WRECK
			_finish(true)
		"resume": _go(Page.SAIL)
		"sun": trip.sun()
		"music","audio":
			if key == "music":
				captain.music = not captain.music
			else:
				captain.sound = not captain.sound
			_save()
			_sound()
		"buy":
			if page == Page.CONFIRM and captain.buy(pending):
				_save()
				mixer.cue("buy")
			_go(Page.YARD)
		"reward":
			if page == Page.TALLY and ad_available and bonus > 0 and not awarded:
				ad_wait = true
				_sound()
				video.request_video()
		_:
			if key.begins_with("job") and page == Page.CHART:
				var id := key.trim_prefix("job").to_int()
				if id in Coast.PAGES[Coast.sheet(selected)] and (practice or captain.available(id)):
					selected = id
					phase_time = 0
					toast_time = 0
				else:
					_notify("Сначала пройди «%s»" % Coast.LABELS[Coast.SIDE.get(id,captain.unlocked())])
			elif key.begins_with("gun") and page==Page.ARSENAL:
				var id := key.right(1).to_int()
				if practice:
					trial_gun = id
				elif captain.has_arm(id):
					captain.gun = id
					_save()
			elif key.begins_with("trait") and page==Page.ARSENAL:
				var id := key[5].to_int()
				if practice:
					trial_traits[id] = key.right(1).to_int()
				elif captain.has_arm(id):
					captain.traits[id] = key.right(1).to_int()
					_save()
			elif page==Page.SKINS:
				var id := key.get_slice("_",1).to_int()
				if key.begins_with("category_") and id in range(3):
					fitting_tab=id
					fitting_id=_current_look()[id]
				elif key.begins_with("fitting_") and Style.valid(fitting_tab,id):
					fitting_id=id
				elif key.begins_with("slot_") and not practice and id in range(3):
					captain.slot=id
					fitting_id=_current_look()[fitting_tab]
					_save()
				_go(Page.SKINS)
			elif key.begins_with("relic_") and page==Page.RELICS:
				relic_id=key.get_slice("_",1).to_int()
			elif key.begins_with("order_") and page==Page.ORDERS:
				order_index=key.right(1).to_int()
			elif key.begins_with("wing") and page == Page.ESCORT:
				if practice:
					trial_wing = key.right(1).to_int()
				else:
					captain.wing = key.right(1).to_int()
					_save()
				_go(Page.CHART)
			elif key.begins_with("pick") and page == Page.STOP:
				pending = trip.offers[key.right(1).to_int()]
				if trip.coast and trip.coast.job in Coast.FORKS:
					_go(Page.FORK)
				else:
					_choose()
			elif key.begins_with("upgrade") and page == Page.YARD:
				pending = key.right(1).to_int()
				if captain.levels[pending]>=captain.rank_limit(): return
				var missing: int = Profile.COSTS[captain.levels[pending]] - captain.wallet
				if missing <= 0:
					_go(Page.CONFIRM)
				else:
					_notify("Не хватает монет  •  %d" % missing)

func _back():
	if ad_wait:
		return
	match page:
		Page.PAUSE: _go(Page.SAIL)
		Page.STOP:
			if trip.coast and not practice: _go(Page.HOME)
		Page.SAIL: _go(Page.PAUSE)
		Page.FORK: _go(Page.STOP)
		Page.CONFIRM: _go(Page.YARD)
		Page.INDEX,Page.ESCORT,Page.REPLACE: _go(Page.CHART)
		Page.ARSENAL,Page.LOG,Page.SKINS,Page.RELICS,Page.CAPTAINS: _go(dock_from)
		Page.PURCHASE: _go(Page.SKINS)
		Page.ORDERS: _go(Page.HOME)
		Page.TALLY:
			if trip.order>=0:
				_go(Page.ORDERS)
			elif trip.coast:
				_action("chart")
			else:
				_go(Page.HOME)
		Page.MODES, Page.YARD, Page.HELP, Page.CHART: _go(Page.HOME)
		Page.HOME:
			if OS.has_feature("android"):
				get_tree().quit()

func _button_at(p: Vector2) -> String:
	for name in targets:
		if targets[name].has_point(p):
			return name
	return ""

func _input(e: InputEvent):
	if not entered or ad_wait or unfocused:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.is_action_pressed("back"):
			_back()
		elif e.is_action_pressed("flare") and page == Page.SAIL:
			trip.sun()
		elif e.is_action_pressed("dodge") and page == Page.SAIL:
			trip.dodge()
	elif e is InputEventScreenTouch:
		var p := to_local(e.position)
		var key := _button_at(p)
		if e.pressed:
			# Resolve on touch-down. An earlier hold/drag cannot redeem a later warning.
			if page == Page.SAIL and DODGE_ZONE.has_point(p):
				trip.dodge()
			elif key:
				pressed[e.index] = key
			elif page == Page.SAIL and pointer == -1 and p.x >= 318:
				pointer = e.index
				last_point = p
				trip.steer(p)
		else:
			if pointer == e.index:
				pointer = -1
				if e.canceled:
					trip.release_controls()
				else:
					trip.stop_shooting()
			var expected: String = pressed.get(e.index,"")
			pressed.erase(e.index)
			if not e.canceled and key != "" and expected == key:
				_action(key)
	elif e is InputEventScreenDrag and page == Page.SAIL:
		var p := to_local(e.position)
		# Tiny touch jitter must not silently acquire a new target after a kill.
		if e.index == pointer and p.distance_squared_to(last_point) >= Run.DRAG_SLOP * Run.DRAG_SLOP:
			last_point = p
			trip.steer(p)
