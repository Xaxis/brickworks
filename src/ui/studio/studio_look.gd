## The studio frame's theme and pictures (studioshell, 12-06).
##
## The frame's own controls take their look from one Theme by role
## (theme_type_variation): themecore's IconButton, PrimaryButton, Toast and
## ToastText from res://ui/theme/brickworks_dark.tres, and the frame's own
## TopBar, DocTab, DocTabName, ToolRail, RailButton, FloatingBar, BarRow and
## BarLine from the stand-in beside this file (the same site tokens) until
## the design system draws them. Set on the frame's own controls only, so
## nothing else the app draws changes before its turn to move onto the theme.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as AppHeader).
extends RefCounted

## Preloaded, so the web's first pack holds both (tools/web/start_closure.py
## follows preloads from main.tscn; a load by a string is not followed).
const STANDIN := preload("res://src/ui/studio/standin_theme.tres")
const CORE := preload("res://ui/theme/brickworks_dark.tres")
const TOOLS := "res://assets/ui/tools/"

static var _theme: Theme = null


## The frame's Theme: themecore's, the roles it has not yet drawn (the top
## bar, the tab, the rail and its buttons, the floating bars) from the
## stand-in. Made once.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = STANDIN.duplicate()
	_theme.merge_with(CORE)
	return _theme


## [param control] drawn by the frame's theme as [param role].
static func dress(control: Control, role: StringName) -> void:
	control.theme = theme()
	control.theme_type_variation = role


## A tool's picture (assets/ui/tools/NAME.svg) [param tall] units high, drawn
## at the window's density so it is crisp.
static func icon(name: String, tall: float, of: CanvasItem) -> Texture2D:
	return Icons.icon_for(TOOLS + name + ".svg", tall, Icons.density(of))
