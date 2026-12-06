## The studio frame's theme and pictures (studioshell, 12-06).
##
## The frame's own controls take their look from one Theme by role
## (theme_type_variation): TopBar, DocTab, ToolRail, ToolButton, IconButton,
## FloatingBar, PrimaryButton, StatusBar, Toast, Card, Chip. themecore's
## res://ui/theme/brickworks_dark.tres is that Theme once it lands; until then
## the stand-in beside this file, from the same site tokens, draws the roles
## it lacks. Set on the frame's own controls only, so nothing else the app
## draws changes before its turn to move onto the theme.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as AppHeader).
extends RefCounted

const STANDIN := "res://src/ui/studio/standin_theme.tres"
const CORE := "res://ui/theme/brickworks_dark.tres"
const TOOLS := "res://assets/ui/tools/"

static var _theme: Theme = null


## The frame's Theme: themecore's where it exists, its missing roles drawn
## by the stand-in; else the stand-in alone. Made once.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var standin: Theme = load(STANDIN)
	if ResourceLoader.exists(CORE):
		_theme = standin.duplicate()
		_theme.merge_with(load(CORE))
	else:
		_theme = standin
	return _theme


## [param control] drawn by the frame's theme as [param role].
static func dress(control: Control, role: StringName) -> void:
	control.theme = theme()
	control.theme_type_variation = role


## A tool's picture (assets/ui/tools/NAME.svg) [param tall] units high, drawn
## at the window's density so it is crisp.
static func icon(name: String, tall: float, of: CanvasItem) -> Texture2D:
	return Icons.icon_for(TOOLS + name + ".svg", tall, Icons.density(of))
