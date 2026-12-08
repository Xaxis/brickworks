## Simple on a short window keeps the model the biggest thing on the screen
## with a set's steps up and a notice showing (simpleshort, 2026-12-03).
##
##   godot --path . --resolution 844x390 --script src/dev/simpleshort_probe.gd
##   tools/probe.sh simpleshort_probe                          a phone on its side, as above
##   PROBE_SIZE=667x375 tools/probe.sh simpleshort_probe       a small phone on its side
##   PROBE_SIZE=390x844 tools/probe.sh simpleshort_probe       held upright (uprightfit)
##   PROBE_SIZE=375x667 tools/probe.sh simpleshort_probe -- --langs=en,de,fr,es
##
## Held upright (uprightfit, 2026-12-03) the same bar holds: the model keeps
## half the height between the header and the tray, the step bar is one line,
## a notice is a line of its words, Simple's line lies over nothing, and Save,
## Share and Fit stand under the header, or over the model's top under the
## bar where their row would leave the model under half.
##
## On a phone on its side Simple's row of Save, Share and Fit, a set's step
## bar of strip, parts, words and five buttons, and the line of what Simple
## leaves alone covered most of the model: a sliver of 346-2's house showed
## at 844 x 390 (sharetap2's pictures). Here, with a stand-in library
## (tools/web/serve.py on --serve-port, 13990 unless named) answering
## omr-346-2, opened in Simple as Make your own version opens it, at each
## interface size of --sizes (100,115,130,150 unless named) in turn:
##   - with its step bar up and Simple's line saying what it leaves alone,
##     and then with a notice in the strip too: the share of the model's
##     view (under the header, beside or over the tray) that nothing covers,
##     and the tallest band of it whose middle half nothing crosses ("the
##     model's height"); printed as "share ..." lines either way, and on a
##     short window (under SHORT_DOWN points) the band is at least half the
##     view's height;
##   - every one of Save, Share, Fit, Undo, Redo, the five step buttons and
##     the step strip is shown, inside the window, a fingertip (44 points)
##     each way, and over none of the others; the line and the notice over
##     none of them;
##   - held upright the layout is the one it was: Save, Share and Fit under
##     the header, the bar of strip, parts, words and five.
## Pictures in --pictures=DIR (shots/simpleshort/ unless named), the window
## as it is: WxH_S_line.png and WxH_S_notice.png. Exits non-zero when a check
## fails.
extends SceneTree

const SET_ID := "omr-346-2"
const WATCHDOG := 900.0
## A window shorter than this, in points, is a short one (a phone on its
## side at any interface size).
const SHORT_DOWN := 500.0
const NOTICE := "The model you were working on could not be opened, so it was kept as it was: " \
	+ "it is in Files, Recovered, under its own name."

var _failures: int = 0
var _size: String = ""
var _layout: String = "desktop"
var _pictures: String = "res://shots/simpleshort/"
var _port: int = 13990
var _server: int = 0
var _sizes: Array[float] = [1.0, 1.15, 1.3, 1.5]
## The languages each size is laid out in (--langs=en,de,fr,es), English alone
## unless named; pictures of another language end _xx.
var _langs: Array[String] = ["en"]
var _lang: String = "en"
var _main: Node
var _simple: Control
var _steps: StepsBar
var _store: ModelStore
var _world: BrickWorld


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


## What makes [param bar] as wide as it is, for a FAIL's words: its own least
## width and margins, then each shown control inside it three deep and its
## least width, widest first.
func _widest(bar: Control) -> String:
	if bar == null:
		return "no bar"
	var found: Array = []
	var walk: Array = [[bar, 0]]
	while not walk.is_empty():
		var at: Array = walk.pop_back()
		for child: Node in (at[0] as Node).get_children():
			var control := child as Control
			if control == null or not control.visible or control.top_level:
				continue
			found.append([control.get_combined_minimum_size().x, "%s/%s" % [control.get_parent().name, control.name]])
			if int(at[1]) < 2:
				walk.append([control, int(at[1]) + 1])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var said: PackedStringArray = ["bar least %.1f, sides %.1f" % [bar.get_combined_minimum_size().x,
		bar.get_theme_stylebox("panel").get_minimum_size().x]]
	for item: Array in found.slice(0, 6):
		said.append("%s %.1f" % [item[1], float(item[0])])
	return ", ".join(said)


## A tap at [param at] (the window's units) through the window, a press and
## a release: whatever is on top there takes it, as a finger's would.
func _tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		root.push_input(press, true)
		await process_frame


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("simpleshort_probe: needs a window")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
		elif argument.begins_with("--serve-port="):
			_port = int(argument.trim_prefix("--serve-port="))
		elif argument.begins_with("--sizes="):
			_sizes.clear()
			for one: String in argument.trim_prefix("--sizes=").split(",", false):
				_sizes.append(float(one) / 100.0)
		elif argument.begins_with("--langs="):
			_langs.clear()
			for one: String in argument.trim_prefix("--langs=").split(",", false):
				_langs.append(one)
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("simpleshort_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		_stop_server()
		quit(1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	if mini(window.x, window.y) < int(Phone.NARROW):
		_layout = "phone"
	elif window.x < 1000 or window.y > window.x:
		_layout = "tablet"
	Phone._on = 0 if _layout == "desktop" else 1
	Phone._wide = _layout == "tablet"
	_start_server()
	await create_timer(1.5).timeout
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	if _main.get("_shell") == null:
		print("simpleshort_probe: SKIPPED, the window did not come up")
		_stop_server()
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _layout == "phone":
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
	await _scaled(_sizes[0])
	_store = _main.get("_store")
	_store.keeps = false
	_steps = _main.get("_steps")
	_world = _main.get("_world")
	print("simpleshort_probe: a %s window, laid out for a %s" % [_size, _layout])
	if await _opened():
		for lang: String in _langs:
			_lang = lang
			Language.apply(lang)
			await _frames(30)
			for size: float in _sizes:
				await _one(size)
		Language.apply("en")
	_stop_server()
	print("\nsimpleshort_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


## The interface at [param size] (Settings, Interface size), the window
## scaled as a phone's browser scales it.
func _scaled(size: float) -> void:
	ShellPrefs.put("interface_size", size)
	if _layout == "phone":
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, size, true)
	else:
		_main.call("_match_screen_density")
	await _frames(40)


func _opened() -> bool:
	if not _check("Simple chosen in the header", bool(_main.call("use_controls", &"simple"))):
		return false
	await _frames(30)
	_simple = _main.get("_simple")
	if not _check("Simple's layer is up", _simple != null and _simple.is_visible_in_tree()):
		return false
	_main.set("_from_library", SET_ID)
	_main.set("_from_library_build", false)
	await _main.call("_maybe_open_library")
	if not _check("346-2 opened in Simple as Make your own version opens it (%d parts, credited to %s)"
			% [_world.brick_count(), _store.credit.get("by", "nobody")],
			_world.brick_count() > 100 and not _store.credit.is_empty()):
		return false
	var slot: Control = _simple.get("steps_slot")
	var up: bool = await _until(func() -> bool:
		return _steps.is_playing_back() and not _steps.is_starting() and _steps.get_parent() == slot \
			and slot.size.y > 0.0, 1200)
	if not _check("its step bar came up in Simple", up):
		return false
	await _frames(60)
	return true


## One interface size: the line, then the line and a notice.
func _one(size: float) -> void:
	await _scaled(size)
	var tag: String = "%d" % roundi(size * 100.0) + ("" if _lang == "en" else "_" + _lang)
	var window: Rect2 = root.get_visible_rect()
	var pt: float = _pt()
	var short: bool = window.size.y * pt < SHORT_DOWN
	# A phone's either way round: held upright the bar holds too (uprightfit).
	var phone: bool = _layout == "phone"
	var upright: bool = phone and window.size.y > window.size.x
	print("\n  -- %s at %s%%: %dx%d points, %s%s" % [_size, tag, roundi(window.size.x * pt),
		roundi(window.size.y * pt), "short" if short else "not short", ", upright" if upright else ""])
	_check("%s%%: the step bar still up" % tag, _steps.is_playing_back() and _steps.is_visible_in_tree())
	# Simple's line saying what it leaves alone, as it says it on opening a set.
	_simple.call("_say", _simple.atr("Simple leaves %d parts as they are (in sub-assemblies, locked, tilted or bendy): "
		+ "Full changes them") % 165, 600000)
	await _frames(30)
	_measure("%s%% line" % tag, phone)
	await _pic("%s_line" % tag)
	# Read so that a build from before uprightfit lays out and is measured too.
	var given: int = int(_simple.get("_colours_given")) if _simple.get("_colours_given") != null else 0
	print("  layout: Save, Share and Fit %s; the step bar %s; the tray %s%s%s" % [
		"in the header" if bool(_simple.get("_in_header")) else ("over the model's top, under the bar"
			if bool(_simple.get("_row_under")) else "under the header"),
		"one line" if bool(_steps.bar_state().get("one_line", false)) else "of rows",
		"down the side" if bool(_simple.get("_side")) else "along the foot",
		(", its colours folded" if bool(_simple.get("_colours_folded"))
			else (", its colours on %d row(s) fewer" % given if given > 0 else "")),
		("; Undo and Redo a fingertip" + (", a notice's line beside them" if _simple.get("_line_beside") == true
			else ", a notice's line under the bar and the row under it while one shows"))
			if _simple.get("_tight") == true else ""])
	if short and not upright:
		_check("%s%%: Save, Share and Fit in the header's row" % tag, bool(_simple.get("_in_header")))
		_check("%s%%: the tray down the side" % tag, bool(_simple.get("_side")))
	if phone:
		_check("%s%%: the step bar one line" % tag, bool(_steps.bar_state().get("one_line", false)))
	if bool(_steps.bar_state().get("parts_in_more", false)):
		await _parts_from_more(tag)
	var notice: Control = _main.get("_restore_notice")
	var told: Dictionary = _laid()
	notice.call("tell", NOTICE)
	print("  (%s%%: the notice's coming, frame by frame: %s)" % [tag, _moves_said(await _watch(30, told))])
	_measure("%s%% notice" % tag, phone)
	await _pic("%s_notice" % tag)
	# Folded to its line, a tap opens the whole notice, its Got it a
	# fingertip inside the window (no control lost).
	var line: Button = _simple.get("_notice_line") as Button
	if phone:
		# Folded, the line says the notice's title, whole: never the first
		# words of its sentence cut where the room ends ("The m" beside Undo
		# and Redo at 375 x 667 and 150%: noticeline).
		var title: String = str(notice.get("title"))
		var said: String = line.atr(line.text) if line != null else "none"
		_check("%s%%: the notice a line of its title, whole (%s: %s)" % [tag, said,
			_room_words(line, line.text) if line != null else "no line"],
			line != null and line.is_visible_in_tree() and line.text == title and _fits(line, line.text))
		# Every notice's title, in the language shown, whole on this line as it
		# is laid at this size; translated where the language is not English.
		var cut: Array[String] = []
		var untold: Array[String] = []
		for one: String in _titles():
			if line != null and not _fits(line, one):
				cut.append("%s (%s)" % [line.atr(one), _room_words(line, one)])
			if _lang != "en" and Language.says(one).is_empty():
				untold.append(one)
		_check("%s%%: every notice's title (%d) whole on its line%s" % [tag, _titles().size(),
			": " + "; ".join(cut) if not cut.is_empty() else ""], not _titles().is_empty() and cut.is_empty())
		if _lang != "en":
			_check("%s%%: every notice's title said in %s%s" % [tag, _lang,
				" (not: " + ", ".join(untold) + ")" if not untold.is_empty() else ""], untold.is_empty())
		# Each shown note of the strip carries its title (SimpleLayer.NOTICE_TITLE).
		var bare: Array[String] = []
		for note: Node in (_main.get("_notices") as Control).get_child(0).get_children():
			# The strip holds more than notes (its timers): only a note has a title.
			if note is Control and (note as Control).visible and SimpleLayer.notice_title(note as Control).is_empty():
				bare.append(str(note.name))
		_check("%s%%: every notice shown carries a title%s" % [tag,
			" (not: " + ", ".join(bare) + ")" if not bare.is_empty() else ""], bare.is_empty())
	if line != null and line.is_visible_in_tree():
		# Opened, laid once: where its first drawn frame shows it, and what its
		# opening moved, is where it stays. Laid again lower a frame on, Got it
		# came where Report this (130%) and Fit (150%) had just been drawn, and
		# a tap on it went to them (uprightfit, 390 x 844).
		var closed: Dictionary = _laid()
		line.pressed.emit()
		await RenderingServer.frame_post_draw
		var first: Dictionary = _laid()
		print("  (%s%%: the notice's opening, as first drawn: %s)" % [tag, _moves_said(_moves(closed, first, true))])
		var again: Array[String] = await _watch(30, first)
		_check("%s%%: the opened notice is not laid again after its first frame (%s)" % [tag,
			_moves_said(again)], again.is_empty())
		# What the layer holds as moved a moment ago, for the press's rule: the
		# notice's buttons came into view, from no place (before uprightfit2,
		# Report this from where the strip last sorted it, never drawn).
		var moved_now: Dictionary = _simple.get("_moved")
		var from_unseen: Array[String] = []
		for id: int in moved_now:
			var was: Object = instance_from_id(id)
			if not was is Control or not ((was as Control).name == &"simple_fit"
					or (_main.get("_notices") as Node).is_ancestor_of(was)):
				continue
			var from: Rect2 = (moved_now[id] as Dictionary)["from"]
			print("  (%s%%: noted as moved: %s from %s, its new place drawn at %s, now %d)" % [tag,
				str((was as Node).name), _rect_words(from), str((moved_now[id] as Dictionary)["shown"]),
				Time.get_ticks_msec()])
			if (_main.get("_notices") as Node).is_ancestor_of(was) and from.has_area():
				from_unseen.append("%s from %s" % [str((was as Node).name), _rect_words(from)])
		_check("%s%%: the opened notice's buttons came into view, noted from no place never drawn (%s)" % [tag,
			_moves_said(from_unseen)], from_unseen.is_empty())
		var got: Control = notice.get("_close") as Control
		var rect: Rect2 = _shown_rect(got)
		var pt_now: float = _pt()
		# Opened, the whole notice in the window (over the tray a moment: the
		# person asked for it), Got it a fingertip in it.
		var strip: Rect2 = _shown_rect(_main.get("_notices"))
		_check("%s%%: its line opens the notice, whole in the window, Got it a fingertip in it (Got it %s; the notice %s)"
			% [tag, str(rect), str(strip)],
			rect.has_area() and root.get_visible_rect().grow(0.5).encloses(rect)
			and rect.size.y * pt_now >= Phone.TARGET - 0.5 and strip.has_area()
			and root.get_visible_rect().grow(0.5).encloses(strip))
		# Opened, still under the header: what stands in it stays a finger's.
		var heads: Array[String] = _over_header({})
		_check("%s%%: opened, the notice and Simple's own clear of the header (%s)" % [tag,
			"; ".join(heads) if not heads.is_empty() else "all"], heads.is_empty())
		await _pic("%s_opened" % tag)
		# A finger on Got it, through the window: what is drawn over it (the
		# tray) would take the tap.
		if rect.has_area():
			# What a press there would be taken for: a control laid there a
			# moment ago and moved (SimpleLayer.routed_press) takes it.
			var moved: Dictionary = _simple.get("_moved")
			for id: int in moved:
				var from: Rect2 = (moved[id] as Dictionary)["from"]
				if from.has_point(rect.get_center()):
					var was: Object = instance_from_id(id)
					print("  (%s%%: moved from under Got it's middle: %s from %s, shown %s, now %d)" % [tag,
						str((was as Node).name) if was is Node else "?", str(from),
						str((moved[id] as Dictionary)["shown"]), Time.get_ticks_msec()])
			var aimed: Object = _simple.call("_aimed_at", rect.get_center(), Time.get_ticks_msec())
			_check("%s%%: a press on Got it is Got it's (not given to a control laid there a moment before: %s)"
				% [tag, str((aimed as Node).name) if aimed is Node else "none"], aimed == null)
			await _tap_at(rect.get_center())
			await _frames(10)
			if line.is_visible_in_tree() or _shown_rect(_main.get("_notices")).has_area():
				print("  (%s%%: after the tap: the line %s, the notices %s, Got it %s)" % [tag,
					str(line.is_visible_in_tree()), str(_shown_rect(_main.get("_notices"))), str(_shown_rect(got))])
		_check("%s%%: a tap on Got it takes the notice and its line away" % tag, not line.is_visible_in_tree()
			and not _shown_rect(_main.get("_notices")).has_area())
	notice.call("dismiss")
	await _frames(10)
	_simple.call("_say", "", 0)
	await _frames(20)


## Parts folded into More's sheet (a line too narrow for four signs a
## fingertip each beside the step's number): in the sheet, a fingertip,
## turning the step's parts on from there and off again, the sheet put away.
func _parts_from_more(tag: String) -> void:
	var named: Dictionary = _steps.controls_by_name()
	var in_more: Button = named.get("steps_parts_in_more") as Button
	_steps.open_more()
	await _frames(10)
	var rect: Rect2 = _shown_rect(in_more)
	var pt: float = _pt()
	_check("%s%%: Parts in More's sheet, a fingertip (%s)" % [tag, str(rect)], rect.has_area()
		and rect.size.y * pt >= Phone.TARGET - 0.5 and root.get_visible_rect().grow(0.5).encloses(rect))
	if not rect.has_area():
		return
	var closed: Dictionary = _laid()
	in_more.button_pressed = true
	await _frames(10)
	# The sheet (a BwSheet) eases out over its closing time before it goes.
	await create_timer(0.3).timeout
	print("  (%s%%: the step's parts shown moved: %s)" % [tag, _moves_said(_moves(closed, _laid(), false))])
	var strip: Control = named.get("steps_strip") as Control
	_check("%s%%: Parts from More shows the step's parts, the sheet put away" % tag,
		bool(_steps.get("_parts_on_short")) and strip != null and strip.is_visible_in_tree()
		and not in_more.is_visible_in_tree())
	# Opened again once the last has gone: one sheet at a time.
	_steps.open_more()
	await _frames(10)
	in_more.button_pressed = false
	await _frames(10)
	await create_timer(0.3).timeout
	_check("%s%%: and from More again puts them away" % tag, not bool(_steps.get("_parts_on_short"))
		and (strip == null or not strip.is_visible_in_tree()))


## The model's view, what covers it, and the controls' reach.
func _measure(tag: String, short: bool) -> void:
	var window: Rect2 = root.get_visible_rect()
	var pt: float = _pt()
	var room: Vector2 = window.size
	var top: float = float(_simple.call("_header_foot"))
	var right: float = float(_simple.call("_model_right", room))
	var foot: float = float(_simple.call("_model_foot", room))
	var view := Rect2(0.0, top, right, foot - top)
	var panels: Array[Rect2] = []
	var said: Array[String] = []
	var bar: Rect2 = _shown_rect(_steps)
	if bar.has_area():
		panels.append(bar)
		said.append("bar %d pt" % roundi(bar.size.y * pt))
	var notices: Control = _main.get("_notices")
	var strip: Rect2 = _shown_rect(notices)
	if strip.has_area():
		panels.append(strip)
		said.append("notices %d pt" % roundi(strip.size.y * pt))
	# A short window's notice folded to a line of its words (simpleshort).
	var folded: Rect2 = _shown_rect(_simple.get("_notice_line"))
	if folded.has_area():
		panels.append(folded)
		said.append("notice line %d pt" % roundi(folded.size.y * pt))
	var pill: Rect2 = _shown_rect(_simple.get("_pill"))
	if pill.has_area():
		panels.append(pill)
		said.append("line %d pt" % roundi(pill.size.y * pt))
	var buttons: Array[Rect2] = []
	for name: String in ["_save", "_share", "_fit", "_undo", "_redo"]:
		var rect: Rect2 = _shown_rect(_simple.get(name))
		if rect.has_area():
			buttons.append(rect)
	var step: float = 2.0 / pt
	var seen: int = 0
	var all: int = 0
	var run: float = 0.0
	var tallest: float = 0.0
	var y: float = view.position.y + step * 0.5
	while y < view.end.y:
		var row_clear: bool = true
		var x: float = view.position.x + step * 0.5
		while x < view.end.x:
			var at := Vector2(x, y)
			var covered: bool = false
			for rect: Rect2 in panels + buttons:
				if rect.has_point(at):
					covered = true
					break
			all += 1
			if not covered:
				seen += 1
			var middle: bool = x >= view.position.x + view.size.x * 0.25 and x <= view.end.x - view.size.x * 0.25
			if covered and middle and _in_any(at, panels):
				row_clear = false
			x += step
		if row_clear:
			run += step
			tallest = maxf(tallest, run)
		else:
			run = 0.0
		y += step
	var area: float = float(seen) / maxf(float(all), 1.0)
	var height: float = tallest / maxf(view.size.y, 0.001)
	print("  share %s %s: area %d%%, height %d%% (the view %dx%d pt; %s)" % [_size, tag, roundi(area * 100.0),
		roundi(height * 100.0), roundi(view.size.x * pt), roundi(view.size.y * pt), ", ".join(said)])
	if short:
		_check("%s: the model keeps at least half the view's height (%d%%)" % [tag, roundi(height * 100.0)],
			height >= 0.5)
	_reach(tag, panels)


static func _in_any(at: Vector2, rects: Array[Rect2]) -> bool:
	for rect: Rect2 in rects:
		if rect.has_point(at):
			return true
	return false


## Every control a person needs shown, inside the window, a fingertip each
## way, over none of the others, and neither the line nor the notice over
## any of them.
func _reach(tag: String, panels: Array[Rect2]) -> void:
	var window: Rect2 = root.get_visible_rect().grow(0.5)
	var pt: float = _pt()
	var named: Dictionary = {}
	# On a touch screen since uxfixA (uxaudit3, item 9) Save, Share, Fit, Undo
	# and Redo are the top bar's, never over the model: the bar's Undo and its
	# one Share asked for below, Redo and Fit where the bar has room.
	var on_bar: bool = bool(_simple.call("_bar_owns"))
	for name: String in ([] if on_bar else ["_save", "_share", "_fit", "_undo", "_redo"]):
		named[name.trim_prefix("_")] = _simple.get(name)
	var bar: Dictionary = _steps.controls_by_name()
	# Parts in More's sheet where a short window's line has no room for it
	# (its own check, _parts_in_more).
	var parts_in_more: bool = bool(_steps.bar_state().get("parts_in_more", false))
	for name: String in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"]:
		if name == "steps_parts" and parts_in_more:
			print("  (%s: Parts in More's sheet)" % tag)
			continue
		named[name] = bar.get(name)
	var problems: Array[String] = []
	if on_bar:
		for name: String in ["undo", "share"]:
			var on: Control = _simple.call("button", name) as Control
			if on == null or not on.is_visible_in_tree() or not str(on.name).begins_with("phone_") \
					or not window.encloses(on.get_global_rect()):
				problems.append("the top bar's %s not shown" % name)
	# The bar, its five, the line and the notices in the model's room: none
	# under the tray beside it (at 667 x 375 and 150% More was).
	var right: float = float(_simple.call("_model_right", root.get_visible_rect().size)) + 0.5
	for over: Array in [["the step bar", _shown_rect(_steps)], ["the line", _shown_rect(_simple.get("_pill"))],
			["the notices", _shown_rect(_main.get("_notices"))],
			["the notice line", _shown_rect(_simple.get("_notice_line"))]]:
		if (over[1] as Rect2).has_area() and (over[1] as Rect2).end.x > right:
			problems.append("%s under the tray (to %.1f of %.1f%s)" % [over[0], (over[1] as Rect2).end.x,
				right - 0.5, "; " + _widest(_steps) if over[0] == "the step bar" else ""])
	for name: String in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"]:
		var rect: Rect2 = _shown_rect(bar.get(name))
		if rect.has_area() and rect.end.x > right:
			problems.append("%s under the tray" % name)
	var rects: Dictionary = {}
	for name: String in named:
		var control: Control = named[name] as Control
		if control == null or not control.is_visible_in_tree():
			problems.append("%s not shown" % name)
			continue
		var rect: Rect2 = control.get_global_rect()
		rects[name] = rect
		if not window.encloses(rect):
			problems.append("%s out of the window (%s)" % [name, str(rect)])
		if rect.size.x * pt < Phone.TARGET - 0.5 or rect.size.y * pt < Phone.TARGET - 0.5:
			problems.append("%s %dx%d pt" % [name, roundi(rect.size.x * pt), roundi(rect.size.y * pt)])
	var names: Array = rects.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			if (rects[names[i]] as Rect2).grow(-0.5).intersects((rects[names[j]] as Rect2).grow(-0.5)):
				problems.append("%s over %s" % [names[i], names[j]])
	# The row of steps a finger drags along: shown, a fingertip tall; or, on a
	# short window's one line too narrow for it, folded into the step's
	# number, which opens every step (Go to a step).
	var row: Control = _steps.get("_row") as Control
	if bool(_steps.get("_row_folded")):
		print("  (%s: the row of steps folded into the step's number)" % tag)
	elif row == null or not row.is_visible_in_tree():
		problems.append("the row of steps not shown")
	elif row.get_global_rect().size.y * pt < Phone.TARGET - 0.5:
		problems.append("the row of steps %d pt tall" % roundi(row.get_global_rect().size.y * pt))
	# The line and the notices: over none of the buttons, and not on the bar.
	var bar_rect: Rect2 = _shown_rect(_steps)
	for over: Array in [["the line", _shown_rect(_simple.get("_pill"))],
			["the notices", _shown_rect(_main.get("_notices"))],
			["the notice line", _shown_rect(_simple.get("_notice_line"))]]:
		var rect: Rect2 = over[1]
		if not rect.has_area():
			continue
		for name: String in rects:
			if rect.grow(-0.5).intersects((rects[name] as Rect2).grow(-0.5)):
				problems.append("%s over %s" % [over[0], name])
		if bar_rect.has_area() and rect.grow(-0.5).intersects(bar_rect.grow(-0.5)):
			problems.append("%s on the step bar" % over[0])
	problems.append_array(_over_header(rects))
	_check("%s: every control shown, in the window, a fingertip each way, none over another (%s)"
		% [tag, "; ".join(problems) if not problems.is_empty() else "all"], problems.is_empty())


## What stands over the header's own (its logo, Simple | Full, Menu): at
## 375 x 667 and 150% a layout that ran away put Save over the logo and Share
## over Simple | Full (uprightfit, v2). Save, Share and Fit may stand in the
## header's row only inside the room it leaves them
## (PhoneShell.header_room); nothing else of Simple's is over the header.
func _over_header(rects: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var shell: Node = _main.get("_phone") as Node
	if shell == null:
		return found
	var head: Rect2 = _shown_rect(shell.get("_top"))
	if not head.has_area():
		return found
	var room: Rect2 = shell.call("header_room")
	var in_header: bool = bool(_simple.get("_in_header"))
	for name: String in rects:
		var rect: Rect2 = rects[name]
		if in_header and name in ["save", "share", "fit"]:
			if not room.grow(0.5).encloses(rect):
				found.append("%s in the header outside its room (%s; the room %s)" % [name, str(rect), str(room)])
		elif rect.grow(-0.5).intersects(head):
			found.append("%s over the header (%s; the header %s)" % [name, str(rect), str(head)])
	for over: Array in [["the step bar", _shown_rect(_steps)], ["the line", _shown_rect(_simple.get("_pill"))],
			["the notices", _shown_rect(_main.get("_notices"))],
			["the notice line", _shown_rect(_simple.get("_notice_line"))]]:
		if (over[1] as Rect2).has_area() and (over[1] as Rect2).grow(-0.5).intersects(head):
			found.append("%s over the header" % over[0])
	return found


## Where each button of Simple's layer, its step bar and its notices is, and
## the notices themselves, while shown: {instance id: [its words, its rect]}.
func _laid() -> Dictionary:
	var laid: Dictionary = {}
	var shown: Array = []
	shown.append_array(_simple.call("_placed_buttons") as Array)
	shown.append_array([_main.get("_notices"), _simple.get("notices_slot"), _simple.get("steps_slot"),
		_simple.get("_notice_line")])
	for item: Variant in shown:
		var control: Control = item as Control
		if control == null or not is_instance_valid(control) or not control.is_visible_in_tree():
			continue
		var words: String = str(control.name)
		if control is Button and not (control as Button).text.is_empty():
			words = "%s (%s)" % [words, (control as Button).text.left(16)]
		laid[control.get_instance_id()] = [words, control.get_global_rect()]
	return laid


## Each frame for [param count] frames, what of Simple's moved, came or went
## since the frame before ([param was] before the first), with the frame's
## number and the frames drawn by then.
func _watch(count: int, was: Dictionary) -> Array[String]:
	var said: Array[String] = []
	for n: int in count:
		await process_frame
		var now: Dictionary = _laid()
		for moved: String in _moves(was, now, true):
			said.append("%s (frame %d, %d drawn)" % [moved, n + 1, Engine.get_frames_drawn()])
		was = now
	return said


## What changed from [param was] to [param now] (_laid): each one moved, and
## with [param comings], each come or gone.
static func _moves(was: Dictionary, now: Dictionary, comings: bool) -> Array[String]:
	var said: Array[String] = []
	for id: int in now:
		var place: Rect2 = now[id][1]
		if not was.has(id):
			if comings:
				said.append("%s came at %s" % [now[id][0], _rect_words(place)])
		elif not (was[id][1] as Rect2).is_equal_approx(place):
			said.append("%s from %s to %s" % [now[id][0], _rect_words(was[id][1]), _rect_words(place)])
	if comings:
		for id: int in was:
			if not now.has(id):
				said.append("%s went" % was[id][0])
	return said


static func _moves_said(moves: Array[String]) -> String:
	return "none" if moves.is_empty() else "; ".join(moves)


static func _rect_words(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x), roundi(rect.size.y)]


## Whether [param words], drawn in the language shown, fit whole in the room
## [param line] leaves its words (its width less its face's margins, Show's
## among them).
func _fits(line: Button, words: String) -> bool:
	return _drawn_width(line, words) <= _words_room(line) + 0.5


func _drawn_width(line: Button, words: String) -> float:
	var font: Font = line.get_theme_font("font")
	return font.get_string_size(line.atr(words), HORIZONTAL_ALIGNMENT_LEFT, -1,
		line.get_theme_font_size("font_size")).x


func _words_room(line: Button) -> float:
	var face: StyleBox = line.get_theme_stylebox("normal")
	return line.size.x - (face.get_minimum_size().x if face != null else 0.0)


func _room_words(line: Button, words: String) -> String:
	var pt: float = _pt()
	return "%d of %d pt" % [roundi(_drawn_width(line, words) * pt), roundi(_words_room(line) * pt)]


## Every notice's title (SimpleLayer.NOTICE_TITLE), as the app's scripts set
## it: read from them, so a title added is checked without a list kept here.
static var _all_titles: Array[String] = []


static func _titles() -> Array[String]:
	if not _all_titles.is_empty():
		return _all_titles
	var set_by := RegEx.create_from_string("notice_title\", (.*)\\)\\s*$")
	# A RestoreNotice's: its own (a setter's colon after it) and its makers'.
	var titled := RegEx.create_from_string("([Nn]otice\\.title = \"([^\"]+)\"|var title: String = \"([^\"]+)\":\\s*$)")
	var words := RegEx.create_from_string("\"([^\"]+)\"")
	var folders: Array[String] = ["res://src"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			if sub != "dev":
				folders.append(folder + "/" + sub)
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for text: String in FileAccess.get_file_as_string(folder + "/" + file).split("\n"):
				var found: RegExMatch = set_by.search(text)
				if found != null:
					for one: RegExMatch in words.search_all(found.get_string(1)):
						if not one.get_string(1) in _all_titles:
							_all_titles.append(one.get_string(1))
				found = titled.search(text)
				if found != null:
					var one: String = found.get_string(2) + found.get_string(3)
					if not one in _all_titles:
						_all_titles.append(one)
	return _all_titles


## Where [param control] is drawn, or an empty Rect2 while it is not shown.
func _shown_rect(control: Variant) -> Rect2:
	var shown: Control = control as Control
	if shown == null or not is_instance_valid(shown) or not shown.is_visible_in_tree():
		return Rect2()
	return shown.get_global_rect()


## Points of the screen (the window's pixels, a phone's CSS points) to one
## of the layer's units, scaled as the app scales its interface.
func _pt() -> float:
	return float(DisplayServer.window_get_size().x) / maxf(root.get_visible_rect().size.x, 1.0) \
		/ ShellPrefs.interface_size()


# -- the stand-in library --------------------------------------------------------


## serve.py answering the library's index (an omr-346-2 entry of its own, in
## the run's data folder) and library/omr/ from vendor/omr/files.
func _start_server() -> void:
	var folder: String = ProjectSettings.globalize_path("user://simpleshort_library")
	DirAccess.make_dir_recursive_absolute(folder)
	var index: Dictionary = {"version": 1, "models": [{
		"id": SET_ID, "kind": "set", "set": "346-2", "name": "House with Car",
		"theme": "Town > Classic Town", "year": 1981, "parts": 165,
		"file": "library/omr/346-2.mpd", "cover": "library/covers/%s.webp" % SET_ID,
		"author": "the OMR's author", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/346-2", "alternate_of": null}]}
	var file := FileAccess.open(folder + "/index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(index))
	file.close()
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		folder, str(_port), "--library", folder, "--omr", ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = 0


## The window as it is drawn.
func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	var image: Image = root.get_texture().get_image()
	image.save_png("%s%s_%s.png" % [folder, _size, name])
