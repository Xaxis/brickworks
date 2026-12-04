## Timed sections for sheetspeed_probe: where an open's main-thread time goes.
## Temporary: the app's calls to it are a measuring tree's only.
extends RefCounted

static var on: bool = false
## This frame's sections so far: [name, began usec, ended usec].
static var spans: Array = []
## Each frame's spans, as mark() closed them.
static var frames: Array = []


## Notes printed this open, a few at most.
static var notes: int = 0


static func start(yes: bool) -> void:
	on = yes
	notes = 0
	spans = []
	frames = []


static func add(name: String, since_usec: int) -> void:
	if not on:
		return
	spans.append([name, since_usec, Time.get_ticks_usec()])


## A frame drawn: what it spent, kept apart from the next.
static func mark() -> void:
	if not on:
		return
	frames.append(spans)
	spans = []


static func take() -> Dictionary:
	var out: Dictionary = {"frames": frames, "rest": spans}
	spans = []
	frames = []
	on = false
	return out


## [param list]'s spans by name, [own usec, whole usec, calls]: own is less
## the sections timed inside it.
static func spent(list: Array) -> Dictionary:
	var sorted: Array = list.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] < b[1] or a[1] == b[1] and a[2] > b[2])
	var out: Dictionary = {}
	var own: Array = []
	for span: Array in sorted:
		own.append(int(span[2]) - int(span[1]))
	var open: Array[int] = []
	for i: int in sorted.size():
		while not open.is_empty() and int(sorted[open.back()][2]) <= int(sorted[i][1]):
			open.pop_back()
		if not open.is_empty():
			own[open.back()] -= int(sorted[i][2]) - int(sorted[i][1])
		open.append(i)
	for i: int in sorted.size():
		var name: String = sorted[i][0]
		var was: Array = out.get(name, [0, 0, 0])
		out[name] = [int(was[0]) + int(own[i]), int(was[1]) + int(sorted[i][2]) - int(sorted[i][1]),
			int(was[2]) + 1]
	return out
