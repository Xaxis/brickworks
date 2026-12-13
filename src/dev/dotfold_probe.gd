## The app bar holds still as the unsaved dot comes and goes (personfixB,
## 12-12; uxaudit12 #3).
##
## uxaudit12 walked Build your first model in German at 1024 x 768: with no
## dot, Datei … Hilfe and the tab at x 575; each part put down brought the
## tab's dot, the six menus folded into one "Menü" and the tab, its × and +
## jumped 350 px left; each save took the dot and gave the menus back. The
## fold table measured the tab with its dot only while it showed. Now every
## judgement of the bar's room counts the dot shown or not (DocTabs.dot_room).
##
## In English, German, French and Spanish, the guide's house open in the one
## tab (its name in the language: "Mein erstes Haus"), then with two more tabs
## beside it, at 1024 x 768, 1180 x 820, 1280 x 800, 1366 x 768 and
## 1440 x 900, laid out as a browser at one pixel a point: the bar read
## saved, then with a part added (the dot), then saved again by the dot's own
## press. Each time the row on one line, every control on it inside the window,
## and the same folds, the same search and Share, the same tabs on the strip,
## the name's box as wide and the tab where it stood.
##
##   PROBE_SIZE=1920x1080 tools/probe.sh dotfold_probe
##   godot --path . --resolution 1920x1080 --script src/dev/dotfold_probe.gd
extends "res://src/dev/appbar_probe.gd"

const HOUSES: Dictionary = {"en": "My first house", "de": "Mein erstes Haus", "fr": "Ma première maison",
	"es": "Mi primera casa"}
const BESIDE: Array[String] = ["Lighthouse", "Tree"]
const SIZES: Array[Vector2i] = [Vector2i(1024, 768), Vector2i(1180, 820), Vector2i(1280, 800),
	Vector2i(1366, 768), Vector2i(1440, 900)]
const HOUSE_MODELS := "user://dotfold_models/"

## Parts the probe has put down, each a stud-row further along.
var _added: int = 0


func _run() -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("dotfold_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen: Vector2i = DisplayServer.window_get_size()
	if screen.x < 1440 or screen.y < 900:
		print("dotfold_probe: a %dx%d window cannot hold 1440x900; start it larger" % [screen.x, screen.y])
		quit(2)
		return
	Room.device_ratio = 1.0
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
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
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	for child: Node in _main.get_children():
		var clock := child as Timer
		if clock != null and clock.timeout.is_connected(Callable(_main, "_show_badge")):
			clock.stop()
	_fair = 56.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HOUSE_MODELS))
	for lang: String in HOUSES:
		_write(HOUSE_MODELS + "house_%s.ldr" % lang, _model(str(HOUSES[lang]), 0))
	for n: int in BESIDE.size():
		_write(HOUSE_MODELS + "beside_%d.ldr" % n, _model(BESIDE[n], n + 1))
	_sign(false)
	for lang: String in HOUSES:
		Language.apply(lang)
		BwTheme.set_dark(self, false)
		# The house alone in the window's one tab.
		await _open_path(HOUSE_MODELS + "house_%s.ldr" % lang)
		var house: DocView = _docs.active()
		for view: DocView in _docs.views.duplicate():
			if view != house:
				_docs.remove(view)
		# The strip told, as a tab's close tells it.
		_main.call("_show_tabs")
		await _settle()
		_check(_bar.tabs.count() == 1, "%s: the house alone in the window's one tab (%d on the strip)"
			% [lang, _bar.tabs.count()])
		for size: Vector2i in SIZES:
			await _three(size, "1 tab %s" % lang)
		# Two more tabs beside it, the house shown.
		for n: int in BESIDE.size():
			await _open_path(HOUSE_MODELS + "beside_%d.ldr" % n)
		_bar.tabs.pick(_docs.views.find(house))
		await _settle()
		for size: Vector2i in SIZES:
			await _three(size, "3 tabs %s" % lang)
	Language.apply("en")
	print("")
	print("dotfold probe: %d checks, %s" % [_passes + _failures, "the bar held still at every dot"
		if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)


## At [param size]: the bar saved, with a change (the dot), and saved again
## by the dot's press; the row whole each time, and the same each time.
func _three(size: Vector2i, said: String) -> void:
	await _resize(size)
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	if store.has_unsaved_work():
		await _save_by_dot(store)
	var label: String = "%dx%d %s" % [size.x, size.y, said]
	_whole(size, said + " saved")
	var before: String = _signature()
	_added += 1
	var x: float = float(_added * 40)
	ModelDocument.edit_world(world, "dotfold's part", func() -> void:
		world.add_brick("3001", 14, Transform3D(Basis(), Vector3(x, -24.0, 160.0))))
	var dotted: bool = false
	for _n: int in 600:
		await process_frame
		if _bar.tabs.is_unsaved_shown():
			dotted = true
			break
	await _settle()
	_whole(size, said + " dot")
	var with_dot: String = _signature()
	await _save_by_dot(store)
	await _settle()
	_whole(size, said + " saved again")
	var after: String = _signature()
	_check(dotted and not _bar.tabs.is_unsaved_shown() and before == with_dot and with_dot == after,
		"%s: the dot came%s and went; the bar held still%s" % [label, "" if dotted else " NOT",
			"" if before == with_dot and with_dot == after
			else ": saved {%s} / dot {%s} / saved {%s}" % [before, with_dot, after]])


## Saved as the dot's press saves (DocTabs.save_wanted, the bar's Save).
func _save_by_dot(store: ModelStore) -> void:
	_bar.tabs.save_wanted.emit()
	for _n: int in 1200:
		await process_frame
		if not store.has_unsaved_work() and not _bar.tabs.is_unsaved_shown():
			break


## The bar's row on one line, every control on it inside the window, and the
## tabs' claim on the menus as appbar_probe judges it: "My first house" shown
## with two tabs at 1180 in English (Ma première maison, Mi primera casa at
## 1366) stood one whole tab, "Lighth…" and ⌄ 1, beside the menus' words
## until the bar counted the tabs as the strip lays them (polish2).
func _whole(size: Vector2i, said: String) -> void:
	var row: Container = _bar.brand.get_parent() as Container
	var bar_rect: Rect2 = _bar.get_global_rect()
	var wrong: PackedStringArray = []
	var first: float = INF
	for child: Node in row.get_children():
		var control := child as Control
		if control != null and control.is_visible_in_tree() and control.size.x >= 1.0:
			first = minf(first, control.get_global_rect().end.y)
	for child: Node in row.get_children():
		var control := child as Control
		if control == null or not control.is_visible_in_tree() or control.size.x < 1.0:
			continue
		var at: Rect2 = control.get_global_rect()
		if at.position.y >= first - 1.0 or at.get_center().y > bar_rect.end.y:
			wrong.append("%s on a second line" % control.name)
		if at.position.x < -0.5 or at.end.x > float(size.x) + 0.5:
			wrong.append("%s outside the window (%d..%d)" % [control.name, roundi(at.position.x), roundi(at.end.x)])
	var claim: String = _tabs_claim(_strip())
	if not claim.is_empty():
		wrong.append(claim)
	_check(wrong.is_empty(), "%dx%d %s: %s | the row on one line, inside the window, two tabs whole or the menus one%s" % [size.x, size.y, said,
		_signature(), "" if wrong.is_empty() else ": " + "; ".join(wrong)])


## What a person sees move: the folds, the search's and Share's words, the
## tabs on the strip, the name's box and where the tab shown stands.
func _signature() -> String:
	var name_box: LineEdit = _bar.get("_name")
	var shown: Control = null
	for tab: Control in _bar.tabs.get("_tabs"):
		if bool(tab.get("shown")):
			shown = tab
	return "folds [%s], search \"%s\", share \"%s\", tabs %s, name %d, tab at %d" % [",".join(_folds()),
		_bar.finder.text, _bar.share_button.text, _strip_words(), roundi(name_box.size.x),
		roundi(shown.get_global_rect().position.x) if shown != null else -1]


## Opened as File › Open opens one: in place of an untouched Untitled, else
## in a new tab of its own.
func _open_path(path: String) -> void:
	var by: Builder.Intent = Builder.carry()
	if not await _bar.ask_to_replace("“%s”" % path.get_file(), by):
		_check(false, "%s opened" % path.get_file())
		return
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(path))
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		_bar.opened.emit(placed)
	for _n: int in 3000:
		var store: ModelStore = _main.get("_store")
		if not store.laying and store.awaited.is_empty() and not _docs.active().doc.restoring:
			break
		await process_frame
	await _frames(6)
