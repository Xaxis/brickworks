## Every button's words with equal room above and below, close up
## (lookrules2, 12-07; the owner: "minute spacing between tops and bottoms of
## buttons"). Each button role of the theme (every type variation of Button,
## desk and touch) at each height of the size scale (BwTokens.HEIGHTS), at 1x,
## 2x and 3x (the window's content scale, as a browser's devicePixelRatio
## makes it), dark and light, its words put as a capital "H": the capital's
## ink, read off the window's pixels, as far from the button's top as from
## its foot within a pixel. And a tool's picture over its word (the tool
## bar's, the phone dock's: BwToolButton where the tree has it, else the
## engine's top-picture Button as the bar had it), the picture's square and
## the word as far from the top as from the foot; and a row of tools with
## their real pictures, every word's foot on one pixel row (lookrules3: one
## line across the tool bar, at 1x, 2x and 3x). Close-ups of the tool bar's
## first six, the phone dock's row, the inspector's stepper, a dialog's foot
## and a chip at 1x, 2x and 3x, magnified pixel for pixel, go in DIR; the
## faults in DIR/padding.json. 0 is the bar.
##
##   PROBE_SIZE=1600x1000 tools/probe.sh padding_probe -- --pictures=DIR
##   godot --path . --resolution 1600x1000 --script src/dev/padding_probe.gd -- --pictures=DIR
##
## --scales=1,2,3 --themes=dark,light --touch=no,yes; --engine-tools lays the
## tools out as the engine's top-picture Button does (the before).
extends SceneTree

var _out: String = ""
var _scales: PackedFloat64Array = PackedFloat64Array([1.0, 2.0, 3.0])
var _themes: PackedStringArray = PackedStringArray(["dark", "light"])
var _touch: PackedStringArray = PackedStringArray(["no", "yes"])
var _faults: Array = []
var _read: int = 0
var _shots: Array = []
## The tools as the engine's top-picture Button lays them, as before
## BwToolButton: the before beside the after in one tree.
var _engine_tools: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  padding: needs a window (it reads the words' pixels)")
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
		elif arg.begins_with("--touch="):
			_touch = arg.trim_prefix("--touch=").split(",")
		elif arg == "--engine-tools":
			_engine_tools = true
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("padding")
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# What the app does as the window's density changes (BwTheme.follow):
	# each box smoothed, and a button's words set for it, at each scale.
	var follower: Node = BwTheme.follow(root)
	for theme_name: String in _themes:
		for touch: String in _touch:
			for scale: float in _scales:
				await _roles(theme_name == "dark", touch == "yes", scale)
				await _tools(theme_name == "dark", touch == "yes", scale)
	_picture_shares()
	for scale: float in [1.0, 2.0, 3.0]:
		await _close_ups(scale)
	follower.queue_free()
	var file := FileAccess.open(_out.path_join("padding.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"read": _read, "lines": _lined, "faults": _faults, "shots": _shots}, " "))
	file.close()
	print("")
	print("padding: %d buttons read, %d rows of tools read for their line, %d off" % [_read, _lined,
		_faults.size()])
	print("  %s  padding: %s" % ["ok  " if _faults.is_empty() else "FAIL", "0 off centre or off the line"
		if _faults.is_empty() else "%d off (%s)" % [_faults.size(), _out.path_join("padding.json")]])
	quit(0 if _faults.is_empty() and _read > 0 and _lined > 0 and _pictures_read > 0 else 1)


## A unit as many pixels as [param scale]: the window's own stretch taken out.
func _scale_to(scale: float) -> void:
	root.content_scale_factor = 1.0
	await process_frame
	var base: float = maxf(root.get_final_transform().get_scale().y, 0.01)
	root.content_scale_factor = scale / base


func _ground(dark: bool, touch: bool) -> Panel:
	BwTheme.dark = dark
	var ground := Panel.new()
	ground.theme = BwTheme.theme(dark, touch)
	# The tool bar's ground, the panel's colour: FramePage has none, and in
	# light every button with no face of its own stood on the window's dark
	# grey, its dark words not found and not read (lookrules3).
	ground.theme_type_variation = &"FrameBar"
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ground)
	return ground


## The Button roles of the theme: Button and every variation of it.
func _button_roles(theme: Theme) -> Array[StringName]:
	var roles: Array[StringName] = [&"Button"]
	for role: StringName in theme.get_type_variation_list(&"Button"):
		roles.append(role)
	return roles


func _roles(dark: bool, touch: bool, scale: float) -> void:
	await _scale_to(scale)
	var ground: Panel = _ground(dark, touch)
	var room: Vector2 = root.get_visible_rect().size
	var tag: String = "%s%s %dx" % ["dark" if dark else "light", " touch" if touch else "", roundi(scale)]
	var heights: Array = BwTokens.HEIGHTS.values()
	heights.sort()
	var roles: Array[StringName] = _button_roles(ground.theme)
	# Pages of as many as the window holds.
	var made: Array[Button] = []
	var at := Vector2(8, 8)
	for role: StringName in roles:
		for tall: Variant in heights:
			var button := Button.new()
			button.text = "H"
			button.theme_type_variation = role
			button.custom_minimum_size = Vector2(56, float(tall))
			button.focus_mode = Control.FOCUS_NONE
			button.set_meta("label", "%s %s at %d" % [tag, role, int(tall)])
			if at.x + 64 > room.x:
				at = Vector2(8, at.y + 56)
			if at.y + 56 > room.y:
				await _measure(made)
				for one: Button in made:
					one.queue_free()
				made.clear()
				at = Vector2(8, 8)
			button.position = at
			ground.add_child(button)
			button.size = button.get_combined_minimum_size()
			made.append(button)
			at.x += 64
	await _measure(made)
	ground.queue_free()
	await process_frame


## [param buttons] read at once: each whose capital is not as far from its
## top as its foot (within a pixel) is a fault. Squeezed taller than asked
## (its role's least over the height), it is not at that height, so is read
## as it stands.
func _measure(buttons: Array[Button]) -> void:
	var inks: Dictionary = await _inks(buttons)
	for button: Button in buttons:
		var ink: Variant = inks.get(button.get_instance_id())
		if ink == null:
			continue
		_read += 1
		var box: Rect2 = ink[0]
		var rect: Rect2 = ink[1]
		var above: float = box.position.y - roundf(rect.position.y)
		var below: float = roundf(rect.end.y) - box.end.y
		if absf(above - below) > 1.01:
			var what: String = "%s (%.0f tall): %.0f px above, %.0f below" % [str(button.get_meta("label")),
				button.size.y, above, below]
			_faults.append(what)
			if _faults.size() <= 60:
				print("  FAIL %s" % what)


## A tool's picture over its word: the tool bar's (FrameTool, 48, its
## picture 18) and the phone dock's (48, its picture 24, its word 12). Each
## laid in its picture's square (a solid square of its size stands in for
## the picture: the square's top as far from the top as the word's foot from
## the foot); and with the real pictures, the bar's words on one line, each
## word's foot on the same pixel row (lookrules3; tools_2x showed Move's word
## under Select's).
func _tools(dark: bool, touch: bool, scale: float) -> void:
	await _scale_to(scale)
	var ground: Panel = _ground(dark, touch)
	var tag: String = "%s%s %dx" % ["dark" if dark else "light", " touch" if touch else "", roundi(scale)]
	for row: Array in [["bar", &"FrameTool", 18.0, 0], ["dock", &"", 24.0, 12]]:
		var made: Array[Button] = []
		var x: float = 8.0
		for picture: String in PICTURES:
			var tool: Button = _tool(picture, "H", row[1], 48.0, row[2])
			if int(row[3]) > 0:
				tool.add_theme_font_size_override("font_size", int(row[3]))
			tool.position = Vector2(x, 8)
			tool.set_meta("label", "%s %s tool %s" % [tag, row[0], picture])
			ground.add_child(tool)
			tool.size = tool.custom_minimum_size
			made.append(tool)
			x += 64.0
		# The line: the real pictures, each word's foot.
		var real: Dictionary = await _inks(made)
		var feet: Array = []
		for tool: Button in made:
			if real.has(tool.get_instance_id()):
				feet.append([(real[tool.get_instance_id()][0] as Rect2).end.y, str(tool.get_meta("label"))])
		_lined += 1
		if feet.size() == made.size():
			feet.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			if float(feet[-1][0]) - float(feet[0][0]) > 0.5:
				var what: String = "%s %s: words on two lines, %s's %.0f px under %s's" % [tag, row[0],
					str(feet[-1][1]).get_slice(" ", -1), float(feet[-1][0]) - float(feet[0][0]),
					str(feet[0][1]).get_slice(" ", -1)]
				_faults.append(what)
				print("  FAIL %s" % what)
		else:
			_faults.append("%s %s: %d of %d tools' words not found" % [tag, row[0], feet.size(), made.size()])
		# Centred: the squares.
		for tool: Button in made:
			var art: Texture2D = tool.get("picture") if tool is BwToolButton else tool.icon
			var square: Texture2D = _square(art)
			if tool is BwToolButton:
				tool.set("picture", square)
			else:
				tool.icon = square
		await _measure(made)
		for tool: Button in made:
			tool.queue_free()
	ground.queue_free()
	await process_frame


## Every tool's picture (the tool bar's, Simple's in it, the phone dock's)
## filling as much of its square as the rest, within 15%, its ink's middle
## within 6% of the square's: Hinge's was a small mark low in its square
## beside Move's and Connect's (lookrules3). Its ink is what is past two
## fifths opaque, drawn from its SVG four times over.
func _picture_shares() -> void:
	var bar: GDScript = load("res://src/ui/studio/tool_bar.gd")
	var constants: Dictionary = bar.get_script_constant_map()
	var names: Array[String] = []
	for group: String in ["TOOLS", "EDITS", "MAKING", "SIMPLE_TOOLS"]:
		for command: String in constants.get(group, []):
			var picture: String = str(bar.call("_picture", command))
			if not names.has(picture):
				names.append(picture)
	for tool: Array in Commands.phone_bar():
		if not str(tool[2]).is_empty() and not names.has(str(tool[2])):
			names.append(str(tool[2]))
	if not names.has("select_more"):
		names.append("select_more")
	var shares: Dictionary = {}
	var middles: Dictionary = {}
	for name: String in names:
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string(Toolbar.TOOLS + name + ".svg"), 4.0) != OK:
			_faults.append("tool picture %s: not drawn" % name)
			continue
		var first := Vector2i(-1, -1)
		var last := Vector2i(-1, -1)
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).a > 0.4:
					first.x = x if first.x < 0 else mini(first.x, x)
					last.x = maxi(last.x, x)
					if first.y < 0:
						first.y = y
					last.y = y
		var side: Vector2 = Vector2(image.get_size())
		var ink := Rect2(Vector2(first), Vector2(last - first + Vector2i.ONE))
		shares[name] = maxf(ink.size.x / side.x, ink.size.y / side.y)
		middles[name] = (ink.get_center() - side * 0.5) / side
	var sorted: Array = shares.values()
	sorted.sort()
	var median: float = float(sorted[sorted.size() / 2]) if not sorted.is_empty() else 0.0
	_pictures_read = shares.size()
	for name: String in shares:
		var share: float = float(shares[name])
		var middle: Vector2 = middles[name]
		if absf(share / maxf(median, 0.01) - 1.0) > 0.15:
			_faults.append("tool picture %s fills %.0f%% of its square, the tools' %.0f%%" % [name, share * 100.0,
				median * 100.0])
			print("  FAIL %s" % _faults[-1])
		if absf(middle.x) > 0.06 or absf(middle.y) > 0.06:
			_faults.append("tool picture %s: its ink's middle %.0f%%, %.0f%% off its square's" % [name,
				middle.x * 100.0, middle.y * 100.0])
			print("  FAIL %s" % _faults[-1])
	print("  ok   %d tool pictures each fill %.0f%% of their square within 15%%" % [shares.size(), median * 100.0]
		if _faults.filter(func(f: String) -> bool: return f.begins_with("tool picture")).is_empty()
		else "  %d tool pictures read" % shares.size())


## How many tool pictures were read for their fill.
var _pictures_read: int = 0


## The pictures the tools are read with: the tool bar's first six (Select,
## Place, Move, Rotate, Hinge, Connect), and the dock's Parts and More;
## eight, as many as a row holds whole at 3x in the probe's window.
const PICTURES: Array[String] = ["pointer", "build", "move", "rotate", "swing", "connect", "parts", "more"]

## How many rows of tools were read for their line.
var _lined: int = 0


## A solid square of [param picture]'s size (lookrules_probe's).
func _square(picture: Texture2D) -> Texture2D:
	var size: Vector2 = picture.get_size()
	var image := Image.create(maxi(1, picture.get_width()), maxi(1, picture.get_height()), false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var square := ImageTexture.create_from_image(image)
	square.set_size_override(Vector2i(roundi(size.x), roundi(size.y)))
	return square


## A tool as this tree makes one: BwToolButton, or the engine's Button with
## its picture at the top, as the tool bar had it.
func _tool(picture: String, word: String, role: StringName = &"FrameTool", tall: float = 48.0,
		picture_tall: float = 18.0) -> Button:
	var art: Texture2D = Icons.icon_for(Toolbar.TOOLS + picture + ".svg", picture_tall, _density())
	var tool: Button
	if _has_class("BwToolButton") and not _engine_tools:
		tool = (load(_class_path("BwToolButton")) as GDScript).new()
		tool.set("picture", art)
		tool.set("word", word)
	else:
		tool = Button.new()
		tool.icon = art
		tool.text = word
		tool.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tool.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tool.expand_icon = false
	tool.theme_type_variation = role
	tool.focus_mode = Control.FOCUS_NONE
	tool.custom_minimum_size = Vector2(58, tall)
	return tool


func _density() -> float:
	return maxf(absf(root.get_final_transform().get_scale().y), 0.25)


## The tool bar's first six tools, the phone dock's row, the inspector's
## stepper (− Step +), a dialog's foot and a chip, as the app has them, cut
## out and magnified pixel for pixel.
func _close_ups(scale: float) -> void:
	await _scale_to(scale)
	var ground: Panel = _ground(true, false)
	var pieces: Dictionary = {}
	var made: Array[Control] = []
	var row: Array[Control] = []
	for one: Array in [["pointer", "Select"], ["build", "Place"], ["move", "Move"], ["rotate", "Rotate"],
			["swing", "Hinge"], ["connect", "Connect"]]:
		var tool: Button = _tool(one[0], one[1])
		tool.position = Vector2(16 + 60 * row.size(), 16)
		row.append(tool)
	made.append_array(row)
	var dock: Array[Control] = []
	for one: Array in [["parts", "Parts"], ["move", "Move"], ["rotate", "Rotate"], ["pointer", "Select"],
			["delete", "Delete"], ["more", "More"]]:
		var button: Button = _tool(one[0], one[1], &"", 48.0, 24.0)
		button.add_theme_font_size_override("font_size", 12)
		# Each word whole, as the dock fits its row (54 cut Parts to "Part").
		button.custom_minimum_size = Vector2(66, 48)
		button.position = Vector2(16 + 68 * dock.size(), 76)
		# The dock's Rotate greyed with nothing in hand, as the app has it.
		button.disabled = one[1] == "Rotate"
		dock.append(button)
	made.append_array(dock)
	var stepper := PanelContainer.new()
	stepper.theme_type_variation = &"Stepper"
	stepper.custom_minimum_size = Vector2(200, 0)
	stepper.position = Vector2(16, 136)
	var steps := HBoxContainer.new()
	steps.theme_type_variation = &"ToolRow"
	stepper.add_child(steps)
	for words: String in ["−", "Step 4", "+"]:
		if words.begins_with("Step"):
			var label := Label.new()
			label.text = words
			label.theme_type_variation = &"StepperText"
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			steps.add_child(label)
		else:
			var end := Button.new()
			end.text = words
			end.theme_type_variation = &"StepperButton"
			end.custom_minimum_size = Vector2(32, BwTokens.CONTROL_SMALL)
			steps.add_child(end)
	made.append(stepper)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.theme_type_variation = &"SecondaryButton"
	cancel.position = Vector2(240, 136)
	var save := Button.new()
	save.text = "Save"
	save.theme_type_variation = &"PrimaryButton"
	save.position = Vector2(324, 136)
	var chip := Button.new()
	chip.text = "Bricks"
	chip.theme_type_variation = &"Chip"
	chip.position = Vector2(16, 190)
	made.append_array([cancel, save, chip])
	for control: Control in made:
		ground.add_child(control)
		control.size = control.get_combined_minimum_size()
	pieces["tools"] = Rect2(row[0].position, Vector2(row[-1].position.x + row[-1].size.x - row[0].position.x,
		row[0].size.y))
	pieces["dock"] = Rect2(dock[0].position, Vector2(dock[-1].position.x + dock[-1].size.x - dock[0].position.x,
		dock[0].size.y))
	pieces["stepper"] = Rect2(stepper.position, stepper.size)
	pieces["footer"] = Rect2(cancel.position, Vector2(save.position.x + save.size.x - cancel.position.x,
		maxf(cancel.size.y, save.size.y)))
	pieces["chip"] = Rect2(chip.position, chip.size)
	for _i: int in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var dense: float = root.get_final_transform().get_scale().y
	for piece: String in pieces:
		var rect: Rect2 = (pieces[piece] as Rect2).grow(4.0)
		var from := Vector2i(roundi(rect.position.x * dense), roundi(rect.position.y * dense))
		var span := Vector2i(roundi(rect.size.x * dense), roundi(rect.size.y * dense))
		var cut: Image = image.get_region(Rect2i(from, span))
		var times: int = maxi(1, roundi(960.0 / span.x))
		cut.resize(span.x * times, span.y * times, Image.INTERPOLATE_NEAREST)
		var name: String = "%s_%dx.png" % [piece, roundi(scale)]
		cut.save_png(_out.path_join(name))
		_shots.append({"piece": piece, "scale": scale, "shot": name, "times": times})
		print("  ok   close-up %s" % name)
	ground.queue_free()
	await process_frame


## Each button's ink, read off the window: {id: [ink rect, button rect]} in
## pixels; the ink is what stands off the button's own ground at its left
## (lookrules_probe's reading).
func _inks(buttons: Array[Button]) -> Dictionary:
	for _i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var out: Dictionary = {}
	if image == null:
		return out
	var to_pixels: Transform2D = root.get_final_transform()
	var dense: float = maxf(absf(to_pixels.get_scale().y), 0.01)
	for button: Button in buttons:
		var rect: Rect2 = to_pixels * button.get_global_rect()
		var box := button.get_theme_stylebox("normal") as StyleBoxFlat
		var edge: float = 0.0
		var radius: float = 0.0
		if box != null:
			edge = maxf(box.border_width_top, box.border_width_bottom) * dense
			radius = minf(box.corner_radius_top_left, rect.size.y / dense * 0.5) * dense
		var top: int = ceili(rect.position.y + edge + 1.0)
		var foot: int = floori(rect.end.y - edge - 1.0)
		var left: int = ceili(rect.position.x + maxf(radius, edge) + 1.0)
		var right: int = floori(rect.end.x - maxf(radius, edge) - 1.0)
		if right - left < 4 or foot - top < 4 or right >= image.get_width() or foot >= image.get_height():
			continue
		var ground: Color = image.get_pixel(left, roundi(rect.get_center().y))
		# As drawn: a see-through ink laid on its ground (lookrules_probe's).
		var ink: Color = ground.blend(button.get_theme_color("font_disabled_color" if button.disabled
			else "font_color"))
		var reach: float = _apart(ink, ground)
		if reach < 0.15:
			continue
		var first: int = -1
		var last: int = -1
		for y: int in range(top, foot + 1):
			# A line across it end to end is an edge, never its words.
			if _apart(image.get_pixel(left, y), ground) > reach * 0.4 \
					and _apart(image.get_pixel(right, y), ground) > reach * 0.4:
				continue
			for x: int in range(left, right + 1):
				if _apart(image.get_pixel(x, y), ground) > reach * 0.4:
					if first < 0:
						first = y
					last = y
					break
		if first < 0:
			continue
		out[button.get_instance_id()] = [Rect2(rect.position.x, first, rect.size.x, last + 1 - first), rect]
	return out


func _apart(a: Color, b: Color) -> float:
	return (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0


func _has_class(name: String) -> bool:
	return not _class_path(name).is_empty()


func _class_path(name: String) -> String:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry.get("class")) == name:
			return str(entry.get("path"))
	return ""
