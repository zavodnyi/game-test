extends SceneTree
# Exercise real threaded decoding, transitions, cache eviction and interruption
# using the APK's data, but without an Android SDK or a paid profile.
var game
var failed := false

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ",label)
		failed = true

func visible_screen():
	for i in 600:
		await RenderingServer.frame_post_draw
		check(game.gallery.textures.size() <= game.Gallery.CAPACITY, "Texture budget")
		check(game.gallery.running.size() <= game.Gallery.WORKERS, "Worker budget")
		if game.loading.is_empty() and not game.targets.is_empty():
			return
		check(game.targets.is_empty(), "Hidden controls")
	printerr("Timeout ", game.page, " ", game.loading)
	quit(1)

func _initialize():
	await process_frame
	game = load("res://main.tscn").instantiate()
	game.streaming = true
	var profile = game.Profile.new("user://loading-%d.cfg" % Time.get_ticks_usec())
	profile.sound = false
	profile.music = false
	profile.last_paid = game.Orders.today()
	game.captain = profile
	game.demo = true
	root.add_child(game)
	check(game.gallery.packed, "Needs the Android export")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await visible_screen()
	check(game.gallery.textures.size() == 5 and not game.gallery.textures.has("curios"), "No daily reward icon")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	# Change plans while assets for the campaign are still pending.
	await process_frame
	for key in ["skins","dock_back","practice","index","map_0","home","orders","home","modes","home","practice"]:
		check(key in game.targets, "Missing control " + key)
		game._action(key)
		await visible_screen()
	check(game.gallery.textures.size() == game.Gallery.CAPACITY, "Cache was never recycled")
	check("sail" in game.targets, "Ready to sail")
	game._action("sail")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await visible_screen()
	check(game.page == game.Page.PAUSE and game.trip.time == 0.0, "Pause during loading")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game._action("resume")
	await visible_screen()
	await process_frame
	await RenderingServer.frame_post_draw
	check(game.page == game.Page.SAIL and game.trip.time > 0.0, "Flight resumed")
	check(game.mixer.players.is_empty() and not game.mixer.music.stream, "Muted profile loaded audio")
	game._go(game.Page.HOME)
	# Exit with queued reads, including those started by the previous page.
	game.free()
	print("STREAMING_FAIL" if failed else "STREAMING_OK")
	quit(1 if failed else 0)
