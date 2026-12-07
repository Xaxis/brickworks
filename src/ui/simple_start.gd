## Simple's empty plate and what it offers there (docs/SIMPLE_MORE.md, rungs 9
## and 10): a picture of the person's own made into bricks, and, with their
## own assistant connected, what they describe built for them. SimpleLayer
## draws the offers and the field; this holds the two runs, which outlive a
## change of language or size (the layer makes its controls again then).
##
##   Start from a picture   the device's own picture chooser (PickImage: the
##                          camera roll on a phone, a file chooser on a
##                          computer); the picture read and planned off the
##                          main thread as Full's mosaic plans one (Mosaic),
##                          with Simple's defaults and no settings shown: 32
##                          studs along its long side, its short side to the
##                          nearest 8, cut to fit from the middle, each run of
##                          a colour in the largest plate it fills, no
##                          blending. The plate grows to the picture, and the
##                          plates go down on it a slice a frame, as parts of
##                          the model's top, so Simple's tray, colours, Turn,
##                          Copy and Delete act on every one. One step of the
##                          history: the plates and the plate's size together.
##   Describe it            the words sent through the AI designer's own path
##                          (ChatPanel.ask_design: the person's key, another
##                          AI's, or their own Claude Code or Copilot here),
##                          never as three sketches to choose from, which
##                          Simple has nowhere to show; its progress on
##                          Simple's line, Stop the run's own Stop, and what
##                          it built kept as one step of the history.
class_name SimpleStart
extends Node

## Studs along a picture's long side, and least along its short side.
const LONG_SIDE := 32
const LEAST_SIDE := 16
## Letters a description may have: more is refused with words, never cut.
const MOST_LETTERS := 500

## A run began or ended: the layer shows and places its offers again.
signal changed

var app: Node
## The layer that offers these (SimpleLayer), told when a run lands.
var layer: Control

## What is under way: "" nothing, "reading" a picture read and planned,
## "laying" its plates put down, "designing" the assistant at work.
var state: String = ""
## The words typed in Describe it, kept while its field is shut.
var draft: String = ""
## What Simple's line says while a run goes.
var said: String = ""
## What a check reads: runs begun, landed, stopped and refused.
var counts: Dictionary = {"pictures": 0, "laid": 0, "designs": 0, "designed": 0, "stopped": 0,
	"refused": 0}
## The last picture laid: its plates, its studs, the step's depth.
var last_laid: Dictionary = {}
## How the last design ended, as its run said ("" while none has).
var last_design: String = ""

var _picker: PickImage
## Bumped as a run begins: what comes back for an older one is let go of.
var _run: int = 0
## The history's depth and the model's generation as a design began.
var _design_depth: int = -1
var _design_gen: int = -1
## Whether a design may be asked, read at most once a second: the provider's
## choice is read off the disk.
var _ready_at: int = 0
var _ready_was: bool = false


## Whether the plate is empty: no part of the model on it, only the plate
## (the scenery). The example car of a first visit is parts, so it is not:
## Simple's own untouched-car rule takes it away first (ModelStore). Never in
## a model read only, nor while one is being laid.
func plate_empty() -> bool:
	var world: BrickWorld = DocumentManager.active_doc(app).world if app != null else null
	var store: ModelStore = DocumentManager.active_doc(app).store if app != null else null
	if world == null or store == null or store.read_only or store.laying:
		return false
	return world.brick_count() - store.scenery.size() <= 0


## Whether the person's own assistant is there to build what they describe,
## as the assistant's panel asks before it sends (ChatPanel._why_not): the
## assistant shown, and another AI chosen in Settings, AI and ready, or their
## own Claude Code or Copilot chosen, or a key of their own. Claude connected
## to the tab from outside is not: it is asked in its own chat.
func describe_ready() -> bool:
	var now: int = Time.get_ticks_msec()
	if now < _ready_at:
		return _ready_was
	_ready_at = now + 1000
	_ready_was = _ready_now()
	return _ready_was


func _ready_now() -> bool:
	if not ShellPrefs.assistant_shown():
		return false
	if ProviderSettings.who() == ProviderSettings.WHO_KEY:
		return ProviderSettings.not_ready().is_empty()
	var chat: Node = app.get("_chat_made") if app != null else null
	if chat != null and bool(chat.call("designing_locally")):
		return true
	return OwnKey.has_key()


## Whether a run is under way.
func busy() -> bool:
	return not state.is_empty()


# -- Start from a picture ----------------------------------------------------------


## The device's picture chooser, straight from the press: a browser opens
## one only while a real press is still being handled.
func choose_picture() -> void:
	if _picker == null:
		_picker = PickImage.new()
		_picker.undecoded = true
		add_child(_picker)
		_picker.chosen.connect(take_picture)
		# The chooser shut with no picture is the person's choice: nothing said.
		_picker.failed.connect(func(why: String) -> void:
			if why != "no picture chosen":
				_refused(atr(why.substr(0, 1).to_upper() + why.substr(1))))
	_picker.ask()


## A picture's bytes as the chooser gives them: read and planned off the
## main thread, then laid on the plate.
func take_picture(bytes: PackedByteArray, hint: String = "") -> void:
	if busy():
		return
	if not plate_empty():
		_refused(atr("The plate has parts on it now: the picture was not laid"))
		return
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var library: PartLibrary = app.get("_library")
	_run += 1
	var mine: int = _run
	var generation: int = world.generation()
	# Laid as the intent that asked for it, past its waits (Builder.carry).
	var by: Builder.Intent = Builder.carry()
	state = "reading"
	said = atr("Reading the picture…")
	counts["pictures"] = int(counts["pictures"]) + 1
	changed.emit()
	var given: PackedByteArray = bytes
	var plan: Dictionary = await WorkerTasks.awaited(func() -> Variant:
		return SimpleStart.plan(given, hint, library), "plan a picture in plates", library)
	if mine != _run:
		return
	if world.generation() != generation:
		_ended("")
		return
	if plan.has("error"):
		_ended("")
		_refused(atr(str(plan["error"])))
		return
	await Builder.by_wait(by, _lay.bind(plan["laid"], mine, generation))
	# Refused before it began (another model opened since it was asked).
	if state == "reading" and mine == _run:
		_ended("")


## [param bytes] read as a picture and laid out in plates as Simple lays one:
## the picture cut from its middle to [method studs_for] its size, then made
## a mosaic of that many studs (Mosaic.make), each run of a colour in the
## largest plate it fills, no blending. {"laid": Mosaic.Laid} or {"error"}.
static func plan(bytes: PackedByteArray, hint: String, library: PartLibrary) -> Dictionary:
	if bytes.is_empty():
		return {"error": "Could not read that file"}
	if bytes.size() > PickImage.MAX_BYTES:
		return {"error": "That picture is too large"}
	var image := Image.new()
	var read: bool = false
	for kind: String in [hint.to_lower(), "png", "jpg", "webp", "bmp"]:
		var error: int = ERR_FILE_UNRECOGNIZED
		match kind:
			"png": error = image.load_png_from_buffer(bytes)
			"jpg", "jpeg": error = image.load_jpg_from_buffer(bytes)
			"webp": error = image.load_webp_from_buffer(bytes)
			"bmp": error = image.load_bmp_from_buffer(bytes)
		if error == OK and not image.is_empty():
			read = true
			break
	if not read:
		return {"error": "That file is not a picture this can read"}
	var studs: Vector2i = studs_for(image.get_size())
	var cut: Image = image.get_region(Mosaic.crop_rect(image.get_size(), crop_for(image.get_size(), studs)))
	# Exactly the studs' shape, eight pixels a stud, so the mosaic is as many
	# studs down as the plate is deep.
	cut.resize(studs.x * 8, studs.y * 8, Image.INTERPOLATE_BILINEAR)
	var options := Mosaic.Options.new()
	options.across = studs.x
	options.dither = false
	options.mixed = true
	var laid: Mosaic.Laid = Mosaic.make(cut, options, library)
	if laid.plates.is_empty():
		return {"error": "Nothing in that picture to lay out"}
	return {"laid": laid}


## A picture of [param size] pixels in studs: [constant LONG_SIDE] along its
## long side, its short side to the nearest 8, [constant LEAST_SIDE] at least.
static func studs_for(size: Vector2i) -> Vector2i:
	var wide: float = float(maxi(size.x, 1))
	var tall: float = float(maxi(size.y, 1))
	if wide >= tall:
		return Vector2i(LONG_SIDE, clampi(snappedi(LONG_SIDE * tall / wide, 8), LEAST_SIDE, LONG_SIDE))
	return Vector2i(clampi(snappedi(LONG_SIDE * wide / tall, 8), LEAST_SIDE, LONG_SIDE), LONG_SIDE)


## The middle of a picture of [param size] in the shape of [param studs], as
## fractions of it.
static func crop_for(size: Vector2i, studs: Vector2i) -> Rect2:
	var want: float = float(studs.x) / float(maxi(studs.y, 1))
	var have: float = float(maxi(size.x, 1)) / float(maxi(size.y, 1))
	if have > want:
		var across: float = want / have
		return Rect2((1.0 - across) * 0.5, 0.0, across, 1.0)
	var down: float = have / want
	return Rect2(0.0, (1.0 - down) * 0.5, 1.0, down)


## The plates of [param laid] put down: the plate grown to the picture's
## size, then the plates on it a slice a frame, kept as one step with the
## plate's change.
func _lay(laid: Mosaic.Laid, mine: int, generation: int) -> void:
	# Each plate laid as the intent that asked for it (Builder.carry): in
	# another model opened meanwhile, none.
	var by: Builder.Intent = Builder.carry()
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var builder: Builder = DocumentManager.active_doc(app).builder
	var store: ModelStore = DocumentManager.active_doc(app).store
	var library: PartLibrary = app.get("_library")
	var floor: FloorLayer = app.get("_floor")
	state = "laying"
	said = atr("Laying it in plates…")
	changed.emit()
	# On the web the larger plates may be fetched first.
	await Mosaic.fetch(laid, library)
	if mine != _run:
		return
	if world.generation() != generation:
		_ended("")
		return
	if not plate_empty():
		_ended("")
		_refused(atr("The plate has parts on it now: the picture was not laid"))
		return
	var steps: Array = []
	var plate: ModelFloor = ModelFloor.make(ModelFloor.BASEPLATE, laid.across, laid.down,
		store.model_floor.colour if store.model_floor != null else 2)
	var floor_step: Dictionary = {}
	if floor != null and not plate.same_as(store.model_floor):
		floor_step = {"undo": "floor", "floor": floor.put(plate.whole_words())}
	var area: AABB = floor.area if floor != null else AABB()
	# The picture's top left on the plate's top left, its top row the far
	# side as the picture is seen from the front.
	var corner := Vector3(area.position.x, area.position.y, area.position.z)
	var at_origin: Dictionary = {}
	var ids := PackedInt64Array()
	var pace := FramePace.new(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	var depth: int = builder.history_depth()
	for one: Mosaic.Plate in _whole(laid, library):
		if pace.due():
			await pace.next()
			if world.generation() != generation:
				_ended("")
				return
			# An Undo, a key or a session's call between two slices: what was
			# laid taken back, so nothing falls between the step's halves.
			if builder.history_depth() != depth or mine != _run:
				_take_back(ids, floor_step)
				_ended("")
				_refused(atr("The plate has parts on it now: the picture was not laid"))
				return
		var part: Lbm.PartMesh = library.mesh_for(one.part)
		if part == null:
			continue
		var key: String = "%s %s" % [one.part, one.size]
		if not at_origin.has(key):
			var bare := Mosaic.Plate.new()
			bare.part = one.part
			bare.size = one.size
			at_origin[key] = Mosaic.transform_of(bare, part, builder)
		var origin: Transform3D = at_origin[key]
		var here := Transform3D(origin.basis, origin.origin + corner
			+ Vector3(one.x * BrickLattice.STUD, 0.0, one.z * BrickLattice.STUD))
		# Each plate says Brickify laid it (BrickWorld.Brick.maker): the model's
		# made_with is read from its parts. Said here, not by Builder.laid_as,
		# since the laying waits on frames between slices. Each in an edit, as
		# the intent that asked (refused in another model, null).
		var made: Variant = Builder.by(by, ModelDocument.edit_world.bind(world, "brickify",
			world.add_brick.bind(one.part, one.color_code, here, 0, "brickify")))
		var brick_id: int = made if made is int else 0
		if brick_id == 0:
			continue
		builder.register(brick_id, one.part, here)
		ids.append(brick_id)
	for brick_id: int in ids:
		steps.append({"undo": "remove", "brick": brick_id})
	# The parts taken off first, then the plate back to its size.
	if not floor_step.is_empty():
		steps.append(floor_step)
	Builder.on(by, builder.record.bind(steps, "started from a picture (%d plates)" % ids.size()))
	if app.has_method("_on_model_edited"):
		app.call("_on_model_edited")
	counts["laid"] = int(counts["laid"]) + 1
	last_laid = {"plates": ids.size(), "studs": [laid.across, laid.down],
		"depth": builder.history_depth(), "ids": ids}
	_ended(atr("Your picture in %d plates · Undo takes it back") % ids.size())


## A picture's plates laid so far taken off and the plate put back, kept as
## no step: as if it had never begun.
func _take_back(ids: PackedInt64Array, floor_step: Dictionary) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var floor: FloorLayer = app.get("_floor")
	for brick_id: int in ids:
		builder._apply({"undo": "remove", "brick": brick_id})
	if not floor_step.is_empty() and floor != null:
		floor.put(floor_step["floor"])


## The plates of [param laid], a larger one whose part is not to hand (on
## the web, one that did not come in time) as 1 x 1s, so the picture is whole
## either way (Mosaic.put_down's rule).
static func _whole(laid: Mosaic.Laid, library: PartLibrary) -> Array[Mosaic.Plate]:
	var out: Array[Mosaic.Plate] = []
	for one: Mosaic.Plate in laid.plates:
		if one.part == Mosaic.PIXEL_PART or library.mesh_for(one.part) != null:
			out.append(one)
			continue
		for dz: int in one.size.y:
			for dx: int in one.size.x:
				var single := Mosaic.Plate.new()
				single.part = Mosaic.PIXEL_PART
				single.color_code = one.color_code
				single.x = one.x + dx
				single.z = one.z + dz
				out.append(single)
	return out


# -- Describe it -------------------------------------------------------------------


## [param words] sent to the person's own assistant to build on the empty
## plate. "" when it went; else why not, in words, and nothing sent.
func describe(words: String) -> String:
	var tidy: String = tidy_words(words)
	if tidy.is_empty():
		return atr("Say what to build first")
	if tidy.length() > MOST_LETTERS:
		return atr("That is more than %d letters: say it shorter") % MOST_LETTERS
	if busy():
		return atr("Wait for this one to finish first")
	if not plate_empty():
		return atr("Describe it builds on an empty plate")
	_ready_at = 0
	if not describe_ready():
		return atr("Connect your own assistant in Full first")
	var chat: Node = app.get("_chat")
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	if chat == null or builder == null:
		return atr("The assistant is not here yet")
	# A new design on the empty plate, never a change to the last one's
	# conversation, whose model is gone.
	var assistant: Node = app.get("_assistant_made")
	if assistant != null and bool(assistant.call("has_conversation")):
		chat.call("new_chat")
	_design_depth = builder.history_depth()
	_design_gen = world.generation()
	var why: String = str(chat.call("ask_design", tidy))
	if not why.is_empty():
		_design_depth = -1
		return atr(why)
	_run += 1
	state = "designing"
	draft = ""
	last_design = ""
	said = atr("Building it")
	counts["designs"] = int(counts["designs"]) + 1
	changed.emit()
	return ""


## [param words] as they are sent: every kind of space one space, the
## invisible ones gone, no space at either end.
static func tidy_words(words: String) -> String:
	var out: String = words
	for code: int in [0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, 0x00AD]:
		out = out.replace(char(code), "")
	var spaces := RegEx.create_from_string("[\\s\\x{00A0}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}"
		+ "\\x{202F}\\x{205F}\\x{3000}]+")
	return spaces.sub(out, " ", true).strip_edges()


## Each frame while Simple is up: a design's progress on the line, and its
## end kept as one step.
func step() -> void:
	if state != "designing":
		return
	var chat: Node = app.get("_chat_made")
	if chat == null or not bool(chat.call("working")):
		_designed(chat)
		return
	var line: String = str(chat.call("run_line"))
	said = atr("Building it") + (" · " + atr(line) if not line.is_empty() else "")


## Stop the design under way, as its own Stop does in Full: the app's own
## puts back what was there; another's keeps what it built, one Undo.
func stop() -> void:
	if state != "designing":
		return
	var chat: Node = app.get("_chat_made")
	if chat != null and bool(chat.call("stop_run")):
		counts["stopped"] = int(counts["stopped"]) + 1
		said = atr("Stopping…")


func _designed(chat: Node) -> void:
	var builder: Builder = DocumentManager.active_doc(app).builder
	var world: BrickWorld = DocumentManager.active_doc(app).world
	var ended: Dictionary = chat.get("last_run") if chat != null else {}
	# Every step the run's own code kept, one Undo: a session's calls are a
	# step each (CommandSocket._one_step), the app's own loop one already.
	# The person's own steps meanwhile stay theirs.
	if world.generation() == _design_gen and _design_depth >= 0:
		var since: Array = (builder.steps_now()[0] as Array).slice(_design_depth)
		var who: Dictionary = {}
		for one: Dictionary in since:
			var by: String = Builder.whose(one)
			if not by.is_empty():
				who[by] = true
		for by: String in who:
			builder.fold_since(_design_depth, "built what was described", by)
	_design_depth = -1
	var summary: String = str(ended.get("summary", ""))
	var words: String
	if ended.is_empty():
		last_design = "not started"
		var why: String = str(chat.call("status_words")) if chat != null else ""
		words = atr("It did not start") + (": " + atr(why) if not why.is_empty() else "")
	elif summary == "cancelled":
		last_design = "stopped"
		words = atr("Stopped: the plate is as it was")
	elif summary == "stopped":
		last_design = "stopped"
		words = atr("Stopped · Undo takes back what it built")
	elif bool(ended.get("ok", false)):
		last_design = "built"
		counts["designed"] = int(counts["designed"]) + 1
		words = atr("Built · Undo takes it all back")
	else:
		last_design = "failed"
		words = atr("It did not finish") + (": " + summary.get_slice("\n", 0) if not summary.is_empty() else "")
	_ended(words)


# -- both ---------------------------------------------------------------------------


## A run over: said on the line, the view fitted to what it made.
func _ended(words: String) -> void:
	state = ""
	said = ""
	changed.emit()
	if layer != null and is_instance_valid(layer):
		layer.call("landed", words)


func _refused(words: String) -> void:
	counts["refused"] = int(counts["refused"]) + 1
	if layer != null and is_instance_valid(layer):
		layer.call("start_refused", words)


## A picture still being read let go of (a model opened, New): what comes
## back is dropped. One being laid ends by the model's generation; a design
## goes on, as it does in Full, and Stop stops it.
func let_go() -> void:
	if state == "reading":
		_run += 1
		state = ""
		said = ""
		changed.emit()
