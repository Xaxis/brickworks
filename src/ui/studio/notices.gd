## What the app has to tell the person that is not the answer to what they
## just did: a challenge running, the tour on offer, an autosave put back, an
## update, a model opened. Each was a banner or a toast laid over the model;
## in the frame of fixed zones (studio2, docs/STUDIO_LAYOUT.md) nothing is
## laid over the model, and they are lines of the bell's list in the app bar
## instead, the bell lit while one is new.
##
## Data only: the bell (ModelBar) shows the count of new ones, and the list it
## opens (NoticesList, menus2) shows items(), each line's one action running
## its Callable and then clearing it. A line is posted under a key: the same
## key posted again replaces it, so a source keeps one line.
class_name Notices
extends RefCounted

signal changed

static var _hub: Notices = null
## Each line by its key, as posted: {key, text, action, run, kind, at_ms, seen}.
static var _lines: Dictionary = {}


## The one hub, for [signal changed].
static func hub() -> Notices:
	if _hub == null:
		_hub = Notices.new()
	return _hub


## A line under [param key]: [param text] as said, and its one action,
## [param action]'s words running [param run] ("" for none). [param kind]:
## &"info", &"warn" or &"done". The same key again replaces the line, new
## again only when its words changed.
static func post(key: String, text: String, action: String = "", run: Callable = Callable(),
		kind: StringName = &"info") -> void:
	if key.is_empty() or text.strip_edges().is_empty():
		return
	var had: Dictionary = _lines.get(key, {})
	var seen: bool = bool(had.get("seen", false)) and str(had.get("text", "")) == text
	_lines[key] = {"key": key, "text": text, "action": action, "run": run, "kind": kind,
		"at_ms": Time.get_ticks_msec() if had.is_empty() or not seen else int(had.get("at_ms", 0)),
		"seen": seen}
	hub().changed.emit()


## The line under [param key] gone, if there is one.
static func clear(key: String) -> void:
	if _lines.erase(key):
		hub().changed.emit()


## Whether a line is posted under [param key].
static func has(key: String) -> bool:
	return _lines.has(key)


## Every line, the newest first.
static func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: Dictionary in _lines.values():
		out.append(line)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at_ms"]) > int(b["at_ms"]))
	return out


## How many lines have not been seen: the bell's yellow dot while any.
static func unread() -> int:
	var count: int = 0
	for line: Dictionary in _lines.values():
		if not bool(line["seen"]):
			count += 1
	return count


## Every line seen: the list calls it as it opens.
static func mark_seen() -> void:
	var any: bool = false
	for line: Dictionary in _lines.values():
		if not bool(line["seen"]):
			line["seen"] = true
			any = true
	if any:
		hub().changed.emit()


## The line's action run, then the line cleared: what the list's button does.
static func act(key: String) -> void:
	var line: Dictionary = _lines.get(key, {})
	if line.is_empty():
		return
	clear(key)
	var run: Callable = line.get("run", Callable())
	if run.is_valid():
		run.call()


## Every line gone: a check starting afresh, or the app's start.
static func forget_all() -> void:
	_lines.clear()
	hub().changed.emit()
