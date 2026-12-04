## Where a control a probe is about to tap can be seen, and bringing it there
## as a person brings it: a finger's drags on the list round it on a phone's
## layout, the mouse's wheel over it on a desktop's.
##
## A probe that taps a control where its rect is, without looking whether a
## person could see it there, taps past the screen's foot when a list has
## moved it there: at 375 x 667 Share's form under More options is taller
## than the screen, and sharesimple_probe tapped Show who made it and
## Publish under its foot; nothing was sent, and the check read it as the
## app's (share375, 2026-12-03).
##
##   const Sight := preload("res://src/dev/probe_sight.gd")
##   if await Sight.bring(control, finger, _as_event) < 0: FAIL, and no tap
extends RefCounted

## A list moved by one drag at most this share of its shown height, so the
## finger begins and ends in it.
const REACH := 0.6
## Room kept round a control brought into sight, units.
const MARGIN := 8.0
## Drags (or turns of the wheel) before giving up.
const MOST := 12


## Where [param control] can be seen: the screen, cut by every list and
## clip round it.
static func shown_in(control: Control) -> Rect2:
	var clip: Rect2 = control.get_viewport().get_visible_rect()
	var up: Node = control.get_parent()
	while up != null and up is Control:
		if up is ScrollContainer or (up as Control).clip_contents:
			clip = clip.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return clip


## Shown, and whole where its room holds it (its middle where it is taller
## than its room): what a person sees to tap.
static func in_sight(control: Control) -> bool:
	if not control.is_visible_in_tree():
		return false
	var clip: Rect2 = shown_in(control).grow(1.0)
	var rect: Rect2 = control.get_global_rect()
	if rect.size.y <= clip.size.y and rect.size.x <= clip.size.x:
		return clip.encloses(rect)
	return clip.has_point(rect.get_center())


## The innermost list round [param control] that scrolls up and down and
## cuts it off, where it is shown; null if none does.
static func list_cutting(control: Control) -> ScrollContainer:
	var screen: Rect2 = control.get_viewport().get_visible_rect()
	var rect: Rect2 = control.get_global_rect()
	var up: Node = control.get_parent()
	while up != null and up is Control:
		var list := up as ScrollContainer
		if list != null and list.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED \
				and not list.get_global_rect().intersection(screen).grow(1.0).encloses(rect):
			return list
		up = up.get_parent()
	return null


## How far [param list] goes down (units; up when less than 0) to show
## [param control] with a margin round it, as far as the list can go.
static func wanted(control: Control, list: ScrollContainer) -> float:
	var room: Rect2 = shown_in(control)
	var rect: Rect2 = control.get_global_rect()
	var by: float = 0.0
	if rect.size.y + 2.0 * MARGIN > room.size.y:
		by = rect.get_center().y - room.get_center().y
	elif rect.end.y > room.end.y:
		by = rect.end.y - room.end.y + MARGIN
	elif rect.position.y < room.position.y:
		by = rect.position.y - room.position.y - MARGIN
	var bar: VScrollBar = list.get_v_scroll_bar()
	var most: float = maxf(0.0, bar.max_value - bar.page)
	return clampf(list.scroll_vertical + by, 0.0, most) - list.scroll_vertical


## The deepest control drawn last at [param point] in [param control],
## through what clips it, skipping what lets the mouse through: what a tap
## there lands on. Not the window's hover (memory probe-hover-is-stale).
static func hit(control: Control, point: Vector2) -> Control:
	if not control.visible:
		return null
	var inside: bool = control.get_global_rect().has_point(point)
	if control.clip_contents and not inside:
		return null
	for n: int in range(control.get_child_count(true) - 1, -1, -1):
		var child := control.get_child(n, true) as Control
		if child == null or child.top_level:
			continue
		var found: Control = hit(child, point)
		if found != null:
			return found
	if inside and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return control
	return null


## What presses or takes a finger's press for itself.
static func _acts(control: Control) -> bool:
	return control is BaseButton or control is LineEdit or control is TextEdit or control is Range \
		or control is ItemList or control is Tree or control is RichTextLabel or control is TabBar


## A point in [param list]'s shown room, as near [param y] as there is one,
## where a finger or the wheel comes down on nothing that presses: a gap
## between rows, a line of words, the list itself.
static func quiet_spot(list: ScrollContainer, y: float) -> Vector2:
	var room: Rect2 = list.get_global_rect().intersection(list.get_viewport().get_visible_rect()).grow(-2.0)
	for step: int in int(room.size.y / 3.0) + 1:
		for way: int in [1, -1]:
			var at_y: float = y + way * step * 3.0
			if at_y < room.position.y or at_y > room.end.y:
				continue
			for across: float in [0.5, 0.2, 0.8, 0.04, 0.96]:
				var point := Vector2(room.position.x + room.size.x * across, at_y)
				var found: Control = hit(list, point)
				if found != null and not _acts(found):
					return point
	return room.get_center()


## Where a tap at [param point], meant for [param control], lands, in words.
static func landed(control: Control, point: Vector2) -> String:
	var screen: Rect2 = control.get_viewport().get_visible_rect()
	if not screen.has_point(point):
		return "past the screen's %s by %d units: on nothing the screen shows" % [
			"foot" if point.y > screen.end.y else "head" if point.y < screen.position.y else "side",
			roundi(maxf(maxf(point.y - screen.end.y, screen.position.y - point.y),
				maxf(point.x - screen.end.x, screen.position.x - point.x)))]
	var top: Control = control
	while top.get_parent() is Control:
		top = top.get_parent() as Control
	var found: Control = hit(top, point)
	if found == control or (found != null and control.is_ancestor_of(found)):
		return "on it"
	if found == null:
		return "on nothing of its panel"
	return "on %s (%s), which %s" % [found.name, found.get_class(),
		"cuts it off" if found.is_ancestor_of(control) else "lies over it"]


## [param control] brought into sight as a person brings it: by a finger's
## drags on the list round it ([param finger]), each from a quiet spot and
## held still before it lifts so the list does not glide, or by the wheel.
## [param as_event] turns a point of the viewport into the window's, as the
## probe sends its events. Returns the drags or turns taken, 0 where it was
## in sight, -1 where it is still not.
static func bring(control: Control, finger: bool, as_event: Callable) -> int:
	var tree: SceneTree = control.get_tree()
	var moves: int = 0
	while moves < (MOST if finger else MOST * 4):
		if in_sight(control):
			return moves
		var list: ScrollContainer = list_cutting(control)
		if list == null:
			return -1
		var by: float = wanted(control, list)
		if absf(by) < 1.0:
			return -1
		var room: Rect2 = list.get_global_rect().intersection(control.get_viewport().get_visible_rect())
		var was: int = list.scroll_vertical
		moves += 1
		if finger:
			# Up the screen to go down the list: from low in the room, and
			# no further than the room's head.
			var from: Vector2 = quiet_spot(list, room.end.y - room.size.y * 0.15 if by > 0.0
				else room.position.y + room.size.y * 0.15)
			var way: float = clampf(by, -room.size.y * REACH, room.size.y * REACH)
			way = clampf(way, -(room.end.y - 2.0 - from.y), from.y - room.position.y - 2.0)
			await _drag(tree, from, from - Vector2(0.0, way), as_event)
		else:
			await _wheel(tree, quiet_spot(list, room.get_center().y), by > 0.0, as_event)
		if list.scroll_vertical == was and not in_sight(control):
			return -1
	return moves if in_sight(control) else -1


static func _drag(tree: SceneTree, from: Vector2, to: Vector2, as_event: Callable) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = as_event.call(from)
	Input.parse_input_event(touch)
	for _n: int in 2:
		await tree.process_frame
	var at: Vector2 = from
	for step: int in 12:
		var next: Vector2 = from.lerp(to, float(step + 1) / 12.0)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = as_event.call(next)
		drag.relative = drag.position - (as_event.call(at) as Vector2)
		drag.screen_relative = drag.relative
		Input.parse_input_event(drag)
		at = next
		await tree.process_frame
	# Still before it lifts, as a person stops a list where they want it.
	await tree.create_timer(0.25).timeout
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = false
	touch.position = as_event.call(to)
	Input.parse_input_event(touch)
	for _n: int in 12:
		await tree.process_frame


static func _wheel(tree: SceneTree, at: Vector2, down: bool, as_event: Callable) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = as_event.call(at)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await tree.process_frame
	for pressed: bool in [true, false]:
		var turn := InputEventMouseButton.new()
		turn.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		turn.pressed = pressed
		turn.factor = 1.0
		turn.position = motion.position
		turn.global_position = motion.position
		Input.parse_input_event(turn)
	for _n: int in 3:
		await tree.process_frame
