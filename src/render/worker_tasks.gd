## Work on the engine's worker threads, let go of before the app is gone.
##
## The engine keeps a task, and the GDScript function it runs with all it
## captured, until somebody waits for it. Work waited for over frames, so the
## page keeps drawing, was not when the app quit in between: a model of 600
## parts or more is weighed on a worker after every change (Main._weigh), and
## quitting while that ran left its task to the engine, which freed it after
## GDScript had gone and dumped core on the way out (SIGSEGV, then SIGABRT):
## after every big file opened just before quitting, and whatever the app had
## left to do as it closed went with it (2026-10-16).
##
## So the app's tasks start and end here, and any still out when the scene
## tree goes (the window closed, File, Quit, Ctrl+Q, any quit()) are waited
## for then, while their scripts can still be freed. One still running is
## waited for to its end, as the engine waits for it anyway. What a task
## reads must outlive it: a node that frees what its task uses lets the task
## end first (BrickifyDialog._exit_tree).
##
## Six more were added to the engine straight, each waited for over frames:
## the booklet's pictures and its PDF, a model read as it opens, a set's
## booklet in the bin, a file's flexible parts and the parts it carries. One
## out as the app quit dumped core the same way, every time (a model read on
## a worker, quit_probe's reading, 5 of 5 on pre261, 2026-11-06). Every task
## the app sets going comes here now, the groups too. So does a thread of the
## app's own ([method start]), for work that waits on something outside the
## engine: the updater's, hashing a download, quit under it the same way
## (quit_probe's updating, 5 of 5).
##
##   var task: int = WorkerTasks.add(func() -> void: ..., false, "weigh the model")
##   while not WorkerThreadPool.is_task_completed(task):
##       await get_tree().process_frame
##   WorkerTasks.collect(task)
class_name WorkerTasks
extends RefCounted

## Tasks added and not collected yet: id -> true.
static var _out: Dictionary = {}
## Group tasks ([method add_group]) the same: their ids are numbered apart.
static var _groups: Dictionary = {}
## Threads [method start] made and [method finish] has not waited for:
## Thread -> true.
static var _threads: Dictionary = {}
static var _lock := Mutex.new()
static var _watching: bool = false
## Kinds of work [method first_here] has run: kind -> true.
static var _run_here: Dictionary = {}
static var _first_lock := Mutex.new()
## Tasks [method let_go] set going, collected once done: main thread only.
static var _letting_go: Array[int] = []


## Run [param work] here and now, on this thread, if nothing of [param kind]
## has run yet in this run of the app, and say whether it did. Work that is
## about to run on several workers at once asks first, and starts the rest
## on workers after.
##
## The engine crashes when two threads run a GDScript operator for its first
## time at once. Godot 4.7.2 keeps, in the function's own bytecode, what an
## operator on a value of no fixed type turned out to take (an untyped
## Array's element, an object compared with null), and writes it there the
## first time the operator runs: the operand types first, the function that
## does it last (modules/gdscript/gdscript_vm.cpp:805-809). A thread at the
## same operator in between reads the types, takes the function, finds
## nothing and calls address 0. The app was gone the moment it started with
## parts kept from files (CustomParts.load_all), every worker building one
## at the same line of PartForge at once; the worker's GDScript backtrace
## ended at the operator, its C++ one at the signal, and the crash handler,
## running on the worker, said the root node cannot be told from it
## (crashfind, 2026-10-17). An operator that has run once on one thread is
## never written again, so what this runs first is safe on any number after.
static func first_here(kind: String, work: Callable) -> bool:
	_first_lock.lock()
	var first: bool = not _run_here.has(kind)
	if first:
		# Held while it runs: a second thread asking waits until it is done.
		work.call()
		_run_here[kind] = true
	_first_lock.unlock()
	return first


## [method WorkerThreadPool.add_task], kept until [method collect].
static func add(work: Callable, high_priority: bool = false, description: String = "") -> int:
	# With no threads the pool runs the task here and now: its time is this
	# frame's (FrameLaps).
	var began: int = Time.get_ticks_usec()
	var task: int = WorkerThreadPool.add_task(work, high_priority, description)
	if OS.has_feature("nothreads"):
		FrameLaps.add(StringName("task " + description), began)
	_lock.lock()
	_out[task] = true
	_lock.unlock()
	_watch()
	return task


## [method WorkerThreadPool.add_group_task], kept until [method collect_group].
static func add_group(work: Callable, elements: int, tasks_needed: int = -1,
		high_priority: bool = false, description: String = "") -> int:
	var began: int = Time.get_ticks_usec()
	var group: int = WorkerThreadPool.add_group_task(work, elements, tasks_needed, high_priority,
		description)
	if OS.has_feature("nothreads"):
		FrameLaps.add(StringName("task " + description), began)
	_lock.lock()
	_groups[group] = true
	_lock.unlock()
	_watch()
	return group


## [param work] on a thread of its own, kept until [method finish]: work
## that waits on something outside the engine (a process's answer, a file
## hashed), which would hold one of the pool's workers that long.
static func start(work: Callable) -> Thread:
	var thread := Thread.new()
	thread.start(work)
	_lock.lock()
	_threads[thread] = true
	_lock.unlock()
	_watch()
	return thread


## Wait for [param thread] ([method start]'s) to end: what its work returned.
static func finish(thread: Thread) -> Variant:
	_lock.lock()
	_threads.erase(thread)
	_lock.unlock()
	return thread.wait_to_finish()


## [param work] run on a worker and waited for a frame at a time, so the
## window draws and a session's call can become a job meanwhile (ToolJobs):
## what it returns. Here and now where there are no threads. Given
## [param reading], the version of the library the work reads
## (PartLibrary.begin_reading, taken by the caller, whose work reads that and
## never the library itself): bound to the worker's thread while it runs
## (PartLibrary.here, for an Assistant or Grab the work reads through) and
## ended once the work is done. Given the library itself, a version of it is
## taken and bound here. A coroutine:
##
##   var said: String = await WorkerTasks.awaited(func() -> Variant: return ..., "sketch a part")
static func awaited(work: Callable, description: String, reading: PartLibrary = null) -> Variant:
	if reading != null and reading.live() == reading:
		reading = reading.begin_reading()
	if OS.has_feature("nothreads"):
		var began: int = Time.get_ticks_usec()
		var here: Variant = work.call()
		FrameLaps.add(StringName("task " + description), began)
		if reading != null:
			reading.end_reading()
		return here
	var out: Array = [null]
	var bound: Callable = PartLibrary.bind(reading, work) if reading != null else work
	var task: int = add(func() -> void: out[0] = bound.call(), false, description)
	if reading != null:
		reading.reading_in(task)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	collect(task)
	if reading != null:
		reading.end_reading(task)
	return out[0]


## Wait for [param task] to end, and let the engine let go of it. Nothing
## when it has been already.
static func collect(task: int) -> void:
	_lock.lock()
	var out: bool = _out.erase(task)
	_lock.unlock()
	if out:
		WorkerThreadPool.wait_for_task_completion(task)


## Wait for group [param group] to end, and let the engine let go of it.
## Nothing when it has been already.
static func collect_group(group: int) -> void:
	_lock.lock()
	var out: bool = _groups.erase(group)
	_lock.unlock()
	if out:
		WorkerThreadPool.wait_for_group_task_completion(group)


## The last references to [param things] let go of on a worker, and those
## of them that are not RefCounted freed there: copies of a model read on a
## worker and the reading they replace (GrabDrag) were 40 to 75 ms of the
## frame Orthanc's 10,119 parts were let go of in, on the main thread
## (simple3, 2026-11-27). The caller keeps no other reference to them, nor
## to [param things], which is emptied. Here and now where there are no
## threads, or on a thread of the app's own.
static func let_go(things: Array) -> void:
	if OS.has_feature("nothreads") or OS.get_thread_caller_id() != OS.get_main_thread_id():
		WorkerTasks._free_all(things)
		return
	var done: Array[int] = []
	for task: int in _letting_go:
		if WorkerThreadPool.is_task_completed(task):
			done.append(task)
	for task: int in done:
		_letting_go.erase(task)
		collect(task)
	_letting_go.append(add(WorkerTasks._free_all.bind(things), false, "let go of a copy"))


## [method let_go]'s work.
static func _free_all(things: Array) -> void:
	for thing: Variant in things:
		if thing is Object and is_instance_valid(thing) and not (thing is RefCounted):
			(thing as Object).free()
	things.clear()


## Every task, group and thread not collected yet, collected.
static func collect_all() -> void:
	_lock.lock()
	var tasks: Array = _out.keys()
	var groups: Array = _groups.keys()
	var threads: Array = _threads.keys()
	_lock.unlock()
	_letting_go.clear()
	for task: int in tasks:
		collect(task)
	for group: int in groups:
		collect_group(group)
	for thread: Thread in threads:
		finish(thread)


## How many tasks, groups and threads are out.
static func out() -> int:
	_lock.lock()
	var count: int = _out.size() + _groups.size() + _threads.size()
	_lock.unlock()
	return count


## Work on a worker told to end early from the main thread, as a reader of
## the library is when something it reads must be written
## (PartLibrary.reading_in's stop): the work asks [method asked] between its
## pieces and as it goes, and its answer is not kept. Under a lock, as a flag
## a worker polls must be (race244).
class Stop:
	extends RefCounted
	var _asked: bool = false
	var _lock := Mutex.new()

	func ask() -> void:
		_lock.lock()
		_asked = true
		_lock.unlock()

	func asked() -> bool:
		_lock.lock()
		var said: bool = _asked
		_lock.unlock()
		return said


## As the tree goes, before anything in it is freed.
static func _watch() -> void:
	if _watching or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.root.tree_exiting.connect(WorkerTasks.collect_all)
	_watching = true
