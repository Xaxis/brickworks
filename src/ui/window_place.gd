## The desktop window opens where it was left: its size and place, and
## whether it was maximised or full screen, as every Mac and Windows app
## does. Kept in graphics.cfg, the file Godot reads before it makes the
## window (application/config/project_settings_override), so the window is
## made there at the start and never seen to jump; GraphicsMode keeps the
## same file's graphics choice beside it.
##
## Only a package's (an export template's): a probe or the editor's run
## opens at the project's own size every time, whatever the last one left.
class_name WindowPlace
extends RefCounted

const _SIZE := "window/size/"
## The smallest window worth keeping: anything less was a mistake of the
## moment, and the next start opens at the project's size.
const _LEAST := Vector2i(640, 400)
## Whether this start stays a window ([method onto_a_screen]).
static var _staying: bool = false


## Whether this run keeps and restores its window: a desktop package's.
static func kept() -> bool:
	return OS.has_feature("template") and OS.has_feature("pc") and not OS.has_feature("web") \
		and DisplayServer.get_name() != "headless" and ShellPrefs.keeps()


## The window as it is now, for the next start: called as the app quits,
## however it quits (Main._exit_tree). A maximised or full screen window
## keeps the plain size it had before, which it goes back to.
static func keep() -> void:
	if not kept() or not _staying:
		return
	var mode: int = DisplayServer.window_get_mode()
	var file := ConfigFile.new()
	file.load(GraphicsMode.WHERE)
	if mode == DisplayServer.WINDOW_MODE_WINDOWED:
		var size: Vector2i = DisplayServer.window_get_size()
		var at: Vector2i = DisplayServer.window_get_position()
		if size.x >= _LEAST.x and size.y >= _LEAST.y and _on_a_screen(Rect2i(at, size)):
			file.set_value("display", _SIZE + "window_width_override", size.x)
			file.set_value("display", _SIZE + "window_height_override", size.y)
			file.set_value("display", _SIZE + "initial_position_type", 0)
			file.set_value("display", _SIZE + "initial_position", at)
	elif mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	elif mode == DisplayServer.WINDOW_MODE_MINIMIZED:
		mode = DisplayServer.WINDOW_MODE_WINDOWED
	file.set_value("display", _SIZE + "mode", mode)
	file.set_value("", "config_version", 5)
	file.save(GraphicsMode.WHERE)


## At the start of a window that stays (Main: not a start that handed its
## file to the window that is up, whose place says nothing): one kept on a
## screen that is gone (a display unplugged since) is brought onto the main
## one, in its middle.
static func onto_a_screen() -> void:
	if not kept():
		return
	_staying = true
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var size: Vector2i = DisplayServer.window_get_size()
	if _on_a_screen(Rect2i(DisplayServer.window_get_position(), size)):
		return
	var screen: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## What a start's log says of the window: "1600x900 at 160,90, windowed".
static func said() -> String:
	var at: Vector2i = DisplayServer.window_get_position()
	var size: Vector2i = DisplayServer.window_get_size()
	var mode: int = DisplayServer.window_get_mode()
	var named: String = {DisplayServer.WINDOW_MODE_MAXIMIZED: "maximised",
		DisplayServer.WINDOW_MODE_FULLSCREEN: "full screen",
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN: "full screen",
		DisplayServer.WINDOW_MODE_MINIMIZED: "minimised"}.get(mode, "windowed")
	return "%dx%d at %d,%d, %s" % [size.x, size.y, at.x, at.y, named]


## Whether most of the title's strip of [param rect] is on a screen, so a
## person can take hold of it.
static func _on_a_screen(rect: Rect2i) -> bool:
	var title := Rect2i(rect.position, Vector2i(rect.size.x, 32))
	for n: int in DisplayServer.get_screen_count():
		var shared: Rect2i = DisplayServer.screen_get_usable_rect(n).intersection(title)
		if shared.size.x * 2 >= title.size.x and shared.size.y > 0:
			return true
	return false
