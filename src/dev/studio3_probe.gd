## The frame's look finished to the layout (studio3, 12-07; docs/STUDIO_LAYOUT.md
## and docs/layout/desk.png): the inspector's Position and Rotation as plain
## number fields with the axis's letter inside, in studs, plates and degrees,
## that move the part when typed in or dragged on and undo in one step (a tilt
## of 30° typed tips it 30° off the grid, handbuild_probe's until reds18); its
## Step a stepper; its Colour the swatches and one link; the parts' palette at
## the left panel's foot, never a part; the search's words in its field and
## the tiles' counts inside their corners.
##
##   godot --path . --resolution 1440x900 --script src/dev/studio3_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh studio3_probe
extends SceneTree

const SelectionCard := preload("res://src/ui/studio/selection_card.gd")

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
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
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var shell: Shell = _main.get("_shell")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_check("the model is on the screen (%d parts)" % world.brick_count(), world.brick_count() > 0)
	var chosen: BrickWorld.Brick = null
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick and str((brick as BrickWorld.Brick).part_id).begins_with("3004"):
			chosen = brick
			break
	_check("a Brick 1 x 2 in the model", chosen != null)
	if chosen == null:
		_finish()
		return
	builder.select_brick(chosen.id, false)
	await _settle()
	var card: Control = _main.get("_selection_card")
	var fields: Dictionary = card.call("controls_by_name")
	await _inspector(shell, builder, world, chosen, card, fields)
	await _several_colours(shell, builder, world, card)
	await _palette(shell, builder)
	_search_and_tiles()
	await _simple(shell)
	_finish()


## Simple in the frame (studio3): the left panel filled as Full's, the app
## bar Full's, the empty plate's hint on the status line's left.
func _simple(shell: Shell) -> void:
	builder_clear()
	_main.call("use_controls", &"simple")
	for _n: int in 1200:
		if SimpleMore.ordered():
			break
		await process_frame
	await _settle()
	await _settle()
	var layer: Node = _main.get("_simple")
	var grid: GridContainer = layer.get("_parts_row") as GridContainer
	var tiles: int = (layer.get("_tiles") as Array).size()
	var side: float = (grid.get_child(0) as Control).size.x if grid != null and grid.get_child_count() > 0 else 0.0
	_check("Simple's parts are Full's grid, three across (%d tiles, %.0f wide each)" % [tiles, side],
		grid != null and grid.columns == 3 and side >= 70.0)
	_check("...filled with the kind's parts once in order (%d, ordered %s)" % [tiles, SimpleMore.ordered()],
		tiles > 6)
	var chips: Array = (layer.get("_tabs") as Array).filter(func(tab: Variant) -> bool:
		return (tab as Control).is_visible_in_tree())
	# Full's chips, each whole inside the panel, wrapping where they must.
	var panel: Rect2 = (_main.get("_frame").get("left") as Control).get_global_rect()
	var whole: bool = chips.size() == 5
	var cut: Array[String] = []
	for chip: Variant in chips:
		var button := chip as Button
		var font: Font = button.get_theme_font(&"font")
		var words: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size(&"font_size")).x
		var box: StyleBox = button.get_theme_stylebox(&"normal")
		if not panel.encloses(button.get_global_rect()) or words > button.size.x - box.get_minimum_size().x + 1.0:
			cut.append(button.text)
		whole = whole and button.theme_type_variation == &"Chip"
	_check("the kinds Full's chips, each whole in the panel (cut: %s)" % ", ".join(cut), whole and cut.is_empty())
	var bar: ModelBar = _main.get("_bar")
	_check("Simple's app bar is Full's: the menus and the search, no Save of its own",
		bar.menus.is_visible_in_tree() and bar.finder.is_visible_in_tree()
		and not bar.save_button.is_visible_in_tree())
	# Simple's line on the status line's left, its own; nothing over the model.
	await _settle()
	var resting: String = str(shell.status.fields().get("line", ""))
	var pill: Control = layer.get("_pill")
	_check("Simple's own hint on the status line's left (\"%s\"), not Full's" % resting,
		not resting.begins_with("Select:") and (resting.is_empty() or not resting.contains("Ctrl-drag")))
	_check("no pill of Simple's over the model", pill == null or not pill.is_visible_in_tree())
	layer.call("_say", "Simple leaves 2 parts as they are (in sub-assemblies, locked, tilted or bendy): Full changes them")
	await _settle()
	var said_now: String = str(shell.status.fields().get("line", ""))
	_check("what Simple says is the status line's (\"%s\"), nothing over the model" % said_now,
		said_now.begins_with("Simple leaves") and (pill == null or not pill.is_visible_in_tree()))
	await _shot("1440x900_simple_filled")
	# The plate emptied (one step, undone after): its hint on the left.
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	builder.select_bricks((world.get("_bricks") as Dictionary).keys())
	builder.remove_selection()
	var said: String = ""
	for _n: int in 400:
		said = str(shell.status.fields().get("line", ""))
		if said.contains("pick a part"):
			break
		await process_frame
	_check("the empty plate's hint on the status line's left (\"%s\", %d parts)" % [said, world.brick_count()],
		said.contains("pick a part") and world.brick_count() == 0)
	await _shot("1440x900_simple_empty")
	shell.run("undo")
	await _settle()
	_main.call("use_controls", &"full")
	await _settle()


func builder_clear() -> void:
	(_main.get("_builder") as Builder).clear_selection()


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			out = arg.trim_prefix("--pictures=")
	if out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out)
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(out.path_join(name + ".png")) == OK:
		print("    picture: %s" % out.path_join(name + ".png"))


## Position, Rotation and Step as desk.png draws them, and what they do.
func _inspector(shell: Shell, builder: Builder, world: BrickWorld, chosen: BrickWorld.Brick, card: Control,
		fields: Dictionary) -> void:
	var x: SpinBox = fields.get("prop_x")
	var y: SpinBox = fields.get("prop_y")
	var turn: SpinBox = fields.get("prop_turn")
	_check("Position and Rotation are in the inspector", x != null and y != null and turn != null)
	if x == null or y == null or turn == null:
		return
	var at: Vector3 = chosen.transform.origin
	var words: String = x.get_line_edit().text
	print("    X reads \"%s\", Y \"%s\", Z \"%s\"; turn \"%s\" (at %s LDU)" % [words, y.get_line_edit().text,
		(fields["prop_z"] as SpinBox).get_line_edit().text, turn.get_line_edit().text, at])
	_check("X is in studs, Y in plates (%s, %s for %s LDU)" % [x.value, y.value, at],
		is_equal_approx(x.value, at.x / 20.0) and is_equal_approx(y.value, at.y / 8.0))
	var plain: bool = true
	for spin: SpinBox in [x, y, fields["prop_z"], turn, fields["prop_tilt"], fields["prop_roll"]]:
		var said: String = spin.get_line_edit().text
		if said.ends_with(".0") or said.ends_with(".0°") or said.contains(".00"):
			plain = false
	_check("every number written plainly: \"%s\", never \"%s.0\"" % [words, words], plain)
	_check("the turns in degrees (\"%s\")" % turn.get_line_edit().text, turn.get_line_edit().text.ends_with("°"))
	var arrows: int = x.get_theme_constant(&"buttons_width")
	_check("no spinner arrows: the box keeps no room for them (%d)" % arrows, arrows == 0)
	var box: Control = x.get_parent().get_parent()
	var letter: Label = x.get_parent().get_node("letter")
	_check("the axis's letter inside the field (%s in %s)" % [letter.get_global_rect(), box.get_global_rect()],
		box.get_global_rect().encloses(letter.get_global_rect()) and letter.text == "X")
	_check("the number right-aligned in the field", x.alignment == HORIZONTAL_ALIGNMENT_RIGHT)

	# Typed: some studs along X where it has room (the car's other parts are
	# in the way of some), then undone.
	var depth: int = builder.history_depth()
	var edit: LineEdit = x.get_line_edit()
	var moved: Vector3 = at
	var by: float = 0.0
	for studs: float in [3.0, -3.0, 6.0, -6.0]:
		edit.grab_focus()
		await _frames(3)
		edit.text = SelectionCard.AxisBox.said(at.x / 20.0 + studs)
		edit.text_submitted.emit(edit.text)
		await _settle()
		moved = world.get_brick(chosen.id).transform.origin
		by = studs
		if not moved.is_equal_approx(at):
			break
	_check("X typed %s studs on moves it %s LDU across (%s to %s)" % [by, by * 20.0, at, moved],
		is_equal_approx(moved.x - at.x, by * 20.0) and is_equal_approx(moved.z, at.z))
	_check("...one step in the history (%d)" % (builder.history_depth() - depth),
		builder.history_depth() - depth == 1)
	_check("...and the field says so (\"%s\")" % edit.text, edit.text == SelectionCard.AxisBox.said(at.x / 20.0 + by))
	edit.release_focus()
	shell.run("undo")
	await _settle()
	_check("Undo takes the typed move back (%s)" % world.get_brick(chosen.id).transform.origin,
		world.get_brick(chosen.id).transform.origin.is_equal_approx(at))

	# Dragged on the letter: three steps of the snap to the right, one undo.
	depth = builder.history_depth()
	var from: Vector2 = letter.get_global_rect().get_center()
	_press(letter, from, true)
	for n: int in range(1, 4):
		var motion := InputEventMouseMotion.new()
		motion.position = from + Vector2(8.0 * n, 0.0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		letter.gui_input.emit(motion)
		await _frames(3)
	_press(letter, from + Vector2(24.0, 0.0), false)
	await _settle()
	var dragged: Vector3 = world.get_brick(chosen.id).transform.origin
	var across: float = float(EditVerbs.SNAPS[shell.verbs.snap][0])
	_check("dragging on X's letter moves the part three snaps across (%s to %s, a snap %s)"
		% [at, dragged, across], is_equal_approx(dragged.x - at.x, across * 3.0))
	_check("...the whole drag one step in the history (%d)" % (builder.history_depth() - depth),
		builder.history_depth() - depth == 1)
	shell.run("undo")
	await _settle()
	_check("Undo takes the whole drag back (%s)" % world.get_brick(chosen.id).transform.origin,
		world.get_brick(chosen.id).transform.origin.is_equal_approx(at))

	# Typed turn: 90° about the up axis.
	var facing: float = turn.value
	var turn_edit: LineEdit = turn.get_line_edit()
	turn_edit.grab_focus()
	await _frames(3)
	turn_edit.text = str(int(facing + 90.0))
	turn_edit.text_submitted.emit(turn_edit.text)
	await _settle()
	var now: float = Inspector._yaw_of(world.get_brick(chosen.id).transform.basis)
	_check("Rotation's Y typed 90° more turns it (%s to %s)" % [facing, now],
		absf(wrapf(now - facing - 90.0, -180.0, 180.0)) < 0.5)
	turn_edit.release_focus()
	shell.run("undo")
	await _settle()

	# Typed tilt: Rotation's X at 30° tips it 30° off the grid, as a hinged
	# panel is (handbuild_probe's, re-homed in reds19). Lifted clear of the
	# car first by Y, so the tip puts no corner through its neighbours.
	var tilt: SpinBox = fields.get("prop_tilt")
	var y_edit: LineEdit = y.get_line_edit()
	var stood: Transform3D = world.get_brick(chosen.id).transform
	depth = builder.history_depth()
	y_edit.grab_focus()
	await _frames(3)
	y_edit.text = SelectionCard.AxisBox.said(at.y / 8.0 + 40.0)
	y_edit.text_submitted.emit(y_edit.text)
	await _settle()
	var lifted: Vector3 = world.get_brick(chosen.id).transform.origin
	_check("Y typed 40 plates up lifts it clear (%s to %s)" % [at, lifted], is_equal_approx(lifted.y - at.y, 320.0))
	y_edit.release_focus()
	var tilt_edit: LineEdit = tilt.get_line_edit() if tilt != null else null
	if tilt_edit != null:
		tilt_edit.grab_focus()
		await _frames(3)
		tilt_edit.text = "30"
		tilt_edit.text_submitted.emit("30")
		await _settle()
		tilt_edit.release_focus()
	var tipped: Vector2 = Inspector._tilt_of(world.get_brick(chosen.id).transform.basis)
	_check("Rotation's X typed 30° tips it 30° off the grid (%.1f°, the box says %s)" % [tipped.x,
		tilt_edit.text if tilt_edit != null else "?"], tilt != null and absf(tipped.x - 30.0) < 0.5
		and absf(tilt.value - 30.0) < 0.5)
	_check("...lifted and tipped, two steps in the history (%d)" % (builder.history_depth() - depth),
		builder.history_depth() - depth == 2)
	shell.run("undo")
	await _settle()
	shell.run("undo")
	await _settle()
	_check("two undos put it back as it stood (%s)" % world.get_brick(chosen.id).transform.origin,
		world.get_brick(chosen.id).transform.is_equal_approx(stood))

	# The stepper and the colour block.
	var stepper: Control = _find(card, "inspect_stepper")
	var step: Label = _find(card, "inspect_step") as Label
	var earlier: Button = _find(card, "inspect_step_earlier") as Button
	_check("the Step is one stepper, − %s + (%s)" % [step.text if step != null else "?",
		stepper.theme_type_variation if stepper != null else &""],
		stepper != null and stepper.is_visible_in_tree() and stepper.theme_type_variation == &"Stepper"
		and step.text.begins_with("Step ") and step.text.contains(" of ")
		and earlier != null and earlier.theme_type_variation == &"StepperButton"
		and stepper.get_global_rect().encloses(earlier.get_global_rect()))
	var said: PackedStringArray = []
	_words_of(card, said)
	var clutter: Array[String] = []
	for line: String in said:
		if line.begins_with("LDraw ") or line.begins_with("Made in ") or line.begins_with("All 3"):
			clutter.append(line)
	_check("the Colour block holds no LDraw number or \"Made in\" (%s)" % ", ".join(clutter), clutter.is_empty())
	var all: Button = fields.get("inspect_all_colours")
	_check("one link to every colour: \"%s\"" % (all.text if all != null else ""),
		all != null and all.is_visible_in_tree() and all.text == tr("All colours"))
	# The model's facts below, reachable: the body scrolls.
	var scroll: ScrollContainer = _find(_main.get("_frame").get("inspector"), "Scroll") as ScrollContainer
	var facts: Control = _find(_main.get("_frame").get("inspector"), "Facts")
	# Since splitpanel the facts are the split's region under the selection,
	# in sight in the inspector unless folded to their title.
	var panel: Control = _main.get("_frame").get("inspector")
	var inside: bool = scroll != null and facts != null \
		and (scroll.get_global_rect().encloses(facts.get_global_rect())
		or scroll.get_v_scroll_bar().max_value > scroll.size.y
		or (facts.is_visible_in_tree() and panel.get_global_rect().grow(0.5).encloses(facts.get_global_rect())))
	_check("the model's facts are in sight or the body scrolls to them (facts %s, shown %s, in %s; body %s)" % [
		facts.get_global_rect() if facts != null else Rect2(), facts.is_visible_in_tree() if facts != null else false,
		panel.get_global_rect(), scroll.get_global_rect() if scroll != null else Rect2()], inside)


## Several parts selected (docshots2, 12-08): in one colour, the card names
## it; in more than one, it says how many, names them on rest and rings no
## swatch. Ten parts in Light and Dark Bluish Grey and Black said "Light
## Bluish Grey", the first part's, with its swatch ringed as theirs.
func _several_colours(shell: Shell, builder: Builder, world: BrickWorld, card: Control) -> void:
	var by_colour: Dictionary = {}
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			var code: int = (brick as BrickWorld.Brick).color_code
			if not by_colour.has(code):
				by_colour[code] = []
			(by_colour[code] as Array).append((brick as BrickWorld.Brick).id)
	var same: Array = []
	var mixed: Array = []
	for code: Variant in by_colour:
		var ids: Array = by_colour[code]
		if same.is_empty() and ids.size() >= 2:
			same = ids.slice(0, 2)
		if mixed.size() < 3:
			mixed.append(ids[0])
	_check("the model has two parts of one colour and three colours (%d colours)" % by_colour.size(),
		same.size() == 2 and mixed.size() == 3)
	if same.size() != 2 or mixed.size() != 3:
		return
	var said: Label = card.get("_colour_name")
	builder.select_bricks(same)
	await _settle()
	# Named with its LDraw code, "0 Black" (PartWords.colour_coded, lduinspector).
	var one_colour: String = PartWords.colour_coded(shell.library.color(world.get_brick(int(same[0])).color_code))
	var rung: int = 0
	for swatch: Variant in (card.call("swatches_by_colour") as Dictionary).values():
		if (swatch as BaseButton).button_pressed:
			rung += 1
	_check("two parts of one colour: the card names it, \"%s\" (says \"%s\"), its swatch ringed (%d)"
		% [one_colour, said.text, rung], said.text == one_colour and rung == 1)
	builder.select_bricks(mixed)
	await _settle()
	var names := PackedStringArray()
	for id: Variant in mixed:
		names.append(PartWords.colour_coded(shell.library.color(world.get_brick(int(id)).color_code)))
	rung = 0
	for swatch: Variant in (card.call("swatches_by_colour") as Dictionary).values():
		if (swatch as BaseButton).button_pressed:
			rung += 1
	_check("three parts in three colours: \"%s\", never the first's \"%s\" (says \"%s\", on rest \"%s\"), no swatch ringed (%d)"
		% [Counted.of(3, "colour"), names[0], said.text, said.tooltip_text, rung],
		said.text == Counted.of(3, "colour") and said.tooltip_text == ", ".join(names) and rung == 0)
	builder_clear()
	await _settle()


## The left panel's foot: the colour palette, never a part.
func _palette(shell: Shell, builder: Builder) -> void:
	var dock: Control = _main.call("parts_dock")
	var foot: Control = _find(dock, "Palette")
	_check("the parts' foot is the palette", foot != null and foot.is_visible_in_tree())
	if foot == null:
		return
	var said: PackedStringArray = []
	_words_of(foot, said)
	print("    the foot says: %s" % " | ".join(said))
	var library: PartLibrary = _main.get("_library")
	var held: PartLibrary.BrickColor = library.color(builder.held_color)
	_check("the foot names the colour for new parts (%s)" % PartsDock.colour_said(held),
		said.has(PartsDock.colour_said(held)))
	var part_words: bool = false
	for line: String in said:
		if line.contains("Brick") or line.contains("Plate") or line.contains(" · 3"):
			part_words = true
	_check("the foot never names a part", not part_words and _find(foot, "", ThumbTile) == null)
	var link: Button = _find(foot, "PaletteAll") as Button
	_check("\"%s\" at its end" % (link.text if link != null else ""), link != null and link.text.begins_with("All ")
		and link.text.ends_with(" colours"))
	var grid: GridContainer = _find(foot, "PaletteColours") as GridContainer
	var swatches: int = grid.get_child_count() if grid != null else 0
	_check("a grid of swatches ten across (%d across, %d swatches)" % [grid.columns if grid != null else 0, swatches],
		grid != null and grid.columns == 10 and swatches == 20)
	var pills: Array[String] = []
	for line: String in said:
		if line.begins_with("+"):
			pills.append(line)
	_check("no \"+N\" pill (%s)" % ", ".join(pills), pills.is_empty())
	# A swatch pressed: the colour for new parts, named at the foot.
	var blue: Button = _find(grid, "Colour1") as Button
	if blue != null:
		blue.pressed.emit()
		await _settle()
		said.clear()
		_words_of(foot, said)
		_check("a swatch pressed is the colour for new parts, named at the foot (%s)" % " | ".join(said),
			builder.held_color == 1 and said.has(PartsDock.colour_said(library.color(1))))
		(_find(grid, "Colour4") as Button).pressed.emit()
		await _settle()


## The search's words fit its field; the tiles' counts sit inside their corners.
func _search_and_tiles() -> void:
	var dock: Control = _main.call("parts_dock")
	var named: Dictionary = dock.call("controls_by_name")
	var search: LineEdit = named.get("parts_search")
	var font: Font = search.get_theme_font(&"font")
	var wide: float = font.get_string_size(search.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		search.get_theme_font_size(&"font_size")).x
	var box: StyleBox = search.get_theme_stylebox(&"normal")
	var room: float = search.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	_check("the search says \"%s\", %.0f wide in its %.0f" % [search.placeholder_text, wide, room],
		wide <= room and search.placeholder_text.begins_with("Search ") and not search.placeholder_text.contains(":"))
	var grid: Control = named.get("parts_list")
	var badges: int = 0
	var out: Array[String] = []
	for cell: Variant in grid.call("visible_cells"):
		var badge: Control = (cell as Object).get("badge")
		if badge == null or not badge.visible:
			continue
		badges += 1
		var tile: Rect2 = (cell as Control).get_global_rect()
		var at: Rect2 = badge.get_global_rect()
		if at.position.y - tile.position.y < 6.0 or tile.end.x - at.end.x < 6.0:
			out.append("%s %s in %s" % [badge.call("get_text"), at, tile])
	_check("%d tiles' counts sit inside their corners, clear of the edge (%s)" % [badges, ", ".join(out)],
		badges > 0 and out.is_empty())


func _press(control: Control, at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	press.global_position = at
	control.gui_input.emit(press)


func _find(from: Node, named: String, kind: Variant = null) -> Node:
	if from == null:
		return null
	for child: Node in from.get_children():
		if (not named.is_empty() and str(child.name) == named) or (kind != null and is_instance_of(child, kind)):
			return child
		var found: Node = _find(child, named, kind)
		if found != null:
			return found
	return null


func _words_of(from: Node, into: PackedStringArray) -> void:
	var control := from as Control
	if control != null and not control.is_visible_in_tree():
		return
	if from is Label and not (from as Label).text.is_empty():
		into.append((from as Label).text)
	elif from is Button and not (from as Button).text.is_empty():
		into.append((from as Button).text)
	for child: Node in from.get_children():
		_words_of(child, into)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	if _failures == 0:
		print("studio3 probe: the inspector, the palette and the parts' search keep desk.png")
	else:
		print("studio3 probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
