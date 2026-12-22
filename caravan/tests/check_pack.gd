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
	root.add_child(main)
	main._begin(1)
	main._process(0.12)
	var ok: bool = main.page == main.Page.SAIL and main.trip.foes.size() == 1
	print("CARAVAN_PACK_OK" if ok else "Broken first wave")
	quit(0 if ok else 1)
