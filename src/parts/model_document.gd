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


func _init(world_now: BrickWorld, builder_now: Builder, store_now: ModelStore = null) -> void:
	world = world_now
	builder = builder_now
	store = store_now


## A document's id never used before: 16 random bytes, as hex.
static func new_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


## Whether [param said] is a document's id as [method new_id] makes them: what
## is read back from a file is checked here before anything takes it.
static func is_id(said: String) -> bool:
	return said.length() == 32 and said.lstrip("0123456789abcdef").is_empty()
