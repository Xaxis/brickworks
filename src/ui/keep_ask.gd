## A guest's one ask to keep their build with an account, said where they
## look while building (guestask, 2026-12-18).
##
## In the 7 days to 12-18, 23 studio visits put a part down, and eight of
## them built for 11 to 40 minutes, with 8 to 45 parts and the CAD tools.
## Their model was kept in their browser (KeepByName), and one of the eight
## made an account: the only offer to keep it with one was a line in the
## bell at the first keep (Main._offer_share), and one of the eight ever
## opened the bell (bench/results/funnel-2026-12-18 q13).
##
## So once the build the studio kept by a name has had real work, [constant
## PARTS] parts of the person's own or [constant MINUTES] minutes of the
## studio open, it is said once, at a pause KeepByName keeps it again (never
## under a drag or a placement, never in a dialog): on the status line at a
## desk (StatusBar.show_ask), the phone's status line on a phone
## (PhoneShell.ask). Its words say what is so and what an account gives:
## kept in this browser only; with a free account on every device, shared
## with a link, never lost when the browser is cleared. Its press is the
## sign-in by a code by email (Account.ask_for "keep"), and the account's
## own sync then takes what this device saved up, as it does for every
## sign-in. Not now ends it for that model. Each model gets its own, once:
## the names asked are kept on this device (ShellPrefs "keep_asked").
## The bell's line at the first keep stays as it was.
##
## The page's counter is told each step (web/tally.js STUDIO_ACTS): the ask
## shown, pressed, put away by Not now, and a sign-up that came from it.
## Made by Later.
class_name KeepAsk
extends Node

## Parts of the person's own on the plate, or minutes the studio has been
## open, before the ask: the bar of real work. Of the week's eight builders
## (q13), every one passed one or the other while still building; a visit of
## two minutes and four parts passes neither.
const PARTS := 15
const MINUTES := 10.0
## The preference that keeps which models were asked, by name.
const ASKED := "keep_asked"
## What the page's counter is told (web/tally.js STUDIO_ACTS).
const SHOWN := "studio.keep_ask_shown"
const PRESSED := "studio.keep_ask_pressed"
const NOT_NOW := "studio.keep_ask_not_now"
const SIGNED_UP := "studio.keep_ask_signed_up"

## The words, on a pill beside the model's name (KeepPill: the app bar after
## the tabs, the phone's top bar under the name), its reason in them, never
## in a tooltip (uxaudit15 #1): what is so, then what a free account gives;
## where the bar has no room for both, the gift alone, then its least
## ([method forms]). keep_ask_probe holds them, and their de/fr/es, whole on
## the bar at 1024 to 1440 and 390.
const LEAD := "Only in this browser"
const LEAD_DESKTOP := "Only on this computer"
const GIFT := "Keep it on every device: free"
const LEAST := "Keep it: free"
## More of what an account gives, under the pointer and for a screen reader.
const TIP := "With a free account it is on every device you sign in on, can be shared with a link, " \
	+ "and is never lost when this browser is cleared. You sign in with a code we email you."
## Said once the ask's sign-in returned with the account (uxaudit15 #6).
const KEPT := "“%s” is kept with your account: open it on any device at brickworks.diy/app"

## Main: its store, its bar, the shell's status line, the phone, the account.
var app: Node = null
## The model the ask stands for (ModelStore.model_now), -1 while none.
var shown_model: int = -1
## Its name.
var shown_name: String = ""
## Whether the ask was pressed this run, so a sign-up after it is its own.
var pressed: bool = false
## The model said to be kept with the account after the ask's sign-in, ""
## before (probes).
var kept_said: String = ""
## How many times it was shown this run, and what the page was told, in
## order (probes: a run off the web tells the page nothing).
var shown_count: int = 0
var told: Array[String] = []

var _watch: Timer


func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 1.0
	_watch.timeout.connect(_still_wanted)
	add_child(_watch)
	var account: Object = app.get("_account") if app != null else null
	if account != null and account.has_signal("signed_up"):
		account.connect("signed_up", _signed_up)


## Whether the studio has been open long enough to count as real work.
static func long_enough(ms: int = -1) -> bool:
	return (Time.get_ticks_msec() if ms < 0 else ms) >= int(MINUTES * 60000.0)


## Whether [param own] parts and [param ms] of the studio open are real work.
static func worked(own: int, ms: int) -> bool:
	return own >= PARTS or long_enough(ms)


## Whether the model [param name] was asked on this device already.
static func was_asked(name: String) -> bool:
	return (ShellPrefs.value(ASKED) as Array).has(name)


## A pause at which KeepByName kept [param model] again under [param name]:
## the ask said, if it is due. True when it was.
func look(model: int, name: String) -> bool:
	if app == null or shown_model >= 0 or name.is_empty() or was_asked(name):
		return false
	if not bool(app.call("_guest")):
		return false
	var store: ModelStore = app.get("_store")
	if store == null or store.world == null or store.model_now() != model:
		return false
	var own: int = store.world.brick_count() - store.scenery.size()
	if not worked(own, Time.get_ticks_msec()):
		return false
	show_for(model, name)
	return true


## The ask said for [param model], called [param name]: once, kept so.
func show_for(model: int, name: String) -> void:
	var asked: Array = (ShellPrefs.value(ASKED) as Array).duplicate()
	if not asked.has(name):
		asked.append(name)
		# The last few dozen are enough to tell a model asked from one not.
		ShellPrefs.put(ASKED, asked.slice(maxi(0, asked.size() - 40)))
	shown_model = model
	shown_name = name
	shown_count += 1
	_tell(SHOWN)
	var said: Array[String] = forms()
	var yes: Callable = func() -> void: _answered(true)
	var no: Callable = func() -> void: _answered(false)
	var phone: Node = app.get("_phone")
	if phone != null and Phone.on() and phone.has_method("ask"):
		phone.call("ask", said, tr(TIP), yes, no)
	else:
		var bar: Node = app.get("_bar")
		if bar != null and bar.has_method("show_ask"):
			bar.call("show_ask", said, tr(TIP), yes, no)
	_watch.start()


## The pill put up as it is asked, for a check that lays the bars out with it
## (tools/web/fit_check.mjs's pill rule, through Main's brickworksAskKeep):
## nothing counted, nothing kept, and no press does anything.
func show_for_check() -> void:
	var nothing: Callable = func() -> void: pass
	var phone: Node = app.get("_phone")
	if phone != null and Phone.on() and phone.has_method("ask"):
		phone.call("ask", forms(), tr(TIP), nothing, nothing)
	elif app.get("_bar") != null:
		app.get("_bar").call("show_ask", forms(), tr(TIP), nothing, nothing)


## The pill's words in the language now, longest first: what is so and what
## an account gives; the gift alone; its least.
static func forms() -> Array[String]:
	var lead: String = TranslationServer.translate(LEAD if OS.has_feature("web") else LEAD_DESKTOP)
	var gift: String = TranslationServer.translate(GIFT)
	return [lead + " · " + gift, gift, TranslationServer.translate(LEAST)]


## Whether the ask stands now, on either line.
func showing() -> bool:
	return shown_model >= 0


## The ask taken away unanswered: another model open, or nobody a guest any
## more (signed in by another door). It never comes back for that model.
func drop() -> void:
	if shown_model < 0:
		return
	shown_model = -1
	_watch.stop()
	for host: String in ["_phone", "_bar"]:
		var on: Node = app.get(host)
		if on != null and on.has_method("drop_ask"):
			on.call("drop_ask")


func _still_wanted() -> void:
	if shown_model < 0:
		_watch.stop()
		return
	var store: ModelStore = app.get("_store")
	if store == null or store.model_now() != shown_model or not bool(app.call("_guest")):
		drop()


## [param yes]: the press, the sign-in by an emailed code; else Not now.
func _answered(yes: bool) -> void:
	drop()
	if not yes:
		_tell(NOT_NOW)
		return
	pressed = true
	_tell(PRESSED)
	var account: Object = app.get("_account")
	if account == null:
		return
	var name: String = shown_name
	if bool(await account.call("ask_for", "keep")):
		# Said once, where the person reads what the studio did: the ask
		# promised every device, and after the code and the age nothing said
		# it had happened, or where to see it (uxaudit15 #6). The account's
		# sync took this device's models up as the sign-in ended; one it could
		# not keep says so after this (CloudModels.said).
		var bar: Node = app.get("_bar")
		if bar != null:
			bar.call("say", tr(KEPT) % name)
		kept_said = name


## A new account's sign-up finished (Account.signed_up): its own, when the
## ask was pressed this run.
func _signed_up() -> void:
	if pressed:
		_tell(SIGNED_UP)


func _tell(act: String) -> void:
	told.append(act)
	Account.tell_act(act)
