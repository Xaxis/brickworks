## What the panels say of the selection, worked out once a change and read
## by each of them (bigframes, APP_UX13 unit 9).
##
## Ctrl-A on Orthanc held one frame 223 ms headless (542 ms in the window at
## load 64), and most of it was the same walk of its 10,101 parts made again
## and again: Properties and the bin's own Properties each looked every part
## up, counted its kinds and colours and measured the selection; the bin
## looked each up again to count kinds and colours for its swatches; and the
## status bar, the frame after, looked each up and measured it once more
## (bigframes_probe). Each panel now asks [method of], which walks the parts
## once and keeps the answer until the selection, the model or the history
## moves.
##
## And never on the frame of the select (perfbulk, NEXTGEN point 1: every
## frame under 16 ms). Past [constant AT_ONCE] parts the walk is made a slice
## a frame from the next ([method is_whole] false until then, [method
## when_whole] told once it is done): the count is known at once, and a panel
## shows that much and the rest when it is whole. One walk works out everything the panels
## read (the parts, their kinds and colours, the measure, the corner the group
## is placed by and the sub-assembly they all share), so the frame it ends in
## walks nothing again. Up to 2026-12-06 one walk counted and three more
## measured, in the frame Properties first asked: 32 to 43 ms of Ctrl-A's
## frame on 10218-1 (perfmap). A caller that must have the facts now (a
## command run on the selection) has them: every reader of a measure finishes
## the walk first ([method size], [method corner_box], [method shared_path]).
##
## Main thread only: kept in a static, as the frame's panels read it.
class_name SelectionFacts
extends RefCounted

## The most parts worked out in the frame the facts are first asked.
const AT_ONCE := 300

## How many parts are selected: known at once.
var count: int = 0
## The selected parts on the model, in the selection's order.
var bricks: Array[BrickWorld.Brick] = []
## Part number -> how many of it.
var kinds: Dictionary = {}
## Colour code -> how many in it, in the order they were first met.
var colours: Dictionary = {}

var _library: PartLibrary
var _world: BrickWorld
var _ids: Array = []
## How far the walk has come along [member _ids].
var _next: int = 0
var _size: ModelSize.Tally = null
var _measured: ModelSize = null
## The corner box so far, and each part number's mesh's box (false for not
## looked up yet).
var _corner := AABB()
var _cornered: bool = false
var _bounds_of: Dictionary = {}
## The path every part is in so far, and each path met.
var _shared := PackedStringArray()
var _shared_started: bool = false
var _paths_seen: Dictionary = {}
## The first frame the walk over frames takes a slice in.
var _from_frame: int = 0

static var _kept: SelectionFacts = null
static var _kept_key: Array = []
## A walk of [member _kept] going on over frames ([method _walk_kept]).
static var _walking: bool = false

## Who is told when the kept facts are whole ([method when_whole]), kept on
## the app's tree (TreeKept): a static's list would keep a lambda past the
## scripts, and that corrupts the heap at quit.
class Waiting:
	var calls: Array[Callable] = []


static func _waiting() -> Array[Callable]:
	return (TreeKept.one(&"selection_facts_waiting", Waiting) as Waiting).calls


## The facts of [param builder]'s selection on [param world]: the same
## object until the selection changes (Builder.selection_revision), the
## model does (any edit, paint and the hand included, or a clear), or the
## history moves (a sub-assembly made changes what its parts share). Worked
## out now when there are at most [constant AT_ONCE] parts, else a slice a
## frame from the next frame on ([method is_whole]).
static func of(builder: Builder, world: BrickWorld, library: PartLibrary) -> SelectionFacts:
	var key: Array = [builder.get_instance_id(), builder.selection_revision, builder.selection.size(),
		builder.history_depth(), world.get_instance_id(), world.revision, world.generation(),
		library.get_instance_id() if library != null else 0]
	if _kept != null and key == _kept_key:
		return _kept
	var facts := SelectionFacts.new()
	facts._library = library
	facts._world = world
	facts._ids = builder.selection.keys()
	facts.count = facts._ids.size()
	facts._size = ModelSize.Tally.new(library)
	_kept = facts
	_kept_key = key
	if facts.count <= AT_ONCE:
		facts._walk(facts.count)
	else:
		facts._from_frame = Engine.get_process_frames() + 2
		_walk_kept()
	return facts


## [param call] called once, at the end of a frame, when the facts of the
## latest selection and model are whole: whichever facts those are by then.
## A panel that showed a big selection's count asks it, and then asks
## [method of] again. Never one facts object's own word: facts the
## selection or the model moved on from before they were whole are walked
## no further and never would say so, and the status line's size, blank
## until they did, stayed blank for good after Ctrl-A on Orthanc, nothing
## selected and the app quiet (bulkrev F1, 2026-12-06).
static func when_whole(call: Callable) -> void:
	var waiting: Array[Callable] = _waiting()
	if not waiting.has(call):
		waiting.append(call)
	if _kept == null or _kept.is_whole():
		_tell_waiting()


## Everyone waiting told, at the end of the frame, once.
static func _tell_waiting() -> void:
	var waiting: Array[Callable] = _waiting()
	var told: Array[Callable] = waiting.duplicate()
	waiting.clear()
	for call: Callable in told:
		if call.is_valid():
			call.call_deferred()


## Whether every part has been worked out.
func is_whole() -> bool:
	return _next >= _ids.size()


## The walk to its end now, in this frame.
func finish() -> SelectionFacts:
	if not is_whole():
		_walk(_ids.size())
	return self


## The selection measured as the status bar and Properties say it
## (ModelSize.of_bricks).
func size() -> ModelSize:
	finish()
	if _measured == null:
		_measured = _size.result()
	return _measured


## Round every part's shape where it stands (each part's mesh's box, turned
## with it): the corner Properties types a group's place from. Each part
## number's mesh looked up once, not once a part.
func corner_box() -> AABB:
	finish()
	return _corner


## The innermost sub-assembly every part is in, "" if none: each path a part
## stands at weighed once, not each part's path split.
func shared_path() -> String:
	finish()
	return "/".join(_shared)


## The facts kept worked out a slice a frame from the next frame on, until
## whole; facts the selection or the model moved on from are left, the walk
## going on with the new ones. Static, holding the facts it walks: a walk
## awaiting a frame holds nothing, and facts no panel kept were freed under it.
static func _walk_kept() -> void:
	if _walking:
		return
	_walking = true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while _kept != null and not _kept.is_whole():
		# Frames at full rate until it is whole, as other work over frames.
		IdleDraw.keep_awake()
		await tree.process_frame
		var facts: SelectionFacts = _kept
		if facts == null or facts.is_whole():
			continue
		# Not in the frame after the select, which outlines it
		# (SelectionOutline.LATER_FROM): from the one after that.
		if Engine.get_process_frames() < facts._from_frame:
			continue
		# Light work, beside the person's own (FramePace.light).
		var pace: FramePace = FramePace.light()
		while not facts.is_whole() and not pace.due():
			facts._walk(mini(facts._next + 64, facts._ids.size()))
	_walking = false


## The parts from [member _next] up to [param until] worked out: each looked
## up, counted, measured and placed in the tree.
func _walk(until: int) -> void:
	var from: int = bricks.size()
	for n: int in range(_next, until):
		var brick: BrickWorld.Brick = _world.get_brick(int(_ids[n]))
		if brick == null:
			continue
		bricks.append(brick)
		kinds[brick.part_id] = int(kinds.get(brick.part_id, 0)) + 1
		colours[brick.color_code] = int(colours.get(brick.color_code, 0)) + 1
		var bounds: Variant = _bounds_of.get(brick.part_id, false)
		if bounds is bool:
			var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id) if _library != null else null
			bounds = mesh.bounds if mesh != null else null
			_bounds_of[brick.part_id] = bounds
		if bounds != null:
			var here: AABB = (brick.transform * (bounds as AABB)).abs()
			_corner = _corner.merge(here) if _cornered else here
			_cornered = true
		var path: String = Assemblies.path_of(brick)
		if not _paths_seen.has(path):
			_paths_seen[path] = true
			_share(Assemblies.segments(path))
	_next = maxi(_next, until)
	_size.add_many(bricks, from, bricks.size())
	# Whole after a walk over frames, one finished by a reader before it, or
	# a small selection's made since: said at the frame's end, to whoever
	# showed a count meanwhile. Facts moved on from are not the latest: they
	# tell nobody.
	if self == _kept and is_whole() and not _waiting().is_empty():
		_tell_waiting()


## [param own] a part's path's segments, the path all share cut to it.
func _share(own: PackedStringArray) -> void:
	if not _shared_started:
		_shared = own
		_shared_started = true
		return
	if _shared.is_empty():
		return
	var same: int = 0
	while same < mini(_shared.size(), own.size()) and _shared[same] == own[same]:
		same += 1
	_shared = _shared.slice(0, same)
