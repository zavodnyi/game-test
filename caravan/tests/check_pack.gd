extends SceneTree
# Validate the actual exported scene, including its attached script, before Gradle.
func _initialize():
	await process_frame
	var main = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	if main.get_script() == null or not main.has_method("_begin"):
		printerr("Exported game is missing its entry script")
		main.free()
		quit(1)
		return
	# A headless smoke test exits before real audio buffers can drain.
	main.captain.sound = false
	root.add_child(main)
	main._begin(1)
	main._process(0.12)
	var ok: bool = main.gallery.packed and main.gallery.textures.is_empty()
	ok = ok and main.page == main.Page.SAIL and main.trip.foes.size() == 1
	main._action("skins")
	ok = ok and main.page == main.Page.SKINS and main.Style.NAMES.size()==3
	for key in ["atelier","flagships","wings","achievements","keepsakes"]:
		ok = ok and main.tex(key).get_width() > 0
	main._go(main.Page.HOME)
	main._action("orders")
	main._action("launch")
	main._process(0.12)
	ok = ok and main.trip.order>=0 and main.trip.duration==90 and main.trip.legs()==1
	main._go(main.Page.HOME)
	main.demo=true
	main._action("practice")
	main._action("sail")
	ok = ok and main.trip.coast.job==main.Coast.Job.FLATS and main.tex("flotilla").get_width()==1536
	ok = ok and main.tex("curios").get_width()>0 and main.tex("saltchart").get_width()>0 and main.mixer.TRACKS.size()==7
	# Detect missing assets and unintended copies in a build, before Gradle.
	var count := 0
	for file in DirAccess.get_files_at("res://gallery"):
		var key := file.get_slice(".",0)
		var texture = main.tex(key)
		if texture == null or texture.get_width() <= 0:
			printerr("Broken packed texture ",file)
			ok = false
		count += 1
	ok = ok and count == 47 and main.gallery.textures.size() == main.Gallery.CAPACITY
	for name in main.mixer.TRACKS:
		ok = ok and ResourceLoader.exists("res://sound/%s.ogg" % name)
	for name in main.mixer.CUES:
		ok = ok and ResourceLoader.exists("res://sound/%s.wav" % name)
	print("CARAVAN_PACK_OK" if ok else "Broken first wave, wardrobe or contract")
	quit(0 if ok else 1)
