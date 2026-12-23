extends SceneTree
# Append lossless originals to a fresh export. The editor keeps its regular
# imported textures, which are also the pixel reference for this check.
const Atlas = preload("res://scripts/atlas.gd")
const PACK := "res://android/build/game.zip"
const CACHE := "res://android/build/lossless/"
const SKIP := ["regatta.png", "sunship.png"] # unused draft and native launcher icon

func _initialize():
	quit(pack())

func pack() -> int:
	ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 5)
	ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 75)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE))
	var zip := ZIPPacker.new()
	if zip.open(ProjectSettings.globalize_path(PACK), ZIPPacker.APPEND_ADDINZIP) != OK:
		return 1
	var count := 0
	var total := 0
	var mipmaps := 0
	for file in DirAccess.get_files_at("res://art"):
		if not file.ends_with(".png") or file in SKIP:
			continue
		var key := file.get_basename()
		var original: Image = load("res://art/" + file).get_image()
		var mip := original.has_mipmaps()
		var cached := CACHE + key + ".webp"
		var data := PackedByteArray()
		if FileAccess.file_exists(cached):
			data = FileAccess.get_file_as_bytes(cached)
		if data.is_empty() or not identical(original, Atlas.decode(data, mip)):
			var top := original.duplicate() as Image
			top.clear_mipmaps()
			data = top.save_webp_to_buffer(false)
			if not identical(original, Atlas.decode(data, mip)):
				printerr("Lossless round trip failed for ", file)
				zip.close()
				return 1
			var stream := FileAccess.open(cached, FileAccess.WRITE)
			if stream:
				stream.store_buffer(data)
				stream.close()
		var path := Atlas.path(key, mip).trim_prefix("res://")
		if zip.start_file(path) != OK or zip.write_file(data) != OK or zip.close_file() != OK:
			printerr("Cannot pack ", path)
			zip.close()
			return 1
		total += data.size()
		count += 1
		mipmaps += int(mip)
	if zip.close() != OK or count == 0:
		return 1
	print("CARAVAN_ART_OK textures=", count, " mip_chains=", mipmaps, " bytes=", total)
	return 0

func identical(a: Image, b: Image) -> bool:
	return b != null and a.get_size() == b.get_size() and a.get_format() == b.get_format() \
		and a.has_mipmaps() == b.has_mipmaps() and a.get_data() == b.get_data()
