## A guest's one ask to keep their build with an account (KeepAsk), as a
## filled pill beside the model's name, where a person reads it: after the
## tabs on a desk's app bar (ModelBar), under the name on a phone's top bar
## (PhoneShell). It was a link in the status line's last 15 px, its reason
## in a tooltip, and on a phone "Saved “My build”" covered it at the moment it
## was due (uxaudit15 #1).
##
## Its words say why in words: what is so ("Only in this browser") and what
## a free account gives ("Keep it on every device: free"), the longest of its
## [member forms] the room has; a shorter one before any control of the bar
## gives way. A press is the ask's act (the sign-in for keeping it); Not now,
## at its end, puts it away for that model. The design system's AskPill (the
## chosen chip's face at a button's height); Not now the bar's IconButton (×,
## named Not now, its tooltip saying so).
##
## No class_name: preloaded where it is used, so the web's first pack holds
## it (tools/web/start_closure.py follows preloads from main.tscn).
extends HBoxContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

## What Not now says, in its tooltip on a desk.
const NOT_NOW := "Not now"
const NOT_NOW_TIP := "Not now: it stays kept here"

## Its words, longest first; the one shown ([method fit]).
var forms: Array[String] = []
var form: int = 0
## The pill, and Not now at its end.
var pill: Button
var not_now: Button
## A phone's: Not now in words, the touch theme's sizes.
var phone: bool = false

var _act: Callable = Callable()
var _no: Callable = Callable()


## [param on_phone]: a phone's top bar's, its words at [param words_size].
func _init(on_phone: bool = false, words_size: int = 0) -> void:
	phone = on_phone
	name = "KeepPill"
	visible = false
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The theme's row of buttons: its gap between the pill and Not now.
	StudioLook.dress_header(self, &"ButtonRow")
	pill = Button.new()
	pill.name = "keep_ask"
	StudioLook.dress_header(pill, &"AskPill")
	FocusGuard.by_keyboard(pill)
	pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Said in the language already (KeepAsk's tr): never looked up again.
	pill.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if words_size > 0:
		pill.add_theme_font_size_override("font_size", words_size)
	pill.pressed.connect(func() -> void: _answered(true))
	add_child(pill)
	not_now = Button.new()
	not_now.name = "keep_ask_not_now"
	FocusGuard.by_keyboard(not_now)
	not_now.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	not_now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	not_now.accessibility_name = NOT_NOW
	# The bar's IconButton (×) at a desk and on a phone alike: its words would
	# take the pill's reason's room on a 390 phone in German, French and
	# Spanish ("Gerade nicht", "Pas maintenant").
	StudioLook.dress_header(not_now, &"IconButton")
	not_now.tooltip_text = NOT_NOW_TIP
	not_now.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	not_now.pressed.connect(func() -> void: _answered(false))
	add_child(not_now)
	_picture_tall = 16.0 if words_size <= 0 else float(words_size) + 5.0


## The ×'s picture, in units: the bar's 16 at a desk, a phone's at its words.
var _picture_tall: float = 16.0


func _ready() -> void:
	not_now.icon = StudioLook.icon("close", _picture_tall, self)


## Asked: [param said] its words, longest first; [param tip] more of what an
## account gives, under the pointer; [param act] its press, [param no] Not now.
func show_ask(said: Array[String], tip: String, act: Callable, no: Callable) -> void:
	forms = said.duplicate()
	_act = act
	_no = no
	pill.tooltip_text = tip
	pill.accessibility_description = tip
	# The gift alone until the host fits it to its room.
	counted = gift_form()
	show_form(counted)
	# Drawn as it is put up, as a person's own input is, held or not
	# (GpuFence): it comes at a pause, unasked, and a wait for the card then
	# holds the drawing, in software for 1 to 4 s at a time, back to back on a
	# first visit's first minute. The window went on showing the bar without
	# it until the wait let go, while the app told the page it stood:
	# fit_check read the frame from before it (rel-m513 at 390, the nightly of
	# 12-19 at 1400).
	GpuFence.answer()


## Put away, unanswered or answered.
func drop() -> void:
	_act = Callable()
	_no = Callable()


## Whether it asks now.
func asking() -> bool:
	return _act.is_valid()


## Its words at [param at] of [member forms].
func show_form(at: int) -> void:
	if forms.is_empty():
		return
	form = clampi(at, 0, forms.size() - 1)
	if pill.text != forms[form]:
		pill.text = forms[form]
		pill.accessibility_name = forms[form]


## Across, with its words at [param at], worked out rather than laid out (a
## fit that set the words to measure them sorted its row again): the pill's
## face and words, the gap, Not now.
func wide_at(at: int) -> float:
	if forms.is_empty():
		return 0.0
	var words: String = forms[clampi(at, 0, forms.size() - 1)]
	var face: StyleBox = pill.get_theme_stylebox("normal")
	var font: Font = pill.get_theme_font("font")
	var across: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		pill.get_theme_font_size("font_size")).x + (face.get_minimum_size().x if face != null else 0.0)
	var gap: float = float(get_theme_constant("separation"))
	# And whatever its host put beside them (a phone's gutter).
	for child: Node in get_children():
		var other := child as Control
		if other != null and other != pill and other != not_now and other.visible:
			across += other.get_combined_minimum_size().x + gap
	return ceilf(across) + gap + not_now.get_combined_minimum_size().x


## The words the row counts it at ([member counted]): the gift alone, which
## keeps the reason in words, where the bar's folds make room for it; its
## least where even every fold of the bar would not (ModelBar._fit_folds).
var counted: int = 1


## The gift alone's place in [member forms]; its least's.
func gift_form() -> int:
	return clampi(forms.size() - 2, 0, maxi(forms.size() - 1, 0))


func least_form() -> int:
	return maxi(forms.size() - 1, 0)


## Across with the words the row counts it at.
func least_wide() -> float:
	return wide_at(counted)


## The longest words, none shorter than those counted, that take no more than
## [param spare] beyond the counted; what they take beyond them.
func fit(spare: float) -> float:
	var least: float = least_wide()
	for at: int in range(0, mini(counted, forms.size() - 1) + 1):
		var extra: float = wide_at(at) - least
		if extra <= spare or at >= counted:
			show_form(at)
			return maxf(extra, 0.0)
	return 0.0


func _answered(yes: bool) -> void:
	var then: Callable = _act if yes else _no
	drop()
	if then.is_valid():
		then.call()
