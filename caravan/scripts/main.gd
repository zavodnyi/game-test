extends "res://scripts/hud.gd"

const World = preload("res://scripts/world.gd")
const Mixer = preload("res://scripts/audio.gd")
const STEP := 1.0 / 60
var sea := World.new()
var mixer := Mixer.new()
var video: Object
var pointer := -1
var helm := -1
var keyboard_helm := false
var accumulator := 0.0
var unfocused := false
var entered := false
var settled := false

func _ready():
	# Named keyboard actions for testing the same movement on a PC.
	for pair in [[&"rise",[KEY_W,KEY_UP]], [&"descend",[KEY_S,KEY_DOWN]],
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
	pressed.clear()
	pointer = -1
	helm = -1
	keyboard_helm = false
	if trip:
		trip.release_controls()
	page = next
	if page == Page.SAIL:
		var track := 0
		if trip.place() in [Coast.Place.WELLS,Coast.Place.BEACON]:
			track = 1
		elif trip.place() in [Coast.Place.HIVE,Coast.Place.FORT]:
			track = 2
		mixer.theme(track)
	elif page in [Page.CHART,Page.HOME]:
		mixer.theme(0)
	phase_time = 0.0
	targets.clear()
	sea.visible = page in [Page.SAIL, Page.STOP, Page.PAUSE, Page.TALLY]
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

func _begin(route_seed := 0, mission := -1):
	if mission > captain.unlocked():
		return
	first_award = 0
	trip = Run.new(captain.levels,route_seed,storm,mission,captain.wing)
	trip.effect.connect(_cue)
	sea.start(trip)
	accumulator = 0
	awarded = false
	settled = false
	toast_time = 0
	_go(Page.SAIL)

func _cue(kind: String, _at: Vector2, _amount: int):
	mixer.cue(kind)

func _finish():
	if settled:
		return
	settled = true
	var victory := trip.phase == Run.Phase.DELIVERED
	if victory and trip.coast:
		first_award = captain.mark(trip.coast.job,trip.stars())
		trip.gold += first_award
	captain.complete(trip.gold,victory)
	_save()
	bonus = trip.gold / 2
	_go(Page.TALLY)
	mixer.cue("win" if victory else "loss")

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
			if helm < 0:
				var axis := Input.get_axis("rise","descend")
				if not is_zero_approx(axis):
					keyboard_helm = true
					trip.lift(trip.altitude + axis * Run.HEIGHT_SPEED * STEP)
				elif keyboard_helm:
					trip.hold_height()
					keyboard_helm = false
			trip.step(STEP)
			accumulator -= STEP
			if trip.phase == Run.Phase.CAMP:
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
		"start": _begin()
		"chart":
			if page == Page.HOME:
				selected = captain.unlocked()
			elif page == Page.TALLY and trip.coast:
				selected = mini(captain.unlocked(),trip.coast.job + int(trip.phase==Run.Phase.DELIVERED))
			_go(Page.CHART)
		"sail","retry": _begin(0,selected)
		"escort": _go(Page.ESCORT)
		"difficulty":
			storm = not storm
			_notify("Пираты сильнее. За победу +180 монет" if storm else "Обычный рейс")
		"help": _go(Page.HELP)
		"home": _go(Page.HOME)
		"yard","cancel": _go(Page.YARD)
		"pause": _go(Page.PAUSE)
		"quit":
			trip.phase = Run.Phase.WRECK
			_finish()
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
				var id := key.right(1).to_int()
				if id <= captain.unlocked():
					selected = id
					phase_time = 0
					toast_time = 0
				else:
					_notify("Сначала пройди «%s»" % Coast.LABELS[captain.unlocked()])
			elif key.begins_with("wing") and page == Page.ESCORT:
				captain.wing = key.right(1).to_int()
				_save()
				_go(Page.CHART)
			elif key.begins_with("pick") and page == Page.STOP:
				trip.choose(trip.offers[key.right(1).to_int()])
				_go(Page.SAIL)
			elif key.begins_with("upgrade") and page == Page.YARD:
				pending = key.right(1).to_int()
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
		Page.SAIL: _go(Page.PAUSE)
		Page.CONFIRM: _go(Page.YARD)
		Page.ESCORT: _go(Page.CHART)
		Page.TALLY:
			if trip.coast:
				_action("chart")
			else:
				_go(Page.HOME)
		Page.YARD, Page.HELP, Page.CHART: _go(Page.HOME)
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
	elif e is InputEventScreenTouch:
		var p := to_local(e.position)
		var key := _button_at(p)
		if e.pressed:
			if key:
				pressed[e.index] = key
			elif page == Page.SAIL:
				# Once captured, a finger stays with its control across the divider.
				if p.x < HELM_END:
					if helm == -1:
						helm = e.index
						keyboard_helm = false
						trip.lift(p.y)
				elif pointer == -1:
					pointer = e.index
					trip.steer(p)
		else:
			if helm == e.index:
				helm = -1
				trip.hold_height()
			if pointer == e.index:
				pointer = -1
				trip.stop_shooting()
			var expected: String = pressed.get(e.index,"")
			pressed.erase(e.index)
			if not e.canceled and key != "" and expected == key:
				_action(key)
	elif e is InputEventScreenDrag and page == Page.SAIL:
		if e.index == pointer:
			trip.steer(to_local(e.position))
		elif e.index == helm:
			trip.lift(to_local(e.position).y)
