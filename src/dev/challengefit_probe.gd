## challengefit (challenge768, 2026-11-30): the challenge's line, and the row
## of notices it is a chip of, laid out to the room the strip really has.
##
## rel-m369's train held on dialogs_768, and brickworks.diy failed it too:
## "model_tree: 2 off the screen (ChallengeLine (Button) ... at 746,63,45,45)",
## the same for properties. On a 768-point tablet with the model tree's or the
## properties' drawer open, the strip over the model starts beside the drawer
## (407 points in), but the row of chips measured its room from the window's
## width, so "Show the assistant ×" and "Microscale · last day ×" went in one
## row 383 points wide into a strip of 361, and the line's × sat past the
## window's edge, out of a finger's reach. It began with the row (phonechrome,
## 11-29); the month's last day made the line short enough to be put in one row.
##
## For each panel that changes the model's room (none; the Parts panel; the
## model tree's and the properties' drawer; the assistant's), in en, de, fr and
## es, the line said four ways: "Microscale · last day" (brickworks.diy's on
## 11-30); a month of days and two rules; the longest title a challenge can
## have (80 characters, supabase/challenges.sql) with them; and one word no
## fold can break (en and de):
##   - every control of every chip (its words, its ×, the count) inside the
##     window and inside the model's room (Main._model_rect), never under a
##     panel;
##   - on touch, each 44 points or more both ways, and a finger at its middle
##     and at each corner of the 42-point square round it lands on it,
##     hit-tested as a touch is routed: the deepest control drawn last that
##     holds the point, canvas layers top first;
##   - on touch no chip's words cut with "…", but the one unbreakable word's,
##     whose days left are still said.
## Then once per panel in English, by a finger: the line's words open its
## rules, every control of them inside the room too, and a second tap folds
## them; and at the end its × hides it.
##
##   godot --path . --resolution 768x1024 --script src/dev/challengefit_probe.gd -- --tablet [--pictures=DIR]
##   PROBE_SIZE=768x1024 tools/probe.sh challengefit_probe -- --tablet
##   PROBE_SIZE=820x1180 tools/probe.sh challengefit_probe -- --tablet
##   PROBE_SIZE=390x844 tools/probe.sh challengefit_probe
##   PROBE_SIZE=1280x800 tools/probe.sh challengefit_probe -- --desktop
## --langs=en,de runs those languages only. Exits 1 when a check fails.
extends "res://src/dev/phonechrome_probe.gd"

## The longest title a challenge can have, 80 characters, in each language.
const LONG_TITLES := {
	"en": "Harbour town at dusk with a lighthouse, fishing boats and a market on the quays.",
	"de": "Hafenstadt in der Abenddämmerung mit Leuchtturm, Fischerbooten und Markt am Kai.",
	"fr": "Port de pêche au crépuscule avec un phare, des bateaux et un marché sur le quai.",
	"es": "Pueblo pesquero al atardecer con un faro, barcas de pesca y mercado en el muelle",
}
## One word as long as a German one gets: no fold breaks it.
const ONE_WORD := "Donaudampfschifffahrtsgesellschaftskapitänsmützenwettbewerb"

var _langs: PackedStringArray = ["en", "de", "fr", "es"]
var _line_made: Control
var _fake: SharedModels
var _pictures: int = 0
var _next_id: int = 500


func _initialize() -> void:
	_run_fit.call_deferred()
	create_timer(1500.0).timeout.connect(func() -> void:
		print("challengefit: cut off after 1500 s")
		quit(2))


func _run_fit() -> void:
	if DisplayServer.get_name() == "headless":
		print("challengefit_probe: needs a window")
		quit(1)
		return
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_out = "user://challengefit"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
		elif arg == "--desktop":
			_desktop = true
		elif arg.begins_with("--langs="):
			_langs = arg.trim_prefix("--langs=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	_on_phone = not _desktop
	if _on_phone:
		Phone._on = 1
		Phone._wide = _tablet
		Input.emulate_touch_from_mouse = true
	await process_frame
	var size: Vector2i = DisplayServer.window_get_size()
	print("challengefit: a %d x %d window, %s" % [size.x, size.y,
		"the desktop's layout" if _desktop else "laid out for a tablet" if _tablet else "laid out for a phone"])
	if not await _up_chrome():
		quit(1)
		return
	_prefix = "tablet%d_" % size.x if _tablet else "desktop%d_" % size.x if _desktop else "phone%d_" % size.x
	_fake = _main.get("_shared")
	for _n: int in 900:
		await process_frame
		var made: Variant = _main.get("_challenge_line")
		# The line itself is what this fits: standing, as before its note.
		if made is Control and not bool((made as Control).get("stands")):
			(made as Control).set("stands", true)
		if made is Control and (made as Control).visible:
			_line_made = made
			break
	if not _ok("the challenge's line is up", _line_made != null):
		quit(1)
		return
	_line_made.set("where", "user://challengefit_hidden.cfg")
	var panels: Array = ["none", "model_tree"] if _desktop \
		else ["none", "parts", "model_tree", "properties", "assistant"] if _tablet else ["none", "parts"]
	for panel: String in panels:
		await _fit_beside(panel)
	await _hide_by_finger()
	print("challengefit done: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


# -- the panels ---------------------------------------------------------------------


## [param panel] open beside the model as a person opens it, then the line
## said every way in every language, measured each time.
func _fit_beside(panel: String) -> void:
	print("\nchallengefit: beside %s" % panel)
	Language.apply("en")
	await _open_panel(panel)
	var said: String = _said_open()
	print("challengefit: open now: %s" % said)
	for lang: String in _langs:
		Language.apply(lang)
		await _frames(4)
		for way: String in ["last_day", "month", "longest", "one_word"]:
			if way == "one_word" and not lang in ["en", "de"]:
				continue
			await _say(way, lang)
			var bad: int = _failed
			_measure("%s, %s, %s" % [panel, lang, way], way)
			if (lang == "en" and way in ["last_day", "longest"]) or (way == "longest" and panel == "model_tree") \
					or (_failed > bad and _pictures < 40):
				await _shot("%s%s_%s_%s" % [_prefix, panel, lang, way])
				_pictures += 1
	Language.apply("en")
	await _say("last_day", "en")
	if _on_phone:
		await _rules_by_finger(panel)


## The panel opened as More's row and the Parts button open it.
func _open_panel(panel: String) -> void:
	await _close_all()
	for dock_name: String in ["_bin_dock", "_chat_dock"]:
		var dock: Variant = _main.get(dock_name)
		if dock is SideDock and (dock as SideDock).is_open() and _on_phone:
			(dock as SideDock).set_open(false)
	await _settle()
	if panel == "none":
		return
	if panel == "parts" or (_tablet and panel in ["model_tree", "properties"]):
		var parts: Control = _named_phone("phone_parts")
		if parts is BaseButton and not _sheets().has("Parts"):
			(parts as BaseButton).pressed.emit()
			await _settle()
	if panel == "model_tree":
		_shell.run("panel_outliner")
	elif panel == "properties":
		_shell.run("panel_properties")
	elif panel == "assistant":
		_shell.run("panel_assistant")
	await _settle()


func _settle() -> void:
	await create_timer(0.9).timeout
	await _frames(6)


func _sheets() -> Array:
	return (_phone.call("state") as Dictionary).get("sheets", []) if _phone != null else []


## What is open beside the model: the phone's sheets and Main's docks.
func _said_open() -> String:
	var open: Array = _sheets().duplicate()
	for dock_name: String in ["_bin_dock", "_chat_dock", "_props_dock"]:
		var dock: Variant = _main.get(dock_name)
		if dock is SideDock and (dock as SideDock).is_visible_in_tree() and (dock as SideDock).is_open():
			open.append(dock_name)
	return ", ".join(open) if not open.is_empty() else "nothing"


# -- the line said ------------------------------------------------------------------


## The line told the challenge [param way], as api/people.js answers it.
func _say(way: String, lang: String) -> void:
	var title: String = "Microscale"
	var rules: Dictionary = {"most_parts": 150, "set": null, "tested": true}
	var ends: String = "2026-12-31"
	var today: String = "2026-12-01"
	match way:
		"last_day":
			# No rules, as api/_challenges.js says it: most_parts null. A 0 is
			# no answer the server gives, and ChallengeRules.rules_in refuses
			# it, so the line was told no challenge and hid: every last day
			# went unmeasured and the taps found no line to tap.
			rules = {"most_parts": null, "set": null, "tested": false}
			ends = "2026-11-30"
			today = "2026-11-30"
		"longest":
			title = str(LONG_TITLES.get(lang, LONG_TITLES["en"]))
		"one_word":
			title = ONE_WORD
	_next_id += 1
	var challenge: Dictionary = {"id": _next_id, "title": title, "brief": "A whole place.",
		"starts_on": "2026-11-01", "ends_on": ends, "entries_until": null, "entering": true, "test": false,
		"page": "https://brickworks.diy/challenge?id=%d" % _next_id, "rules": rules, "rules_said": []}
	if _fake != null:
		_fake.set("challenge", challenge)
	_line_made.set("today_for_probe", today)
	_line_made.call("tell", ChallengeRules.rules_in({"code": 200,
		"body": JSON.parse_string(JSON.stringify({"ready": true, "challenge": challenge}))}))
	# Laid out as it now is: the row's lines are set at the frame's end and
	# sorted into their boxes the frame after.
	await _frames(8)


# -- measured -----------------------------------------------------------------------


## Every control of every chip on the screen, in the model's room, a fingertip
## where a finger lands, and its words whole.
func _measure(what: String, way: String) -> void:
	var window: Rect2 = root.get_visible_rect()
	var room: Rect2 = _main.call("_model_rect")
	var per: float = Phone.per_point(root)
	var strip: Control = _main.get("_notices")
	var face: StyleBox = strip.get_theme_stylebox("panel")
	var state: Dictionary = _main.call("chips_state") if _on_phone else {}
	print("challengefit %s: the line says \"%s\"; strip at %s, margins %.0f/%.0f; room %s in a window of %s; chips %s"
		% [what, str(_line_made.call("page_state").get("text", "")).replace("\n", " / "),
		_drawn(strip), face.get_margin(SIDE_LEFT), face.get_margin(SIDE_RIGHT), room, window,
		JSON.stringify(state)])
	# A line not shown has no chips to measure, and every check below would
	# pass on nothing.
	if not _ok("%s: the line is shown" % what, _line_made.visible):
		return
	var off: Array = []
	var small: Array = []
	var missed: Array = []
	var cut: Array = []
	for pair: Array in _chip_controls():
		var label: String = pair[0]
		var control: Control = pair[1]
		var rect: Rect2 = _drawn(control)
		var inside: bool = window.grow(0.5).encloses(rect) and rect.position.x >= room.position.x - 0.5 \
			and rect.end.x <= room.end.x + 0.5
		if not inside:
			off.append("%s at %s" % [label, rect])
		if not _on_phone:
			continue
		var least: float = 44.0 * per - 0.5
		if rect.size.x < least or rect.size.y < least:
			small.append("%s %.0fx%.0f points" % [label, rect.size.x / per, rect.size.y / per])
		var middle: Vector2 = rect.get_center()
		var reach: float = 21.0 * per
		for at: Vector2 in [middle, middle + Vector2(-reach, -reach), middle + Vector2(reach, -reach),
				middle + Vector2(-reach, reach), middle + Vector2(reach, reach)]:
			var landed: Control = _landing(at)
			if landed != control:
				missed.append("%s at %s lands on %s" % [label, at.round(), _named(landed)])
				break
		if control is Button:
			var words: String = (control as Button).text
			if words.strip_edges().ends_with("…") or words.contains("… "):
				cut.append(words.replace("\n", " / "))
	_ok("%s: every control of the chips in the window and the model's room%s" % [what,
		(" (" + "; ".join(off) + ")") if not off.is_empty() else ""], off.is_empty())
	if not _on_phone:
		return
	_ok("%s: every control 44 points or more%s" % [what, (" (" + "; ".join(small) + ")")
		if not small.is_empty() else ""], small.is_empty())
	_ok("%s: a finger at each control's middle and corners lands on it%s" % [what,
		(" (" + "; ".join(missed) + ")") if not missed.is_empty() else ""], missed.is_empty())
	var text: String = str(_line_made.call("page_state").get("text", ""))
	if way == "one_word":
		# Cut, if anything is, from its name: what is left of the month and
		# its rules are said in full.
		_ok("%s: the days left and the rules said in full (%s)" % [what, text.replace("\n", " / ")],
			text.contains("31") and text.contains("2"))
	else:
		_ok("%s: no chip's words cut%s" % [what, (" (" + "; ".join(cut) + ")") if not cut.is_empty() else ""],
			cut.is_empty())


## [label, control] for each control of each chip shown, the line's rules'
## buttons with them while they are open.
func _chip_controls() -> Array:
	var out: Array = []
	var line_named: Dictionary = _line_made.call("controls_by_name")
	for key: String in line_named:
		var control: Control = line_named[key]
		if control != null and control.is_visible_in_tree():
			out.append([key, control])
	for key: String in ["_offer_show", "_offer_close", "_chips_count"]:
		var control: Variant = _main.get(key)
		if control is Control and (control as Control).is_visible_in_tree():
			out.append([key.trim_prefix("_"), control])
	return out


## What a finger at [param at] lands on: the deepest control drawn last that
## holds the point, through clip_contents, skipping IGNORE, canvas layers top
## first (field_drag_probe._hit, which a touch's routing is).
func _landing(at: Vector2) -> Control:
	var tops: Array = []
	_tops(root, 0, tops)
	tops.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) > int(b[1])))
	for top: Array in tops:
		var found: Control = _hit(top[2], at)
		if found != null:
			return found
	return null


func _tops(node: Node, layer: int, out: Array) -> void:
	for child: Node in node.get_children():
		if child is Window:
			continue
		if child is CanvasLayer:
			if (child as CanvasLayer).visible:
				_tops(child, (child as CanvasLayer).layer, out)
		elif child is Control:
			out.append([layer, out.size(), child])
			_top_levels(child, layer, out)
		else:
			_tops(child, layer, out)


## Controls drawn as their own (top_level) inside [param node]: drawn after it.
func _top_levels(node: Node, layer: int, out: Array) -> void:
	for child: Node in node.get_children(true):
		if child is Control and (child as Control).top_level:
			out.append([layer, out.size(), child])
		if not child is Window:
			_top_levels(child, layer, out)


static func _hit(control: Control, point: Vector2) -> Control:
	if not control.visible:
		return null
	var inside: bool = control.get_global_rect().has_point(point)
	if control.clip_contents and not inside:
		return null
	for n: int in range(control.get_child_count(true) - 1, -1, -1):
		var child := control.get_child(n, true) as Control
		if child == null or child.top_level:
			continue
		var found: Control = _hit(child, point)
		if found != null:
			return found
	if inside and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return control
	return null


func _named(control: Control) -> String:
	if control == null:
		return "nothing"
	var words: String = (control as Button).text.replace("\n", " / ") if control is Button else ""
	return "%s %s%s" % [control.get_class(), control.name, (" \"%s\"" % words) if not words.is_empty() else ""]


# -- by a finger --------------------------------------------------------------------


## The line's words tapped: its rules open, every control of them in the
## room; tapped again: folded.
func _rules_by_finger(panel: String) -> void:
	var toggle: Control = (_line_made.call("controls_by_name") as Dictionary).get("challenge_line")
	if not _ok("%s: the line's words on the screen to tap" % panel, toggle != null):
		return
	await _tap(_drawn(toggle).get_center())
	await _frames(10)
	if _ok("%s: a tap on its words opens its rules" % panel, bool(_line_made.get("open_rules"))):
		await _shot("%s%s_rules_open" % [_prefix, panel])
		_measure("%s, rules open" % panel, "last_day")
		toggle = (_line_made.call("controls_by_name") as Dictionary).get("challenge_line")
		await _tap(_drawn(toggle).get_center())
		await _frames(10)
		_ok("%s: a second tap folds them" % panel, not bool(_line_made.get("open_rules")))


## The line's × tapped: the line hidden.
func _hide_by_finger() -> void:
	if not _on_phone:
		return
	await _open_panel("model_tree" if _tablet else "none")
	await _say("last_day", "en")
	var cross: Control = (_line_made.call("controls_by_name") as Dictionary).get("challenge_hide")
	if not _ok("its × on the screen to tap", cross != null):
		return
	await _tap(_drawn(cross).get_center())
	await _frames(10)
	_ok("a tap on its × hides the line", not _line_made.visible)
