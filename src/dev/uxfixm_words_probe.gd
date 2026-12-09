## A model's parts said "parts" everywhere the app counts them (uxfixM;
## uxaudit6 item 10): the site says "498 parts" and the app said "502
## bricks" of the same model.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixm_words_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixm_words_probe --pictures=DIR
##
## The house opened in Full, dark then light in one run: the line its open
## says ("Opened House · 71 parts"), the status line's counts ("71 parts ·
## stands up · 123 g"), the inspector's Parts fact with nothing selected,
## the timeline's count ("... · 71 of 71 parts"), and the Open list's card
## and row words (OpenDialog.facts_of, ModelStore.Entry.describe), each
## counted in parts and none in bricks. --pictures=DIR (not --out, the
## app's export) takes a picture of each theme with the timeline open.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("words_%s.png" % name)
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


## A count of a model's parts in [param words]: "71 parts", never "71 bricks".
static func _in_parts(words: String) -> bool:
	var bricks := RegEx.create_from_string("\\d[\\d,]* bricks?\\b")
	var parts := RegEx.create_from_string("\\d[\\d,]* parts?\\b")
	return bricks.search(words) == null and parts.search(words) != null


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://uxfixm_words_session.json"
	Account._clear()
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	await _settle()
	# The Open list's words, read where they are made.
	var entry := ModelStore.Entry.new()
	entry.name = "Car"
	entry.bricks = 61
	entry.example = true
	_check("the Open card says \"%s\"" % OpenDialog.facts_of(entry), OpenDialog.facts_of(entry) == "61 parts")
	_check("the Open row says \"%s\"" % entry.describe(), entry.describe() == "Car — 61 parts")
	entry.bricks = 1
	_check("one is \"%s\"" % OpenDialog.facts_of(entry), OpenDialog.facts_of(entry) == "1 part")
	for theme: String in ["dark", "light"]:
		await _theme_run(theme)
	print("uxfixm_words: %s" % ("passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)


func _theme_run(theme: String) -> void:
	print("\n  %s" % theme)
	ThemeChoice.choose(theme)
	await _settle()
	var bar: ModelBar = _main.get("_bar")
	var shell: Shell = _main.get("_shell")
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	var said: Array[String] = []
	var heard: Callable = func(words: String) -> void: said.append(words)
	bar.said.connect(heard)
	store.keeps = false
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path("res://models/house.ldr"))
	for _n: int in 900:
		if world.brick_count() > 0 and store.awaited.is_empty():
			break
		await process_frame
	await _settle()
	bar.said.disconnect(heard)
	var opened: String = ""
	for words: String in said:
		if words.begins_with("Opened"):
			opened = words
	_check("the open says \"%s\"" % opened, opened.begins_with("Opened House") and _in_parts(opened))
	(_main.get("_builder") as Builder).clear_selection()
	await _settle()
	var counts: String = str(shell.status.fields().get("counts", ""))
	_check("the status line's counts: \"%s\"" % counts, _in_parts(counts))
	var inspector: Control = (_main.get("_frame") as Node).get("inspector") as Control
	var fact: Label = inspector.find_child("fact_parts", true, false) as Label
	_check("the inspector's Parts fact: \"%s\"" % (fact.text if fact != null else "(none)"),
		fact != null and fact.is_visible_in_tree() and _in_parts(fact.text))
	var steps: StepsBar = _main.get("_steps")
	if not steps.is_playing_back():
		shell.run("timeline")
	for _n: int in 900:
		if steps.is_playing_back() and not steps.is_starting():
			break
		await process_frame
	await _settle()
	var caption: Label = steps.get("_caption")
	_check("the timeline's count: \"%s\"" % caption.text, caption.is_visible_in_tree() and _in_parts(caption.text))
	await _shot(theme)
	if steps.is_playing_back():
		shell.run("timeline")
	await _settle()
