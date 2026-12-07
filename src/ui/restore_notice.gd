## Said above the model when the working model could not be opened at
## start-up: what happened, and where the model is kept (ModelStore.restore).
##
## The app opened the sample car in its place and then autosaved the car
## over it, so a model none of whose parts this build had went for good, and
## nothing said so. It is kept now, and this says where, until the person
## has read it.
##
## The same notice says, once, that this computer runs Brickworks in its
## simpler graphics mode (GraphicsMode.to_say), under its own [member key];
## and that something went wrong in the app (Main's error notice).
##
## While the beta is open, a notice of something gone wrong has Report this
## beside Got it ([method offer_report], bugreport 2026-11-09): the report
## opens over the model with what the notice said.
class_name RestoreNotice
extends PanelContainer

## Its button's name for a probe (controls_by_name); Report this's is this
## with "_report" after it.
var key: String = "restore_got_it"
## What it is about, in a few words: all its folded line says in Simple on a
## phone (SimpleLayer.NOTICE_TITLE). The model kept, unless its maker says
## what else it tells.
var title: String = "Model kept":
	set(words):
		title = words
		set_meta(&"notice_title", words)
var _words: Label
var _close: Button
var _report_button: Button
var _report: Callable = Callable()


func _init() -> void:
	set_meta(&"notice_title", title)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.17, 0.13, 0.09, 0.97)
	backing.border_color = Color(1.0, 0.72, 0.36, 0.6)
	backing.set_border_width_all(1)
	backing.set_corner_radius_all(8)
	backing.content_margin_left = 14
	backing.content_margin_right = 10
	backing.content_margin_top = 8
	backing.content_margin_bottom = 8
	add_theme_stylebox_override("panel", backing)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(300, 0)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.add_theme_font_size_override("font_size", 13)
	_words.add_theme_color_override("font_color", Color(0.96, 0.93, 0.88))
	row.add_child(_words)
	_report_button = Look.strip_button("Report this", true)
	_report_button.visible = false
	_report_button.pressed.connect(func() -> void:
		if _report.is_valid():
			_report.call()
		dismiss())
	row.add_child(_report_button)
	_close = Look.strip_button("Got it", false)
	_close.pressed.connect(dismiss)
	row.add_child(_close)


## Report this beside Got it, running [param report]; an unset one takes it
## away.
func offer_report(report: Callable) -> void:
	_report = report
	if _report_button != null:
		_report_button.visible = report.is_valid()


## Say [param said] (ModelStore.not_restored).
func tell(said: String) -> void:
	_words.text = said
	visible = true
	# In the bell's list too (Notices), its Report this the one action.
	Notices.post(key, title, tr("Report this") if _report.is_valid() else "",
		func() -> void:
			if _report.is_valid():
				_report.call()
			dismiss(),
		said, "refresh")


func dismiss() -> void:
	visible = false
	Notices.drop(key)


func words() -> String:
	return _words.text if visible else ""


func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var out: Dictionary = {key: _close}
	if _report_button.visible:
		out[key + "_report"] = _report_button
	return out
