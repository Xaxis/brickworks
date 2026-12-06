## One model: a file, or a new model. What a save writes and what undo touches
## belong to it: its parts ([member world]), its history, selection and lattice
## ([member builder]), and its title, its file and its autosave ([member store]).
## The tabs onto it (DocView) are the window's (DocumentManager.views): each
## holds its document, and a document holds none of them, so a closed one's
## last tab lets it go.
##
## Named so and not Document: the booklet keeps a Document of its own
## (Booklet.Document), and a global class of that name fails it to parse.
##
## The first step of documents and submodel tabs
## (bench/results/rethink-2026-12-06/docmodel.md, section 4): a window still
## holds one model, replaced in place as it always was, and this holds Main's
## BrickWorld, Builder and ModelStore for it. Nothing changes but who asks
## whom: what means "the model" asks the window's DocumentManager for the
## active one, so that once a window holds several, each finds its own.
##
## Its parts change through one door, [method edit] (step 3): the builder's
## verbs and every other writer of the model change it inside one, and a
## change made outside one, or by one planned in another model before a wait
## ([class Ticket]), trips a wire that names its call site ([method
## trip_outside]). Its world holds it while it stands (BrickWorld.document),
## which is how a change finds the edit it must be made in.
class_name ModelDocument
extends RefCounted

var world: BrickWorld
var builder: Builder
## Null until the window has made it (Main makes it with its panels).
var store: ModelStore
## Who it is, never reused: a new one each time the world is cleared for
## another model, and the one the work was when a start brings it back
## (ModelStore.doc_id). What a table about this model is keyed by, so that
## it dies with it. "" before the store is made.
var id: String:
	get:
		return store.doc_id if store != null else ""
## Up by one with each edit ([method edit]) that changed a part of it: what a
## plan made from the model can be told apart by, once one is refused for it.
var revision: int = 0

## Each change to a document's parts made outside its edit ([method edit]),
## or by an edit whose plan was made in another document ([class Ticket]),
## since the process began: the tripwire's count. Each is said as an error
## naming its call site in a debug build and a probe run (probe.sh fails a
## run that says one), and counted and warned of in a release build, where
## the change is made all the same: it lands as it always did.
static var tripped: int = 0
## ...of which made outside any edit, and with a plan from another document.
static var tripped_outside: int = 0
static var tripped_stale: int = 0
## What the last one said, with its call site: read by the probe that plants
## one ([member say_trips] off) to see it named the right line.
static var last_trip: String = ""
## Said out loud (push_error, in a debug build): off only for the probe that
## plants one on purpose to see it counted.
static var say_trips: bool = true
## Changes a probe's own code made to the window's model with no edit open, as
## a probe sets a model up (a frame of res://src/dev/ the change's caller):
## the probe stands in for the person there, and the tripwire is about the
## app's own code. Counted, never said.
static var probe_writes: int = 0
## Whether a probe's own change is excused so ([member probe_writes]): off
## only for the probe that plants one to see the wire trip on it.
static var excuse_probes: bool = true
## How many a release build warns of before it only counts them.
const RELEASE_WARNINGS := 5

const _OWN := "res://src/parts/model_document.gd"
const _WORLD := "res://src/render/brick_world.gd"
const _BUILDER := "res://src/assembly/builder.gd"


func _init(world_now: BrickWorld, builder_now: Builder, store_now: ModelStore = null) -> void:
	world = world_now
	builder = builder_now
	store = store_now
	# Its parts change only inside its edit from now (BrickWorld.document).
	if world != null:
		world.document = self


## What a plan is made in: the document, which model it holds (its id and its
## world's generation, each moved by an open, New and Clear) and where the
## code that took it stands. Taken before a wait, by code that changes the
## model after it from a plan made before it, and handed to [method edit]:
## when the document holds another model by then, the edit trips the wire.
class Ticket extends RefCounted:
	var doc: ModelDocument
	var id: String
	var generation: int
	var revision: int
	var site: String

	## Whether [param now] is still the model this was taken in.
	func holds(now: ModelDocument) -> bool:
		return now == doc and now.id == id and now.world.generation() == generation


## A [class Ticket] of the model this document holds now.
func ticket() -> Ticket:
	var taken := Ticket.new()
	taken.doc = self
	taken.id = id
	taken.generation = world.generation()
	taken.revision = revision
	taken.site = _site()
	return taken


## [param work] run as one edit of this document, by [param actor] (Builder
## .BY's: "" the person) and called [param label]: the one door its parts are
## changed through. What [param work] returns. Its world's parts may change
## only while one is open ([member BrickWorld.editing]); edits nest, and the
## outermost that changed a part moves [member revision]. [param work] runs to
## its end without waiting: a wait would leave the edit open to whatever runs
## meanwhile. [param planned] is the [class Ticket] the change was planned
## under, before a wait: one of another model trips the wire. It changes
## nothing of how the change is made: who it is kept as is [method Builder.by]'s
## to say, as before.
func edit(actor: String, label: String, work: Callable, planned: Ticket = null) -> Variant:
	if planned != null and not planned.holds(self):
		_trip_stale(planned, actor, label)
	var was: int = world.model_revision
	world.editing += 1
	var out: Variant = work.call()
	world.editing -= 1
	if world.editing == 0 and world.model_revision != was:
		revision += 1
	return out


## [param work] run as an edit of the document [param world] is the parts of
## ([method edit], by whoever the code running now names, [member Builder
## .acting]), or just run where it is no document's (a copy, a stage, a
## scratch world). What [param work] returns.
static func edit_world(world: BrickWorld, label: String, work: Callable, planned: Ticket = null) -> Variant:
	if world == null or world.document == null:
		return work.call()
	return world.document.edit(Builder.acting, label, work, planned)


## A [class Ticket] of the model [param world] holds, null where it is no
## document's.
static func ticket_of(world: BrickWorld) -> Ticket:
	return world.document.ticket() if world != null and world.document != null else null


## [param world]'s part [param brick_id] changed by [param op] with no edit of
## its document open (BrickWorld's mutators): the tripwire.
static func trip_outside(world: BrickWorld, op: String, brick_id: int) -> void:
	var site: String = _site()
	if excuse_probes and site.begins_with("res://src/dev/"):
		probe_writes += 1
		return
	tripped_outside += 1
	var doc_id: String = world.document.id if world.document != null else ""
	_trip("%s of part %d in document %s outside its edit (ModelDocument.edit), at %s"
		% [op, brick_id, doc_id.left(8), site if not site.is_empty() else "a call site a debug build names"])


func _trip_stale(planned: Ticket, actor: String, label: String) -> void:
	tripped_stale += 1
	_trip(("edit \"%s\" (%s) planned in document %s at generation %d, at %s, lands in document %s at "
		+ "generation %d, at %s") % [label, "the person" if actor.is_empty() else actor,
			planned.id.left(8), planned.generation, planned.site, id.left(8), world.generation(),
			_site()])


static func _trip(what: String) -> void:
	tripped += 1
	last_trip = "EDIT TRIPWIRE: " + what
	if not say_trips:
		return
	if OS.is_debug_build():
		push_error(last_trip)
	elif tripped <= RELEASE_WARNINGS:
		push_warning(last_trip)


## Where the code that called into the edit's plumbing stands: "file:line
## (function)" of the first frame of the call stack outside this file, the
## world's mutators and the builder's [method Builder.edit] and [method
## Builder.ticket]; "" where the stack is not had (a release build).
static func _site() -> String:
	for frame: Dictionary in get_stack():
		var source: String = str(frame.get("source", ""))
		var function: String = str(frame.get("function", ""))
		if source == _OWN or source == _WORLD or source == _BUILDER and (function == "edit" or function == "ticket"):
			continue
		return "%s:%d (%s)" % [source, int(frame.get("line", 0)), function]
	return ""


## A document's id never used before: 16 random bytes, as hex.
static func new_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


## Whether [param said] is a document's id as [method new_id] makes them: what
## is read back from a file is checked here before anything takes it.
static func is_id(said: String) -> bool:
	return said.length() == 32 and said.lstrip("0123456789abcdef").is_empty()
