## Settings, Sound and touch: what building sounds and feels like (FeelAudio).
##
## Sound on or off and how loud, each kind of sound on or off (a part
## snapping on, one lifted, a spot refused, the steps of a turn, undo and
## redo, a save and a step done), and on a phone or a tablet its buzz. Each
## kind turned on plays once, and the volume let go plays a snap at it, so
## what is chosen is heard as it is chosen. The status line's speaker and
## Tools, Sound turn the whole of it on and off from anywhere.
##
## Drawn by the design system (docs/APP_DESIGN_SYSTEM.md): the app's theme
## on the page, its roles on each control, nothing styled by hand.
class_name SoundSettings
extends VBoxContainer

## Each kind's words, as FeelAudio.KINDS has them, and what it is.
const KIND_WORDS: Dictionary = {
	"snap": ["Parts snapping on", "By what each is: a plate, a brick, a Technic pin, a tyre"],
	"lift": ["Lifting a part", ""],
	"refuse": ["A spot that is taken", "Two dull knocks where a part cannot go"],
	"steps": ["Steps of a turn or a hinge", ""],
	"undo": ["Undo and redo", ""],
	"save": ["Saving, and a step done", ""],
}
## The event each kind plays as it is turned on, to be heard.
const SAMPLE: Dictionary = {"snap": &"seat", "lift": &"lift", "refuse": &"refuse", "steps": &"step",
	"undo": &"undo", "save": &"save"}

var sound: CheckButton
var volume: HSlider
var _volume_said: Label
var kinds: Dictionary = {}
var touch: CheckButton
var _touch_part: Control


func _ready() -> void:
	# No theme of its own: Settings' (BwDialog.retheme), light or dark and a
	# desk's or a finger's as the app is. Its own was the dark one always,
	# its words white on a light Settings.
	theme_type_variation = &"DialogColumn"
	sound = _switch(self, "Sound", "Every sound of building, on or off at once")
	sound.toggled.connect(func(on: bool) -> void:
		FeelAudio.set_on(on)
		_show()
		if on:
			_sample(&"seat"))
	var row := HBoxContainer.new()
	row.theme_type_variation = &"TitleRow"
	add_child(row)
	var words := Label.new()
	words.text = "Volume"
	words.theme_type_variation = &"FieldLabel"
	row.add_child(words)
	volume = HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume.accessibility_name = "Volume"
	volume.value_changed.connect(func(to: float) -> void:
		FeelAudio.set_volume(to)
		_volume_said.text = "%d%%" % roundi(to * 100.0))
	# Let go, a snap at the new volume: heard as it is set.
	volume.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			_sample(&"seat"))
	row.add_child(volume)
	_volume_said = Label.new()
	_volume_said.theme_type_variation = &"FieldHelp"
	_volume_said.custom_minimum_size.x = 40.0
	_volume_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_volume_said)
	_note(self, "Quiet out of the box. The computer's own volume, and a phone's silent switch, still have their say.")

	_heading("What you hear")
	for kind: String in FeelAudio.KINDS:
		var said: Array = KIND_WORDS[kind]
		var made: CheckButton = _switch(self, str(said[0]), str(said[1]))
		made.toggled.connect(func(on: bool) -> void:
			FeelAudio.set_wants(kind, on)
			if on:
				_sample(SAMPLE[kind]))
		kinds[kind] = made
	_note(self, "Nothing on menus, on hovering or as you type.")

	# A buzz only where the device is held: a phone or a tablet.
	var part := VBoxContainer.new()
	part.theme_type_variation = &"DialogColumn"
	add_child(part)
	_touch_part = part
	var heading := Label.new()
	heading.text = "What you feel"
	heading.theme_type_variation = &"SectionHeader"
	part.add_child(heading)
	touch = _switch(part, "Buzz as you build",
		"A light tap as a part seats, two as a spot is taken, a tick for each step of a turn")
	touch.toggled.connect(func(on: bool) -> void: FeelAudio.set_touch(on))
	_note(part, "Off when Reduce motion is on, unless you turn it on here.")
	FeelEvents.hub().changed.connect(show_kept)
	show_kept()


## Every control as the settings are now: the status line's speaker or the
## command may have changed them.
func show_kept() -> void:
	sound.set_pressed_no_signal(FeelAudio.on())
	volume.set_value_no_signal(FeelAudio.volume())
	_volume_said.text = "%d%%" % roundi(FeelAudio.volume() * 100.0)
	for kind: String in kinds:
		(kinds[kind] as CheckButton).set_pressed_no_signal(FeelAudio.wants(kind))
	touch.set_pressed_no_signal(FeelAudio.touch())
	_touch_part.visible = FeelAudio.handheld()
	_show()


## The kinds and the volume greyed while sound is off: kept as they are.
func _show() -> void:
	var on: bool = FeelAudio.on()
	volume.editable = on
	for kind: String in kinds:
		(kinds[kind] as CheckButton).disabled = not on


## [param event] played as the app would play it, to be heard.
func _sample(event: StringName) -> void:
	FeelAudio.sample(event)


## Its words where Volume's start and its switch where the slider's line
## ends, as every Settings page's rows (SettingSwitch).
func _switch(into: Control, words: String, why: String) -> CheckButton:
	var made := CheckButton.new()
	made.theme_type_variation = &"SettingSwitch"
	made.text = words
	made.tooltip_text = why
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Its words wrap where the sheet is narrower than they are, as Settings'
	# own switches' do (ControlsDialog._switch): in German at 150% on a 390
	# phone "Undo and redo"'s held the page 222 units wide, and a bar past
	# the sheet (stickerai).
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(made)
	return made


func _heading(words: String) -> void:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = &"SectionHeader"
	add_child(made)


func _note(into: Control, words: String) -> void:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = &"FieldHelp"
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(made)


## Its controls, for a flow and a check to find.
func controls_by_name() -> Dictionary:
	var named: Dictionary = {"sound_on": sound, "sound_volume": volume, "sound_touch": touch}
	for kind: String in kinds:
		named["sound_" + kind] = kinds[kind]
	return named
