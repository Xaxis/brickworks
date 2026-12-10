## The lines of the strip above the model in the theme of the moment
## (themefaces, 12-09): the strip itself, a model kept (RestoreNotice), the
## browser that may clear the models (StorageOffer), the account full
## (AccountFullOffer), moved part numbers (MovedOffer), a newer version
## (UpdateNotice, the desktop's) and a sub-assembly being edited
## (AssemblyBanner). Each drew a dark, a blue or an amber face of its own,
## and the strip a dark ground, so in light a dark bar of dark cards crossed
## the top of a light studio.
##
## The strip shows on a tablet and a phone (at a desk under the studio's
## frame its lines are the bell's: Main._show_notices), so a tablet held
## sideways, 1180 x 820, and with --phone a phone's 390 x 844.
##
## Shown together, dark then light, as a person turns the theme in Settings:
## the strip in the FrameNotices role and each line in the Notice role, its
## ground light in light and dark in dark, its words at least 4.5:1 on it,
## and the same in dark again after the turn back. The sub-assembly's line is
## a path bar (uxfixL): its crumbs each in a text role of the theme's and
## 4.5:1 on it, and a crumb its role drew in the ground's colour is caught.
## And the app's header on
## the bars' ground of the moment (studio3).
## Pictures of the window, dark then light, with --pictures=DIR.
##
##   godot --path . --resolution 1180x820 --script src/dev/themefaces_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh themefaces_probe --phone --pictures=DIR
extends SceneTree

const SAID := {
	"restore": "Your working model could not be opened, so it was kept as Kept model 3 in your saved models.",
	"storage": "This browser may clear your models when it needs room. Keep a copy of them.",
	"full": "Your account is full: 500 models. Delete old ones to keep saving here.",
	"moved": "3 parts of this model use numbers LDraw has moved. They are drawn right.",
	"update": "Brickworks 0.18.0 is ready",
}
## The sub-assembly edited, two levels down: the path bar's crumbs are the
## model's and Gate's ways back, then Gatepost in words (uxfixL: the banner's
## one line of words became this path).
const EDITING := "Gate/Gatepost"

var _main: Node
var _failures: int = 0
var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()
	create_timer(600.0).timeout.connect(func() -> void:
		print("themefaces: cut off after 600 s")
		quit(2))


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(_out.path_join(name + ".png")) == OK:
		print("    picture: %s" % _out.path_join(name + ".png"))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  themefaces: needs a window (the faces drawn are the point)")
		quit(1)
		return
	var phone: bool = false
	var desk: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			phone = true
		elif arg == "--desk":
			desk = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# A tablet's layout, or a phone's: where the strip is shown.
	if not desk:
		Phone._on = 1
		Phone._wide = not phone
		Input.emulate_touch_from_mouse = true
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	await _frames(20)
	if desk:
		await _together_rings()
		_finish()
		return
	var faces: Dictionary = _show_every_line()
	# And the line of what the app is busy with (Working), counting, with
	# Cancel: white words and a white face of its own on the status line.
	var job: Working.Job = Working.begin("Laying out 61 parts in steps…", 100, true)
	job.count(40)
	await _frames(20)
	var busy: Control = Working.shown_in
	if busy != null:
		faces["working"] = [busy, busy.get("_words")]
	# Dark, light, and dark again after the turn back.
	for turn: Array in [["dark", "dark"], ["light", "light"], ["dark", "dark_again"]]:
		var theme: String = turn[0]
		ThemeChoice.choose(theme)
		await _frames(20)
		_faces_follow(faces, theme == "dark", turn[1])
		_one_layout(faces, turn[1])
		await _header_follows(theme == "dark", turn[1])
		if turn[1] != "dark_again":
			await _shot(turn[1])
	job.end()
	_finish()


## The strip's lines laid out one way (the lead, 12-09): one width, each the
## strip's; in each its buttons one row (one y) at the right edge, or, where
## the row is wider than the card, each under the last at the card's width,
## never one left on a line of its own; the update with one link and no
## empty block (its notes hidden until What's new).
func _one_layout(faces: Dictionary, theme: String) -> void:
	var widths: Array = []
	var rows_ok: Array = []
	for name: String in faces:
		if name in ["strip", "working"]:
			continue
		var face: Control = faces[name][0]
		widths.append(roundi(face.size.x))
		if name == "banner":
			# The path bar's one row: the path, then Done at its right edge.
			var done: Control = face.find_child("AssemblyDone", true, false) as Control
			var bar: Control = done.get_parent() as Control if done != null else null
			if done == null or not done.is_visible_in_tree() or absf(done.position.x + done.size.x - bar.size.x) >= 1.5:
				rows_ok.append("banner: Done %s" % ("missing" if done == null else "at %.0f of %.0f" % [
					done.position.x + done.size.x, bar.size.x]))
			continue
		var rows: Array = face.find_children("*", "NoticeRows", true, false)
		if rows.is_empty():
			rows_ok.append("%s: no NoticeRows" % name)
			continue
		var row: NoticeRows = rows[0]
		var actions: Array = []
		for n: int in range(1, row.get_child_count()):
			var one := row.get_child(n) as Control
			if one.visible:
				actions.append(one)
		var how: String = row.how(row.size.x)
		var ys: Dictionary = {}
		var right: float = 0.0
		for one: Control in actions:
			ys[roundi(one.position.y + one.size.y * 0.5)] = true
			right = maxf(right, one.position.x + one.size.x)
		var fine: bool = actions.is_empty() or (how != "stack" and ys.size() == 1
			and absf(right - row.size.x) < 1.5) or (how == "stack" and actions.all(
				func(one: Control) -> bool: return absf(one.size.x - row.size.x) < 1.0))
		if not fine:
			rows_ok.append("%s: %s, %d rows of buttons, right edge %.0f of %.0f" % [name, how, ys.size(), right,
				row.size.x])
	var one_width: bool = not widths.is_empty() and widths.max() - widths.min() <= 1
	_check("%s: every line of the strip one width (%s)" % [theme, str(widths)], one_width)
	_check("%s: each line's buttons one row at the right, or stacked whole (%s)" % [theme,
		"all" if rows_ok.is_empty() else "; ".join(rows_ok)], rows_ok.is_empty())
	if faces.has("update"):
		var update: Control = faces["update"][0]
		var links: Array = update.find_children("*", "LinkButton", true, false).filter(
			func(one: Node) -> bool: return (one as Control).is_visible_in_tree())
		var notes: Label = update.get("_notes")
		var row_of: Control = (update.find_children("*", "NoticeRows", true, false)[0]) as Control
		var box: StyleBox = update.get_theme_stylebox(&"panel")
		var spare: float = update.size.y - row_of.size.y - (box.get_minimum_size().y if box != null else 0.0)
		_check("%s: the update has one link (%d) and no empty block (%.0f units spare, notes %s)" % [theme,
			links.size(), spare, "shown" if notes.visible else "hidden"],
			links.size() == 1 and not notes.visible and spare < 2.0)


## Build together's faces beside Share at a desk, each ringed in that person's
## session colour (the lead, 12-09): their minifigure covers the colour it
## waited on, and the ring tells whose pointer is whose. Pictures dark and light.
func _together_rings() -> void:
	var bar: ModelBar = _main.get("_bar")
	var session := Session.new()
	root.add_child(session)
	var people: Array = [{"who": "lia", "name": "Lia", "here": true}, {"who": "sam", "name": "Sam", "here": true},
		{"who": "bo", "name": "Bo", "here": false}, {"who": "me", "name": "Me", "here": true, "me": true}]
	bar.builders.show_people(people, session, true)
	bar.refit()
	await _frames(20)
	var faces: Array = bar.builders.find_children("*", "BwFace", true, false)
	var ringed: Array = faces.filter(func(face: Node) -> bool:
		return (face as BwFace).ring.a > 0.0 and (face as BwFace).ring == (face as BwFace).tone)
	var colours: Array = faces.map(func(face: Node) -> String: return (face as BwFace).ring.to_html(false))
	_check("each face beside Share ringed in its person's colour (%d of %d: %s)" % [ringed.size(), faces.size(),
		", ".join(colours)], faces.size() == 3 and ringed.size() == 3)
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		await _frames(20)
		await _shot("together_%s" % theme)


## A session as Together answers colour_of: each person's colour by who.
class Session extends Node:
	func colour_of(who: String) -> Color:
		return {"lia": Color(0.91, 0.30, 0.24), "sam": Color(0.20, 0.55, 0.95),
			"bo": Color(0.30, 0.75, 0.35)}.get(who, Color(0.6, 0.4, 0.8))


## Every line of the strip shown at once, with its words: {name: [face, words]}.
func _show_every_line() -> Dictionary:
	var shell: Shell = _main.get("_shell")
	var out: Dictionary = {"strip": [_main.get("_notices"), null]}
	var restore: Control = _main.get("_restore_notice")
	restore.call("tell", SAID["restore"])
	out["restore"] = [restore, restore.get("_words")]
	var full: Control = _main.get("_full_offer")
	full.call("tell", SAID["full"])
	out["full"] = [full, full.get("_words")]
	# The ones that show only where they apply (a browser that may clear, a
	# model with moved numbers, the desktop's updater): their words set and
	# shown as they show them.
	for pair: Array in [["storage", _main.get("_storage_offer")], ["moved", shell.moved_offer],
			["update", _main.get("_update_notice")]]:
		var face: Control = pair[1]
		if face == null:
			continue
		var words: Label = face.get("_words")
		words.text = SAID[pair[0]]
		face.visible = true
		out[pair[0]] = [face, words]
	# A sub-assembly entered: the path bar shows its path as entering does.
	# Its words are its crumbs, read when checked ([method _crumbs]).
	if shell.banner != null:
		shell.banner.call("_show", EDITING)
		out["banner"] = [shell.banner, null]
	return out


## The path bar's words as they are drawn: each level (a way back, or the
## one edited) and the "›" between, those shown.
func _crumbs(banner: Control) -> Array[Control]:
	var out: Array[Control] = []
	var path: Node = banner.find_child("AssemblyPath", true, false)
	if path == null:
		return out
	for child: Node in path.get_children():
		if (child is Label or child is Button) and (child as Control).is_visible_in_tree() \
				and not child.is_queued_for_deletion():
			out.append(child as Control)
	return out


## What is wrong with [param crumbs]' words on [param ground]: each in a role
## of the theme's (a type of its own, no colour set on it here) and at least
## 4.5:1 on it. Empty when all read.
func _crumb_faults(crumbs: Array[Control], ground: Color) -> PackedStringArray:
	var faults := PackedStringArray()
	for crumb: Control in crumbs:
		var said: String = (crumb as Label).text if crumb is Label else (crumb as Button).text
		var ink: Color = crumb.get_theme_color("font_color")
		var contrast: float = _ratio(ground.blend(ink), ground)
		if crumb.theme_type_variation.is_empty() or crumb.has_theme_color_override("font_color") \
				or contrast < 4.5:
			faults.append("\"%s\" %s %.1f:1 (%s)" % [said, crumb.theme_type_variation, contrast, ink.to_html()])
	return faults


## Each face's ground on the theme's side, its role the theme's, its words
## readable on it.
func _faces_follow(faces: Dictionary, dark: bool, theme: String) -> void:
	var under: Color = BwTokens.colour("panel", dark)
	for name: String in faces:
		var face: Control = faces[name][0]
		var words: Label = faces[name][1]
		if name == "working":
			# On the ground of the bar that holds it (the status line, or a
			# phone's busy line): its words read there, and the ground is on
			# the theme's side.
			var ground_of: Color = under
			var up: Node = face.get_parent()
			while up != null and not (up is PanelContainer):
				up = up.get_parent()
			if up != null:
				var held := (up as Control).get_theme_stylebox("panel") as StyleBoxFlat
				if held != null:
					ground_of = under.blend(held.bg_color)
			var ink: Color = words.get_theme_color("font_color")
			var on: float = _ratio(ground_of.blend(ink), ground_of)
			_check("%s, working: its bar's ground %s on the theme's side" % [theme, ground_of.to_html(false)],
				(ground_of.get_luminance() > 0.5) == not dark)
			var cancel: Button = face.get("_cancel")
			_check("%s, working: its words %.1f:1 on the status line (%s), Cancel the theme's Chip (%s)" % [
				theme, on, ink.to_html(), cancel.theme_type_variation], on >= 4.5
				and cancel.theme_type_variation == &"Chip")
			continue
		var role: StringName = &"FrameNotices" if name == "strip" else &"Notice"
		var box := face.get_theme_stylebox("panel") as StyleBoxFlat
		var ground: Color = Color.BLACK
		if box != null:
			ground = under.blend(box.bg_color)
		var light_ground: bool = ground.get_luminance() > 0.5
		_check("%s, %s: the theme's %s (%s), its ground %s on %s" % [theme, name, role, face.theme_type_variation,
			ground.to_html(false), "light" if light_ground else "dark"],
			face.theme_type_variation == role and box != null and light_ground == not dark
			and face.is_visible_in_tree())
		if words != null:
			var ink: Color = words.get_theme_color("font_color")
			var contrast: float = _ratio(ground.blend(ink), ground)
			_check("%s, %s: its words %.1f:1 on it (%s)" % [theme, name, contrast, ink.to_html()], contrast >= 4.5)
		elif name == "banner":
			var crumbs: Array[Control] = _crumbs(face)
			var faults: PackedStringArray = _crumb_faults(crumbs, ground)
			_check("%s, banner: its crumbs (%s) each in the theme's text role, 4.5:1 or more on it%s" % [theme,
				" › ".join(crumbs.filter(func(one: Control) -> bool: return not (one is Label
					and (one as Label).text == "›")).map(func(one: Control) -> String: return one.get("text"))),
				"" if faults.is_empty() else ": " + ", ".join(faults)],
				crumbs.size() >= 5 and faults.is_empty())
			# And a wrong colour is caught, as a role drawing dark words on dark
			# would be: the crumb being edited given the ground's colour by a
			# theme of its own (no override, so only its reading catches it),
			# then put back.
			if theme == "dark_again" and not crumbs.is_empty():
				var here: Control = crumbs[crumbs.size() - 1]
				var wrong := Theme.new()
				wrong.set_color("font_color", here.theme_type_variation, ground)
				here.theme = wrong
				var caught: PackedStringArray = _crumb_faults(crumbs, ground)
				here.theme = null
				_check("%s, banner: a crumb its role draws in the ground's own colour is caught (%s)" % [theme,
					", ".join(caught)], caught.size() == 1 and _crumb_faults(crumbs, ground).is_empty())


## The app's header on the frame's bars' ground of the moment, a line along
## its foot (AppHeader.ground).
func _header_follows(dark: bool, theme: String) -> void:
	# A tablet's and a phone's own top bar (PhoneShell), else the desk's.
	var phone: Node = _main.get("_phone")
	var header: Control = phone.call("controls_by_name").get("app_header") if phone != null else null
	if header == null or not header.is_visible_in_tree():
		header = _main.get("_bar")
	await _frames(4)
	var box := header.get_theme_stylebox("panel") as StyleBoxFlat
	var want: Color = BwTokens.colour("panel", dark)
	_check("%s: the header on the bars' ground (%s, want %s)" % [theme,
		box.bg_color.to_html() if box != null else "none", want.to_html()],
		box != null and box.bg_color.is_equal_approx(want) and box.border_width_bottom >= 1)


static func _linear(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


static func _luminance(c: Color) -> float:
	return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b)


static func _ratio(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _finish() -> void:
	print("themefaces: %s" % ("every face follows the theme" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)
