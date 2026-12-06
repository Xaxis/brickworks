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
## Its parts and their steps change through one door, [method edit] (step 3):
## the builder's verbs and every other writer of the model change it inside
## one. A change made outside one trips a wire that names its call site
## ([method trip_outside]). A change planned in this model before a wait
## carries a [class Ticket] taken where it was asked for, and once the model
## it was planned in is gone (another opened, New, Clear) it is refused:
## nothing of it lands, and the person is told ([signal refused]). Its world
## holds it while it stands (BrickWorld.document), which is how a change finds
## the edit it must be made in.
class_name ModelDocument
extends RefCounted

## A change planned in a model no longer open was refused ([method admits]),
## said once for its plan in [param words]: the window says it over the model
## (Main, ModelBar.say_over).
signal refused(words: String)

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
## Up by one with each edit ([method edit]) that changed a part of it or a
## step: what a plan made from the model can be told apart by.
var revision: int = 0

## Each change to a document's parts or steps made outside its edit ([method
## edit]) since the process began: the tripwire's count, a fault of the app's
## own code. Each is said as an error naming its call site in a debug build
## and a probe run (probe.sh fails a run that says one), and counted and
## warned of in a release build, where the change is made all the same: it
## lands as it always did. Read by the counts line (--stats) and said to a
## session over MCP on the call that tripped it ([method said_since]).
static var tripped: int = 0
## The same count: every trip is a change made outside an edit.
static var tripped_outside: int = 0
## Changes refused because the model they were planned in was no longer open
## ([method admits]): the app doing as it must, never a fault; counted beside
## the trips.
static var refused_stale: int = 0
## What the last trip said, with its call site: read by the probe that plants
## one ([member say_trips] off) to see it named the right line.
static var last_trip: String = ""
## What the last refusal said to the person.
static var last_refusal: String = ""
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
const _STEPS := "res://src/assembly/author_steps.gd"
## The builder's frames that only pass a change on: its door and ticket, and
## the wrappers that say whose a change is (Builder.by, by_wait and the
## coroutine by_wait runs, laid_as). Named past, the change's caller is the
## code that handed them its work (a probe's Builder.by with a world's own
## add bound in it is the probe's), never Builder.by.
const _PASSING := ["edit", "ticket", "_in_edit", "by", "by_wait", "go", "laid_as"]

## What a refused change is called, by the label its edit was given: "The
## design was for “Castle”, ...". A label not here is "The change".
const _CALLED := {
	"design": "design", "sketch": "design", "art": "design",
	"replace": "replacement", "rare swap": "swap", "own swap": "swap",
	"grab": "move", "fall": "move",
}


func _init(world_now: BrickWorld, builder_now: Builder, store_now: ModelStore = null) -> void:
	world = world_now
	builder = builder_now
	store = store_now
	# Its parts change only inside its edit from now (BrickWorld.document).
	if world != null:
		world.document = self


## What a plan is made in: the document, which model it holds (its id and its
## world's generation, each moved by an open, New and Clear), the model's name
## then, and where the code that took it stands. Taken where a change is
## asked for, before its first wait (a tool's call, a press, a choice), by
## code that changes the model after a wait from a plan made before it, and
## handed to [method edit]: once the document holds another model, the edit
## is refused and runs nothing ([method admits]).
class Ticket extends RefCounted:
	var doc: ModelDocument
	var id: String
	var generation: int
	var revision: int
	## The model's name as the plan was made: what the person is told the
	## change was for, once it is refused.
	var title: String
	var site: String
	## Whether the person has been told this plan was refused: once, however
	## many of its parts are refused after.
	var told: bool = false

	## Whether [param now] is still the model this was taken in.
	func holds(now: ModelDocument) -> bool:
		return now == doc and now.id == id and now.world.generation() == generation

	## Whether the model this was taken in is still its document's.
	func current() -> bool:
		return holds(doc)


## A [class Ticket] of the model this document holds now.
func ticket() -> Ticket:
	var taken := Ticket.new()
	taken.doc = self
	taken.id = id
	taken.generation = world.generation()
	taken.revision = revision
	taken.title = store.title if store != null else ""
	taken.site = _site()
	return taken


## [param work] run as one edit of this document, by [param actor] (Builder
## .BY's: "" the person) and called [param label]: the one door its parts are
## changed through. What [param work] returns. Its world's parts may change
## only while one is open ([member BrickWorld.editing]); edits nest, and the
## outermost that changed a part or a step moves [member revision]. [param
## work] runs to its end without waiting: a wait would leave the edit open to
## whatever runs meanwhile. [param planned] is the [class Ticket] the change
## was planned under, before a wait: one of a model no longer open refuses
## it ([method admits]), [param work] is not run, and null is returned, so a
## writer that lands a plan over frames asks [method lands] before each piece
## and stops at the first refused. It changes nothing else of how the change
## is made: who it is kept as is [method Builder.by]'s to say, as before.
func edit(actor: String, label: String, work: Callable, planned: Ticket = null) -> Variant:
	if planned != null and not admits(planned, label):
		return null
	var was: int = world.model_revision + world.steps_revision
	world.editing += 1
	var out: Variant = work.call()
	world.editing -= 1
	if world.editing == 0 and world.model_revision + world.steps_revision != was:
		revision += 1
	return out


## Whether a change planned under [param planned] may land here now: the
## model it was planned in is the one this document holds. If not it is
## refused: counted, and the person told once for the plan, in words naming
## the model it was for ([signal refused]). [param label] is the edit's.
func admits(planned: Ticket, label: String) -> bool:
	if planned.holds(self):
		return true
	refused_stale += 1
	var words: String = refusal_words(planned, label)
	last_refusal = words
	if not planned.told:
		planned.told = true
		if OS.is_debug_build():
			print("EDIT REFUSED: \"%s\" planned at %s, landing at %s: %s" % [label, planned.site, _site(), words])
		refused.emit(words)
	return false


## Whether a change planned under [param planned] may land now (null: planned
## in no document, so yes): what a writer landing a plan over frames asks
## before each piece, stopping at the first no ([method admits]).
static func lands(planned: Ticket, label: String) -> bool:
	return planned == null or planned.doc.admits(planned, label)


## What the person is told of a change planned under [param planned] and
## refused: what it was, and for which model.
static func refusal_words(planned: Ticket, label: String) -> String:
	var named: String = planned.title.strip_edges()
	if named.is_empty() or named == ModelStore.UNTITLED:
		return {"design": "The design was for the model open before this one; nothing was changed.",
			"replacement": "The replacement was for the model open before this one; nothing was changed.",
			"swap": "The swap was for the model open before this one; nothing was changed.",
			"move": "The move was for the model open before this one; nothing was changed.",
		}.get(str(_CALLED.get(label, "")), "The change was for the model open before this one; nothing was changed.")
	return {"design": "The design was for “%s”, which is no longer open; nothing was changed.",
		"replacement": "The replacement was for “%s”, which is no longer open; nothing was changed.",
		"swap": "The swap was for “%s”, which is no longer open; nothing was changed.",
		"move": "The move was for “%s”, which is no longer open; nothing was changed.",
	}.get(str(_CALLED.get(label, "")), "The change was for “%s”, which is no longer open; nothing was changed.") \
		% named


## [param work] run as an edit of the document [param world] is the parts of
## ([method edit], by whoever the code running now names, [member Builder
## .acting]), or just run where it is no document's (a copy, a stage, a
## scratch world). What [param work] returns, null when refused.
static func edit_world(world: BrickWorld, label: String, work: Callable, planned: Ticket = null) -> Variant:
	if world == null or world.document == null:
		return work.call()
	return world.document.edit(Builder.acting, label, work, planned)


## A [class Ticket] of the model [param world] holds, null where it is no
## document's.
static func ticket_of(world: BrickWorld) -> Ticket:
	return world.document.ticket() if world != null and world.document != null else null


## [param world]'s part [param brick_id] changed by [param op] with no edit of
## its document open (BrickWorld's mutators, AuthorSteps' step changes): the
## tripwire. Nothing where the world is no document's or an edit is open.
static func trip_outside(world: BrickWorld, op: String, brick_id: int) -> void:
	var site: String = _site()
	if excuse_probes and site.begins_with("res://src/dev/"):
		probe_writes += 1
		return
	tripped_outside += 1
	var doc_id: String = world.document.id if world.document != null else ""
	_trip("%s of part %d in document %s outside its edit (ModelDocument.edit), at %s"
		% [op, brick_id, doc_id.left(8), site if not site.is_empty() else "a call site a debug build names"])


static func _trip(what: String) -> void:
	tripped += 1
	last_trip = "EDIT TRIPWIRE: " + what
	if not say_trips:
		return
	if OS.is_debug_build():
		push_error(last_trip)
	elif tripped <= RELEASE_WARNINGS:
		push_warning(last_trip)


## The counts so far: [tripped, refused_stale], what [method said_since] is
## handed back to say what moved.
static func counts() -> Array:
	return [tripped, refused_stale]


## The counts in words, for the counts line (--stats) and a bug report; ""
## while both are 0.
static func counts_said() -> String:
	if tripped == 0 and refused_stale == 0:
		return ""
	return "edits: %d outside the model's edit, %d refused for a model no longer open" % [tripped,
		refused_stale]


## What changed of the counts since [param before] ([method counts]), in words
## for a session over MCP, added to the answer of the call it happened in: ""
## when nothing did.
static func said_since(before: Array) -> String:
	var outside: int = tripped - int(before[0])
	var stale: int = refused_stale - int(before[1])
	var lines := PackedStringArray()
	if stale > 0:
		lines.append(("Refused: %s. Another model was opened while this call worked, so nothing more of it "
			+ "was made in either model.") % last_refusal.trim_suffix("."))
	if outside > 0:
		lines.append(("Brickworks' own check: %s to the model went outside its edit (a fault in "
			+ "Brickworks, not in this call): %s") % [Counted.of(outside, "change"), last_trip])
	return "\n".join(lines)


## Where the code that called into the edit's plumbing stands: "file:line
## (function)" of the first frame of the call stack outside this file, the
## world's mutators, AuthorSteps' step changes and the builder's frames that
## only pass a change on ([constant _PASSING]); "" where the stack is not had
## (a release build).
static func _site() -> String:
	for frame: Dictionary in get_stack():
		var source: String = str(frame.get("source", ""))
		var function: String = str(frame.get("function", ""))
		if source == _OWN or source == _WORLD or source == _STEPS \
				or source == _BUILDER and _PASSING.has(function):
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
