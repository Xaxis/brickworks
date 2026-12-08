## Rounded corners close up (lookrules, 12-07; the owner: "all the curved
## borders around everything aren't antialiased"). A button, a chip, a card,
## a round button and a colour's circle, and a sheet's top corners, each in
## the theme's own role, drawn at 1x, 2x and 3x (the window's content scale,
## as a browser's devicePixelRatio or Settings' Interface size makes it), in
## dark and light, and each corner cut out and magnified pixel for pixel
## (nearest) so its edge's pixels show. Pictures only: no verdict.
##
##   PROBE_SIZE=1200x720 tools/probe.sh corners_probe -- --pictures=DIR
##   godot --path . --resolution 1200x720 --script src/dev/corners_probe.gd -- --pictures=DIR
##
## --scales=1,2,3 --themes=dark,light. --variants=asis (the default) draws
## the theme as the app has it; "raw" takes every rounded box back to the
## engine's defaults before smoothing (what a box made by hand had), for a
## before beside an after in one run.
extends SceneTree

const ITEMS: Array[String] = ["button", "chip", "card", "round", "swatch", "sheet"]

var _out: String = ""
var _scales: PackedFloat64Array = PackedFloat64Array([1.0, 2.0, 3.0])
var _themes: PackedStringArray = PackedStringArray(["dark", "light"])
var _variants: PackedStringArray = PackedStringArray(["asis"])
var _rows: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  corners: needs a window (its pictures are the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--scales="):
			_scales = PackedFloat64Array()
			for part: String in arg.trim_prefix("--scales=").split(","):
				_scales.append(part.to_float())
		elif arg.begins_with("--themes="):
			_themes = arg.trim_prefix("--themes=").split(",")
		elif arg.begins_with("--variants="):
			_variants = arg.trim_prefix("--variants=").split(",")
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("corners")
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for variant: String in _variants:
		for theme: String in _themes:
			for scale: float in _scales:
				await _draw_one(variant, theme == "dark", scale)
	var file := FileAccess.open(_out.path_join("corners.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(_rows, " "))
	file.close()
	print("  ok   corners: %d close-ups in %s" % [_rows.size(), _out])
	quit(0)


func _draw_one(variant: String, dark: bool, scale: float) -> void:
	# A unit as many pixels as [param scale]: the window's own stretch (the
	# project's 1600 x 900 in this window) taken out.
	root.content_scale_factor = 1.0
	await process_frame
	var base: float = maxf(root.get_final_transform().get_scale().y, 0.01)
	root.content_scale_factor = scale / base
	BwTheme.dark = dark
	var theme: Theme = BwTheme.theme(dark, false)
	if variant == "raw":
		theme = theme.duplicate(true)
		_raw(theme)
	var ground := Panel.new()
	ground.theme = theme
	var face := StyleBoxFlat.new()
	face.bg_color = BwTokens.colour("panel", dark)
	ground.add_theme_stylebox_override("panel", face)
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ground)
	var made: Dictionary = {}
	var button := Button.new()
	button.text = "Save…"
	button.theme_type_variation = &"SecondaryButton"
	button.position = Vector2(16, 16)
	made["button"] = button
	var chip := Button.new()
	chip.text = "Bricks"
	chip.theme_type_variation = &"Chip"
	chip.position = Vector2(120, 16)
	made["chip"] = chip
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.position = Vector2(210, 16)
	card.custom_minimum_size = Vector2(120, 64)
	made["card"] = card
	var round := Button.new()
	round.theme_type_variation = &"AppAvatar"
	round.text = "W"
	round.position = Vector2(16, 100)
	round.custom_minimum_size = Vector2(32, 32)
	made["round"] = round
	# A colour's circle as a control draws one by hand: a box of the engine's
	# defaults, its corners a pill, a line round it.
	var swatch := Button.new()
	swatch.position = Vector2(70, 100)
	swatch.custom_minimum_size = Vector2(32, 32)
	var dot := StyleBoxFlat.new()
	dot.bg_color = Color("#c91a09")
	dot.set_corner_radius_all(999)
	dot.border_color = BwTokens.colour("line", dark)
	dot.set_border_width_all(1)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		swatch.add_theme_stylebox_override(state, dot)
	made["swatch"] = swatch
	var sheet := PanelContainer.new()
	sheet.theme_type_variation = &"Sheet"
	sheet.position = Vector2(120, 100)
	sheet.custom_minimum_size = Vector2(240, 80)
	made["sheet"] = sheet
	for item: String in ITEMS:
		ground.add_child(made[item])
	# What the app does as the window's density changes (BwTheme.follow), if
	# this tree has it.
	var follower: Node = null
	if variant != "raw" and _has_static("follow"):
		follower = (BwTheme as GDScript).call("follow", root)
	elif variant == "raw" and _has_static("smooth_theme"):
		(BwTheme as GDScript).call("smooth_theme", theme, scale, 1.0)
	for _i: int in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var dense: float = root.get_final_transform().get_scale().y
	var tag: String = "%s_%s_%dx" % [variant, "dark" if dark else "light", roundi(scale)]
	image.save_png(_out.path_join("whole_%s.png" % tag))
	for item: String in ITEMS:
		var control: Control = made[item]
		var rect: Rect2 = control.get_global_rect()
		var box: StyleBox = control.get_theme_stylebox("panel" if control is PanelContainer else "normal")
		var radius: float = 0.0
		var flat := box as StyleBoxFlat
		if flat != null:
			radius = minf(float(flat.corner_radius_top_left), minf(rect.size.x, rect.size.y) * 0.5)
		var reach: float = maxf(radius, 6.0) + 5.0
		var from := Vector2i(roundi((rect.position.x - 3.0) * dense), roundi((rect.position.y - 3.0) * dense))
		var span: int = roundi(reach * dense)
		var cut: Image = image.get_region(Rect2i(from, Vector2i(span, span)))
		var times: int = maxi(1, roundi(256.0 / span))
		cut.resize(span * times, span * times, Image.INTERPOLATE_NEAREST)
		var name: String = "%s_%s.png" % [tag, item]
		cut.save_png(_out.path_join(name))
		_rows.append({"variant": variant, "theme": "dark" if dark else "light", "scale": scale, "item": item,
			"shot": name, "times": times, "dense": dense, "oversampling": root.get_oversampling(),
			"corner_detail": flat.corner_detail if flat != null else 0,
			"aa": flat.anti_aliasing if flat != null else false,
			"aa_size": flat.anti_aliasing_size if flat != null else 0.0,
			"border": flat.border_width_top if flat != null else 0,
			"border_colour": flat.border_color.to_html(true) if flat != null else ""})
		print("  ok   %s %s" % [tag, item])
	if follower != null:
		follower.queue_free()
	ground.queue_free()
	await process_frame


## Every rounded box of [param theme] as the engine makes one: its corners
## in 8 straight sides, softened over one pixel.
func _raw(theme: Theme) -> void:
	for type: StringName in theme.get_type_list():
		for name: StringName in theme.get_stylebox_list(type):
			var flat := theme.get_stylebox(name, type) as StyleBoxFlat
			if flat != null:
				flat.corner_detail = 8
				flat.anti_aliasing = true
				flat.anti_aliasing_size = 1.0


## Whether this tree's BwTheme has [param name] (a tree from before has not).
func _has_static(name: String) -> bool:
	for method: Dictionary in (BwTheme as GDScript).get_script_method_list():
		if str(method.get("name")) == name:
			return true
	return false
