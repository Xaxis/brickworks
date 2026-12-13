## The studio's top bar on one line at every desktop width (appbar, 12-11).
##
## shots438 found the app bar short of room: at 1536 points three tabs
## (Castle, Lighthouse, Tree) no longer stood ("Ca..." and "⌄ 1" with
## Lighthouse shown, where 12-09's app kept all three), and at 1400 with the
## Claude chip saying "Claude working · tab k7qd" the account button dropped
## to a second row under the logo. The bar lays out by priority now
## (ModelBar._fit_mark, _fit_folds): the Claude chip's words go first (its
## dot stays at every width), then the search gives the tabs its room down to
## its picture, and only then do tabs go into ⌄, each tab standing at its fair
## least (DocTabs.WORDS_LEAST); Share and the account are always whole.
##
## Each layout, laid out as a browser at one pixel a point (Main.scaled_as_web):
## 1280, 1366, 1400, 1440, 1536, 1600 and 1920 across, and a tablet held
## sideways (1024 x 768, 1180 x 820) with a mouse; with 1, 3 and 6 tabs (the
## longest title shown); signed out and signed in; the Claude chip off and on;
## dark and light; English and German. Each must keep the bar's row on one
## line, every control on it whole and inside the window, none over another,
## Share and the account shown, every tab on the strip at its fair least or its
## whole title, a tab in ⌄ only once the search is its picture alone, the
## menus' words in one Menu before fewer than two tabs stand whole (and only
## once the search is its picture), and with the chip on, its dot at every
## width, its words only where nothing else gives way.
##
##   godot --path . --resolution 1920x1080 --script src/dev/appbar_probe.gd -- [--pictures=DIR] [--diag] [--quick]
##   PROBE_SIZE=1920x1080 tools/probe.sh appbar_probe --pictures=DIR
##
## --pictures=DIR (not --out, the app's export): the bar at 1400 and 1536 with
## three tabs and the chip on, signed in, dark and light, as appbar_WxH_*.png.
## --diag: at 1536 with three tabs, each control's width on the row and the
## tabs' parts, for finding what took the room. --quick: dark and English only.
extends SceneTree

const MODELS := "user://appbar_models/"
## The tabs opened, in order: shots438's three, then three more with longer
## titles (a bundled model's own, cut at 18 letters on its tab).
const TITLES: Array[String] = ["Castle", "Lighthouse", "Tree", "A small modular corner shop", "A barn owl",
	"Sports car"]
const WIDTHS: Array[int] = [1280, 1366, 1400, 1440, 1536, 1600, 1920]
const TABLETS: Array[Vector2i] = [Vector2i(1024, 768), Vector2i(1180, 820)]
const TALL := 900
## The chip's longest words (ClaudeTabView.badge, one chat working).
const CHIP := "Claude working · tab k7qd"

var _failures: int = 0
var _passes: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager
var _out: String = ""
var _diag: bool = false
var _quick: bool = false
var _fair: float = 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--diag":
			_diag = true
		elif arg == "--quick":
			_quick = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("appbar_probe: SKIPPED, it needs a window to size")
		quit(3)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen: Vector2i = DisplayServer.window_get_size()
	if screen.x < WIDTHS.max() or screen.y < TALL:
		print("appbar_probe: a %dx%d window cannot hold %dx%d; start it larger" % [screen.x, screen.y,
			WIDTHS.max(), TALL])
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
	# Main tells the bar its own Claude line twice a minute (badge_clock):
	# with nobody connected here, "" over the chip this probe shows. Stopped,
	# so the chip measured is the one set.
	for child: Node in _main.get_children():
		var clock := child as Timer
		if clock != null and clock.timeout.is_connected(Callable(_main, "_show_badge")):
			clock.stop()
	var tabs_script: Script = load("res://src/ui/studio/doc_tabs.gd")
	_fair = float(tabs_script.get("WORDS_LEAST")) if tabs_script.get("WORDS_LEAST") != null else 32.0
	print("appbar_probe: a tab's fair least is %d units of words (DocTabs.WORDS_LEAST)" % roundi(_fair))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	for n: int in TITLES.size():
		_write(MODELS + "appbar_%d.ldr" % n, _model(TITLES[n], n))
	# One tab: the first title in the window's one tab, opened in place.
	for view: DocView in _docs.views.slice(1):
		_docs.remove(view)
	await _open(0)
	var counts: Array[int] = [1, 3, 6]
	var opened: int = 1
	for count: int in counts:
		while opened < count:
			await _open(opened)
			opened += 1
		# The longest title shown: the case shots438 saw fail (Lighthouse).
		var longest: int = 0
		for n: int in count:
			if TITLES[n].length() > TITLES[longest].length() and n < 3:
				longest = n
		if count == 3:
			longest = 1
		_bar.tabs.pick(longest)
		await _settle()
		if _diag and count == 3:
			await _diagnose()
		if count == 1:
			_worked_out()
		for lang: String in (["en"] if _quick else ["en", "de"]):
			Language.apply(lang)
			for dark: bool in ([true] if _quick else [true, false]):
				BwTheme.set_dark(self, dark)
				await _settle()
				for signed: bool in [false, true]:
					_sign(signed)
					for chip: bool in [false, true]:
						await _layouts(count, lang, dark, signed, chip)
	Language.apply("en")
	BwTheme.set_dark(self, true)
	print("")
	print("appbar probe: %d layouts, %s" % [_passes + _failures, "every one on one line, whole and fair"
		if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)


## Every width, then the tablet's two, with these settings.
func _layouts(count: int, lang: String, dark: bool, signed: bool, chip: bool) -> void:
	var sizes: Array[Vector2i] = []
	for w: int in WIDTHS:
		sizes.append(Vector2i(w, TALL))
	sizes.append_array(TABLETS)
	# Widest first, as a window dragged narrower goes, then back up once.
	sizes.reverse()
	for size: Vector2i in sizes:
		# The window laid out with the chip's short words, then they grow.
		if chip:
			_bar.show_claude_tab(["Tab k7qd", Color(0.55, 0.57, 0.6), "Your AI knows this tab as k7qd."])
		await _resize(size)
		await _chip(chip)
		await _settle()
		# Main may tell the bar its own chip in between (ClaudeTabView.badge,
		# nobody connected here): asked again, so the chip measured is ours.
		if chip and _bar.claude_tab_words() != CHIP:
			await _chip(chip)
		var case: String = "%d tab%s %s %s %s" % [count, "" if count == 1 else "s", lang,
			"dark" if dark else "light", "in" if signed else "out"]
		await _measure(size, case + (" chip" if chip else " -"), chip)
		if not _out.is_empty() and count == 3 and chip and signed and lang == "en" and size.x in [1400, 1536]:
			await _shot("appbar_%dx%d_%s" % [size.x, size.y, "dark" if dark else "light"])


## The window [param size] across and down, the bar settled.
func _resize(size: Vector2i) -> void:
	if root.size != size:
		root.size = size
		await _frames(3)
		if root.size != size:
			root.size = size
		root.size_changed.emit()
	await _settle()


## One window size: the bar settled, then the row read.
func _measure(size: Vector2i, said: String, chip_on: bool) -> void:
	await _settle()
	var label: String = "%dx%d %s" % [size.x, size.y, said]
	var window := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	if absf(window.size.x - float(size.x)) > 1.0:
		_check(false, "%s: laid out %d units across, not %d" % [label, roundi(window.size.x), size.x])
		return
	var row: Container = _bar.brand.get_parent() as Container
	var bar_rect: Rect2 = _bar.get_global_rect()
	var shown: Array[Control] = []
	for child: Node in row.get_children():
		var control := child as Control
		if control != null and control.is_visible_in_tree() and control.size.x >= 1.0:
			shown.append(control)
	var wrong: PackedStringArray = []
	# One line: every control's middle within the bar's first line, none
	# below another's foot (HFlowContainer wraps a row wider than the bar).
	var first: Rect2 = shown[0].get_global_rect()
	for control: Control in shown:
		var at: Rect2 = control.get_global_rect()
		if at.position.y >= first.end.y - 1.0 or at.get_center().y > bar_rect.end.y:
			wrong.append("%s on a second line (y %d)" % [control.name, roundi(at.position.y)])
		if at.position.x < -0.5 or at.end.x > window.size.x + 0.5:
			wrong.append("%s outside the window (%d..%d)" % [control.name, roundi(at.position.x), roundi(at.end.x)])
	# None over another: the row's controls, and the tabs' own parts.
	var parts: Array[Control] = []
	for control: Control in shown:
		if control == _bar.tabs:
			parts.append_array(_strip_parts())
		elif control.name != &"" and not control is CenterContainer:
			parts.append(control)
		else:
			for inner: Node in control.get_children():
				if inner is Control and (inner as Control).is_visible_in_tree():
					parts.append(inner as Control)
	for i: int in parts.size():
		for j: int in range(i + 1, parts.size()):
			var both: Rect2 = parts[i].get_global_rect().intersection(parts[j].get_global_rect())
			if both.size.x > 1.0 and both.size.y > 1.0:
				wrong.append("%s over %s" % [parts[i].name, parts[j].name])
	# Share and the account, always whole and on the bar.
	for must: Control in [_bar.share_button, _bar.account_button()]:
		if not must.is_visible_in_tree():
			wrong.append("%s not shown" % must.name)
		elif must.size.x < must.get_combined_minimum_size().x - 0.5:
			wrong.append("%s cut" % must.name)
	# The tabs: each on the strip given its fair least or whole (the room its
	# words are cut to, DocTab._most; the cut words themselves end at a whole
	# letter within it, "A smal…" in 56); one in ⌄ only once the search is its
	# picture alone.
	var strip: Dictionary = _strip()
	for tab: Dictionary in strip["tabs"]:
		if not bool(tab["shown"]) and float(tab["given"]) + 0.5 < minf(float(tab["natural"]), _fair):
			wrong.append("\"%s\" given %d units of words" % [tab["title"], roundi(float(tab["given"]))])
	var finder: String = "icon" if _bar.finder.text.is_empty() else _bar.finder.text
	if int(strip["folded"]) > 0 and finder != "icon":
		wrong.append("%d tab%s in ⌄ while the search is \"%s\"" % [strip["folded"],
			"" if int(strip["folded"]) == 1 else "s", finder])
	# The menus' words fold into one Menu before fewer than two tabs stand
	# whole, and only after the search is its picture (the lead, 12-11).
	var folds_now: PackedStringArray = _folds()
	var claim: String = _tabs_claim(strip)
	if not claim.is_empty():
		wrong.append(claim)
	var own: Variant = _bar.get("_own_folds")
	if own is Dictionary and folds_now.has("menus_one") and not (own as Dictionary).has(&"menus_one") \
			and finder != "icon":
		wrong.append("the menus fold for the tabs while the search is \"%s\"" % finder)
	var chip: String = _bar.claude_tab_words()
	var chip_said: String = "-" if chip.is_empty() else _chip_state()
	# The chip: its dot at every width while it is on (whoever has Claude
	# acting on their model always sees it, the lead, 12-11), and its words
	# the first thing to give way: shown only with no tab in ⌄ and the search
	# giving the tabs nothing.
	if chip_on and chip.is_empty():
		wrong.append("the chip was not shown")
	elif chip_on and chip_said not in ["words", "dot"]:
		wrong.append("the chip's dot is gone")
	if chip_said == "words" and (int(strip["folded"]) > 0 or int(_bar.get("_finder_gives")) > 0):
		wrong.append("the chip keeps its words while %s" % ("a tab is in ⌄" if int(strip["folded"]) > 0
			else "the search gives the tabs room"))
	var cells: PackedStringArray = []
	for tab: Dictionary in strip["tabs"]:
		cells.append(("[%s]" if bool(tab["shown"]) else "%s") % tab["drawn"])
	var line: String = "%s: %s%s | search %s, chip %s, share %s, folds [%s]" % [label, " ".join(cells),
		" ⌄%d" % strip["folded"] if int(strip["folded"]) > 0 else "", finder, chip_said,
		"icon" if _bar.share_button.text.is_empty() else "words", ",".join(_folds())]
	_check(wrong.is_empty(), line + ("" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 5))))


## The tabs' claim on the menus: "" while two tabs or more stand whole, or
## the menus are one Menu, or there is one tab; else what is wrong.
func _tabs_claim(strip: Dictionary) -> String:
	var whole_tabs: int = 0
	for tab: Dictionary in strip["tabs"]:
		if bool(tab["shown"]) or float(tab["given"]) + 0.5 >= float(tab["natural"]):
			whole_tabs += 1
	var tab_count: int = (strip["tabs"] as Array).size() + int(strip["folded"])
	if tab_count >= 2 and whole_tabs < 2 and not _folds().has("menus_one"):
		return "%d whole tab%s while the menus keep their words" % [whole_tabs, "" if whole_tabs == 1 else "s"]
	return ""


## The strip's tabs as they stand: {tabs: [{title, drawn, shown, words,
## natural}], folded}.
func _strip() -> Dictionary:
	var out: Array = []
	var folded: int = 0
	for tab: Control in _bar.tabs.get("_tabs"):
		if not tab.visible:
			folded += 1
			continue
		var shown: bool = bool(tab.get("shown"))
		var words: Control = tab.get("_words")
		out.append({"title": str(tab.get("title")), "shown": shown,
			"drawn": _bar.model_name() if shown else str(tab.call("cut")),
			"words": words.custom_minimum_size.x if words != null else 0.0,
			"natural": float(tab.call("natural_words")), "given": float(tab.get("_most"))})
	return {"tabs": out, "folded": folded}


## The strip's own controls in sight: each tab, ⌄ and +.
func _strip_parts() -> Array[Control]:
	var out: Array[Control] = []
	for tab: Control in _bar.tabs.get("_tabs"):
		if tab.is_visible_in_tree():
			out.append(tab)
	for name: String in ["doc_more", "doc_new"]:
		var part: Control = _bar.tabs.find_child(name, false, false) as Control
		if part != null and part.is_visible_in_tree():
			out.append(part)
	return out


## How much of the chip shows: "words" (and its dot), "dot", or "none".
func _chip_state() -> String:
	var words: Control = _bar.get("_claude_words")
	var dot: Control = _bar.get("_claude_dot")
	if words != null and words.is_visible_in_tree():
		return "words"
	return "dot" if dot != null and dot.is_visible_in_tree() else "none"


func _folds() -> PackedStringArray:
	var folds: Script = load("res://src/ui/studio/folds.gd")
	var out: PackedStringArray = []
	for row: Array in folds.get("TABLE"):
		if row[1] == &"app" and bool(folds.call("on", row[0])):
			out.append(str(row[0]))
	return out


## The chip as a person meets it: Claude reaches the tab ("Tab k7qd"), and
## then a chat starts working in it, the words growing while the chip shows.
## That growth refitted nothing on pre261, and the account wrapped (shots438).
func _chip(on: bool) -> void:
	if on:
		if _bar.claude_tab_words().is_empty():
			_bar.show_claude_tab(["Tab k7qd", Color(0.55, 0.57, 0.6), "Your AI knows this tab as k7qd."])
			await _settle()
		_bar.show_claude_tab([CHIP, Color(0.35, 0.8, 0.45), "A Claude chat is working in this tab."])
	else:
		_bar.show_claude_tab(["", Color.TRANSPARENT, ""])


## Signed in as a person with a face and a count on the bell, or nobody.
func _sign(signed: bool) -> void:
	_bar.show_account("appbar.probe@brickworks.test" if signed else "")
	_bar.show_person({"handle": "yara", "name": "Yara"} if signed else null)
	_bar.show_feed_count(3 if signed else 0)


## At 1536 with three tabs, Lighthouse shown: every control on the row and
## the strip's parts, their least widths; then the tabs' × and + drawn as the
## glyphs they were on 12-09 (before uxaudit6 #9 made them pictures), to see
## whether the room those took is what put Tree into ⌄.
func _diagnose() -> void:
	root.size = Vector2i(1536, TALL)
	await _settle()
	var row: Container = _bar.brand.get_parent() as Container
	print("  diag 1536: row %d across, bar %d, needs %d" % [roundi(row.size.x), roundi(_bar.size.x),
		roundi(float(_bar.call("row_needs")))])
	var total: float = 0.0
	for child: Node in row.get_children():
		var control := child as Control
		if control == null or not control.is_visible_in_tree():
			continue
		total += control.size.x
		print("    %-14s least %4d  laid %4d  at %4d" % [control.name, roundi(control.get_combined_minimum_size().x),
			roundi(control.size.x), roundi(control.get_global_rect().position.x)])
	print("    (sum laid %d)" % roundi(total))
	for tab: Control in _bar.tabs.get("_tabs"):
		var close: Button = tab.get("close")
		print("    tab %-12s least %4d  laid %4d  close %d  natural %d  shown %s visible %s" % [tab.get("title"),
			roundi(tab.get_combined_minimum_size().x), roundi(tab.size.x), roundi(close.get_combined_minimum_size().x),
			roundi(float(tab.call("natural_width"))), tab.get("shown"), tab.visible])
	var new_button: Button = _bar.tabs.find_child("doc_new", false, false) as Button
	print("    + least %d, the tabs' room %d" % [roundi(new_button.get_combined_minimum_size().x),
		roundi(float(_bar.tabs.call("room")))])
	print("  diag: %s" % _strip_words())
	# As 12-09 drew them: × and + as words.
	for tab: Control in _bar.tabs.get("_tabs"):
		var close: Button = tab.get("close")
		close.icon = null
		close.text = "×"
		tab.call("update_minimum_size")
	new_button.icon = null
	new_button.text = "+"
	await _settle()
	for tab: Control in _bar.tabs.get("_tabs"):
		print("    as glyphs: tab %-12s least %4d  close %d" % [tab.get("title"),
			roundi(tab.get_combined_minimum_size().x), roundi((tab.get("close") as Button).get_combined_minimum_size().x)])
	print("    as glyphs: + least %d, the tabs' room %d" % [roundi(new_button.get_combined_minimum_size().x),
		roundi(float(_bar.tabs.call("room")))])
	print("  diag as 12-09's glyphs: %s" % _strip_words())
	for tab: Control in _bar.tabs.get("_tabs"):
		var close: Button = tab.get("close")
		close.text = ""
		Icons.glyph_button(close, "close", "Close this model")
	Icons.glyph_button(new_button, "plus", "New tab", 14.0)
	await _settle()


## The widths the fold table works out for the search and Share (ModelBar's
## _wide_with, _finder_wide) are the ones they are laid out at: the table
## decides from them, and one a few units short lets the row wrap.
func _worked_out() -> void:
	if not _bar.has_method("_wide_with"):
		return
	var share: Button = _bar.share_button
	var finder: Button = _bar.finder
	var share_said: float = float(_bar.call("_wide_with", share, share.text))
	var step: int = maxi(int(_bar.call("_finder_step")), int(_bar.get("_finder_gives")))
	var finder_said: float = float(_bar.call("_finder_wide", step))
	_check(absf(share_said - share.get_combined_minimum_size().x) <= 1.0
		and absf(finder_said - finder.get_combined_minimum_size().x) <= 1.0,
		"worked-out widths are the laid-out ones: Share %d (laid %d), the search at step %d %d (laid %d)" % [
		roundi(share_said), roundi(share.get_combined_minimum_size().x), step, roundi(finder_said),
		roundi(finder.get_combined_minimum_size().x)])


func _strip_words() -> String:
	var strip: Dictionary = _strip()
	var cells: PackedStringArray = []
	for tab: Dictionary in strip["tabs"]:
		cells.append(("[%s]" if bool(tab["shown"]) else "%s") % tab["drawn"])
	return " ".join(cells) + (" ⌄%d" % strip["folded"] if int(strip["folded"]) > 0 else "")


## Opened as File › Open opens one (doctabs_probe): in place of an untouched
## Untitled, else in a new tab of its own.
func _open(n: int) -> void:
	var path: String = MODELS + "appbar_%d.ldr" % n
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


## A few bricks titled [param title]: what a tab shows is the model's title.
static func _model(title: String, n: int) -> String:
	return "0 %s\n0 Name: appbar_%d.ldr\n0 Author: appbar_probe\n" % [title, n] \
		+ "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 1 80 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n"


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The bar settled: its fits stopped for a few frames.
func _settle() -> void:
	await _frames(4)
	var still: int = 0
	var was: int = _bar.fits
	for _n: int in 240:
		await process_frame
		if _bar.fits == was:
			still += 1
			if still >= 6:
				break
		else:
			still = 0
			was = _bar.fits
	await _frames(2)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## The window as it is now, as DIR/[param called].png.
func _shot(called: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null:
		return
	var path: String = ProjectSettings.globalize_path(_out.path_join(called + ".png"))
	if image.save_png(path) == OK:
		print("  picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if ok:
		_passes += 1
	else:
		_failures += 1
