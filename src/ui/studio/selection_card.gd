## What is selected, down the right of the studio's frame (studioshell,
## 12-06), as the approved target draws it: the part's picture, name, number
## and size; its colour, one row of swatches of the colours it was made in,
## the selection's own ringed, and All for every colour; where it stands and
## how it is turned as compact fields (BwField) a row each; its step,
## "− Step 4 + of 12"; and a note on it, one field. No prose: what a control
## does is its tooltip.
##
## What the properties' panel also said and did is elsewhere in the frame:
## Joined, Lock, Hide and Hinge are the selection's bar and its More (the
## part's menu), and the floor and the model's size are the status line's.
## Worked out only while it is in sight, when the selection or the model
## changes, never every frame.
extends ScrollContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The most swatches of the colours a part was made in, as many of them in
## sight as the row has room for.
const SWATCHES_MOST := 30
const SWATCH := 22.0

var shell: Shell
var thumbnails: PartThumbnails
## Every colour brought into sight, the full grid ("All 320").
var all_colours: Callable
## How many colours there are in all, for "All 320".
var colours_total: Callable
## A colour clicked: painted on the selection (Main._on_color_chosen and
## Main._on_swatch_pressed, as the colour grid's swatches paint).
var paint: Callable
## A note typed on the part and Enter pressed: pinned to it as File,
## Comments… pins one (Together.pin_comment); true when it was.
var pin_note: Callable
## As tall as what it shows, up to [member most_share] of its parent's
## height (down the right, the folded tree under it): set as a scroll that
## filled its share, its Notes were scrolled out of sight under a scroll bar
## that hid the ends of its rows.
var fit_tall: bool = false
var most_share: float = 0.8

var _column: VBoxContainer
var _picture: ThumbTile
var _title: Label
var _number: Label
var _colour_name: Label
var _colour_code: Label
var _all: Button
var _swatches: HBoxContainer
var _swatch_room: Control
var _made_in: Label
var _place: HBoxContainer
var _turn: GridContainer
var _x: SpinBox
var _y: SpinBox
var _z: SpinBox
var _yaw: SpinBox
var _tilt: SpinBox
var _roll: SpinBox
var _step_row: HBoxContainer
var _step_head: HBoxContainer
var _step: Label
var _step_of: Label
var _note: LineEdit
var _note_field: BwField
var _note_head: HBoxContainer
var _swatch_group := ButtonGroup.new()
var _at := Vector3.ZERO
var _facing: float = 0.0
var _tilted := Vector2.ZERO
var _shown_for: String = ""
var _swatches_for: String = ""
var _brick_id: int = 0


func _ready() -> void:
	name = "SelectionCard"
	theme = StudioLook.theme()
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column = VBoxContainer.new()
	_column.theme_type_variation = &"DialogColumn"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_column)

	var head := HBoxContainer.new()
	head.theme_type_variation = &"TitleRow"
	_column.add_child(head)
	_picture = ThumbTile.new()
	_picture.name = "part_picture"
	_picture.custom_minimum_size = Vector2(56, 56)
	head.add_child(_picture)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	_title = Label.new()
	_title.theme_type_variation = &"DockTitle"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(_title)
	_number = Label.new()
	_number.theme_type_variation = &"StatusText"
	_number.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(_number)

	# COLOUR, and All at its end: every colour, the full grid.
	var colour_head: HBoxContainer = _header("Colour")
	_all = Button.new()
	_all.name = "inspect_all_colours"
	_all.theme_type_variation = &"QuietButton"
	_all.tooltip_text = tr("Every colour, to paint the selection or for the next part")
	FocusGuard.by_keyboard(_all)
	_all.pressed.connect(func() -> void:
		if all_colours.is_valid():
			all_colours.call())
	colour_head.add_child(_all)
	var colour_row := HBoxContainer.new()
	colour_row.theme_type_variation = &"ToolRow"
	_column.add_child(colour_row)
	_colour_name = Label.new()
	_colour_name.theme_type_variation = &"DockTitle"
	_colour_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_colour_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	colour_row.add_child(_colour_name)
	_colour_code = Label.new()
	_colour_code.theme_type_variation = &"StatusText"
	colour_row.add_child(_colour_code)
	# One row in a box of its own height, as wide as the column makes it: its
	# swatches never widen the column; those past its edge are left out.
	_swatch_room = Control.new()
	_swatch_room.clip_contents = true
	_swatch_room.custom_minimum_size.y = SWATCH
	_swatch_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swatch_room.resized.connect(_fit_swatches)
	_column.add_child(_swatch_room)
	_swatches = HBoxContainer.new()
	_swatches.theme_type_variation = &"ToolRow"
	_swatch_room.add_child(_swatches)
	_made_in = Label.new()
	_made_in.theme_type_variation = &"StatusText"
	_column.add_child(_made_in)

	_header("Position")
	_place = HBoxContainer.new()
	_place.theme_type_variation = &"ToolRow"
	_column.add_child(_place)
	_x = _number_field(_place, "X", "Across, in LDU (a stud is 20)")
	_y = _number_field(_place, "Y", "Up from the baseplate, in LDU (a plate is 8)")
	_z = _number_field(_place, "Z", "Front to back, in LDU (a stud is 20)")
	for spin: SpinBox in [_x, _y, _z]:
		spin.value_changed.connect(func(_value: float) -> void: _moved())
	_turn = GridContainer.new()
	_turn.columns = 3
	_column.add_child(_turn)
	_yaw = _number_field(_turn, "Turn", "Which way it faces, in degrees about the up axis")
	_tilt = _number_field(_turn, "Tilt", "Tipped forward, in degrees")
	_roll = _number_field(_turn, "Roll", "Rolled sideways, in degrees")
	_yaw.value_changed.connect(func(_value: float) -> void: _turned())
	for spin: SpinBox in [_tilt, _roll]:
		spin.value_changed.connect(func(_value: float) -> void: _tipped())

	# STEP, "of 12" at its end; − Step 4 + under it.
	_step_head = _header("Step")
	_step_of = Label.new()
	_step_of.theme_type_variation = &"StatusText"
	_step_head.add_child(_step_of)
	_step_row = HBoxContainer.new()
	_step_row.theme_type_variation = &"ToolRow"
	_column.add_child(_step_row)
	_step_row.add_child(_step_button("step_earlier", "−"))
	_step = Label.new()
	_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_row.add_child(_step)
	_step_row.add_child(_step_button("step_later", "+"))

	_note_head = _header("Notes")
	_note_field = BwField.text("", tr("A note on this part"))
	_note_field.name = "inspect_note_field"
	_note_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_child(_note_field)
	_note_field.get_node("%Label").visible = false
	_note = _note_field.text_box()
	_note.name = "inspect_note"
	_note.accessibility_name = tr("Notes")
	_note.tooltip_text = tr("A comment pinned to this part, for you and anyone building it with you: Enter pins it")
	_note.text_submitted.connect(_pin_note)

	shell.builder.selection_changed.connect(func(_count: int) -> void: refresh())
	shell.world.rebuilt.connect(func(_b: int, _batches: int, _t: int) -> void: refresh())
	if shell.inspector != null:
		shell.inspector.steps_planned.connect(_on_steps_planned)
	visibility_changed.connect(refresh)
	if fit_tall:
		size_flags_vertical = Control.SIZE_FILL
		_column.minimum_size_changed.connect(_fit_tall)
		if get_parent() is Control:
			(get_parent() as Control).resized.connect(_fit_tall)
	refresh()


func _fit_tall() -> void:
	var room: float = (get_parent() as Control).size.y * most_share if get_parent() is Control else 0.0
	var want: float = _column.get_combined_minimum_size().y if _column.visible else 0.0
	custom_minimum_size.y = minf(want, room) if room > 0.0 else want


## A section's header, in capitals as the target sets them, in a row a
## control can sit at the end of.
func _header(words: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	_column.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"PanelTitle"
	label.text = tr(words)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


## A number field, its word above it: three to a row in the column's width
## (a word beside each box made the row wider than the column).
func _number_field(into: Container, words: String, says: String) -> SpinBox:
	var field: BwField = BwField.number(words, -1000000.0, 1000000.0, 0.01, "")
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.tooltip_text = tr(says)
	into.add_child(field)
	var spin: SpinBox = field.control as SpinBox
	spin.get_line_edit().theme_type_variation = &"InspectNumber"
	spin.tooltip_text = tr(says)
	spin.select_all_on_focus = true
	return spin


func _step_button(command: String, words: String) -> Button:
	var button := Button.new()
	button.name = "inspect_" + command
	button.theme_type_variation = &"IconButton"
	button.text = words
	button.custom_minimum_size = Vector2(30, 30)
	var said: Variant = shell.command(command)
	button.tooltip_text = said.words if said != null else command
	FocusGuard.by_keyboard(button)
	button.pressed.connect(func() -> void:
		shell.run(command)
		refresh())
	return button


## Shown again for the selection as it is now, while it is in sight.
func refresh() -> void:
	if shell == null or not is_visible_in_tree():
		return
	var ids: Array = shell.builder.selection.keys()
	var bricks: Array[BrickWorld.Brick] = []
	for id: Variant in ids.slice(0, 1 if ids.size() == 1 else 64):
		var brick: BrickWorld.Brick = shell.world.get_brick(int(id))
		if brick != null:
			bricks.append(brick)
	if fit_tall:
		_fit_tall.call_deferred()
	if bricks.is_empty():
		_column.visible = false
		return
	_column.visible = true
	var first: BrickWorld.Brick = bricks[0]
	var key: String = "%s|%d|%d|%s" % [str(ids.size()), first.id, first.color_code, str(first.transform)]
	if key == _shown_for:
		return
	_shown_for = key
	var library: PartLibrary = shell.library
	var info: PartLibrary.PartInfo = library.parts.get(first.part_id)
	var one: bool = ids.size() == 1
	_brick_id = first.id if one else 0
	_picture.visible = one and thumbnails != null
	if _picture.visible:
		# The parts browser's own tile picture (PartsDock.Cell.bind): drawn
		# with its print, shown at once where it is drawn already, asked for
		# where not; the header showed none (the lead's walk, 12-06).
		var printed: bool = info != null and info.decor() != 0
		_picture.show_part(first.part_id, first.color_code, printed, true)
		var ready: ImageTexture = thumbnails.peek(first.part_id, first.color_code, printed)
		if ready == null:
			ready = thumbnails.request(first.part_id, first.color_code, printed)
		if ready != null:
			_picture.show_picture(ready, false)
		thumbnails.watch(self, [_picture] as Array[ThumbTile])
	_title.text = (Inventory._tidy(info.name) if info != null else first.part_id) if one \
		else Counted.of(ids.size(), "part")
	# "3032 · 4 × 6 studs, 1 plate high": its number and its size.
	var size: String = ModelSize.of_bricks([first], library).studs_words() if one else ""
	_number.text = (first.part_id.trim_suffix(".dat") + ((" · " + size) if not size.is_empty() else "")) \
		if one else ""
	_show_colour(first, info)
	for row: Control in [_place, _turn]:
		row.visible = one
	if one:
		_set_place(first.transform.origin, Inspector._yaw_of(first.transform.basis),
			Inspector._tilt_of(first.transform.basis))
	_note_field.visible = one and pin_note.is_valid()
	_note_head.visible = _note_field.visible
	_show_step(first.id if one else 0)


## "− Step 4 + of 12" for the part, once the steps are planned.
func _show_step(brick_id: int) -> void:
	var said: String = str(shell.inspector.call("_step_words", brick_id)) \
		if brick_id != 0 and shell.inspector != null else ""
	# "Step 4 of 12 in the instructions": its two numbers.
	var numbers: PackedStringArray = said.trim_prefix("Step ").trim_suffix(" in the instructions").split(" of ")
	var known: bool = numbers.size() == 2 and numbers[0].is_valid_int() and numbers[1].is_valid_int()
	if known:
		_step.text = tr("Step %d") % int(numbers[0])
		_step_of.text = tr("of %d") % int(numbers[1])
	_step_row.visible = known
	_step_head.visible = known


## The steps are planned the first time they are asked for, a light slice a
## frame, and said once planned (Inspector.steps_planned): only the step asked
## again, as the whole card made again under a press took its swatch away
## before the release, and the click painted nothing. Asked again three times
## half a second apart, the step of the first part clicked after a model
## opened never came where the plan took longer (6685-1 on a loaded box,
## clickfast).
func _on_steps_planned() -> void:
	if _brick_id != 0 and is_visible_in_tree():
		_show_step(_brick_id)


## The colour by name, and a row of swatches of the colours the part was
## made in, its own ringed: one click paints the selection.
func _show_colour(first: BrickWorld.Brick, info: PartLibrary.PartInfo) -> void:
	var library: PartLibrary = shell.library
	var colour: PartLibrary.BrickColor = library.color(first.color_code)
	_colour_name.text = colour.name.replace("_", " ")
	_colour_name.tooltip_text = ("LEGO® %s" % colour.lego_name.replace("_", " ")) \
		if not colour.lego_name.is_empty() else ""
	_colour_code.text = "LDraw %d" % colour.code
	var total: int = int(colours_total.call()) if colours_total.is_valid() else 0
	if total <= 0:
		total = library.colors.size()
	_all.text = tr("All %d") % total
	_all.visible = all_colours.is_valid()
	# Made again only for another part or colour: a move or a turn keeps the
	# swatch a press may be on.
	var swatches_for: String = "%s|%d" % [first.part_id, first.color_code]
	if swatches_for == _swatches_for:
		return
	_swatches_for = swatches_for
	for child: Node in _swatches.get_children():
		_swatches.remove_child(child)
		child.queue_free()
	var codes: Array[int] = [first.color_code]
	if info != null:
		for code: int in info.colors:
			if code != first.color_code:
				codes.append(code)
	for code: int in codes.slice(0, SWATCHES_MOST):
		_swatches.add_child(_swatch(code, code == first.color_code))
	_fit_swatches()
	_made_in.text = (tr("Made in %s") % Counted.of(info.colors.size(), "colour")) \
		if info != null and not info.colors.is_empty() else ""
	_made_in.visible = not _made_in.text.is_empty()


## As many swatches as one row has room for, the selection's own first.
func _fit_swatches() -> void:
	if _swatches == null:
		return
	var room: float = _swatch_room.size.x
	var gap: float = float(_swatches.get_theme_constant("separation"))
	var fit: int = maxi(1, floori((room + gap) / (SWATCH + gap)))
	for n: int in _swatches.get_child_count():
		(_swatches.get_child(n) as Control).visible = n < fit


## A swatch: a square of the colour, the chosen one ringed in the accent. A
## picture button, so no box of its own is drawn round it.
func _swatch(code: int, chosen: bool) -> TextureButton:
	var colour: PartLibrary.BrickColor = shell.library.color(code)
	var button := TextureButton.new()
	button.set_meta("code", code)
	button.toggle_mode = true
	button.button_group = _swatch_group
	button.set_pressed_no_signal(chosen)
	button.custom_minimum_size = Vector2(SWATCH, SWATCH)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.texture_normal = _swatch_picture(colour.rgb, false)
	button.texture_hover = _swatch_picture(colour.rgb, true)
	button.texture_pressed = _swatch_picture(colour.rgb, true)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "%s (%d)" % [colour.name.replace("_", " "), code]
	button.accessibility_name = button.tooltip_text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		if paint.is_valid():
			paint.call(code)
		_shown_for = ""
		# After the press is done with the button: made again, it goes.
		refresh.call_deferred())
	return button


static var _pictures: Dictionary = {}


## A swatch's square of colour, made once for each colour.
static func _swatch_picture(colour: Color, ringed: bool) -> Texture2D:
	var key: String = colour.to_html() + ("r" if ringed else "")
	if _pictures.has(key):
		return _pictures[key]
	# A square of the colour with a light edge, so black reads on the dark
	# column; ringed, the accent round it and a gap, as the target's chosen one.
	const SIDE := 24
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var inset: int = 3
	image.fill_rect(Rect2i(inset, inset, SIDE - inset * 2, SIDE - inset * 2), colour)
	for n: int in range(inset, SIDE - inset):
		for edge: Vector2i in [Vector2i(n, inset), Vector2i(n, SIDE - inset - 1), Vector2i(inset, n),
				Vector2i(SIDE - inset - 1, n)]:
			image.set_pixelv(edge, colour.lerp(Color.WHITE, 0.3))
	if ringed:
		var accent := Color(0.949, 0.804, 0.216)
		for n: int in SIDE:
			for edge: Vector2i in [Vector2i(n, 0), Vector2i(n, SIDE - 1), Vector2i(0, n), Vector2i(SIDE - 1, n)]:
				image.set_pixelv(edge, accent)
	var picture := ImageTexture.create_from_image(image)
	_pictures[key] = picture
	return picture


func _set_place(at: Vector3, facing: float, tilted: Vector2) -> void:
	_at = at
	_facing = facing
	_tilted = tilted
	var across: float = float(EditVerbs.SNAPS[shell.verbs.snap][0])
	var up: float = float(EditVerbs.SNAPS[shell.verbs.snap][1])
	for pair: Array in [[_x, at.x, across], [_y, at.y, up], [_z, at.z, across]]:
		var spin: SpinBox = pair[0]
		spin.custom_arrow_step = float(pair[2])
		spin.set_value_no_signal(snappedf(float(pair[1]), 0.01))
	for pair: Array in [[_yaw, facing], [_tilt, tilted.x], [_roll, tilted.y]]:
		var spin: SpinBox = pair[0]
		spin.step = 0.1
		spin.custom_arrow_step = shell.verbs.turn_step
		spin.set_value_no_signal(snappedf(float(pair[1]), 0.1))


## A number typed or stepped: the selection moved by the difference, as the
## properties' boxes move it (Builder.move_selection_by), or put back.
func _moved() -> void:
	var by := Vector3(_x.value, _y.value, _z.value) - _at
	for n: int in 3:
		if absf(by[n]) <= 0.0051:
			by[n] = 0.0
	if by.length() < 0.005:
		return
	if shell.builder.move_selection_by(by) > 0:
		shell.verbs.edited.call()
		shell.bar.say("moved to %s, %s, %s" % [_num(_x.value), _num(_y.value), _num(_z.value)])
	else:
		shell.bar.say("no room there")
	_shown_for = ""
	refresh()


func _turned() -> void:
	var by: float = _yaw.value - _facing
	if is_zero_approx(by):
		return
	if shell.builder.turn_selection_by(by) > 0:
		shell.verbs.edited.call()
		shell.bar.say("turned %+d°" % roundi(by))
	else:
		shell.bar.say("no room to turn it there")
	_shown_for = ""
	refresh()


func _tipped() -> void:
	var to := Vector2(_tilt.value, _roll.value)
	if to.is_equal_approx(_tilted):
		return
	var turn: Basis = Nests.turned(_facing, to.x, to.y) * Nests.turned(_facing, _tilted.x, _tilted.y).inverse()
	if shell.builder.turn_selection_basis(turn, "tipped %+d°, rolled %+d°"
			% [roundi(to.x - _tilted.x), roundi(to.y - _tilted.y)]) > 0:
		shell.verbs.edited.call()
		shell.bar.say("tilted %d°, rolled %d°" % [roundi(to.x), roundi(to.y)])
	else:
		shell.bar.say("no room to tip it there")
	_shown_for = ""
	refresh()


## The note typed, pinned to the part (one undo, as File, Comments… pins).
func _pin_note(text: String) -> void:
	if _brick_id == 0 or text.strip_edges().is_empty() or not pin_note.is_valid():
		return
	if bool(pin_note.call(_brick_id, text)):
		_note.text = ""
		shell.bar.say("note pinned to it")


static func _num(value: float) -> String:
	return String.num(snappedf(value, 0.01), 2)


## The swatches in sight, by colour code.
func swatches_by_colour() -> Dictionary:
	var out: Dictionary = {}
	for swatch: Node in _swatches.get_children():
		if swatch.has_meta("code") and not swatch.is_queued_for_deletion():
			out[int(swatch.get_meta("code"))] = swatch
	return out


## The boxes by the names the properties' had (prop_x and the rest), for the
## checks and the page that type into them.
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree() or not _place.visible:
		return {}
	return {"prop_x": _x, "prop_y": _y, "prop_z": _z, "prop_turn": _yaw, "prop_tilt": _tilt,
		"prop_roll": _roll, "prop_colour": _colour_name, "inspect_note": _note,
		"inspect_all_colours": _all}
