extends SceneTree
# No network or advertising SDK. Use an isolated save slot per run.
const Run = preload("res://scripts/voyage.gd")
const Profile = preload("res://scripts/profile.gd")
var failures := 0
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func _initialize():
	await process_frame
	var file := "user://test-%d.cfg" % Time.get_ticks_usec()
	var p = Profile.new(file)
	check(not p.buy(0) and p.wallet == 0,"no overdraft")
	p.wallet = 99999
	p.stars[Run.Coast.Job.KEEP]=1
	p.stars[Run.Coast.Job.MIRAGE]=1
	for part in 3:
		for i in Profile.LIMIT:
			var before: int = p.wallet
			check(p.buy(part) and p.wallet == before - Profile.COSTS[i], "price")
		check(not p.buy(part), "max level")
	p.music = false
	p.sound = false
	check(p.save(),"save")
	var copy := Profile.new(file)
	check(copy.wallet == p.wallet and copy.levels == p.levels and not copy.music, "reload")
	var game = preload("res://main.tscn").instantiate()
	game.captain = copy
	root.add_child(game)
	game._begin(7)
	game.trip.gold = 31
	var balance: int = copy.wallet
	game.trip.phase=Run.Phase.DELIVERED
	game._finish()
	game._finish()
	check(game.page == game.Page.TALLY and copy.runs == 1 and copy.wallet == balance+31, "credit exactly once")
	game._on_reward("earned")
	check(copy.wallet == balance+31, "reject unsolicited reward")
	for status in ["unavailable","skipped","earned","earned"]:
		game.ad_wait = not game.awarded
		game._on_reward(status)
		check(copy.wallet == balance+(46 if status == "earned" else 31), "video "+status)
	check(Profile.new(file).wallet == balance+46, "persist bonus")
	game._begin(7)
	var r = game.trip
	r.steer(Vector2(840,360))
	r.stop_shooting()
	check(r.shots.size()==1, "short tap")
	r._spawn(Run.Foe.RAM, 700)
	r.charge = 100
	r.threats.append({"p": Vector2(640,354)})
	r.sun()
	var hp: int = r.foes[0].hp
	r.sun()
	check(r.foes[0].hp == hp and hp < 72 and r.charge == 0 and r.threats.is_empty(),"charge consumed once")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var elapsed: float = r.time
	game._process(0.5)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.page == game.Page.PAUSE and elapsed == r.time, "background pause")
	game._action("resume")
	check(game.page == game.Page.SAIL and not r.trigger, "no stuck fingers")
	r._finish_leg()
	var initial: int = r.leg
	r.choose(888)
	check(r.leg == initial, "no unknown upgrades")
	r.choose(Run.Mod.FREIGHT)
	r.choose(Run.Mod.FREIGHT)
	check(r.leg == initial+1 and r.cargo == 1, "one choice only")
	var fresh := Run.new([0,0,0],7)
	var storm := Run.new([0,0,0],7,true)
	check(storm.schedule.size()>fresh.schedule.size(),"hard mode")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
