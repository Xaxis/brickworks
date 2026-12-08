## The app's design system holds (themecore): its two themes are the tokens'
## own, every role is in them in every state, every words colour reads and
## every edge shows, and each component does what it says.
##
##   godot --headless --path . --script src/dev/app_theme_probe.gd
##   tools/probe.sh app_theme_probe
##   ... -- --only=drift,roles,contrast,font,dialog,sheet,popover,toast,dock,toolbar,field,segmented
##
## drift: brickworks_light.tres and brickworks_dark.tres are what
##   make_themes.gd makes from BwTokens now (a theme edited by hand, or a
##   token changed without a run, fails here).
## roles: each role of BwThemeBuilder.ROLES is a type variation of its
##   engine control in both themes; each pressable role has its rest, hover,
##   pressed, disabled and focus boxes and a colour for its words in each;
##   the focus ring is drawn (an edge, outside the control, but inside a row).
## contrast: measured off the themes, each role's words in each state over
##   its own box on every surface it stands on, at least 4.5:1 (WCAG AA for
##   words of 13 units); a field's, a chip's, a picker's, a secondary and a
##   danger button's edge the line role (lookrules, 12-07: the owner called
##   the 3:1 grey edges wrong), the focus ring's at least 3:1 (1.4.11). The
##   worst of each is printed.
## font: the type is Inter as a multichannel signed distance field, its
##   three weights distinct.
## dialog, sheet, popover, toast, dock, toolbar, field, segmented: each
##   component driven as a person drives it: its answers, Escape, a click
##   beside it, the focus in and back, its first frame the next one drawn.
extends SceneTree

var _failures: int = 0
var _only: PackedStringArray = []


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",", false)
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _wanted(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


func _frames(count: int) -> void:
	for _i: int in count:
		await process_frame


## Frames for [param ms] of the clock at least: headless frames come as fast
## as they can, and an animation runs by the clock.
func _wait_ms(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame


func _run() -> void:
	await process_frame
	if _wanted("drift"):
		_drift()
	if _wanted("roles"):
		_roles()
	if _wanted("contrast"):
		_contrast()
	if _wanted("touch"):
		_touch_and_base()
	if _wanted("font"):
		_font()
	var host := Control.new()
	host.name = "Host"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	host.theme = BwTheme.theme()
	await _frames(2)
	if _wanted("dialog"):
		await _dialog(host)
	if _wanted("sheet"):
		await _sheet()
	if _wanted("popover"):
		await _popover(host)
	if _wanted("toast"):
		await _toast(host)
	if _wanted("dock"):
		await _dock(host)
	if _wanted("toolbar"):
		await _toolbar(host)
	if _wanted("field"):
		await _field(host)
	if _wanted("segmented"):
		await _segmented(host)
	print("app_theme: %s" % ("all checks passed" if _failures == 0 else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


# -- the themes ----------------------------------------------------------------


func _drift() -> void:
	var make: GDScript = load("res://ui/theme/make_themes.gd")
	for which: Array in [[false, false], [true, false], [false, true], [true, true]]:
		var built: Theme = BwThemeBuilder.build(which[0], make.fonts(), which[1])
		var path: String = BwTheme.path(which[0], which[1])
		var saved: Theme = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Theme
		var differ: PackedStringArray = make.differences(built, saved)
		_check("%s is the tokens' own: %d differences%s" % [path.get_file(), differ.size(),
			(" (%s)" % ", ".join(differ.slice(0, 6))) if not differ.is_empty() else ""], differ.is_empty())


## Every target of the touch themes a finger's 44 units, measured on the
## engine's own controls; the desk's a step smaller. And the engine's own
## controls a model tree, a parts list and a form are made of, styled.
func _touch_and_base() -> void:
	var host := Control.new()
	root.add_child(host)
	for is_touch: bool in [false, true]:
		host.theme = BwTheme.theme(true, is_touch)
		var heights: Dictionary = {}
		var picture: Texture2D = host.theme.get_icon(&"close", &"BwIcons")
		for role: String in _pressable():
			# Each as it is used: a picture alone, a picture over its word, words.
			var button := Button.new()
			button.theme_type_variation = StringName(role)
			if role in ["IconButton", "ToolButton", "RailButtonCompact"]:
				button.icon = picture
			elif role in ["RailButton", "FrameTool"]:
				button.icon = picture
				button.text = "Word"
				button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			elif role == "FramePicker":
				# A picker's 16 picture beside its words (Snap, Turn, the steps'
				# speed): its face is laid out for it (lookrules3).
				button.icon = picture
				button.text = "Word"
			else:
				button.text = "Word"
			host.add_child(button)
			heights[role] = button.get_combined_minimum_size().y
		for pair: Array in [["Field", LineEdit.new()], ["OptionButton", OptionButton.new()],
				["CheckBox", CheckBox.new()], ["TabBar", TabBar.new()]]:
			var control: Control = pair[1]
			if control is LineEdit:
				control.theme_type_variation = &"Field"
			if control is TabBar:
				(control as TabBar).add_tab("Tab")
			if control is BaseButton:
				control.set("text", "Word")
			host.add_child(control)
			heights[pair[0]] = control.get_combined_minimum_size().y
		var least: float = 999.0
		var least_at: String = ""
		for role: String in heights:
			if float(heights[role]) < least:
				least = heights[role]
				least_at = role
		if is_touch:
			_check("touch: every target at least 44 units: the least %.1f (%s)" % [least, least_at], least >= 44.0)
		else:
			_check("desk: a button %.1f and a field %.1f units (the tokens' 32), the least %.1f (%s)" % [
				heights["SecondaryButton"], heights["Field"], least, least_at],
				absf(float(heights["SecondaryButton"]) - 32.0) <= 2.0 and absf(float(heights["Field"]) - 32.0) <= 2.0)
		for child: Node in host.get_children():
			child.free()
	host.free()
	var theme: Theme = BwTheme.theme(true, false)
	var missing: PackedStringArray = []
	for item: Array in [["Tree", "selected"], ["Tree", "cursor"], ["Tree", "hovered"], ["ItemList", "selected"],
			["ItemList", "hovered"], ["TabBar", "tab_selected"], ["TabContainer", "panel"], ["HSlider", "slider"],
			["VSlider", "grabber_area"], ["RichTextLabel", "normal"], ["VScrollBar", "grabber"], ["ProgressBar", "fill"],
			["CheckBox", "hover"], ["PopupMenu", "hover"]]:
		if not theme.has_stylebox(item[1], item[0]):
			missing.append("%s/%s" % item)
	for item: Array in [["Tree", "arrow"], ["Tree", "arrow_collapsed"], ["TabBar", "close"], ["HSlider", "grabber"],
			["CheckBox", "checked"], ["OptionButton", "arrow"]]:
		if not theme.has_icon(item[1], item[0]):
			missing.append("%s/%s" % item)
	for item: Array in [["RichTextLabel", "default_color"], ["FileDialog", "folder_icon_color"],
			["TabBar", "font_unselected_color"], ["Tree", "font_selected_color"]]:
		if not theme.has_color(item[1], item[0]):
			missing.append("%s/%s" % item)
	_check("the engine's own controls are the theme's: trees, lists, tabs, words at length, sliders, scroll bars, "
		+ "progress, tick boxes, a choice's menu, the file chooser%s" % ((": missing " + ", ".join(missing))
		if not missing.is_empty() else ""), missing.is_empty())
	var italic := theme.get_font("italics_font", "RichTextLabel") as FontVariation
	_check("emphasis in words at length is the words' face slanted",
		italic != null and not is_zero_approx(italic.variation_transform.y.x))


func _roles() -> void:
	for is_dark: bool in [false, true]:
		var theme: Theme = BwTheme.theme(is_dark)
		var which: String = "dark" if is_dark else "light"
		var missing: PackedStringArray = []
		for role: String in BwThemeBuilder.ROLES:
			if theme.get_type_variation_base(role) != StringName(BwThemeBuilder.ROLES[role]):
				missing.append("%s not a %s" % [role, BwThemeBuilder.ROLES[role]])
		_check("%s: every role (%d) is a type variation of its control%s" % [which, BwThemeBuilder.ROLES.size(),
			(": " + ", ".join(missing)) if not missing.is_empty() else ""], missing.is_empty())
		var short: PackedStringArray = []
		var rings: PackedStringArray = []
		for role: String in _pressable():
			for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
				if not theme.has_stylebox(state, role):
					short.append("%s/%s" % [role, state])
			for item: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
					"font_disabled_color"]:
				if not theme.has_color(item, role):
					short.append("%s/%s" % [role, item])
			var ring := theme.get_stylebox("focus", role) as StyleBoxFlat
			var inset: bool = role in BwThemeBuilder.INSET_RINGS
			if ring == null or ring.draw_center or ring.border_width_top < 2 \
					or (not inset and ring.expand_margin_top < 2.0):
				rings.append(role)
		_check("%s: each pressable role (%d) has rest, hover, pressed, disabled and focus, and words for each%s"
			% [which, _pressable().size(), (": " + ", ".join(short)) if not short.is_empty() else ""], short.is_empty())
		_check("%s: each focus ring is an edge of 2 units drawn outside (inside a list row)%s" % [which,
			(": " + ", ".join(rings)) if not rings.is_empty() else ""], rings.is_empty())
		for role: String in ["Field", "FieldHover", "FieldInvalid"]:
			_check("%s: %s has its rest, focus and read-only boxes" % [which, role],
				theme.has_stylebox("normal", role) and theme.has_stylebox("focus", role) \
				and theme.has_stylebox("read_only", role))


func _pressable() -> Array[String]:
	var out: Array[String] = []
	for role: String in BwThemeBuilder.ROLES:
		if BwThemeBuilder.ROLES[role] in ["Button", "OptionButton"]:
			out.append(role)
	for role: String in ["CardButton", "ToastAction", "SegmentedInTrack"]:
		out.append(role)
	return out


## The relative luminance of [param colour] (WCAG 2), and the contrast of two.
static func _luminance(colour: Color) -> float:
	var channels: Array[float] = []
	for c: float in [colour.r, colour.g, colour.b]:
		channels.append(c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


static func _ratio(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## [param top] laid over [param under], as drawn.
static func _over(top: Color, under: Color) -> Color:
	return Color(lerpf(under.r, top.r, top.a), lerpf(under.g, top.g, top.a), lerpf(under.b, top.b, top.a), 1.0)


func _contrast() -> void:
	for is_dark: bool in [false, true]:
		var theme: Theme = BwTheme.theme(is_dark)
		var which: String = "dark" if is_dark else "light"
		var surfaces: Dictionary = {}
		for name: String in ["bg", "bg_soft", "panel", "panel_hi", "raised"]:
			surfaces[name] = BwTokens.colour(name, is_dark)
		# Words over their own box, in each state a person reads them in.
		var worst: float = 99.0
		var worst_at: String = ""
		var low: PackedStringArray = []
		var states: Dictionary = {"normal": "font_color", "hover": "font_hover_color", "pressed": "font_pressed_color",
			"focus": "font_focus_color"}
		for role: String in _pressable():
			var on: Array = ["toast"] if role == "ToastAction" else surfaces.keys()
			for state: String in states:
				var box := theme.get_stylebox("normal" if state == "focus" else state, role) as StyleBoxFlat
				var ink: Color = theme.get_color(states[state], role)
				for surface: String in on:
					var ground: Color = BwTokens.colour(surface, is_dark)
					var fill: Color = _over(box.bg_color, ground) if box != null and box.draw_center else ground
					var ratio: float = _ratio(ink, fill)
					if ratio < worst:
						worst = ratio
						worst_at = "%s %s on %s" % [role, state, surface]
					if ratio < 4.5:
						low.append("%s %s on %s %.2f" % [role, state, surface, ratio])
		# Words that stand on a surface: labels, in the places they are used.
		var labels: Dictionary = {"Label": ["bg", "panel", "panel_hi", "raised"], "DialogTitle": ["panel"],
			"DialogBody": ["panel"], "DockTitle": ["panel"], "SectionHeader": ["bg", "panel", "panel_hi"],
			"FieldLabel": ["bg", "panel", "panel_hi"], "FieldHelp": ["bg", "panel", "panel_hi"],
			"FieldError": ["bg", "panel", "panel_hi"], "ToolGroupLabel": ["bg", "panel", "bg_soft"],
			"StatusText": ["bg_soft"], "TooltipText": ["raised"], "ToastText": ["toast"]}
		for role: String in labels:
			for surface: String in labels[role]:
				var ratio: float = _ratio(theme.get_color("font_color", role), BwTokens.colour(surface, is_dark))
				if ratio < worst:
					worst = ratio
					worst_at = "%s on %s" % [role, surface]
				if ratio < 4.5:
					low.append("%s on %s %.2f" % [role, surface, ratio])
		# A field's words and its placeholder on its fill; a menu's rows, one
		# under the pointer.
		var field_fill: Color = BwTokens.colour("field", is_dark)
		for item: String in ["font_color", "font_placeholder_color"]:
			var ratio: float = _ratio(theme.get_color(item, "Field"), field_fill)
			if ratio < 4.5:
				low.append("Field %s %.2f" % [item, ratio])
			if ratio < worst:
				worst = ratio
				worst_at = "Field %s" % item
		var raised: Color = BwTokens.colour("raised", is_dark)
		var lit: Color = _over((theme.get_stylebox("hover", "Menu") as StyleBoxFlat).bg_color, raised)
		for pair: Array in [["font_color", raised], ["font_hover_color", lit], ["font_disabled_color", raised],
				["font_accelerator_color", raised], ["font_accelerator_color", lit]]:
			var ratio: float = _ratio(theme.get_color(pair[0], "Menu"), pair[1])
			if ratio < 4.5:
				low.append("Menu %s %.2f" % [pair[0], ratio])
			if ratio < worst:
				worst = ratio
				worst_at = "Menu %s" % pair[0]
		# The radial menu's words on its slices, one lit.
		for pair: Array in [["ink", "slice"], ["ink_hover", "slice_hover"], ["ink_faint", "slice"]]:
			var ratio: float = _ratio(theme.get_color(pair[0], "RadialMenu"), theme.get_color(pair[1], "RadialMenu"))
			if ratio < 4.5:
				low.append("RadialMenu %s on %s %.2f" % [pair[0], pair[1], ratio])
			if ratio < worst:
				worst = ratio
				worst_at = "RadialMenu %s" % pair[0]
		_check("%s: every words colour at least 4.5:1 over what it stands on; the least %.2f (%s)%s" % [which,
			worst, worst_at, (": " + ", ".join(low.slice(0, 8))) if not low.is_empty() else ""], low.is_empty())
		# A control's edge is the line role's hairline (lookrules, 12-07: the
		# owner called the 3:1 grey edges wrong; a control is told by its fill
		# and its words), and the focus ring is what stands out, 3:1.
		var edges_low: PackedStringArray = []
		var least: float = 99.0
		for role: String in ["Field", "FieldOption", "SecondaryButton", "DangerButton", "Chip", "FramePicker"]:
			var box := theme.get_stylebox("normal", role) as StyleBoxFlat
			if not box.border_color.is_equal_approx(BwTokens.colour("line", is_dark)):
				edges_low.append("%s edge %s, not the line role" % [role, box.border_color.to_html(true)])
		var ring := theme.get_stylebox("focus", "PrimaryButton") as StyleBoxFlat
		for surface: String in ["bg", "bg_soft", "panel", "panel_hi", "raised"]:
			var ratio: float = _ratio(ring.border_color, BwTokens.colour(surface, is_dark))
			least = minf(least, ratio)
			if ratio < 3.0:
				edges_low.append("focus ring on %s %.2f" % [surface, ratio])
		_check("%s: each control's edge the line role, the focus ring at least 3:1 on what it stands on; the least %.2f%s" % [
			which, least, (": " + ", ".join(edges_low)) if not edges_low.is_empty() else ""], edges_low.is_empty())


func _font() -> void:
	var theme: Theme = BwTheme.theme(true)
	var text := theme.default_font as FontVariation
	var base := text.base_font as FontFile if text != null else null
	_check("the type is a FontVariation of Inter, drawn as a multichannel signed distance field",
		base != null and base.multichannel_signed_distance_field and base.get_font_name().contains("Inter"))
	var weights: Array = []
	for role: String in ["Label", "PrimaryButton", "DialogTitle"]:
		var font := theme.get_font("font", role) as FontVariation
		var face := font.base_font as FontFile if font != null else null
		# By its file: the engine reads a 620 face's weight as 600.
		weights.append(face.resource_path.get_file().get_basename().get_slice("-", 1).to_int()
			if face != null and face.multichannel_signed_distance_field else 0)
	_check("words, buttons and titles are three weights of it, each its own face as MSDF: %s" % str(weights),
		weights == [400, 500, 620])


# -- the components ------------------------------------------------------------


func _key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func _click(at: Vector2, viewport: Viewport = null) -> void:
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.position = at
		press.global_position = at
		if viewport != null:
			viewport.push_input(press)
		else:
			Input.parse_input_event(press)
	Input.flush_buffered_events()


func _dialog(host: Control) -> void:
	var before := Button.new()
	before.text = "Before"
	host.add_child(before)
	before.grab_focus()
	await _frames(1)
	# The primary answer, and the dialog in the next frame.
	var dialog: BwDialog = BwDialog.create(host, "Delete this model?", "It goes for good.", "Delete", "Cancel")
	var answer: Array = [null]
	var asking := func() -> void: answer[0] = await dialog.ask()
	asking.call()
	var drawn_at: int = Engine.get_process_frames()
	await process_frame
	var panel: Control = dialog.get_node("%Panel")
	var frame: Control = dialog.get_node("%Frame")
	_check("a dialog is up the frame after it is asked: in the tree, laid out (%s), showing (%.2f)" % [
		str(panel.size), frame.modulate.a], dialog.is_inside_tree() and panel.size.x > 0.0 and frame.modulate.a > 0.0
		and Engine.get_process_frames() - drawn_at == 1)
	_check("it is a sheet nowhere but a phone's window: a BwDialog here", not dialog is BwSheet)
	await _frames(2)
	var primary: Button = dialog.get_node("%Primary")
	var secondary: Button = dialog.get_node("%Secondary")
	var close: Button = dialog.get_node("%Close")
	_check("its primary button has the keys as it opens", primary.has_focus())
	_check("its title names it to a screen reader and its words describe it",
		panel.accessibility_name == "Delete this model?" and panel.accessibility_description == "It goes for good.")
	_check("its close button is named Close and has its picture",
		close.accessibility_name == "Close" and close.icon != null)
	_check("secondary left of primary", secondary.get_global_rect().position.x < primary.get_global_rect().position.x)
	var last_path: NodePath = primary.focus_next
	_check("Tab goes round inside it: past the primary is the first of its own (%s)" % str(last_path),
		not last_path.is_empty() and primary.get_node(last_path) == close)
	var started: int = Time.get_ticks_msec()
	primary.pressed.emit()
	await process_frame
	_check("the primary answers PRIMARY", answer[0] == BwDialog.Result.PRIMARY)
	_check("the keys go back where they were when it closes", before.has_focus())
	while is_instance_valid(dialog) and Time.get_ticks_msec() - started < 2000:
		await process_frame
	var gone_ms: int = Time.get_ticks_msec() - started
	_check("it is gone once it has faded out: %d ms (closing is %d ms)" % [gone_ms,
		int(BwTokens.MOTION["close"] * 1000.0)], not is_instance_valid(dialog) and gone_ms < 600)

	# Escape, a click beside it, the close button, the secondary.
	for how: String in ["escape", "outside", "close", "secondary", "outside_kept"]:
		var asked: BwDialog = BwDialog.create(host, "Rename it?", "", "Rename", "Cancel")
		asked.close_on_outside = how != "outside_kept"
		var said: Array = [null]
		var ask_it := func() -> void: said[0] = await asked.ask()
		ask_it.call()
		await _frames(3)
		match how:
			"escape":
				_key(KEY_ESCAPE)
			"outside", "outside_kept":
				_click(Vector2(4, 4))
			"close":
				(asked.get_node("%Close") as Button).pressed.emit()
			"secondary":
				(asked.get_node("%Secondary") as Button).pressed.emit()
		await _frames(2)
		var wanted: Variant = {"escape": BwDialog.Result.DISMISSED, "outside": BwDialog.Result.DISMISSED,
			"close": BwDialog.Result.DISMISSED, "secondary": BwDialog.Result.SECONDARY, "outside_kept": null}[how]
		_check("%s answers %s" % [how.replace("_", " "), str(wanted)], said[0] == wanted)
		if how == "outside_kept":
			asked.close(BwDialog.Result.DISMISSED)
		await _wait_ms(250)
	# A field in it: it has the keys, and Return answers as the primary, once.
	var naming: BwDialog = BwDialog.create(host, "Name the model", "", "Save", "Cancel")
	var name_field: BwField = BwField.text("Name")
	naming.body().add_child(name_field)
	var answers: Array = [0, null, ""]
	naming.answered.connect(func(result: BwDialog.Result) -> void:
		answers[0] += 1
		answers[1] = result
		answers[2] = (name_field.control as LineEdit).text)
	naming.ask()
	await _frames(3)
	var box: LineEdit = name_field.control as LineEdit
	_check("a dialog with a field gives the field the keys", box.has_focus())
	for letter: Key in [KEY_C, KEY_A, KEY_S, KEY_T, KEY_L, KEY_E]:
		var typed := InputEventKey.new()
		typed.keycode = letter
		typed.physical_keycode = letter
		typed.unicode = OS.get_keycode_string(letter).to_lower().unicode_at(0)
		typed.pressed = true
		Input.parse_input_event(typed)
	Input.flush_buffered_events()
	await _frames(1)
	_key(KEY_ENTER)
	await _frames(2)
	_key(KEY_ENTER)
	await _frames(2)
	_check("Return in it answers PRIMARY once, with the words typed (%d answers, %s, \"%s\")" % [answers[0],
		str(answers[1]), answers[2]], answers[0] == 1 and answers[1] == BwDialog.Result.PRIMARY and answers[2] == "castle")
	await _wait_ms(250)
	# A danger question: Return does not take it.
	var danger: BwDialog = BwDialog.create(host, "Forget it all?", "", "Forget", "Keep")
	danger.danger = true
	danger.ask()
	await _frames(3)
	var forget: Button = danger.get_node("%Primary")
	_check("a danger question draws its answer as DangerButton and gives the keys to the other",
		forget.theme_type_variation == &"DangerButton" and (danger.get_node("%Secondary") as Button).has_focus())
	_click(Vector2(4, 4))
	await _frames(2)
	_check("a click beside a danger question does not close it", is_instance_valid(danger) and not danger._closing)
	danger.close(BwDialog.Result.DISMISSED)
	await _wait_ms(250)
	# Words typed are never thrown away by a stray click.
	var typing: BwDialog = BwDialog.create(host, "Name the step", "", "Name it", "Cancel")
	typing.body().add_child(BwField.text("Name"))
	typing.ask()
	await _frames(3)
	_click(Vector2(4, 4))
	await _frames(2)
	_check("a click beside a dialog with a field does not close it", is_instance_valid(typing) and not typing._closing)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check("Escape still does", not is_instance_valid(typing) or typing._closing)
	await _wait_ms(250)
	before.queue_free()


func _sheet() -> void:
	var phone := SubViewport.new()
	phone.size = Vector2i(390, 844)
	root.add_child(phone)
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone.add_child(host)
	await _frames(1)
	var sheet: BwDialog = BwDialog.create(host, "Publish it?", "Everyone can see it.", "Publish", "Not now")
	_check("on a phone's window BwDialog.create gives a sheet", sheet is BwSheet)
	var said: Array = [null]
	var ask_it := func() -> void: said[0] = await sheet.ask()
	ask_it.call()
	await _wait_ms(350)
	var panel: Control = sheet.get_node("%Panel")
	var primary: Button = sheet.get_node("%Primary")
	var secondary: Button = sheet.get_node("%Secondary")
	_check("the sheet is the window's width at its foot (%s)" % str(panel.get_global_rect()),
		is_equal_approx(panel.size.x, 390.0) and absf(panel.get_global_rect().end.y - 844.0) < 1.0)
	_check("its buttons are stacked, the primary over the secondary, each a finger's 44",
		primary.get_global_rect().position.y < secondary.get_global_rect().position.y
		and primary.size.y >= 44.0 and secondary.size.y >= 44.0)
	_click(Vector2(20, 40), phone)
	await _frames(2)
	_check("a tap above it answers DISMISSED", said[0] == BwDialog.Result.DISMISSED)
	await _wait_ms(250)
	phone.queue_free()


func _popover(host: Control) -> void:
	var anchor := Button.new()
	anchor.text = "Colour"
	anchor.position = Vector2(200, 100)
	host.add_child(anchor)
	await _frames(2)
	anchor.grab_focus()
	var content := Button.new()
	content.text = "Red"
	var popover: BwPopover = BwPopover.open_at(anchor, content, "Colour")
	await _frames(3)
	var panel: Control = popover.get_node("%Panel")
	_check("a popover opens under its control (%s under %s)" % [str(panel.get_global_rect().position),
		str(anchor.get_global_rect())], panel.get_global_rect().position.y >= anchor.get_global_rect().end.y)
	_check("the keys go into it", content.has_focus())
	var other: BwPopover = BwPopover.open_at(anchor, Label.new(), "Size")
	await _frames(2)
	_check("opening another puts the first away", not is_instance_valid(popover) or popover._closing)
	_key(KEY_ESCAPE)
	await _wait_ms(300)
	_check("Escape puts it away and gives the keys back to its control",
		not is_instance_valid(other) and anchor.has_focus())
	anchor.queue_free()


func _toast(host: Control) -> void:
	var undone: Array = [0]
	var toast: BwToast = BwToast.say(host, "3 parts removed", "Undo", func() -> void: undone[0] += 1)
	await _frames(3)
	var panel: Control = toast.get_node("%Panel")
	var text: Label = toast.get_node("%Text")
	_check("a toast stands at the window's foot, centred (%s)" % str(panel.get_global_rect()),
		absf(panel.get_global_rect().get_center().x - host.size.x * 0.5) < 2.0
		and panel.get_global_rect().end.y < host.size.y)
	_check("a screen reader hears it as it comes", text.accessibility_live == DisplayServer.LIVE_POLITE)
	(toast.get_node("%Action") as Button).pressed.emit()
	await _wait_ms(300)
	_check("its act runs and it goes", undone[0] == 1 and not is_instance_valid(toast))
	for index: int in 5:
		BwToast.say(host, "Saved %d" % index)
	await _frames(3)
	_check("never more than three at once: %d" % BwToast.shown().size(), BwToast.shown().size() == 3)
	var lasting: BwToast = BwToast.shown()[2]
	var started: int = Time.get_ticks_msec()
	while is_instance_valid(lasting) and Time.get_ticks_msec() - started < 8000:
		await process_frame
	var stayed: float = (Time.get_ticks_msec() - started) / 1000.0
	_check("each goes by itself after about %.0f s: %.1f s" % [BwTokens.MOTION["toast"], stayed],
		stayed >= 3.5 and stayed < 6.0)


func _dock(host: Control) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BwDock.STORE))
	var dock: BwDock = BwDialog.scene("res://ui/components/bw_dock.tscn").instantiate() as BwDock
	dock.dock_id = "probe_parts"
	dock.title = "Parts"
	host.add_child(dock)
	await _frames(3)
	var content: Control = dock.content()
	var collapse: Button = dock.get_node("%Collapse")
	_check("a dock is a region named by its title, its chevron named for what it does",
		(dock.get_node("%Panel") as Control).accessibility_name == "Parts" and collapse.accessibility_name == "Collapse Parts")
	collapse.pressed.emit()
	await _wait_ms(300)
	_check("its chevron folds it to its title", dock.is_folded and not content.visible
		and collapse.accessibility_name == "Expand Parts")
	var grip: Control = dock.get_child(dock.get_child_count(true) - 1, true)
	dock.fold(false, false)
	await _frames(2)
	grip.grab_focus()
	var wide: float = dock.width
	_key(KEY_RIGHT)
	await _frames(2)
	_check("its grip, focused, makes it wider by the arrow key: %.0f to %.0f" % [wide, dock.width],
		is_equal_approx(dock.width, wide + BwDock.STEP))
	dock._set_width(9999.0, true)
	_check("never wider than its most: %.0f" % dock.width, is_equal_approx(dock.width, dock.max_width))
	dock.fold(true, false)
	dock.queue_free()
	await _frames(2)
	var again: BwDock = BwDialog.scene("res://ui/components/bw_dock.tscn").instantiate() as BwDock
	again.dock_id = "probe_parts"
	again.title = "Parts"
	host.add_child(again)
	await _frames(2)
	_check("it remembers its width and that it was folded", again.is_folded
		and is_equal_approx(again.width, again.max_width))
	again.queue_free()


func _toolbar(host: Control) -> void:
	var bar: BwToolbar = BwDialog.scene("res://ui/components/bw_toolbar.tscn").instantiate() as BwToolbar
	var presses: Array = [0]
	var groups: Array[BwToolGroup] = []
	for named: String in ["Build", "View", "Colour", "Check"]:
		var group: BwToolGroup = BwDialog.scene("res://ui/components/bw_tool_group.tscn").instantiate() as BwToolGroup
		group.label = named
		bar.add_child(group)
		groups.append(group)
	host.add_child(bar)
	await _frames(1)
	for group: BwToolGroup in groups:
		for words: String in ["One", "Two", "Three"]:
			var tool: Button = group.add_tool("%s %s" % [group.label, words], null, "", group.label == "Build")
			tool.pressed.connect(func() -> void: presses[0] += 1)
	bar.size = Vector2(1200, 48)
	await _frames(3)
	_check("with room, every group is shown and More is not", bar.overflowed().is_empty())
	bar.size = Vector2(260, 48)
	await _frames(3)
	var over: Array[BwToolGroup] = bar.overflowed()
	_check("in 260 units the last groups go into More: %s" % str(over.map(func(g: BwToolGroup) -> String: return g.label)),
		not over.is_empty() and over.back() == groups.back() and not groups.back().visible)
	var more: MenuButton = bar.get_child(bar.get_child_count(true) - 1, true) as MenuButton
	bar._fill_menu()
	var menu: PopupMenu = more.get_popup()
	_check("More lists their tools under their names (%d rows)" % menu.item_count,
		menu.item_count == over.size() * 4 and menu.is_item_separator(0) and menu.get_item_text(0) == over[0].label)
	menu.id_pressed.emit(0)
	_check("choosing one presses the tool itself", presses[0] == 1)
	bar.queue_free()


func _field(host: Control) -> void:
	var field: BwField = BwField.text("Model name", "My castle", "Shown on its page")
	host.add_child(field)
	await _frames(2)
	var box: LineEdit = field.control as LineEdit
	_check("a field's text box is named by its label and told its help",
		box.accessibility_name == "Model name" and box.accessibility_description == "Shown on its page"
		and box.theme_type_variation == &"Field")
	field.error = "A name is needed"
	await _frames(1)
	_check("an error shows in place of the help, the box in the bad colour, and is told to a screen reader",
		(field.get_node("%Error") as Control).visible and not (field.get_node("%Help") as Control).visible
		and box.theme_type_variation == &"FieldInvalid" and box.accessibility_description == "A name is needed")
	var count: BwField = BwField.number("How many", 1, 9)
	host.add_child(count)
	await _frames(1)
	_check("a number is a FieldSpin, its text box named", count.control.theme_type_variation == &"FieldSpin"
		and count.text_box().accessibility_name == "How many")
	field.queue_free()
	count.queue_free()


func _segmented(host: Control) -> void:
	var choice: BwSegmented = BwSegmented.make(["Build", "Paint", "Inspect"], 0, "Mode")
	host.add_child(choice)
	await _frames(3)
	var told: Array = [-1]
	choice.changed.connect(func(index: int) -> void: told[0] = index)
	var buttons: Array[Button] = choice.buttons()
	_check("only the chosen one is a stop for Tab", buttons[0].focus_mode == Control.FOCUS_ALL
		and buttons[1].focus_mode == Control.FOCUS_CLICK)
	buttons[0].grab_focus()
	_key(KEY_RIGHT)
	await _frames(2)
	_check("the arrow chooses the next and takes the keys there", told[0] == 1 and buttons[1].has_focus()
		and buttons[1].button_pressed and not buttons[0].button_pressed)
	await _wait_ms(300)
	var want := Rect2(buttons[1].position + (choice.get_node("%Row") as Control).position, buttons[1].size)
	_check("the chosen look slid there (%s)" % str(choice.thumb), choice.thumb.is_equal_approx(want))
	choice.queue_free()
