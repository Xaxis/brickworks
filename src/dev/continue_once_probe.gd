## Coming back to your own models (personfixA, uxaudit12 #1, #2, #7): a model
## open in a tab is switched to, never opened twice; Continue shows a model as
## it was left; the stop screen's safe start says what it left.
##
##   godot --headless --path . --script src/dev/continue_once_probe.gd
##
## In a window (by hand, under xvfb-run, its own XDG_DATA_HOME), with
## --pictures=DIR: Welcome back over (d)'s tabs, DIR/continue_left.png.
##
## (a) The newest brought under Welcome back (Main._open_theirs), its file's
##     title another name ("A small modular corner shop" in Corner shop.ldr),
##     called "Corner shop" by its file as the account names it:
##     Continue on it while it opens, and again once open (the return), leave
##     one tab. Before, each press opened it again: "… 2", "… 3".
## (b) Continue on another model while the brought one is shown as it came:
##     opened in its place, one tab still.
## (c) File › Open of the model shown says it is open already; of another, a
##     tab beside; of the first again, its tab shown; Open recent the same.
## (d) A tab brought back at the start and not shown yet (tabs.json's), its
##     work 12 parts over a save of 8: Welcome back's Continue says "12 parts ·
##     not saved" and draws its work, not the save; Continue shows that tab,
##     once, and its 12 parts are what opened. Shown, it says the same.
## (e) A safe start's word of the tabs the stop left (Main._tell_left_behind):
##     four tabs said, with Open them again; and its session kept as this
##     tab's once it holds work (Main._keep_if_worked).
## (f) A model opened in place of the one brought, from a file the app did not
##     write (a page's lines, no floor line), its autosave written, then the
##     next start's restore (two more runs of this probe on its data folder):
##     as it was opened, no unsaved dot (ModelStore._opened_again_if); with a
##     part taken off, its dot kept. personstart's return showed the dot on a
##     tab nobody had touched: a restore judged it by whether the app's own save
##     would write that file byte for byte.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const SESSION := "cntprb"
const MODELS := "user://models/"
const CORNER := MODELS + "Corner shop.ldr"
const ORRERY := MODELS + "Orrery.ldr"
const HOUSE := MODELS + "My first house.ldr"

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager
var _pictures: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


static func _text(title: String, parts: int) -> String:
	var lines := PackedStringArray(["0 " + title, "0 Author: continue_once_probe"])
	for n: int in parts:
		lines.append("1 %d %d -24 %d 1 0 0 0 1 0 0 0 1 3001.dat" % [1 + n % 14, (n % 4) * 80, (n / 4) * 40])
	return "\n".join(lines) + "\n"


static func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Until no open is under way and [param ok] holds, at most [param most] frames.
func _until(ok: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if not _bar.is_opening() and bool(ok.call()):
			return true
		await process_frame
	return false


func _store() -> ModelStore:
	return _docs.active().doc.store


func _shown() -> String:
	return _store().known_path()


func _tiles(start: Control) -> Dictionary:
	var out: Dictionary = {}
	var named: Dictionary = start.call("controls_by_name")
	var models: Array = start.get("models")
	for n: int in models.size():
		var tile: Control = named.get("start_continue_%d" % n) as Control
		var facts: Label = tile.find_child("FactsLine", true, false) as Label if tile != null else null
		out[str((models[n] as Dictionary)["path"])] = facts.text if facts != null else ""
	return out


func _run() -> void:
	var phase: String = ""
	var mode: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--cntonce-phase="):
			phase = arg.trim_prefix("--cntonce-phase=")
		elif arg.begins_with("--cntonce-mode="):
			mode = arg.trim_prefix("--cntonce-mode=")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	if not phase.is_empty():
		await _restore_phase(phase, mode)
		return
	TabSession._id = SESSION
	_write(CORNER, _text("A small modular corner shop", 6))
	_write(ORRERY, _text("Orrery of the Sun and eight planets", 4))
	_write(HOUSE, _text("My first house", 8))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_main.set("_start_decided", true)
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	_store().keeps = true
	var start: Control = _main.call("_studio_start_now")
	var open_saved: Callable = start.get("open_saved")

	print("\n(a) the newest brought under Welcome back, Continue on it")
	_main.call("clear_model")
	_main.set("_start_bare", true)
	_main.set("_theirs_opened", false)
	(_main.get("_cloud") as Object).set("newest", "Corner shop")
	_check(bool(_main.call("_still_bare")), "a bare plate under Welcome back")
	_main.call("_open_theirs")
	var opening: String = _bar.opening_file(_store())
	open_saved.call(CORNER)
	_check(opening == CORNER, "Continue pressed while the newest opened (%s)" % opening)
	await _until(func() -> bool: return _shown() == CORNER)
	# Called by its file's name, the account's, since deskcloud: the start's open
	# no longer takes the file's first line for it (deskwalk026's "Boat").
	_check(_docs.views.size() == 1 and _shown() == CORNER and _store().title == "Corner shop",
		"Continue pressed while it opened: one tab, the corner shop (%d tabs, \"%s\")" % [_docs.views.size(), _store().title])
	open_saved.call(CORNER)
	await _frames(30)
	await _until(func() -> bool: return true)
	_check(_docs.views.size() == 1 and _shown() == CORNER, "Continue again once open: one tab still (%d)" % _docs.views.size())

	print("\n(b) Continue on another while the brought one is as it came")
	open_saved.call(ORRERY)
	await _frames(5)
	await _until(func() -> bool: return _shown() == ORRERY)
	_check(_docs.views.size() == 1 and _shown() == ORRERY,
		"the orrery opened in its place: one tab (%d tabs, %s)" % [_docs.views.size(), _shown().get_file()])

	print("\n(c) File › Open and Open recent")
	_bar._entries = _store().list_saved()
	var at: Dictionary = {}
	for n: int in _bar._entries.size():
		at[_bar._entries[n].path] = n
	_bar._on_pick(int(at[ORRERY]))
	await _frames(10)
	_check(_docs.views.size() == 1 and _bar.status_text().contains("is open already"),
		"File › Open of the model shown: one tab, \"%s\"" % _bar.status_text())
	_bar._on_pick(int(at[CORNER]))
	await _frames(5)
	await _until(func() -> bool: return _shown() == CORNER)
	_check(_docs.views.size() == 2 and _shown() == CORNER, "File › Open of another: a tab beside (%d tabs)" % _docs.views.size())
	_bar._on_pick(int(at[ORRERY]))
	await _frames(10)
	await _until(func() -> bool: return _shown() == ORRERY)
	_check(_docs.views.size() == 2 and _shown() == ORRERY, "File › Open of the first again: its tab shown (%d tabs, %s)"
		% [_docs.views.size(), _shown().get_file()])
	var shell: Object = _main.get("_shell")
	var recent: Array = _store().recent_saved(8)
	shell.set("_recent", recent)
	var corner_at: int = -1
	for n: int in recent.size():
		if (recent[n] as ModelStore.Entry).path == CORNER:
			corner_at = n
	shell.call("_open_recent", null, corner_at)
	await _frames(10)
	await _until(func() -> bool: return _shown() == CORNER)
	_check(corner_at >= 0 and _docs.views.size() == 2 and _shown() == CORNER,
		"Open recent of the corner shop: its tab shown (%d tabs, %s)" % [_docs.views.size(), _shown().get_file()])

	print("\n(d) a tab brought back at the start, 12 parts left over a save of 8")
	var journal: String = ModelStore.journals() + "cntprb1.ldr"
	_write(journal, _text("My first house", 12))
	var doc: ModelDocument = _main.call("_make_document")
	doc.store.journal = journal
	doc.restoring = true
	var view: DocView = _docs.add(doc)
	view.pending = {"title": "My first house", "journal": journal, "dirty": true,
		"said": {"title": "My first house", "file": HOUSE.get_file(), "bound_as": "My first house"}}
	view.dirty = true
	_main.call("_show_tabs")
	var saved: Array[ModelStore.Entry] = _store().list_saved()
	_main.call("_welcome_back", saved, false)
	await _frames(10)
	var facts: Dictionary = _tiles(start)
	var state: Dictionary = start.call("page_state")
	print("    Continue: %s; left %s" % [JSON.stringify(facts), JSON.stringify(state.get("left"))])
	_check(str(facts.get(HOUSE, "")) == "12 parts · not saved",
		"the house's tile says what was left: \"%s\" (saved: 8 parts)" % facts.get(HOUSE, ""))
	_check(str(facts.get(ORRERY, "")).begins_with("4 parts · "), "a model open as saved says its save: \"%s\"" % facts.get(ORRERY, ""))
	_check(JSON.stringify(state.get("left")) == JSON.stringify([{"name": "My first house", "bricks": 12}]),
		"the page is told which tile shows work left (%s)" % JSON.stringify(state.get("left")))
	if not _pictures.is_empty() and DisplayServer.get_name() != "headless":
		await _frames(90)
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_pictures)
		root.get_texture().get_image().save_png(_pictures.path_join("continue_left.png"))
		print("    picture: %s" % _pictures.path_join("continue_left.png"))
	var tabs: int = _docs.views.size()
	start.call("close")
	open_saved.call(HOUSE)
	await _frames(10)
	await _until(func() -> bool: return _shown() == HOUSE)
	var parts: int = _main.get("_world").brick_count() - _store().scenery.size()
	_check(_docs.views.size() == tabs and _docs.active() == view and _shown() == HOUSE,
		"Continue on it shows that tab, none more (%d tabs of %d)" % [_docs.views.size(), tabs])
	_check(parts == 12 and _store().has_unsaved_work(), "...its 12 parts left, not the 8 saved (%d parts)" % parts)
	open_saved.call(HOUSE)
	await _frames(20)
	_check(_docs.views.size() == tabs, "Continue again: none more (%d)" % _docs.views.size())
	_main.call("_welcome_back", saved, false)
	await _frames(10)
	facts = _tiles(start)
	_check(str(facts.get(HOUSE, "")) == "12 parts · not saved", "shown, its tile says the same: \"%s\"" % facts.get(HOUSE, ""))
	start.call("close")

	print("\n(e) a safe start's word of the tabs the stop left")
	var left: String = "lftprb"
	_write(TabSession.ROOT + left + "/tabs.json", JSON.stringify({"version": 1, "active": 1, "tabs": [
		{"title": "Corner shop", "home": true}, {"title": "Orrery"}, {"title": "House"}, {"title": "Untitled"}]}))
	_main.set("_left_behind", left)
	_main.set("_left_kept", false)
	_main.call("_tell_left_behind")
	await _frames(2)
	var said: String = _bar.status_text()
	_check(said == "Your 4 tabs from before Brickworks stopped are kept, not reopened",
		"its four tabs said: \"%s\"" % said)
	_main.call("_keep_if_worked")
	_check(bool(_main.get("_left_kept")), "kept as this tab's once it holds work of the person's")
	_main.set("_left_behind", "")

	print("\n(f) a model brought back as it was opened has no dot; one changed keeps it")
	for kind: String in ["as_opened", "changed"]:
		for step: String in ["left", "back"]:
			var heard: Array = []
			var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
				ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/continue_once_probe.gd", "--",
				"--cntonce-phase=" + step, "--cntonce-mode=" + kind], heard, true)
			for line: String in "\n".join(heard).split("\n"):
				if line.begins_with("PASS") or line.begins_with("FAIL") or line.begins_with("    "):
					print(line)
					_failures += 1 if line.begins_with("FAIL") else 0
			_check(code == 0, "...its %s run (%s) ended (exit %d)" % [step, kind, code])

	print("\ncontinue_once: %d FAIL" % _failures)
	quit(1 if _failures > 0 else 0)


## (f), one start of the app on this data folder: "left" brings the newest
## (a file the app did not write: a page's lines, no floor line), opens
## another in its place as Continue does, changed or not as [param mode]
## says, and writes its autosave as the window does going; "back" is the next
## start's restore of it (Main's start: ModelStore.restore_fetched).
func _restore_phase(phase: String, mode: String) -> void:
	TabSession._id = "cntrst"
	var brought: String = MODELS + "Rst brought.ldr"
	var chosen: String = MODELS + "Rst chosen.ldr"
	if phase == "left":
		_write(brought, FileAccess.get_file_as_string("res://tests/fixtures/flow_models/share_steps_300.ldr"))
		_write(chosen, FileAccess.get_file_as_string("res://tests/fixtures/flow_models/comments_v1.ldr"))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_main.set("_start_decided", true)
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	var store: ModelStore = _store()
	store.keeps = true
	if phase == "left":
		_main.call("clear_model")
		_main.set("_start_bare", true)
		_main.set("_theirs_opened", false)
		(_main.get("_cloud") as Object).set("newest", "Rst brought")
		_main.call("_open_theirs")
		await _frames(5)
		await _until(func() -> bool: return _shown() == brought)
		((_main.call("_studio_start_now") as Control).get("open_saved") as Callable).call(chosen)
		await _frames(5)
		await _until(func() -> bool: return _shown() == chosen)
		await _frames(30)
		if mode == "changed":
			var world: BrickWorld = _main.get("_world")
			(_main.get("_builder") as Builder).remove_brick_id(world.bricks()[world.bricks().size() - 1].id)
			await _frames(30)
		_check(_shown() == chosen and store.has_unsaved_work() == (mode == "changed"),
			"left %s: %s, %s" % [mode, _shown().get_file(), "changes not saved" if store.has_unsaved_work() else "as saved"])
		store.write_now()
		await _frames(30)
	else:
		await _bar._start_new()
		await store.restore_fetched()
		store.listen()
		await _frames(60)
		var parts: int = (_main.get("_world") as BrickWorld).brick_count() - store.scenery.size()
		var dirty: bool = store.has_unsaved_work()
		if mode == "as_opened":
			_check(_shown() == chosen and parts == 12 and not dirty,
				"brought back as it was opened: no dot (%s, %d parts, %s)" % [_shown().get_file(), parts,
					"changes not saved" if dirty else "as saved"])
		else:
			_check(_shown() == chosen and parts == 11 and dirty,
				"brought back changed: its dot kept (%s, %d parts, %s)" % [_shown().get_file(), parts,
					"changes not saved" if dirty else "as saved"])
	quit(1 if _failures > 0 else 0)
