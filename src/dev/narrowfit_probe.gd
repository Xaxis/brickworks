## The studio in every narrow desktop window (narrowfit, 12-07): from 760 to
## 1100 points across, 600, 700 and 800 down, at 1x and 2x, laid out as a
## browser lays it out (Main.scaled_as_web, Room.device_ratio), with a mouse:
## every control of the app bar, the tool bar and the status line whole and
## inside the window, no control over another, the bars at the layout's 44,
## 56 and 28 points; and the frame's fold state at each size (StudioFolds),
## so the fold points can be read off the lines.
##
## startfix found a 933 x 600 browser window at 2x laid out 747 units
## across, the app bar and the tool bar off its right edge; fit_check asked
## no desktop window under 1100.
##
## Then the longer words (foldsfix, 12-08): German, French and Spanish in
## Full, and Simple in all four, each width at 1x and 600 down and the floor,
## as their lines say ("de 933x600@1.0x", "Simple fr 800x600@1.0x"). Their
## words are what moves the folds (the bar takes its next fold in the table's
## order while wider than the window), and the height and the ratio do not.
##
##   godot --path . --resolution 2200x1600 --script src/dev/narrowfit_probe.gd -- --pictures=DIR
##   PROBE_SIZE=2200x1600 tools/probe.sh narrowfit_probe --pictures=DIR
##   ... -- --ratios=2 --widths=933 --heights=600     one size, English and Full
##   ... -- --langs=de,fr --simple                    those languages alone, in Simple
##   ... -- --desktop     laid out as the desktop app (no browser's scale)
##
## The window (and Xvfb's screen) must hold the largest size at the largest
## ratio: 2200 x 1600 for 1100 x 800 at 2x. One window, resized: the app
## starts once (Main's statics) and follows each size as a browser window
## dragged narrower does. --pictures=DIR (not --out, the app's export) takes
## a picture of each size, at its size in points, and writes narrowfit.json
## beside them (each size's misfits and their rectangles) for the sheet
## (bench/results/narrowfit-2026-12-07/sheet.py). One line per size; it exits
## 1 on any FAIL.
extends SceneTree

const WIDTHS: Array[int] = [760, 800, 840, 880, 920, 933, 960, 1000, 1024, 1040, 1080, 1100]
const HEIGHTS: Array[int] = [600, 700, 800]
## The narrowest desktop window the frame keeps whole (the brief's floor).
const FLOOR := Vector2i(760, 560)
## The layout's bars, in points (docs/STUDIO_LAYOUT.md, fit_check's ZONES).
const BARS := {"app bar": 44.0, "tool bar": 56.0, "status": 28.0}

var _failures: int = 0
var _main: Node
var _out: String = ""
var _ratios: Array[float] = [1.0, 2.0]
var _widths: Array[int] = WIDTHS.duplicate()
var _heights: Array[int] = HEIGHTS.duplicate()
var _floor: bool = true
var _web: bool = true
var _simple: bool = false
## The languages asked by --langs, English where none are.
var _langs: Array[String] = []
## Sizes, ratios, languages or Simple asked: those alone (_passes).
var _asked: bool = false
var _results: Array = []
## What the run lays out now, for its lines and pictures: "", "de ", "Simple fr ".
var _pass: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_asked = _asked or arg.get_slice("=", 0) in ["--ratios", "--widths", "--heights", "--simple", "--langs"]
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--ratios="):
			_ratios.clear()
			for each: String in arg.trim_prefix("--ratios=").split(",", false):
				_ratios.append(each.to_float())
		elif arg.begins_with("--widths="):
			_widths.clear()
			for each: String in arg.trim_prefix("--widths=").split(",", false):
				_widths.append(each.to_int())
			_floor = false
		elif arg.begins_with("--heights="):
			_heights.clear()
			for each: String in arg.trim_prefix("--heights=").split(",", false):
				_heights.append(each.to_int())
			_floor = false
		elif arg == "--desktop":
			_web = false
		elif arg == "--simple":
			_simple = true
		elif arg.begins_with("--langs="):
			for each: String in arg.trim_prefix("--langs=").split(",", false):
				_langs.append(each)
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("narrowfit_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var screen: Vector2i = DisplayServer.window_get_size()
	var most: float = _ratios.max()
	if screen.x < roundi(float(_widths.max()) * most) or screen.y < roundi(float(_heights.max()) * most):
		print("narrowfit_probe: a %dx%d window cannot hold %dx%d at %sx; start it larger" % [screen.x, screen.y,
			_widths.max(), _heights.max(), str(most)])
		quit(2)
		return
	Room.device_ratio = _ratios[0]
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", _web)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 3600:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	print("narrowfit_probe: laid out as %s" % ("a browser" if _web else "the desktop app"))
	for run: Dictionary in _passes():
		var lang: String = run["lang"]
		var simple: bool = run["simple"]
		Language.apply(lang)
		_main.call("use_controls", &"simple" if simple else &"full")
		_pass = ("Simple " if simple else "") + ("" if lang == "en" else lang + " ")
		await _settle()
		print("narrowfit_probe: %s, %s" % ["Simple" if simple else "Full", lang])
		var sizes: Array[Vector2i] = run["sizes"]
		for ratio: float in run["ratios"]:
			Room.device_ratio = ratio
			# Widest first, as a window dragged narrower goes.
			for n: int in range(sizes.size() - 1, -1, -1):
				await _measure(sizes[n], ratio)
	Language.apply("en")
	_finish()


## What the run lays out, in turn: {lang, simple, sizes, ratios}. Asked
## (--langs, --simple, --widths, --heights, --ratios), those; else English in
## Full at every size and ratio, then German, French and Spanish in Full and
## all four in Simple at each width 600 down and the floor, at 1x: what the
## longer words fold is across, so one height and one ratio say it.
func _passes() -> Array[Dictionary]:
	var sizes: Array[Vector2i] = []
	for w: int in _widths:
		for h: int in _heights:
			sizes.append(Vector2i(w, h))
	if _floor:
		sizes.append(FLOOR)
	var out: Array[Dictionary] = []
	if _asked:
		for lang: String in (_langs if not _langs.is_empty() else ["en"] as Array[String]):
			out.append({"lang": lang, "simple": _simple, "sizes": sizes, "ratios": _ratios})
		return out
	out.append({"lang": "en", "simple": false, "sizes": sizes, "ratios": _ratios})
	var words: Array[Vector2i] = []
	for w: int in _widths:
		words.append(Vector2i(w, HEIGHTS[0]))
	words.append(FLOOR)
	for lang: String in ["de", "fr", "es"]:
		out.append({"lang": lang, "simple": false, "sizes": words, "ratios": [1.0]})
	for lang: String in ["en", "de", "fr", "es"]:
		out.append({"lang": lang, "simple": true, "sizes": words, "ratios": [1.0]})
	return out


## narrowfit.json beside the pictures, after every size: a run stopped part
## way keeps what it measured.
func _write() -> void:
	if _out.is_empty():
		return
	var file := FileAccess.open(ProjectSettings.globalize_path(_out.path_join("narrowfit.json")), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_results, " "))
		file.close()


## One size: the window to it, the frame settled, then what leaves the
## window, what overlaps and the bars' heights.
func _measure(points: Vector2i, ratio: float) -> void:
	var pixels := Vector2i(roundi(points.x * ratio), roundi(points.y * ratio))
	# The root window's own size, which sizes the OS window and lays the
	# viewport out again: DisplayServer.window_set_size alone resized the
	# window and left the viewport at the window it started in.
	root.size = pixels
	await _frames(3)
	if root.size != pixels:
		root.size = pixels
		await _frames(3)
	root.size_changed.emit()
	# The deferred fits, then a side's slide to its rail (SideDock) ending.
	await _frames(8)
	await create_timer(0.45).timeout
	await _frames(6)
	var label: String = "%s%dx%d@%sx" % [_pass, points.x, points.y, str(ratio)]
	var got: Vector2i = DisplayServer.window_get_size()
	if got != pixels or root.size != pixels:
		_check(false, "%s: the window would not size (%dx%d)" % [label, got.x, got.y])
		return
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var per_point: float = window.size.x / float(points.x)
	print("    %s: window %s, root %s, drawn %s, scale %.3f, units %s" % [label, got, root.size,
		root.get_texture().get_size(), root.content_scale_factor, window.size])
	var shell: Shell = _main.get("_shell")
	var frame: Node = _main.get("_frame")
	var bar: Control = _main.get("_bar")
	var tool_bar: Control = frame.get("tool_bar") if frame != null else null
	var status: Control = shell.status
	var view: Control = _main.get("_over_model")
	var cube: Control = _main.get("_gizmo")
	var controls: Array[Control] = []
	_collect(_main.get_node("HUD"), controls)
	var leaves: Array = []
	var cut: Array = []
	var overlaps: Array = []
	var over_model: Array = []
	var rects: Array[Rect2] = []
	for control: Control in controls:
		rects.append(_seen_rect(control))
	var view_rect: Rect2 = view.get_global_rect() if view != null else Rect2()
	for i: int in controls.size():
		var a: Control = controls[i]
		var whole: Rect2 = a.get_global_rect()
		var ra: Rect2 = rects[i]
		var in_bar: bool = _under(a, bar) or _under(a, tool_bar) or _under(a, status)
		# As far as it shows: a list's rows scrolled past its foot are the
		# list's, inside the window; a bar's control cut by its row is not.
		if ra.size.x >= 1.0 and ra.size.y >= 1.0 and not window.grow(1.0).encloses(ra):
			leaves.append({"name": _path(a), "rect": _list(whole)})
		elif in_bar and whole.size.x >= 1.0 and (ra.size.x < whole.size.x - 1.0 or ra.size.y < whole.size.y - 1.0):
			cut.append({"name": _path(a), "rect": _list(whole), "seen": _list(ra)})
		if ra.size.x < 1.0 or ra.size.y < 1.0:
			continue
		if view != null and ra.grow(-1.0).intersects(view_rect) and not _under(a, cube) and not _under(a, view) \
				and not _scene_mark(a):
			over_model.append({"name": _path(a), "rect": _list(ra)})
		for j: int in range(i + 1, controls.size()):
			var b: Control = controls[j]
			var rb: Rect2 = rects[j]
			if rb.size.x < 1.0 or rb.size.y < 1.0 or _under(a, b) or _under(b, a):
				continue
			var both: Rect2 = ra.intersection(rb)
			if both.size.x > 1.0 and both.size.y > 1.0:
				overlaps.append({"a": _path(a), "ra": _list(ra), "b": _path(b), "rb": _list(rb)})
	var heights: Dictionary = {}
	var wrong: Array[String] = []
	for zone: String in BARS:
		var piece: Control = bar if zone == "app bar" else (tool_bar if zone == "tool bar" else status)
		var tall: float = piece.size.y / per_point if piece != null and piece.is_visible_in_tree() else 0.0
		heights[zone] = snappedf(tall, 0.1)
		if absf(tall - float(BARS[zone])) > 1.0:
			wrong.append("%s %.1f, not %d" % [zone, tall, int(BARS[zone])])
	# The bars' own rectangles: wider than the window is the whole row off it.
	for piece: Control in [bar, tool_bar, status]:
		if piece != null and piece.is_visible_in_tree() and piece.get_global_rect().end.x > window.size.x + 1.0:
			leaves.push_front({"name": _path(piece), "rect": _list(piece.get_global_rect())})
	var state: Dictionary = _fold_state(bar, tool_bar)
	state["model_share"] = snappedf(view_rect.size.x / window.size.x, 0.01) if view != null else 0.0
	# What each bar needs on one line, and what the frame's table holds.
	if bar.has_method("row_needs"):
		state["app_needs"] = roundi(float(bar.call("row_needs")))
	if tool_bar != null:
		state["tools_need"] = roundi(tool_bar.get_combined_minimum_size().x)
	var folds: Script = load("res://src/ui/studio/folds.gd") if ResourceLoader.exists("res://src/ui/studio/folds.gd") \
		else null
	if folds != null:
		state["folds"] = ",".join(folds.call("holding"))
	var picture: String = await _shot(label, points)
	var ok: bool = leaves.is_empty() and cut.is_empty() and overlaps.is_empty() and over_model.is_empty() \
		and wrong.is_empty()
	_results.append({"size": label, "lang": TranslationServer.get_locale(), "simple": _pass.begins_with("Simple"),
		"w": points.x, "h": points.y, "ratio": ratio, "units": snappedf(window.size.x, 0.1),
		"per_point": snappedf(per_point, 0.001), "heights": heights, "leaves": leaves, "cut": cut,
		"overlaps": overlaps, "over_model": over_model, "bars_wrong": wrong, "state": state, "picture": picture})
	_write()
	var said: PackedStringArray = []
	if not leaves.is_empty():
		said.append("%d leave the window (%s)" % [leaves.size(), ", ".join(_names(leaves, "name"))])
	if not cut.is_empty():
		said.append("%d cut (%s)" % [cut.size(), ", ".join(_names(cut, "name"))])
	if not overlaps.is_empty():
		said.append("%d overlap (%s)" % [overlaps.size(), ", ".join(_pairs(overlaps))])
	if not over_model.is_empty():
		said.append("%d over the model (%s)" % [over_model.size(), ", ".join(_names(over_model, "name"))])
	if not wrong.is_empty():
		said.append("bars " + ", ".join(wrong))
	_check(ok, "%s: %.0f units (%.2f a point): %s | %s" % [label, window.size.x, per_point,
		"every control whole and inside, none over another, the bars 44/56/28" if ok else "; ".join(said),
		_state_words(state)])


## What has folded at this size, read off the controls themselves.
func _fold_state(bar: Control, tool_bar: Control) -> Dictionary:
	var out: Dictionary = {}
	var model_bar := bar as ModelBar
	if model_bar != null:
		out["menus_shown"] = model_bar.menus_shown
		out["menu_folded"] = model_bar.more != null and model_bar.more.visible
		out["switch"] = model_bar.controls != null and model_bar.controls.is_visible_in_tree()
		out["finder"] = "" if model_bar.finder == null or not model_bar.finder.is_visible_in_tree() \
			else ("icon" if model_bar.finder.text.is_empty() else model_bar.finder.text)
		out["share"] = "" if model_bar.share_button == null or not model_bar.share_button.is_visible_in_tree() \
			else ("icon" if model_bar.share_button.text.is_empty() else "words")
		out["history"] = model_bar.history_button != null and model_bar.history_button.is_visible_in_tree()
	if tool_bar != null:
		out["tool_words"] = int(tool_bar.get("_worded")) == 1
	out["columns"] = str(_main.get("_columns"))
	var frame: Node = _main.get("_frame")
	if frame != null:
		out["left"] = (frame.get("left") as Control).is_visible_in_tree()
		var inspector: Control = frame.get("inspector")
		out["inspector"] = inspector != null and inspector.is_visible_in_tree()
	for rail: String in ["_left_rail", "_right_rail"]:
		var control: Control = _main.get(rail)
		out[rail.trim_prefix("_")] = control != null and control.is_visible_in_tree()
	return out


func _state_words(state: Dictionary) -> String:
	var words: PackedStringArray = []
	words.append("menus %s" % ("Menu" if int(state.get("menus_shown", 0)) == 0 else str(state.get("menus_shown"))))
	words.append("switch %s" % ("on bar" if state.get("switch", false) else "folded"))
	words.append("finder %s" % str(state.get("finder", "")))
	words.append("share %s" % str(state.get("share", "")))
	words.append("tool words %s" % ("on" if state.get("tool_words", false) else "off"))
	words.append("columns %s, left %s, inspector %s, rails %s/%s" % [state.get("columns"), state.get("left"),
		state.get("inspector"), state.get("left_rail"), state.get("right_rail")])
	words.append("model %d%%" % roundi(float(state.get("model_share", 0.0)) * 100.0))
	if state.has("app_needs"):
		words.append("needs app %d tools %d" % [int(state["app_needs"]), int(state.get("tools_need", 0))])
	if state.has("folds"):
		words.append("folds [%s]" % str(state["folds"]))
	return ", ".join(words)


## What a person sees and presses: buttons, fields, words, pictures, in sight.
func _collect(node: Node, into: Array[Control]) -> void:
	var control := node as Control
	if control != null and not control.is_visible_in_tree():
		return
	if node is Window:
		return
	if control != null and (control is BaseButton or control is LineEdit or control is Label
			or control is TextureRect or control is Tree or control is RichTextLabel):
		if control.mouse_filter != Control.MOUSE_FILTER_IGNORE or control is Label or control is TextureRect:
			if not (control is Label and (control as Label).text.strip_edges().is_empty()) \
					and control.modulate.a > 0.05 and control.self_modulate.a > 0.05:
				into.append(control)
				if control is BaseButton or control is LineEdit or control is Tree:
					return
	for child: Node in node.get_children():
		_collect(child, into)


## [param control]'s rectangle as far as the boxes that clip it let it show.
func _seen_rect(control: Control) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	var up: Node = control.get_parent()
	while up != null:
		if up is Control and ((up as Control).clip_contents or up is ScrollContainer):
			rect = rect.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return rect


func _under(node: Node, above: Node) -> bool:
	return above != null and (node == above or above.is_ancestor_of(node))


## The model's own marks drawn in its room: of the scene, not controls.
func _scene_mark(control: Control) -> bool:
	var up: Node = control
	while up != null:
		if up.name in [&"Marquee", &"PinsView", &"PartPins", &"Measure", &"PivotMark"]:
			return true
		up = up.get_parent()
	return false


func _path(control: Control) -> String:
	var parent: Node = control.get_parent()
	return "%s/%s" % [parent.name if parent != null else "", control.name]


func _list(rect: Rect2) -> Array:
	return [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x), roundi(rect.size.y)]


func _names(items: Array, key: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for item: Dictionary in items.slice(0, 6):
		out.append(str(item[key]))
	if items.size() > 6:
		out.append("+%d" % (items.size() - 6))
	return out


func _pairs(items: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	for item: Dictionary in items.slice(0, 4):
		out.append("%s / %s" % [item["a"], item["b"]])
	if items.size() > 4:
		out.append("+%d" % (items.size() - 4))
	return out


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## The window as it is now, at its size in points: the path, or "".
func _shot(label: String, wanted: Vector2i) -> String:
	if _out.is_empty():
		return ""
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return ""
	if image.get_size() != wanted:
		image.resize(wanted.x, wanted.y, Image.INTERPOLATE_LANCZOS)
	var path: String = ProjectSettings.globalize_path(_out.path_join(label.replace(" ", "_") + ".png"))
	return path if image.save_png(path) == OK else ""


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("narrowfit probe: the studio fits every narrow desktop window")
	else:
		print("narrowfit probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
