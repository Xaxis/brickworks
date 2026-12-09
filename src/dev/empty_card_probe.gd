## Open's card for a saved model with no parts (polish1, 12-08; uxfixB's
## Open: the drawer has nothing to draw for it, and its card stood blank).
##
##   godot --path . --resolution 1440x900 --script src/dev/empty_card_probe.gd -- --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh empty_card_probe -- --pictures=DIR
##
## Two models saved as a person saves them, one emptied of its parts and one
## of a brick, then File › Open as its command opens it, in dark then light:
## - the empty one's card shows the theme's empty look (BwStateRow's quiet
##   outline of a model and "Empty"), inside its card, the outline drawn in
##   the theme's ink and the word in its help role, light and dark;
## - every card is pictured or says it is empty: none blank, once the
##   pictures have had their time;
## - the one-brick model's card is pictured, never called empty.
## Pictures: DIR/WxH_open_empty_dark.png, _light.png.
extends SceneTree

const EMPTY_NAME := "Emptied out"
const ONE_NAME := "One brick"

var _main: Node
var _shell: Shell
var _pictures: String = "user://empty_card"
var _failures: int = 0
var _size: Vector2i


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("empty_card_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_size = DisplayServer.window_get_size()
	Account.where = "user://probe_session.json"
	Account._clear()
	ShellPrefs.put("first_build", "skipped")
	ShellPrefs.put("assistant_offered", true)
	# Two saved models, as a person's shelf has them: one whose parts were all
	# taken off before its save, one of a brick.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	_write(ModelStore.saved_path(EMPTY_NAME), "0 %s\n0 Name: %s.ldr\n0 Author: Probe\n" % [EMPTY_NAME,
		EMPTY_NAME])
	_write(ModelStore.saved_path(ONE_NAME), ("0 %s\n0 Name: %s.ldr\n0 Author: Probe\n"
		+ "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n") % [ONE_NAME, ONE_NAME])
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_start_decided", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	for theme: String in ["dark", "light"]:
		_shell.run("theme_" + theme)
		await _frames(20)
		await _open_and_read(theme)
	_shell.run("theme_dark")
	print("empty_card: %s" % ("all passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _open_and_read(theme: String) -> void:
	_shell.run("open")
	await _frames(20)
	var dialog: Control = _main.get("_open_dialog") as Control
	_check("%s: Open is up" % theme, dialog != null and dialog.is_visible_in_tree())
	if dialog == null or not dialog.is_visible_in_tree():
		return
	# The pictures drawn, the cards' places breathing until they come.
	var named: Dictionary = dialog.call("controls_by_name")
	var empty_card: Control = named.get("open_card:" + EMPTY_NAME) as Control
	var one_card: Control = named.get("open_card:" + ONE_NAME) as Control
	_check("%s: both saved models have cards" % theme, empty_card != null and one_card != null)
	var state: Dictionary = {}
	for _n: int in 600:
		await process_frame
		state = dialog.call("page_state")
		var one_shown: TextureRect = one_card.find_child("Shown", true, false) as TextureRect \
			if one_card != null else null
		if one_shown != null and one_shown.texture != null \
				and int(state.get("pictured", 0)) + int(state.get("empty", 0)) >= int(state.get("cards", 0)):
			break
	await _frames(10)
	print("    %s: %s" % [theme, str(state)])
	_check("%s: every card pictured or empty, none blank (%d cards, %d pictured, %d empty)" % [theme,
		int(state.get("cards", 0)), int(state.get("pictured", 0)), int(state.get("empty", 0))],
		int(state.get("cards", 0)) > 0
		and int(state.get("pictured", 0)) + int(state.get("empty", 0)) == int(state.get("cards", 0)))
	if empty_card != null:
		var look: Control = empty_card.find_child("StateEmptyPicture", true, false) as Control
		var glyph: TextureRect = look.find_child("Glyph", true, false) as TextureRect if look != null else null
		var words: Label = look.find_child("Words", true, false) as Label if look != null else null
		_check("%s: the empty model's card says Empty under the theme's outline of a model" % theme,
			look != null and look.is_visible_in_tree() and glyph != null and glyph.texture != null
			and words != null and words.text == "Empty")
		if look != null and glyph != null and words != null:
			var card: Rect2 = empty_card.get_global_rect()
			_check("%s: the outline and the word inside the card (%s, %s in %s)" % [theme,
				str(glyph.get_global_rect()), str(words.get_global_rect()), str(card)],
				card.encloses(glyph.get_global_rect()) and card.encloses(words.get_global_rect()))
			var ink: Color = words.get_theme_color(&"font_color", &"FieldHelp")
			_check("%s: the word in the help role's ink (%s)" % [theme, ink.to_html(false)],
				words.theme_type_variation == &"FieldHelp")
			var icon: Texture2D = glyph.get_theme_icon(&"cube", &"BwLineIcons")
			_check("%s: the outline the theme's own, in its ink" % theme, glyph.texture == icon)
			# Seen: the outline (drawn white, tinted) at least 3:1 on its card.
			var face: StyleBoxFlat = empty_card.get_theme_stylebox(&"normal") as StyleBoxFlat
			var ground: Color = face.bg_color if face != null else Color.WHITE
			var drawn: Color = glyph.self_modulate * glyph.modulate
			drawn = ground.lerp(Color(drawn.r, drawn.g, drawn.b), drawn.a)
			var ratio: float = _contrast(drawn, ground)
			_check("%s: the outline %.1f:1 on its card (%s on %s), 3:1 at the least" % [theme, ratio,
				drawn.to_html(false), ground.to_html(false)], ratio >= 3.0)
	if one_card != null:
		var shown: TextureRect = one_card.find_child("Shown", true, false) as TextureRect
		_check("%s: the one-brick model's card pictured, not called empty" % theme,
			shown != null and shown.texture != null
			and one_card.find_child("StateEmptyPicture", true, false) == null)
	await _picture("open_empty_" + theme)
	dialog.visible = false
	await _frames(10)


## WCAG's contrast of two opaque colours (relative luminance of the linear
## values: get_luminance alone weighs the sRGB ones, and read 2.4:1 for 6:1).
static func _contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_pictures).path_join(
		"%dx%d_%s.png" % [_size.x, _size.y, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame
