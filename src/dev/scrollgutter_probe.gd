## Every scroll bar a person sees stands clear of what it scrolls, in the
## same place on every surface (scrollgutter; the owner, 12-25: "the scroll
## bars in modals, like ... the modal that pops up when the app first loads?
## The scroll bar just appears to be in the wrong place and rubs up right
## against the content").
##
##   godot --path . --resolution 1280x800 --script src/dev/scrollgutter_probe.gd -- --both
##   godot --headless --path . --script src/dev/scrollgutter_probe.gd -- --size=1280x800
##   PROBE_SIZE=390x844 tools/probe.sh scrollgutter_probe -- --shots=DIR   (pictures need a window)
##   ... -- --only=welcome_back,settings --layers=full,simple --themes=dark,light
##
## Opens, as Main opens them, Welcome back (the first screen of somebody
## signed in), the first visit's Welcome, and every dialog, panel, popover
## and sheet that scrolls (Settings, Account, Open, Library, Render, Share,
## Parts list, My collection, Minifigure, Make a part, Versions, About,
## Send feedback, History, Find and replace, Motions, Stress, the
## Assistant...), in Full and in Simple; on a phone (a window under
## BwTokens.PHONE_WIDTH) the same as sheets. Each scroller showing is given
## enough to scroll (its content made taller than any window) and measured
## in its own units:
## - the gap between its content's right edge and its bar's track, and
##   between the furthest thing drawn in it (a focus ring's reach counted)
##   and the track: never touching, never less than the design's gutter
##   (BwTokens.SCROLL_GUTTER);
## - the bar's inset from the edge of the face it is drawn on: a scroller
##   that is its face's body has its bar in the face's margin, at the
##   design's inset (BwTokens.SCROLL_INSET), not inside the content's column;
##   and its ends clear of the face's rounded corners;
## - the face it is drawn on inside the window, its margin on the screen;
## - whether its content keeps its width as the bar comes and goes (the
##   bar's room kept, SCROLL_MODE_RESERVE, or its own room in the face's
##   margin): nothing moves sideways when a list grows past its room.
## --both (the suite's, in a window) measures at 1280 x 800, then runs itself
## again in a window of its own laid out for a phone at 390 x 844 (a phone's
## layout is decided as Main starts) and counts its lines. A phone's layout
## needs a window: headless, Main's tabs ask their names of each other without
## end (DocTabs.show_name, a stack overflow a thousand lines at a time, on the
## code before this too), so headless it measures the desk alone.
## Each is a line: ok, or FAIL with the numbers. Horizontal strips that draw
## no bar (SHOW_NEVER) are not scroll bars and are left out.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

## The design's numbers, read from BwTokens where they are (scrollgutter
## added them); the old code had none, and is held to the same.
var GUTTER: float = 8.0
var INSET: float = 4.0

var _failures: int = 0
var _passes: int = 0
var _main: Node
var _shell: Shell
var _shots: String = ""
var _only: PackedStringArray = PackedStringArray()
var _layers: PackedStringArray = PackedStringArray(["full", "simple"])
var _themes: PackedStringArray = PackedStringArray(["dark"])
var _size: Vector2i = Vector2i.ZERO
var _phone: bool = false
## Scrollers measured in this pass, by instance id.
var _seen: Dictionary = {}
## Each measure: {where, opener, gap, ink, inset, jump, ok}.
var _rows: Array = []
var _pass_name: String = ""
## Run itself again at a phone's size once done (--both).
var _both: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if ok:
		_passes += 1
	else:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _run() -> void:
	var constants: Dictionary = (load("res://ui/theme/bw_tokens.gd") as GDScript).get_script_constant_map()
	GUTTER = float(constants.get("SCROLL_GUTTER", GUTTER))
	INSET = float(constants.get("SCROLL_INSET", INSET))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--layers="):
			_layers = arg.trim_prefix("--layers=").split(",")
		elif arg.begins_with("--themes="):
			_themes = arg.trim_prefix("--themes=").split(",")
		elif arg == "--both":
			_both = true

		elif arg.begins_with("--size="):
			var wh: PackedStringArray = arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(wh[0]), int(wh[1]))
	var headless: bool = DisplayServer.get_name() == "headless"
	if _size == Vector2i.ZERO:
		_size = DisplayServer.window_get_size() if not headless else Vector2i(1280, 800)
	if headless:
		root.size = _size
		_shots = ""
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots)
	ShellPrefs.kept_by_a_check = true
	ShellPrefs.put("first_build", "skipped")
	Account.where = "user://probe_session.json"
	_phone = float(_size.x) < 600.0
	var factor: float = 1.0
	var main_script: GDScript = load("res://src/main.gd")
	if _phone:
		# As a phone's browser lays it out (library_phone_probe, sheet_fit_probe).
		Phone._on = 1
		Phone._wide = false
		AppHeader.web_layout = true
		main_script.set("scaled_as_web", true)
		factor = main_script.sized_factor(Room.across(), Room.down(), true, ShellPrefs.interface_size(), true)
		root.content_scale_factor = factor
	print("scrollgutter_probe: a %d x %d window%s, gutter %.0f, inset %.0f, %s" % [_size.x, _size.y,
		" laid out for a phone" if _phone else "", GUTTER, INSET, "headless" if headless else "drawn"])
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null:
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _phone:
		var phone: Variant = _main.get("_phone")
		if phone is Node:
			(phone as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		root.content_scale_factor = factor
		await _frames(20)
	_shell = _main.get("_shell")
	var store: Variant = _main.get("_store")
	if store is ModelStore:
		(store as ModelStore).keeps = false
	for theme_name: String in _themes:
		ThemeChoice.choose(theme_name)
		await _frames(10)
		for layer: String in _layers:
			_main.call("use_controls", StringName(layer))
			await _frames(30)
			_pass_name = "%s %s %s" % ["phone" if _phone else "%dx%d" % [_size.x, _size.y], layer, theme_name]
			print("\n%s" % _pass_name)
			_seen.clear()
			await _walk_openers(layer)
	_main.call("use_controls", &"full")
	_summary()
	if _both and not headless:
		await _phone_run()
	elif _both:
		print("\n  (a phone's layout needs a window: run it drawn for the phone's pass)")
	print("")
	if _failures == 0:
		print("scrollgutter probe: %d of %d checks pass" % [_passes, _passes + _failures])
	else:
		print("scrollgutter probe: %d check(s) FAILED, %d pass" % [_failures, _passes])
	quit(1 if _failures > 0 else 0)


## What is opened, each as a person opens it: [name, Callable]. Commands go
## through the shell as a menu row or a key runs them.
func _openers(layer: String) -> Array:
	var out: Array = [
		["studio", func() -> void: pass],
		["welcome_back", func() -> void:
			var saved: Array[ModelStore.Entry] = []
			_main.call("_welcome_back", saved, false)],
		["first_welcome", func() -> void:
			var welcome: Variant = Later.make(&"FirstWelcome")
			welcome.call("open", _main, {"guide": func() -> void: pass, "blank": func() -> void: pass,
				"open": func() -> void: pass})],
	]
	var commands: PackedStringArray = PackedStringArray(["settings", "keys", "account", "open", "library",
		"render", "render_queue", "share", "parts_list", "collection", "minifig", "part_maker",
		"versions", "about", "feedback", "history", "find_replace", "together", "comments", "challenge",
		"brickify", "mosaic", "printed_versions", "sticker_sheet", "print_part", "compare_sets",
		"notices", "pose", "stress", "simulate", "hidden_colours", "booklet_tools", "timeline",
		"panel_assistant", "palettes"])
	if layer == "simple":
		commands = PackedStringArray(["settings", "open", "library", "share", "about", "feedback"])
		out.append(["simple_more", func() -> void:
			var more: Node = _find(root, func(n: Node) -> bool: return n is SimpleMore)
			if more != null:
				(more as SimpleMore).open(0, 4)])
	for named: String in commands:
		out.append([named, func() -> void:
			if _shell.commands.has(named) and _shell.can(named):
				_shell.run(named)])
	return out


func _walk_openers(layer: String) -> void:
	for opener: Array in _openers(layer):
		var named: String = opener[0]
		if not _only.is_empty() and not named in _only and named != "studio":
			continue
		(opener[1] as Callable).call()
		await _frames(25)
		await _measure_all(named)
		await _put_away()


## Every dialog, sheet and popover put away, and Welcome back.
func _put_away() -> void:
	BwPopover.close_any()
	# Each tool measured alone, as a person has one open: left open, the
	# next tool's column held them all and stood wider than any one.
	if _main.has_method(&"_close_tools"):
		_main.call(&"_close_tools")
	for dialog: BwDialog in BwDialog.open_now():
		if is_instance_valid(dialog) and dialog.is_shown():
			dialog.close(BwDialog.Result.DISMISSED)
	var start: Variant = _main.get("_studio_start")
	if start is Control and (start as Control).visible:
		(start as Control).call("close", "closed")
	var more: Node = _find(root, func(n: Node) -> bool: return n is SimpleMore)
	if more != null and (more as Control).visible:
		(more as SimpleMore).close()
	await _frames(12)


func _find_up(from: Node, test: Callable) -> Node:
	var at: Node = from
	while at != null:
		if test.call(at):
			return at
		at = at.get_parent()
	return null


func _find(from: Node, test: Callable) -> Node:
	var walk: Array[Node] = [from]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		if test.call(node):
			return node
		for child: Node in node.get_children():
			walk.append(child)
	return null


## Every scroller showing now that scrolls down, not yet measured.
func _scrollers() -> Array[ScrollContainer]:
	var out: Array[ScrollContainer] = []
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for child: Node in node.get_children():
			walk.append(child)
		var scroll := node as ScrollContainer
		if scroll == null or not scroll.is_visible_in_tree() or _seen.has(scroll.get_instance_id()):
			continue
		if scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED \
				or scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER:
			continue
		if scroll.size.x < 40.0 or scroll.size.y < 24.0:
			continue
		out.append(scroll)
	return out


## A bar a control draws by hand (the parts browser's grid, PartsDock.Grid):
## not a ScrollContainer, measured the same way against the cells beside it.
func _hand_bars() -> Array[VScrollBar]:
	var out: Array[VScrollBar] = []
	var walk: Array[Node] = [root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		for child: Node in node.get_children():
			walk.append(child)
		var bar := node as VScrollBar
		if bar == null or bar.get_parent() is ScrollContainer or not bar.is_visible_in_tree() \
				or _seen.has(bar.get_instance_id()):
			continue
		out.append(bar)
	return out


func _measure_hand(bar: VScrollBar, opener: String) -> void:
	_seen[bar.get_instance_id()] = true
	var holder := bar.get_parent() as Control
	var track: Rect2 = bar.get_global_rect()
	var most: float = -INF
	var inked: float = -INF
	for child: Node in holder.get_children():
		var cell := child as Control
		if cell == null or cell == bar or not cell.visible:
			continue
		var rect: Rect2 = cell.get_global_rect()
		if rect.end.y < track.position.y or rect.position.y > track.end.y:
			continue
		most = maxf(most, rect.end.x)
		inked = maxf(inked, rect.end.x + _ring_reach(cell))
	if most == -INF:
		return
	var gap: float = track.position.x - most
	var ink: float = track.position.x - inked
	var where: String = "%s: %s (its own bar)" % [opener, _named_node(holder)]
	var face_and_box: Array = _face_of(holder)
	var face: Control = face_and_box[0]
	var inset: float = (face.get_global_rect().end.x - track.end.x) if face != null else NAN
	_rows.append({"pass": _pass_name, "where": where, "gap": gap, "ink": ink, "inset": inset, "padding": NAN,
		"jump": 0.0, "bar": track.size.x, "touching": ink < 0.5, "forced": false, "furthest": "a cell"})
	_check("%s: its cells %s the bar (gap %.1f, a focus ring's reach counted %.1f; the gutter %.0f), the bar %.1f from its face's edge" % [where,
		"touch" if ink < 0.5 else "clear of", gap, ink, GUTTER, inset], gap >= GUTTER - 0.5 and ink >= GUTTER * 0.5 - 0.5)


func _named_node(node: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var at: Node = node
	for _n: int in 5:
		if at == null or at == _main or at is Window:
			break
		parts.insert(0, str(at.name) if not str(at.name).begins_with("@") else at.get_class())
		at = at.get_parent()
	return "/".join(parts)


func _measure_all(opener: String) -> void:
	for bar: VScrollBar in _hand_bars():
		_measure_hand(bar, opener)
	var found: Array[ScrollContainer] = _scrollers()
	if found.is_empty():
		if opener != "studio":
			print("    %s: no scroller showing" % opener)
		return
	for scroll: ScrollContainer in found:
		if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
			continue
		_seen[scroll.get_instance_id()] = true
		await _measure(scroll, opener)


func _content_of(scroll: ScrollContainer) -> Control:
	for child: Node in scroll.get_children():
		var control := child as Control
		if control != null and control.visible:
			return control
	return null


## Where it is, by its names up to the surface it is on.
func _named(scroll: ScrollContainer) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var at: Node = scroll
	for _n: int in 7:
		if at == null or at == _main or at is Window:
			break
		var said: String = str(at.name)
		if said.begins_with("@"):
			said = at.get_class() if at.get_script() == null else str((at.get_script() as Script).get_global_name())
			if said.is_empty():
				said = at.get_class()
		parts.insert(0, said)
		at = at.get_parent()
	return "/".join(parts)


## The face [param control] is drawn on: the nearest surface up from it with
## a ground or an edge of its own, and that style.
func _face_of(control: Control) -> Array:
	var at: Node = control.get_parent()
	while at != null and not (at is Window) and not (at is CanvasLayer):
		var face := at as Control
		if face != null and (face is PanelContainer or face is Panel):
			var box := face.get_theme_stylebox(&"panel") as StyleBoxFlat
			if box != null and (box.bg_color.a > 0.05 or box.border_width_right > 0) and _seen_as_face(face, box):
				return [face, box]
		at = at.get_parent()
	return [null, null]


## A ground the same as the face under it is not a face a person sees (a
## panel's body on its dialog): the bar's place is the face they see.
func _seen_as_face(face: Control, box: StyleBoxFlat) -> bool:
	if box.border_width_right > 0 or box.border_width_left > 0:
		return true
	var up: Node = face.get_parent()
	while up != null and up is Control:
		if up is PanelContainer or up is Panel:
			var under := (up as Control).get_theme_stylebox(&"panel") as StyleBoxFlat
			if under != null and (under.bg_color.a > 0.05 or under.border_width_right > 0):
				return not under.bg_color.is_equal_approx(box.bg_color)
		up = up.get_parent()
	return true


## How far a control's focus ring reaches past its right edge.
func _ring_reach(control: Control) -> float:
	if control.focus_mode == Control.FOCUS_NONE or not control.has_theme_stylebox(&"focus"):
		return 0.0
	var ring := control.get_theme_stylebox(&"focus") as StyleBoxFlat
	if ring == null:
		return 0.0
	return ring.expand_margin_right


## The furthest right anything in [param content] is drawn, within the
## scroller's sight, its focus ring's reach counted; and what it is.
func _furthest(content: Control, sight: Rect2) -> Array:
	var most: float = -INF
	var what: String = ""
	var walk: Array[Control] = [content]
	while not walk.is_empty():
		var at: Control = walk.pop_back()
		for child: Node in at.get_children():
			var control := child as Control
			if control == null or not control.visible or control.top_level:
				continue
			var rect: Rect2 = control.get_global_rect()
			if rect.size.x <= 0.0 or rect.end.y < sight.position.y or rect.position.y > sight.end.y:
				continue
			# Only what draws: a container's own rect is its children's room.
			var draws: bool = not (control is Container) or control is PanelContainer \
				and control.get_theme_stylebox(&"panel") is StyleBoxFlat
			if control is BaseButton or control is LineEdit or control is TextEdit or control is Label \
					or control is TextureRect or control is ColorRect or control is Range or control is Tree \
					or control is ItemList or control is RichTextLabel:
				draws = true
			if draws:
				var right: float = rect.end.x + _ring_reach(control)
				if control is Label:
					right = rect.position.x + minf(rect.size.x, (control as Label).get_minimum_size().x
						if (control as Label).autowrap_mode == TextServer.AUTOWRAP_OFF else rect.size.x)
				if right > most:
					most = right
					what = "%s %s" % [control.get_class(), control.name]
			if not (control is ScrollContainer):
				walk.append(control)
	return [most, what]


func _measure(scroll: ScrollContainer, opener: String) -> void:
	var content: Control = _content_of(scroll)
	if content == null:
		return
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var was: Vector2 = content.custom_minimum_size
	var forced: bool = false
	if not bar.visible:
		# Enough to scroll: taller than any window.
		content.custom_minimum_size.y = 4000.0
		forced = true
		await _frames(6)
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree() or not bar.visible:
		if is_instance_valid(content):
			content.custom_minimum_size = was
		return
	var where: String = "%s: %s" % [opener, _named(scroll)]
	var track: Rect2 = bar.get_global_rect()
	var held: Rect2 = content.get_global_rect()
	var sight: Rect2 = scroll.get_global_rect()
	var gap: float = track.position.x - held.end.x
	var reach: Array = _furthest(content, sight)
	var ink: float = track.position.x - float(reach[0]) if float(reach[0]) > -INF else gap
	var face_and_box: Array = _face_of(scroll)
	var face: Control = face_and_box[0]
	var box: StyleBoxFlat = face_and_box[1]
	var inset: float = NAN
	var padding: float = NAN
	var corner_ok: bool = true
	var abuts: bool = false
	if face != null:
		var at: Rect2 = face.get_global_rect()
		# From the inside of its edge line: the line is the face's.
		inset = at.end.x - float(box.border_width_right) - track.end.x
		padding = box.get_margin(SIDE_RIGHT) - float(box.border_width_right)
		# Its body's scroller: its right edge on the face's padding line or
		# past it, into the margin (where the bar belongs).
		var outer: Control = scroll
		abuts = sight.end.x >= at.end.x - float(box.border_width_right) - padding - 1.5 * scroll.get_global_transform().get_scale().x
		# The pill's round ends, where the grabber travels to (the track's
		# own margins along it), clear of the face's rounded corners: at the
		# bar's outer edge, a corner of radius r takes the face's first
		# r - sqrt(r^2 - (r - d)^2) units, d the bar's room from the edge.
		var along: StyleBox = bar.get_theme_stylebox(&"scroll")
		var top_end: float = track.position.y + (along.get_margin(SIDE_TOP) if along != null else 0.0)
		var foot_end: float = track.end.y - (along.get_margin(SIDE_BOTTOM) if along != null else 0.0)
		var d: float = at.end.x - track.end.x
		for corner: Array in [[float(box.corner_radius_top_right), top_end - at.position.y],
				[float(box.corner_radius_bottom_right), at.end.y - foot_end]]:
			var r: float = corner[0]
			if r > 0.0 and d < r:
				var taken: float = r - sqrt(maxf(r * r - (r - d) * (r - d), 0.0))
				if float(corner[1]) < taken + 1.0:
					corner_ok = false
		outer = outer
	var reserved: bool = scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_RESERVE \
		or scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	var jump: float = 0.0 if reserved else track.size.x + float(scroll.get_theme_constant(&"scrollbar_h_separation"))
	var touching: bool = gap < 0.5 or ink < 0.5
	var gap_ok: bool = gap >= GUTTER - 0.5 and ink >= GUTTER * 0.5 - 0.5
	var inset_ok: bool = not abuts or is_nan(inset) or inset <= INSET + 1.5
	var row: Dictionary = {"pass": _pass_name, "where": where, "gap": gap, "ink": ink, "inset": inset,
		"padding": padding, "jump": jump, "bar": track.size.x, "touching": touching, "forced": forced,
		"furthest": reach[1]}
	_rows.append(row)
	_check("%s: content %s the bar (gap %.1f, nearest drawn %.1f: %s; the gutter %.0f)" % [where,
		"touches" if touching else "clear of", gap, ink, reach[1], GUTTER], gap_ok and not touching)
	if face != null:
		_check("%s: the bar %.1f from its face's edge (padding %.0f, %s; the inset %.0f)%s" % [where,
			inset, padding, "the face's body" if abuts else "a list inside it", INSET,
			"" if corner_ok else ", its end against a rounded corner"], inset_ok and corner_ok)
		if not inset_ok:
			_say_chain(scroll, face)
		# The face it is drawn on inside the window: a face wider than the
		# screen puts its margin, and the bar in it, off the screen (Send
		# feedback laid out in the window's units ran a phone's sheet past
		# both edges, its bar on the padding line of a face 492 wide).
		# Drawn only: headless, the window's size is not the layout's. Asked of
		# the floating surfaces (a dialog, a sheet, Welcome back's card), whose
		# margin the bar lives in; a frame's column is as wide as its own rows
		# make it (the right column's three tabs, 9 past 1280 before this too:
		# not a bar's).
		var seen: Rect2 = face.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, face.size)
		var window: Rect2 = face.get_viewport().get_visible_rect()
		var floating: bool = face.name == &"StudioStartCard" \
			or _find_up(face, func(n: Node) -> bool: return n is BwDialog) != null
		if DisplayServer.get_name() != "headless" and floating:
				_check("%s: its face inside the window (%.0f to %.0f of %.0f across)" % [where, seen.position.x, seen.end.x,
				window.size.x], seen.position.x >= window.position.x - 1.0 and seen.end.x <= window.end.x + 1.0)
	_check("%s: content %s as the bar comes and goes%s" % [where, "keeps its width" if jump == 0.0
		else "moves", "" if jump == 0.0 else " (%.0f units)" % jump], jump == 0.0)
	if not _shots.is_empty():
		await _shoot(where, face if face != null else scroll)
	if is_instance_valid(content):
		content.custom_minimum_size = was
		if forced:
			await _frames(2)


## Why a body's bar stayed out of the margin: each holder from the scroller
## up to its face, its right edge, the inside of that edge and its least width.
func _say_chain(scroll: ScrollContainer, face: Control) -> void:
	var at: Control = scroll
	while at != null:
		var holder := at.get_parent() as Control
		var margin: float = 0.0
		if at is MarginContainer:
			margin = float(at.get_theme_constant(&"margin_right"))
		elif at is PanelContainer and at.get_theme_stylebox(&"panel") != null:
			margin = at.get_theme_stylebox(&"panel").get_margin(SIDE_RIGHT)
		print("      %s %s: right %.1f, inside %.1f, wide %.1f, least %.1f (own %.1f)" % [at.get_class(), at.name,
			at.get_global_rect().end.x, at.get_global_rect().end.x - margin, at.size.x,
			at.get_combined_minimum_size().x, at.custom_minimum_size.x])
		if at == face or holder == null:
			break
		at = holder


func _shoot(where: String, around: Control) -> void:
	await _frames(3)
	var image: Image = root.get_texture().get_image()
	var screen: Rect2 = around.get_screen_transform() * Rect2(Vector2.ZERO, around.size)
	var crop := Rect2i(screen.grow(16.0)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var file: String = ("%s__%s" % [_pass_name, where]).to_lower().replace(" ", "_").replace(":", "") \
		.replace("/", "-").replace("(", "").replace(")", "")
	file = file.left(120)
	if crop.size.x > 8 and crop.size.y > 8:
		image.get_region(crop).save_png(_shots.path_join(file + ".png"))


## The same laid out for a phone, in a run of its own (a phone's layout is
## Main's from its start): its lines come to this run's output as it prints
## them, and are counted here from its log.
func _phone_run() -> void:
	var log_path: String = OS.get_user_data_dir().path_join("scrollgutter_phone.log")
	DirAccess.remove_absolute(log_path)
	var args := PackedStringArray(["--log-file", log_path, "--path", ProjectSettings.globalize_path("res://"),
		"--resolution", "390x844", "--script", "res://src/dev/scrollgutter_probe.gd", "--",
		"--layers=" + ",".join(_layers), "--themes=" + ",".join(_themes)])
	if not _only.is_empty():
		args.append("--only=" + ",".join(_only))
	print("\nlaid out for a phone, in a run of its own")
	var pid: int = OS.create_process(OS.get_executable_path(), args)
	var waited: float = 0.0
	var runaway: bool = false
	while pid > 0 and OS.is_process_running(pid) and waited < 900.0:
		await create_timer(2.0).timeout
		waited += 2.0
		# A run that prints without end (a stack overflow says itself a
		# thousand lines at a time) is ended before it fills the disk: one
		# wrote 5 GB in ten minutes.
		var file := FileAccess.open(log_path, FileAccess.READ)
		if file != null and file.get_length() > 64 * 1024 * 1024:
			runaway = true
			OS.kill(pid)
			break
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	var code: int = OS.get_process_exit_code(pid) if pid > 0 else -1
	var said: String = "" if runaway else FileAccess.get_file_as_string(log_path)
	if runaway:
		var head := FileAccess.open(log_path, FileAccess.READ)
		said = head.get_buffer(200000).get_string_from_utf8() if head != null else ""
		print(said.left(4000))
	var passed: int = 0
	var failed: int = 0
	for line: String in said.split("\n"):
		if line.begins_with("  ok  "):
			passed += 1
		elif line.begins_with("  FAIL"):
			failed += 1
	_check("the phone's run ended by itself (exit %d, %.0f s%s), %d checks, %d failed" % [code, waited,
		", ended: its log ran past 64 MB" if runaway else "", passed + failed, failed],
		passed + failed > 0 and not runaway and not said.contains("SCRIPT ERROR") and waited < 900.0)
	if runaway:
		DirAccess.remove_absolute(log_path)
	_passes += passed
	_failures += failed


func _summary() -> void:
	print("\n  measured: %d scrollers" % _rows.size())
	var worst: Array = _rows.duplicate()
	worst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ink"]) < float(b["ink"]))
	for row: Dictionary in worst.slice(0, 12):
		print("    %-28s ink %5.1f gap %5.1f inset %5.1f pad %4.0f jump %3.0f  %s" % [row["pass"], row["ink"],
			row["gap"], row["inset"], row["padding"], row["jump"], row["where"]])
