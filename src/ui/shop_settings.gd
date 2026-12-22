## Settings › Shops: the builder's own BrickLink keys, which price their
## models' parts (ShopPrices; buyparts, 12-10).
##
## Without keys nothing in the app shows a price, and this section says only
## what keys would do and where BrickLink gives them. The wanted lists need no
## key: the parts list's Buy or export makes them for everyone.
##
## The four values BrickLink's API page gives (a consumer key and secret, a
## token and its secret), each in a field that hides what is typed, kept the
## moment Keep is pressed and then cleared from the fields: a key left in a
## field is a screenshot away from being someone else's (AiSettings does the
## same). Where they are kept is said beside them (KeyStore), and that the
## secrets never leave the device: the app signs each call itself. Check
## asks BrickLink for one price. Currency and new or used are what prices
## are asked in; Hide colours with no sales is the colour picker's.
##
## Drawn by the design system: the app's theme, its roles on each control.
class_name ShopSettings
extends VBoxContainer

## Where BrickLink gives a builder API keys.
const KEYS_PAGE := "https://www.bricklink.com/v2/api/register_consumer.page"

var fields: Dictionary = {}
var keep: Button
var check: Button
var forget: Button
var forget_prices: Button
var currency: OptionButton
var used: OptionButton
var hide_unsold: CheckButton
var said: Label
var _kept: Label
var _with_keys: Array[Control] = []


func _ready() -> void:
	theme_type_variation = &"DialogColumn"
	_note(self, ("Price your models' parts at BrickLink with your own API keys: each lot's average over the "
		+ "last six months, in the parts list, the colours and Make it cheaper. Without keys Brickworks "
		+ "shows no prices, and Buy or export still makes BrickLink and Brick Owl lists for anyone."))
	var get_keys: LinkButton = Look.link("Get keys from BrickLink (My account › API)")
	get_keys.tooltip_text = ("Register a consumer, then an access token. Give the token the address 0.0.0.0 "
		+ "(and mask 0.0.0.0) so it works wherever you build: a browser reaches BrickLink through "
		+ "Brickworks' relay, whose address changes.")
	get_keys.pressed.connect(func() -> void: Outside.open_link(KEYS_PAGE))
	add_child(get_keys)

	_heading("BrickLink keys")
	for pair: Array in ShopPrices.KEY_NAMES:
		var field := LineEdit.new()
		field.secret = str(pair[0]).ends_with("secret")
		field.placeholder_text = str(pair[1])
		field.accessibility_name = str(pair[1])
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.text_submitted.connect(func(_typed: String) -> void: _keep())
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ButtonRow"
		var words := Label.new()
		words.text = str(pair[1])
		words.theme_type_variation = &"FieldLabel"
		words.custom_minimum_size.x = 130.0
		row.add_child(words)
		row.add_child(field)
		add_child(row)
		fields[pair[0]] = field
	var buttons := HFlowContainer.new()
	buttons.theme_type_variation = &"ButtonFlow"
	add_child(buttons)
	keep = Button.new()
	keep.text = "Keep the keys"
	keep.theme_type_variation = &"PrimaryButton"
	keep.tooltip_text = "Keep them on this device, and clear the fields"
	keep.pressed.connect(_keep)
	buttons.add_child(keep)
	check = Button.new()
	check.text = "Check them"
	check.tooltip_text = "Ask BrickLink for one price with the keys kept"
	check.pressed.connect(func() -> void: await _check())
	buttons.add_child(check)
	forget = Button.new()
	forget.text = "Forget the keys"
	forget.theme_type_variation = &"QuietButton"
	forget.tooltip_text = "No copy of them left on this device; no price shows until keys are given again"
	forget.pressed.connect(func() -> void:
		ShopPrices.forget_keys()
		_say("The keys are gone from this device. No price shows until you give them again.")
		_show())
	buttons.add_child(forget)
	_kept = Label.new()
	_kept.theme_type_variation = &"FieldHelp"
	_kept.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_kept)
	said = Label.new()
	said.theme_type_variation = &"FieldHelp"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.visible = false
	add_child(said)

	var prices_heading: Label = _heading("Prices")
	currency = OptionButton.new()
	for code: String in ShopPrices.CURRENCIES:
		currency.add_item(code)
	currency.select(ShopPrices.CURRENCIES.keys().find(ShopPrices.currency()))
	currency.item_selected.connect(func(at: int) -> void:
		ShellPrefs.put("shop_currency", str(ShopPrices.CURRENCIES.keys()[at]))
		ShopPrices.of(get_tree()).priced.emit())
	_row("Currency", currency, "The currency BrickLink's prices are asked in")
	used = OptionButton.new()
	used.add_item("New parts")
	used.add_item("Used parts")
	used.select(1 if ShopPrices.condition() == "U" else 0)
	used.item_selected.connect(func(at: int) -> void:
		ShellPrefs.put("shop_condition", "U" if at == 1 else "N")
		ShopPrices.of(get_tree()).priced.emit())
	_row("Prices of", used, "Prices of new parts, or of used ones")
	hide_unsold = CheckButton.new()
	hide_unsold.theme_type_variation = &"SettingSwitch"
	hide_unsold.text = "Hide colours with no sales"
	hide_unsold.tooltip_text = "In the colours, leave out a colour the part has not sold in for six months"
	hide_unsold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hide_unsold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Its words wrap where the sheet is narrower than they are, as every
	# Settings switch's (ControlsDialog._switch): 220 of a 390 phone's 228 at
	# 150%, a scroll bar short of past it (stickerai).
	hide_unsold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide_unsold.button_pressed = bool(ShellPrefs.value("hide_unsold_colours"))
	hide_unsold.toggled.connect(func(on: bool) -> void:
		ShellPrefs.put("hide_unsold_colours", on)
		ShopPrices.of(get_tree()).priced.emit())
	add_child(hide_unsold)
	forget_prices = Button.new()
	forget_prices.text = "Forget the prices kept here"
	forget_prices.theme_type_variation = &"QuietButton"
	forget_prices.alignment = HORIZONTAL_ALIGNMENT_LEFT
	forget_prices.tooltip_text = "Each price is asked again the next time it is shown"
	forget_prices.pressed.connect(func() -> void:
		ShopPrices.of(get_tree()).forget_prices()
		_say("The prices kept on this device are gone: each is asked again when shown."))
	add_child(forget_prices)
	var terms: Label = _note(self, ("Prices asked with your keys are yours, by BrickLink's terms: kept on this "
		+ "device only, for a week, and never sent to Brickworks or shown to anyone else. BrickLink allows 5,000 "
		+ "lookups a day."))
	for control: Control in [check, forget, prices_heading, currency, used, hide_unsold, forget_prices, terms]:
		_with_keys.append(control)
	_show()


## What is kept, said, and what needs keys shown only with them.
func _show() -> void:
	var with: Dictionary = ShopPrices.keys()
	for control: Control in _with_keys:
		control.visible = not with.is_empty()
	(currency.get_parent() as Control).visible = not with.is_empty()
	(used.get_parent() as Control).visible = not with.is_empty()
	if with.is_empty():
		_kept.text = "No keys kept. Paste all four, then Keep."
		return
	var where: String = KeyStore.place(ShopPrices.KEY_FILE)
	_kept.text = "Kept: consumer key %s, token %s. %s The secrets never leave this device: Brickworks signs each call here." % [
		ProviderSettings.fingerprint(str(with["consumer_key"])), ProviderSettings.fingerprint(str(with["token"])),
		KeyStore.said(where if not where.is_empty() else KeyStore.keychain(), OS.has_feature("web"))]


func _keep() -> void:
	var given: Dictionary = {}
	for name: String in fields:
		given[name] = (fields[name] as LineEdit).text
	var problem: String = ShopPrices.keep_keys(given)
	if not problem.is_empty():
		_say(problem)
		return
	for name: String in fields:
		(fields[name] as LineEdit).text = ""
	_say("Kept. Prices show in the parts list and the colours.")
	_show()


## One price asked with the keys kept, and what came back said.
func _check() -> void:
	var prices: ShopPrices = ShopPrices.of(get_tree())
	check.disabled = true
	_say("Asking BrickLink…")
	var answers: Array = await prices.send([["3001", 11]])
	check.disabled = false
	var answer: Dictionary = answers[0] if not answers.is_empty() else {}
	var status: int = int(answer.get("status", 0))
	var body: Variant = answer.get("body")
	if status == 200 and body is Dictionary and (body as Dictionary).get("data") is Dictionary:
		var data: Dictionary = body["data"]
		if int(data.get("total_quantity", 0)) == 0:
			_say("They work: BrickLink answered, with no sales of a Brick 2 x 4 in Black in six months.")
		else:
			_say("They work: a Brick 2 x 4 in Black sold for %s on average." % ShopPrices.money(
				float(str(data.get("qty_avg_price", "0"))), str(data.get("currency_code", ShopPrices.currency()))))
	elif status == 401 or status == 403:
		var meta: Dictionary = (body as Dictionary).get("meta", {}) if body is Dictionary else {}
		_say("BrickLink refused them (%s). Check each value, and that the token's address is 0.0.0.0." % str(
			meta.get("message", status)))
	else:
		_say("BrickLink did not answer (%s). Try again in a moment." % ("no answer" if status == 0 else str(status)))


func _say(words: String) -> void:
	said.text = words
	said.visible = true


func _row(words: String, control: Control, tip: String) -> void:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	var label := Label.new()
	label.text = words
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.tooltip_text = tip
	row.add_child(label)
	control.custom_minimum_size.x = 160.0
	control.tooltip_text = tip
	control.accessibility_name = words
	row.add_child(control)
	add_child(row)


func _heading(words: String) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = &"SectionHeader"
	add_child(made)
	return made


func _note(into: Control, words: String) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = &"FieldHelp"
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(made)
	return made


## Its controls, for a flow and a check to find.
func controls_by_name() -> Dictionary:
	var named: Dictionary = {"shops_keep": keep, "shops_check": check, "shops_forget": forget,
		"shops_currency": currency, "shops_used": used, "shops_hide_unsold": hide_unsold, "shops_said": said}
	for name: String in fields:
		named["shops_" + name] = fields[name]
	return named
