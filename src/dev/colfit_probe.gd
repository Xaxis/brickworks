## The right column inside the window at every width the app lays out
## (uifit1229). With Build together docked and a tool open, the right column
## has three tabs (Inspector, Together, the tool's name and its ×), and their
## words made it 309 wide at 1280: 9 past the window's right edge
## (scrollgutter, 12-26). Here the tabs give way as the app's bars do, each to
## its picture alone, its name in its tooltip and its accessible name.
##
##   godot --path . --resolution 1400x900 --script src/dev/colfit_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1400x900 tools/probe.sh colfit_probe --pictures=DIR
##   ... -- --tablet      a tablet's layout (1180 x 820, then 820 x 1180)
##   ... -- --phone       a phone's (390 x 844), in a window that size
##
## At a desk: one window, resized as a browser window dragged narrower is, to
## 1366 x 768, 1280 x 800, 1280 x 720 and 1024 x 768, in English and German
## (its words are longer) and the dark and light themes; under 1350, where the
## side columns take turns, the right one brought out from its rail as a
## person brings it (Ctrl+]). Each line:
##   - the right column's right edge inside the window's;
##   - every tab of it whole inside the column;
##   - every tab named: its words, or its picture with its name in its
##     tooltip and its accessible name;
##   - the open tab says its words (the tool's, as the tool opened; then,
##     under 1350, in German with the Inspector's tab pressed open: it keeps
##     its word and the next in the fold order gives way instead).
## On a tablet and a phone there is no right column: Build together and the
## tool open where that layout opens them, and nothing visible of the app's
## goes past the window's right edge (the rightmost named if it does).
## --pictures=DIR: at 1280 x 800 the whole window and the column, each
## language and theme. One line per check; exits 1 on any FAIL.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const DESK: Array[Vector2i] = [Vector2i(1366, 768), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1024, 768)]
## The tools tried in turn: the first the model lets open.
const TOOLS: Array[String] = ["simulate", "stress", "pose", "hidden_colours"]

var _failures: int = 0
var _passes: int = 0
var _main: Node
var _shell: Shell
var _out: String = ""
var _layout: String = "desk"


func _initialize() -> void:
	_run()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_layout = "tablet"
		elif arg == "--phone":
			_layout = "phone"
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("colfit_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	ShellPrefs.put("first_build", "skipped")
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var factor: float = 1.0
	var main_script: GDScript = load("res://src/main.gd")
	if _layout != "desk":
		# As a tablet's or a phone's browser lays it out (scrollgutter_probe,
		# tablet_fit_probe): Phone.on is the web's alone.
		Phone._on = 1
		Phone._wide = _layout == "tablet"
		AppHeader.web_layout = true
		main_script.set("scaled_as_web", true)
		factor = main_script.sized_factor(Room.across(), Room.down(), true, ShellPrefs.interface_size(), true)
		root.content_scale_factor = factor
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
	if _layout != "desk":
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
		await _frames(30)
	# Build together docked, then a tool, as a person opens them.
	_shell.run("together")
	await _frames(40)
	var tool: String = ""
	for named: String in TOOLS:
		if _shell.commands.has(named) and _shell.can(named):
			_shell.run(named)
			tool = named
			break
	await _frames(40)
	print("colfit_probe: %s, Build together and %s open" % [_layout, tool if not tool.is_empty() else "no tool"])
	_check(not tool.is_empty(), "a tool opened (%s)" % tool)
	if _layout == "desk":
		for size: Vector2i in DESK:
			await _size_to(size)
			# Under 1350 the side columns take turns, the right one on its
			# rail: brought out as a person brings it (Ctrl+], its rail's
			# unfold), the left then on its rail.
			await _settle()
			if not bool(_main.call("side_open", "right")):
				_shell.run("panel_right")
				await _settle()
			for lang: String in ["en", "de"]:
				Language.apply(lang)
				for theme_name: String in ["dark", "light"]:
					ThemeChoice.choose(theme_name)
					await _settle()
					await _measure_column("%dx%d %s %s" % [size.x, size.y, lang, theme_name],
						size == Vector2i(1280, 800))
			# German, the Inspector's tab open, as its press opens it: it keeps
			# its word, the next tab in the fold order gives way instead. In a
			# session going on, as a person looking at a part mid-session: with
			# none live the press is Build together's put-away and its tab goes
			# (Main._put_together_away), which left every size after it two
			# tabs. Its process held, as docs_probe holds it: nothing to reach.
			if size != Vector2i(1366, 768):
				Language.apply("de")
				ThemeChoice.choose("dark")
				var together: Node = _main.get("_together")
				var processing: bool = together.is_processing()
				together.set_process(false)
				together.set("live", true)
				var inspector: Control = (_main.get("_frame") as Node).get("inspector")
				(inspector.get("tabs")["Inspector"] as Button).pressed.emit()
				await _settle()
				await _measure_column("%dx%d de dark, the Inspector open" % [size.x, size.y],
					size == Vector2i(1280, 800) or size == Vector2i(1024, 768))
				(inspector.get("tabs")["Tool"] as Button).pressed.emit()
				await _settle()
				together.set("live", false)
				together.set_process(processing)
		Language.apply("en")
		ThemeChoice.choose("dark")
	else:
		var sizes: Array[Vector2i] = [DisplayServer.window_get_size()]
		if _layout == "tablet":
			sizes = [Vector2i(1180, 820), Vector2i(820, 1180)]
		for size: Vector2i in sizes:
			if _layout == "tablet":
				await _size_to(size)
			for lang: String in ["en", "de"]:
				Language.apply(lang)
				await _settle()
				await _measure_window("%s %dx%d %s" % [_layout, size.x, size.y, lang])
		Language.apply("en")
	print("")
	if _failures == 0:
		print("colfit probe: %d of %d checks pass" % [_passes, _passes + _failures])
	else:
		print("colfit probe: %d check(s) FAILED, %d pass" % [_failures, _passes])
	quit(1 if _failures > 0 else 0)


## The window to [param size], laid out again (narrowfit_probe's way: the
## root's own size sizes the OS window and the viewport with it).
func _size_to(size: Vector2i) -> void:
	root.size = size
	await _frames(3)
	if root.size != size:
		root.size = size
		await _frames(3)
	root.size_changed.emit()
	await _settle()


## The deferred fits, then a side's slide (SideDock) ending.
func _settle() -> void:
	await _frames(8)
	await create_timer(0.45).timeout
	await _frames(6)


func _measure_column(label: String, shoot: bool) -> void:
	var frame: Node = _main.get("_frame")
	var inspector: Control = frame.get("inspector") if frame != null else null
	var window: Rect2 = root.get_visible_rect()
	if inspector == null or not inspector.is_visible_in_tree():
		_check(false, "%s: the right column is out with the tool's tab" % label)
		return
	var column: Rect2 = inspector.get_global_rect()
	var tabs: Dictionary = inspector.get("tabs")
	var forms: PackedStringArray = []
	var cut: PackedStringArray = []
	var nameless: PackedStringArray = []
	for page: String in tabs:
		var tab: Button = tabs[page]
		if not tab.is_visible_in_tree():
			continue
		var at: Rect2 = tab.get_global_rect()
		var words: String = tab.text
		var named: bool = not words.is_empty() \
			or (not tab.tooltip_text.is_empty() and not str(tab.accessibility_name).is_empty())
		forms.append("%s %s" % [page, ("\"%s\"" % tab.atr(words)) if not words.is_empty()
			else "its picture (\"%s\")" % str(tab.accessibility_name)])
		if at.position.x < column.position.x - 0.5 or at.end.x > column.end.x + 0.5:
			cut.append("%s %.0f to %.0f" % [page, at.position.x, at.end.x])
		if not named:
			nameless.append(page)
	_check(column.end.x <= window.end.x + 0.5, "%s: the right column %.0f to %.0f of %.0f (%.0f wide); tabs %s" % [
		label, column.position.x, column.end.x, window.size.x, column.size.x, ", ".join(forms)])
	_check(cut.is_empty(), "%s: every tab whole inside the column%s" % [label,
		"" if cut.is_empty() else " (cut: %s)" % ", ".join(cut)])
	_check(nameless.is_empty() and forms.size() >= 3, "%s: %d tabs, each named by its words or its tooltip and "
		% [label, forms.size()] + "accessible name%s" % ("" if nameless.is_empty() else " (none: %s)" % ", ".join(nameless)))
	# The open tab keeps its words (the lead's look): another gives way.
	var open: String = str(inspector.call("chosen"))
	var open_tab: Button = tabs.get(open)
	_check(open_tab != null and not open_tab.text.is_empty(), "%s: the open tab, %s, says its words" % [label, open])
	if shoot and not _out.is_empty():
		await _frames(3)
		var image: Image = root.get_texture().get_image()
		var stem: String = label.replace(", ", "_").replace(" ", "_")
		image.save_png(ProjectSettings.globalize_path(_out.path_join(stem + "_window.png")))
		var scale: Vector2 = Vector2(image.get_size()) / window.size
		var crop := Rect2i(Rect2(column.position * scale, column.size * scale).grow(16.0)) \
			.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		# The column's head and its first rows, at full size.
		crop.size.y = mini(crop.size.y, roundi(260.0 * scale.y))
		image.get_region(crop).save_png(ProjectSettings.globalize_path(_out.path_join(stem + "_column.png")))


## A tablet's or a phone's layout: nothing visible past the window's right edge.
func _measure_window(label: String) -> void:
	var window: Rect2 = root.get_visible_rect()
	var worst: float = -INF
	var who: String = ""
	var walk: Array[Node] = [_main.get_node("HUD")]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		var control := node as Control
		if control != null and not control.is_visible_in_tree():
			continue
		for child: Node in node.get_children():
			walk.append(child)
		if control == null or control.size.x < 1.0 or control.size.y < 1.0:
			continue
		var seen: Rect2 = _seen(control)
		if seen.size.x < 1.0 or seen.size.y < 1.0:
			continue
		if seen.end.x > worst:
			worst = seen.end.x
			who = str(_main.get_path_to(control))
	_check(worst <= window.end.x + 0.5, "%s: nothing past the window's right edge (the rightmost %.0f of %.0f: %s)" % [
		label, worst, window.size.x, who])
	if not _out.is_empty():
		await _frames(3)
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(
			_out.path_join(label.replace(" ", "_") + ".png")))


## [param control]'s rect as drawn: cut by every ancestor that clips.
func _seen(control: Control) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	var at: Node = control.get_parent()
	while at != null:
		var holder := at as Control
		if holder != null and holder.clip_contents:
			rect = rect.intersection(holder.get_global_rect())
		at = at.get_parent()
	return rect


func _frames(n: int) -> void:
	for _k: int in n:
		await process_frame


func _check(ok: bool, words: String) -> void:
	if ok:
		_passes += 1
		print("  ok    %s" % words)
	else:
		_failures += 1
		print("  FAIL  %s" % words)
