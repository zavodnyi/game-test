extends RefCounted
## One cache for both painters. Workers only decode private Images. Uploads,
## cache maintenance and all scene access stay on the main thread.
const Atlas = preload("res://scripts/atlas.gd")
const CAPACITY := 22
const WORKERS := 2

class Decode:
	var key: String
	var task: int
	var image: Image

	func read():
		var path := Atlas.path(key, true)
		var mip := FileAccess.file_exists(path)
		if not mip:
			path = Atlas.path(key, false)
		image = Atlas.decode(FileAccess.get_file_as_bytes(path), mip)

var packed := FileAccess.file_exists(Atlas.path("cover", false))
var textures := {}
var recent := {}
var clock := 0
var queue: Array[String] = []
var running := {}

func texture(key: String) -> Texture2D:
	clock += 1
	recent[key] = clock
	if not textures.has(key):
		queue.erase(key)
		if running.has(key):
			_finish(key)
		elif packed:
			var job := Decode.new()
			job.key = key
			job.read()
			_upload(job)
		else:
			# The editor uses the ordinary Godot importer.
			textures[key] = load("res://art/%s.png" % key)
			_trim()
	return textures[key]

func _trim():
	while textures.size() > CAPACITY:
		var oldest: String = textures.keys()[0]
		for key in textures:
			if recent[key] < recent[oldest]:
				oldest = key
		recent.erase(oldest)
		textures.erase(oldest)

func _upload(job: Decode):
	if job.image == null:
		push_error("Missing or damaged illustration: " + job.key)
		return
	textures[job.key] = ImageTexture.create_from_image(job.image)
	clock += 1
	recent[job.key] = clock
	_trim()

func _finish(key: String):
	var job: Decode = running[key]
	WorkerThreadPool.wait_for_task_completion(job.task)
	running.erase(key)
	_upload(job)

func plan(keys: Array):
	queue.clear()
	if not packed:
		return
	for key in keys:
		if textures.has(key):
			clock += 1
			recent[key] = clock
		elif not running.has(key) and not queue.has(key):
			queue.append(key)
	_start()

func _start():
	while running.size() < WORKERS and not queue.is_empty():
		var job := Decode.new()
		job.key = queue.pop_front()
		job.task = WorkerThreadPool.add_task(job.read)
		running[job.key] = job

func pump():
	# At most one background upload per frame, even on a slow renderer.
	for key in running.keys():
		if WorkerThreadPool.is_task_completed(running[key].task):
			_finish(key)
			break
	_start()

func close():
	queue.clear()
	for job in running.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	running.clear()
