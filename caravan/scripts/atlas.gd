extends RefCounted
## The build checks the same decoder against the imported image, including
## every smaller mip level. No resize or lossy conversion is involved.

static func decode(data: PackedByteArray, mipmaps: bool) -> Image:
	var picture := Image.new()
	if picture.load_webp_from_buffer(data) != OK:
		return null
	if mipmaps and picture.generate_mipmaps() != OK:
		return null
	return picture

static func path(key: String, mipmaps: bool) -> String:
	return "res://gallery/" + key + (".mip.webp" if mipmaps else ".webp")
