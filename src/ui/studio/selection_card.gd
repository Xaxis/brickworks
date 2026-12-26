## What is selected, down the right of the studio's frame (studioshell,
## 12-06), as the approved target draws it: the part's picture, name, number
## and size; its colour, the app's one row of colours (PartsBin.common_row),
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

const SWATCH := 22.0
## The most colours of several parts named on rest of their count.
const NAMED_MOST := 8
## A stud across and a plate up, in LDU: Position is in studs and plates.
const STUD := 20.0
const PLATE := 8.0
## Units of a drag on an axis's letter for each step of its number.
const SCRUB_UNITS := 8.0
## What each of Position's boxes says it is, in studs and plates and in LDU.
const PLACE_SAYS := ["Across, in studs", "Up from the baseplate, in plates (three to a brick)",
	"Front to back, in studs"]
const LDU_SAYS := ["LDraw's X, in LDU, as the part's line in the file writes it",
	"LDraw's Y, in LDU, as the part's line writes it: down is plus, a brick up is -24",
	"LDraw's Z, in LDU, as the part's line writes it"]


## An axis's number box (studio3): a SpinBox for its value and its typing
## (the checks and the page type into it so), drawn without arrows
## (AxisSpin) and its number as a person writes it, "2", "4.5", "90°", where
## a SpinBox writes "2.0" for every whole number.
class AxisBox extends SpinBox:
	var unit: String = ""
	## How many places after the point it shows at most: 6 in LDU, so a line's
	## "10.123456" reads as the file writes it (lduinspector).
	var places: int = 3

	func _ready() -> void:
		# A number taken (Enter, a drag) or the field entered: the box's own
		# "3.0" written plainly, a frame on, after the box has written it.
		value_changed.connect(func(_value: float) -> void: _tidy_later())
		get_line_edit().focus_entered.connect(_tidy_later)
		get_line_edit().text_submitted.connect(func(_words: String) -> void: _tidy_later())

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAW:
			tidy(false)

	func _tidy_later() -> void:
		await get_tree().process_frame
		if is_inside_tree():
			tidy(true)

	## The number written plainly: its unit while it is not being typed in.
	## Being typed in, only when [param taken] (a number just taken or the
	## field just entered) and the words are that number ("3.0"), never while
	## a person types.
	func tidy(taken: bool) -> void:
		var edit: LineEdit = get_line_edit()
		var focused: bool = edit.has_focus()
		var words: String = AxisBox.said(value, places) + ("" if focused else unit)
		if edit.text == words:
			return
		if focused and (not taken or not edit.text.is_valid_float()
				or not is_equal_approx(edit.text.to_float(), value)):
			return
		var all: bool = focused and edit.has_selection()
		edit.text = words
		if all:
			edit.select_all()

	static func said(number: float, places: int = 3) -> String:
		var words: String = (("%." + str(places) + "f") % number).rstrip("0").trim_suffix(".")
		return "0" if words == "-0" else words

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
var _all: Button
var _swatches: HBoxContainer
var _swatch_room: Control
var _place: Control
var _turn: Control
var _place_head: Control
var _turn_head: Control
## Position's units, studs · plates or LDU, kept for the device (ShellPrefs
## "position_ldu").
var _units: BwSegmented
## In LDU: the line's x, y and z as shown (LDraw's axes), and the turn from
## the line's space to the world's (ModelStore.line_place), what a number
## typed is moved from. Doubles: a Vector3 held "-56.000001" as -56.
var _line_at := PackedFloat64Array([0.0, 0.0, 0.0])
var _line_turn := Basis.IDENTITY
var _x: SpinBox
var _y: SpinBox
var _z: SpinBox
var _yaw: SpinBox
var _tilt: SpinBox
var _roll: SpinBox
## The joint the selection hangs from (docshots2, 12-08; the layout's
## Connection, under Rotation): Hinge, how far it stands swung about the
## hinge, pin, axle or clip it hangs from, in degrees off square, typed or
## dragged on as Rotation's numbers are, each swing one undo as J's; and
## Meet, for two parts, every hinge between them swung so they meet
## (HingeAlign). The old Properties' joint row: the frame put it away with
## Properties on 12-06, and the docs still sent people to it.
var _joint_head: HBoxContainer
var _joint_title: Label
var _joint: HBoxContainer
var _hinge_box: Control
var _hinge: SpinBox
## The angle shown, what a number typed is swung from.
var _hinged: float = 0.0
var _meet: Button
var _joint_room: Control
## The selection and the model the Hinge's angle was asked for, a frame on.
var _angle_for: Array = []
## The selection and model [method _joint_later] last asked about, and the
## selection the joint row was last shown for.
var _joint_asked: Array = []
var _joint_selection: int = -1
## The Step's stepper, − Step 5 of 16 +: one box.
var _stepper: PanelContainer
var _step: Label
## A drag on an axis's letter under way: the field, where it began, its
## number then and the history's depth, so the drag is one undo.
var _scrub_from: Dictionary = {}
var _note: LineEdit
var _note_field: BwField
var _note_head: HBoxContainer
var _swatch_group := ButtonGroup.new()
var _at := Vector3.ZERO
var _facing: float = 0.0
var _tilted := Vector2.ZERO
var _shown_for: String = ""
var _swatches_for: String = ""
## Each colour's swatch, made once and kept ([method _lay_row]), the codes of
## the row for the part now, and the density they were drawn at.
var _swatch_of: Dictionary = {}
var _row_codes: Dictionary = {}
var _swatch_dense: float = -1.0
## The colour the Colour row leads with and rings: the selection's own, -1
## for several colours.
var _row_lead: int = -1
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

	# Colour, its name muted beside it and one link to every colour at its
	# end (desk.png); under it a row of the colours the part is made in.
	var colour_head: HBoxContainer = _header("Colour")
	_colour_name = Label.new()
	_colour_name.theme_type_variation = &"PanelNote"
	_colour_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_colour_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	(colour_head.get_child(0) as Label).size_flags_horizontal = Control.SIZE_FILL
	colour_head.add_child(_colour_name)
	_all = Button.new()
	_all.name = "inspect_all_colours"
	_all.theme_type_variation = &"QuietButton"
	_all.text = tr("All colours")
	_all.tooltip_text = tr("Every colour, to paint the selection or for the next part")
	_all.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	FocusGuard.by_keyboard(_all)
	_all.pressed.connect(func() -> void:
		if all_colours.is_valid():
			all_colours.call())
	colour_head.add_child(_all)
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

	# Position in studs across and plates up, or in LDU as the part's line of
	# the file writes it (lduinspector, APP_UX15 F4: Studio's coordinates are
	# in LDU, Y down); Rotation in degrees: X | Y | Z, each a number box with
	# its axis's letter inside (desk.png).
	_place_head = _header("Position")
	_units = BwSegmented.make(PackedStringArray(["studs · plates", "LDU"]),
		1 if bool(ShellPrefs.value("position_ldu")) else 0, tr("Position units"))
	_units.name = "position_units"
	_units.names = PackedStringArray(["position_studs", "position_ldu"])
	_units.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_units.changed.connect(_units_chosen)
	_place_head.add_child(_units)
	_place = _axis_row()
	_x = _axis_field(_place, "X", PLACE_SAYS[0], "")
	_y = _axis_field(_place, "Y", PLACE_SAYS[1], "")
	_z = _axis_field(_place, "Z", PLACE_SAYS[2], "")
	_say_units()
	for spin: SpinBox in [_x, _y, _z]:
		spin.value_changed.connect(func(_value: float) -> void: _moved())
	_turn_head = _header("Rotation")
	_turn = _axis_row()
	_tilt = _axis_field(_turn, "X", "Tipped forward, in degrees", "°")
	_yaw = _axis_field(_turn, "Y", "Which way it faces, in degrees about the up axis", "°")
	_roll = _axis_field(_turn, "Z", "Rolled sideways, in degrees", "°")
	_yaw.value_changed.connect(func(_value: float) -> void: _turned())
	for spin: SpinBox in [_tilt, _roll]:
		spin.value_changed.connect(func(_value: float) -> void: _tipped())

	# The joint it hangs from: Hinge, θ in degrees off square, and Meet for
	# two parts, in one row (shown only where they apply).
	_joint_head = _header("Hinge")
	_joint_title = _joint_head.get_child(0) as Label
	_joint = _axis_row()
	_hinge = _axis_field(_joint, "θ", "How far it is turned about the hinge, pin, axle or clip it hangs "
		+ "from, in degrees off square: type an angle to swing it there", "°")
	_hinge.name = "prop_hinge"
	_hinge_box = _hinge.get_parent().get_parent()
	_hinge_box.name = "axis_hinge"
	_hinge.value_changed.connect(func(_value: float) -> void: _swung())
	_meet = Button.new()
	_meet.name = "prop_meet"
	_meet.theme_type_variation = &"SecondaryButton"
	_meet.text = tr("Meet")
	_meet.tooltip_text = tr("Swing the hinges, clips and turntables between the two selected parts so they "
		+ "meet: a ring closes, a wing meets its strut. One step to undo")
	_meet.accessibility_name = tr("Meet")
	_meet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_meet.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	FocusGuard.by_keyboard(_meet)
	_meet.pressed.connect(_met)
	_joint.add_child(_meet)
	# Hinge a third of the row, under Rotation's X; Meet, or the room where
	# it would be, the other two thirds.
	_joint_room = Control.new()
	_joint_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_joint.add_child(_joint_room)
	for wide: Control in [_meet, _joint_room]:
		wide.size_flags_stretch_ratio = 2.0
	_show_joint(false, false)

	# Its step in the instructions: one stepper, − Step 5 of 16 +.
	_stepper = PanelContainer.new()
	_stepper.name = "inspect_stepper"
	_stepper.theme_type_variation = &"Stepper"
	_column.add_child(_stepper)
	var step_row := HBoxContainer.new()
	step_row.theme_type_variation = &"ToolRow"
	_stepper.add_child(step_row)
	step_row.add_child(_step_button("step_earlier", "−"))
	_step = Label.new()
	_step.name = "inspect_step"
	_step.theme_type_variation = &"StepperText"
	_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	step_row.add_child(_step)
	step_row.add_child(_step_button("step_later", "+"))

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
	# A sub-assembly made of the selection, or taken apart: its name here.
	if shell.assemblies != null:
		shell.assemblies.changed.connect(refresh)
	shell.world.rebuilt.connect(func(_b: int, _batches: int, _t: int) -> void: refresh())
	if shell.inspector != null:
		shell.inspector.steps_planned.connect(_on_steps_planned)
	# A step edit moves no part: the step is asked again (Shell.steps_edited).
	shell.steps_edited.connect(_on_steps_planned)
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


## A row of three axis fields, each a third of the column.
func _axis_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ActionRow"
	_column.add_child(row)
	return row


## One axis's number (desk.png): a box with the axis's [param letter] muted at
## its left and the number at its right, no arrows. Typing a number and
## Enter moves or turns the part; dragging on the letter changes the number
## a snap's step every few units, the part following, the whole drag one
## undo. [param unit] follows the number ("°").
func _axis_field(into: Container, letter: String, says: String, unit: String) -> SpinBox:
	var box := PanelContainer.new()
	box.name = "axis_" + letter
	box.theme_type_variation = &"AxisField"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A field's height on the size scale (lookrules: it was 30).
	box.custom_minimum_size = Vector2(0, BwTokens.CONTROL)
	into.add_child(box)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	box.add_child(row)
	var name_of := Label.new()
	name_of.name = "letter"
	name_of.theme_type_variation = &"AxisLetter"
	name_of.text = letter
	name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_of.size_flags_vertical = Control.SIZE_FILL
	name_of.mouse_filter = Control.MOUSE_FILTER_STOP
	name_of.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	row.add_child(name_of)
	var spin := AxisBox.new()
	spin.theme_type_variation = &"AxisSpin"
	spin.unit = unit
	spin.min_value = -1000000.0
	spin.max_value = 1000000.0
	spin.step = 0.0
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.custom_minimum_size.x = 30.0
	spin.select_all_on_focus = true
	row.add_child(spin)
	_say_axis(spin, letter, says)
	var edit: LineEdit = spin.get_line_edit()
	edit.theme_type_variation = &"AxisNumber"
	edit.focus_entered.connect(func() -> void: box.theme_type_variation = &"AxisFieldFocus")
	edit.focus_exited.connect(func() -> void: box.theme_type_variation = &"AxisField")
	name_of.gui_input.connect(_scrub.bind(spin, letter))
	return spin


## What an axis's box, its letter and its number say it is: [param says].
## "X: Tipped forward, in degrees" to a screen reader, its letter and its
## words apart, so each is found in the languages ("X Tipped forward..." had
## no German).
static func _say_axis(spin: SpinBox, letter: String, says: String) -> void:
	var box: Control = spin.get_parent().get_parent()
	box.tooltip_text = box.tr(says)
	(spin.get_parent().get_child(0) as Control).tooltip_text = box.tr("%s: drag to change it") % box.tr(says)
	spin.tooltip_text = box.tr(says)
	spin.accessibility_name = "%s: %s" % [letter, box.tr(says)]


## Whether Position is in LDU (ShellPrefs "position_ldu").
func in_ldu() -> bool:
	return _units != null and _units.selected == 1


## Studs · plates or LDU chosen: kept for the device, and the boxes said and
## shown again in it.
func _units_chosen(index: int) -> void:
	ShellPrefs.put("position_ldu", index == 1)
	_say_units()
	_shown_for = ""
	refresh()


## Position's boxes said in the units chosen, and to how many places.
func _say_units() -> void:
	var says: Array = LDU_SAYS if in_ldu() else PLACE_SAYS
	for n: int in 3:
		var spin: AxisBox = [_x, _y, _z][n]
		spin.places = 6 if in_ldu() else 3
		_say_axis(spin, ["X", "Y", "Z"][n], str(says[n]))


## A drag on an axis's letter: the number a step for every few units across,
## the part moved or turned with it as it goes; let go, every move of the drag
## one undo.
func _scrub(event: InputEvent, spin: SpinBox, letter: String) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_scrub_from = {"spin": spin, "x": press.global_position.x, "value": spin.value,
				"depth": shell.builder.history_depth()}
		elif not _scrub_from.is_empty():
			var depth: int = int(_scrub_from["depth"])
			_scrub_from = {}
			shell.builder.fold_since(depth, "%s %s" % [tr("dragged"), letter])
		return
	var motion := event as InputEventMouseMotion
	if motion == null or _scrub_from.is_empty() or _scrub_from["spin"] != spin:
		return
	var steps: int = roundi((motion.global_position.x - float(_scrub_from["x"])) / SCRUB_UNITS)
	var to: float = float(_scrub_from["value"]) + steps * _scrub_step(spin)
	if not is_equal_approx(to, spin.value):
		spin.value = to


## How far a step of a drag on [param spin]'s letter goes: the snap's step
## across or up, in studs or plates; the turn's step in degrees.
func _scrub_step(spin: SpinBox) -> float:
	if spin in [_yaw, _tilt, _roll, _hinge]:
		return shell.verbs.turn_step
	var snap: Array = EditVerbs.SNAPS[shell.verbs.snap]
	if in_ldu():
		return float(snap[1]) if spin == _y else float(snap[0])
	return float(snap[1]) / PLATE if spin == _y else float(snap[0]) / STUD


func _step_button(command: String, words: String) -> Button:
	var button := Button.new()
	button.name = "inspect_" + command
	button.theme_type_variation = &"StepperButton"
	button.custom_minimum_size = Vector2(32, BwTokens.CONTROL_SMALL)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var said: Variant = shell.command(command)
	button.tooltip_text = said.words if said != null else command
	# A picture, its name the command's with its key (Keymap.spoken): its
	# words "+" were all a screen reader said of it (uxaudit6 #9).
	Icons.glyph_button(button, "plus" if words == "+" else "minus", Keymap.spoken(button.tooltip_text, command))
	FocusGuard.by_keyboard(button)
	button.pressed.connect(func() -> void:
		shell.run(command)
		refresh())
	return button


## Another language chosen: the card worked out again. The part's name
## (PartWords.shown) and its size are said in the language as the card is
## worked out, and it is worked out only when the selection changes, so a part
## selected across a change of language kept the last one's name: "Stein 2×4"
## in French (reds16, languages_probe).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_shown_for = ""
		refresh.call_deferred()


## Made ready while the studio is idle (Main._warm_panels), before any click
## shows it: the row of colours, the Common 20's swatches and their pictures,
## and every line of it measured once, its words shaped. The first click on a
## part paid for them (reds18, clickfast).
func warm() -> void:
	if shell == null or not is_inside_tree() or not _swatch_of.is_empty():
		return
	_lay_row()
	_column.get_combined_minimum_size()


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
		# A sub-assembly's name drawn as it is goes with it: its title said
		# "2 parts" in English in German after one was selected (reds4).
		_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		return
	_column.visible = true
	var first: BrickWorld.Brick = bricks[0]
	var one: bool = ids.size() == 1
	var codes: Array = [] if one else _selection_colours()
	# A whole sub-assembly taken by a click is named as one: "Wing", a
	# sub-assembly of 3 parts, as Properties named it before the frame. Its
	# card said "3 parts", so nothing on the screen but a passing status
	# line said a wing was what had been taken (reds6, assembly_probe). One
	# of a single part too, as the model tree names it: its card read the
	# part's name (reds4, languages_probe's "Probe group").
	var unit: String = shell.assemblies.selected_assembly() if shell.assemblies != null else ""
	var key: String = "%s|%d|%d|%s|%s|%s" % [str(ids.size()), first.id, first.color_code, str(first.transform),
		str(codes), unit]
	if key == _shown_for:
		return
	_shown_for = key
	var library: PartLibrary = shell.library
	var info: PartLibrary.PartInfo = library.parts.get(first.part_id)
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
		else:
			# Its shape in its colour while the picture comes, as the parts
			# bin's tiles and the step bar's show theirs (PartSketch): it was
			# a dark empty square until then, seconds on a big model in a
			# browser (uxaudit10, a Dark Bluish Grey Plate 6 x 16).
			ThumbTile.sketch_for(_picture, thumbnails)
		thumbnails.watch(self, [_picture] as Array[ThumbTile])
	_title.text = Assemblies.label(unit) if not unit.is_empty() \
		else (PartWords.shown(info.name, info.id) if info != null else first.part_id) if one \
		else Counted.of(ids.size(), "part")
	# Its builder's name, drawn as it is in any language (Language).
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if not unit.is_empty() \
		else Node.AUTO_TRANSLATE_MODE_INHERIT
	# "3032 · 4 × 6 studs, 1 plate high": its number and its size.
	var size: String = ModelSize.of_bricks([first], library).studs_words() if one else ""
	_number.text = ("Sub-assembly of 1 part" if one else "Sub-assembly of %d parts" % ids.size()) \
		if not unit.is_empty() \
		else (first.part_id.trim_suffix(".dat") + ((" · " + size) if not size.is_empty() else "")) if one \
		else ""
	_show_colour(first, codes)
	for row: Control in [_place, _turn, _place_head, _turn_head]:
		row.visible = one
	if one:
		_set_place(first.transform.origin, Inspector._yaw_of(first.transform.basis),
			Inspector._tilt_of(first.transform.basis), first)
	_note_field.visible = one and pin_note.is_valid()
	_note_head.visible = _note_field.visible
	_show_step(first.id if one else 0)
	# Meet for two at once; Hinge, with its angle, where the selection hangs
	# from a joint a swing turns it about (Builder.hinge_angle), from the
	# second frame after ([method _joint_later]). Another selection shows no
	# Hinge till then; the same one moved or turned keeps what it showed.
	if shell.builder.selection_revision != _joint_selection:
		_joint_selection = shell.builder.selection_revision
		_show_joint(false, ids.size() == 2)
	_joint_later()


## "− Step 4 + of 12" for the part, once the steps are planned.
func _show_step(brick_id: int) -> void:
	var said: String = str(shell.inspector.call("_step_words", brick_id)) \
		if brick_id != 0 and shell.inspector != null else ""
	# "Step 4 of 12 in the instructions": its two numbers.
	var numbers: PackedStringArray = said.trim_prefix("Step ").trim_suffix(" in the instructions").split(" of ")
	var known: bool = numbers.size() == 2 and numbers[0].is_valid_int() and numbers[1].is_valid_int()
	if known:
		# In English, drawn in the language: given through tr() it had no
		# entry ("Étape 6 sur 6") and stayed in the language it was set in,
		# as the step bar's did (reds5; studio_words at History's rows, reds7).
		_step.text = "Step %d of %d" % [int(numbers[0]), int(numbers[1])]
	_stepper.visible = known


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


## The colours of several parts selected, in the order they were met: empty
## while a big selection's are still being worked out (SelectionFacts), and
## the card asked again once they are.
func _selection_colours() -> Array:
	var facts: SelectionFacts = SelectionFacts.of(shell.builder, shell.world, shell.library)
	if not facts.is_whole():
		SelectionFacts.when_whole(_colours_whole)
		return []
	return facts.colours.keys()


func _colours_whole() -> void:
	_shown_for = ""
	refresh()


## The colour by name, and the app's one row of colours, its own ringed: one
## click paints the selection. Several parts in more than one colour
## [param codes]: how many colours, their names on rest, and no swatch
## ringed, never the first part's colour as if it were all of theirs
## (docshots2, 12-08: ten parts in Light and Dark Bluish Grey and Black said
## "Light Bluish Grey", where Properties had said "3 colours").
func _show_colour(first: BrickWorld.Brick, codes: Array) -> void:
	var library: PartLibrary = shell.library
	var colour: PartLibrary.BrickColor = library.color(first.color_code)
	var mixed: bool = codes.size() > 1
	if mixed:
		_colour_name.text = Counted.of(codes.size(), "colour")
		var names := PackedStringArray()
		for code: Variant in codes.slice(0, NAMED_MOST):
			names.append(PartWords.colour_coded(library.color(int(code))))
		_colour_name.tooltip_text = ", ".join(names) + ("…" if codes.size() > NAMED_MOST else "")
	else:
		# The app's one name for a colour (PartWords.colour_shown); LEGO's own
		# for it, where it differs, labelled as LEGO's, never a second name of
		# the app's (uxaudit3 item 6: "LEGO® Bright Red" here, "Red" in the
		# palette). Its LDraw code before it, "4 Red", as an LDraw reader
		# names it; a file's own colour by its code alone, "500"
		# (PartWords.colour_coded, lduinspector).
		_colour_name.text = PartWords.colour_coded(colour)
		var lego: String = colour.lego_name.replace("_", " ")
		_colour_name.tooltip_text = "LEGO® name: %s" % lego \
			if not lego.is_empty() and lego != PartWords.colour_shown(colour) else ""
	_all.visible = all_colours.is_valid()
	# Made again only for another part or colour: a move or a turn keeps the
	# swatch a press may be on.
	var swatches_for: String = "%s|%d|%s" % [first.part_id, first.color_code, str(codes) if mixed else ""]
	if swatches_for == _swatches_for:
		return
	_swatches_for = swatches_for
	_row_lead = -1 if mixed else first.color_code
	_lay_row()


## The row of colours for [member _row_lead], each swatch made once a colour
## and kept: shown, ordered and ringed for the part now. Made again for every
## part clicked, 21 buttons and their pictures were 1.5 to 3 ms of each click
## (reds18, clickfast).
func _lay_row() -> void:
	var dense: float = Icons.density(self)
	# Drawn pixel for pixel at the window's density: a window rescaled gets
	# swatches made at its own.
	if dense != _swatch_dense:
		_swatch_dense = dense
		for child: Node in _swatches.get_children():
			_swatches.remove_child(child)
			child.queue_free()
		_swatch_of.clear()
	# The app's one row of colours (PartsBin.common_row), as the Parts
	# panel's: the Common 20 in their order, the selection's own ringed, and
	# first where it is not among them. It was the colours the part is made
	# in, red, black, blue, pink…, beside the panel's black, white, red…: two
	# sets in two orders up together (uxaudit6 item 8). What the part comes in
	# leads All colours. Several colours: none ringed, the names on "7
	# colours" (uxaudit4 item 1).
	_row_codes.clear()
	for code: int in PartsBin.common_row(_row_lead, PartsBin.COMMON.size() + 1):
		if not shell.library.colors.has(code):
			continue
		_row_codes[code] = true
		if not _swatch_of.has(code):
			_swatch_of[code] = _swatch(code, false)
			_swatches.add_child(_swatch_of[code])
	for code: int in _swatch_of:
		(_swatch_of[code] as TextureButton).set_pressed_no_signal(code == _row_lead)
	_fit_swatches()


## As many swatches as one row has room for, in the app's one order, the
## selection's own in sight ([method PartsBin.common_row]).
func _fit_swatches() -> void:
	if _swatches == null:
		return
	var room: float = _swatch_room.size.x
	var gap: float = float(_swatches.get_theme_constant("separation"))
	var fit: int = maxi(1, floori((room + gap) / (SWATCH + gap)))
	var row: Array = PartsBin.common_row(_row_lead, fit)
	var by_code: Dictionary = {}
	for child: Node in _swatches.get_children():
		by_code[int(child.get_meta(&"code", -1))] = child
		(child as Control).visible = row.has(int(child.get_meta(&"code", -1)))
	var at: int = 0
	for code: Variant in row:
		var swatch: Node = by_code.get(int(code))
		if swatch == null:
			continue
		if swatch.get_index() != at:
			_swatches.move_child(swatch, at)
		at += 1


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
	button.stretch_mode = TextureButton.STRETCH_KEEP
	button.texture_filter = SWATCH_FILTER
	var dense: float = Icons.density(self)
	button.texture_normal = swatch_picture(colour, false, dense)
	button.texture_hover = swatch_picture(colour, true, dense)
	button.texture_pressed = swatch_picture(colour, true, dense)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = PartWords.colour_shown(colour)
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


## A swatch's square of colour, made once for each colour, size and density:
## the colour's face as every colour grid draws it (ColourFace), see-through
## over its check, chrome with its sheen, [param units] square at [param
## dense] pixels a unit, so it is drawn pixel for pixel where it is shown (a
## swatch's button draws it unfiltered: SWATCH_FILTER). Made 24 and shown 22,
## its one-pixel edge was spread over two at half strength (contrast2).
static func swatch_picture(colour: PartLibrary.BrickColor, ringed: bool, dense: float = 1.0,
		units: float = SWATCH) -> Texture2D:
	var scale: int = maxi(1, roundi(dense))
	var side: int = maxi(roundi(units * dense), 8)
	var key: String = "%d %s %s %d %d" % [colour.code, colour.shown.to_html(), ringed, scale, side]
	if _pictures.has(key):
		return _pictures[key]
	# The face in the swatch-edge role (BwTokens.SWATCH_EDGE), so black reads on
	# the dark column and white on the light one at 3:1 or more; ringed, the
	# accent round it and a gap, as the target's chosen one.
	var inset: int = 3 * scale
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var face: Image = ColourFace.picture(colour, side - inset * 2)
	image.blit_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), Vector2i(inset, inset))
	var edge: Color = BwTokens.SWATCH_EDGE
	var face_box := Rect2i(inset, inset, side - inset * 2, side - inset * 2)
	for strip: Rect2i in ColourFace.frame_of(face_box, scale):
		image.fill_rect(strip, edge)
	if ringed:
		var accent := Color(0.949, 0.804, 0.216)
		for strip: Rect2i in ColourFace.frame_of(Rect2i(0, 0, side, side), scale):
			image.fill_rect(strip, accent)
	var picture := ImageTexture.create_from_image(image)
	picture.set_size_override(Vector2i(roundi(units), roundi(units)))
	_pictures[key] = picture
	return picture


## How a swatch's button draws its picture: texel for pixel, never blended
## with its neighbours, from the button's corner at its own size
## (STRETCH_KEEP), so its one-pixel edge stays one whole pixel on each side.
const SWATCH_FILTER := CanvasItem.TEXTURE_FILTER_NEAREST


func _set_place(at: Vector3, facing: float, tilted: Vector2, brick: BrickWorld.Brick = null) -> void:
	_at = at
	_facing = facing
	_tilted = tilted
	if in_ldu() and brick != null and shell.store != null:
		# In LDU, the part's line's own x, y and z, as the file writes them.
		var line: Array = shell.store.line_place(brick)
		var words: PackedStringArray = line[0]
		_line_at = PackedFloat64Array([words[0].to_float(), words[1].to_float(), words[2].to_float()])
		_line_turn = line[1]
		for n: int in 3:
			var spin: AxisBox = [_x, _y, _z][n]
			spin.set_value_no_signal(_line_at[n])
			spin.tidy(false)
	else:
		# In studs across and plates up, to the thousandth (an LDU is 0.05 of
		# a stud and an eighth of a plate).
		for pair: Array in [[_x, at.x / STUD], [_y, at.y / PLATE], [_z, at.z / STUD]]:
			(pair[0] as SpinBox).set_value_no_signal(snappedf(float(pair[1]), 0.001))
	for pair: Array in [[_yaw, facing], [_tilt, tilted.x], [_roll, tilted.y]]:
		(pair[0] as SpinBox).set_value_no_signal(snappedf(float(pair[1]), 0.1))


## A number typed or dragged: the selection moved by the difference, as the
## properties' boxes move it (Builder.move_selection_by), or put back.
func _moved() -> void:
	var by := Vector3(_x.value * STUD, _y.value * PLATE, _z.value * STUD) - _at
	if in_ldu():
		# The line's numbers typed: the part moved by the difference, LDraw's
		# Y and Z the other way round to ours, turned into the world by the
		# space its line is in (a sub-model's copy).
		by = _line_turn * Vector3(_x.value - _line_at[0], _line_at[1] - _y.value, _line_at[2] - _z.value)
	for n: int in 3:
		if absf(by[n]) <= 0.0051:
			by[n] = 0.0
	if by.length() < 0.005:
		return
	if shell.builder.move_selection_by(by) > 0:
		shell.verbs.edited.call()
		var places: int = (_x as AxisBox).places
		shell.bar.say("Moved to %s, %s, %s" % [AxisBox.said(_x.value, places),
			AxisBox.said(_y.value, places), AxisBox.said(_z.value, places)])
	else:
		shell.bar.say("No room there")
	_shown_for = ""
	refresh()


func _turned() -> void:
	var by: float = _yaw.value - _facing
	if is_zero_approx(by):
		return
	if shell.builder.turn_selection_by(by) > 0:
		shell.verbs.edited.call()
		shell.bar.say("Turned %+d°" % roundi(by))
	else:
		shell.bar.say("No room to turn it there")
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
		shell.bar.say("Tilted %d°, rolled %d°" % [roundi(to.x), roundi(to.y)])
	else:
		shell.bar.say("No room to tip it there")
	_shown_for = ""
	refresh()


## The joint row: Hinge where the selection hangs from a joint, Meet for two
## parts, neither and no row where neither applies.
func _show_joint(hinged: bool, two: bool) -> void:
	_joint_head.visible = hinged or two
	_joint.visible = hinged or two
	_joint_title.text = tr("Hinge") if hinged else tr("Hinges")
	_hinge_box.visible = hinged
	_meet.visible = two
	_joint_room.visible = hinged and not two
	if hinged and shell != null:
		_angle_later()


## Whether the selection hangs from a joint, and at what angle, asked from the
## second frame after what changed: it reads the joints of the parts round it
## with one another, 3 ms for a part never read and 13 under load, in the
## click's own frame on
## 10030-1 (reds18, clickfast), and the frame after a click is still the
## click's to a person (it outlines the part), as the Inspector's walk keeps
## out of it.
func _joint_later() -> void:
	var asked: Array = [shell.builder.selection_revision, shell.world.revision]
	if asked == _joint_asked:
		return
	_joint_asked = asked
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or asked != _joint_asked:
		return
	if not is_visible_in_tree() or shell.builder.selection.is_empty():
		# Asked again when it is shown (refresh).
		_joint_asked = []
		return
	# The joint's angle answers both: none where it hangs from no joint. Asked
	# whether it hangs (hinge_offered) and then its angle a frame on, the
	# joints round it were read twice in two frames.
	var angle: Variant = shell.builder.hinge_angle()
	if angle != null:
		_angle_for = asked
		_hinged = float(angle)
		_hinge.set_value_no_signal(snappedf(_hinged, 0.01))
		(_hinge as AxisBox).tidy(false)
	_show_joint(angle != null, shell.builder.selection.size() == 2)


## The Hinge's angle, a frame after what changed. Worked out in full it reads
## the joints of the parts round the selection with one another, 7 to 12 ms
## of a click on 10030-1 (Builder.hinge_offered), so never in the click's
## frame; the row is there from the click, its number a frame on.
func _angle_later() -> void:
	var asked: Array = [shell.builder.selection_revision, shell.world.revision]
	if asked == _angle_for:
		return
	_angle_for = asked
	await get_tree().process_frame
	if not is_inside_tree() or asked != _angle_for or not _hinge_box.visible:
		return
	var angle: Variant = shell.builder.hinge_angle()
	if angle == null:
		_show_joint(false, _meet.visible)
		return
	_hinged = float(angle)
	_hinge.set_value_no_signal(snappedf(_hinged, 0.01))
	(_hinge as AxisBox).tidy(false)


## An angle typed in Hinge, or a drag on its θ: the selection swung about its
## joint by the difference, as J swings it (Builder.swing_selection), one
## undo; or put back and said why.
func _swung() -> void:
	var by: float = _hinge.value - _hinged
	if absf(by) < 0.005:
		return
	if shell.builder.swing_selection(by) > 0:
		_hinged = _hinge.value
		shell.verbs.edited.call()
		shell.bar.say("Swung to %s° on its joint" % AxisBox.said(_hinge.value))
	else:
		_hinge.set_value_no_signal(snappedf(_hinged, 0.01))
		shell.bar.say("No room to swing it there, or it hangs from no joint")
	_shown_for = ""
	refresh()


## Meet pressed: the joints between the two selected parts swung so they
## meet, as one step (HingeAlign), or nothing moved and said why. The
## model's bodies as the grab last read them, when that is still the model.
func _met() -> void:
	var ids: Array = shell.builder.selection.keys()
	if ids.size() != 2:
		shell.bar.say("Select the two parts that should meet")
		return
	var align: RefCounted = Later.make(&"HingeAlign")
	align.world = shell.world
	align.builder = shell.builder
	align.library = shell.library
	var drag: Variant = shell.app.get("_grab_drag") if shell.app != null else null
	var bodies: Bodies = (drag as GrabDrag).read_bodies() if drag is GrabDrag else null
	if bodies == null or bodies.revision != shell.world.revision:
		bodies = Bodies.read(shell.world, shell.library, shell.builder.lattice,
			shell.store.scenery if shell.store != null else {}, shell.builder.locked)
	align.bodies = bodies
	if align.solve(int(ids[0]), int(ids[1])) and align.commit() > 0:
		shell.verbs.edited.call()
		shell.bar.say(align.said)
	else:
		shell.bar.say(align.why if not align.why.is_empty() else "They meet where they stand already")
	_shown_for = ""
	refresh()


## The note typed, pinned to the part (one undo, as File, Comments… pins).
func _pin_note(text: String) -> void:
	if _brick_id == 0 or text.strip_edges().is_empty() or not pin_note.is_valid():
		return
	if bool(pin_note.call(_brick_id, text)):
		_note.text = ""
		shell.bar.say("Note pinned to it")


## The swatches in sight, by colour code.
func swatches_by_colour() -> Dictionary:
	var out: Dictionary = {}
	for swatch: Node in _swatches.get_children():
		if swatch.has_meta("code") and not swatch.is_queued_for_deletion() \
				and _row_codes.has(int(swatch.get_meta("code"))):
			out[int(swatch.get_meta("code"))] = swatch
	return out


## The boxes by the names the properties' had (prop_x and the rest), for the
## checks and the page that type into them.
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var out: Dictionary = {}
	if _place.visible:
		out = {"prop_x": _x, "prop_y": _y, "prop_z": _z, "prop_turn": _yaw, "prop_tilt": _tilt,
			"prop_roll": _roll, "prop_colour": _colour_name, "inspect_note": _note}
		# Position's units, studs · plates and LDU, for a check to press: by
		# names written out, as the page's analytics keep only names the code
		# writes (tools/insights_names.py).
		var segments: Array[Button] = _units.buttons()
		if segments.size() == 2:
			out["position_studs"] = segments[0]
			out["position_ldu"] = segments[1]
	# All colours with several parts selected too: named only with one, its
	# press opened nothing for 61 (Main._all_colours_shown asks by this name).
	if _all.is_visible_in_tree():
		out["inspect_all_colours"] = _all
	# The joint row's, by the names the properties' had.
	if _hinge_box.is_visible_in_tree():
		out["prop_hinge"] = _hinge
	if _meet.is_visible_in_tree():
		out["prop_meet"] = _meet
	return out
