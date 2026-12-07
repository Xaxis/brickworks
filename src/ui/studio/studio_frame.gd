## The studio's frame on a desktop's width (studio2, 12-07): six fixed zones,
## as every professional CAD program keeps them (docs/STUDIO_LAYOUT.md, its
## pictures in docs/layout/), and nothing floating over the model.
##
##   App bar      44  the mark, the menus, the document tabs, command search,
##                    Undo and Redo, Simple | Full, Share, the bell, account
##                    (ModelBar, laid out so).
##   Tool bar     56  the registry's tools in the hand's order, Snap and Turn,
##                    and what is made from the model at its end (ToolBar).
##   Left panel  288  Parts, Model and Steps as tabs (LeftPanel).
##   Viewport   rest  the model, the view cube, the gizmos in the scene.
##   Inspector   300  what is selected, or the model's facts (InspectorPanel).
##   Status bar   28  what the tool does or what was just done; the facts.
##
## Each zone is a container of the window's column (Main._build_ui: the bar,
## this tool bar, the row of the left panel, the model's room and the
## inspector, the status line), so no zone can lie over another or over the
## model. What was said as a banner over the model or a toast at its foot is
## a line of the bell's list (Notices) or the status line's words.
##
## The owner, 12-07, of the frame before it (a rail of tools floating over the
## model, two groups of tools at its foot, a bar beside the selection, two side
## strips, banners and toasts over the model): "disorganized chaos" beside the
## other CAD programs; "completely start over".
extends Node

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const CommandsAdapter := preload("res://src/ui/studio/commands_adapter.gd")
const ToolBarScript := preload("res://src/ui/studio/tool_bar.gd")
const LeftPanelScript := preload("res://src/ui/studio/left_panel.gd")
const InspectorPanelScript := preload("res://src/ui/studio/inspector_panel.gd")

var app: Node
var shell: Shell
var commands: RefCounted
var tool_bar: PanelContainer
var left: PanelContainer
var inspector: PanelContainer
## A shared model's viewer (Main._enter_view): none of the builder's tools;
## the viewer has its own bar.
var viewing: bool = false:
	set(value):
		viewing = value
		if tool_bar != null:
			tool_bar.visible = not value

## The most parts whose steps the left panel works out itself, at once.
const STEPS_PLANNED_MOST := 400

## When the frame last looked at its buttons (ticks, ms).
var _looked_at: int = 0


## The zones laid out in [param column], the window's column of bars (Main):
## the tool bar under the app bar, the status line at its foot.
func mount(column: Control) -> void:
	name = "StudioFrame"
	add_to_group(BwTheme.FOLLOWS)
	commands = CommandsAdapter.new()
	commands.shell = shell
	# The registry's old bar of pictures stays made for what reads its
	# choosers' state, never shown: the tool bar is its every button.
	if shell.toolbar != null:
		shell.toolbar.visible = false
	tool_bar = ToolBarScript.new()
	tool_bar.commands = commands
	tool_bar.shell = shell
	column.add_child(tool_bar)
	column.move_child(tool_bar, shell.bar.get_index() + 1)
	shell.verbs.mode_changed.connect(func(_mode: String) -> void: tool_bar.call("show_state"))
	shell.builder.selection_changed.connect(func(_count: int) -> void: tool_bar.call("show_state"))
	# The status line: what was just said for a while, else what the tool
	# does, on the left; the facts on the right. 28 high.
	shell.status.facts_only = false
	shell.status.framed = true
	StudioLook.dress(shell.status, &"FrameStatus")
	shell.status.custom_minimum_size.y = 28.0
	# "Opened Car · 61 bricks" was a toast over the model's foot: the status
	# line says it for a while (ModelBar._say), and nothing else does.
	left = LeftPanelScript.new()
	left.world = shell.world
	left.plan_steps = func() -> Variant:
		var steps: Node = app.get("_steps")
		if steps != null and steps.visible:
			return steps.call("steps")
		# Planned here only where it is a frame's work: a big set's plan is
		# the timeline's, on its own pace (no frame over 16 ms of the panel's).
		if shell.world.brick_count() > STEPS_PLANNED_MOST:
			return null
		return Instructions.plan(shell.world, shell.library, shell.store.scenery, {}, false)
	left.show_step = func(number: int) -> void:
		var steps: Node = app.get("_steps")
		if steps == null:
			return
		if not steps.visible:
			await app.call("_toggle_steps")
		steps.call("show_step", number)


## Simple in the same frame (docs/STUDIO_LAYOUT.md): the tool bar Simple's few
## tools, run as Simple runs them; the left panel its tray.
func set_simple(yes: bool) -> void:
	tool_bar.run_simple = func(command: String) -> void:
		var simple: Node = app.get("_simple")
		if simple == null or not bool(simple.call("run_command", command)):
			shell.run(command)
	tool_bar.simple_can = func(command: String) -> bool:
		var simple: Node = app.get("_simple")
		if command == "fit":
			return true
		if simple == null:
			return false
		# Turn turns the brick in hand first (SimpleLayer.turns_in_hand): it
		# was greyed with a brick in hand and nothing selected.
		if command == "rotate_held" and bool(simple.call("turns_in_hand")):
			return true
		return not (simple.call("acts_on") as Array).is_empty()
	tool_bar.call("set_simple", yes)
	left.call("set_simple", yes)


## The inspector, round the selection card Main made: down the right.
func make_inspector(card: Control) -> PanelContainer:
	inspector = InspectorPanelScript.new()
	inspector.shell = shell
	inspector.card = card
	return inspector


## Lit and greyed as things stand, five times a second while anything is
## happening: a key, a menu or a slow command turns a tool on with no press
## of the bar's own.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _looked_at < 200:
		return
	_looked_at = now
	if tool_bar != null:
		tool_bar.call("show_state")
	if not Wake.owed(_looked_at):
		Wake.rest(self)


## Light or dark changed (BwTheme.set_dark): every zone dressed again, the
## app bar with them (studio3), its ground laid again in the new colours.
func retheme() -> void:
	if app != null:
		BwTheme.redress(app)
		shell.bar.refit()


## Every control of the frame by the name a check presses it by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if tool_bar != null and tool_bar.is_visible_in_tree():
		out.merge(tool_bar.call("controls_by_name"), true)
	if left != null and left.is_visible_in_tree():
		out.merge(left.call("controls_by_name"), true)
	if inspector != null and inspector.is_visible_in_tree():
		out.merge(inspector.call("controls_by_name"), true)
	var bar: ModelBar = shell.bar
	if bar.tabs != null and bar.tabs.is_visible_in_tree():
		out["tool_share"] = bar.share_button
		out["tool_undo"] = bar.undo_button
		out["tool_redo"] = bar.redo_button
		out["new"] = bar.tabs.controls_by_name()["doc_new"]
	if bar.bell != null and bar.bell.is_visible_in_tree():
		out["bell"] = bar.bell
	return out
