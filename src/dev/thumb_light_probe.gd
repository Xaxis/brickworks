## A part's picture (PartThumbnails) against its LDraw colour, on the
## renderer in use: is the desktop's picture darker because the colour is
## taken from sRGB to linear twice (uxfixL: Dark Bluish Grey's top 54 on the
## desktop, 152 on the web)?
##
##   godot --path . --resolution 1400x900 --script src/dev/thumb_light_probe.gd
##   PROBE_COMPAT=1 tools/probe.sh thumb_light   (Compatibility, the web's)
##
## Three pictures of 3001 in each of five colours: the bin's own; one drawn
## in a picture stage of PartThumbnails' own with its lights off and the
## ambient white at 1, where a right pipeline gives back the colour itself
## (lit in linear and written out as sRGB, or lit in sRGB and written out as
## it is) and a colour converted twice gives back its linear value; and one
## drawn in the same stage with a plain unshaded StandardMaterial3D, which
## Godot itself converts, so that the stage's read-back is judged apart from
## the plastic shader. Each one's most common colour is read off it.
extends SceneTree

## LDraw code and name: Dark Bluish Grey, Red, White, Blue, Light Bluish Grey.
const ROW: Array = [[72, "Dark Bluish Grey"], [4, "Red"], [15, "White"], [1, "Blue"],
	[71, "Light Bluish Grey"]]
## How far a read colour may be from the one wanted, in 8-bit steps: the
## plastic's own grain and the stud edges' blend move the most common bin a
## little.
const NEAR := 10

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var thumbs: PartThumbnails = _main.get("_thumbnails")
	var library: PartLibrary = _main.get("_library")
	var linear: bool = BrickWorld._linearise_colors()
	print("  renderer: %s (%s)" % [RenderingServer.get_current_rendering_method(),
		"lit in linear" if linear else "lit in sRGB"])
	# The bin's own pictures, through the queue as a tile asks.
	var bin: Dictionary = {}
	for one: Array in ROW:
		var code: int = one[0]
		var picture: ImageTexture = thumbs.request("3001", code)
		for _n: int in 600:
			if picture != null:
				break
			await process_frame
			picture = thumbs.peek("3001", code)
		bin[code] = picture.get_image() if picture != null else null
	var part: Lbm.PartMesh = library.mesh_here("3001")
	if not _check("3001's geometry is here (%s)" % ("yes" if part != null else "no"), part != null):
		_finish()
		return
	# A stage of PartThumbnails' own, its lights off, the ambient white at 1.
	var stage: PartThumbnails.Stage = thumbs.call("_stage")
	stage.key_light.light_energy = 0.0
	stage.fill_light.light_energy = 0.0
	stage.environment.ambient_light_color = Color.WHITE
	stage.environment.ambient_light_energy = 1.0
	stage.holder.mesh = part.surfaces[0]
	PartThumbnails._frame(stage.camera, part.bounds)
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var worst_plain: int = 0
	var worst_ambient: int = 0
	var worst_bin_twice: int = 0
	for one: Array in ROW:
		var code: int = one[0]
		var colour: PartLibrary.BrickColor = library.color(code)
		var want: Color = colour.shown
		# The plastic shader, lit by the ambient alone, handed its colour as
		# the app hands it.
		stage.material.set_shader_parameter("tint_override", BrickWorld.shader_colour(want))
		stage.material.set_shader_parameter("finish_override", BrickWorld.shader_colour(colour.instance_custom))
		await thumbs.call("_draw_and_keep", stage, "probe|ambient|%d" % code)
		var ambient: Color = _common((thumbs.get("_cache")["probe|ambient|%d" % code] as ImageTexture).get_image())
		# Godot's own unshaded material, the stage's read-back alone.
		plain.albedo_color = want
		stage.holder.material_override = plain
		await thumbs.call("_draw_and_keep", stage, "probe|plain|%d" % code)
		var flat: Color = _common((thumbs.get("_cache")["probe|plain|%d" % code] as ImageTexture).get_image())
		var top: Color = _common(bin[code]) if bin[code] != null else Color(0, 0, 0, 0)
		var twice: Color = want.srgb_to_linear()
		print("  %-18s LDraw %s  linear %s | unshaded %s  ambient-lit %s | bin's top %s, the sketch's %s"
			% [one[1], _bytes(want), _bytes(twice), _bytes(flat), _bytes(ambient), _bytes(top),
				_bytes(PartThumbnails.lit(want, PartThumbnails.Face.TOP))])
		worst_plain = maxi(worst_plain, _off(flat, want))
		worst_ambient = maxi(worst_ambient, _off(ambient, want))
		worst_bin_twice = maxi(worst_bin_twice, _off(top, want))
	_check("the stage reads back an unshaded colour as drawn (worst %d of 255 from LDraw's)"
		% worst_plain, worst_plain <= NEAR)
	_check("the plastic lit by a white ambient at 1 is its own colour, not its linear value (worst %d)"
		% worst_ambient, worst_ambient <= NEAR)
	# Each face of the bin's picture (its three most common colours, brightest
	# the top) as a gain on the colour, on this renderer's terms: under Forward+
	# on its linear value, under Compatibility on its sRGB value, each over
	# the lights' taming (PartThumbnails._tame). What PartThumbnails.lit is
	# fitted to.
	var gains: Array = [[], [], []]
	var sketch_off: float = 0.0
	var said: Array[String] = []
	for one: Array in ROW:
		var code: int = one[0]
		if bin[code] == null:
			continue
		var want: Color = library.color(code).shown
		var faces: Array[Color] = _faces(bin[code])
		var tame: float = PartThumbnails._tame(want)
		for face: int in mini(faces.size(), 3):
			for channel: int in 3:
				var seen: float = faces[face][channel]
				var given: float = want[channel]
				if seen > 0.97 or given < 0.08:
					continue
				var gain: float = (_lin(seen) / _lin(given) if linear else seen / given) / tame
				(gains[face] as Array).append([channel, gain])
		var off: float = 0.0
		for face: PartThumbnails.Face in [PartThumbnails.Face.TOP, PartThumbnails.Face.LEFT,
				PartThumbnails.Face.RIGHT]:
			off = maxf(off, _nearest(bin[code], PartThumbnails.lit(want, face)))
		sketch_off = maxf(sketch_off, off)
		said.append("%s %.3f (faces %s)" % [one[1], off, ", ".join(faces.map(func(c: Color) -> String:
			return _bytes(c)))])
	for face: int in 3:
		var sums := Vector3.ZERO
		var counts := Vector3.ZERO
		for pair: Array in gains[face]:
			sums[int(pair[0])] += float(pair[1])
			counts[int(pair[0])] += 1.0
		print("  face %s's gain, fitted: Vector3(%.2f, %.2f, %.2f)" % [["top", "left", "right"][face],
			sums.x / maxf(counts.x, 1.0), sums.y / maxf(counts.y, 1.0), sums.z / maxf(counts.z, 1.0)])
	_check("each sketch's faces are colours its picture has (PartThumbnails.lit, within 0.1): %s"
		% "; ".join(said), sketch_off < 0.1)
	_finish()


static func _lin(value: float) -> float:
	return Color(value, value, value).srgb_to_linear().r


## The three faces of a brick's picture, brightest first: its three most
## common colours at least 12 steps apart.
static func _faces(image: Image) -> Array[Color]:
	var counts: Dictionary = {}
	var sums: Dictionary = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.95:
				continue
			var key := Vector3i(pixel.r8 / 4, pixel.g8 / 4, pixel.b8 / 4)
			counts[key] = int(counts.get(key, 0)) + 1
			sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + Vector3(pixel.r, pixel.g, pixel.b)
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return int(counts[a]) > int(counts[b]))
	var found: Array[Color] = []
	for key: Vector3i in keys:
		var mean: Vector3 = (sums[key] as Vector3) / float(counts[key])
		var colour := Color(mean.x, mean.y, mean.z)
		if found.any(func(other: Color) -> bool: return _off(other, colour) < 12):
			continue
		found.append(colour)
		if found.size() == 3:
			break
	found.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() > b.get_luminance())
	return found


## How far [param wanted] is from the nearest colour of the opaque pixels of
## [param image], the largest of its channels' differences (uxfixl_probe's).
static func _nearest(image: Image, wanted: Color) -> float:
	var best: float = INF
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.95:
				continue
			best = minf(best, maxf(absf(pixel.r - wanted.r), maxf(absf(pixel.g - wanted.g),
				absf(pixel.b - wanted.b))))
	return best


## The most common colour of [param image]'s opaque pixels, in bins of 4.
static func _common(image: Image) -> Color:
	var counts: Dictionary = {}
	var sums: Dictionary = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.95:
				continue
			var key := Vector3i(pixel.r8 / 4, pixel.g8 / 4, pixel.b8 / 4)
			counts[key] = int(counts.get(key, 0)) + 1
			sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + Vector3(pixel.r, pixel.g, pixel.b)
	var best: Vector3i = Vector3i(-1, -1, -1)
	for key: Vector3i in counts:
		if best.x < 0 or int(counts[key]) > int(counts[best]):
			best = key
	if best.x < 0:
		return Color(0, 0, 0, 0)
	var mean: Vector3 = (sums[best] as Vector3) / float(counts[best])
	return Color(mean.x, mean.y, mean.z)


static func _bytes(colour: Color) -> String:
	return "%3d %3d %3d" % [colour.r8, colour.g8, colour.b8]


## The largest channel's difference, in 8-bit steps.
static func _off(a: Color, b: Color) -> int:
	return maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8)))


func _finish() -> void:
	print("\nthumb_light: %s" % ("%d FAILED" % _failures if _failures > 0 else "passed"))
	quit(1 if _failures > 0 else 0)
