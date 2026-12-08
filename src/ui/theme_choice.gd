## Light or dark, as the person chose it: System (the computer's own), Light
## or Dark (uxfixC, 12-08). Light was built (BwTheme's light themes, every
## surface's retheme) and nothing reached it: the site and its loading page
## came up light on a light computer, and the studio dark (uxaudit3 item 8).
##
## In a browser the choice is the site's own, kept in localStorage under
## brickworks.theme (web/theme.js: "system", "light" or "dark"), so the site
## and the app are one choice: made in either, the other follows, an open
## tab of either at once (the storage event). At a desk it is kept with the
## app's settings (ShellPrefs "theme"). System follows the computer while the
## app is open (the browser's prefers-color-scheme, the desktop's own).
##
## A check's run keeps the app's dark under System (a probe through
## tools/probe.sh or check.sh, BRICKWORKS_OPEN_NOTHING; a driven browser,
## navigator.webdriver, whose computer is light unless it asks): its
## pictures and colours stay the ones it was written for, and a check of
## light asks for it by the choice, as a person does.
class_name ThemeChoice
extends RefCounted

## The choices, in the order Settings shows them, and their words.
const CHOICES: PackedStringArray = ["system", "light", "dark"]
const WORDS: PackedStringArray = ["System", "Light", "Dark"]
## Where a browser keeps the choice: the site's own key (web/theme.js).
const KEY := "brickworks.theme"

## Said whenever light or dark changes, or the choice does.
static var heard := Heard.new()
## The computer's answer, as a check gives it (-1: ask the computer; 0
## light, 1 dark): a probe that proves System follows the computer.
static var system_said: int = -1

static var _tree: SceneTree
## The browser's callbacks, kept: one let go is never called.
static var _calls: Array = []
static var _following: bool = false


## Says [signal changed] when light or dark, or the choice, changes.
class Heard extends RefCounted:
	signal changed


## The choice: "system", "light" or "dark".
static func chosen() -> String:
	var said: String = ""
	if OS.has_feature("web"):
		said = str(JavaScriptBridge.eval(
			"(() => { try { return localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % KEY, true))
	else:
		said = str(ShellPrefs.value("theme"))
	return said if said in CHOICES else "system"


## [param choice] ("system", "light" or "dark") made, kept where the site
## keeps it in a browser, and the app dressed in it at once.
static func choose(choice: String) -> void:
	if not choice in CHOICES:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', %s); } catch (e) {}" % [KEY, JSON.stringify(choice)],
			true)
	else:
		ShellPrefs.put("theme", choice)
	apply()
	heard.changed.emit()


## Whether the app is dark under [param choice] (the one made by default).
static func dark_for(choice: String = "") -> bool:
	if choice.is_empty():
		choice = chosen()
	if choice == "light":
		return false
	if choice == "dark":
		return true
	return system_dark()


## Whether the computer asks for dark; dark where it says nothing, and under
## a check (above).
static func system_dark() -> bool:
	if system_said >= 0:
		return system_said == 1
	if OS.has_environment("BRICKWORKS_OPEN_NOTHING"):
		return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval(
			"navigator.webdriver === true || !matchMedia('(prefers-color-scheme: light)').matches", true))
	if DisplayServer.is_dark_mode_supported():
		return DisplayServer.is_dark_mode()
	return true


## The app in light or dark as the choice says now.
static func apply() -> void:
	var was: bool = BwTheme.dark
	BwTheme.set_dark(_tree, dark_for())
	if was != BwTheme.dark:
		heard.changed.emit()


## Light or dark taken from the choice before the first panel is made, and
## followed from now on: the computer's own as it changes, and in a browser
## the site's choice made in another tab.
static func start(tree: SceneTree) -> void:
	_tree = tree
	apply()
	if _following:
		return
	_following = true
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if window == null:
			return
		var again: JavaScriptObject = JavaScriptBridge.create_callback(func(_args: Array) -> void: apply())
		_calls.append(again)
		var media: JavaScriptObject = window.matchMedia("(prefers-color-scheme: light)")
		if media != null:
			media.addEventListener("change", again)
		var stored: JavaScriptObject = JavaScriptBridge.create_callback(func(args: Array) -> void:
			var event: JavaScriptObject = args[0] if not args.is_empty() else null
			if event == null or str(event.key) == KEY:
				apply()
				heard.changed.emit())
		_calls.append(stored)
		window.addEventListener("storage", stored)
	elif DisplayServer.get_name() != "headless":
		DisplayServer.set_system_theme_change_callback(func() -> void: apply())
