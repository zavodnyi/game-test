extends Node

const CUES := ["gong","treasure","tap","buy","fire","hit","kill","hurt","magic","sun","camp","win","loss",
	"gate","pickup","shield","heal","warning","rescue","shatter","rocket","beam"]
const TRACKS := [preload("res://sound/road.ogg"),preload("res://sound/lagoon.ogg"),
	preload("res://sound/raid.ogg"),preload("res://sound/crags.ogg"),preload("res://sound/siege.ogg"),
	preload("res://sound/brine.ogg"),preload("res://sound/glass.ogg")]
var players := {}
var music := AudioStreamPlayer.new()
var enabled := true
var suspended := false

func _ready():
	for key in CUES:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sound/%s.wav" % key)
		p.max_polyphony = 3
		p.volume_db = -10 if key in ["fire", "kill", "hit"] else -5
		add_child(p)
		players[key] = p
	music.stream = TRACKS[0]
	music.volume_db = -11.0
	add_child(music)

func theme(index: int):
	if music.stream != TRACKS[index]:
		music.stop()
		music.stream = TRACKS[index]

func sync(profile, muted: bool):
	suspended = muted
	enabled = profile.sound
	if profile.music and not muted and not music.playing and DisplayServer.get_name() != "headless":
		music.play()
	music.stream_paused = muted or not profile.music
	if muted or not enabled:
		for p in players.values():
			p.stop()

func cue(key: String):
	if enabled and not suspended and players.has(key):
		players[key].pitch_scale = randf_range(0.94,1.08) if key in ["fire","kill","hit"] else 1.0
		players[key].play()
