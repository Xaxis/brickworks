## The studio frame's theme and pictures (studioshell, 12-06).
##
## The frame's own controls take their look from the design system's Theme
## (themecore, res://ui/theme/brickworks_dark.tres) by role
## (theme_type_variation): Popover for the floating rail and bars, ToolButton
## for the rail's tools, ToolGroupColumn and ToolRow for their rows,
## IconButton, SecondaryButton, PrimaryButton, StatusText, Toast and
## ToastText. Set on the frame's own controls only, so nothing else the app
## draws changes before its turn to move onto the theme.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as AppHeader).
extends RefCounted

## Preloaded, so the web's first pack holds it (tools/web/start_closure.py
## follows preloads from main.tscn; a load by a string is not followed).
const THEME := preload("res://ui/theme/brickworks_dark.tres")
const TOOLS := "res://assets/ui/tools/"


## The frame's Theme: the design system's, light or dark as it is now
## (BwTheme.dark); dark, preloaded, until someone chooses light.
static func theme() -> Theme:
	return THEME if BwTheme.dark else BwTheme.theme(false)


## The top bar's Theme: dark in both, as the site's header is and as the bar's
## own ground (AppHeader.GROUND) is. In light the model's tab alone went white
## on the dark bar, its Find a command, Undo and Account staying dark (ngint).
static func header_theme() -> Theme:
	return THEME


## [param control] drawn by the top bar's theme as [param role].
static func dress_header(control: Control, role: StringName) -> void:
	control.theme = header_theme()
	control.theme_type_variation = role


## [param control] drawn by the frame's theme as [param role].
static func dress(control: Control, role: StringName) -> void:
	control.theme = theme()
	control.theme_type_variation = role


## A tool's picture (assets/ui/tools/NAME.svg) [param tall] units high, drawn
## at the window's density so it is crisp.
static func icon(name: String, tall: float, of: CanvasItem) -> Texture2D:
	return Icons.icon_for(TOOLS + name + ".svg", tall, Icons.density(of))
