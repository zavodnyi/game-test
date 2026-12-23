extends SceneTree
# Cold process, warm filesystem. Use an actual display, and load the scene
# dynamically so its old preload() work is inside the measurement window.
class Host:
	extends RefCounted
	var reports := 0
	func port_ready():
		reports += 1

var game
var streamed := false
var failed := false
var began := 0
var last := 0

func _initialize():
	await process_frame
	began = Time.get_ticks_msec()
	last = began
	game = load("res://main.tscn").instantiate()
	streamed = "streaming" in game
	if streamed:
		game.streaming = true
		game.video = Host.new()
	game.captain = game.Profile.new("user://startup-%d.cfg" % Time.get_ticks_usec())
	game.demo = true
	root.add_child(game)
	await rendered("chart")
	report("home")
	if streamed:
		verify(game.gallery.packed, "Android assets missing")
		verify(game.gallery.textures.size() <= 6, "Port decoded unrelated textures")
		verify(game.mixer.players.is_empty() and game.mixer.music.stream != null, "Incorrect initial mix")
	press("chart")
	await rendered("sail")
	report("map")
	press("sail")
	await rendered("pause")
	report("battle")
	verify(game.trip != null and game.sea.visible, "Flight is hidden")
	if streamed:
		verify(game.video.reports == 1, "Missing or repeated port marker")
		verify(game.sea.gallery == game.gallery, "Duplicate texture cache")
		verify(game.gallery.textures.size() <= game.Gallery.CAPACITY, "Cache limit")
		verify(game.mixer.players.has("tap"), "Missing UI sound")
	press("pause")
	await rendered("resume")
	verify(game.page == game.Page.PAUSE, "Pause")
	# Let the audio server release the last stream before ending the process.
	game.mixer.music.stop()
	game.mixer.music.stream = null
	game.mixer.sync(game.captain, true)
	await create_timer(0.25).timeout
	print("STARTUP_FAIL" if failed else "STARTUP_OK")
	quit(1 if failed else 0)

func rendered(key: String):
	for i in 600:
		await RenderingServer.frame_post_draw
		if game.targets.has(key):
			return
		if streamed and game.page == game.Page.SAIL and not game.loading.is_empty():
			verify(game.trip.time == 0.0, "Combat advanced behind the loading screen")
	printerr("No interactive frame for ", key, " ", game.targets.keys())
	quit(1)

func press(key: String):
	var point: Vector2 = game.targets[key].get_center() + game.position
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = point
		game._input(e)

func verify(condition: bool, label: String):
	if not condition:
		failed = true
		printerr("FAIL ",label)

func report(label: String):
	var now := Time.get_ticks_msec()
	var count := 0
	if streamed:
		count = game.gallery.textures.size()
	else:
		for file in ResourceLoader.list_directory("res://art"):
			if file.ends_with(".png") and ResourceLoader.has_cached("res://art/"+file):
				count += 1
	print("STARTUP ",label," elapsed_ms=",now-began," stage_ms=",now-last,
		" textures=",count," graphics_bytes=",int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	last = now
