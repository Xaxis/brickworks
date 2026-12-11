## The Hero (heroshot, beatall's #7): one press in Render to a picture worth
## posting, the Share card that uses it, and a person's own .hdr, checked at
## the edge and read on the device.
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1440x900 --script src/dev/hero_probe.gd
##   tools/probe.sh hero_probe -- --pictures=DIR [--light]
##
## The house open, Tools › Render…:
##   the Hero is first in Picture's choices, its press and Light, Dark and
##     Clear beside it; a turntable's choices have none of it;
##   Hero pressed: every choice the Hero's (Best, the Product look, the
##     three-quarter view, its lens and framing, the studio's light, the light
##     sweep), the picture drawn at the Hero's size, held for Save;
##   the model fills about RenderSettings.HERO_FRAMING of the picture, with
##     room round it that the window's own render (StudioRender.FILL) leaves
##     less of;
##   the model now has its Hero (Main.hero_of_model is that picture);
## Share, opened after: the link's picture is the Hero, and Use a Hero picture
##   is not offered; a part added, the Hero is the model's no more and Share
##   offers it; pressed, a Hero at the card's shape is drawn and used, and the
##   publish's pictures are the Hero's: an opaque PNG at the card's shape,
##   with no card photograph after it;
## a person's own .hdr: StudioPanorama.radiance_size takes a real one and
##   refuses what is not one, an XYZE one, one too wide, one not twice as wide
##   as tall, one with no end to its header, and one over the size cap, each
##   before anything decodes it; a cut-short one is refused by the decoder;
##   a real one read (HdrFile.take) lights the model (the lighting "own", in
##   the list by its name) and the draft is drawn by it; one dropped on the
##   window while Render is open is read the same way.
## --pictures=DIR (not --out, the app's export): the Render workspace after
## the press, the Hero itself, and Share using it.
extends SceneTree

var _main: Node
var _render: RenderDialog
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("hero_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	if _theme == "light":
		ThemeChoice.choose("light")
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("_open", "res://models/house.ldr")
	for _n: int in 600:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > 20:
			break
	await create_timer(1.0).timeout
	print("hero: the house open, %s" % _theme)
	_radiance()
	if RenderingServer.get_current_rendering_method() != "forward_plus" \
			or DisplayServer.get_name() == "headless":
		print("hero: SKIPPED the drawing, it needs Forward+ in a window (run it on the GPU)")
		print("\nhero: %d failures" % _failures)
		quit(0 if _failures == 0 else 1)
		return
	_main.call("open_render")
	_render = _main.get("_render") as RenderDialog
	await _idle()
	await _section()
	await _press()
	await _framing()
	await _share()
	await _own_light()
	_render.close()
	await _frames(4)
	await _while_set_up()
	print("\nhero: %d failures" % _failures)
	print("hero: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _idle() -> void:
	for _n: int in 1800:
		await process_frame
		if _render.renderer != null and not _render.renderer.is_busy() \
				and not _render.is_rendering() and _n > 30:
			break
	await _frames(10)


func _named() -> Dictionary:
	return _render.controls_by_name()


func _press_segment(button: Button) -> void:
	if button.toggle_mode:
		BwSegmented.press_only(button)
	button.pressed.emit()


func _shown(key: String) -> bool:
	var section: Control = (_render.get("_sections") as Dictionary).get(key) as Control
	return section != null and section.is_visible_in_tree()


## The Hero first in Picture's choices; none of it for a turntable.
func _section() -> void:
	print("\n  The Hero in Render's choices")
	var named: Dictionary = _named()
	_check("the Hero's press is there, called Hero (%s)" % named.has("render_hero"),
		named.has("render_hero") and (named["render_hero"] as Button).text == "Hero")
	for backdrop: String in RenderSettings.HERO_BACKDROPS:
		_check("...with its backdrop %s beside it" % backdrop, named.has("render_hero_" + backdrop))
	var hero: Control = (_render.get("_sections") as Dictionary).get("hero") as Control
	var column: Node = hero.get_parent() if hero != null else null
	var first_shown: Control = null
	if column != null:
		for child: Node in column.get_children():
			if child is Control and (child as Control).visible:
				first_shown = child
				break
	_check("...first in Picture's choices", _shown("hero") and first_shown == hero)
	_press_segment(named["render_kind_turntable"] as Button)
	await _frames(4)
	_check("a turntable's choices have no Hero", not _shown("hero"))
	_press_segment(named["render_kind_picture"] as Button)
	await _frames(4)
	_check("...and the picture's have it again", _shown("hero"))


## Hero pressed: every choice the Hero's, the picture drawn at its size.
func _press() -> void:
	print("\n  Hero pressed")
	var settings: RenderSettings = _render.settings
	settings.quality = RenderSettings.Quality.QUICK
	settings.look = "window"
	settings.view = "front"
	var started: int = Time.get_ticks_msec()
	(_named()["render_hero"] as Button).pressed.emit()
	await _frames(2)
	_check("the press draws at once (rendering: %s)" % _render.is_rendering(), _render.is_rendering())
	var twin := RenderSettings.new()
	twin.use_hero("light")
	_check("...with every choice the Hero's: Best, Product, the three-quarter view, %d mm, framed to %.2f, studio light, white paper"
		% [roundi(settings.focal_mm), settings.framing],
		settings.hero_backdrop() == "light" and settings.quality == RenderSettings.Quality.BEST
		and settings.look == "product" and settings.view == "hero"
		and is_equal_approx(settings.focal_mm, RenderSettings.HERO_FOCAL)
		and is_equal_approx(settings.framing, RenderSettings.HERO_FRAMING)
		and settings.lighting == "studio" and settings.backdrop == Color(1, 1, 1)
		and not settings.backdrop_gradient and not settings.transparent)
	_check("...shown as the choices below it (Best pressed, Product pressed)",
		(_named()["render_best"] as Button).button_pressed
		and (_named()["render_look_product"] as Button).button_pressed)
	var heroes: Array[Image] = []
	_render.hero_drawn.connect(func(picture: Image) -> void: heroes.append(picture))
	for _n: int in 36000:
		await process_frame
		if not _render.is_rendering():
			break
	var took: float = float(Time.get_ticks_msec() - started) / 1000.0
	var picture: Image = _render.last_picture()
	_check("the Hero drawn in %.1f s at %s (the Hero's %s)" % [took,
		picture.get_size() if picture != null else Vector2i.ZERO, twin.size],
		picture != null and picture.get_size() == twin.size)
	_check("...held for Save, the one primary (%s)" % (_named()["render_save"] as Button).visible,
		(_named()["render_save"] as Button).visible
		and (_named()["render_save"] as Button).theme_type_variation == &"PrimaryButton")
	await _shot("render_after_press")
	if picture != null and not _out.is_empty():
		var small: Image = picture.duplicate() as Image
		small.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
		small.save_png(_out.path_join("hero_%s_house_picture.png" % _theme))
	_check("the model now has its Hero (hero_drawn once, Main.hero_of_model is it)",
		heroes.size() == 1 and _main.call("hero_of_model") == heroes[0] and heroes[0] == picture)


## The model fills about HERO_FRAMING of the picture: measured on a Clear
## Hero (nothing behind it, no shadow) beside the same at the window's FILL.
func _framing() -> void:
	print("\n  The Hero's room round the model")
	await _idle()
	# No draft of the panel's own while these are drawn on its renderer.
	_render.set("_preview_due", -1)
	var renderer: StudioRender = _render.renderer
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var hero := RenderSettings.new()
	hero.use_hero("clear")
	hero.quality = RenderSettings.Quality.QUICK
	hero.contact_shadow = false
	hero.size = Vector2i(640, 360)
	var close: RenderSettings = hero.copy()
	close.framing = -1.0
	var spans: Array[float] = []
	for settings: RenderSettings in [hero, close]:
		var image: Image = await renderer.render(world, settings)
		spans.append(_span(image))
	_check("the Hero's model spans %.0f%% of the picture on its longest way (at most %.0f%%, and well over half)"
		% [spans[0] * 100.0, RenderSettings.HERO_FRAMING * 100.0],
		spans[0] <= RenderSettings.HERO_FRAMING + 0.01 and spans[0] >= 0.5)
	_check("...with more room round it than the window's render leaves (%.0f%%)" % (spans[1] * 100.0),
		spans[1] > spans[0] + 0.05)


## The share of the picture's width or height, whichever is more, that its
## opaque pixels span.
static func _span(image: Image) -> float:
	if image == null:
		return 0.0
	var low := Vector2i(image.get_width(), image.get_height())
	var high := Vector2i(-1, -1)
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			if image.get_pixel(x, y).a > 0.5:
				low = Vector2i(mini(low.x, x), mini(low.y, y))
				high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	if high.x < 0:
		return 0.0
	return maxf(float(high.x - low.x) / image.get_width(), float(high.y - low.y) / image.get_height())


## Share: the link's picture is the Hero; with none, it offers one.
func _share() -> void:
	print("\n  Share's card")
	_render.close()
	await _frames(10)
	var hero: Image = _main.call("hero_of_model") as Image
	var panel: SharePanel = _main.get("_share_panel") as SharePanel
	# File › Share…, as the menu opens it.
	_main.call("_share_wanted")
	await _frames(20)
	_check("Share opened on the model with a Hero: its picture is the Hero",
		panel.visible and panel.get("_hero_used") == hero and hero != null)
	_check("...and Use a Hero picture is not offered", not panel.controls_by_name().has("share_hero"))
	await _shot("share_with_hero")
	# A part added: the Hero is of the model as it was.
	var world: BrickWorld = _main.get("_world") as BrickWorld
	var box: AABB = _main.call("_built_bounds")
	world.add_brick("3001", 1, Transform3D(Basis.IDENTITY,
		Vector3(box.position.x - 40.0, 24.0, box.get_center().z)))
	await _frames(4)
	_check("a part added, the model has no Hero (hero_of_model null)", _main.call("hero_of_model") == null)
	panel.open()
	await _frames(4)
	panel.open()
	await _frames(30)
	var named: Dictionary = panel.controls_by_name()
	_check("Share opened again offers Use a Hero picture", named.has("share_hero")
		and (named["share_hero"] as Button).text == "Use a Hero picture")
	await _shot("share_offers_hero")
	if not named.has("share_hero"):
		return
	var started: int = Time.get_ticks_msec()
	(named["share_hero"] as Button).pressed.emit()
	for _n: int in 36000:
		await process_frame
		if panel.get("_hero_used") != null or not (named["share_hero"] as Button).disabled:
			break
	var used: Image = panel.get("_hero_used") as Image
	_check("pressed, a Hero at the card's shape drawn in %.1f s and used (%s)" % [
		float(Time.get_ticks_msec() - started) / 1000.0, used.get_size() if used != null else Vector2i.ZERO],
		used != null and absf(float(used.get_width()) / used.get_height()
		- float(SharePanel.CARD.x) / SharePanel.CARD.y) < 0.01)
	_check("...the model's Hero now (hero_of_model)", used != null and _main.call("hero_of_model") == used)
	_check("...and the offer gone", not panel.controls_by_name().has("share_hero"))
	await _shot("share_hero_drawn")
	var pictures: Dictionary = await panel.call("_pictures")
	var png := Image.new()
	var read: int = png.load_png_from_buffer(pictures.get("png", PackedByteArray()))
	var opaque: bool = read == OK and png.get_pixel(2, 2).a > 0.99 \
		and png.get_pixel(png.get_width() - 3, png.get_height() - 3).a > 0.99
	_check("the publish's picture is the Hero's: an opaque PNG at the card's shape (%s), a thumb, no card photograph after"
		% png.get_size(), bool(pictures.get("hero", false)) and opaque
		and absf(float(png.get_width()) / png.get_height() - float(SharePanel.CARD.x) / SharePanel.CARD.y) < 0.01
		and not (pictures.get("thumb", PackedByteArray()) as PackedByteArray).is_empty())
	if read == OK and not _out.is_empty():
		png.save_png(_out.path_join("hero_%s_share_card.png" % _theme))
	panel.open()
	await _frames(6)


## A person's own .hdr: checked before anything decodes it.
func _radiance() -> void:
	print("\n  Your own .hdr, checked at the edge")
	var real: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/hdri/studio_small_09.hdr")
	_check("a real one's size is read from its header (%s)" % StudioPanorama.radiance_size(real),
		StudioPanorama.radiance_size(real) is Vector2i
		and StudioPanorama.radiance_size(real) == Vector2i(1024, 512))
	var refused: Dictionary = {
		"not a Radiance file": "hello, this is no picture at all, not even close".to_ascii_buffer(),
		"an XYZE one": _header("FORMAT=32-bit_rle_xyze", "-Y 512 +X 1024"),
		"one too wide": _header("FORMAT=32-bit_rle_rgbe", "-Y 4096 +X 8192"),
		"one not twice as wide as tall": _header("FORMAT=32-bit_rle_rgbe", "-Y 512 +X 512"),
		"one turned (+Y)": _header("FORMAT=32-bit_rle_rgbe", "+Y 512 +X 1024"),
		"one with no end to its header": ("#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n" + "x".repeat(64)).to_ascii_buffer(),
	}
	var big: PackedByteArray = real.duplicate()
	big.resize(StudioPanorama.OWN_MOST + 1)
	refused["one over %d MB" % (StudioPanorama.OWN_MOST / 1048576)] = big
	for why: String in refused:
		var said: Variant = StudioPanorama.radiance_size(refused[why])
		_check("refused before it is read: %s (\"%s\")" % [why, said], said is String)
	# Godot's reader loops for ever on a run it cannot finish and writes past
	# the picture on one too long: each refused before it reaches the reader.
	var cut: Variant = StudioPanorama.own(real.slice(0, real.size() / 3))
	_check("a cut-short one is refused before the reader sees it (\"%s\")" % cut,
		cut is String and str(cut).contains("cut short"))
	var zero: PackedByteArray = _header("FORMAT=32-bit_rle_rgbe", "-Y 512 +X 1024")
	var head_end: int = zero.size() - 256
	zero[head_end] = 2
	zero[head_end + 1] = 2
	zero[head_end + 2] = 4
	zero[head_end + 3] = 0
	zero[head_end + 4] = 0
	_check("a run of nothing is refused as damaged (\"%s\")" % StudioPanorama.radiance_size(zero),
		str(StudioPanorama.radiance_size(zero)).contains("damaged"))
	# 8 across: a run of 127 is past its scanline's end.
	var long: PackedByteArray = _header("FORMAT=32-bit_rle_rgbe", "-Y 4 +X 8")
	var long_end: int = long.size() - 256
	for n: int in 6:
		long[long_end + n] = [2, 2, 0, 8, 255, 9][n]
	_check("a run past its scanline's end is refused as damaged (\"%s\")" % StudioPanorama.radiance_size(long),
		str(StudioPanorama.radiance_size(long)).contains("damaged"))
	var reading: int = Time.get_ticks_usec()
	var place: Variant = StudioPanorama.own(real)
	var read_ms: float = float(Time.get_ticks_usec() - reading) / 1000.0
	var walking: int = Time.get_ticks_usec()
	StudioPanorama.radiance_size(real)
	var walk_ms: float = float(Time.get_ticks_usec() - walking) / 1000.0
	_check("a real one (1024 x 512) is read and learnt: %.0f ms in all, %.0f ms of it the check" % [
		read_ms, walk_ms], place is StudioPanorama
		and (place as StudioPanorama).texture != null and (place as StudioPanorama).total > 0.0)
	_check("...and nothing of it is left in the app's files", not _left_in_user())


static func _header(format: String, size: String) -> PackedByteArray:
	var bytes: PackedByteArray = ("#?RADIANCE\n%s\n\n%s\n" % [format, size]).to_ascii_buffer()
	bytes.resize(bytes.size() + 256)
	return bytes


static func _left_in_user() -> bool:
	for name: String in DirAccess.get_files_at("user://"):
		if name.begins_with("own_light"):
			return true
	return false


## A real one read lights the model; one dropped on Render too.
func _own_light() -> void:
	print("\n  Your own .hdr lights the model")
	_main.call("open_render")
	await _idle()
	var real: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/hdri/photo_studio_loft_hall.hdr")
	var picker: HdrFile = _render.call("_own_file") as HdrFile
	picker.take(real, "my_loft.hdr")
	await _frames(2)
	var light: OptionButton = _named()["render_light"] as OptionButton
	_check("taken, it is the lighting (%s), listed by its name (%s)" % [_render.settings.lighting,
		light.get_item_text(light.selected)], _render.settings.lighting == StudioRender.OWN
		and light.get_item_text(light.selected) == "my_loft (yours)")
	var has_pick: bool = false
	for n: int in light.item_count:
		if str(light.get_item_metadata(n)) == RenderDialog.OWN_PICK:
			has_pick = true
	_check("...and Your own .hdr… is still offered", has_pick)
	await _idle()
	var preview: TextureRect = _render.get("_preview") as TextureRect
	_check("...the draft drawn by it (the renderer's place is the one read)", preview.texture != null
		and not _render.renderer.is_busy()
		and _render.renderer.get("_panorama_in_use") == StudioRender.own_light)
	await _shot("render_own_light")
	# Dropped on the window while Render is open.
	_render.settings.lighting = "studio"
	StudioRender.own_light = null
	var dropped: String = OS.get_user_data_dir().path_join("dropped_daylight.hdr")
	var file := FileAccess.open(dropped, FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(
		"res://assets/hdri/kloofendal_48d_partly_cloudy_puresky.hdr"))
	file.close()
	_render.get_window().files_dropped.emit(PackedStringArray([dropped]))
	await _frames(2)
	_check("one dropped on Render is read and lights the model (%s, %s)" % [_render.settings.lighting,
		StudioRender.own_name], _render.settings.lighting == StudioRender.OWN
		and StudioRender.own_name == "dropped_daylight.hdr" and StudioRender.own_light != null)
	DirAccess.remove_absolute(dropped)
	# Too big, dropped: refused by its length, nothing read.
	var junk: String = OS.get_user_data_dir().path_join("huge.hdr")
	file = FileAccess.open(junk, FileAccess.WRITE)
	file.store_buffer(_header("FORMAT=32-bit_rle_rgbe", "-Y 512 +X 1024"))
	file.seek(StudioPanorama.OWN_MOST + 10)
	file.store_8(0)
	file.close()
	var status: Label = _render.get("_status") as Label
	_render.get_window().files_dropped.emit(PackedStringArray([junk]))
	await _frames(2)
	_check("one over the cap dropped is refused by its size, and says so (\"%s\")" % status.text,
		status.text.contains("is over 32 MB") and StudioRender.own_name == "dropped_daylight.hdr")
	DirAccess.remove_absolute(junk)
	await _idle()


## A big model's Render (reds17): the corner shop opened, Render opens on the
## studio's own view of it at once, never an empty card, saying "Setting up
## the model" until its draft lands, then the draft. Each frame from the
## open's first: what the preview shows, and at a second in (and at the
## draft) how much the preview's pixels differ, an empty card's being one
## colour.
func _while_set_up() -> void:
	print("\n  The corner shop: Render while the model is set up")
	_main.call("_open", "res://models/corner_shop.ldr")
	for _n: int in 900:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > 500:
			break
	await create_timer(1.0).timeout
	_main.call("open_render")
	var preview: TextureRect = _named().get("render_preview") as TextureRect
	var status: Label = _render.get("_status") as Label
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	var empty: int = 0
	var viewed: int = 0
	var unsaid: PackedStringArray = []
	var spread_view: float = -1.0
	var drafted_ms: int = -1
	while frames < 3000:
		await RenderingServer.frame_post_draw
		frames += 1
		var shows_view: bool = _render.shows_studio_view()
		if preview.texture == null:
			empty += 1
		if shows_view:
			viewed += 1
			if status.text != "Setting up the model" and unsaid.size() < 3:
				unsaid.append(status.text)
			if spread_view < 0.0 and Time.get_ticks_msec() - began >= 1000:
				spread_view = _spread(preview)
				await _shot("render_setting_up_corner_shop")
		elif preview.texture != null:
			drafted_ms = Time.get_ticks_msec() - began
			break
	await _frames(4)
	var spread_draft: float = _spread(preview)
	await _shot("render_draft_corner_shop")
	_check("Render on the corner shop: never an empty card (%d of %d frames empty), the studio's view from the first frame for %d frames"
		% [empty, frames, viewed], empty == 0 and viewed >= 1)
	_check("...saying \"Setting up the model\" all the while (%s)" % (", ".join(unsaid) if not unsaid.is_empty()
		else "it did"), unsaid.is_empty())
	_check("...the view a picture of the model, not one colour (a second in: spread %.1f; the draft's %.1f)"
		% [spread_view, spread_draft], (spread_view < 0.0 and drafted_ms >= 0 and drafted_ms < 1000)
		or spread_view > 8.0)
	_check("...then the draft, in %d ms, saying so (\"%s\")" % [drafted_ms, status.text],
		drafted_ms >= 0 and not _render.shows_studio_view() and spread_draft > 8.0
		and not status.text.begins_with("Setting up"))
	_render.close()
	await _frames(4)


## How much the pixels the preview draws differ: the standard deviation of
## their luminance, 0 to 255, over the picture kept to its aspect in the
## preview's rect.
func _spread(preview: TextureRect) -> float:
	var image: Image = root.get_texture().get_image()
	var rect: Rect2 = preview.get_global_rect()
	var scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	var texture: Texture2D = preview.texture
	if texture != null and texture.get_height() > 0:
		var aspect: float = float(texture.get_width()) / float(texture.get_height())
		var size := Vector2(rect.size.x, rect.size.x / aspect)
		if size.y > rect.size.y:
			size = Vector2(rect.size.y * aspect, rect.size.y)
		rect = Rect2(rect.get_center() - size * 0.5, size)
	var area := Rect2i(Vector2i(rect.position * scale), Vector2i(rect.size * scale)).intersection(
		Rect2i(Vector2i.ZERO, image.get_size()))
	if area.size.x <= 4 or area.size.y <= 4:
		return 0.0
	var sum: float = 0.0
	var squares: float = 0.0
	var count: int = 0
	for y: int in range(area.position.y, area.end.y, 3):
		for x: int in range(area.position.x, area.end.x, 3):
			var c: Color = image.get_pixel(x, y)
			var l: float = (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) * 255.0
			sum += l
			squares += l * l
			count += 1
	var mean: float = sum / float(count)
	return sqrt(maxf(squares / float(count) - mean * mean, 0.0))
