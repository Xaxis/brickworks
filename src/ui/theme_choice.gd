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
## tools/probe.sh or check.sh, BRICKWORKS_OPEN_NOTHING; a browser check that
## asked for the quiet start by name, QUIET): its pictures and colours stay
## the ones it was written for, and a check of light asks for it by the
## choice, as a person does. Any other browser, a check's too, follows its
## computer as a person's does (personmode, 12-12: the app read
## navigator.webdriver, so no browser check ever saw light under System).
##
## What it keeps that others connect to (its signal, the account's hook, the
## browser's callbacks) lives on the app's tree (TreeKept), never in a static:
## a static holding another script's lambda aborts the app at quit.
class_name ThemeChoice
extends RefCounted

## The choices, in the order Settings shows them, and their words.
const CHOICES: PackedStringArray = ["system", "light", "dark"]
const WORDS: PackedStringArray = ["System", "Light", "Dark"]
## Where a browser keeps the choice: the site's own key (web/theme.js).
const KEY := "brickworks.theme"
## A check's quiet start, asked by name (?check=quiet; Main.quiet_check).
const QUIET := "--check=quiet"

## The computer's answer, as a check gives it (-1: ask the computer; 0
## light, 1 dark): a probe that proves System follows the computer.
static var system_said: int = -1


## What is kept on the tree: [signal changed], said when light or dark, or
## the choice, changes; [member keep], each choice made here kept on the
## account too (Main: POST /api/account?op=theme, as web/theme-account.js
## sends the site's; the site asks the account's at a sign-in, and a choice
## it never heard was put back to the older one there); the browser's
## callbacks, kept so they are called.
class Kept extends RefCounted:
	signal changed
	var keep: Callable = Callable()
	var calls: Array = []
	var following: bool = false


static func kept() -> Kept:
	return TreeKept.one(&"theme_choice", Kept) as Kept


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
	kept().changed.emit()
	if kept().keep.is_valid():
		kept().keep.call(choice)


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
	if OS.has_environment("BRICKWORKS_OPEN_NOTHING") or OS.get_cmdline_user_args().has(QUIET):
		return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("!matchMedia('(prefers-color-scheme: light)').matches", true))
	if DisplayServer.is_dark_mode_supported():
		return DisplayServer.is_dark_mode()
	return true


## The app in light or dark as the choice says now.
static func apply() -> void:
	var was: bool = BwTheme.dark
	BwTheme.set_dark(Engine.get_main_loop() as SceneTree, dark_for())
	if was != BwTheme.dark:
		kept().changed.emit()


## Light or dark taken from the choice before the first panel is made, and
## followed from now on: the computer's own as it changes, and in a browser
## the site's choice made in another tab.
static func start() -> void:
	apply()
	var held: Kept = kept()
	if held.following:
		return
	held.following = true
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if window == null:
			return
		var again: JavaScriptObject = JavaScriptBridge.create_callback(Callable(ThemeChoice, &"_heard"))
		held.calls.append(again)
		var media: JavaScriptObject = window.matchMedia("(prefers-color-scheme: light)")
		if media != null:
			media.addEventListener("change", again)
		var stored: JavaScriptObject = JavaScriptBridge.create_callback(Callable(ThemeChoice, &"_stored"))
		held.calls.append(stored)
		window.addEventListener("storage", stored)
	elif DisplayServer.get_name() != "headless":
		DisplayServer.set_system_theme_change_callback(Callable(ThemeChoice, &"apply"))


## The browser's computer turned light or dark.
static func _heard(_args: Array) -> void:
	apply()


## The site's choice made in another tab (the storage event).
static func _stored(args: Array) -> void:
	var event: JavaScriptObject = args[0] if not args.is_empty() else null
	if event == null or str(event.key) == KEY:
		apply()
		kept().changed.emit()
