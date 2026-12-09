## The lines a file handed over and a render's progress say are sentences
## (uxfixH, 12-09; uxaudit5 item 0), 1440 x 900:
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixh_words_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixh_words_probe --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixh_words_probe --pictures=DIR --light
##
## uxaudit5 found every download and Render line still lowercase: "downloaded
## house.ldr", Render's "setting up the model...". The house opened, File ›
## Export › LDraw model writes it (into a folder of the run's own) and the
## status line says "Wrote …"; the PNG, the Pick a Brick list and a sub-model
## zip say "Wrote …" too, each line as it was handed back. Then Render opens
## on its quick draft, and every progress line the renderer says while it
## draws starts with a capital. --pictures=DIR (not --out, the app's export)
## takes the status line after the export and the Render dialog as it draws.
extends SceneTree

var _main: Node
var _bar: ModelBar
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"
var _heard: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("words_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _sentence(words: String) -> bool:
	var first: String = words.left(1)
	return not words.is_empty() and first == first.to_upper()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var folder: String = OS.get_user_data_dir().path_join("uxfixh_words")
	DirAccess.make_dir_recursive_absolute(folder)
	Download.folder = folder
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_bar = _main.get("_bar")
	if _theme == "light":
		ThemeChoice.choose("light")
	(_main.get("_store") as ModelStore).keeps = false
	_main.call("_open", "res://models/house.ldr")
	for _n: int in 600:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > 20:
			break
	await create_timer(1.0).timeout
	await _exports(folder)
	await _render()
	print("\nuxfixh_words: %d failures" % _failures)
	print("uxfixh_words: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


## File › Export's lines: each one handed back, and the status line.
func _exports(folder: String) -> void:
	print("\n  Files handed over")
	var line: String = await _bar.export_now(folder)
	_bar.call("_say", line)
	_check("the model: \"%s\"" % line, line.begins_with("Wrote ") and line.contains(".ldr"))
	_check("...and the status line says it: \"%s\"" % _bar.status_text(),
		_bar.status_text().begins_with("Wrote "))
	await _shot("export")
	var exports: Exports = _main.get("_exports") as Exports
	if _check("File › Export is there", exports != null):
		exports.folder = folder
		var picked: String = await exports.shop_list("pickabrick")
		_check("Pick a Brick: \"%s\"" % picked.left(90), picked.begins_with("Wrote "))
		var listed: String = await exports.shop_list("bricklink")
		_check("BrickLink: \"%s\"" % listed.left(90), listed.begins_with("Wrote "))
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var kept: String = Picture.keep(image, "uxfixh_words.png", folder)
	_check("a picture: \"%s\"" % kept, kept.begins_with("Wrote "))
	var joined: String = Download.joined(PackedStringArray(["Wrote /a/b.obj", "Wrote /a/b.mtl"]))
	_check("two files at once, one sentence: \"%s\"" % joined, joined == "Wrote /a/b.obj and /a/b.mtl")
	_check("Download.path_of reads the path back: %s" % Download.path_of("Wrote /a/b.ldr — c was there"),
		Download.path_of("Wrote /a/b.ldr — c was there") == "/a/b.ldr")


## Render's quick draft: every progress line a sentence.
func _render() -> void:
	print("\n  Render's progress")
	var dialog: Node = _main.get("_render")
	var renderer: StudioRender = dialog.get("renderer") as StudioRender if dialog != null else null
	if renderer != null:
		renderer.progress.connect(func(_f: float, words: String) -> void: _heard.append(words))
	_main.call("open_render")
	var shot: bool = false
	var setting_up: String = ""
	for _n: int in 900:
		var line: Label = dialog.get("_status") as Label
		if line != null and line.text.begins_with("Setting up"):
			setting_up = line.text
		await process_frame
		if renderer == null:
			renderer = dialog.get("renderer") as StudioRender
			if renderer != null:
				renderer.progress.connect(func(_f: float, words: String) -> void: _heard.append(words))
		if not shot and not _heard.is_empty():
			shot = true
			await _shot("render_drawing")
		if not _heard.is_empty() and not bool(dialog.call("is_rendering")) and _n > 120:
			break
	var lowered: Array[String] = []
	for words: String in _heard:
		if not _sentence(words) and not lowered.has(words):
			lowered.append(words)
	_check("Render said %d progress lines, each a sentence (%s)%s" % [_heard.size(),
		" / ".join(_dedupe(_heard).slice(0, 6)), "" if lowered.is_empty() else "; lowercase: %s" % lowered],
		not _heard.is_empty() and lowered.is_empty())
	_check("while the draft is made the dialog says \"%s\", the words alone" % setting_up,
		setting_up == "Setting up the model")
	var status: Label = dialog.get("_status") as Label
	_check("the dialog's own line: \"%s\"" % (status.text if status != null else "none"),
		status != null and _sentence(status.text))
	await _shot("render_done")


func _dedupe(all: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for one: String in all:
		if not out.has(one):
			out.append(one)
	return out
