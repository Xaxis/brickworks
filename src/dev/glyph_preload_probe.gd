## The type's everyday glyphs come made with the fonts (startnext, 12-30).
##
## Inter is a distance-field font (MSDF at 48): a glyph is made the first time
## it is drawn, 3 to 10 ms each, and the studio's window made a hundred-odd of
## them as its labels and buttons were first sized, a quarter of the window's
## build on the web (the start's profile, bench/results/startnext-2026-12-30).
## Each face's import (ui/theme/fonts/InterText-N.ttf.import) now renders
## BwTheme's everyday glyphs (Warmer.GLYPHS) into the font's own cache, so the
## start reads them with the font instead of making them.
##
## For each weight: every everyday character's glyph is in the imported font's
## cache, and each is the picture the engine makes on the spot from the same
## face with the same settings (its box, offset, advance and pixels), so the
## type draws as it did. Fails on a face imported without them, or with other
## distance-field settings than the font's.
##
##   godot --headless --path . --script src/dev/glyph_preload_probe.gd
extends SceneTree

const SIZE := Vector2i(48, 0)

var _failures: int = 0


func _initialize() -> void:
	var ts: TextServer = TextServerManager.get_primary_interface()
	for weight: int in [400, 500, 620]:
		var path: String = "res://ui/theme/fonts/InterText-%d.ttf" % weight
		var imported: FontFile = load(path)
		var rid: RID = imported.get_rids()[0]
		var made: PackedInt32Array = ts.font_get_glyph_list(rid, SIZE)
		var missing: PackedStringArray = []
		var wanted: PackedInt32Array = []
		for c: String in BwTheme.Warmer.GLYPHS:
			var glyph: int = ts.font_get_glyph_index(rid, 48, c.unicode_at(0), 0)
			wanted.append(glyph)
			if not made.has(glyph):
				missing.append(c)
		_check("%d: every everyday glyph comes made (%d of %d; missing %s)"
			% [weight, wanted.size() - missing.size(), wanted.size(), "".join(missing)], missing.is_empty())
		var fresh: FontFile = _fresh(path, imported)
		var frid: RID = fresh.get_rids()[0]
		var differ: PackedStringArray = []
		for n: int in wanted.size():
			var glyph: int = wanted[n]
			if not made.has(glyph):
				continue
			ts.font_render_glyph(frid, SIZE, glyph)
			if not _same(ts, rid, frid, glyph):
				differ.append(BwTheme.Warmer.GLYPHS[n])
		_check("%d: each is the picture made on the spot (%d differ: %s)" % [weight, differ.size(), "".join(differ)],
			differ.is_empty())
	print("glyph_preload: %d FAIL" % _failures)
	quit(1 if _failures > 0 else 0)


## The face of [param path] as the engine makes it with nothing rendered: the
## .ttf's bytes and the imported font's own settings.
func _fresh(path: String, imported: FontFile) -> FontFile:
	var fresh := FontFile.new()
	fresh.data = FileAccess.get_file_as_bytes(path)
	fresh.multichannel_signed_distance_field = imported.multichannel_signed_distance_field
	fresh.msdf_pixel_range = imported.msdf_pixel_range
	fresh.msdf_size = imported.msdf_size
	fresh.antialiasing = imported.antialiasing
	fresh.generate_mipmaps = imported.generate_mipmaps
	fresh.disable_embedded_bitmaps = imported.disable_embedded_bitmaps
	fresh.hinting = imported.hinting
	fresh.subpixel_positioning = imported.subpixel_positioning
	fresh.keep_rounding_remainders = imported.keep_rounding_remainders
	return fresh


func _same(ts: TextServer, a: RID, b: RID, glyph: int) -> bool:
	var ra: Rect2 = ts.font_get_glyph_uv_rect(a, SIZE, glyph)
	var rb: Rect2 = ts.font_get_glyph_uv_rect(b, SIZE, glyph)
	if ra.size != rb.size or ts.font_get_glyph_offset(a, SIZE, glyph) != ts.font_get_glyph_offset(b, SIZE, glyph) \
			or ts.font_get_glyph_advance(a, 16, glyph) != ts.font_get_glyph_advance(b, 16, glyph):
		return false
	if ra.size.x < 1 or ra.size.y < 1:
		return true
	var pa: Image = ts.font_get_texture_image(a, SIZE, ts.font_get_glyph_texture_idx(a, SIZE, glyph))
	var pb: Image = ts.font_get_texture_image(b, SIZE, ts.font_get_glyph_texture_idx(b, SIZE, glyph))
	return pa.get_region(Rect2i(ra)).get_data() == pb.get_region(Rect2i(rb)).get_data()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
