## Big models stay fast: the app's own work in the acts a builder makes,
## timed headless (nothing is drawn, so what is timed is this code's), and
## how it grows with the model.
##
##   godot --headless --path . --script src/dev/bigmodel_probe.gd
##   godot --headless --path . --script src/dev/bigmodel_probe.gd -- --profile [--bigmodel-out=FILE.json] PATH ...
##   godot --headless --path . --script src/dev/bigmodel_probe.gd -- --open [--paced] [--times=N] [--dump=DIR] [--profile] PATH ...
##   godot --headless --path . --script src/dev/bigmodel_probe.gd -- --sweep [--profile] [--bigmodel-out=FILE.json] [PATH ...]
##
## Bare, it is the check (tools/check.sh): two models made here, of 1,000
## and 5,000 parts in sub-models with author's steps, each opened as File,
## Open opens a file. On each, as a person makes them: a right-drag orbit,
## a part in hand swept across the model a step a frame (a 2 x 4 brick, a
## Technic pin, a copy of eight parts, a figure and a sticker, each in
## turn), Ctrl-A, D (the selection nudged), Ctrl-Z and Ctrl-Shift-Z, Delete
## and Ctrl-Z, and the timeline's Next. What it holds is how each act grows
## from the small model to the big one, a ratio of two runs on the same
## machine in the same minute, never a wall clock: an orbit frame, a move
## with a part in hand (its frame, and the aiming alone) and a step of the
## timeline must not grow with the model, and select all, the move, its
## undo and redo, Delete and its undo no faster than the model (near-linear;
## quadratic is 25 times at five times the parts). And that the parts the
## aiming asks, found by where they are (BrickGrid), are every one asking
## them all would have found. Each time is the main thread's own (_clock),
## the clock less its waits for a CPU, so a busy box is not read as the
## code growing; and a ratio over its bar is timed again, both sizes, before
## it is called (_again), as a CPU shared with other work slows even that.
##
## With --sweep, the models are opened and only swept, and judged so when
## made here: with --profile, the aiming's pieces at each move, a grid of
## places over the model each aimed at alone (_aim_map), and what the model
## changing costs the parts kept by where they are.
##
## With PATHs (real sets' files), each is opened and timed the same way,
## nothing judged. --profile says where each act's time went: every
## handler of the builder's, the world's, the timeline's and the store's
## signals timed one by one, every node's _process timed in the orbit,
## and the parts of the page's state the web build writes twice a second.
##
## With --open, each is only opened, N times (3), and the quickest kept, the
## first beside it (the first builds the parts the file carries): the open's
## phases (ModelStore.open_phases) and, with --profile, the bar's opened
## handlers and their pieces; with --dump, the world of the first open
## written to DIR part by part (each part's number, colour, place, sub-model
## path, step and lattice cover; the store's and the history's state), so
## two builds' opens are compared with cmp. With --paced, opened as File,
## Open opens one, over frames (ModelStore.open_text_fetched with a job):
## the longest frame while it opened, and the dump compared with cmp to the
## one frame's.
##
## Bare, it also opens two real sets where the checkout has them
## (REAL_SETS), and holds the big one's open to near-linear in its parts.
## Every model opened (with --open too) has its autosave's text, made on a
## worker as someone else's file is, held to its save's, made in a frame.
##
## Measured at 5,025 parts in a browser (CADTASK.md, 2026-10-16) an
## orbit frame's own work was 2.7 s, select all 65 s, the undo of a Delete
## of everything had not ended after 15 minutes, and a part swept in hand
## was 1.1 s a move.
extends SceneTree

## Two real sets the check opens, of 925 and 4,139 parts (the LDraw model
## repository's files, vendor/omr): opening the second may take no more
## than LINEAR's share of how many more parts it has.
const REAL_SETS := ["res://vendor/omr/files/75969-1.mpd", "res://vendor/omr/files/42082-1.mpd"]

## The two sizes the check makes, in parts.
const SMALL := 1000
const BIG := 5000
## The most an act's time may grow from SMALL to BIG parts: five times the
## parts, so linear is 5 and quadratic 25. Acts that should not grow with
## the model at all are held to FLAT. Times under FLOOR_MS are read as
## FLOOR_MS, so a millisecond's noise on a fast act is not a ratio.
const LINEAR := 9.0
const FLAT := 3.0
const FLOOR_MS := 25.0

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _steps: StepsBar
var _failures: int = 0
var _profile: bool = false
var _open_only: bool = false
var _times: int = 3
var _dump: String = ""
## Opened over frames (--paced), as File, Open opens a file.
var _paced: bool = false
## --sweep: each model opened and only the sweeps made (_sweep).
var _sweep_only: bool = false
## --shots=DIR, windowed: a picture of each sweep halfway across, what the
## person sees with the part in hand over the model.
var _shots: String = ""
## --held=brick,pin,...: only these of SWEEPS swept, with --sweep and paths.
var _held: PackedStringArray = PackedStringArray()
var _model_name: String = ""
## Name -> [calls, total us, most us], while profiling.
var _spent: Dictionary = {}
## Whether this thread's run delay can be read (_clock): Linux's /proc.
var _own_clock: bool = false
## The ratios over their bar the first time, by what they say, each to the
## judging it was said in ("made" or "open"): timed again before they are
## called (_again).
var _over: Dictionary = {}
var _judging: String = "made"
## The second time (_again): only the ratios over their bar are judged.
var _again_now: bool = false


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Engine.max_fps = 0
	_own_clock = FileAccess.file_exists("/proc/thread-self/schedstat")
	print("bigmodel: times are %s" % ("the main thread's own, its waits for a CPU left out"
		if _own_clock else "the clock's (no /proc here)"))
	var out_path: String = ""
	var paths: PackedStringArray = PackedStringArray()
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--profile":
			_profile = true
		elif argument.begins_with("--bigmodel-out="):
			out_path = argument.trim_prefix("--bigmodel-out=")
		elif argument == "--open":
			_open_only = true
		elif argument == "--paced":
			_paced = true
		elif argument.begins_with("--times="):
			_times = maxi(int(argument.trim_prefix("--times=")), 1)
		elif argument.begins_with("--dump="):
			_dump = argument.trim_prefix("--dump=")
		elif argument == "--sweep":
			_sweep_only = true
		elif argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--held="):
			_held = argument.trim_prefix("--held=").split(",")
		else:
			paths.append(argument)
	# Parts a file carries are built on its first open, as for a person
	# opening a file new to them, and never kept: kept, the next run's start
	# built them and its first open was a second one.
	CustomParts.keeps = false
	CustomParts.dir = "user://bigmodel_probe_parts/"
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_steps = _main.get("_steps")
	if _profile:
		_wrap_signals()

	var rows: Array = []
	var sets: Array = []
	if paths.is_empty():
		for size: int in [SMALL, BIG]:
			rows.append(await _one("made %d" % size, _made(size)))
		# And two real sets opened, where this checkout has them: each its
		# first open, the parts the file carries built.
		if not _sweep_only:
			sets = await _real_sets()
	else:
		for path: String in paths:
			if _open_only:
				rows.append(await _opened(path))
			else:
				rows.append(await _one(path.get_file(), FileAccess.get_file_as_string(path)))
	if not out_path.is_empty():
		var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"models": rows}, " "))
		file.close()
		print("bigmodel: written to %s" % out_path)
	if paths.is_empty() and _sweep_only:
		_judge_sweeps(rows[0], rows[1])
		await _again()
		print("bigmodel: %s" % ("a part in hand moves over the big model as over the small"
			if _failures == 0 else "%d checks failed" % _failures))
	elif paths.is_empty():
		_judge(rows[0], rows[1])
		_judging = "open"
		_judge_open(sets)
		await _open_mid_weigh()
		await _again()
		print("bigmodel: %s" % ("every act grows no faster than the model"
			if _failures == 0 else "%d acts grow faster than the model" % _failures))
	await _quit_mid_weigh()


## The next file opened at once, while the last is weighed on a worker
## (Main._weigh, 600 parts or more), as a person opens one file after
## another: 8202-1, whose hose is a part new to the library, after 42082-1.
## Until 2026-10-17 the open waited out the weighing, 10.7 s of its 15.4 s,
## and until 2026-10-31 the reading of the model's joints ahead (GrabDrag)
## held it 7 to 9 s more; each reads a version of the library of its own now
## (PartLibrary.begin_reading), and the open adds its parts meanwhile. Both
## are under way when it opens, or that fails. Judged: that the open waited
## for no reader, and its time. A third reader, held by the probe until the
## open has returned (_held_reader), is still reading when it returns: the
## library knows the weighing only as one of its readers (reading_in), so an
## open that waits for the weighing waits for that one too, and this holds
## however quick the weighing is. And the open takes under twice its own over
## the same model with nothing weighed or read, in this run at this load.
## Until 2026-12-30 it was held under the whole weighing too, which an open
## that waits outlasts only where the weighing is the slower: on a calm box
## 42082-1 was weighed in 1.7 s and the open, waiting for nothing, took 2.0 s,
## and failed (nightred1230). Its bar until 2026-10-31 was a third of the
## weighing alone, which asked an open that waits for nothing to grow quicker
## as the weighing did. The model it opened is weighed after.
func _open_mid_weigh() -> void:
	const NEXT := "res://vendor/omr/files/8202-1.mpd"
	if not FileAccess.file_exists(NEXT) or _world.brick_count() < 600:
		print("  ----  8202-1 is not in this checkout, or no big model is up: the open "
			+ "while a model is weighed was not judged")
		return
	var weighed_path: String = REAL_SETS[-1]
	var weighed: String = weighed_path.get_file().get_basename()
	var next: String = FileAccess.get_file_as_string(NEXT)
	var bar: ModelBar = _main.get("_bar")
	var library: PartLibrary = _store.library
	var readers: Array = library.get("_reading_tasks")
	# The model's whole weighing, which an open that waits outlasts.
	if not await _weigh_begun():
		_check("%s was weighed on a worker" % weighed, false)
		return
	var began: int = Time.get_ticks_msec()
	while bool(_main.get("_weighing")) and Time.get_ticks_msec() - began < 300000:
		await process_frame
	var whole: int = Time.get_ticks_msec() - began
	# Then 8202-1 opened over it with nothing reading the library, the joints
	# read ahead among them, its parts under other names, so they are built
	# and added as new, as in the open judged: the library keeps those it has
	# built.
	if not await _unread(weighed):
		return
	began = Time.get_ticks_msec()
	var result: Dictionary = _store.open_text(next.replace("8202 - ", "8202 quiet - "), "8202-1")
	bar.opened.emit(int(result["placed"]))
	var quiet: int = Time.get_ticks_msec() - began
	var load: String = _load()
	# And over the same model opened again, once 8202-1's own weighing is
	# done, while the model is weighed and its joints are read (12 s at 4,145
	# parts, begun a moment after it is opened), both.
	if not await _unread("8202-1"):
		return
	result = _store.open_text(FileAccess.get_file_as_string(weighed_path), weighed)
	bar.opened.emit(int(result["placed"]))
	if not await _weigh_begun():
		_check("%s was weighed on a worker" % weighed, false)
		return
	began = Time.get_ticks_msec()
	while bool(_main.get("_weighing")) and readers.size() < 2 \
			and Time.get_ticks_msec() - began < 5000:
		await process_frame
	var reading: int = readers.size()
	if not bool(_main.get("_weighing")) or reading < 2:
		_check("%s was weighed (%s) and its joints read (%d readers) when 8202-1 opened"
			% [weighed, _main.get("_weighing"), reading], false)
		return
	var held: Array = _held_reader(library)
	began = Time.get_ticks_msec()
	result = _store.open_text(next, "8202-1")
	bar.opened.emit(int(result["placed"]))
	var took: int = Time.get_ticks_msec() - began
	var waited_for_none: bool = not WorkerThreadPool.is_task_completed(int(held[0]))
	await _let_go_held(library, held)
	_check(("8202-1 opened while %s was weighed and its joints read (%d readers), in %d ms: %s "
		+ "when it returned; against %d ms with nothing weighed or read (load %s), %d ms the "
		+ "whole weighing") % [weighed, reading, took, "not waiting, a reader held past it still "
		+ "reading" if waited_for_none else "WAITED, the reader held past it done", quiet, load,
		whole], waited_for_none and took < 2 * quiet)
	# Weighed after, within the two minutes _unread gives any weighing. Up to
	# trainreds this waited 300 frames, a second or two headless: 8202-1's own
	# weighing waits out 42082-1's, then its 900 ms turn (Main._weigh), then
	# copies the model a slice a frame, and the check read "" on every train
	# from 11-30 on, while the next open found 8202-1 weighed each time.
	var waited: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - waited < 120000:
		if not bool(_main.get("_weighing")) and int(_main.get("_stability_revision")) \
				== _world.revision:
			break
		await process_frame
	waited = Time.get_ticks_msec() - waited
	var said: String = str(_main.get("_stability_text"))
	_check("and 8202-1 was weighed after, in %d ms: \"%s\"" % [waited, said], not said.is_empty())
	await _open_over_a_weighing(weighed_path)


## And the model before opened again while 8202-1 is weighed: 8202-1 needs no
## part of 42082-1 added, so its weighing is not stopped, and ends with
## 42082-1 up. Every status line said beside 42082-1's count, read each frame
## until its own weighing is said, gives no weight but its own. Until
## 2026-10-31 8202-1's verdict stood there, and then its report, with
## 42082-1's floor taken off: "stands up · -685 g".
func _open_over_a_weighing(weighed_path: String) -> void:
	var weighed: String = weighed_path.get_file().get_basename()
	if not await _weigh_begun():
		_check("8202-1 was weighed on a worker", false)
		return
	var result: Dictionary = _store.open_text(FileAccess.get_file_as_string(weighed_path), weighed)
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	# The counts and the weight after them, as one line is read (StatusBar).
	var status: StatusBar = (_main.get("_shell") as Shell).status
	var lines: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 300000:
		await process_frame
		lines[str(status.fields()["counts"])] = true
		if not bool(_main.get("_weighing")) and int(_main.get("_stability_revision")) \
				== _world.revision and not str(_main.get("_stability_text")).is_empty():
			break
	await _frames(2)
	var own: String = str(status.fields()["counts"])
	lines[own] = true
	var count: String = own.get_slice(" · ", 0)
	var weight := RegEx.create_from_string("(-?\\d+) g$")
	var own_weight: RegExMatch = weight.search(own)
	var wrong := PackedStringArray()
	for line: String in lines:
		var found: RegExMatch = weight.search(line)
		if line.get_slice(" · ", 0) == count and found != null and (own_weight == null
				or found.get_string(1) != own_weight.get_string(1) or found.get_string(1).begins_with("-")):
			wrong.append("\"%s\"" % line)
	_check("%s opened while 8202-1 was weighed said no weight but its own (\"%s\")%s"
		% [weighed, own, "" if wrong.is_empty() else ": also " + ", ".join(wrong)],
		own_weight != null and not own_weight.get_string(1).begins_with("-") and wrong.is_empty())


## Whether the model up began to be weighed on a worker (Main._weigh), asked
## for at once.
func _weigh_begun() -> bool:
	_main.set("_stability_revision", -1)
	_main.set("_stability_at", 0)
	for _n: int in 300:
		if bool(_main.get("_weighing")):
			return true
		await process_frame
	return false


## Whether nothing weighs [param model] or reads the library within two
## minutes, said where something still does.
func _unread(model: String) -> bool:
	var readers: Array = _store.library.get("_reading_tasks")
	var began: int = Time.get_ticks_msec()
	while (bool(_main.get("_weighing")) or not readers.is_empty()) \
			and Time.get_ticks_msec() - began < 120000:
		await process_frame
	if bool(_main.get("_weighing")) or not readers.is_empty():
		_check("%s was left unweighed and unread in 120 s" % model, false)
		return false
	return true


## A reader of [param library] on a worker, begun as the weighing's is
## (begin_reading, reading_in), that reads nothing and stays until [method
## _let_go_held] lets it go, or two minutes on, so an open that waits for it
## still ends: [its task, the Semaphore it is let go by].
func _held_reader(library: PartLibrary) -> Array:
	library.begin_reading()
	var go := Semaphore.new()
	var until: int = Time.get_ticks_msec() + 120000
	var stay := func() -> void:
		while not go.try_wait() and Time.get_ticks_msec() < until:
			OS.delay_msec(5)
	var task: int = WorkerTasks.add(stay, false, "a reader the probe holds")
	library.reading_in(task)
	return [task, go]


## The reader [method _held_reader] made let go, waited for and ended.
func _let_go_held(library: PartLibrary, held: Array) -> void:
	(held[1] as Semaphore).post()
	while not WorkerThreadPool.is_task_completed(int(held[0])):
		await process_frame
	WorkerTasks.collect(int(held[0]))
	library.end_reading(int(held[0]))


## Microseconds of the main thread's own: the clock less the time the
## thread stood ready to run with no CPU free (its run delay, the second of
## /proc/thread-self/schedstat's numbers, in nanoseconds). Kept are the time
## it worked, slept or waited on another thread; left out is the box's
## other work holding it back. rel-m271's train read a load spike on the
## big model's sweep as aiming a figure growing 3.4x (1.19 ms -> 4.11 ms),
## where rel-m270 had run the same code at 0.7x and rel-m268 at 1.1x.
## The clock is read before the file: a wait while a span's first reading
## is made is inside the span and left out by its last, and one while the
## last is made is past the span. Opened anew each time: read again after
## a seek, it gave the same numbers (glibc's buffer).
func _clock() -> int:
	var now: int = Time.get_ticks_usec()
	if not _own_clock:
		return now
	var file: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return now
	return now - int(file.get_line().get_slice(" ", 1)) / 1000


## The box's load over the last minute, which the opens timed here move with.
static func _load() -> String:
	# /proc says its files are empty, so read a line rather than the length.
	var file: FileAccess = FileAccess.open("/proc/loadavg", FileAccess.READ)
	var text: String = file.get_line() if file != null else ""
	return text.get_slice(" ", 0) if not text.is_empty() else "unknown"


## Quit as a person closes the window after a big model: at once, the model
## up and its weigh on a worker (Main._weigh). The engine dumped core on the
## way out when it was (WorkerTasks), and the suite reads that exit as this
## check failing; until that was found, this cleared the model and let its
## work finish first, and opened the real sets in a process of its own.
func _quit_mid_weigh() -> void:
	_main.set("_stability_revision", -1)
	for _n: int in 300:
		if bool(_main.get("_weighing")):
			break
		await process_frame
	print("  quitting with the model's weigh %s" % ("on a worker" if bool(_main.get("_weighing"))
		else "not going"))
	quit(1 if _failures > 0 else 0)


## A model of [param parts] parts as a file: towers of bricks of four
## sizes in eight colours, fifty to a sub-model, each sub-model its own
## steps of ten, laid on a grid. One size in four is a Technic brick with
## holes, so a pin in hand has connectors to be aimed at (_sweep).
static func _made(parts: int) -> String:
	const PARTS := ["3001.dat", "3003.dat", "3701.dat", "3004.dat"]
	const COLOURS := [4, 1, 14, 2, 15, 0, 71, 72]
	const PER := 50
	var subs: int = ceili(float(parts) / PER)
	var across: int = ceili(sqrt(float(subs)))
	var text: String = "0 FILE big.ldr\n0 big\n0 Name: big.ldr\n0 Author: bigmodel_probe\n"
	for s: int in subs:
		text += "1 16 %d 0 %d 1 0 0 0 1 0 0 0 1 tower%d.ldr\n" % [(s % across) * 120,
			(s / across) * 80, s]
		if s % 10 == 9:
			text += "0 STEP\n"
	for s: int in subs:
		text += "0 FILE tower%d.ldr\n0 tower %d\n0 Name: tower%d.ldr\n" % [s, s, s]
		for n: int in mini(PER, parts - s * PER):
			text += "1 %d 0 %d 0 1 0 0 0 1 0 0 0 1 %s\n" % [COLOURS[(n + s) % COLOURS.size()],
				-24 * n, PARTS[(n / 3 + s) % PARTS.size()]]
			if n % 10 == 9:
				text += "0 STEP\n"
	return text


## Open [param text] and time each act on it.
func _one(name: String, text: String) -> Dictionary:
	_main.call("clear_model")
	await _frames(10)
	_spent.clear()
	var row: Dictionary = {"model": name}
	_model_name = name.get_basename()
	var began: int = _clock()
	var result: Dictionary = _store.open_text(text, name.get_basename())
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _frames(2)
	row["open_ms"] = (_clock() - began) / 1000.0
	row["parts"] = _world.brick_count() - _store.scenery.size()
	await _quiet()
	row["open_settled_ms"] = (_clock() - began) / 1000.0
	_said("open", row["open_settled_ms"])
	_profiled(row, "open")
	# What the web build tells the page twice a second of the sub-assemblies,
	# kept while nothing changes: worked out each time, it walked the model
	# three times a telling (asked twice here, it is the same answer).
	row["page_kept"] = _main.has_method("_page_assemblies") and is_same(
		(_main.call("_page_assemblies") as Array)[0], (_main.call("_page_assemblies") as Array)[0])
	var view: Rect2 = (_main.call("model_cover") as Dictionary)["view"]
	var middle: Vector2 = view.get_center()

	row["idle"] = await _act("idle", func() -> void: pass, func() -> bool: return true, 10)

	# A part in hand swept across the model, a step a frame, as a builder
	# moves one over it looking for its place; and what else a hand holds.
	# Before the orbit, so the view is the one the open framed and two
	# builds' sweeps meet the model at the same places, ghost for ghost.
	for kind: String in SWEEPS:
		if not _held.is_empty() and not _held.has(kind):
			continue
		var swept: Dictionary = await _sweep(kind, middle, view)
		if not swept.is_empty():
			row["sweep" if kind == "brick" else "sweep_" + kind] = swept
		_profiled(row, "sweep_" + kind)
		await _quiet()
	if _sweep_only:
		print("  %s, %d parts: %s" % [name, row["parts"], JSON.stringify(_summary(row))])
		return row

	# orbit: a right-drag across the middle, a step a frame.
	_move(middle, Vector2.ZERO, 0)
	await _frames(3)
	var nodes: Array = _take_processing() if _profile else []
	var verbs: EditVerbs = _main.get("_verbs")
	var looked: int = verbs.looked
	_press(MOUSE_BUTTON_RIGHT, middle, true)
	row["orbit"] = await _framed(30, func(n: int) -> void:
		_move(middle + Vector2(6.0 * n, 2.0 * sin(n * 0.4)), Vector2(6.0, 0.0),
			MOUSE_BUTTON_MASK_RIGHT), nodes)
	# How many times the model was asked what is under the pointer while the
	# view turned: a line marched through it, every frame, for a cursor the
	# turn decides anyway.
	row["orbit"]["looked"] = verbs.looked - looked
	_press(MOUSE_BUTTON_RIGHT, middle + Vector2(180.0, 0.0), false)
	_give_back(nodes)
	_profiled(row, "orbit")
	await _quiet()


	var everything: int = row["parts"]
	var sample: int = _a_part()
	var was: Vector3 = _origin(sample)
	row["select_all"] = await _act("select_all", func() -> void: _key(KEY_A, true),
		func() -> bool: return _builder.selection.size() >= everything)
	row["select_all"]["selected"] = _builder.selection.size()
	_profiled(row, "select_all")
	await _quiet()
	if _profile:
		await _sections(row)
	row["move"] = await _act("move", func() -> void: _key(KEY_D),
		func() -> bool: return _origin(sample) != was)
	var moved_to: Vector3 = _origin(sample)
	_profiled(row, "move")
	await _quiet()
	if _profile:
		await _edit_sections(row)
	row["undo_move"] = await _act("undo_move", func() -> void: _key(KEY_Z, true),
		func() -> bool: return _origin(sample) == was)
	_profiled(row, "undo_move")
	await _quiet()
	row["redo_move"] = await _act("redo_move", func() -> void: _key(KEY_Z, true, true),
		func() -> bool: return _origin(sample) == moved_to)
	_profiled(row, "redo_move")
	await _quiet()
	if not _profile:
		# Each again, and the quicker kept: on a shared machine one run of an
		# act now and then takes twice what it does, and a ratio of one such
		# to a quiet one says nothing about the code.
		_builder.clear_selection()
		await _quiet()
		row["select_all"] = _quicker(row["select_all"], await _act("select_all",
			func() -> void: _key(KEY_A, true),
			func() -> bool: return _builder.selection.size() >= everything))
		await _quiet()
		row["undo_move"] = _quicker(row["undo_move"], await _act("undo_move",
			func() -> void: _key(KEY_Z, true), func() -> bool: return _origin(sample) == was))
		await _quiet()
		row["redo_move"] = _quicker(row["redo_move"], await _act("redo_move",
			func() -> void: _key(KEY_Z, true, true),
			func() -> bool: return _origin(sample) == moved_to))
		await _quiet()
		row["move"] = _quicker(row["move"], await _act("move", func() -> void: _key(KEY_D),
			func() -> bool: return _origin(sample) != moved_to))
		await _quiet()
		row["lattice_true"] = _lattice_true()

	var rounds: int = 1 if _profile else 2
	for round: int in rounds:
		if _builder.selection.size() < everything:
			_key(KEY_A, true)
			await _quiet()
		var standing: int = _world.brick_count()
		var gone: Dictionary = await _act("delete", func() -> void: _key(KEY_DELETE),
			func() -> bool: return _world.brick_count() <= standing - everything)
		row["delete"] = gone if round == 0 else _quicker(row["delete"], gone)
		_profiled(row, "delete")
		await _quiet()
		var back: Dictionary = await _act("undo_delete", func() -> void: _key(KEY_Z, true),
			func() -> bool: return _world.brick_count() == standing)
		row["undo_delete"] = back if round == 0 else _quicker(row["undo_delete"], back)
		_profiled(row, "undo_delete")
		await _quiet()
	_builder.clear_selection()
	await _quiet()

	# The timeline, then its Next, as a click on it does.
	row["timeline"] = await _act("timeline", func() -> void: _key(KEY_B),
		func() -> bool: return _steps.is_playing_back() and not Working.is_busy(), 3000)
	_profiled(row, "timeline")
	await _quiet()
	# Opened after the edits above, B shows the last step, the model as it
	# was left (b760c3e0b, uxaudit14 #6), where Next has nowhere to go: its
	# Start first, as the person presses it, so each Next puts a step on.
	var start: Button = _steps.controls_by_name().get("steps_start")
	if start != null:
		start.pressed.emit()
	await _quiet()
	var next: Button = _steps.controls_by_name().get("steps_next")
	var stepping: Array = []
	for _k: int in 3:
		var at: int = _steps.timeline_at().x
		stepping.append(await _act("step", func() -> void:
			if next != null:
				next.pressed.emit(),
			func() -> bool: return _steps.timeline_at().x != at))
		await _quiet()
	row["step"] = _worst(stepping)
	_profiled(row, "step")
	# Ten steps forward, as Next makes them, the work of the steps alone:
	# what a step costs without the frames around it.
	var steps_began: int = _clock()
	for _k: int in 10:
		_steps.step_forward()
	row["ten_steps_ms"] = (_clock() - steps_began) / 1000.0
	_said("ten steps", row["ten_steps_ms"])
	await _quiet()
	_key(KEY_B)
	await _quiet()
	print("  %s, %d parts: %s" % [name, row["parts"], JSON.stringify(_summary(row))])
	return row


## [param path] opened [member _times] times and nothing else, the quickest
## kept: to the second frame, and until it settles; its phases, and with
## --profile the handlers. With --dump, the world of the first open written
## out (_dumped).
func _opened(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var best: Dictionary = {}
	var first: Dictionary = {}
	var each: Array = []
	for n: int in _times:
		_main.call("clear_model")
		await _quiet()
		_spent.clear()
		var began: int = _clock()
		var result: Dictionary
		var frames: Dictionary = {"longest": 0, "last": _clock(), "count": 0}
		if _paced:
			var watch: Callable = func() -> void:
				var now: int = _clock()
				frames["longest"] = maxi(int(frames["longest"]), now - int(frames["last"]))
				frames["last"] = now
				frames["count"] = int(frames["count"]) + 1
			process_frame.connect(watch)
			var job: Working.Job = Working.begin("Opening…")
			result = await _store.open_text_fetched(Builder.carry(),text, path.get_file().get_basename(), null, job)
			job.end()
			process_frame.disconnect(watch)
		else:
			result = _store.open_text(text, path.get_file().get_basename())
		var stored: int = _clock()
		var phases: Variant = _store.get("open_phases")
		(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
		var emitted: int = _clock()
		await _frames(2)
		var row: Dictionary = {"model": path.get_file(),
			"open_text_ms": (stored - began) / 1000.0,
			"opened_handlers_ms": (emitted - stored) / 1000.0,
			"open_ms": (_clock() - began) / 1000.0,
			"parts": _world.brick_count() - _store.scenery.size(),
			"phases": (phases as Dictionary).duplicate() if phases is Dictionary else {}}
		await _quiet()
		row["open_settled_ms"] = (_clock() - began) / 1000.0
		each.append(row["open_settled_ms"])
		print("  %s, %d parts: open_text %.0f ms, opened %.0f ms, to the second frame %.0f ms, "
			% [row["model"], row["parts"], row["open_text_ms"], row["opened_handlers_ms"],
			row["open_ms"]] + "settled %.0f ms" % row["open_settled_ms"])
		print("    phases %s" % JSON.stringify(row["phases"]))
		if _paced:
			row["frames"] = frames["count"]
			row["longest_frame_ms"] = int(frames["longest"]) / 1000.0
			print("    over %d frames, the longest %.1f ms" % [frames["count"], row["longest_frame_ms"]])
		_profiled(row, "open")
		if n == 0 and not _dump.is_empty():
			_dumped(_dump.path_join(path.get_file().get_basename() + ".dump"))
		# Someone else's file, its autosave's text made on a worker
		# (ModelStore._snapshot_text): the save's, made in a frame.
		if n == 0:
			var got: Dictionary = await _store._snapshot_text(_store.title, false, Callable(),
				FramePace.light(), func() -> bool: return true)
			var made: Array = [got["text"]] if got.has("text") else []
			_check("%s: its autosave made on a worker is its save made in a frame, byte for byte"
				% row["model"], made.size() == 1 and str(made[0]) == _store.to_text(_store.title))
		if _profile and n == 0:
			_open_sections(row)
		if n == 0:
			first = row
		if best.is_empty() or float(row["open_settled_ms"]) < float(best["open_settled_ms"]):
			best = row
	# The first open builds the parts the file carries; later ones find them
	# built, so the first is a person's open of a file new to them.
	best = best.duplicate()
	best["each_settled_ms"] = each
	best["first"] = first
	return best


## After an open: the pieces of what the bar's opened handlers do, each
## timed alone, again, on the model as it opened.
func _open_sections(row: Dictionary) -> void:
	var shell: Node = _main.get("_shell")
	var assemblies: Assemblies = shell.get("assemblies") if shell != null else null
	var parts: Dictionary = {
		"main._lay_baseplate": func() -> void: _main.call("_lay_baseplate"),
		"main._model_bounds": func() -> void: _main.call("_model_bounds"),
		"main._built_bounds": func() -> void: _main.call("_built_bounds"),
		"main._on_model_changed": func() -> void: _main.call("_on_model_changed"),
		"assistant.forget_built": func() -> void:
			if _main.get("_assistant_made") != null:
				(_main.get("_assistant_made") as Object).call("forget_built"),
		"seat_offer.check": func() -> void: (_main.get("_seat_offer") as Object).call("check"),
		"Seating.misplaced": func() -> void: Seating.misplaced(_world, _builder,
			_store.scenery),
		"assemblies.enter": func() -> void:
			if assemblies != null:
				assemblies.enter(""),
	}
	var out: Dictionary = {}
	for name: String in parts:
		var t0: int = Time.get_ticks_usec()
		(parts[name] as Callable).call()
		var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		out[name] = snappedf(ms, 0.01)
		print("        section %8.2f ms  %s" % [ms, name])
	row["open_sections"] = out


## The world as it opened, a line a part in id order, then the store's,
## the lattice's and the history's state: what two builds' opens of one
## file are compared by.
func _dumped(file_path: String) -> void:
	var lines := PackedStringArray()
	var lattice: BrickLattice = _builder.lattice
	for brick: BrickWorld.Brick in _world.bricks():
		var at: Transform3D = brick.transform
		var numbers := PackedStringArray()
		for v: float in [at.origin.x, at.origin.y, at.origin.z, at.basis.x.x, at.basis.x.y,
				at.basis.x.z, at.basis.y.x, at.basis.y.y, at.basis.y.z, at.basis.z.x, at.basis.z.y,
				at.basis.z.z]:
			numbers.append("%.4f" % v)
		var cover: PackedInt32Array = lattice.boxes_of(brick.id)
		lines.append("%d %s %d [%s] group=%s unit=%s step=%d scenery=%s cover=%d:%d" % [brick.id,
			brick.part_id, brick.color_code, " ".join(numbers), brick.group, brick.unit, brick.step,
			_store.scenery.has(brick.id), cover.size() / 6, hash(cover)])
	lines.append("title=%s awaited=%d unshown=%s lifted=%.4f floor=%s set=%s share=%s"
		% [_store.title, _store.awaited.size(), JSON.stringify(_store.unshown),
		float(_store.get("_lifted_by")), _store.model_floor.words(), _store.from_set,
		_store.share_id])
	lines.append("unit_steps=%s" % JSON.stringify(_world.unit_steps))
	lines.append("history=%d redo=%d bricks=%d" % [(_builder.get("_history") as Array).size(),
		(_builder.get("_redo") as Array).size(), _world.brick_count()])
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("    the world as it opened: %s" % file_path)


## After moves, undos and redos of everything: whether the lattice holds
## each part where it stands, its cover what the part's own makes it there
## and the cell at its cover's low corner found as it, by its buckets.
func _lattice_true() -> bool:
	var lattice: BrickLattice = _builder.lattice
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var held: PackedInt32Array = lattice.boxes_of(brick.id)
		var made: PackedInt32Array = _builder.boxes_for(
			_builder.library.mesh_for(brick.part_id), brick.transform)
		if held != made:
			print("    the lattice holds brick %d as %s, its part makes %s"
				% [brick.id, held.slice(0, 6), made.slice(0, 6)])
			return false
		if not held.is_empty():
			var corner := Vector3i(held[0], held[1], held[2])
			var found: int = lattice.brick_at(corner)
			if found != brick.id and found == 0:
				print("    no brick at the low corner of brick %d's cover" % brick.id)
				return false
	return true


## A part of the model's, not the ground's.
func _a_part() -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			return brick.id
	return 0


func _origin(brick_id: int) -> Vector3:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	return brick.transform.origin if brick != null else Vector3.INF


## Press, then frames until [param done] says so (at most [param most]),
## then two more for what it deferred. The act's whole time, its worst
## frame, and how many frames it took.
func _act(name: String, press: Callable, done: Callable, most: int = 1200) -> Dictionary:
	await process_frame
	var began: int = _clock()
	var last: int = began
	press.call()
	var frames: Array = []
	var finished: bool = false
	var after: int = 0
	while frames.size() < most and after < 2:
		await process_frame
		var now: int = _clock()
		frames.append((now - last) / 1000.0)
		last = now
		if finished:
			after += 1
		elif done.call():
			finished = true
	var out: Dictionary = {"total_ms": (last - began) / 1000.0, "worst_ms": frames.max(),
		"frames": frames.size(), "done": finished}
	_said(name, out["total_ms"], out["worst_ms"])
	return out


## [param count] frames, calling [param each] with the frame's number
## before each: each frame's time. With [param nodes], their _process is
## called here, one at a time, timed.
func _framed(count: int, each: Callable, nodes: Array = [], label: String = "orbit") -> Dictionary:
	await process_frame
	var last: int = _clock()
	var frames: Array = []
	for n: int in count + 1:
		if n < count:
			each.call(n)
		await process_frame
		var now: int = _clock()
		if not nodes.is_empty():
			for item: Variant in nodes:
				if not is_instance_valid(item):
					continue
				var node: Node = item
				if node.is_inside_tree():
					var t0: int = Time.get_ticks_usec()
					node.call("_process", 1.0 / 60.0)
					_add("_process " + _node_name(node), Time.get_ticks_usec() - t0)
			now = _clock()
		if n > 0:
			frames.append((now - last) / 1000.0)
		last = now
	var sorted: Array = frames.duplicate()
	sorted.sort()
	var out: Dictionary = {"median_ms": sorted[sorted.size() / 2], "worst_ms": sorted.back(),
		"frames": frames.size()}
	_said(label, out["median_ms"], out["worst_ms"])
	return out


## What a hand holds while it sweeps (_sweep): a 2 x 4 brick, a Technic pin
## (put onto the joints it is aimed at), a copy of eight parts carried, a
## figure, and a sticker (laid on the face it is over).
const SWEEPS := ["brick", "pin", "copy", "figure", "sticker"]
const HELD := {"brick": "a 2 x 4 brick", "pin": "a Technic pin", "copy": "a copy of eight parts",
	"figure": "a figure", "sticker": "a sticker"}
## Aiming alone is a millisecond or two: under this it is read as this, so
## a fraction of a millisecond's noise is not a ratio.
const AIM_FLOOR_MS := 1.0
## How many moves a sweep makes, one a frame.
const SWEEP_MOVES := 40


## [param kind] taken into hand (SWEEPS), the pointer swept across the
## model's middle a step a frame, and put away: its frames, how many of
## them had a ghost, and every ghost's place (rounded to a hundredth of an
## LDU) with whether it could go down, so two builds' sweeps are compared.
func _sweep(kind: String, middle: Vector2, view: Rect2) -> Dictionary:
	if not await _take_in_hand(kind):
		print("    sweep %-7s nothing of that kind to hold here" % kind)
		return {}
	var from: Vector2 = middle - Vector2(view.size.x * 0.35, 0.0)
	var by := Vector2(view.size.x * 0.7 / SWEEP_MOVES, 0.0)
	var at := func(n: int) -> Vector2:
		return from + by * n + Vector2(0.0, view.size.y * 0.06 * sin(n * 0.5))
	_move(at.call(0), Vector2.ZERO, 0)
	await _quiet()
	var ghosts: Array = []
	var nodes: Array = _take_processing() if _profile else []
	var out: Dictionary = await _framed(SWEEP_MOVES, func(n: int) -> void:
		if n > 0:
			ghosts.append(_ghost_now())
		_move(at.call(n + 1), by, 0), nodes, "sweep " + kind)
	ghosts.append(_ghost_now())
	if not _shots.is_empty() and DisplayServer.get_name() != "headless":
		# Back to halfway, a frame drawn there, and the picture.
		_move(at.call(SWEEP_MOVES / 2), by, 0)
		await _frames(3)
		DirAccess.make_dir_recursive_absolute(_shots)
		root.get_texture().get_image().save_png(_shots.path_join("%s-%s.png"
			% [_model_name, kind]))
	_give_back(nodes)
	out["ghosts"] = ghosts
	out["aimed"] = ghosts.filter(func(g: Array) -> bool: return not g.is_empty()).size()
	var points: Array = []
	for n: int in SWEEP_MOVES:
		points.append(at.call(n + 1))
	# What aiming costs a move, timed alone at each place the pointer was
	# (Main._refresh_preview, all of it): the frames hold the engine's own
	# few milliseconds as well, and a floor under them.
	var aims: Array = []
	for point: Vector2 in points:
		var t0: int = _clock()
		_main.call("_refresh_preview", point)
		aims.append((_clock() - t0) / 1000.0)
	aims.sort()
	out["aim_ms"] = aims[aims.size() / 2]
	out["aim_worst_ms"] = aims.back()
	out["same"] = _found_as_by_all(points, out)
	print("    sweep %-7s a ghost in %d of %d moves; aiming %.2f ms a move (worst %.2f)%s%s"
		% [kind, out["aimed"], ghosts.size(), out["aim_ms"], out["aim_worst_ms"],
		"; aimed at a connector in %d of %d asks" % [out["on_a_joint"], points.size() * 2]
			if out.has("on_a_joint") else "",
		"" if out["same"] else "; NOT what asking every one finds"])
	if _profile:
		_sweep_sections(out, points)
		_aim_map(out, view)
	_put_away(kind)
	return out


## Aiming at every place on a grid over the model's part of the window,
## each timed alone: one line across it misses where aiming is dear (the
## desktop's sweep of 42082-1 had frames of a second over one side of it).
## The worst five again, in their pieces.
func _aim_map(row: Dictionary, view: Rect2) -> void:
	var timed: Array = []
	for i: int in 32:
		for j: int in 20:
			var point: Vector2 = view.position + view.size * Vector2((i + 0.5) / 32.0,
				(j + 0.5) / 20.0)
			var t0: int = Time.get_ticks_usec()
			_main.call("_refresh_preview", point)
			timed.append([(Time.get_ticks_usec() - t0) / 1000.0, point])
	timed.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var at := func(q: float) -> float:
		return float(timed[mini(timed.size() - 1, int(timed.size() * q))][0])
	row["map"] = {"median_ms": at.call(0.5), "p95_ms": at.call(0.95), "p99_ms": at.call(0.99),
		"worst_ms": float(timed.back()[0]), "points": timed.size()}
	print("    aiming over a grid of %d places: median %.2f ms, 95th %.2f, 99th %.2f, worst %.2f"
		% [timed.size(), row["map"]["median_ms"], row["map"]["p95_ms"], row["map"]["p99_ms"],
		row["map"]["worst_ms"]])
	var worst: Array = []
	for n: int in range(timed.size() - 1, maxi(timed.size() - 6, -1), -1):
		worst.append(timed[n][1])
		print("      %.2f ms at %s" % [timed[n][0], timed[n][1]])
	var pieces: Dictionary = {}
	_sweep_sections(pieces, worst)
	row["map"]["worst_pieces"] = pieces.get("sections", {})


## At each of [param points], whether the near ones asked find what asking
## every one found: the connector a part in hand is aimed at
## (JointSnap.aimed_at with and without its grid), and every part whose box
## the line meets for a sticker (Stickers._along against every part's).
func _found_as_by_all(points: Array, said: Dictionary = {}) -> bool:
	var camera: CadCamera = _main.get("_camera")
	var library: PartLibrary = _builder.library
	var part: Lbm.PartMesh = library.mesh_for(_builder.held_part)
	var held: Array = JointSnap.ends_of(part) if part != null else []
	var sticker: bool = part != null and Stickers.sticks(library, _builder.held_part)
	if _builder.is_carrying() or _builder.is_holding_figure() or (held.is_empty() and not sticker):
		return true
	# Read part by part (the builder's) and all at once (as it was): the same
	# ends in the same order.
	var sites: Array = JointSnap.sites_in(_world, library)
	var kept: Array = _builder.joint_sites()
	if kept.size() != sites.size():
		print("    the builder keeps %d ends, the world has %d" % [kept.size(), sites.size()])
		return false
	for n: int in sites.size():
		var one: JointSnap.End = sites[n]
		var other: JointSnap.End = kept[n]
		if one.brick != other.brick or one.kind != other.kind or one.at != other.at \
				or one.axis != other.axis or one.reach != other.reach:
			print("    end %d kept as %s of %d, read as %s of %d" % [n, other.at, other.brick,
				one.at, one.brick])
			return false
	var grid: BrickGrid = JointSnap.site_grid(library)
	grid.follow(_world)
	for point: Vector2 in points:
		var origin: Vector3 = camera.ray_origin(point)
		var way: Vector3 = camera.ray_normal(point).normalized()
		if not held.is_empty():
			var hit: BrickLattice.Hit = _builder.lattice.raycast(origin, way)
			for before: float in [INF, hit.distance + BrickLattice.STUD * 1.2 if hit.is_valid()
					else INF]:
				var all: JointSnap.End = JointSnap.aimed_at(sites, held, origin, way, before,
					_builder.lattice.unseen)
				var near: JointSnap.End = JointSnap.aimed_at(
					JointSnap.near(grid, origin, way, before), held, origin, way, before,
					_builder.lattice.unseen)
				# How many of the asks found a connector at all: none would
				# make the same answer an empty one.
				if all != null:
					said["on_a_joint"] = int(said.get("on_a_joint", 0)) + 1
				# The same end, read twice: two objects, one connector.
				if _end_words(all) != _end_words(near):
					print("    at %s the grid found %s, asking every one %s" % [point,
						_end_words(near), _end_words(all)])
					return false
		if sticker:
			var near: Array = Stickers._along(_world, library, origin, way)
			var wanted: Array = []
			for brick: BrickWorld.Brick in _world.bricks():
				var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
				if mesh == null or (brick.transform * mesh.bounds).grow(0.5).intersects_ray(
						origin, way) != null:
					wanted.append(brick)
			# Every one asking all would have asked, in the same order.
			var found: Array = near.filter(func(b: BrickWorld.Brick) -> bool:
				return wanted.has(b))
			if found != wanted:
				print("    at %s the grid gave %d of the %d parts the line meets" % [point,
					found.size(), wanted.size()])
				return false
			# And the part struck is the one every part's faces asked in the
			# world's order strike first (no faces headless: none either way).
			var face: Stickers.Face = Stickers.face_at(_world, library, origin, way, false)
			var first: int = _struck_by_all(origin, way)
			if face != null and face.bricks[0] != first:
				print("    at %s the sticker went on part %d, every part asked strikes %d"
					% [point, face.bricks[0], first])
				return false
	return true


## The part a line strikes first, every part's faces asked in the world's
## order, as Stickers.face_at asked them before it asked the near ones
## nearest first: 0 for none.
func _struck_by_all(origin: Vector3, way: Vector3) -> int:
	var library: PartLibrary = _builder.library
	var best: float = INF
	var struck: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if Stickers.sticks(library, brick.part_id):
			continue
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh == null or (brick.transform * mesh.bounds).grow(0.5).intersects_ray(
				origin, way) == null:
			continue
		var back: Transform3D = brick.transform.affine_inverse()
		var hit: Dictionary = Rays.nearest(Stickers._faces_of(library, brick.part_id),
			back * origin, (back.basis * way).normalized())
		if hit.is_empty():
			continue
		var d: float = origin.distance_to(brick.transform * (hit["position"] as Vector3))
		if d < best:
			best = d
			struck = brick.id
	return struck


## An end of a part down as what it is: whose, what kind, where and which
## way; "" for none.
static func _end_words(end: JointSnap.End) -> String:
	if end == null:
		return ""
	return "%d %s %s %s %s" % [end.brick, end.kind, end.at, end.axis, end.reach]


## The ghost as it stands: [x, y, z, its basis's x and z rows, valid], or []
## when there is none.
func _ghost_now() -> Array:
	if not _builder.has_preview():
		return []
	var at: Transform3D = _builder.ghost_transform()
	if _builder.is_carrying():
		at = _builder.carrying.get("_frame")
	var out: Array = []
	for v: float in [at.origin.x, at.origin.y, at.origin.z, at.basis.x.x, at.basis.x.y,
			at.basis.x.z, at.basis.z.x, at.basis.z.y, at.basis.z.z]:
		out.append(snappedf(v, 0.01))
	out.append(_builder.can_place())
	return out


## Take [param kind] into hand as a person does: a part by its tile, a copy
## of parts by Ctrl-C and Ctrl-V, a figure from the figure builder.
func _take_in_hand(kind: String) -> bool:
	var library: PartLibrary = _builder.library
	match kind:
		"brick":
			_main.call("_on_part_chosen", "3001")
		"pin":
			_main.call("_on_part_chosen", "2780")
		"sticker":
			var sticker: String = ""
			for part_id: String in library.parts:
				if Stickers.sticks(library, part_id) and library.mesh_for(part_id) != null:
					sticker = part_id
					break
			if sticker.is_empty():
				return false
			_main.call("_on_part_chosen", sticker)
		"copy":
			var ids: Array = []
			for brick: BrickWorld.Brick in _world.bricks():
				if not _store.scenery.has(brick.id):
					ids.append(brick.id)
				if ids.size() >= 8:
					break
			# Edit, Copy then Paste: what Ctrl-C and Ctrl-V run.
			_builder.clear_selection()
			for brick_id: int in ids:
				_builder.selection[brick_id] = true
			_builder.copy_selection()
			_builder.clear_selection()
			(_main.get("_verbs") as EditVerbs).paste()
		"figure":
			_main.call("_hold_figure", Minifig.new())
	await _quiet()
	if kind == "copy":
		return _builder.is_carrying()
	if kind == "figure":
		return _builder.is_holding_figure()
	return library.mesh_for(_builder.held_part) != null


func _put_away(kind: String) -> void:
	match kind:
		"copy":
			_builder.cancel_carry()
		"figure":
			_builder.drop_figure()
	_builder.held_part = "3001"
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	_builder.hide_preview()


## The sweep again, without frames: at each place the pointer was, what
## aiming the ghost costs, whole and in its pieces, timed alone.
func _sweep_sections(row: Dictionary, points: Array) -> void:
	var camera: CadCamera = _main.get("_camera")
	var part: Lbm.PartMesh = _builder.library.mesh_for(_builder.held_part)
	var basis: Basis = BrickLattice.basis_for(_builder.held_face, _builder.held_rotation)
	var spent: Dictionary = {}
	var add := func(name: String, us: int) -> void:
		spent[name] = int(spent.get(name, 0)) + us
	for point: Vector2 in points:
		var origin: Vector3 = camera.ray_origin(point)
		var direction: Vector3 = camera.ray_normal(point)
		var t0: int = Time.get_ticks_usec()
		_main.call("_refresh_preview", point)
		add.call("main._refresh_preview", Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		_builder.update_preview(origin, direction)
		add.call("builder.update_preview", Time.get_ticks_usec() - t0)
		if _builder.is_carrying() or _builder.is_holding_figure() or part == null:
			continue
		if Stickers.sticks(_builder.library, _builder.held_part):
			t0 = Time.get_ticks_usec()
			Stickers.face_at(_world, _builder.library, origin, direction, false)
			add.call("Stickers.face_at", Time.get_ticks_usec() - t0)
			continue
		t0 = Time.get_ticks_usec()
		var hit: BrickLattice.Hit = _builder.lattice.raycast(origin, direction)
		add.call("lattice.raycast", Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		_builder.call("_onto_a_joint", part, origin, direction.normalized(), hit)
		add.call("builder._onto_a_joint", Time.get_ticks_usec() - t0)
		var target: Vector3 = BrickLattice.to_ldu(hit.adjacent()) if hit.is_valid() \
			else origin
		t0 = Time.get_ticks_usec()
		var onto: Variant = _builder.call("_onto_side_studs", part, basis, hit, origin, direction)
		add.call("builder._onto_side_studs", Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		var placed: Transform3D = _builder.call("_settle", part, basis, target, hit)
		add.call("builder._settle", Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		_builder.room_for(_builder.held_part, placed if onto == null else onto)
		add.call("builder.room_for", Time.get_ticks_usec() - t0)
	for _point: Vector2 in points:
		var t1: int = Time.get_ticks_usec()
		_main.call("_select_hover")
		add.call("main._select_hover", Time.get_ticks_usec() - t1)
		t1 = Time.get_ticks_usec()
		_main.call("_cursor_state")
		add.call("main._cursor_state", Time.get_ticks_usec() - t1)
		t1 = Time.get_ticks_usec()
		_main.call("_page_moment")
		add.call("main._page_moment", Time.get_ticks_usec() - t1)
	var out: Dictionary = {}
	for name: String in spent:
		out[name] = snappedf(int(spent[name]) / 1000.0 / points.size(), 0.01)
		print("        section %8.2f ms a move  %s" % [out[name], name])
	# And what the model changing costs: every connector read at once (as
	# it was, after every change), the parts with their ends kept by place
	# the first time, and the walk that finds what changed after a part
	# went down (one moved where it stands, which changes the model's
	# revision and nothing else).
	var t2: int = Time.get_ticks_usec()
	var sites: Array = JointSnap.sites_in(_world, _builder.library)
	var t3: int = Time.get_ticks_usec()
	var grid: BrickGrid = JointSnap.site_grid(_builder.library)
	grid.follow(_world)
	var t4: int = Time.get_ticks_usec()
	var one: BrickWorld.Brick = _world.get_brick(_a_part())
	_world.move_brick(one.id, one.transform)
	var t5: int = Time.get_ticks_usec()
	grid.follow(_world)
	var t6: int = Time.get_ticks_usec()
	out["once: JointSnap.sites_in"] = snappedf((t3 - t2) / 1000.0, 0.01)
	out["once: the ends kept by place, first"] = snappedf((t4 - t3) / 1000.0, 0.01)
	out["after a change: the walk"] = snappedf((t6 - t5) / 1000.0, 0.01)
	print("        %d connectors read at once %.1f ms; kept by place, first %.1f ms, "
		% [sites.size(), (t3 - t2) / 1000.0, (t4 - t3) / 1000.0]
		+ "after a change %.1f ms" % ((t6 - t5) / 1000.0))
	row["sections"] = out


## The quicker of two runs of an act, with both times.
static func _quicker(one: Dictionary, two: Dictionary) -> Dictionary:
	var out: Dictionary = (one if float(one["total_ms"]) <= float(two["total_ms"]) else two).duplicate()
	out["each_ms"] = [one["total_ms"], two["total_ms"]]
	out["done"] = bool(one["done"]) and bool(two["done"])
	return out


static func _worst(acts: Array) -> Dictionary:
	var out: Dictionary = {"total_ms": 0.0, "worst_ms": 0.0, "done": true, "each_ms": []}
	for one: Dictionary in acts:
		out["total_ms"] = maxf(out["total_ms"], one["total_ms"])
		out["worst_ms"] = maxf(out["worst_ms"], one["worst_ms"])
		out["done"] = out["done"] and one["done"]
		(out["each_ms"] as Array).append(one["total_ms"])
	return out


## Frames until nothing is working and a frame takes under 50 ms, or two
## hundred.
func _quiet() -> void:
	# The last model's autosave, made on a worker (ModelStore._autosave_paced),
	# waited out first, as one made in a frame was a slow frame waited out.
	var began: int = Time.get_ticks_msec()
	while _store != null and _store._autosaving and Time.get_ticks_msec() - began < 60000:
		await process_frame
	var calm: int = 0
	for _n: int in 400:
		var t0: int = Time.get_ticks_usec()
		await process_frame
		if Working.is_busy() or Time.get_ticks_usec() - t0 > 50000:
			calm = 0
		else:
			calm += 1
		if calm >= 5:
			return


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _said(name: String, ms: float, worst: float = -1.0) -> void:
	if worst >= 0.0:
		print("    %-12s %9.1f ms, worst frame %8.1f ms" % [name, ms, worst])
	else:
		print("    %-12s %9.1f ms" % [name, ms])


static func _summary(row: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in row:
		if row[key] is Dictionary and (row[key] as Dictionary).has("worst_ms"):
			var act: Dictionary = row[key]
			out[key] = snappedf(float(act.get("total_ms", act.get("median_ms", 0.0))), 0.1)
	out["open_ms"] = snappedf(float(row["open_settled_ms"]), 0.1)
	return out


# -- the check ------------------------------------------------------------


func _judge(small: Dictionary, big: Dictionary) -> void:
	var grew: float = float(big["parts"]) / maxf(float(small["parts"]), 1.0)
	print("  %d parts against %d: %.1f times the parts" % [big["parts"], small["parts"], grew])
	_check("the big model opened whole", int(big["parts"]) >= BIG * 0.98)
	for act: String in ["select_all", "move", "undo_move", "redo_move", "delete", "undo_delete",
			"step"]:
		_check("%s finished at both sizes" % act, bool(small[act]["done"]) and bool(big[act]["done"]))
	_check("after moving everything, undoing it and redoing it, the lattice holds every part "
		+ "where it stands", bool(small.get("lattice_true", false))
		and bool(big.get("lattice_true", false)))
	_check("what the page is told of the sub-assemblies is kept while nothing changes",
		bool(small["page_kept"]) and bool(big["page_kept"]))
	# Not with the model: a frame of the orbit, and a step of the timeline.
	_ratio("an orbit frame", small["orbit"]["median_ms"], big["orbit"]["median_ms"], FLAT)
	# A right press is a click until it has moved a few pixels (a menu, on a
	# part), and the pointer is asked about while it is one.
	_check("the view turned without asking the model what is under the pointer, past "
		+ "the press (%d times in 30 frames)" % int(big["orbit"]["looked"]),
		int(big["orbit"]["looked"]) <= 3)
	_ratio("a step of the timeline", small["step"]["total_ms"], big["step"]["total_ms"], FLAT)
	_judge_sweeps(small, big)
	_ratio("ten steps of the timeline, alone", small["ten_steps_ms"], big["ten_steps_ms"], FLAT)
	# With it, no faster.
	for act: String in ["select_all", "move", "undo_move", "redo_move", "delete", "undo_delete"]:
		_ratio(act, small[act]["total_ms"], big[act]["total_ms"], LINEAR)


## Nor a part in hand moved over the model, whatever the hand holds: a
## frame of the sweep, and the aiming alone, finer.
func _judge_sweeps(small: Dictionary, big: Dictionary) -> void:
	for kind: String in SWEEPS:
		var key: String = "sweep" if kind == "brick" else "sweep_" + kind
		if not small.has(key) or not big.has(key):
			_check("%s taken into hand at both sizes" % HELD[kind], false)
			continue
		var one: Dictionary = small[key]
		var other: Dictionary = big[key]
		# Headless a part's faces are not to be had (no triangles without a
		# renderer), so a sticker finds none to lie on: its search is timed.
		if kind != "sticker":
			_check("%s in hand stood under the pointer as it swept the model (%d and %d of %d)"
				% [HELD[kind], one["aimed"], other["aimed"], SWEEP_MOVES],
				int(one["aimed"]) >= SWEEP_MOVES / 2 and int(other["aimed"]) >= SWEEP_MOVES / 2)
		_ratio("a move with %s in hand, its frame" % HELD[kind], one["median_ms"],
			other["median_ms"], FLAT)
		_ratio("aiming %s, alone" % HELD[kind], one["aim_ms"], other["aim_ms"], FLAT, AIM_FLOOR_MS)
		_check("%s in hand: the near connectors and faces asked find what asking every one did"
			% HELD[kind], bool(one["same"]) and bool(other["same"]))


## The real sets' first opens (_opened), each once, the parts the file
## carries built: [] when the checkout has not got them.
func _real_sets() -> Array:
	for path: String in REAL_SETS:
		if not FileAccess.file_exists(path):
			return []
	var times: int = _times
	_times = 1
	var sets: Array = []
	for path: String in REAL_SETS:
		sets.append(await _opened(path))
	_times = times
	return sets


## The real sets' first opens (_opened): the big one opened whole, and in
## no more time than its parts, near-linearly (LINEAR over five times the
## parts, of the parts it has more). Measured 2026-10-16: 10.5 s against
## 2.0 s on main (5.3x), 3.1 s against 0.7 s after (4.5x); said, not judged,
## where vendor/omr is not.
func _judge_open(sets: Array) -> void:
	if sets.size() < 2:
		if not FileAccess.file_exists(REAL_SETS[0]) or not FileAccess.file_exists(REAL_SETS[1]):
			print("  ----  the real sets are not in this checkout (vendor/omr): their opens "
				+ "were not judged")
		return
	var small: Dictionary = sets[0]
	var big: Dictionary = sets[1]
	var grew: float = float(big["parts"]) / maxf(float(small["parts"]), 1.0)
	_check("%s opened whole, %d parts" % [big["model"], big["parts"]], int(big["parts"]) >= 4139)
	_ratio("opening %s against %s (%.1f times the parts)" % [big["model"], small["model"], grew],
		small["open_settled_ms"], big["open_settled_ms"], LINEAR / (float(BIG) / SMALL) * grew)


## A ratio over its bar the first time is said, and timed again (_again)
## before it is called.
func _ratio(what: String, small_ms: float, big_ms: float, most: float,
		floor_ms: float = FLOOR_MS) -> void:
	if _again_now and not _over.has(what):
		return
	var ratio: float = maxf(big_ms, floor_ms) / maxf(small_ms, floor_ms)
	var said: String = "%.0f ms -> %.0f ms" if floor_ms >= 5.0 else "%.2f ms -> %.2f ms"
	var words: String = "%s grows %.1fx (%s; at most %.0fx)" % [what, ratio,
		said % [small_ms, big_ms], most]
	if ratio > most and not _again_now:
		_over[what] = _judging
		print("  over  %s: timed again before it is called" % words)
		return
	_check(words + (", timed again" if _again_now else ""), ratio <= most, true)


## Each ratio over its bar the first time (_over), timed again: both models
## made, or both real sets, opened and timed once more, one after the other,
## and the ratio judged on that pair. The thread's own time (_clock) leaves
## out its waits for a CPU, but not a CPU slowed by the other work on its
## core and its memory: with 16 programs streaming memory beside the big
## model's timing alone, the move grew 8.9x of its 9x, and at load 76 a
## step of the timeline read 6.6x (17 ms -> 166 ms), 1.0x timed again
## (aimflake, 2026-11-07). A real slowdown is in both pairs.
func _again() -> void:
	if _over.is_empty():
		return
	print("  %d over their bar: timed again, both sizes, one after the other" % _over.size())
	_again_now = true
	if _over.values().has("made"):
		_judging = "made"
		var rows: Array = []
		for size: int in [SMALL, BIG]:
			rows.append(await _one("made %d" % size, _made(size)))
		if _sweep_only:
			_judge_sweeps(rows[0], rows[1])
		else:
			_judge(rows[0], rows[1])
	if _over.values().has("open"):
		_judging = "open"
		_judge_open(await _real_sets())


## Said, and counted when not [param ok]. The second time over (_again) only
## the ratios are judged, the rest having been the first time.
func _check(what: String, ok: bool, a_ratio: bool = false) -> void:
	if _again_now and not a_ratio:
		return
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


# -- where the time went (--profile) ---------------------------------------


func _add(name: String, us: int) -> void:
	var was: Array = _spent.get(name, [0, 0, 0])
	_spent[name] = [was[0] + 1, was[1] + us, maxi(was[2], us)]


## The time each handler took since the last act, the largest first, into
## [param row] under [param act], and printed.
func _profiled(row: Dictionary, act: String) -> void:
	if not _profile:
		return
	var names: Array = _spent.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(_spent[a][1]) > int(_spent[b][1]))
	var out: Array = []
	for name: String in names.slice(0, 14):
		var was: Array = _spent[name]
		if int(was[1]) < 2000:
			break
		out.append([name, was[0], snappedf(was[1] / 1000.0, 0.1), snappedf(was[2] / 1000.0, 0.1)])
		print("        %8.1f ms in %4d calls (most %7.1f)  %s" % [was[1] / 1000.0, was[0],
			was[2] / 1000.0, name])
	row[act + "_profile"] = out
	_spent.clear()


## Every handler of these objects' signals, timed: disconnected and
## connected again through a wrapper that times it, in the same order with
## the same flags.
func _wrap_signals() -> void:
	var shell: Node = _main.get("_shell")
	var objects: Dictionary = {"builder": _builder, "world": _world, "store": _store,
		"steps": _steps, "bar": _main.get("_bar"), "verbs": _main.get("_verbs"),
		"playback": _main.get("_playback")}
	if shell != null:
		objects["assemblies"] = shell.get("assemblies")
	for label: String in objects:
		var target: Object = objects[label]
		if target == null:
			continue
		for info: Dictionary in target.get_signal_list():
			var signal_name: String = info["name"]
			var count: int = (info["args"] as Array).size()
			var index: int = 0
			for connection: Dictionary in target.get_signal_connection_list(signal_name):
				var callable: Callable = connection["callable"]
				var flags: int = connection["flags"]
				var name: String = "%s.%s -> %s #%d" % [label, signal_name, _callable_name(callable),
					index]
				index += 1
				var wrapped: Callable = _wrapper(name, callable, count)
				if not wrapped.is_valid():
					continue
				target.disconnect(signal_name, callable)
				target.connect(signal_name, wrapped, flags)


func _wrapper(name: String, callable: Callable, count: int) -> Callable:
	match count:
		0:
			return func() -> void: _timed_call(name, callable, [])
		1:
			return func(a: Variant) -> void: _timed_call(name, callable, [a])
		2:
			return func(a: Variant, b: Variant) -> void: _timed_call(name, callable, [a, b])
		3:
			return func(a: Variant, b: Variant, c: Variant) -> void:
				_timed_call(name, callable, [a, b, c])
	return Callable()


func _timed_call(name: String, callable: Callable, args: Array) -> void:
	var t0: int = Time.get_ticks_usec()
	# A handler bound to fewer arguments than the signal has takes the first.
	var takes: int = callable.get_argument_count()
	callable.callv(args.slice(0, takes) if takes >= 0 and takes < args.size() else args)
	_add(name, Time.get_ticks_usec() - t0)


static func _callable_name(callable: Callable) -> String:
	var target: Object = callable.get_object()
	var where: String = ""
	if target != null:
		var script: Script = target.get_script()
		where = script.resource_path.get_file() if script != null else target.get_class()
	return "%s.%s" % [where, callable.get_method()]


static func _node_name(node: Node) -> String:
	var script: Script = node.get_script()
	return "%s (%s)" % [node.name, script.resource_path.get_file() if script != null else ""]


## Every node whose script has a _process and is processing, in the order
## the tree processes them, its processing taken over by _framed.
func _take_processing() -> Array:
	var found: Array = []
	_processing_in(root, found)
	var order: Dictionary = {}
	for n: int in found.size():
		order[found[n]] = n
	found.sort_custom(func(a: Node, b: Node) -> bool:
		if a.process_priority != b.process_priority:
			return a.process_priority < b.process_priority
		return int(order[a]) < int(order[b]))
	for node: Node in found:
		node.set_process(false)
	return found


func _processing_in(node: Node, found: Array) -> void:
	if node != self and node.is_processing() and node.get_script() != null:
		for method: Dictionary in (node.get_script() as Script).get_script_method_list():
			if method["name"] == "_process":
				found.append(node)
				break
	for child: Node in node.get_children():
		_processing_in(child, found)


func _give_back(nodes: Array) -> void:
	for item: Variant in nodes:
		if is_instance_valid(item):
			(item as Node).set_process(true)


## With everything selected: the pieces of a selection's handlers, and of
## the page's state the web build writes twice a second, each timed alone.
func _sections(row: Dictionary) -> void:
	var shell: Node = _main.get("_shell")
	var assemblies: Assemblies = shell.get("assemblies") if shell != null else null
	var outline: SelectionOutline = _main.get("_outline")
	var parts: Dictionary = {
		"outline.show_selection": func() -> void: outline.show_selection(_builder.selection),
		"main._tell_bin_selection": func() -> void: _main.call("_tell_bin_selection"),
		"world.drawn_as": func() -> void: _world.drawn_as(_builder.selection),
		"page: assemblies.parts_by_path": func() -> void:
			if assemblies != null:
				assemblies.parts_by_path(),
		"page: assemblies.own_bounds": func() -> void:
			if assemblies != null:
				assemblies.own_bounds(),
		"page: builder.joint_sites": func() -> void: _builder.joint_sites(),
		"page: main._part_ids_now": func() -> void: _main.call("_part_ids_now"),
		"page: steps.page_state": func() -> void: _steps.page_state(),
		"page: Working.page_state": func() -> void: Working.page_state(),
		"main._model_bounds": func() -> void: _main.call("_model_bounds"),
		"world.model_bounds": func() -> void: _world.model_bounds(),
		"world._flush (all dirty)": func() -> void: _world._flush(),
	}
	var out: Dictionary = {}
	for name: String in parts:
		var t0: int = Time.get_ticks_usec()
		(parts[name] as Callable).call()
		var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		out[name] = snappedf(ms, 0.01)
		print("        section %8.2f ms  %s" % [ms, name])
	row["sections"] = out
	await _quiet()


## After the move: the pieces of what an edit of everything costs, each
## timed alone (Main._on_model_edited and the undo's own work).
func _edit_sections(row: Dictionary) -> void:
	var shell: Node = _main.get("_shell")
	var assemblies: Assemblies = shell.get("assemblies") if shell != null else null
	var step: Dictionary = _builder.last_step()
	var parts: Dictionary = {
		"builder.touched_groups": func() -> void: _builder.touched_groups(step),
		"assemblies.copies_follow": func() -> void:
			if assemblies != null:
				assemblies.copies_follow(step),
		"assemblies.paths": func() -> void:
			if assemblies != null:
				assemblies.paths(),
		"assemblies.tree": func() -> void:
			if assemblies != null:
				assemblies.tree(),
		"main._model_bounds": func() -> void: _main.call("_model_bounds"),
		"builder._living_selection": func() -> void: _builder._living_selection(),
		# An undo's work a part at a time, on everything selected, each piece
		# alone: where each part's cover is worked out, the lattice let go of
		# and taken again, and the world told (in place: nothing moves).
		"undo piece: builder.boxes_for": func() -> void:
			for brick_id: int in _builder.selection:
				var brick: BrickWorld.Brick = _world.get_brick(brick_id)
				if brick != null:
					_builder.boxes_for(_builder.library.mesh_for(brick.part_id), brick.transform),
		"undo piece: lattice release and occupy": func() -> void:
			for brick_id: int in _builder.selection:
				var boxes: PackedInt32Array = _builder.lattice.boxes_of(brick_id)
				_builder.lattice.release(brick_id)
				_builder.lattice.occupy_boxes(brick_id, boxes),
		"undo piece: world.move_brick": func() -> void:
			for brick_id: int in _builder.selection:
				var brick: BrickWorld.Brick = _world.get_brick(brick_id)
				if brick != null:
					_world.move_brick(brick_id, brick.transform),
		"undo piece: world._flush": func() -> void: _world._flush(),
		"lattice piece: _bound_of": func() -> void:
			for brick_id: int in _builder.selection:
				BrickLattice._bound_of(_builder.lattice.boxes_of(brick_id)),
		"lattice piece: _rows_of": func() -> void:
			for brick_id: int in _builder.selection:
				var boxes: PackedInt32Array = _builder.lattice.boxes_of(brick_id)
				if boxes.size() > BrickLattice.ROWS_FROM * 6:
					BrickLattice._rows_of(boxes, BrickLattice._bound_of(boxes)),
		"lattice piece: _near": func() -> void:
			for brick_id: int in _builder.selection:
				_builder.lattice._near(_builder.lattice.boxes_of(brick_id)),
		"lattice piece: release alone, then occupy alone": func() -> void:
			var kept: Dictionary = {}
			var t0: int = Time.get_ticks_usec()
			for brick_id: int in _builder.selection:
				kept[brick_id] = _builder.lattice.boxes_of(brick_id)
				_builder.lattice.release(brick_id)
			var t1: int = Time.get_ticks_usec()
			var met: int = 0
			for brick_id: int in kept:
				if _builder.lattice.collides_boxes(kept[brick_id]):
					met += 1
			var t2: int = Time.get_ticks_usec()
			for brick_id: int in kept:
				_builder.lattice.occupy_boxes(brick_id, kept[brick_id])
			var t3: int = Time.get_ticks_usec()
			var boxes: int = 0
			for brick_id: int in kept:
				boxes += (kept[brick_id] as PackedInt32Array).size() / 6
			print("        release %.1f ms, collides_boxes %.1f ms (%d met), occupy %.1f ms; %d boxes"
				% [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, met, (t3 - t2) / 1000.0, boxes]),
	}
	var out: Dictionary = {}
	for name: String in parts:
		var t0: int = Time.get_ticks_usec()
		(parts[name] as Callable).call()
		var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		out[name] = snappedf(ms, 0.01)
		print("        section %8.2f ms  %s" % [ms, name])
	if assemblies != null:
		print("        %d assembly paths" % assemblies.paths().size())
		var t0: int = Time.get_ticks_usec()
		var unlike: Array = assemblies.unlike_copies(_builder.touched_groups(step))
		print("        %d pairs of copies not alike after the move (%.1f ms to find)"
			% [unlike.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	print("        the move's undo step: %d changes for %d selected"
		% [_builder.next_change_size(), _builder.selection.size()])
	var t1: int = Time.get_ticks_usec()
	_builder.move_selection(Vector3i(10, 0, 0))
	var t2: int = Time.get_ticks_usec()
	_builder.move_selection(Vector3i(-10, 0, 0))
	print("        builder.move_selection alone: %.1f ms, and back %.1f ms"
		% [(t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
	# The undo and redo of that, the builder's own work, then the world's
	# drawing of it, then Main's after an edit.
	var t3: int = Time.get_ticks_usec()
	_builder.undo()
	var t4: int = Time.get_ticks_usec()
	_world._flush()
	var t5: int = Time.get_ticks_usec()
	_main.call("_on_model_edited")
	var t6: int = Time.get_ticks_usec()
	_builder.redo()
	var t7: int = Time.get_ticks_usec()
	print("        builder.undo alone %.1f ms, world._flush %.1f ms, main._on_model_edited %.1f ms;"
		% [(t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0]
		+ " builder.redo alone %.1f ms" % ((t7 - t6) / 1000.0))
	row["edit_sections"] = out
	await _quiet()


# -- input, as a person makes it ------------------------------------------


func _press(which: int, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which as MouseButton
	event.pressed = down
	if down:
		event.button_mask = MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT \
			else MOUSE_BUTTON_MASK_LEFT
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)


func _move(at: Vector2, by: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = by
	event.button_mask = mask
	Input.parse_input_event(event)


func _key(code: Key, command: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.shift_pressed = shift
		event.meta_pressed = command and OS.get_name() == "macOS"
		Input.parse_input_event(event)
