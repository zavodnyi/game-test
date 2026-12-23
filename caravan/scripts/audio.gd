extends Node

const CUES := ["gong","treasure","tap","buy","fire","hit","kill","hurt","magic","sun","camp","win","loss",
	"gate","pickup","shield","heal","warning","rescue","shatter","rocket","beam"]
const TRACKS := ["road","lagoon","raid","crags","siege","brine","glass"]
var track := 0
var players := {}
var music := AudioStreamPlayer.new()
var enabled := false # First sync applies the saved setting before any cue can play.
var suspended := false

func _ready():
	music.volume_db = -11.0
	add_child(music)

func theme(index: int):
	if track != index:
		track = index
		music.stop()
		music.stream = null

func sync(profile, muted: bool):
	suspended = muted
	enabled = profile.sound
	if profile.music and not muted and not music.playing and DisplayServer.get_name() != "headless":
		if not music.stream:
			music.stream = load("res://sound/%s.ogg" % TRACKS[track])
		music.play()
	music.stream_paused = muted or not profile.music
	if muted or not enabled:
		for p in players.values():
			p.stop()

func cue(key: String):
	if not enabled or suspended or key not in CUES:
		return
	if not players.has(key):
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sound/%s.wav" % key)
		p.max_polyphony = 3
		p.volume_db = -10 if key in ["fire","kill","hit"] else -5
		add_child(p)
		players[key] = p
	players[key].pitch_scale = randf_range(0.94,1.08) if key in ["fire","kill","hit"] else 1.0
	players[key].play()
