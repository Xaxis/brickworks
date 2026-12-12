## The look's rules, measured on every surface a person reaches (lookrules,
## 12-07; the owner: "you're too stupid to understand what color borders should
## be and minute spacing between tops and bottoms of buttons", and "all the
## curved borders around everything aren't antialiased"). It walks what
## uxaudit_probe walks (the frame with nothing, one and many chosen, the left
## panel's pages, every menu, the command search and the bell, every command
## that opens a dialog, a panel or a sheet, each page of Settings, Simple, a
## phone's sheets), dark and light, and at each reads every visible button,
## chip, segment, field, card and panel of it for:
##
##   border   an edge in a colour of no role: the line role (white 8-12% on a
##            dark surface, ink 10-14% on a light one, BwTokens "line") or the
##            accent's (accent, accent_edge, focus: a focus ring, the chosen);
##            a filled primary with any edge; a quiet button edged at rest
##   height   a button or field whose height is off the size scale
##            (BwTokens.HEIGHTS)
##   padding  a button's words not centred: its label's ink (a capital's, read
##            off the window's pixels with the words put as "H") further from
##            its top than its foot, or the reverse, by over a pixel; and a
##            picture beside words off their centre line by over a pixel
##   gap      room between two controls stacked or in a row (a box's) off the
##            4-unit grid
##   corner   a rounded box (the theme's or a control's own) not drawn
##            smooth: anti-aliasing off, softened over under a pixel as the
##            window draws it, or fewer sides to a corner than BwTheme.smooth
##            gives its radius at this density
##   chip     a colour's picture (ColourFace.MARK: a colour drop-down's chip,
##            a swatch, the right-click menu's Paint) tinted: its button's
##            icon colour for its state, or its menu row's, not white, so the
##            light theme's ink drew "Red" beside a black square (uxaudit10 #8)
##   theme    a control given a theme of its own of the other kind than the
##            surface it is in (a dark theme's row in a light dialog), with no
##            ground of its own to stand on: Welcome back's Retry stood black
##            and its words pale on light's card (reds21)
##
## Each fault is counted once (a box by its resource, a control by its path)
## and named; the last line is the count. 0 is the bar.
##
##   PROBE_SIZE=1440x900 tools/probe.sh lookrules_probe -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh lookrules_probe -- --pictures=DIR --phone
##   godot --path . --resolution 1440x900 --script src/dev/lookrules_probe.gd -- --pictures=DIR
##
## --parts= and --themes= and --only= as uxaudit_probe's; DIR/lookrules.json
## holds every fault.
extends "res://src/dev/uxaudit_probe.gd"

## Every fault by its key, once: {key: {"check", "where", "what"}}.
var _faults: Dictionary = {}
var _by_check: Dictionary = {"border": 0, "height": 0, "padding": 0, "gap": 0, "corner": 0, "chip": 0,
	"theme": 0}
var _read_chips: int = 0
var _read_themes: int = 0
var _read_boxes: int = 0
var _read_buttons: int = 0
var _read_words: int = 0
var _read_gaps: int = 0

## The boxes a control of each kind draws, by item.
const BOXES: Dictionary = {
	"Button": ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"],
	"LineEdit": ["normal", "focus", "read_only"],
	"TextEdit": ["normal", "focus", "read_only"],
	"PanelContainer": ["panel"],
	"Panel": ["panel"],
	"ProgressBar": ["background", "fill"],
	"TabBar": ["tab_selected", "tab_unselected", "tab_hovered", "tab_focus"],
	"TabContainer": ["panel", "tab_selected", "tab_unselected", "tab_hovered", "tab_focus"],
	"Tree": ["panel", "selected", "selected_focus", "cursor", "hovered", "focus"],
	"ItemList": ["panel", "selected", "selected_focus", "cursor", "hovered", "focus"],
	"ScrollBar": ["grabber", "grabber_highlight", "grabber_pressed"],
	"PopupMenu": ["panel", "hover"],
}


func _run() -> void:
	# The faults and the counts in DIR, beside uxaudit's pictures; its rows
	# and pictures are kept too (a picture of each surface measured).
	await super()
	_report()


func _picture(kind: String, name: String, words: String, top: Variant) -> void:
	await super(kind, name, words, top)
	var scope: Node = top as Node
	if scope == null or not is_instance_valid(scope):
		var dialog: Variant = BwDialog.newest()
		scope = dialog if dialog != null and is_instance_valid(dialog) and (dialog as Node).is_inside_tree() \
			else root
	var where: String = "%s %s %s %s" % [_size_tag(), _theme, kind, name]
	await _measure(scope, where)


func _measure(scope: Node, where: String) -> void:
	var controls: Array[Control] = []
	var windows: Array[Window] = []
	var walk: Array[Node] = [scope]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		if node is Window and node != root and node != scope:
			continue
		if node is Window:
			windows.append(node as Window)
		elif node is Control and not (node as Control).is_visible_in_tree():
			continue
		elif node is CanvasLayer and not (node as CanvasLayer).visible:
			continue
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))
		if node is Control and _on_screen(node as Control):
			controls.append(node as Control)
	for window: Window in windows:
		if window is PopupMenu and window.visible:
			_menu_boxes(window as PopupMenu, where)
			_menu_chips(window as PopupMenu, where)
	for control: Control in controls:
		_boxes_of(control, where)
		_height_of(control, where)
		_gaps_of(control, where)
		_chip_of(control, where)
		_theme_of(control, where)
	await _words_of(controls, where)


# -- a theme of the other kind ---------------------------------------------------


## [param control]'s own theme, where it has one, against the theme of the
## surface it is in (its nearest ancestor with one): of the other kind (dark
## in light, light in dark) with no ground of its own drawn under it (a
## PanelContainer's or Panel's face: the dark bar of a light window, a
## toast's inverted ground stand on theirs), it is drawn in the wrong ink on
## the surface's ground.
func _theme_of(control: Control, where: String) -> void:
	if control.theme == null:
		return
	var own: int = _darkness(control.theme)
	if own < 0:
		return
	var above: Node = control.get_parent()
	while above != null and not (above is Control and (above as Control).theme != null):
		above = above.get_parent()
	if above == null:
		return
	var surface: int = _darkness((above as Control).theme)
	_read_themes += 1
	if surface < 0 or surface == own:
		return
	if control is PanelContainer or control is Panel:
		return
	_fault("theme", "own:%s" % _path(control), where, "%s (%s): dressed %s in a %s surface (%s)" % [
		_path(control).right(56), _role(control), "dark" if own == 1 else "light", "dark" if surface == 1 else "light",
		_path(above).right(40)])


## 1 for a dark theme, 0 for a light one, -1 for one that says neither: by the
## ink of its words (a Label's font_color), light ink on a dark theme.
func _darkness(of: Theme) -> int:
	if of == null or not of.has_color(&"font_color", &"Label"):
		return -1
	return 1 if of.get_color(&"font_color", &"Label").get_luminance() > 0.5 else 0


# -- a colour's picture --------------------------------------------------------


## [param control]'s picture, where it is a colour's (ColourFace.MARK; an
## OptionButton's is its chosen row's), drawn as it is: its icon colour for
## the state it is in white.
func _chip_of(control: Control, where: String) -> void:
	var button := control as Button
	if button == null or button.icon == null or not button.icon.has_meta(&"colour_shown"):
		return
	_read_chips += 1
	var item: StringName = &"icon_disabled_color" if button.disabled else &"icon_normal_color"
	var tint: Color = button.get_theme_color(item)
	if minf(tint.r, minf(tint.g, tint.b)) < 0.99:
		var shown: Color = button.icon.get_meta(&"colour_shown")
		_fault("chip", "own:%s" % _path(button), where, "%s (%s): the picture of %s tinted %s, drawn as %s" % [
			_path(button).right(56), _role(button), shown.to_html(false), tint.to_html(false),
			(shown * tint).to_html(false)])


## Each row of [param menu] whose picture is a colour's drawn as it is.
func _menu_chips(menu: PopupMenu, where: String) -> void:
	for index: int in menu.item_count:
		var icon: Texture2D = menu.get_item_icon(index)
		if icon == null or not icon.has_meta(&"colour_shown"):
			continue
		_read_chips += 1
		var tint: Color = menu.get_item_icon_modulate(index)
		if minf(tint.r, minf(tint.g, tint.b)) < 0.99:
			_fault("chip", "menu:%s:%d" % [menu.name, index], where, "%s row %d \"%s\": the picture of %s tinted %s"
				% [menu.name, index, menu.get_item_text(index), (icon.get_meta(&"colour_shown") as Color).to_html(false),
				tint.to_html(false)])


func _on_screen(control: Control) -> bool:
	if control.size.x < 1.0 or control.size.y < 1.0:
		return false
	var shown: Rect2 = _pixels(control)
	var room: Rect2 = Rect2(Vector2.ZERO, Vector2(control.get_viewport().get_visible_rect().size)
		* control.get_viewport().get_final_transform().get_scale())
	return room.encloses(shown.grow(-0.5))


## [param control]'s rect in the window's pixels.
func _pixels(control: Control) -> Rect2:
	var to_pixels: Transform2D = control.get_viewport().get_final_transform() \
		* control.get_global_transform_with_canvas()
	return to_pixels * Rect2(Vector2.ZERO, control.size)


## Pixels to one of [param control]'s units.
func _dense(control: Control) -> float:
	var to_pixels: Transform2D = control.get_viewport().get_final_transform() \
		* control.get_global_transform_with_canvas()
	return maxf(absf(to_pixels.get_scale().y), 0.01)


func _fault(check: String, key: String, where: String, what: String) -> void:
	var full: String = "%s|%s|%s %s" % [check, key, where.get_slice(" ", 0), where.get_slice(" ", 1)]
	if _faults.has(full):
		return
	_faults[full] = {"check": check, "where": where, "what": what}
	_by_check[check] = int(_by_check[check]) + 1
	if int(_by_check[check]) <= 40:
		print("  FAIL %s %s: %s" % [check, where, what])


# -- borders and corners -------------------------------------------------------


func _kind(control: Control) -> String:
	for kind: String in ["TabContainer", "TabBar", "Tree", "ItemList", "ProgressBar", "LineEdit", "TextEdit",
			"PanelContainer", "Panel"]:
		if control.is_class(kind):
			return kind
	if control is BaseButton and control is Button:
		return "Button"
	if control is ScrollBar:
		return "ScrollBar"
	return ""


func _boxes_of(control: Control, where: String) -> void:
	var kind: String = _kind(control)
	if kind.is_empty():
		return
	var role: String = str(control.theme_type_variation)
	for item: String in BOXES[kind]:
		var box: StyleBox = control.get_theme_stylebox(item)
		_read_boxes += 1
		var own: bool = control.has_theme_stylebox_override(item)
		# A theme's box by the role and the control it was first met on, so a
		# fault says where to look (lookrules3).
		var who: String = ("%s.%s (its own)" % [_path(control), item]) if own \
			else ("%s.%s of %s (%s)" % [_box_name(box), item, _role(control), _path(control).right(48)])
		var key: String = ("own:%s:%s" % [_path(control), item]) if own else ("box:%d" % box.get_instance_id()
			if box != null else "none")
		var flat := box as StyleBoxFlat
		if flat != null:
			_edge(flat, item, role, control, who, key, where)
			_corner(flat, control, who, key, where)
		var line := box as StyleBoxLine
		if line != null and not _line_colour(line.color):
			_fault("border", key, where, "%s: a line of %s, no role's" % [who, line.color.to_html(true)])


func _menu_boxes(menu: PopupMenu, where: String) -> void:
	for item: String in BOXES["PopupMenu"]:
		var box: StyleBox = menu.get_theme_stylebox(item)
		var flat := box as StyleBoxFlat
		var who: String = "%s.%s" % [_box_name(box), item]
		var key: String = "box:%d" % box.get_instance_id() if box != null else "none"
		if flat != null:
			_edge(flat, item, "Menu", null, who, key, where)
			_corner_at(flat, Vector2(menu.size), _window_dense(menu), _window_over(menu), who, key, where)
	var separator := menu.get_theme_stylebox("separator") as StyleBoxLine
	if separator != null and not _line_colour(separator.color):
		_fault("border", "box:%d" % separator.get_instance_id(), where,
			"%s.separator: a line of %s, no role's" % [_box_name(separator), separator.color.to_html(true)])


func _window_dense(window: Window) -> float:
	return maxf(absf(window.get_final_transform().get_scale().y), 0.01)


func _window_over(window: Window) -> float:
	return maxf(window.get_oversampling(), 0.01)


func _edge(flat: StyleBoxFlat, item: String, role: String, control: Control, who: String, key: String,
		where: String) -> void:
	var widths: int = flat.border_width_left + flat.border_width_top + flat.border_width_right \
		+ flat.border_width_bottom
	var edged: bool = widths > 0 and flat.border_color.a > 0.004
	if not edged:
		return
	if role == "PrimaryButton" and item != "focus" and item != "disabled":
		_fault("border", key, where, "%s: a filled primary with an edge" % who)
		return
	if role == "QuietButton" and item == "normal":
		_fault("border", key, where, "%s: a quiet button edged at rest" % who)
		return
	# The colour it was given, before BwTheme.smooth laid a see-through line
	# on its fill (the same colour as drawn).
	var base: Array = flat.get_meta(&"bw_smooth_base", [])
	var colour: Color = base[4] if base.size() > 4 and flat.get_meta(&"bw_smooth_out", []) == _edges_now(flat) \
		else flat.border_color
	if item == "focus":
		if not _accent_colour(colour):
			_fault("border", key, where, "%s: a focus ring of %s, not the accent's" % [who, colour.to_html(true)])
		return
	if _line_colour(colour) or _accent_colour(colour):
		return
	if role == "FieldInvalid" and _same(colour, "bad"):
		return
	# A colour's swatch rimmed in its own colour, darker or lighter: the
	# swatch's picture, not an outline.
	if flat.bg_color.a > 0.5 and flat.bg_color.s > 0.12 and colour.s > 0.12 \
			and absf(wrapf(colour.h - flat.bg_color.h, -0.5, 0.5)) < 0.04:
		return
	_fault("border", key, where, "%s: an edge of %s, no role's" % [who, colour.to_html(true)])


## The line role's colour, either theme's (a dark bar in the light theme, the
## toast's inverted ground).
func _line_colour(colour: Color) -> bool:
	return _same(colour, "line")


func _accent_colour(colour: Color) -> bool:
	for name: String in ["accent", "accent_edge", "accent_hi", "focus"]:
		if _same(colour, name):
			return true
	return false


func _same(colour: Color, token: String) -> bool:
	for dark: bool in [true, false]:
		var want: Color = BwTokens.colour(token, dark)
		if absf(want.r - colour.r) < 0.02 and absf(want.g - colour.g) < 0.02 and absf(want.b - colour.b) < 0.02 \
				and absf(want.a - colour.a) < 0.02:
			return true
	return false


func _corner(flat: StyleBoxFlat, control: Control, who: String, key: String, where: String) -> void:
	var over: float = maxf(control.get_viewport().get_oversampling(), 0.01)
	_corner_at(flat, control.size, _dense(control), over, who, key, where)


func _corner_at(flat: StyleBoxFlat, size: Vector2, dense: float, over: float, who: String, key: String,
		where: String) -> void:
	var radius: int = maxi(maxi(flat.corner_radius_top_left, flat.corner_radius_top_right),
		maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right))
	if radius <= 0:
		return
	var drawn: bool = (flat.draw_center and flat.bg_color.a > 0.004) or (flat.border_color.a > 0.004
		and flat.border_width_top + flat.border_width_left + flat.border_width_right + flat.border_width_bottom > 0) \
		or (flat.shadow_size > 0 and flat.shadow_color.a > 0.004)
	if not drawn:
		return
	var shown: float = minf(float(radius), minf(size.x, size.y) * 0.5 + flat.expand_margin_top)
	if not flat.anti_aliasing:
		_fault("corner", key, where, "%s: corners drawn with no anti-aliasing" % who)
		return
	var soft: float = flat.anti_aliasing_size / over * dense
	if soft < 0.999:
		_fault("corner", key, where, "%s: softened over %.2f px, under one" % [who, soft])
		return
	# BwTheme.smooth's own count where this tree has it, else the one
	# SimpleLayer.smooth gave its faces.
	var need: int = int((BwTheme as GDScript).call("corner_sides", shown, dense)) if _has_static("corner_sides") \
		else clampi(ceili(1.76 * sqrt(shown * dense)), 8, 20)
	if flat.corner_detail < need:
		_fault("corner", key, where, "%s: %d sides to a corner of %.0f px, %d wanted" % [who, flat.corner_detail,
			shown * dense, need])


# -- heights -------------------------------------------------------------------


func _height_of(control: Control, where: String) -> void:
	if not (control is Button or control is LineEdit or control is SpinBox):
		return
	if control.get_parent() is SpinBox:
		return
	var tall: float = control.size.y
	# A tile (a part's picture and name, a model's card) is a picture's size, not
	# a control's.
	if tall > 56.0:
		return
	# A colour's swatch (a button with no words and no picture, its face the
	# colour) and a count's badge are a picture's size too.
	var button := control as Button
	if button != null and ((button.text.is_empty() and button.icon == null) or _role(button).contains("Badge")):
		return
	_read_buttons += 1
	var scale: Array = _heights()
	for step: Variant in scale:
		if absf(tall - float(step)) < 0.51:
			return
	_fault("height", "node:" + _path(control), where, "%s (%s) %.1f tall, off the scale %s" % [_path(control),
		_role(control), tall, str(scale)])


func _heights() -> Array:
	var tokens: Dictionary = (BwTokens as GDScript).get_script_constant_map()
	if tokens.has("HEIGHTS"):
		return (tokens["HEIGHTS"] as Dictionary).values()
	return [BwTokens.CONTROL_SMALL, BwTokens.CONTROL, BwTokens.CONTROL_TOUCH]


# -- gaps ----------------------------------------------------------------------


func _gaps_of(control: Control, where: String) -> void:
	var box := control as BoxContainer
	if box == null:
		return
	var shown: Array[Control] = []
	for n: int in box.get_child_count():
		var child := box.get_child(n) as Control
		if child != null and child.visible and not child.top_level:
			shown.append(child)
	if shown.size() < 2:
		return
	var down: bool = box.vertical
	for n: int in shown.size() - 1:
		var a: Control = shown[n]
		var b: Control = shown[n + 1]
		var gap: float = (b.position.y - a.position.y - a.size.y) if down else (b.position.x - a.position.x - a.size.x)
		if gap < 0.5:
			continue
		_read_gaps += 1
		# Within a unit of the grid: a line of words is a fraction of a unit
		# tall (Inter at 13 is 15.98), and a box lays its children on whole
		# units, so a gap of 16 can measure 16.8; 2, 6, 9, 10 and 14 are
		# choices.
		if absf(gap - 4.0 * roundf(gap / 4.0)) > 1.01:
			_fault("gap", "node:%s:%d" % [_path(box), n], where, "%s: %.1f between %s and %s, off the 4-unit grid"
				% [_path(box), gap, a.name, b.name])


# -- words in buttons, read off the pixels ----------------------------------------


func _words_of(controls: Array[Control], where: String) -> void:
	await _tools_of(controls, where)
	var buttons: Array[Button] = []
	for control: Control in controls:
		var button := control as Button
		if button == null or button.text.strip_edges().is_empty() or button.text.contains("\n"):
			continue
		if button.autowrap_mode != TextServer.AUTOWRAP_OFF or button is CheckBox or button is CheckButton:
			continue
		if button.size.y > 56.0 or button.size.y < 12.0 or _clipped(button):
			continue
		buttons.append(button)
	if buttons.is_empty():
		return
	var kept: Array = []
	for button: Button in buttons:
		kept.append([button.text, button.icon])
	# The label alone, as a capital: its ink is the cap height the eye centres.
	# A picture over its words (a tool) keeps its picture: the two are centred
	# together.
	for button: Button in buttons:
		button.text = "H"
		if button.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
			button.icon = null
	var words: Dictionary = await _inks(buttons)
	var pictured: Array[Button] = []
	for n: int in buttons.size():
		var button: Button = buttons[n]
		if kept[n][1] != null and button.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
			button.text = ""
			button.icon = kept[n][1]
			pictured.append(button)
	var pictures: Dictionary = await _inks(pictured) if not pictured.is_empty() else {}
	for n: int in buttons.size():
		buttons[n].text = kept[n][0]
		buttons[n].icon = kept[n][1]
	for button: Button in buttons:
		var ink: Variant = words.get(button.get_instance_id())
		if ink == null:
			continue
		_read_words += 1
		var box: Rect2 = ink[0]
		var rect: Rect2 = ink[1]
		# In whole pixel rows: the ink's rows against the rows the button's box
		# covers (a box at y 100.5 covers from row 100 or 101, as drawn).
		var above: float = box.position.y - roundf(rect.position.y)
		var below: float = roundf(rect.end.y) - box.end.y
		var what: String = "%s (%s, \"%s\")" % [_path(button), _role(button), button.text.left(24)]
		if absf(above - below) > 1.01:
			_fault("padding", "node:" + _path(button), where,
				"%s: its words %.0f px from its top, %.0f from its foot (its box %.1f px tall at %.1f)"
				% [what, above, below, rect.size.y, rect.position.y])
		var picture: Variant = pictures.get(button.get_instance_id())
		if picture != null:
			var mid_words: float = box.get_center().y
			var mid_picture: float = (picture[0] as Rect2).get_center().y
			if absf(mid_words - mid_picture) > 1.01:
				_fault("padding", "icon:" + _path(button), where, "%s: its picture's centre %.1f px off its words'"
					% [what, mid_picture - mid_words])
	await _frames(2)


## Whether [param control] is cut by what holds it (a list scrolled so it is
## half out of sight): its words' room is then not its own to read.
func _clipped(control: Control) -> bool:
	var rect: Rect2 = control.get_global_rect().grow(-0.5)
	var up: Node = control.get_parent()
	while up != null and up is Control:
		var holder := up as Control
		if holder.clip_contents and not holder.get_global_rect().encloses(rect):
			return true
		up = up.get_parent()
	return false


## A tool's picture and word (BwToolButton), which it lays out itself: the
## top of the square its picture is drawn in (each icon's strokes have their
## own room inside it; BwToolButton.picture_rect, where it draws it) as far
## from the button's top as its word's foot, read off the pixels with the
## word put as "H", from its foot; a word beside its picture on the square's
## centre line; a picture alone in the middle. And the tools of one row on
## one line (lookrules3; tools_2x showed Move's word under Select's): every
## word's foot on the same pixel row. A bar that lays its tools out again
## puts its own words back (the phone dock): a word that hangs under its
## line (g, p, y) is then not read.
func _tools_of(controls: Array[Control], where: String) -> void:
	var tools: Array[Button] = []
	for control: Control in controls:
		var tool := control as BwToolButton
		if tool != null and tool.size.y <= 56.0 and tool.size.y >= 12.0 \
				and (not tool.word.is_empty() or tool.picture != null):
			tools.append(tool)
	if tools.is_empty():
		return
	var kept: Array = []
	for button: Button in tools:
		var tool := button as BwToolButton
		# The tool on is read up, as the rest: the accent's line under it is
		# the mark of the one chosen, not its words' ink (_inks leaves it out,
		# as the bar presses its tool again each frame).
		kept.append([tool.word, tool.picture, tool.button_pressed])
		tool.set_pressed_no_signal(false)
		if not tool.word.is_empty():
			tool.word = "H"
		if tool.lay == BwToolButton.Lay.BESIDE and tool.picture != null and not tool.word.is_empty():
			tool.picture = null
	# The words' feet with the real pictures, and where each square is drawn.
	var real: Dictionary = await _inks(tools)
	var squares: Dictionary = {}
	for button: Button in tools:
		var tool := button as BwToolButton
		var read: Variant = real.get(tool.get_instance_id())
		if read != null and _hangs(tool.word):
			real.erase(tool.get_instance_id())
		elif read != null and tool.picture != null:
			var to_pixels: Transform2D = tool.get_viewport().get_final_transform() \
				* tool.get_global_transform_with_canvas()
			squares[tool.get_instance_id()] = to_pixels * tool.picture_rect()
	_baselines(tools, real, where)
	var whole: Dictionary = real
	var beside: Array[Button] = []
	for n: int in tools.size():
		var tool := tools[n] as BwToolButton
		if tool.lay == BwToolButton.Lay.BESIDE and kept[n][1] != null and not str(kept[n][0]).is_empty():
			tool.word = ""
			tool.picture = _square(kept[n][1])
			beside.append(tool)
	var pictures: Dictionary = await _inks(beside) if not beside.is_empty() else {}
	for n: int in tools.size():
		var tool := tools[n] as BwToolButton
		tool.word = kept[n][0]
		tool.picture = kept[n][1]
		tool.set_pressed_no_signal(bool(kept[n][2]))
		tool.queue_redraw()
	for button: Button in tools:
		var tool := button as BwToolButton
		var ink: Variant = whole.get(tool.get_instance_id())
		if ink == null:
			continue
		_read_words += 1
		var box: Rect2 = ink[0]
		var rect: Rect2 = ink[1]
		var square: Variant = squares.get(tool.get_instance_id())
		if square != null and tool.lay == BwToolButton.Lay.OVER:
			# Its square's top, and its word's foot (or the square's foot with
			# no word under it).
			box = Rect2(box.position.x, (square as Rect2).position.y, box.size.x,
				(box.end.y if not tool.word.is_empty() else (square as Rect2).end.y) - (square as Rect2).position.y)
		var above: float = box.position.y - roundf(rect.position.y)
		var below: float = roundf(rect.end.y) - box.end.y
		var what: String = "%s (%s, tool \"%s\")" % [_path(tool), _role(tool), tool.word.left(24)]
		if absf(above - below) > 1.01:
			_fault("padding", "node:" + _path(tool), where,
				"%s: its %s %.0f px from its top, %.0f from its foot (its box %.1f px tall, its picture %s)"
				% [what, "picture and word" if not tool.word.is_empty() and tool.picture != null
				and tool.lay == BwToolButton.Lay.OVER else ("word" if not tool.word.is_empty() else "picture"),
				above, below, rect.size.y, str(tool.picture.get_size()) if tool.picture != null else "none"])
		var picture: Variant = pictures.get(tool.get_instance_id())
		if picture != null:
			var off: float = (picture[0] as Rect2).get_center().y - box.get_center().y
			if absf(off) > 1.01:
				_fault("padding", "icon:" + _path(tool), where, "%s: its picture's centre %.1f px off its word's"
					% [what, off])
	await _frames(2)


## The tools of a row (one parent, one height) with their words on one pixel
## row: the foot of each word's capital, its picture over it as drawn.
func _baselines(tools: Array[Button], inks: Dictionary, where: String) -> void:
	var rows: Dictionary = {}
	for button: Button in tools:
		var tool := button as BwToolButton
		var ink: Variant = inks.get(tool.get_instance_id())
		if ink == null or tool.word.is_empty() or tool.lay != BwToolButton.Lay.OVER or tool.get_parent() == null:
			continue
		var key: String = "%d:%d" % [tool.get_parent().get_instance_id(), roundi((ink[1] as Rect2).size.y)]
		if not rows.has(key):
			rows[key] = []
		(rows[key] as Array).append([tool, (ink[0] as Rect2).end.y])
	for key: String in rows:
		var row: Array = rows[key]
		if row.size() < 2:
			continue
		var low: Array = row[0]
		var high: Array = row[0]
		# On one pixel row while each word is the flat-footed "H"; within a
		# pixel where the bar put its own words back (the phone dock), as a
		# round letter's foot (e, o, S) dips under the line by a fiftieth of
		# its size and its softened edge may make a row of it.
		var flat: bool = true
		for one: Array in row:
			if float(one[1]) > float(low[1]):
				low = one
			if float(one[1]) < float(high[1]):
				high = one
			flat = flat and (one[0] as BwToolButton).word == "H"
		if float(low[1]) - float(high[1]) > (0.5 if flat else 1.01):
			var pictures: PackedStringArray = []
			for one: Array in row:
				var tool := one[0] as BwToolButton
				pictures.append("%s %s" % [tool.name, str(tool.picture.get_size()) if tool.picture != null else "none"])
			_fault("padding", "line:" + _path((low[0] as Node).get_parent()), where,
				"%s: the tools' words on two lines, %s's %.0f px under %s's (pictures: %s)" % [
				_path((low[0] as Node).get_parent()), (low[0] as Node).name, float(low[1]) - float(high[1]),
				(high[0] as Node).name, ", ".join(pictures)])


## Whether [param words] hang under their line (a descender): their ink's
## foot is not their line's.
func _hangs(words: String) -> bool:
	for letter: String in ["g", "j", "p", "q", "y", ",", ";"]:
		if words.contains(letter):
			return true
	return false


## A solid square of [param picture]'s size: the room a tool lays its picture
## in, whatever the picture's strokes cover of it.
func _square(picture: Texture2D) -> Texture2D:
	var size: Vector2 = picture.get_size()
	var image := Image.create(maxi(1, picture.get_width()), maxi(1, picture.get_height()), false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var square := ImageTexture.create_from_image(image)
	square.set_size_override(Vector2i(roundi(size.x), roundi(size.y)))
	return square


## Each button's ink, read off what it is drawn in (the window, or a window
## of the engine's own over it, a file chooser: its controls stand in its own
## pixels, and read off the main window they measured nothing, lookrules3):
## {id: [ink rect, button rect]} in pixels; the ink is what stands off the
## button's own ground at its left, in its words' colour as drawn (a greyed
## word's see-through ink laid on that ground), the accent's line under a
## tool on left out.
func _inks(buttons: Array[Button]) -> Dictionary:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var images: Dictionary = {}
	var out: Dictionary = {}
	for button: Button in buttons:
		var view: Viewport = button.get_viewport()
		if not images.has(view.get_instance_id()):
			images[view.get_instance_id()] = view.get_texture().get_image()
		var image: Image = images[view.get_instance_id()]
		if image == null:
			continue
		var rect: Rect2 = _pixels(button)
		var box := button.get_theme_stylebox("normal") as StyleBoxFlat
		var dense: float = _dense(button)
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
		# Its ground where two of three places inside it agree (its top left,
		# its left and right on its middle row): its left on its middle row
		# alone was Save's S, where a button lays its words out again whatever
		# is put in them (Simple's Save and Share, lookrules3), and its words
		# were measured against themselves.
		var ground: Color = _ground_of(image, left, right, top, roundi(rect.get_center().y))
		# The words' colour as drawn: a greyed button's faint ink measured
		# against its full colour lost its capitals' soft top row; and a
		# see-through one (a greyed dock button's ink at 35%) laid on its
		# ground, or its words were never found (lookrules3).
		var ink: Color = ground.blend(button.get_theme_color("font_disabled_color" if button.disabled
			else "font_color"))
		var reach: float = _apart(ink, ground)
		if reach < 0.15:
			continue
		# The accent's line under the tool on (FrameTool's "underline").
		var marked: bool = button.has_theme_color(&"underline", button.theme_type_variation)
		var first: int = -1
		var last: int = -1
		for y: int in range(top, foot + 1):
			# A row inked from end to end is a line across it (the bar's edge
			# above a panel's tab, the line under its row), never its words:
			# a word as wide as a narrow button (the phone dock's Delete) inks
			# both its ends, not the whole row (lookrules3).
			if _apart(image.get_pixel(left, y), ground) > reach * 0.4 \
					and _apart(image.get_pixel(right, y), ground) > reach * 0.4 \
					and _inked(image, left, right, y, ground, reach * 0.4) > 0.9:
				continue
			for x: int in range(left, right + 1):
				var pixel: Color = image.get_pixel(x, y)
				if marked and _chroma(pixel) > 0.25:
					continue
				if _apart(pixel, ground) > reach * 0.4:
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


## The share of row [param y] from [param left] to [param right] that
## stands off [param ground] by more than [param apart].
func _inked(image: Image, left: int, right: int, y: int, ground: Color, apart: float) -> float:
	var count: int = 0
	for x: int in range(left, right + 1):
		if _apart(image.get_pixel(x, y), ground) > apart:
			count += 1
	return float(count) / float(maxi(1, right - left + 1))


## A button's ground: the colour two of its top left, its left and its right
## on [param middle] agree on (within a few hundredths), else its top left.
func _ground_of(image: Image, left: int, right: int, top: int, middle: int) -> Color:
	var places: Array[Color] = [image.get_pixel(left, top), image.get_pixel(left, middle),
		image.get_pixel(right, middle)]
	for a: int in 3:
		for b: int in range(a + 1, 3):
			if _apart(places[a], places[b]) < 0.04:
				return places[a]
	return places[0]


## How coloured [param c] is: 0 for a grey (words and pictures are), the
## accent's yellow near 0.8.
func _chroma(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))


# -- naming ----------------------------------------------------------------------


func _path(node: Node) -> String:
	var path: String = str(node.get_path())
	return path.right(90)


func _role(control: Control) -> String:
	return str(control.theme_type_variation) if not str(control.theme_type_variation).is_empty() \
		else control.get_class()


func _box_name(box: StyleBox) -> String:
	if box == null:
		return "none"
	if not box.resource_scene_unique_id.is_empty():
		return box.resource_scene_unique_id
	return box.resource_path.get_file() if not box.resource_path.is_empty() else "a %s" % box.get_class()


func _has_static(name: String) -> bool:
	for method: Dictionary in (BwTheme as GDScript).get_script_method_list():
		if str(method.get("name")) == name:
			return true
	return false


func _report() -> void:
	var rows: Array = []
	for key: String in _faults:
		rows.append(_faults[key])
	var file := FileAccess.open(_out.path_join("lookrules.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"counts": _by_check, "faults": rows}, " "))
	file.close()
	print("")
	print("  read %d boxes, %d heights, %d buttons' words, %d gaps, %d colours' pictures, %d own themes" % [
		_read_boxes, _read_buttons, _read_words, _read_gaps, _read_chips, _read_themes])
	print("lookrules: %d off the rules (border %d, height %d, padding %d, gap %d, corner %d, chip %d, theme %d)" % [
		_faults.size(), _by_check["border"], _by_check["height"], _by_check["padding"], _by_check["gap"],
		_by_check["corner"], _by_check["chip"], _by_check["theme"]])
	print("  %s  lookrules: %s" % ["ok  " if _faults.is_empty() else "FAIL", "0 faults" if _faults.is_empty()
		else "%d faults (%s)" % [_faults.size(), _out.path_join("lookrules.json")]])
	if _opened == 0:
		quit(1)
	else:
		quit(0 if _faults.is_empty() else 1)


## A box's edges as BwTheme.smooth reads them, where this tree has it.
func _edges_now(flat: StyleBoxFlat) -> Array:
	if _has_static("_edges"):
		return (BwTheme as GDScript).call("_edges", flat)
	return []
