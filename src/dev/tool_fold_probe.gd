## tool_fold: every tool panel's fold chevron in its head, beside its title
## (apphunt2, 12-07), in a window: the heads' places are drawn ones.
##
##   godot --path . --resolution 1400x900 --script src/dev/tool_fold_probe.gd -- [--pictures=DIR]
##
## The docs' joints-flex picture (siteshots2) had a back arrow floating over
## Done in Cable, hose or chain: Main._give_fold took the panel's first row
## found breadth first for its head, and that panel's title stands alone, so
## the chevron went into the row of Add a bend and Straighten, which is hidden
## until a hose is laid. Here each tool of the column beside the model is
## opened from its command (Cable, hose or chain…, Motions…, Simulate
## mechanism…, Colour the hidden parts…, Stress, Booklet tools) and every panel
## the column holds with a chevron is read: one chevron, first in the row that
## holds the panel's title (its first words), and, where the panel is drawn,
## that row its top one and the chevron level with the title. With
## --pictures=DIR, Cable, hose or chain as it opens: DIR/tool_fold_flex_WxH.png.
extends SceneTree

const COMMANDS := ["flex", "pose", "simulate", "hidden_colours", "stress", "booklet_tools"]

var _failures: int = 0
var _main: Node
var _pictures: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	if DisplayServer.get_name() == "headless":
		_check("a window (the heads' places are drawn ones)", false)
		quit(1)
		return
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	var shell: Shell = null
	for _n: int in 900:
		await process_frame
		shell = _main.get("_shell")
		var world: BrickWorld = _main.get("_world")
		if world != null and world.brick_count() > 1 and shell != null:
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _frames(20)
	var column: Control = _main.get("_tool_panels")
	for command: String in COMMANDS:
		print("\n== %s" % command)
		if shell.command(command) == null:
			_check("a command %s" % command, false)
			continue
		var ran: bool = shell.run(command)
		await _frames(40)
		var shown: Array[Control] = []
		for panel: Node in column.get_children():
			if panel is Control and (panel as Control).visible:
				shown.append(panel as Control)
		_check("%s ran (%s) and opened a panel in the column (%s)" % [command, ran if ran
			else shell.why_not(command), ", ".join(PackedStringArray(shown.map(_named)))], ran and not shown.is_empty())
		for panel: Control in shown:
			_read(panel, true)
		if command == "flex":
			await _picture("tool_fold_flex", shown)
		_main.call("fold_side", "tools")
		for panel: Control in shown:
			panel.visible = false
		var flex: Variant = _main.get("_flex")
		if command == "flex" and flex != null:
			(flex as Object).call("leave")
		await _frames(10)
	print("\n== every panel the column holds")
	for panel: Node in column.get_children():
		if panel is Control:
			_read(panel as Control, false)
	print("")
	print("tool_fold: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


static func _named(panel: Control) -> String:
	var script: Script = panel.get_script()
	return script.resource_path.get_file().get_basename() if script != null else panel.get_class()


## [param panel]'s chevrons: one, first in its title's row; where it is drawn
## ([param drawn]), that row the panel's top one and the chevron beside the title.
func _read(panel: Control, drawn: bool) -> void:
	var folds: Array[Control] = []
	_folds_in(panel, folds)
	if folds.is_empty():
		return
	var title: Label = _first_words(panel)
	var fold: Control = folds[0]
	var head: Node = fold.get_parent()
	_check("%s: one chevron (%d), first in the row of its title \"%s\" (%s)" % [_named(panel), folds.size(),
		title.text if title != null else "", "its own" if title != null and head == title.get_parent()
		else "a row of %s" % ", ".join(_words_of(head))], folds.size() == 1 and title != null
		and head == title.get_parent() and fold.get_index() == 0)
	if not drawn or not panel.is_visible_in_tree() or title == null:
		return
	# In the right column's tab (uxfixK): the column folds by its own chevron
	# and the tab says the tool's name, so the panel's chevron and title stand
	# down. The Booklet keeps its column beside the page, chevron and all.
	if bool(_main.call("_tools_lent")):
		var inspector: Control = (_main.get("_frame") as Node).get("inspector")
		var tab: String = str(inspector.call("tool_shown"))
		_check("%s: in the right column, its chevron and title stand down and its tab says \"%s\""
			% [_named(panel), tab], not fold.is_visible_in_tree() and not title.is_visible_in_tree()
			and not tab.is_empty())
		return
	var top: float = panel.get_global_rect().position.y
	var at: Rect2 = fold.get_global_rect()
	var words: Rect2 = title.get_global_rect()
	_check("%s: the chevron at the panel's head (%d below its top) level with its title (%d and %d)"
		% [_named(panel), at.position.y - top, at.get_center().y, words.get_center().y],
		fold.is_visible_in_tree() and at.position.y - top < 48.0
		and absf(at.get_center().y - words.get_center().y) <= 4.0)


func _folds_in(at: Node, out: Array[Control]) -> void:
	for child: Node in at.get_children():
		# The panel's fold (Main's FoldRail.fold_button, named Fold), "Hide
		# Stress" as every fold says it (uxfixM; it was "Hide Stress to the
		# left rail").
		if child is Button and child.name == &"Fold" and str((child as Button).tooltip_text).begins_with("Hide "):
			out.append(child as Control)
		_folds_in(child, out)


## The first Label under [param at] in the order it is drawn, top down.
static func _first_words(at: Node) -> Label:
	for child: Node in at.get_children():
		if child is Label:
			return child as Label
		var inner: Label = _first_words(child)
		if inner != null:
			return inner
	return null


static func _words_of(row: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for child: Node in row.get_children():
		if child is Button and not (child as Button).text.is_empty():
			out.append((child as Button).text)
		elif child is Label:
			out.append((child as Label).text)
	return out


func _picture(called: String, panels: Array[Control]) -> void:
	if _pictures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var size: Vector2i = root.size
	DirAccess.make_dir_recursive_absolute(_pictures)
	var shot: String = _pictures.path_join("%s_%dx%d.png" % [called, size.x, size.y])
	root.get_texture().get_image().save_png(shot)
	print("  picture: %s" % shot)
	for panel: Control in panels:
		var box: Rect2 = panel.get_global_rect()
		print("  (%s at %d,%d %dx%d)" % [_named(panel), box.position.x, box.position.y, box.size.x, box.size.y])
