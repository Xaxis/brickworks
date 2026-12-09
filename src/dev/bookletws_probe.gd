## The Booklet as one workspace, and Brickify and Page setup on the one
## dialog (bookletws, 12-09; uxaudit5 items 1 and 9), at a desk:
##
##   godot --path . --resolution 1440x900 --script src/dev/bookletws_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh bookletws_probe --pictures=DIR
##   PROBE_SIZE=1180x820 tools/probe.sh bookletws_probe --pictures=DIR
##
## uxaudit5 #9: Brickify was a panel of the HUD with no dim behind it, its
## Brickify and Cancel scrolled out of sight under seven settings; Page setup
## a dialog with no foot, Margins a bare "9.0", Page colour a bar the
## dialog's width. Here a model is brought in as the File menu's Brickify
## brings one: its dialog dims the window, its title and × are the dialog's,
## and Cancel and Brickify stand in its foot inside the window; laid, it
## stands aside under the bar with Done in its foot and the build in plain
## view; Done puts it away. Page setup's foot has Cancel and Done, Margins
## says mm beside its number, the colours are swatches; a margin changed and
## Cancel puts the page back as it was, one undo gone, and Done keeps one.
##
## uxaudit5 #1: the Booklet was a third column beside the parts and the
## inspector, its page drawn 420 wide in a dark field, Page setup a dialog over
## it, Print a browser tab of its own. Here, on the house (71 parts) and the
## corner shop (797): the tool bar's Booklet folds the parts and the inspector
## to their rails and the page is drawn big in the middle with the timeline's
## steps under it; the panel's head has its two sections, This step and Page
## setup, and Page setup… opens the section, not a dialog; Print and Save as
## PDF are the panel's foot, Print the primary; closing the Booklet brings the
## sides back as they were. The pictures are taken dark and then light.
## --pictures=DIR (not --out, the app's export) takes a picture of each.
extends SceneTree

var _main: Node
var _shell: Shell
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"
var _size: String = ""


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
	# The pointer off everything, so no tooltip stands in the picture.
	root.warp_mouse(Vector2(root.size.x - 4, root.size.y - 4))
	await _frames(8)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("bookletws_%s_%s_%s.png" % [_size, _theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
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
	(_main.get("_store") as ModelStore).keeps = false
	_shell = _main.get("_shell") as Shell
	print("bookletws: a %s window" % _size)
	await _open("res://models/house.ldr", 20)
	for theme: String in ["dark", "light"]:
		_theme = theme
		ThemeChoice.choose(theme)
		await _frames(20)
		print("\n-- %s --" % theme)
		await _brickify(theme == "dark")
		await _open("res://models/house.ldr", 20)
		await _page_setup()
		await _booklet("house")
	_theme = "dark"
	ThemeChoice.choose("dark")
	await _open("res://models/corner_shop.ldr", 700)
	await _booklet("corner_shop")
	print("\nbookletws: %d failures" % _failures)
	print("bookletws: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _open(path: String, least: int) -> void:
	_main.call("_open", path)
	for _n: int in 1800:
		await process_frame
		if (_main.get("_world") as BrickWorld).brick_count() > least:
			break
	await create_timer(1.0).timeout


## Whether [param control] is shown and whole inside the window.
func _in_window(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree():
		return false
	var at: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
	return Rect2(Vector2.ZERO, Vector2(root.size)).grow(0.5).encloses(at)


## The window's rect of [param control], whatever layer it is drawn in.
static func _rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


# -- uxaudit5 #9: Brickify -----------------------------------------------------


func _brickify(lay: bool) -> void:
	print("\nBrickify, as File › Import › 3D model to brickify brings one in")
	var dialog: BrickifyDialog = _main.get("_brickify") as BrickifyDialog
	if not _check("Brickify is made", dialog != null):
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://tests/fixtures/brickify/bunny.obj")
	var why: String = await dialog.take(bytes, "bunny.obj")
	await _frames(20)
	var held: BwPanel = BwPanel.of(dialog)
	_check("it is a dialog's body (BwPanel), up: %s" % why, held != null and held.is_open())
	if held == null or not held.is_open():
		return
	var face: Control = held.dialog.get_node(^"%Panel") as Control
	var scrim: Control = held.dialog.get_node(^"%Scrim") as Control
	_check("the window behind it is dimmed", scrim.is_visible_in_tree())
	_check("its title is the dialog's: \"%s\"" % dialog.title_now(), dialog.title_now().contains("bunny"))
	var go: Button = dialog.controls_by_name().get("brickify_go") as Button
	var cancel: Button = dialog.controls_by_name().get("brickify_cancel") as Button
	_check("Brickify and Cancel are in the foot, inside the window and the dialog (%s, %s in %s)"
		% [str(_rect(go)) if go else "-", str(_rect(cancel)) if cancel else "-", str(_rect(face))],
		_in_window(go) and _in_window(cancel) and _rect(face).grow(0.5).encloses(_rect(go))
		and _rect(face).grow(0.5).encloses(_rect(cancel)) and held.dialog.held_foot() != null
		and held.dialog.held_foot().is_ancestor_of(go))
	_check("Brickify is the primary", go != null and go.theme_type_variation == &"PrimaryButton")
	await _shot("brickify")
	if not lay:
		cancel.pressed.emit()
		await _frames(20)
		_check("Cancel puts it away", not dialog.visible and not held.is_open())
		return
	dialog.set_studs(10)
	go.pressed.emit()
	var began: int = Time.get_ticks_msec()
	await _frames(5)
	while (dialog.is_busy() or dialog.visible and not dialog.landed()) \
			and Time.get_ticks_msec() - began < 240000:
		await process_frame
	await _frames(30)
	if not _check("the bunny is laid in %d s" % ((Time.get_ticks_msec() - began) / 1000), dialog.landed()):
		return
	var done: Button = dialog.controls_by_name().get("brickify_done") as Button
	var middle: Vector2 = Vector2(root.size) * 0.5
	_check("laid, it stands aside with no dim, the middle of the window clear (%s)" % str(_rect(face)),
		not scrim.is_visible_in_tree() and not _rect(face).has_point(middle))
	_check("Done is its foot's primary, in the window", _in_window(done)
		and done.theme_type_variation == &"PrimaryButton" and not _in_window(go))
	await _shot("brickify_laid")
	done.pressed.emit()
	await _frames(20)
	_check("Done puts it away", not dialog.visible and not held.is_open())


# -- uxaudit5 #9 and #1: Page setup ---------------------------------------------


func _page_setup() -> void:
	var setup: PageSetupDialog = _shell.call("_page_setup") as PageSetupDialog
	if not _check("Page setup is made", setup != null):
		return
	# As a phone (or a window with no Booklet panel) has it, a dialog; then,
	# where there is one, the Booklet's section.
	var section: Control = setup.section
	setup.section = null
	await _page_setup_dialog(setup)
	setup.section = section
	if section != null:
		await _page_setup_section(setup)


## The unit beside a number of Page setup's, and its colours as swatches.
func _page_setup_fields(setup: PageSetupDialog) -> void:
	var margin: SpinBox = setup.get("_margin") as SpinBox
	var unit: Label = margin.get_parent().get_child(1) as Label if margin.get_parent().get_child_count() > 1 \
		else null
	_check("Margins says its unit beside its number: \"%s\"" % (unit.text if unit else ""),
		unit != null and unit.text == "mm" and unit.is_visible_in_tree())
	var colour: ColorPickerButton = setup.get("_colour") as ColorPickerButton
	_check("Page colour is a swatch (%.0f wide), its code beside it" % colour.size.x,
		colour.size.x <= 80.0 and colour.get_meta(&"code", null) is Label)


func _page_setup_section(setup: PageSetupDialog) -> void:
	print("\nPage setup… under the studio's frame")
	var builder: Builder = _main.get("_builder") as Builder
	var was: float = BookletSheet.of(_main.get("_world") as BrickWorld).margin
	var steps: StepsBar = _main.get("_steps") as StepsBar
	_shell.run("booklet_page_setup")
	for _n: int in 600:
		await process_frame
		if steps.booklet_open() and steps.section() == "setup":
			break
	await create_timer(1.0).timeout
	_check("it is the Booklet's Page setup section, beside the page, no dialog over it",
		steps.booklet_open() and steps.section() == "setup" and setup.face() == steps.setup_section
		and setup.showing() and BwDialog.open_now().is_empty())
	_page_setup_fields(setup)
	await _shot("page_setup_section")
	var depth: int = builder.history_depth()
	(setup.get("_margin") as SpinBox).value = was + 2.0
	await _frames(4)
	_check("a margin changed is made at once, one undo (%d)" % (builder.history_depth() - depth),
		builder.history_depth() == depth + 1)
	builder.undo()
	await _frames(4)
	setup.close()
	await _frames(6)
	_check("closed, the Booklet shows the step's section", steps.section() == "step")
	await _main.call("toggle_booklet")
	await _frames(20)


func _page_setup_dialog(setup: PageSetupDialog) -> void:
	print("\nPage setup… as a dialog")
	var builder: Builder = _main.get("_builder") as Builder
	var depth: int = builder.history_depth()
	var was: float = BookletSheet.of(_main.get("_world") as BrickWorld).margin
	if not _check("Build › Booklet page › Page setup… runs", _shell.run("booklet_page_setup")):
		return
	await _frames(20)
	if not _check("it is up", setup.showing()):
		return
	_page_setup_fields(setup)
	var margin: SpinBox = setup.get("_margin") as SpinBox
	var feet: Array[Button] = setup.foot_buttons()
	_check("its foot has Cancel and Done, inside the window", feet.size() == 2
		and _in_window(feet[0]) and _in_window(feet[1]) and feet[1].theme_type_variation == &"PrimaryButton")
	await _shot("page_setup")
	margin.value = was + 2.0
	await _frames(4)
	var changed: float = BookletSheet.of(_main.get("_world") as BrickWorld).margin
	feet[0].pressed.emit()
	await _frames(20)
	var now: float = BookletSheet.of(_main.get("_world") as BrickWorld).margin
	_check("a margin changed (%.1f) and Cancel: the page as it was (%.1f), history as deep (%d)"
		% [changed, now, builder.history_depth() - depth],
		is_equal_approx(changed, was + 2.0) and is_equal_approx(now, was)
		and builder.history_depth() == depth and not setup.showing())
	_shell.run("booklet_page_setup")
	await _frames(20)
	(setup.get("_margin") as SpinBox).value = was + 1.0
	await _frames(4)
	setup.foot_buttons()[1].pressed.emit()
	await _frames(20)
	_check("Done keeps it: %.1f, one undo" % BookletSheet.of(_main.get("_world") as BrickWorld).margin,
		is_equal_approx(BookletSheet.of(_main.get("_world") as BrickWorld).margin, was + 1.0)
		and builder.history_depth() == depth + 1)
	builder.undo()
	await _frames(4)


# -- uxaudit5 #1: the Booklet workspace ------------------------------------------


func _booklet(model: String) -> void:
	print("\nthe Booklet on the %s" % model)
	var steps: StepsBar = _main.get("_steps") as StepsBar
	if not steps.has_method(&"show_section"):
		return
	# The sides open first, as a builder has them, so their coming back is
	# seen: a check that found them shut already proved nothing. Under 1350
	# across they take turns, the inspector in the parts' place.
	for side: String in ["left", "right"]:
		if not bool(_main.call("side_open", side)):
			_main.call("unfold_side", side)
	await _frames(30)
	var left: bool = bool(_main.call("side_open", "left"))
	var right: bool = bool(_main.call("side_open", "right"))
	_check("before it opens, the sides are open (left %s, right %s)" % [left, right],
		(left and right) if root.size.x >= 1350 else (left or right))
	await _main.call("toggle_booklet")
	for _n: int in 600:
		await process_frame
		if steps.booklet_open():
			break
	await create_timer(1.5).timeout
	await _frames(20)
	_check("the tool bar's Booklet opens it", steps.booklet_open())
	_check("the parts and the inspector fold to their rails (left %s, right %s)"
		% [_main.call("side_open", "left"), _main.call("side_open", "right")],
		not bool(_main.call("side_open", "left")) and not bool(_main.call("side_open", "right")))
	var page: Control = _main.get("_booklet_page") as Control
	var canvas: Control = page.get("_canvas") as Control if page != null else null
	_check("the page is drawn big in the middle: %s of the window's %s" % [
		str(canvas.size) if canvas else "-", str(root.size)],
		canvas != null and canvas.is_visible_in_tree() and canvas.size.x >= root.size.x * 0.45)
	var named: Dictionary = steps.controls_by_name()
	var print_it: Button = named.get("booklet_print") as Button
	var pdf: Button = named.get("booklet_pdf") as Button
	_check("Print (the primary) and Save as PDF are the panel's foot, in the window",
		_in_window(print_it) and _in_window(pdf) and print_it.theme_type_variation == &"PrimaryButton")
	_check("its head has This step and Page setup", named.get("booklet_section_step") is Button
		and named.get("booklet_page_setup") is Button)
	await _shot("booklet_%s" % model)
	(named["booklet_page_setup"] as Button).pressed.emit()
	await _frames(20)
	_check("Page setup is a section of the panel", steps.section() == "setup"
		and steps.setup_section.is_visible_in_tree() and steps.setup_section.get_child_count() > 0)
	await _shot("booklet_%s_setup" % model)
	(named["booklet_section_step"] as Button).pressed.emit()
	await _frames(6)
	await _main.call("toggle_booklet")
	await _frames(30)
	_check("closed, the sides come back as they were (left %s, right %s)" % [left, right],
		not steps.booklet_open() and bool(_main.call("side_open", "left")) == left
		and bool(_main.call("side_open", "right")) == right)
