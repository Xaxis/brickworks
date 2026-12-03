## suggestrace_probe: Suggest sections asked again, put away or acted on
## while it runs (sectmove3). sectmove2's sections run on 10179-1 printed 594
## script errors at the tally's `suggested[c]` after a run was let go
## mid-way, and its MCP job never finished: the run tallied into the shared
## list across its frame waits, and a second ask or a dismissal emptied it.
##
## Ten rounds on 10179-1. Each starts a suggestion and, in one of its three
## phases (the cut on a worker, the joins tallied over frames, the naming
## over frames), asks again, dismisses, or merges, splits and renames rows.
## A round passes when every run it started comes back with no script error
## on the way, a run let go publishes nothing, and the list left is one
## clean suggestion: every part of the clean run's once, numbered 1 to n.
## Prints "suggestrace: N of 10 rounds passed".
##
## The two overlap: the act is made only once the run's laps say it is
## inside the phase (begun, not ended), so the run is waiting on a frame
## there, and it resumes after the act. A run let go that came back with a
## list would have finished without seeing it. On pre261 (f365d367a) it
## resumes into the list another emptied: the tally's lambda reads past its
## end, 594 script errors a round, and the run goes on to publish a list
## that is not its own (5 of 10 rounds). The rounds' slices are a millisecond
## (FramePace.slice_us_for_probe): at the app's 12 ms the naming gave no
## frame back on this box and no round reached it.
##   godot --headless --path . --script src/dev/suggestrace_probe.gd
extends "res://src/dev/unit_steps_probe.gd"

const MODEL := "res://vendor/omr/files/10179-1.mpd"
## Each phase: its name, the lap it begins after, the lap it ends with.
const PHASES: Array = [["the cut", "the lattice copied", "collected"],
	["the tally", "suggestions set up", "joins tallied, over frames"],
	["the naming", "put in turn", "named, over frames"]]
const ACTS: Array = ["asked again", "dismissed", "rows acted on"]
const WAIT_MS := 600000
## Each slice of the rounds' work spread over frames (FramePace), usec.
const PROBE_SLICE_US := 1000

var _sections: Sections
var _runs: Dictionary = {}   ## a run's key -> what it returned, null while running
var _whole: int = 0          ## the parts the clean run's sections hold
var _errors := _Errors.new()


## Script errors, as they are logged: a run that reads past a list's end
## goes on, so its coming back says nothing of them.
class _Errors extends Logger:
	var lines: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, _code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		if not file.begins_with("res://"):
			return
		_lock.lock()
		lines.append("%s (%s:%d, %s)" % [rationale, file, line, function])
		_lock.unlock()

	func count() -> int:
		_lock.lock()
		var n: int = lines.size()
		_lock.unlock()
		return n

	func since(from: int) -> PackedStringArray:
		_lock.lock()
		var said: PackedStringArray = lines.slice(from)
		_lock.unlock()
		return said


func _run() -> void:
	OS.add_logger(_errors)
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_shell = _main.get("_shell")
	_sections = _shell.sections.sections
	await _open(FileAccess.get_file_as_string(MODEL), MODEL.get_file())
	print("suggestrace: %s open, %d parts" % [MODEL.get_file(), _world.bricks().size()])
	_go("clean")
	if not _check("clean: a suggestion with nothing in its way came back", await _ended(["clean"])):
		_end(0)
		return
	var clean: Array = _runs["clean"]
	for made: Sections.Suggestion in clean:
		_whole += made.ids.size()
	_check("clean: %d sections of %d parts, every part once, numbered 1 to n%s" % [clean.size(),
		_whole, _unclean(clean, true)], not clean.is_empty() and _unclean(clean, true).is_empty())
	# Slices of a millisecond: the naming, 10 ms on this box, fits one slice
	# of 12 and gives no frame back, so nothing could come between (rounds
	# 3, 6 and 9 never reached it). On a phone it gives frames back.
	FramePace.slice_us_for_probe = PROBE_SLICE_US
	var passed: int = 0
	for turn: int in 10:
		var phase: Array = PHASES[turn % PHASES.size()]
		var act: String = ACTS[floori(float(turn) / PHASES.size()) % ACTS.size()]
		if await _round(turn, phase, act):
			passed += 1
	FramePace.slice_us_for_probe = 0
	print("suggestrace: %d of 10 rounds passed" % passed)
	_check("suggestrace: 10 of 10 rounds passed", passed == 10)
	_end(passed)


func _end(passed: int) -> void:
	if _failures == 0:
		print("suggestrace probe: all checks passed")
	else:
		print("suggestrace probe: %d checks failed (%d of 10 rounds)" % [_failures, passed])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## Round [param turn]: a suggestion [param act] in [param phase].
func _round(turn: int, phase: Array, act: String) -> bool:
	var label: String = "round %d, %s in %s" % [turn + 1, act, phase[0]]
	print("\n" + label)
	var first: String = "r%d.first" % turn
	var second: String = "r%d.second" % turn
	var errors_from: int = _errors.count()
	_go(first)
	var reached: String = await _in_phase(first, phase)
	if not _check("%s: the run reached %s (%s)" % [label, phase[0], reached], reached == "there"):
		await _ended([first])
		return false
	var keys: Array = [first]
	match act:
		"asked again":
			_go(second)
			keys.append(second)
		"dismissed":
			_sections.dismiss()
		"rows acted on":
			print("  ....merge: %s; split: %s; rename: %s" % [_sections.merge(1),
				_sections.split(1), _sections.rename(1, "Wing")])
	var back: bool = _check("%s: every run came back" % label, await _ended(keys))
	var errors: PackedStringArray = _errors.since(errors_from)
	var clean_run: bool = _check("%s: no script error on the way (%d%s)" % [label, errors.size(),
		"" if errors.is_empty() else ", first: " + errors[0]], errors.is_empty())
	if not back or not clean_run:
		return false
	var mine: Array = _sections.suggested
	var ok: bool = true
	match act:
		"asked again":
			ok = _check("%s: the first, let go, returned nothing (%d)" % [label,
				(_runs[first] as Array).size()], (_runs[first] as Array).is_empty()) and ok
			var last: Array = _runs[second]
			ok = _check("%s: the second's is the list shown, clean%s" % [label,
				_unclean(last, true)], mine == last and _unclean(last, true).is_empty()) and ok
		"dismissed":
			ok = _check("%s: the run returned nothing and nothing is shown (%d, %d)" % [label,
				(_runs[first] as Array).size(), mine.size()],
				(_runs[first] as Array).is_empty() and mine.is_empty()) and ok
		"rows acted on":
			var made: Array = _runs[first]
			ok = _check("%s: the run's list is shown, clean%s" % [label, _unclean(made, true)],
				mine == made and _unclean(made, true).is_empty()) and ok
	_sections.dismiss()
	await _frames(2)
	return ok


## Starts a suggestion, not waited on: [member _runs] has [param key]'s
## result when it comes back.
func _go(key: String) -> void:
	_runs[key] = null
	var made: Array = await _sections.suggest()
	_runs[key] = made


## Each frame until [param key]'s run is inside [param phase]: "there",
## "came back first", or "not within the wait".
func _in_phase(key: String, phase: Array) -> String:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < WAIT_MS:
		if _runs[key] != null:
			return "came back first"
		var said: Array = _sections.laps.map(func(lap: Array) -> String: return str(lap[0]))
		if said.has(phase[1]) and not said.has(phase[2]):
			return "there"
		await process_frame
	return "not within the wait"


## Whether every run in [param keys] came back within the wait.
func _ended(keys: Array) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < WAIT_MS:
		if keys.all(func(key: String) -> bool: return _runs[key] != null):
			return true
		await process_frame
	return false


## "" where [param list] holds every part once, numbered 1 to n (and, with
## [param whole], as many parts as the clean run's); else what is wrong.
func _unclean(list: Array, whole: bool) -> String:
	var seen: Dictionary = {}
	var numbers: Array = []
	for made: Sections.Suggestion in list:
		numbers.append(made.number)
		for id: int in made.ids:
			if seen.has(id):
				return ": part %d in two" % id
			seen[id] = true
	numbers.sort()
	for n: int in numbers.size():
		if int(numbers[n]) != n + 1:
			return ": numbered %s" % str(numbers.slice(0, 8))
	if list.is_empty():
		return ": none"
	if whole and _whole > 0 and seen.size() != _whole:
		return ": %d parts, not %d" % [seen.size(), _whole]
	return ""
