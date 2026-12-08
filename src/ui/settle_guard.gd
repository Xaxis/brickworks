## The frame-wide settle guard: a layout that never settles is found by a
## probe, not by a person (layoutloop, 12-08).
##
## Three layout loops reached release candidates or the live site in one day,
## each a frame that never ended:
## - lookrules2's BwTheme.centre_words moved a face's top room and then its
##   bottom one with its signals live, and the theme's follower settled it
##   inside the change, again and again, until the stack ran out (the 2x and
##   3x start hang, startfix);
## - ModelBar._fit_mark gave the tabs the search's room and took it back each
##   pass, two more fits queued a turn, until "Message queue out of memory"
##   (apphunt2);
## - Main._place_tool_column put the tools' column under the model and back
##   beside it on each resize of the room it made, in one run of deferred
##   calls, and the live tab on a sideways tablet crashed (signoutfix).
## Each was found late, by a release's browser flow or by hand.
##
## In a debug run (every probe, a run from source, a debug export) this
## counts, frame by frame, what a layout does to each control: its resized,
## minimum_size_changed, sort_children (each a deferred call of the engine's)
## and theme_changed, and each time it enters the tree (entered three times in
## a frame, it was re-parented twice). A frame that settles hears a few of
## each (measured: bench/results/layoutloop-2026-12-08); a frame that never
## ends hears them without end. At a ceiling it prints one line, MARK first,
## naming the control, what it heard, and the function: the script's own call
## on the stack, or, for a deferred call the engine made, the script methods
## that hear that control's signals. tools/probe.sh fails any run that printed
## it, and tools/probe_watch.py ends the run at once: the frame it names may
## never end. Off in a release build, where it costs nothing.
class_name SettleGuard
extends Node

## What each line begins with, as tools/probe.sh and tools/probe_watch.py read it.
const MARK := "LAYOUT LOOP:"
## What a control hears that a layout pass makes, counted.
const SIGNALS: Array[StringName] = [&"resized", &"minimum_size_changed", &"sort_children", &"theme_changed"]
## The most of any one of them one control may hear in one frame. A settling
## frame's most across layout_settle_probe's sweep was 6 resized, 3 minimum
## sizes and 5 sorts; the two deferred loops heard them without end.
const HEARD_A_FRAME := 100
## theme_changed is said inside the change that makes it, so a loop through it
## is a call that re-enters itself (centre_words' through the follower, about
## 300 deep before the stack ran out), seen on the stack each HEARD_A_FRAME.
## Without one it is a burst, bounded by the theme: the follower smoothing
## every box at a new density pings each control holding one, once a
## property (2,074 times on one control in the start's frame, measured; a
## settling frame's most of the others was 6). Only this many is a loop.
const THEME_BURST := 100 * HEARD_A_FRAME
## The same script call this many times on the stack has re-entered itself.
const REENTERED := 3
## The times one control may enter the tree in one frame: placed, and moved
## once. The third is a re-parent that undoes one before it.
const ENTERED_A_FRAME := 3
## How many of the stack's calls, and of the signals' listeners, a line names.
const NAMED := 4

## Whether a run is guarded: a debug build's, never a release's. A check that
## times frames to the millisecond may turn it off before Main starts.
static var wanted: bool = OS.is_debug_build()
## Counting only, no line: a run measuring what settling frames hear
## (layout_settle_probe --measure), the ceilings' measure.
static var measuring: bool = false

## Every line said this run, for a probe to read.
var said: PackedStringArray = PackedStringArray()
## The frames counted.
var frames: int = 0
## The most one control heard of each signal (and entered) in one frame this
## run, with its path: what the ceilings are measured from.
var most: Dictionary = {}
## The frame just ended: its counts in all, and its busiest control.
var last_total: int = 0
var last_busiest: String = ""

## Per signal (SIGNALS' order, then entries): instance id -> times this frame.
var _counts: Array[Dictionary] = [{}, {}, {}, {}, {}]
var _frame_top: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var _frame_top_id: Array[int] = [0, 0, 0, 0, 0]
var _hooked: Dictionary = {}
var _said_keys: Dictionary = {}


## The guard on [param tree], made the first time (on the root, so it outlives
## the app's scene), or null where it is not wanted.
static func watch(tree: SceneTree) -> SettleGuard:
	if not wanted or tree == null:
		return null
	var guard := tree.root.get_node_or_null(^"SettleGuard") as SettleGuard
	if guard == null:
		guard = SettleGuard.new()
		guard.name = "SettleGuard"
		tree.root.add_child.call_deferred(guard)
	return guard


## The guard running on [param tree], or null.
static func on(tree: SceneTree) -> SettleGuard:
	return tree.root.get_node_or_null(^"SettleGuard") as SettleGuard if tree != null else null


func _ready() -> void:
	var tree: SceneTree = get_tree()
	tree.node_added.connect(_added)
	tree.process_frame.connect(_next_frame)
	var walk: Array[Node] = [tree.root]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		if node is Control:
			_hook(node as Control)
		for n: int in node.get_child_count(true):
			walk.append(node.get_child(n, true))


func _added(node: Node) -> void:
	if not node is Control:
		return
	var id: int = node.get_instance_id()
	if not _hooked.has(id):
		_hook(node as Control)
	_count(id, SIGNALS.size())


func _hook(control: Control) -> void:
	var id: int = control.get_instance_id()
	_hooked[id] = true
	control.resized.connect(_count.bind(id, 0))
	control.minimum_size_changed.connect(_count.bind(id, 1))
	if control is Container:
		(control as Container).sort_children.connect(_count.bind(id, 2))
	control.theme_changed.connect(_count.bind(id, 3))


func _count(id: int, which: int) -> void:
	var counts: Dictionary = _counts[which]
	var n: int = int(counts.get(id, 0)) + 1
	counts[id] = n
	if n > _frame_top[which]:
		_frame_top[which] = n
		_frame_top_id[which] = id
	if measuring:
		return
	if which == SIGNALS.size():
		if n == ENTERED_A_FRAME:
			_trip(id, which, n, _calls())
	elif which == 3:
		if n % HEARD_A_FRAME == 0:
			var calls: PackedStringArray = _calls(true)
			if _reentered(calls) or n >= THEME_BURST:
				_trip(id, which, n, calls)
	elif n == HEARD_A_FRAME:
		_trip(id, which, n, _calls())


## What one kind of count is called in a line.
static func _what(which: int) -> String:
	return "entered the tree" if which == SIGNALS.size() else "heard %s" % SIGNALS[which]


func _next_frame() -> void:
	frames += 1
	var total: int = 0
	var top: int = 0
	var top_which: int = -1
	for which: int in _counts.size():
		var counts: Dictionary = _counts[which]
		if counts.is_empty():
			continue
		for n: int in counts.values():
			total += n
		var best: int = _frame_top[which]
		if best > top:
			top = best
			top_which = which
		var key: String = _what(which)
		if best > int((most.get(key, [0, ""]) as Array)[0]):
			most[key] = [best, _path_of(_frame_top_id[which])]
		counts.clear()
		_frame_top[which] = 0
	last_total = total
	last_busiest = "" if top_which < 0 else "%s %s %d times" % [_path_of(_frame_top_id[top_which]),
		_what(top_which), top]


## The line for a control past a ceiling, said once a control and kind a run.
## [param calls] is the stack where it was heard ([method _calls]).
func _trip(id: int, which: int, n: int, calls: PackedStringArray) -> void:
	var path: String = _path_of(id)
	var key: String = "%s|%d" % [path, which]
	if _said_keys.has(key):
		return
	_said_keys[key] = true
	var again: String = _reentered(calls)
	var heard: PackedStringArray = _listeners()
	var function: String = again if not again.is_empty() else (calls[0] if not calls.is_empty()
		else (heard[0] if not heard.is_empty() else ""))
	var line: String = "%s %s %s %d times in one frame (frame %d): %s %s" % [MARK, path, _what(which), n, frames,
		"re-entering" if not again.is_empty() else "in",
		function if not function.is_empty() else "no script call (the engine's own deferred calls alone)"]
	if calls.size() > 1:
		line += "; the stack " + " < ".join(calls.slice(0, NAMED))
	if not heard.is_empty() and (calls.is_empty() or heard[0] != calls[0]):
		line += "; heard by " + ", ".join(heard.slice(0, NAMED))
	said.append(line)
	print(line)


## The script's calls on the stack now, innermost first, the guard's own left
## out: the first few, or with [param whole] every one (to see a re-entry).
func _calls(whole: bool = false) -> PackedStringArray:
	var out := PackedStringArray()
	var mine: String = (get_script() as Script).resource_path
	for frame: Dictionary in get_stack():
		var source: String = str(frame.get("source", ""))
		if source == mine:
			continue
		out.append("%s.%s" % [source.get_file().get_basename(), frame.get("function", "?")])
		if not whole and out.size() >= 3 * NAMED:
			break
	return out


## The script call that is on [param calls] REENTERED times or more, the
## innermost such, or "".
static func _reentered(calls: PackedStringArray) -> String:
	var seen: Dictionary = {}
	for call: String in calls:
		seen[call] = int(seen.get(call, 0)) + 1
	for call: String in calls:
		if int(seen[call]) >= REENTERED:
			return call
	return ""


## The script methods that hear the busiest controls of this frame: a loop the
## engine's deferred calls run (a sort, a size update) has no script on the
## stack, but its other half is one of these. Deferred listeners first.
func _listeners() -> PackedStringArray:
	var deferred := PackedStringArray()
	var direct := PackedStringArray()
	for which: int in SIGNALS.size():
		for id: int in _counts[which]:
			if int(_counts[which][id]) * 2 < HEARD_A_FRAME:
				continue
			var node: Object = instance_from_id(id)
			if node == null or not is_instance_valid(node):
				continue
			for link: Dictionary in node.get_signal_connection_list(SIGNALS[which]):
				var call: Callable = link["callable"]
				var target: Object = call.get_object()
				if target == self or target == null:
					continue
				var script: Script = target.get_script() as Script
				# An inner class's script has no path of its own: its node's name
				# (BwTheme's follower is BwSmoother).
				var owner_name: String = script.resource_path.get_file().get_basename() \
					if script != null and not script.resource_path.is_empty() \
					else (str((target as Node).name) if target is Node else target.get_class())
				var named: String = "%s.%s (%s)" % [owner_name, call.get_method(), SIGNALS[which]]
				var into: PackedStringArray = deferred if int(link["flags"]) & CONNECT_DEFERRED else direct
				if not into.has(named):
					into.append(named)
	return deferred + direct


func _path_of(id: int) -> String:
	var node: Object = instance_from_id(id)
	if node == null or not is_instance_valid(node) or not node is Node:
		return "a freed control"
	var it: Node = node as Node
	if not it.is_inside_tree():
		return "%s (out of the tree)" % it.name
	var path: String = str(it.get_path())
	# The app's scene's path, without the root's.
	return path.trim_prefix("/root/")
