extends "res://scripts/hud.gd"

const World = preload("res://scripts/world.gd")
const Mixer = preload("res://scripts/audio.gd")
const STEP := 1.0 / 60
var sea := World.new()
var mixer := Mixer.new()
var video: Object
var pointer := -1
var accumulator := 0.0
var unfocused := false
var entered := false
var settled := false

func _ready():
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
	if trip:
		trip.stop_shooting()
	page = next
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

func _begin(route_seed := 0):
	trip = Run.new(captain.levels,route_seed,storm)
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
			trip.step(STEP)
			accumulator -= STEP
			if trip.phase == Run.Phase.CAMP:
				_go(Page.STOP)
				mixer.cue("camp")
			elif trip.phase in [Run.Phase.WRECK,Run.Phase.DELIVERED]:
				_finish()
		sea.update(dt)
	queue_redraw()

func _action(key: String):
	if ad_wait:
		return
	mixer.cue("tap")
	match key:
		"start": _begin()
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
			if key.begins_with("pick") and page == Page.STOP:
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
		Page.YARD, Page.HELP, Page.TALLY: _go(Page.HOME)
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
		if e.keycode in [KEY_P,KEY_ESCAPE]:
			_back()
		elif e.keycode == KEY_SPACE and page == Page.SAIL:
			trip.sun()
	elif e is InputEventScreenTouch:
		var p := to_local(e.position)
		var key := _button_at(p)
		if e.pressed:
			if key:
				pressed[e.index] = key
			elif page == Page.SAIL and pointer == -1:
				pointer = e.index
				trip.steer(p)
		else:
			if pointer == e.index:
				pointer = -1
				trip.stop_shooting()
			var expected: String = pressed.get(e.index,"")
			pressed.erase(e.index)
			if not e.canceled and key != "" and expected == key:
				_action(key)
	elif e is InputEventScreenDrag and e.index == pointer and page == Page.SAIL:
		trip.steer(to_local(e.position))
