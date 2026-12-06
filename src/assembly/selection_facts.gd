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
## moves; the measure, the corner the group is placed by and the sub-assembly
## all its parts share are worked out the first time one is asked.
##
## Main thread only: kept in a static, as the frame's panels read it.
class_name SelectionFacts
extends RefCounted

## The selected parts on the model, in the selection's order.
var bricks: Array[BrickWorld.Brick] = []
## Part number -> how many of it.
var kinds: Dictionary = {}
## Colour code -> how many in it, in the order they were first met.
var colours: Dictionary = {}

var _library: PartLibrary
var _size: ModelSize = null
var _corner: Variant = null
var _shared: Variant = null

static var _kept: SelectionFacts = null
static var _kept_key: Array = []


## The facts of [param builder]'s selection on [param world]: the same
## object until the selection changes (Builder.selection_revision), the
## model does (any edit, paint and the hand included, or a clear), or the
## history moves (a sub-assembly made changes what its parts share).
static func of(builder: Builder, world: BrickWorld, library: PartLibrary) -> SelectionFacts:
	var key: Array = [builder.get_instance_id(), builder.selection_revision, builder.selection.size(),
		builder.history_depth(), world.get_instance_id(), world.revision, world.generation(),
		library.get_instance_id() if library != null else 0]
	if _kept != null and key == _kept_key:
		return _kept
	var facts := SelectionFacts.new()
	facts._library = library
	for brick_id: int in builder.selection:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null:
			continue
		facts.bricks.append(brick)
		facts.kinds[brick.part_id] = int(facts.kinds.get(brick.part_id, 0)) + 1
		facts.colours[brick.color_code] = int(facts.colours.get(brick.color_code, 0)) + 1
	_kept = facts
	_kept_key = key
	return facts


## The selection measured as the status bar and Properties say it
## (ModelSize.of_bricks).
func size() -> ModelSize:
	if _size == null:
		_size = ModelSize.of_bricks(bricks, _library)
	return _size


## Round every part's shape where it stands (each part's mesh's box, turned
## with it): the corner Properties types a group's place from. Each part
## number's mesh looked up once, not once a part.
func corner_box() -> AABB:
	if _corner != null:
		return _corner
	var bounds_of: Dictionary = {}
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in bricks:
		var bounds: Variant = bounds_of.get(brick.part_id, false)
		if bounds is bool:
			var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id) if _library != null else null
			bounds = mesh.bounds if mesh != null else null
			bounds_of[brick.part_id] = bounds
		if bounds == null:
			continue
		var here: AABB = (brick.transform * (bounds as AABB)).abs()
		box = here if first else box.merge(here)
		first = false
	_corner = box
	return box


## The innermost sub-assembly every part is in, "" if none: each path a part
## stands at weighed once, not each part's path split.
func shared_path() -> String:
	if _shared != null:
		return _shared
	var shared := PackedStringArray()
	var started: bool = false
	var seen: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		var path: String = Assemblies.path_of(brick)
		if seen.has(path):
			continue
		seen[path] = true
		var own: PackedStringArray = Assemblies.segments(path)
		if not started:
			shared = own
			started = true
			continue
		var same: int = 0
		while same < mini(shared.size(), own.size()) and shared[same] == own[same]:
			same += 1
		shared = shared.slice(0, same)
		if shared.is_empty():
			break
	_shared = "/".join(shared)
	return _shared
