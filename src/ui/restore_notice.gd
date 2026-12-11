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
	# Its own line of the bell's list (tell), never copied there by Main.
	set_meta(&"tells_the_bell", true)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is (themefaces): it drew an amber face of its own, dark in light.
	theme = BwTheme.theme()
	theme_type_variation = &"Notice"

	# The strip's width, as every line of it (Main), its words then its row
	# of buttons at the right (NoticeRows).
	size_flags_horizontal = Control.SIZE_FILL
	var row := NoticeRows.new()
	add_child(row)
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	# In the bell's list too (Notices), with every button of its row but Got
	# it, in the row's order: Report this, and what its maker put there.
	# Under the studio's frame the strip stays down and the bell's line is
	# all a person sees: PartPins' Show was on the strip alone, so the
	# list of comments on a model's parts could never be opened (reds15).
	var acts: Array = []
	for child: Node in _words.get_parent().get_children():
		var button := child as Button
		if button == null or button == _close or not button.visible or button.text.strip_edges().is_empty():
			continue
		acts.append([tr(button.text), func() -> void:
			if is_instance_valid(button):
				button.pressed.emit()])
	var first: Array = acts[0] if not acts.is_empty() else ["", Callable()]
	Notices.post(key, title, str(first[0]), first[1], said, "refresh", false, false, "", Callable(),
		acts.slice(1))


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
