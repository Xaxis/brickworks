## Where someone puts in their own Anthropic key.
##
## The wording matters more than the widget. Being asked for an API key
## by a web page is, correctly, something people are wary of, and the
## only useful answer is to say exactly where it goes and exactly where
## it stays — in the place they are being asked, not in a policy
## document nobody opens.
##
## So: it goes to Anthropic and nowhere else, it is kept on this device,
## and there is a button that removes it. All three are on screen.
class_name KeyForm
extends VBoxContainer

var _field: LineEdit
var _note: Label
var _use: Button
var _remember: CheckBox

## Asks Anthropic whether a key works, then calls back with the HTTP code
## (0 when nothing answered). Replaceable, so a probe can answer instead.
var check_key: Callable = _ask_anthropic

signal accepted()


## What a design costs and how long it takes at the default settings,
## measured rather than guessed, 2026-10-09, Opus 5.5: "a small red house"
## at high effort took 684 s and $2.42 for 260 parts, at medium 249 s and
## $0.72 for 127; castles at high took 30-46 minutes and $5-10.
const COST := "About $2–3 for a small house at the default effort."
## Where the docs say how a key is billed, the safest key to make, and the
## measured costs (a small house 11 minutes and $2.40, a castle 45 minutes and
## $5–10, medium effort about a third), which this form said in full.
const BILLING := "/docs/connect#api-key"


func setup() -> void:
	theme_type_variation = &"ChatColumn"

	# What it is, before what it needs. This opened on "The assistant runs
	# on your own Anthropic key", in eleven-point grey at the foot of an
	# empty panel — the one feature the app is built around, introduced
	# as a billing arrangement.
	# The head the empty conversation has too (ChatPanel._show_suggestions):
	# the sparkle, what it is, one line of what it does.
	var head := VBoxContainer.new()
	head.theme_type_variation = &"ChatRun"
	add_child(head)
	var sparkle := TextureRect.new()
	sparkle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sparkle.custom_minimum_size = Vector2(16, 16)
	sparkle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sparkle.set_meta(&"chat_role", &"PanelNote")
	sparkle.ready.connect(func() -> void:
		sparkle.texture = sparkle.get_theme_icon(&"sparkle", &"BwLineIcons")
		sparkle.self_modulate = sparkle.get_theme_color(&"font_color", &"PanelNote"))
	head.add_child(sparkle)
	var title := Label.new()
	title.text = "Design with Claude"
	title.theme_type_variation = &"ChatTitle"
	head.add_child(title)

	# One line of what it does (the lead, 12-26: the form was a wall of
	# words; what to decide by stays, the rest is in the docs it links).
	var what := Label.new()
	what.text = "Describe a model and Claude builds it, brick by brick."
	what.theme_type_variation = &"ChatSoft"
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(what)

	# Two ways in, side by side in the reading order, each under its own
	# heading, each in a card (assistantui). Before, the key's form ran to
	# seven paragraphs and the other way, the person's Claude plan, started
	# below the fold.
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	add_child(card)
	var key := VBoxContainer.new()
	key.theme_type_variation = &"ChatColumn"
	card.add_child(key)
	key.add_child(_line("With your Anthropic API key", 14, 1.0))

	_field = LineEdit.new()
	_field.theme_type_variation = &"Field"
	_field.placeholder_text = "Paste your key: sk-ant-…"
	_field.accessibility_name = "Your Anthropic API key"
	_field.secret = true
	_field.text_submitted.connect(func(_t: String) -> void: _keep())
	key.add_child(_field)

	_remember = CheckBox.new()
	_remember.text = "Remember it on this device"
	_remember.button_pressed = true
	_remember.tooltip_text = ("Kept so you need not paste it again, where "
		+ "other programs running as you could read it. Untick to keep it "
		+ "for this visit only — the right choice on a shared computer.")
	key.add_child(_remember)

	_use = Button.new()
	_use.text = "Use this key"
	_use.theme_type_variation = &"SecondaryButton"
	# Read out by a screen reader, and said by Help, What's This?.
	_use.accessibility_description = ("Checks the key pasted above with Anthropic and keeps it, "
		+ "so the assistant designs on your own Anthropic account")
	_use.pressed.connect(_keep)
	key.add_child(_use)

	# Right under the button that caused it. At the foot of the form it
	# was below two paragraphs, and read as one more of them.
	_note = Label.new()
	_note.theme_type_variation = &"FieldError"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = false
	key.add_child(_note)
	# A note is about the last key pasted. Shown again later, the form
	# starts clean rather than answering a question nobody just asked.
	visibility_changed.connect(func() -> void:
		if visible:
			_note.visible = false)

	# Where it goes and what it costs, a short line each; the safest key (a
	# workspace of its own, a spend limit, an expiry) and the measures behind
	# the cost are in the docs (/docs/connect#api-key).
	key.add_child(_line("Sent only to Anthropic, never to us.", 11, 0.65))
	key.add_child(_line(COST, 11, 0.65))
	var billing := Look.link("How billing works", 12)
	billing.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	billing.accessibility_description = ("Opens the docs on a key of your own: the safest key to make, "
		+ "and what a design cost when it was measured")
	billing.pressed.connect(func() -> void: Outside.open_link(DocsPages.SITE + BILLING))
	key.add_child(billing)

	var where := Look.link("No key yet? Get one at console.anthropic.com", 12)
	where.uri = "https://console.anthropic.com/settings/keys"
	where.accessibility_description = "Opens Anthropic's Console in the browser, at the page where an account makes its keys"
	where.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	key.add_child(where)


func _line(text: String, size: int, alpha: float) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = (&"PanelTitle" if size >= 14 else &"ChatSoft" if alpha >= 0.85
		else &"PanelNote")
	return label


func controls_by_name() -> Dictionary:
	return {"key_field": _field, "use_key": _use, "remember_key": _remember}


func focus_field() -> void:
	if _field != null:
		_field.grab_focus()


func _keep() -> void:
	var problem: String = OwnKey.problem_with(_field.text)
	if not problem.is_empty():
		_say(problem, true)
		_field.grab_focus()
		return
	# Asked before it is kept. A key with a typo used to be accepted here
	# and refused only when a design was sent, minutes and a brief later.
	var key: String = _field.text.strip_edges()
	_use.disabled = true
	_use.text = "Checking it with Anthropic…"
	check_key.call(key, func(code: int) -> void:
		_use.disabled = false
		_use.text = "Use this key"
		if code == 401 or code == 403:
			_say("Anthropic refused that key. Check it at "
				+ "console.anthropic.com and paste it again.", true)
			_field.grab_focus()
			return
		OwnKey.remember(key, _remember.button_pressed)
		# Cleared from the box as well as accepted: leaving a key sitting
		# in a field is one screenshot away from being someone else's.
		_field.text = ""
		if code == 200:
			_note.visible = false
		else:
			# Kept anyway: nothing answered is not the same as no, and a
			# key that is fine should not be refused for a dropped call.
			_say("Could not reach Anthropic to check it; it will be tried "
				+ "when you design.", false)
		accepted.emit())


func _say(text: String, wrong: bool) -> void:
	_note.text = text
	# Wrong in the bad colour's words; a note that it was kept anyway quiet.
	_note.theme_type_variation = &"FieldError" if wrong else &"PanelNote"
	_note.visible = true


## The models list costs nothing and needs only a working key, so it is
## the question to ask. Straight to Anthropic, as every request with the
## key is, and never anywhere else.
func _ask_anthropic(key: String, done: Callable) -> void:
	var headers := PackedStringArray(["x-api-key: " + key,
		"anthropic-version: 2023-06-01"])
	if OS.has_feature("web"):
		headers.append("anthropic-dangerous-direct-browser-access: true")
	# Generous: a slow phone, or a browser drawing in software on a busy
	# machine, took longer than fifteen seconds to hear the answer, and a
	# check that gives up keeps the key unchecked.
	var got: Array = await PageFetch.ask(self, "https://api.anthropic.com/v1/models?limit=1", headers,
		HTTPClient.METHOD_GET, "", 30.0)
	done.call(int(got[1]) if int(got[0]) == HTTPRequest.RESULT_SUCCESS else 0)
