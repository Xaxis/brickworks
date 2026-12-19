## A guest's one ask to keep their build, as a filled pill beside the model's
## name on the app bar (KeepPill, uxaudit15 #1), at every desktop width.
##
## uxaudit15 found the ask a link in the status line's last 15 px, its reason
## in a tooltip, where a person at a desk does not look. It is now the pill
## after the tabs, its reason in its words ("Only in this browser · Keep it on
## every device: free"), the longest of its words the row has room for with
## the tabs whole, a shorter before any control gives way. This lays the bar
## out with the pill up, as a browser at one pixel a point (appbar_probe's
## layouts and its every check: one line, every control whole and inside the
## window, none over another, Share and the account whole), at 1920, 1440,
## 1280 and 1024 across (a tablet sideways), with one tab ("My build") and two
## ("My first house" beside it, as uxaudit15's walk had), in English, German,
## French and Spanish, dark and light (English and German). The pill each
## time: in the app bar, filled, at least 28 tall, its words whole and its
## reason in them at 1280 and wider in English, its Not now whole beside it.
##
##   PROBE_SIZE=1920x1080 tools/probe.sh keep_pill_probe --pictures=DIR
##   godot --path . --resolution 1920x1080 --script src/dev/keep_pill_probe.gd -- --pictures=DIR
##
## --pictures=DIR (not --out, the app's export): keep_pill_WxH_<lang>_<theme>_<tabs>.png.
extends "res://src/dev/appbar_probe.gd"

const KeepAskScript := preload("res://src/ui/keep_ask.gd")
const SIZES: Array[Vector2i] = [Vector2i(1920, 900), Vector2i(1440, 900), Vector2i(1280, 800), Vector2i(1024, 768)]
const NAMES: Array[String] = ["My build", "My first house"]


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("keep_pill_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Room.device_ratio = 1.0
	(load("res://src/main.gd") as GDScript).set("scaled_as_web", true)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 3600:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	for child: Node in _main.get_children():
		var clock := child as Timer
		if clock != null and clock.timeout.is_connected(Callable(_main, "_show_badge")):
			clock.stop()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	for n: int in NAMES.size():
		_write(MODELS + "appbar_%d.ldr" % n, _model(NAMES[n], n))
	for view: DocView in _docs.views.slice(1):
		_docs.remove(view)
	await _open(0)
	_sign(false)
	for count: int in [1, 2]:
		if count == 2:
			await _open(1)
			_bar.tabs.pick(0)
			await _settle()
		for lang: String in ["en", "de", "fr", "es"]:
			Language.apply(lang)
			for dark: bool in ([true, false] if lang in ["en", "de"] else [true]):
				BwTheme.set_dark(self, dark)
				await _settle()
				# Asked in the language now, as KeepAsk asks.
				_bar.show_ask(KeepAskScript.forms(), tr(KeepAskScript.TIP), func() -> void: pass, func() -> void: pass)
				for size: Vector2i in SIZES:
					await _resize(size)
					await _settle()
					var case: String = "%d tab%s %s %s" % [count, "" if count == 1 else "s", lang, "dark" if dark else "light"]
					await _measure(size, case + " ask", false)
					_pill_at(size, case, lang)
					if not _out.is_empty() and ((lang == "en" and size.x in [1440, 1280]) or (lang == "de" and size.x == 1024)):
						await _shot("keep_pill_%dx%d_%s_%s_%dtab" % [size.x, size.y, lang, "dark" if dark else "light", count])
	_bar.drop_ask()
	await _settle()
	_check(not _bar.asking() and not _bar.ask_pill.visible and not _bar.controls_by_name().has("keep_ask"),
		"the ask taken away: the pill gone from the bar and from the page's controls")
	Language.apply("en")
	BwTheme.set_dark(self, true)
	print("")
	print("keep pill probe: %d checks, %s" % [_passes + _failures, "every one held" if _failures == 0
		else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)


## The pill as the bar lays it at [param size]: in the app bar after the
## tabs, filled, 28 tall or more, its words whole (the reason in them where
## English has 1280 or more), Not now whole beside it, both named for the page.
func _pill_at(size: Vector2i, case: String, lang: String) -> void:
	var label: String = "%dx%d %s" % [size.x, size.y, case]
	var pill: Button = _bar.ask_pill.pill
	var no: Button = _bar.ask_pill.not_now
	var at: Rect2 = pill.get_global_rect()
	var bar: Rect2 = _bar.get_global_rect()
	var face: StyleBoxFlat = pill.get_theme_stylebox("normal") as StyleBoxFlat
	var filled: bool = face != null and face.bg_color.a > 0.05 and pill.theme_type_variation == &"AskPill"
	var tabs_end: float = _bar.tabs.get_global_rect().end.x
	var named: Dictionary = _bar.controls_by_name()
	var whole: bool = pill.get_combined_minimum_size().x <= at.size.x + 0.5 and pill.text == _bar.ask_pill.forms[_bar.ask_pill.form]
	var reason: bool = lang != "en" or size.x < 1280 or pill.text.contains(tr(KeepAskScript.GIFT))
	_check(pill.is_visible_in_tree() and bar.encloses(at) and at.position.x >= tabs_end - 0.5 and at.size.y >= 28.0
		and filled and whole and reason and no.is_visible_in_tree() and bar.encloses(no.get_global_rect())
		and named.get("keep_ask") == pill and named.get("keep_ask_not_now") == no,
		"%s: the pill \"%s\" (words %d of %d) in the app bar after the tabs, %dx%d at %d,%d, filled %s, Not now %dx%d"
		% [label, pill.text, _bar.ask_pill.form + 1, _bar.ask_pill.forms.size(), roundi(at.size.x), roundi(at.size.y),
			roundi(at.position.x), roundi(at.position.y), face.bg_color.to_html() if face != null else "none",
			roundi(no.size.x), roundi(no.size.y)])
