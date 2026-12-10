## What a frame's own work was spent on, by name, for the page's slow frames
## (Main._watch_own_frames): a browser check can say which function held a
## frame, where the frame's length alone says only that one did.
##
## Timed on the window's own thread only, on the web only; a worker's laps are
## its own and are not counted. Cheap enough to leave in: a clock read at each
## end of a lap.
##
##   var began: int = Time.get_ticks_usec()
##   ...
##   FrameLaps.add(&"weigh.contacts", began)
class_name FrameLaps
extends RefCounted

## Whether laps are kept: the web's page reads them, and nothing else does.
static var on: bool = OS.has_feature("web")
## name -> usec, this frame's laps so far.
static var _laps: Dictionary = {}


## The time from [param began_us] to now counted to [param name] in this frame.
static func add(name: StringName, began_us: int) -> void:
	if not on or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	_laps[name] = int(_laps.get(name, 0)) + Time.get_ticks_usec() - began_us


## This frame's laps, name -> ms to a tenth, and a new frame begun.
static func take() -> Dictionary:
	if _laps.is_empty():
		return {}
	var out: Dictionary = {}
	for name: StringName in _laps:
		out[String(name)] = snappedf(int(_laps[name]) / 1000.0, 0.1)
	_laps = {}
	return out
