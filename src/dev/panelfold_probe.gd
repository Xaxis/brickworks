## Every panel of the studio folds and sizes one way (panelfold,
## 2026-11-13). The owner: the Colour section under the parts bin "needs
## to be collapsable and also resizable, such that A user can just minimize
## it to the bottom and B) so user can vertically resize it (to an extent)
## covering the parts picker submenu above it ... a consistent cohesive
## ui/ux pattern for our advanced panels" (PanelStack's header).
##
##   godot --path . --resolution 1280x720 --script src/dev/panelfold_probe.gd
##   PROBE_SIZE=1920x1080 tools/probe.sh panelfold_probe
##   tools/probe.sh panelfold_phone_probe     laid out for a finger, 390 x 844
##
## At a desk, the studio's frame (studio2, docs/STUDIO_LAYOUT.md): nothing is
## stacked down a side any more. The left panel's pages are Parts, its colours
## docked at its foot, Model, the tree the whole page, and Steps; the
## inspector is one zone. The columns of stacked sections this probe first
## sized (the bin over Colour, the model tree over the properties) are made
## and put out of sight (Main's _stack and _side), and were all it measured:
## 15 FAIL on every run since (apphunt3, 12-08), while View › Panels' Colour
## and Reset panel layout acted on those hidden sections alone. So, as a
## person meets it: no stacked section in sight; View, Panels, Colour shows
## the colours (the left panel open on Parts, the palette at its foot, the
## parts over it), ticked; Model tree shows the tree as the Model page, the
## whole page tall, no header or bar of a stack, and the inspector holds no
## tree; Reset panel layout opens the left panel folded on Model at a dragged
## width back on Parts at its first width. Each side's fold to its rail is
## sidefold_probe's. On a phone, the drawer's stack: Colour's header a
## fingertip tall, its handle a fingertip tall, a tap folds it to the
## drawer's foot, the handle dragged by a finger sizes it, and the colours
## never fill while the tree is open.
## Pictures go to shots/panelfold/<size>/; look at them.
extends SceneTree

const PART := "3001"

var _failures: int = 0
var _main: Node
var _shell: Node
var _bin: Control
var _stack: Container
var _phone: bool = false
var _tag: String = ""
var _shots: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_phone = args.has("--phone") or _finger()
	if _phone:
		Phone._on = 1
		Phone._wide = false
	var own: bool = _own_data_folder()
	ShellPrefs.kept_by_a_check = own
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("  no window: this probe needs one")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Account.where = "user://probe_session.json"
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
	_shell = _main.get("_shell")
	_bin = _main.get("_bin")
	_stack = _main.get("_stack")
	var size: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d%s" % [size.x, size.y, "_phone" if _phone else ""]
	_shots = ProjectSettings.globalize_path("res://shots/panelfold/%s/" % _tag)
	DirAccess.make_dir_recursive_absolute(_shots)
	print("  a %s window%s, data folder of its own: %s" % [_tag, ", laid out for a finger"
		if _phone else "", own])
	await _model()
	if _phone:
		await _phone_drawer()
	else:
		await _frame_sides()
		await _reset()
	_finish()


func _finish() -> void:
	print("")
	print("panelfold: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## The phone's script (panelfold_phone_probe) says so.
func _finger() -> bool:
	return false


# -- the studio's frame ----------------------------------------------------------


func _frame_sides() -> void:
	print("\n  the studio's frame: the colours and the model tree")
	var frame: Node = _main.get("_frame")
	if not _check("the studio's frame is up", frame != null):
		return
	var left: Control = frame.get("left")
	var dock: SideDock = _main.get("_bin_dock")
	var props: SideDock = _main.get("_props_dock")
	var side: Control = _main.get("_side")
	var tree: Control = _shell.get("outliner")
	await _shot("frame_at_first")
	_check("no stacked section in sight: the bin's column and the right one's put away (%s, %s)"
		% [_stack.is_visible_in_tree(), side.is_visible_in_tree() if side != null else false],
		not _stack.is_visible_in_tree() and (side == null or not side.is_visible_in_tree()))

	# Colour from View, Panels, with the left panel folded on its Model page.
	left.call("choose", "Model")
	_main.call("fold_side", "left")
	await _frames(20)
	var ran: bool = bool(_shell.call("run", "panel_colour"))
	await _frames(20)
	await _shot("colour_from_view")
	var browser: Control = _main.call("parts_dock")
	var foot: Control = browser.get("_hand") if browser != null else null
	var grid: Control = browser.get("_grid") if browser != null else null
	var panel: Rect2 = dock.get_global_rect()
	var palette_at: Rect2 = foot.get_global_rect() if foot != null else Rect2()
	_check(("View, Panels, Colour shows the colours: the left panel open on %s, the palette in sight at its "
		+ "foot (%s in the panel %s), the parts over it (%s)") % [str(left.call("chosen")),
		palette_at, panel, grid.get_global_rect() if grid != null else "none"],
		ran and dock.is_open() and str(left.call("chosen")) == "Parts" and foot != null
		and foot.is_visible_in_tree() and absf(palette_at.end.y - panel.end.y) < 24.0
		and palette_at.position.y > panel.position.y and grid != null and grid.is_visible_in_tree()
		and grid.get_global_rect().end.y <= palette_at.position.y + 1.0)
	_check("...and its row is ticked (%d)" % int(_shell.call("ticked", "panel_colour")),
		int(_shell.call("ticked", "panel_colour")) == 1)

	# The model tree from View, Panels: the Model page, whole.
	ran = bool(_shell.call("run", "panel_outliner"))
	await _frames(20)
	await _shot("tree_from_view")
	var holder: Control = tree.get_parent_control()
	var room: float = holder.size.y - _margins(holder) if holder != null else 0.0
	var head: Control = _head(tree)
	_check(("View, Panels, Model tree: the tree is the left panel's %s page, as tall as the page (%d of %d), "
		+ "no header or bar of a stack on it (%s, %s)") % [str(left.call("chosen")),
		roundi(tree.size.y), roundi(room), "a header" if head != null and head.visible else "no header",
		"a bar" if _bar_over(tree) != null else "no bar"],
		ran and str(left.call("chosen")) == "Model" and tree.is_visible_in_tree() and room > 0.0
		and tree.size.y >= room - 2.0 and (head == null or not head.visible) and _bar_over(tree) == null)
	_check("...and the inspector holds no model tree", props == null or not props.is_ancestor_of(tree))


## View, Panels, Reset panel layout: the left panel folded on its Model page
## at a width a person dragged, put back open on Parts at its first width.
func _reset() -> void:
	print("\n  View, Panels, Reset panel layout")
	var left: Control = (_main.get("_frame") as Node).get("left")
	var dock: SideDock = _main.get("_bin_dock")
	if not dock.is_open():
		_main.call("unfold_side", "left")
		await _frames(10)
	var first: float = dock.open_width()
	# A drag of its inner edge to 340 as the dock keeps it (SideDock's
	# sized_by_hand, kept as "parts_width"), then folded on Model.
	dock.set_open_width(340.0)
	dock.sized_by_hand.emit(340.0)
	left.call("choose", "Model")
	_main.call("fold_side", "left")
	await _frames(20)
	await _shot("before_reset")
	var in_menu: bool = false
	for item: Variant in Shell.SUBMENUS.get("panels", []):
		in_menu = in_menu or str(item) == "reset_panels"
	var ran: bool = bool(_shell.call("run", "reset_panels"))
	await _frames(20)
	await _shot("after_reset")
	_check("View, Panels holds Reset panel layout, and it ran (%s)" % ran, in_menu and ran)
	var palette: Object = _shell.get("palette")
	var found: Variant = palette.call("matches", "reset panel") if palette != null else []
	_check("Find a command finds it by \"reset panel\" (%s)" % str(found), "reset_panels" in found)
	_check(("...the left panel open again on %s at its first width (%d, at first %d; parts_width %s), "
		+ "the colours in sight") % [str(left.call("chosen")), roundi(dock.open_width()), roundi(first),
		str(ShellPrefs.value("parts_width"))],
		dock.is_open() and str(left.call("chosen")) == "Parts" and absf(dock.open_width() - first) < 1.0
		and is_zero_approx(float(ShellPrefs.value("parts_width")))
		and int(_shell.call("ticked", "panel_colour")) == 1)


# -- a phone's drawer ------------------------------------------------------------


func _phone_drawer() -> void:
	print("\n  a phone's drawer: the model tree, the properties, Colour")
	var dock: SideDock = _main.get("_bin_dock")
	dock.set_open(true, false)
	await _frames(40)
	var tree: Control = _shell.get("outliner")
	if not bool(tree.call("is_open")):
		tree.call("set_open", true)
	await _frames(20)
	var colours: Control = _bin.get("colours")
	var head: Control = _head(colours)
	var finger: float = Phone.px(root, Phone.TARGET)
	var start: float = colours.size.y
	await _shot("drawer_at_first")
	var button: Control = head.get("button") if head != null else null
	_check("Colour's header in the drawer is a fingertip tall (%s, a fingertip %d)" % [
		"%d" % roundi(button.size.y) if button != null else "no header", roundi(finger)],
		button != null and button.size.y >= finger - 1.0)
	_check("the colours never fill while the tree is open (Colour %d of the drawer's %d, the tree %d)"
		% [roundi(colours.size.y), roundi(_stack.size.y), roundi(tree.size.y)],
		colours.size.y < _stack.size.y * 0.5 and bool(tree.call("is_open")))
	_check("the drawer holds them all: Colour's foot at its foot, not past it (%d of %d)"
		% [roundi(colours.get_global_rect().end.y), roundi(_stack.get_global_rect().end.y)],
		absf(colours.get_global_rect().end.y - _stack.get_global_rect().end.y) < 1.0)
	var bar: Control = _bar_over(colours)
	_check("Colour's handle is a fingertip tall (%s)" % ("none" if bar == null
		else "%d" % roundi(bar.size.y)), bar != null and bar.size.y >= finger - 1.0)
	await _tap(_header_point(colours))
	await _shot("drawer_colour_folded")
	_check("a tap on its header folds Colour to it at the drawer's foot (%d tall, its foot at %d of %d)"
		% [roundi(colours.size.y), roundi(colours.get_global_rect().end.y),
		roundi(_stack.get_global_rect().end.y)], not _open(colours)
		and colours.size.y <= _head_tall(colours) + 16.0
		and absf(colours.get_global_rect().end.y - _stack.get_global_rect().end.y) < 1.0)
	await _tap(_header_point(colours))
	_check("...and a tap opens it as tall as it was (%d, was %d)" % [roundi(colours.size.y),
		roundi(start)], _open(colours) and absf(colours.size.y - start) < 1.0)
	# Every colour there is (All), so there are more to show than fit.
	var all: Button = _bin.get("_all_colours")
	await _tap(all.get_global_rect().get_center())
	await _frames(10)
	var before: float = colours.size.y
	bar = _bar_over(colours)
	# The tree open over it, there is no room to give: a drag up leaves it
	# as it stands, and never shorter (it gave the tree's last rows 7 px).
	await _finger_drag(_bar_point(bar, colours), -100.0)
	await _frames(10)
	_check("with the tree open over it, a drag up by a finger leaves Colour as tall, never shorter (%d, was %d; the tree %d)"
		% [roundi(colours.size.y), roundi(before), roundi(tree.size.y)],
		bar != null and colours.size.y >= before - 1.0)
	# The tree folded: its room is the properties', and theirs Colour's.
	await _tap(_header_point(tree))
	await _frames(10)
	before = colours.size.y
	bar = _bar_over(colours)
	await _finger_drag(_bar_point(bar, colours), -100.0)
	await _frames(10)
	await _shot("drawer_colour_dragged_up")
	var most: float = float(_stack.call("most_of", colours)) if _stack.has_method("most_of") else 0.0
	_check(("the tree folded, with every colour (All), Colour's handle dragged up 100 by a finger: "
		+ "Colour 100 taller (%d, was %d; its most %d, the tree %d)") % [roundi(colours.size.y),
		roundi(before), roundi(most), roundi(tree.size.y)],
		bar != null and not bool(tree.call("is_open"))
		and absf(colours.size.y - before - 100.0) < 2.0)
	# The tree opened again under a Colour dragged taller: both in the
	# drawer, nothing past its foot, Colour as tall as the drawer lets it.
	await _tap(_header_point(tree))
	await _frames(10)
	await _shot("drawer_tree_reopened")
	var foot: float = colours.get_global_rect().end.y
	_check("the tree opened again: it and Colour share the drawer, Colour's foot at the drawer's (%d of %d; Colour %d, at first %d; the tree %d)"
		% [roundi(foot), roundi(_stack.get_global_rect().end.y), roundi(colours.size.y),
		roundi(start), roundi(tree.size.y)], bool(tree.call("is_open"))
		and absf(foot - _stack.get_global_rect().end.y) < 1.0 and colours.size.y >= start - 1.0)
	await _tap(all.get_global_rect().get_center())


# -- helpers ---------------------------------------------------------------------


func _head(section: Control) -> Control:
	return section.get("section_head") as Control if section != null else null


func _head_tall(section: Control) -> float:
	var head: Control = _head(section)
	return (head.size.y if head != null else 0.0) + _margins(section)


func _margins(section: Control) -> float:
	var style: StyleBox = section.get_theme_stylebox(&"panel")
	return style.get_margin(SIDE_TOP) + style.get_margin(SIDE_BOTTOM) if style != null else 0.0


func _open(section: Control) -> bool:
	return bool(section.call("is_open")) if section.has_method("is_open") else true


## Where a person taps to fold a section: its header's name, or on a
## section with none, its name's label.
func _header_point(section: Control) -> Vector2:
	var head: Control = _head(section)
	if head != null:
		var button: Control = head.get("button")
		return (button if button != null else head).get_global_rect().get_center()
	for found: Node in section.find_children("*", "Label", true, false):
		if (found as Label).text in ["Colour", "Model tree", "Properties"]:
			return (found as Control).get_global_rect().get_center()
	return section.get_global_rect().position + Vector2(30, 12)


## The bar shown on [param section]'s edge to the one that fills.
func _bar_over(section: Control) -> Control:
	var stack: Node = section.get_parent()
	if stack == null or not stack.has_method("sections"):
		return null
	var sections: Array = stack.call("sections")
	var edges: Array[float] = [section.get_global_rect().position.y, section.get_global_rect().end.y]
	for child: Node in stack.get_children():
		var bar: Control = child as Control
		if bar == null or child in sections or not bar.is_visible_in_tree():
			continue
		var rect: Rect2 = bar.get_global_rect()
		for edge: float in edges:
			if edge >= rect.position.y - 1.0 and edge <= rect.end.y + 1.0:
				return bar
	return null


func _bar_point(bar: Control, _section: Control) -> Vector2:
	if bar == null:
		return Vector2.INF
	return bar.get_global_rect().get_center() + Vector2(40, 0)


func _tap(at: Vector2) -> void:
	if at == Vector2.INF:
		return
	_touch(at, true)
	await _frames(3)
	_touch(at, false)
	await _frames(8)


func _finger_drag(at: Vector2, by: float) -> void:
	if at == Vector2.INF:
		return
	_touch(at, true)
	await _frames(3)
	var steps: int = 12
	var now: Vector2 = at
	for step: int in steps:
		var next: Vector2 = at + Vector2(0, by * float(step + 1) / steps)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = _as_event(next)
		drag.relative = _as_event_by(next - now)
		drag.screen_relative = drag.relative
		Input.parse_input_event(drag)
		now = next
		await _frames(2)
	_touch(now, false)
	await _frames(8)


func _touch(at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = down
	touch.position = _as_event(at)
	Input.parse_input_event(touch)


func _as_event(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func _as_event_by(by: Vector2) -> Vector2:
	return root.get_final_transform().basis_xform(by)


## A few bricks, nothing selected.
func _model() -> void:
	_main.call("clear_model")
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	for x: int in [-80, 0, 80]:
		var where := Transform3D(Basis.IDENTITY, Vector3(x, 24, 0))
		var brick_id: int = world.add_brick(PART, 4, where)
		builder.register(brick_id, PART, where)
	builder.clear_selection()
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready():
			break
		await process_frame
	await _frames(30)


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = _shots + name + ".png"
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
