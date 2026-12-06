## What is selected, down the right of the studio's frame (studioshell,
## 12-06), as the approved target draws it: the part's picture, name and
## number; its colour as swatches of the colours it was made in, the
## selection's own lit; where it stands and how it is turned as compact
## fields (BwField); its step with earlier and later; and a note on it. No
## prose: what a control does is its tooltip.
##
## What the properties' panel also said and did is elsewhere in the frame:
## Joined, Lock, Hide and Hinge are the selection's bar and its More (the
## part's menu), and the floor and the model's size are the status line's.
## Worked out only while it is in sight, when the selection or the model
## changes, never every frame.
extends ScrollContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## The most swatches of the colours a part was made in shown at once.
const SWATCHES_MOST := 30
const SWATCH := 22.0

var shell: Shell
var thumbnails: PartThumbnails
## The full colour grid brought into sight ("All colours").
var all_colours: Callable
## A colour clicked: painted on the selection (Main._on_color_chosen and
## Main._on_swatch_pressed, as the colour grid's swatches paint).
var paint: Callable

var _column: VBoxContainer
var _picture: ThumbTile
var _title: Label
var _number: Label
var _colour_name: Label
var _swatches: GridContainer
var _made_in: Label
var _place: GridContainer
var _turn: GridContainer
var _x: SpinBox
var _y: SpinBox
var _z: SpinBox
var _yaw: SpinBox
var _tilt: SpinBox
var _roll: SpinBox
var _step_row: HBoxContainer
var _step_header: Label
var _step_tries: int = 0
var _step: Label
var _note: Button
var _swatch_group := ButtonGroup.new()
var _at := Vector3.ZERO
var _facing: float = 0.0
var _tilted := Vector2.ZERO
var _shown_for: String = ""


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
	_picture.custom_minimum_size = Vector2(64, 64)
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
	names.add_child(_number)

	_column.add_child(_header("Colour"))
	var colour_row := HBoxContainer.new()
	colour_row.theme_type_variation = &"ToolRow"
	_column.add_child(colour_row)
	_colour_name = Label.new()
	_colour_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colour_row.add_child(_colour_name)
	var all := Button.new()
	all.name = "inspect_all_colours"
	all.theme_type_variation = &"QuietButton"
	all.text = tr("All colours")
	all.tooltip_text = tr("Every colour, to paint the selection or for the next part")
	FocusGuard.by_keyboard(all)
	all.pressed.connect(func() -> void:
		if all_colours.is_valid():
			all_colours.call())
	all.visible = all_colours.is_valid()
	colour_row.add_child(all)
	_swatches = GridContainer.new()
	_swatches.columns = 10
	_column.add_child(_swatches)
	_made_in = Label.new()
	_made_in.theme_type_variation = &"StatusText"
	_column.add_child(_made_in)

	_column.add_child(_header("Position"))
	_place = GridContainer.new()
	_place.columns = 3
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

	_step_header = _header("Step")
	_column.add_child(_step_header)
	_step_row = HBoxContainer.new()
	_step_row.theme_type_variation = &"ToolRow"
	_column.add_child(_step_row)
	_step_row.add_child(_step_button("step_earlier", "−"))
	_step = Label.new()
	_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_row.add_child(_step)
	_step_row.add_child(_step_button("step_later", "+"))

	_column.add_child(_header("Notes"))
	_note = Button.new()
	_note.name = "inspect_note"
	_note.theme_type_variation = &"SecondaryButton"
	_note.text = tr("Add a note on it")
	_note.tooltip_text = tr("A comment pinned to this part, for you and anyone building it with you")
	_note.alignment = HORIZONTAL_ALIGNMENT_LEFT
	FocusGuard.by_keyboard(_note)
	_note.pressed.connect(func() -> void: shell.run("comments"))
	_column.add_child(_note)

	shell.builder.selection_changed.connect(func(_count: int) -> void: refresh())
	shell.world.rebuilt.connect(func(_b: int, _batches: int, _t: int) -> void: refresh())
	visibility_changed.connect(refresh)
	refresh()


func _header(words: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"SectionHeader"
	label.text = tr(words)
	return label


func _number_field(into: Container, words: String, says: String) -> SpinBox:
	var field: BwField = BwField.number(words, -1000000.0, 1000000.0, 0.01, "")
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.tooltip_text = tr(says)
	into.add_child(field)
	var spin: SpinBox = field.control as SpinBox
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
	_picture.visible = one and thumbnails != null
	if _picture.visible:
		_picture.show_part(first.part_id, first.color_code)
		thumbnails.watch(self, [_picture] as Array[ThumbTile])
	_title.text = (Inventory._tidy(info.name) if info != null else first.part_id) if one \
		else Counted.of(ids.size(), "part")
	_number.text = ("%s · BrickLink %s" % [first.part_id.trim_suffix(".dat"),
		first.part_id.trim_suffix(".dat")]) if one else ""
	_show_colour(first, info)
	for grid: Control in [_place, _turn]:
		grid.visible = one
	if one:
		_set_place(first.transform.origin, Inspector._yaw_of(first.transform.basis),
			Inspector._tilt_of(first.transform.basis))
	var step: String = str(shell.inspector.call("_step_words", first.id)) if one and shell.inspector != null else ""
	_step.text = step.trim_suffix(" in the instructions")
	_step_row.visible = not step.is_empty()
	_step_header.visible = _step_row.visible
	# The steps are planned the first time they are asked for, and said the
	# time after: asked again shortly, a few times at most.
	if one and step.is_empty() and _step_tries < 3:
		_step_tries += 1
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			_shown_for = ""
			refresh())
	elif not step.is_empty():
		_step_tries = 0


## The colour by name, and swatches of the colours the part was made in,
## its own lit: one click paints the selection.
func _show_colour(first: BrickWorld.Brick, info: PartLibrary.PartInfo) -> void:
	var library: PartLibrary = shell.library
	var colour: PartLibrary.BrickColor = library.color(first.color_code)
	_colour_name.text = "%s (%d)%s" % [colour.name.replace("_", " "), colour.code,
		(" · LEGO® %s" % colour.lego_name.replace("_", " ")) if not colour.lego_name.is_empty() else ""]
	for child: Node in _swatches.get_children():
		child.queue_free()
	var codes: Array[int] = []
	if info != null:
		for code: int in info.colors:
			codes.append(code)
	if not codes.has(first.color_code):
		codes.push_front(first.color_code)
	codes = codes.slice(0, SWATCHES_MOST)
	for code: int in codes:
		_swatches.add_child(_swatch(code, code == first.color_code))
	_made_in.text = (tr("Made in %s") % Counted.of(info.colors.size(), "colour")) \
		if info != null and not info.colors.is_empty() else ""
	_made_in.visible = not _made_in.text.is_empty()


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
		refresh())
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
		"prop_roll": _roll, "prop_colour": _colour_name, "inspect_note": _note}
