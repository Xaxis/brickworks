## Text fields give the keys back.
##
## The owner: "When the user names a build (renames it), the text input
## never loses focus and can't control the CAD controls." Godot keeps a
## field focused after Enter, and a click on the 3D view lands on no
## control, so nothing took the focus away: every shortcut and every view
## key went into the field until something else was clicked — and the
## app's own key handler stands aside for a focused field, as it must
## while somebody is typing.
##
## So, for every field in the app, the model's name, the part search, the
## assistant's brief, the properties' numbers, the minifigure's name and
## any added later: Enter (where a field has nothing else to do with it),
## Tab, Escape and a press anywhere outside the field end the typing.
## Escape also puts back what the field said when the typing began, or what
## Enter last kept, in a field marked for it (``revert_on_escape``), which
## the model's name is; and a search marked [constant CLEAR_ON_ESCAPE] it
## empties first, the keys kept there.
##
## And the controls Tab reaches that are not fields (the toolbar, the bin's
## tiles and colours, the view cube: [method by_keyboard]) have the keys only
## while Tab or the arrows put them there. A click on one does what it does
## and leaves the keys with the model, as before: a tile kept after a click
## walked its arrows round the grid, and Right never reached the timeline
## (the CAD task test, 2026-10-16); a button kept took the space bar.
class_name FocusGuard
extends Node

## Marks a control that Tab and the arrows reach, and a click does not keep.
const BY_KEYBOARD := &"by_keyboard"
## Marks a field that keeps the keys after Enter: the steps' search (Enter
## goes to the next) and Build together's chat (the next line typed on).
const KEEP_ON_ENTER := &"keep_focus_on_enter"
## The group of what lies over the frame and has the keys while it shows: the
## sign-in screen, and every dialog Main insets over the model. Tab and F6 go
## into the one showing rather than the frame behind it, and Tab in one of
## its fields goes on to its next control: there is no model to give the
## keys back to there.
const OVER := &"over_the_frame"
## Marks a search field whose Escape clears what was typed and keeps the
## keys there for the next words; Escape in it empty leaves it as in any
## field (LibraryDialog's search).
const CLEAR_ON_ESCAPE := &"clear_on_escape"
## Marks a row or a grid whose Left and Right walk its controls in order,
## round from the last to the first ([method along]).
const ALONG := &"keys_along"
## Marks the model's room among the frame's zones (Main._over_model): a stop
## of Tab and F6 like any control's, where the keys go back to the model
## (nothing focused, its keys the view's and the selection's) and the ring is
## drawn round the model instead (uxaudit6 #4: "Tab and Shift+Tab move a
## visible ring through the app bar, tools, parts, model and inspector").
const MODEL_STOP := &"keys_model_stop"


## [param container]'s controls walked by Left and Right in their order,
## round its end: a palette's swatches, where the engine's nearest control
## to the right of the row's first was a part's tile above it (toolcolumn).
static func along(container: Control) -> void:
	container.set_meta(ALONG, true)


## [param control] in the keyboard's order: Tab and the arrows reach it, and
## a press of Return or the space bar there is a click. A click still leaves
## the keys with the model.
## Whether an Escape now is [param focused]'s own: a search marked
## [constant CLEAR_ON_ESCAPE] with words in it, which the Escape empties. A
## dialog the search is in leaves that Escape to it (BwDialog._input): since
## the Library became a design-system dialog (12-06) its Escape put the
## Library away with "6056" still in the search its own words say Escape
## clears (reds20).
static func clears_on_escape(focused: Control) -> bool:
	var field: LineEdit = focused as LineEdit
	return field != null and field.has_meta(CLEAR_ON_ESCAPE) and not field.text.is_empty()


static func by_keyboard(control: Control) -> void:
	control.focus_mode = Control.FOCUS_ALL
	control.set_meta(BY_KEYBOARD, true)


## The ring round a control the keys are on, drawn only when Tab or the
## arrows put them there (a control a click reached draws no focus): the
## design system's (BwThemeBuilder._ring), the focus colour of light or dark
## standing FOCUS_OFFSET outside it, as every themed control and dialog draws
## it. It was the accent's light blue an edge's width out, which on the light
## ground hardly showed (uxaudit6 #4).
static func ring(corner: int = 5) -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = BwTokens.colour("focus", BwTheme.dark)
	ring.set_border_width_all(BwTokens.FOCUS_WIDTH)
	var out: int = BwTokens.FOCUS_OFFSET + BwTokens.FOCUS_WIDTH
	ring.set_expand_margin_all(out)
	ring.set_corner_radius_all(corner + out)
	ring.corner_detail = 8
	return ring


## Whether the keys are with a control a person moved to with Tab or the
## arrows, or is typing in: then they are its, and not the model's.
static func keys_with_a_control(viewport: Viewport) -> bool:
	var focused: Control = viewport.gui_get_focus_owner()
	if focused == null:
		return false
	return focused is LineEdit or focused is TextEdit or focused.has_focus(true)

## What a field said when it took the focus, for Escape.
var _before: Dictionary = {}     ## instance id -> String


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus)
	# The ring the keys are drawn by where a control does not draw its own
	# (FocusRing): over the frame, under the dialogs' layer.
	var layer := CanvasLayer.new()
	layer.name = "FocusRingLayer"
	layer.layer = BwTheme.OVERLAY_LAYER - 1
	add_child(layer)
	_ring_view = FocusRing.new()
	_ring_view.name = "FocusRing"
	layer.add_child(_ring_view)


func _process(_delta: float) -> void:
	if _ring_view != null:
		_ring_view.show_at(_ring_target())


## Where the ring is drawn this frame, in the window's units, with its corner;
## an empty rect for none. A control the keys were moved to (its focus shown,
## not by a click) that does not draw a ring of its own; the model's room
## while Tab or F6 gave it the keys; nothing over a dialog, which rings its
## own.
func _ring_target() -> Array:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		if not focused.has_focus(true) or _over(focused) != null or draws_own_ring(focused) \
				or not focused.is_visible_in_tree():
			return [Rect2(), 0]
		var at: Transform2D = focused.get_global_transform_with_canvas()
		return [Rect2(at.origin, focused.size * at.get_scale()), 4]
	if model_keyed and model_rect.is_valid() and _showing_over() == null:
		var room: Rect2 = model_rect.call()
		# Inside the model's room, whose edges meet the panels'.
		return [room.grow(-(BwTokens.FOCUS_OFFSET + BwTokens.FOCUS_WIDTH + 2)), 8]
	return [Rect2(), 0]


## Whether [param control] draws the keys' ring itself: a button, a field, a
## list or a tree with a focus box that shows, or a control given its own
## (FocusGuard.ring). Any other (a tile drawn by hand, a bare TextureButton, a
## row whose theme draws its focus as nothing) is ringed by FocusRing.
static func draws_own_ring(control: Control) -> bool:
	if control.has_theme_stylebox_override(&"focus"):
		return true
	if control is Button or control is LineEdit or control is TextEdit or control is ItemList \
			or control is Tree:
		var box: StyleBox = control.get_theme_stylebox(&"focus")
		return box != null and not box is StyleBoxEmpty
	return false


## Set while Tab or F6 gave the keys to the model (its ring drawn); a press of
## the pointer, or the keys going to a control, ends it.
var model_keyed: bool = false
## The model's room, the window's rect the ring goes round (Main._model_rect).
var model_rect: Callable = Callable()
## The frame's regions in the order F6 walks them (Main gives them): each an
## Array of the zones it is made of; the model's is the one whose first is
## marked [constant MODEL_STOP].
var regions: Callable = Callable()
var _ring_view: FocusRing


## The ring itself: one control over the frame drawing the design system's
## focus ring (BwThemeBuilder._ring, [method FocusGuard.ring]) round a rect.
class FocusRing extends Control:
	var _rect: Rect2 = Rect2()
	var _corner: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func show_at(target: Array) -> void:
		var rect: Rect2 = target[0]
		if rect == _rect and int(target[1]) == _corner:
			return
		_rect = rect
		_corner = int(target[1])
		queue_redraw()

	## Where it is drawn, for a check: an empty rect for nowhere.
	func drawn_at() -> Rect2:
		return _rect

	func _draw() -> void:
		if _rect.size.x <= 0.0 or _rect.size.y <= 0.0:
			return
		draw_style_box(FocusGuard.ring(_corner), _rect)


## A keyboard control a click gave the keys to, to give them back to the
## model once the click is over. Let go while the button was still down,
## the click was no click: a button cancels a press when it loses the keys
## (BaseButton, NOTIFICATION_FOCUS_EXIT), and the bin's tabs did nothing
## (bin_techniques_probe).
var _clicked: Control


func _on_focus(control: Control) -> void:
	model_keyed = false
	# Taken by a click (its focus hidden), a keyboard control lets go again
	# when the button comes up.
	if control.has_meta(BY_KEYBOARD) and not control.has_focus(true):
		_clicked = control
		# A menu's or a chooser's popup is a window of its own and takes the
		# button's release, so this frame never saw the click end: after the
		# Tools menu or the snap chooser the keys stayed with the button,
		# and the arrows stopped moving the selection (handbuild_probe in
		# m168's suite). It lets go when its popup does.
		var popup: PopupMenu = null
		if control is MenuButton:
			popup = (control as MenuButton).get_popup()
		elif control is OptionButton:
			popup = (control as OptionButton).get_popup()
		if popup != null and not popup.popup_hide.is_connected(_let_go.bind(control)):
			popup.popup_hide.connect(_let_go.bind(control), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var field: LineEdit = control as LineEdit
	if field == null:
		return
	_before[field.get_instance_id()] = field.text
	# Enter keeps what was typed, at once.
	if not field.text_submitted.is_connected(_kept.bind(field)):
		field.text_submitted.connect(_kept.bind(field))
	# Enter ends a one-line field's typing, after the field has done what
	# Enter does there (renamed, searched, moved a part).
	if not field.text_submitted.is_connected(_submitted.bind(field)):
		field.text_submitted.connect(_submitted.bind(field), CONNECT_DEFERRED)


## What Enter kept is what an Escape after it puts back.
##
## The engine hands over every key that came since the last frame at the
## start of the next, in order, and the field lets go after Enter only at the
## end of that frame. A busy tab's frame is longer than half a second, so a
## name typed, Enter, and Escape a moment later to give the keys back came in
## one frame: the Escape found the field still typing and put back the name
## the typing began with. The name was typed and entered, and then lost (a
## release check's rename, tools/web/tabs_flow.mjs, at a load of 40 to 60).
func _kept(text: String, field: LineEdit) -> void:
	_before[field.get_instance_id()] = text


func _submitted(_text: String, field: LineEdit) -> void:
	if is_instance_valid(field) and field.has_focus() \
			and not bool(field.get_meta(KEEP_ON_ENTER, false)):
		field.release_focus()


func _let_go(control: Control) -> void:
	if is_instance_valid(control) and control.has_focus() and not control.has_focus(true):
		control.release_focus()


func _input(event: InputEvent) -> void:
	# The click that gave a keyboard control the keys is over once its button
	# comes up, and that release is the control's first.
	var up: InputEventMouseButton = event as InputEventMouseButton
	if up != null and not up.pressed and is_instance_valid(_clicked):
		_let_go.call_deferred(_clicked)
		_clicked = null
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		model_keyed = false
	var focused: Control = get_viewport().gui_get_focus_owner()
	if _region_key(focused, event):
		return
	if focused == null:
		_tab_in(event)
		return
	if _walk(focused, event):
		return
	# F6 over a dialog, or where the frame gives no regions (a phone, Simple):
	# from a control the keys go back to the model, and the next F6 comes back
	# to where they were.
	var key_pressed: InputEventKey = event as InputEventKey
	if key_pressed != null and key_pressed.pressed and not key_pressed.echo \
			and key_pressed.keycode == KEY_F6 \
			and (focused.has_meta(BY_KEYBOARD) or focused is LineEdit or focused is TextEdit):
		_back_to = focused
		focused.release_focus()
		get_viewport().set_input_as_handled()
		return
	if focused.has_meta(BY_KEYBOARD):
		# A press of the pointer anywhere gives the keys back to the model.
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			focused.release_focus()
		return
	if not (focused is LineEdit or focused is TextEdit):
		return
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed:
		# Anywhere else: the 3D view, a panel, another button. The press
		# goes on to whatever it landed on.
		if not focused.get_global_rect().has_point(press.position):
			focused.release_focus()
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			var field: LineEdit = focused as LineEdit
			if clears_on_escape(field):
				# Said as typing is (clear() sends text_changed).
				field.clear()
				get_viewport().set_input_as_handled()
				return
			focused.release_focus()
			if field != null and bool(field.get_meta("revert_on_escape", false)):
				var was: Variant = _before.get(field.get_instance_id())
				if was != null and field.text != str(was):
					field.text = str(was)
					field.text_changed.emit(field.text)
				# The name put back is all this Escape was for.
				get_viewport().set_input_as_handled()
			# Anywhere else it goes on, to close the dialog the field is in
			# (the minifigure builder's search) as it always did.
		KEY_TAB:
			# A field of more than one line may want Tab; a one-line field
			# never does here. The keys go back to the model, which is the
			# stop after the field: the next Tab goes on from it.
			if focused is LineEdit and _over(focused) == null:
				_left = focused
				focused.release_focus()
				# The model has the keys, and its ring says so.
				model_keyed = regions.is_valid()
				get_viewport().set_input_as_handled()


## Into the interface with nothing focused, as it is from launch and after a
## click on the model: at its first control (with Shift, its last), or on
## from the control the keys last left. The window's own Tab starts from a
## control at its top, and the app's top is the 3D scene, so it did nothing.
##
## Tab and F6 do it always, as in every desktop app. Tab was the app's own
## key while the model had the keys, both panels folded and brought back
## (Main._tab_columns), unless a screen reader ran: fourteen Tabs showed
## nothing and the next hid every panel (uxaudit6 #4). Folding is Ctrl+[,
## Ctrl+] and Focus the model's Ctrl+\. Where the frame's order reaches the
## model's room ([constant MODEL_STOP]) the keys stay with the model, ringed.
func _tab_in(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_left = null
		_back_to = null
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo \
			or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	if not (key.keycode == KEY_F6 or key.keycode == KEY_TAB):
		return
	var back: Control = _back_to if is_instance_valid(_back_to) else null
	_back_to = null
	var showing: Control = _showing_over()
	if back != null and back.is_visible_in_tree() and back.focus_mode != Control.FOCUS_NONE \
			and _over(back) == showing:
		back.grab_focus()
		_left = null
		get_viewport().set_input_as_handled()
		return
	var from: Control = showing if showing != null else interface_top
	if is_instance_valid(_left) and _left.is_visible_in_tree() and _over(_left) == showing:
		from = _left
	_left = null
	if from == null or not from.is_visible_in_tree():
		return
	var next: Control = _next_from(from, key.shift_pressed)
	if next != null:
		_go(next, null)
		get_viewport().set_input_as_handled()


## The keys to [param stop]: a control's focus, or the model's room's (the
## keys back to the model from [param from], the next Tab going on from the
## room, its ring drawn).
func _go(stop: Control, from: Control) -> void:
	if not stop.has_meta(MODEL_STOP):
		stop.grab_focus()
		return
	if from != null and from.has_focus():
		from.release_focus()
	_left = stop
	model_keyed = true


## F6 and Shift+F6 from region to region of the frame (Main's [member
## regions]): the app bar, the tool bar, the left panel, the right column,
## the timeline and the model, each region's first control, the model's keys
## its own. In a browser, which keeps F6 for its address bar, Ctrl+F6; a
## desktop takes both. Over a dialog, or where there are no regions, F6 is
## as it was ([method _tab_in]): whether it was done.
func _region_key(focused: Control, event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F6 \
			or key.alt_pressed or key.meta_pressed:
		return false
	if OS.has_feature("web") and not key.ctrl_pressed:
		return false
	if not regions.is_valid() or _showing_over() != null \
			or (focused != null and _over(focused) != null):
		return false
	var all: Array = regions.call()
	var at: int = -1
	var model: int = -1
	for index: int in all.size():
		var region: Array = all[index]
		if _is_model(region):
			model = index
		if focused != null and _holds(region, focused):
			at = index
	if focused == null:
		at = model
	var step: int = -1 if key.shift_pressed else 1
	for n: int in range(1, all.size() + 1):
		var region: Array = all[posmod(at + step * n, all.size())]
		if _is_model(region):
			_go(region[0], focused)
			get_viewport().set_input_as_handled()
			return true
		var stops: Array[Control] = stops_of(region)
		if not stops.is_empty():
			stops[0].grab_focus()
			_left = null
			get_viewport().set_input_as_handled()
			return true
	return false


## Whether one of [param region]'s zones is [param control] or holds it.
static func _holds(region: Array, control: Control) -> bool:
	for zone: Variant in region:
		if zone is Control and is_instance_valid(zone) \
				and ((zone as Control) == control or (zone as Control).is_ancestor_of(control)):
			return true
	return false


static func _is_model(region: Array) -> bool:
	return not region.is_empty() and region[0] is Control and is_instance_valid(region[0]) \
		and (region[0] as Control).has_meta(MODEL_STOP)


## The frame's zones in the order Tab walks them, as they are drawn: the app
## bar, the tool bar, the left panel and the tools' column, the model's own
## controls, the right column, the timeline (Main gives them, as an answer
## asked at each press, so a zone made later is in it). The engine's own
## order is the tree's, where the timeline under the model comes before the
## right column beside it.
var zones: Callable = Callable()
## The zones whose arrows walk along them, end to end and round: the app bar
## and the tool bar (a toolbar's arrows, as every desktop app's).
var bars: Callable = Callable()


## Tab and Shift+Tab on a control of the frame on to the next of [member
## zones]' controls, or the one before, round from the last to the first;
## Left and Right along a bar ([member bars]). Not in a field (Tab gives the
## keys back to the model there, the owner's ask) nor over the frame (a
## dialog keeps its own Tab): whether it was done.
func _walk(focused: Control, event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if focused is LineEdit or focused is TextEdit or _over(focused) != null:
		return false
	var step: int = 0
	var roots: Array = []
	if key.keycode == KEY_TAB:
		step = -1 if key.shift_pressed else 1
		roots = zones.call() if zones.is_valid() else []
	elif key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
		step = -1 if key.keycode == KEY_LEFT else 1
		for bar: Variant in (bars.call() if bars.is_valid() else []):
			if bar is Control and is_instance_valid(bar) and (bar as Control).is_ancestor_of(focused):
				roots = [bar]
		# A row or a grid marked to be walked so ([method along]).
		var up: Node = focused.get_parent()
		while roots.is_empty() and up != null:
			if up is Control and up.has_meta(ALONG):
				roots = [up]
			up = up.get_parent()
	if step == 0 or roots.is_empty():
		return false
	var stops: Array[Control] = stops_of(roots)
	var at: int = stops.find(focused)
	if at < 0:
		return false
	var next: Control = stops[posmod(at + step, stops.size())]
	# Left and Right along a bar never reach the model's room.
	if next.has_meta(MODEL_STOP) and key.keycode != KEY_TAB:
		return false
	_go(next, focused)
	get_viewport().set_input_as_handled()
	return true


## The control after [param from] (before it, [param back]) in the frame's
## order where it is one of the frame's, or the interface's top (the first
## or the last of them); in the engine's order anywhere else (a dialog).
func _next_from(from: Control, back: bool) -> Control:
	if _over(from) == null and zones.is_valid():
		var stops: Array[Control] = stops_of(zones.call())
		if not stops.is_empty():
			var at: int = stops.find(from)
			if at >= 0:
				return stops[posmod(at + (-1 if back else 1), stops.size())]
			if from == interface_top:
				return stops[-1] if back else stops[0]
	return from.find_prev_valid_focus() if back else from.find_next_valid_focus()


## The controls Tab reaches under [param roots], in their order and each
## root's tree order, once each: shown, taking the keys (by Tab, or by a screen
## reader where it is running), not greyed.
func stops_of(roots: Array) -> Array[Control]:
	var out: Array[Control] = []
	var seen: Dictionary = {}
	var reader: bool = get_tree().is_accessibility_enabled()
	for at: Variant in roots:
		if at is Control and is_instance_valid(at) and (at as Control).is_visible_in_tree():
			_gather(at, out, seen, reader)
	return out


func _gather(node: Node, out: Array[Control], seen: Dictionary, reader: bool) -> void:
	if node is Window or (node is CanvasItem and not (node as CanvasItem).visible):
		return
	var control: Control = node as Control
	# The model's room: one stop, the keys the model's there ([method _go]).
	if control != null and control.has_meta(MODEL_STOP):
		if not seen.has(control):
			seen[control] = true
			out.append(control)
		return
	if control != null and not seen.has(control) and (control.focus_mode == Control.FOCUS_ALL
			or reader and control.focus_mode == Control.FOCUS_ACCESSIBILITY) \
			and not (control is BaseButton and (control as BaseButton).disabled):
		seen[control] = true
		out.append(control)
	for child: Node in node.get_children():
		_gather(child, out, seen, reader)


## What lies over the frame and shows, the one drawn on top: on the highest
## canvas layer, and of those the last in the tree, as the window draws them.
## Or null. The last in the tree alone was a dialog's (each a layer of its
## own, added to the window's root after the app) whatever was drawn over it:
## the sign-in screen, on its layer over every dialog (BwTheme.GATE_LAYER),
## had Tab and F6 sent into the dialog beneath it (uxaudit7, reds8).
func _showing_over() -> Control:
	return top_over(get_tree())


## [method _showing_over] for anything asking whether it is the panel on top
## (BwDialog: its focus and its Escape are the top panel's alone).
static func top_over(tree: SceneTree) -> Control:
	var showing: Control = null
	var top: int = 0
	for node: Node in tree.get_nodes_in_group(OVER):
		var over: Control = node as Control
		if over == null or not over.is_visible_in_tree():
			continue
		var layer: CanvasLayer = over.get_canvas_layer_node()
		var at: int = layer.layer if layer != null else 0
		if showing == null or at >= top:
			showing = over
			top = at
	return showing


## The holder over the frame [param control] is in, or null.
static func _over(control: Control) -> Control:
	var up: Node = control
	while up != null:
		if up is Control and up.is_in_group(OVER):
			return up
		up = up.get_parent()
	return null


## Where Tab goes in from: the interface's outermost control (Shell).
var interface_top: Control
## The field Tab gave the keys back from, for the next Tab to go on from.
var _left: Control
## The control F6 took the keys from, for the next F6 to give them back to.
var _back_to: Control
