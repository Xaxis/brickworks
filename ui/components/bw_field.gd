## One question of a form: its label, the control that answers it (a text
## box, a number, a choice), a line of help under it, and an error in the
## bad colour where the help was when the answer will not do. The same
## everywhere: the app's forms each laid their labels, fields and notes out
## their own way.
##
##   var name_field: BwField = BwField.text("Model name", "My castle")
##   var count: BwField = BwField.number("How many", 1, 99)
##   var colour: BwField = BwField.choice("Colour", ["Red", "Blue"])
##   name_field.error = "A name is needed"
##
## The control is told by its label who it is and by its help and error
## what is wrong (accessibility_labeled_by_nodes, _described_by_nodes), so
## a screen reader says "Model name, text field, A name is needed". Its
## edge firms under the pointer (FieldHover) and turns the bad colour with
## an error (FieldInvalid); the keyboard rings it.
class_name BwField
extends VBoxContainer

enum Kind { TEXT, NUMBER, CHOICE }

const SCENE_PATH := "res://ui/components/bw_field.tscn"

@export var label: String = "":
	set(value):
		label = value
		if is_node_ready():
			_label.text = label
			_tell()
@export var help: String = "":
	set(value):
		help = value
		if is_node_ready():
			_show_notes()
## What is wrong with the answer; empty when nothing is.
@export var error: String = "":
	set(value):
		error = value
		if is_node_ready():
			_show_notes()

## The control that answers: a LineEdit, a SpinBox or an OptionButton.
var control: Control
var _hovered: bool = false

@onready var _label: Label = %Label
@onready var _slot: Control = %Slot
@onready var _help: Label = %Help
@onready var _error: Label = %Error


static func text(words: String, placeholder: String = "", help_words: String = "") -> BwField:
	var box := LineEdit.new()
	box.placeholder_text = placeholder
	return _made(words, box, help_words)


static func number(words: String, least: float, most: float, step: float = 1.0, help_words: String = "") -> BwField:
	var box := SpinBox.new()
	box.min_value = least
	box.max_value = most
	box.step = step
	return _made(words, box, help_words)


static func choice(words: String, options: PackedStringArray, help_words: String = "") -> BwField:
	var box := OptionButton.new()
	for option: String in options:
		box.add_item(option)
	return _made(words, box, help_words)


## A field round a control of the caller's own: a TextEdit for a few lines,
## or an OptionButton filled with ids, a read-only box with a button beside.
static func of(words: String, answer: Control, help_words: String = "") -> BwField:
	return _made(words, answer, help_words)


static func _made(words: String, answer: Control, help_words: String) -> BwField:
	var field: BwField = BwDialog.scene(SCENE_PATH).instantiate() as BwField
	field.label = words
	field.help = help_words
	field.control = answer
	return field


## What kind of control answers.
func kind() -> Kind:
	if control is SpinBox:
		return Kind.NUMBER
	if control is OptionButton:
		return Kind.CHOICE
	return Kind.TEXT


## The control's text box: the LineEdit itself, or the SpinBox's.
func text_box() -> LineEdit:
	if control is SpinBox:
		return (control as SpinBox).get_line_edit()
	return control as LineEdit


func _ready() -> void:
	if control == null:
		for child: Node in _slot.get_children():
			if child is Control:
				control = child
				break
	if control != null and control.get_parent() == null:
		_slot.add_child(control)
	if control != null:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if control is SpinBox:
			control.theme_type_variation = &"FieldSpin"
			(control as SpinBox).get_line_edit().theme_type_variation = &"FieldSpinText"
		elif control is OptionButton:
			control.theme_type_variation = &"FieldOption"
		control.mouse_entered.connect(_hover.bind(true))
		control.mouse_exited.connect(_hover.bind(false))
	_label.text = label
	_show_notes()


func _hover(on: bool) -> void:
	_hovered = on
	_restyle()


func _show_notes() -> void:
	_help.text = help
	_error.text = error
	_error.visible = not error.is_empty()
	_help.visible = not help.is_empty() and error.is_empty()
	_restyle()
	_tell()


## Its text box's role for the state it is in.
func _restyle() -> void:
	var box: LineEdit = control as LineEdit
	if box == null:
		return
	box.theme_type_variation = &"FieldInvalid" if not error.is_empty() \
		else (&"FieldHover" if _hovered and box.editable else &"Field")


## The control named by its label, described by its help or its error.
func _tell() -> void:
	if control == null:
		return
	var target: Control = text_box() if control is SpinBox else control
	target.accessibility_name = label
	var named_by: Array[NodePath] = [target.get_path_to(_label)]
	target.accessibility_labeled_by_nodes = named_by
	var notes: Array[NodePath] = []
	if _error.visible:
		notes.append(target.get_path_to(_error))
	elif _help.visible:
		notes.append(target.get_path_to(_help))
	target.accessibility_described_by_nodes = notes
	target.accessibility_description = error if not error.is_empty() else help
