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
	var ok: bool = main.page == main.Page.SAIL and main.trip.foes.size() == 1
	main._action("skins")
	ok = ok and main.page == main.Page.SKINS and main.Style.NAMES.size()==3
	ok = ok and main.ATELIER.get_width()>0 and main.FLAGSHIPS.get_width()>0 and main.WINGS.get_width()>0 and main.CRAG_BADGES.get_width()>0 and main.TREASURES.get_width()>0
	main._go(main.Page.HOME)
	main._action("orders")
	main._action("launch")
	main._process(0.12)
	ok = ok and main.trip.order>=0 and main.trip.duration==90 and main.trip.legs()==1
	main._go(main.Page.HOME)
	main.demo=true
	main._action("practice")
	main._action("sail")
	ok = ok and main.trip.coast.job==main.Coast.Job.FLATS and main.FLOTILLA.get_width()==1536
	ok = ok and main.CURIOS.get_width()>0 and main.SALTCHART.get_width()>0 and main.mixer.TRACKS.size()==7
	print("CARAVAN_PACK_OK" if ok else "Broken first wave, wardrobe or contract")
	quit(0 if ok else 1)
