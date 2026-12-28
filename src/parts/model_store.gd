## Keeping a model: saving it, loading it, and not losing it.
##
## Everything is written as LDraw .ldr, the format every brick tool
## reads. A model saved here opens in LDView, LeoCAD, Studio and
## Mecabricks, and a model made in any of those opens here. That is worth
## more than a format of our own would be, and it costs nothing: the
## renderer already speaks it.
##
## Three places a model can live, and the difference matters:
##
## The working model is what is on screen. It is written to browser
## storage or the user directory on every change, debounced, so closing
## a tab or losing power costs the last few seconds rather than the last
## few hours. It is not a save — it is the thing a save is made from.
##
## Named saves are the user's. They persist until deleted.
##
## An export is a file leaving the application. On desktop that is a
## path; on the web it is a download, which needs a different mechanism
## entirely because a browser will not let a page write to disk.
class_name ModelStore
extends RefCounted

## Where saves live. user:// is the app's own directory on desktop and
## IndexedDB in the browser, which is the reason this works the same in
## both without a second implementation.
const SAVE_DIR := "user://models/"
## Models that ship with the app. Somewhere to start from: the Open menu
## said "nothing saved yet" to everybody the first time they opened it,
## which is a poor answer to "show me what this can do".
const EXAMPLE_DIR := "res://models/"
## Where the working model is kept: this tab's own (TabSession). It was one
## file for every tab and window, so two tabs reopened the same model,
## under the name of whichever had written it last.
static func autosave() -> String:
	return TabSession.autosave()


## A document's own autosave beside the tab's (documents step 4: a window
## holding several, DocumentManager): user://sessions/<tab>/docs/<id>.ldr. ""
## for the window's first document, whose working model is the tab's autosave
## ([method autosave]) as it always was, with its record beside it.
var journal: String = ""


## Where this store's working model is written: its document's own journal
## when it has one, else the tab's autosave.
func own_autosave() -> String:
	return journal if not journal.is_empty() else autosave()


## The folder a window's other documents keep their work in.
static func journals() -> String:
	return TabSession.path("docs/")

## How long after the last change to write the working model. Long
## enough that dropping a large model in does not write it repeatedly;
## short enough that nothing meaningful is lost.
const AUTOSAVE_DELAY_MS := 2500

## Whether this run keeps the person's working model. Off for a run
## driven from the command line: a design from tools/design.py writes its
## own --out, and writing the autosave as well replaced whatever the
## person had open in the app with a castle they never asked for — and
## two runs at once raced each other for the one file.
var keeps: bool = true

## Whether the model on the baseplate is nobody's to keep (Main.car_untouched:
## the example car a first visit is shown, untouched), asked before the
## autosave writes. Written, a signed-in first visit's car came back at the
## next start as the person's model, unsaved, and Simple kept it on its wide
## plate on every visit after (simplesave F1, 2026-11-28). Left due, not
## dropped: written the moment anybody touches it.
var unkept: Callable = Callable()
## That car's file (Main.SAMPLE_MODEL), or "": an autosave that is it byte for
## byte, as builds before simplestart2 wrote it, brings nothing back, and the
## start goes on as a first visit's ([method _autosaved]).
var first_visit_example: String = ""

## Whether this run may write a model anywhere at all. False only for a
## model shared by link and opened to look at (/app?view=<id>): somebody
## else's model, in a browser that may hold the visitor's own. The
## autosave, Save and Save as all go through _write, which refuses.
var read_only: bool = false

## The link this model is shared at (api/share.js), or empty. Carried in
## the working model and its saves as a meta line LDraw readers ignore,
## so publishing it again updates the same link. Never in what is
## published or exported: that is to_text, which leaves it out.
var share_id: String = ""
const SHARE_META := "0 !BRICKWORKS SHARE "
## The link this model was copied from with Open in Brickworks, or empty.
## Kept the same way as [member share_id], and sent when it is published,
## so its page can say what it was remixed from (api/share.js).
var remixed_from: String = ""
const REMIX_META := "0 !BRICKWORKS REMIX "
## And which version of that link it was copied from (api/share.js), or 0
## when it is not a copy or was copied before links had versions: its page
## says "remixed from X, version 2". On a line of its own, so a build from
## before it still reads the link.
var remixed_from_version: int = 0
const REMIX_VERSION_META := "0 !BRICKWORKS REMIX_VERSION "
## This week's quick build when the link it was copied from is its template
## (SharedModels.prompt_in: {id, title, brief, ends_on, template, page}), or
## {}: as Main asked as the copy opened, and Share as it last opened. In
## memory only, never in a file: whether the week is still open is the
## server's to say each time. Read through [method prompt_now].
var prompt: Dictionary = {}
## The real set this model was opened from ("10182"), or empty: a file of
## the LDraw model repository says so in its header, and a model saved
## from one carries it on as a meta line. HiddenColours asks before it
## recolours a set's parts.
var from_set: String = ""
const SET_META := "0 !BRICKWORKS FROM_SET "
## Who made this model and on what terms, when it came from someone else:
## {by, licence, page, from}, as the library (ModelLibrary.credit_of) or the
## gallery (Main._maybe_copy) said it; empty for the person's own. Kept the
## same way as [member share_id], and shown in Properties with nothing
## selected (Inspector).
var credit: Dictionary = {}:
	set(value):
		var was: Dictionary = credit
		credit = value
		if was != value:
			credit_changed.emit()
## Said when [member credit] changes: Main._credit_from_disk sets it seconds
## after an open, and Share follows it (SharePanel._follow_theirs).
signal credit_changed()
## The parts of the Library model [member credit] names, as
## LibraryCredit.needs counts them (its open, or the check that matched a file
## to it): Share holds the model to them again as it publishes, so a model
## changed past holding is shared as the person's own. {} for none.
var credit_needs: Dictionary = {}
const CREDIT_META := "0 !BRICKWORKS CREDIT "
## Whether [member credit] is the Library's, given to a file the person
## brought at its open (Main._credit_from_disk): written into no file, theirs
## nor the app's own copies (its autosave, KeepByName's), and given again at
## each open. Written into one, a kept 10179-1.mpd exported again came back
## with the app's CREDIT line in it (filename_probe). Share publishes it.
var credit_given: bool = false
## Told (store, text, the file's name) once the app's own copy of a file the
## person brought is opened again (Main._credit_from_disk): a Library credit
## is the Library's to give, at every open of a file from outside the app.
static var brought_opened: Callable = Callable()
## The model (model_now) whose credit [member brought_opened] was asked for
## last: one open, one check.
var _credit_asked: int = -1
## The hidden parts' colours chosen for this model (HiddenColours.Plan
## .scheme), for the booklet to show; empty when none were.
var hidden_scheme: Dictionary = {}
## Comments pinned to its parts (PinnedComments), kept in its file.
var pins: PinnedComments = PinnedComments.new()
## The sets whose parts the bin is built from for this model (SetBin), or
## none. Kept with its saves and the autosave as the app's other lines are
## (SetBin.META), never in what is published or exported; a model opened
## says it again, and a new one keeps the bin it was begun with.
var bin_sets: PackedStringArray = PackedStringArray()
## The picture to build over (Make, Reference picture…), as ReferenceImage
## keeps it: {on, at, width, opacity, locked, name, picture}, or empty for
## none. Kept with its saves and the autosave as the app's other lines are
## (ReferenceImage.META), never in what is published or exported: it is the
## person's to trace, not part of the model.
var reference: Dictionary = {}
## Who laid its parts, as far as this app knows (2026-10-24): "hand" for a
## model begun empty here with every part laid by a person, "assistant"
## once Claude laid any (the panel's designer, a session's tools), and
## "brickify" once Brickify did and Claude never; empty for a model that
## came from a file or a link saying nothing, which nobody here can vouch
## for. Sent when it is published, so its card says Hand-built or With the
## assistant from the app and not from its tags (docs/SOCIAL.md D7, U16).
## Kept the same way as [member share_id], and once said it stays said: a
## part taken off again was still laid.
##
## Read from what is so, never stamped (undokeep3): the strongest of what the
## model was as it opened or began ([member _made]), who laid the parts that
## stand (BrickWorld.Brick.maker), and who laid the parts a step still in the
## history took off (each "add" entry that puts one back says who laid it).
## So an Undo, a Redo, two actors' steps in either order and a Save while a
## design is going down all say it of the parts as they are: stamped as
## whole values into steps after the fact, each path needed its own ordering
## rule, and three reviews found one missing (ukrev2's root). Set, it is what
## the model was before any of its parts: a file's MADE line as it opened,
## "hand" for one begun empty.
##
## A snapshot's store ([method _snapshot_store]) answers only what the model
## was at the snapshot's moment, worked out then on the main thread: it is
## asked on a worker while the person edits, and the history is the live
## builder's, changed meanwhile (ukrev3 A).
var made_with: String:
	get:
		if _is_snapshot:
			return _made
		var said: String = _made
		for way: String in MADE_WAYS:
			if _raised(said, way) != said and (_made_stands(way) or _made_taken(way)):
				said = way
		return said
	set(value):
		_made = value
## What [member made_with] is of the model before any part standing or in a
## step of the history: its file's MADE line as it opened, "hand" begun empty
## here ([method begin]), or what the steps Undo can no longer reach took off
## ([method forgot]).
var _made: String = "hand"
const MADE_META := "0 !BRICKWORKS MADE "
## The ways [member made_with] says, the strongest last: the assistant over
## Brickify over a person's hands.
const MADE_WAYS: Array[String] = ["hand", "brickify", "assistant"]


class Entry extends RefCounted:
	var name: String
	var path: String
	var bricks: int
	var modified: int       ## unix seconds
	## An example that ships with the app rather than something this
	## person saved. Read-only in practice: opening one and saving writes
	## a copy of their own.
	var example: bool = false

	## "Harbour Tug — 253 parts, today at 07:48:46": saved when this
	## computer's clock says, as File, Versions… says it. It said the time in
	## UTC, 15:48:46 for a save at 07:48 in Alaska (walk180, D4).
	func describe() -> String:
		if example:
			return "%s — %d parts" % [name, bricks]
		return "%s — %d parts, %s" % [name, bricks, ModelVersions.when_saved(modified)]


## What the model holds and does not show is numbered with its steps
## ([method _held_placements], BrickWorld.held).
var world: BrickWorld:
	set(value):
		if world != null and world.cleared.is_connected(_model_left):
			world.cleared.disconnect(_model_left)
			world.cleared.disconnect(_emptied_in_place)
			world.cleared.disconnect(_another_document)
		world = value
		if value != null:
			value.held = _held_placements
			value.names_held = names_held
			# A snapshot store writes no autosave of its own.
			if not _is_snapshot:
				value.cleared.connect(_model_left)
				value.cleared.connect(_emptied_in_place)
				value.cleared.connect(_another_document)
				_another_document()
## Which document the model on the baseplate is (ModelDocument.id), never one
## used before: a new one each time the world is cleared for another model, as
## every open, New, Clear, design laid in its place and undone open clears it.
## The world's generation is what "this model" has meant to every cache that
## belongs to one; this names it, so a side table can be keyed by it and die
## with it. Said in each autosave record ([constant OWN_FILE], "doc"), and
## taken back from a record that speaks for the work a start restores
## ([method _bind_restored], [method _restored_from_save]): the work brought
## back is the document it was. A Save's note says its own ("saved_doc",
## "last_doc"): the record's "doc" is its autosave's, which may be another
## model's (spinerev F1). "" for a store with no world, and a snapshot's.
var doc_id: String = ""


func _another_document() -> void:
	doc_id = ModelDocument.new_id()
	# The files the last model wrote apart from its own are not this one's
	# (gaterev G1); an undo that gives that model back gives them back too.
	_apart = {}


## The work a start brought back is the document [param said] names, as a
## record that speaks for that work says it ([member doc_id]); kept as it is
## for none, or anything that is no document's id.
func _document_from(said: String) -> void:
	if ModelDocument.is_id(said):
		doc_id = said


var library: PartLibrary
## A copy and a paste bring what a copy holds that is not on the baseplate
## ([method _held_carried], [method _held_put]).
var builder: Builder:
	set(value):
		builder = value
		# A snapshot store reads the builder's covers on a worker and hooks
		# nothing into it ([method _snapshot_store]).
		if value != null and not _is_snapshot:
			value.held_carry = _held_carried
			value.held_put = _held_put
			value.held_follow = _held_follow

## Bricks that are scenery rather than model — the baseplate. They are
## not saved, because a model that carries its own baseplate grows a
## second one every time it is reopened, and because a baseplate is a
## property of the workspace rather than of the thing built on it.
var scenery: Dictionary = {}

## What the model stands on: a baseplate of a size and colour, a grid
## floor, or nothing (ModelFloor). Saved with it as a meta line and read
## back; a file that says nothing gets the grid when another program made
## it, and the person's choice for new models when Brickworks did
## (ModelFloor.unsaid).
## Laid by FloorLayer, which is the only thing that changes it.
var model_floor: ModelFloor = ModelFloor.preferred()

var _dirty_at: int = 0
var _pending: bool = false
## The autosave holds the model as it stands: written since the last change.
var _autosave_is_model: bool = false

## The person's own Save or Save as went through (both said by [method _say_saved]).
signal saved(name: String)
## What the page is told on the web at a person's save, as the signal is
## emitted: web/tally.js counts it (save, first_save). Told by the save, not
## read from the writes under models/: a model the account sends down
## (CloudModels), a version and a copy kept of a model that could not open
## are written there too and are nobody's save, and the page is told a write
## by the browser's own path (/userfs/...), which the tally's old test for
## "user://models/" never matched: 0 saves counted from 11-18 (firstshare).
const SAVED_JS := "dispatchEvent(new Event(\"brickworks:saved\"))"
## What the page is told instead when the save was the studio's own, keeping
## a person's unnamed model by a name of its own at a pause (KeepByName,
## loop1): counted apart (studio.kept_by_name), never as the person's Save.
const KEPT_JS := "dispatchEvent(new Event(\"brickworks:kept\"))"
## Set while the studio itself saves the model (KeepByName): its save is
## told to the page as [constant KEPT_JS].
var keeping_by_name: bool = false
## A file of the person's models was written, by Save or a session's
## save_model: the account is sent it too (CloudModels).
signal kept_save(path: String)
signal loaded(name: String, bricks: int)
## A new model, called this: see [method begin].
signal begun(name: String)
## Marked changed ([method touch]) by something that is no part moved: the
## picture to build over, a saved view, a light, the name. The tab's dot
## follows it (ModelBar.show_unsaved): heard only on a rebuild, a change to
## the picture alone left no dot while closing asked to save (keys4fix).
signal touched
## The model moved [param by] in the world with its frame ([method
## _frame_moved]: the web's settle), and what is kept in the file's
## coordinates beside it (the picture to build over, the cut) is said again
## where it now lies: what shows those puts them from the store again. A
## change of the lift alone moves nothing shown, and says nothing here.
signal framed(by: Vector3)

const UNTITLED := "Untitled"
## What the model on the baseplate is called: the name it was saved under,
## or the title inside the file it came from. The autosave carries it.
## It wrote "Working model" instead, so the app reopened a model the owner
## had saved and named, and called it Untitled.
var title: String = UNTITLED:
	set(value):
		title = value
		# A name, drawn as it is in any language ("opened Car"), but Untitled.
		if value != UNTITLED:
			Language.keep_name(value)
## The model on the baseplate is one that ships with the app, opened from
## there and not saved since. Its name is not the person's: Clear takes it
## away with the bricks (Main).
var example: bool = false
## Named by the person while it has no file of its own (an example, a new
## model): a change not saved, the tab's dot shown, the name kept by the next
## Save (the lead, 12-06). A saved model renamed has its file renamed at once
## (NameQuestion), so it is never this.
var named_unsaved: bool = false


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


## Call whenever the model changes. Writing is deferred and coalesced.
func touch() -> void:
	_mark_changed(true)


## [method touch]'s work. [param past_history]: a change the world's revision
## and the history may not count, so the moment an unedited save writes at
## moves (BrickWorld.outside). The watch ([method _hear]) tells only a change
## they count already, which moved [method edition] when it was made: counted
## again a frame later, it stopped a booklet laid out, a render or an export
## begun after it as one whose model had changed under it (pullkept: a
## session's booklet_layout right after its edit_model said "ask again").
func _mark_changed(past_history: bool) -> void:
	_dirty_at = Time.get_ticks_msec()
	_pending = true
	_written.edited()
	_autosave_is_model = false
	_land_held()
	if _unwritten_at < 0:
		_unwritten_at = _dirty_at
	# Whatever marks the model changed moves the moment an unedited save
	# writes its file at (_kept_now), but the open's own follow-ups
	# (as_opened) and the studio's own keeping of it by a name
	# (keeping_by_name): nothing of the model changed, and a booklet, a render
	# or an export drawn of it meanwhile (still_as_now) was stopped as one
	# whose model had (bookletfix: a handed cart's PDF, pressed 8 s after the
	# open, stopped at its first pause). A save's own name check (_kept_now)
	# still sees the name it was given.
	if past_history and world != null and _as_opened == 0 and not keeping_by_name:
		world.outside += 1
	# Told of every change up to now: the watch ([method _hear]) takes up
	# from here, and does not hear the same change again a frame later. It
	# did, and each time pushed the write back, so an autosave that was due
	# was not written then: a restore right after opened the one before,
	# under its name, not this model's (project_probe on m99, 2026-10-20).
	if not _heard.is_empty() and world != null:
		_heard = _model_now()
	# Parts on the baseplate again: whatever empties it next has to be the
	# person's doing for an empty model to be written over a file.
	if world != null and not _is_empty():
		emptied = false
	touched.emit()


## The link [param id] the model is shared at now (Share: SharePanel), kept
## with it: in the autosave as any change is, and, when its own saved file in
## the person's models holds it as it stood, written into that file in the
## same act, which then holds it still. Sharing a saved model marked it
## changed: the tab's dot came back the moment it was shared, and it was
## reopened unsaved the next day (uxaudit11 #4). A model with work not saved
## keeps the link as that work is kept, by the next save.
func keep_link(id: String) -> void:
	var held: bool = id != share_id and not read_only and has_own_file() \
		and _known_path.begins_with(SAVE_DIR) and not has_unsaved_work()
	share_id = id
	if held:
		_write_link()
	touch()


## Set while [method _write_link] writes: the browser is not asked to keep
## storage for it (the person's own Save asks).
var _writing_link: bool = false


## The model's own file with its link's line as [member share_id] says it,
## through the gate as Save writes (a version kept, the page told); false when
## the gate refused (another tab wrote it), the model then marked changed.
func _write_link() -> bool:
	var path: String = _known_path
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return false
	var linked: String = with_share(LdrModel.text_of(bytes), share_id, remixed_from, remixed_from_version,
		credit_written(), made_with, credit_written().is_empty())
	# Its BOM kept where the file had one, as a save keeps it (_with_bom).
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF \
			and not linked.begins_with(LdrModel.bom()):
		linked = LdrModel.bom() + linked
	_writing_link = true
	var ok: bool = _store_bytes(path, linked.to_utf8_buffer(), false, linked)
	_writing_link = false
	return ok


## An edit made and taken back whole at once, a copy of its sub-model unable
## to take it (Assemblies.after_edit): heard as no change. The history is as
## the watch ([method _hear]) last heard it, and only the world's revision
## moved, by the edit and its taking back; heard so, the model is not marked
## changed, nor written again by the autosave (flreview F2).
func unchanged() -> void:
	if _heard.is_empty() or world == null:
		return
	var now: Array = _model_now()
	if now[1] == _heard[1] and is_same(now[2], _heard[2]):
		_heard = now


## The model on screen is now what somebody meant it to be. Called when
## they place, remove or change a brick: their own edit taking the last
## part off is them emptying it ([member emptied]).
func adopt() -> void:
	if world != null and _is_empty():
		emptied = true


## The baseplate is empty because the person emptied it: Clear, New, or an
## edit of theirs taking the last part off. Only then is a model of no parts
## written over a file that has parts in it ([method _write]). Anything else
## that leaves it empty (a model that opened with none of its parts, the
## catalogue not arriving, the app clearing it for its own work) is not the
## person deleting their model, and the file keeps what it had.
var emptied: bool = false


## The person cleared the baseplate (File, Clear the baseplate).
func cleared_by_person() -> void:
	emptied = true
	# Nothing is left of whoever laid what was there.
	made_with = "hand"


## [param said] as it is once [param way] has laid parts too: the stronger.
static func _raised(said: String, way: String) -> String:
	return way if way != "hand" and MADE_WAYS.find(way) > MADE_WAYS.find(said) else said


## Whether a part [param way] laid stands in the model; a floor's plate is no
## part of it.
func _made_stands(way: String) -> bool:
	if world == null or not world.has_made(way):
		return false
	var standing: int = world.made_count(way)
	for brick_id: int in scenery:
		var plate: BrickWorld.Brick = world.get_brick(brick_id)
		if plate != null and plate.maker == way:
			standing -= 1
	return standing > 0


## Whether a step still in the history took off a part [param way] laid.
func _made_taken(way: String) -> bool:
	if builder == null:
		return false
	var history: Array = builder.steps_now()[0]
	for k: int in range(history.size() - 1, -1, -1):
		if _took_off(history[k], way):
			return true
	return false


## Whether [param step] took off a part [param way] laid: one of its "add"
## entries, which put a part back, says so. Not a clear's step kept for its
## undo (Main._clear_undone, its "store" says what the model was): what it
## took off was the model before this one, said there.
static func _took_off(step: Dictionary, way: String) -> bool:
	match str(step.get("undo", "")):
		"add":
			return str(step.get("maker", "")) == way
		"group":
			var inner: Array = step.get("steps", [])
			if _begins_model(inner):
				return false
			for entry: Variant in inner:
				if entry is Dictionary and _took_off(entry, way):
					return true
	return false


## Whether a step's [param entries] are a clear's, kept for its undo: its
## "store", last, says what the model was before it (Main._clear_undone; what
## follows from a step goes in before it, Builder.extend_last). A name's
## "store" (Main.named_in) says nothing of it.
static func _begins_model(entries: Array) -> bool:
	if entries.is_empty() or not entries.back() is Dictionary:
		return false
	var last: Dictionary = entries.back()
	return str(last.get("undo", "")) == "store" and (last["store"] as Dictionary).has("made_with")


func _is_empty() -> bool:
	return world.brick_count() - scenery.size() <= 0


## Whether the model holds a part of the person's: never the baseplate or
## the rest of the scenery; a part still coming over the wire counts. Save
## and Share wait on it (ModelBar._on_save, Shell's share).
func has_parts() -> bool:
	return world != null and _parts_with_awaited() > 0


## From now on, every change to the model is kept, whoever made it: Main
## calls this once the model the window opens with is down, which is written
## only where Main says (a restore is not written back as it was read).
##
## Every change, and not only the ones somebody remembered to tell the store
## about (touch). A minifigure stood up by a Claude session, and one stood
## up by the in-app assistant, went down past the builder's signals
## (Builder.put_figure), so nothing told the store, and a reload took them
## away (tabwalk, 2026-10-19). Whatever changes the model moves the world's
## revision (a part put down, taken off, moved, painted) or the builder's
## history (a part's sub-model or step, an undo of either), so those are
## what [method tick] watches.
func listen() -> void:
	_heard = _model_now()


## [method _model_now] as [method tick] last heard it; empty before
## [method listen].
var _heard: Array = []


## What says the model changed: the world's revision, the history's depth,
## and its newest step (the same dictionary until another is kept, undone or
## redone).
func _model_now() -> Array:
	var newest: Variant = null
	if builder != null and builder.history_depth() > 0:
		newest = builder.last_step()
	return [world.revision, builder.history_depth() if builder != null else 0, newest]


## A change nobody told the store of ([method touch]), told now: what
## moved the world's revision or the history since it last heard.
func _hear() -> void:
	if _heard.is_empty() or world == null:
		return
	var now: Array = _model_now()
	if now[0] != _heard[0] or now[1] != _heard[1] or not is_same(now[2], _heard[2]):
		_mark_changed(false)


## Call once a frame. Writes the working model when it has settled.
func tick() -> void:
	# Heard once it is whole: what is down of a model being laid is not it.
	if laying:
		return
	_hear()
	if not _pending or not keeps:
		return
	var small: bool = world.brick_count() - scenery.size() < PACED_FROM and not paced_always
	# Settled; or, a big model, changed for so long without a landed autosave
	# that it is made now from a snapshot of the model as it is, the person
	# going on. Waiting for 2.5 s of calm, steady building kept none at all.
	var now: int = Time.get_ticks_msec()
	if now - _dirty_at < AUTOSAVE_DELAY_MS and (small or _unwritten_at < 0
			or now - _unwritten_at < AUTOSAVE_BEGIN_BY_MS):
		return
	# One made at a time: the next once this one has landed; and none
	# while a Save is made, which writes it all and the autosave after it.
	if (_autosaving or _written.saving > 0) and not small:
		return
	if _unkept_now():
		return
	_pending = false
	# A model short of parts is written too, and loses none of them: what
	# has not arrived, could not be fetched or is not in the catalogue goes
	# out where the file had it (_text_into). On the web most geometry is
	# fetched rather than shipped, and the autosave fires a second after the
	# open, while the fetches are in flight. Writing the model without them
	# turned a few seconds of network into a permanent deletion, so until
	# 2026-10-20 a model short of a part was not written at all: one part
	# that never came, and nothing done after was kept.
	# A small model in one go, as before; a big one over frames, and any
	# model while others build in it (Together sets [member paced_always]):
	# their changes keep coming, and each written in one frame held both
	# sides' windows for that frame after every change.
	if small:
		var began: int = Time.get_ticks_usec()
		_autosave_is_model = _write(own_autosave(), title)
		last_write_ms = (Time.get_ticks_usec() - began) / 1000.0
		_unwritten_at = -1
		return
	_autosave_paced()


## Write the autosave over frames whatever the model's size (Together, while
## a session is live). And how long the last autosave held its frame, in ms.
var paced_always: bool = false
var last_write_ms: float = 0.0
## When the oldest change no autosave has landed with was made (ms), -1 for
## none: a big model's autosave is begun this long after it whatever the
## person does ([constant AUTOSAVE_BEGIN_BY_MS]).
var _unwritten_at: int = -1
## A big model changed this long (ms) with no autosave landed has one made
## from a snapshot of it as it is, edits going on. With the snapshot and the
## text made on a worker (seconds on Orthanc at load), the newest autosave of
## someone building steadily stays well under 20 s old.
const AUTOSAVE_BEGIN_BY_MS := 8000


## The working model written from a snapshot of it ([method _snapshot_text]):
## taken a 4 ms slice a frame, its text made and written on a worker, so no
## frame holds more than a slice of it whatever the model's size. Its text
## made in one go on the main thread was a frame of 512 ms in a browser after
## Brick Art laid 1,327 parts (progress_check, 2026-10-15), and of 1 to 1.5 s
## for Orthanc on the desktop (savereview8).
##
## What is written is the model at the snapshot's moment, moved over the
## file on this thread between frames ([method _land]). Edited after it, it
## is held, not written: a file of the model before one act is never written
## after it, and the next autosave, once the act settles, has it. The person
## going on building, it lands at their next edit ([member _held]), the edits
## since the next autosave's. Dropped at any edit before its end, a person
## who kept building got none (savereview7 F1, savereview8 F1); written
## whatever came after once the oldest change was 8 s old, a file of the
## model before an undo, a restep or a paint landed after it (savecopy3).
func _autosave_paced() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or read_only:
		_autosave_is_model = _write(own_autosave(), title)
		return
	var path: String = own_autosave()
	if not NewerBuild.may_write(path):
		refused = NewerBuild.REFUSAL
		_autosave_is_model = false
		return
	_autosaves += 1
	var mine: int = _autosaves
	_autosaving = true
	var got: Dictionary = await _snapshot_text(title, false, Callable(), FramePace.light(),
		func() -> bool: return mine == _autosaves, path)
	# Written in one go meanwhile (write_now), or another begun: that one is.
	if mine != _autosaves:
		if got.has("part"):
			DirAccess.remove_absolute(str(got["part"]))
		return
	_autosaving = false
	if got.is_empty():
		# Another model on the baseplate: it is the one written next.
		_pending = true
		return
	_land(got, path)
	var changed: bool = _changed_since(got)
	if int(got.get("wrote", -1)) >= 0:
		_tell_page_wrote_as(path, int(got["wrote"]), str(got.get("sha", "")))
		_keep_own_file(str(got["title"]), str(got["known_sum"]), str(got.get("md5", "")),
			str(got.get("doc", "")), bool(got.get("as_opened", false)))
		_autosave_is_model = not changed
		_unwritten_at = int(got["at"]) if changed else -1
	elif not str(got.get("refused", "")).is_empty():
		refused = str(got["refused"])
		push_warning("kept %s: refused to write a model of no parts over it" % path)
	# What changed after its moment is written by the next; edited after it,
	# held until the person's next edit ([method _land]).
	if changed or got.has("edited"):
		_pending = true


## Autosaves begun, the latest the only one that may still write; and
## whether it is being made now, not yet written ([method write_now]).
var _autosaves: int = 0
var _autosaving: bool = false


## Move the worker's file of [param got] (an autosave's, [method
## _snapshot_text]) over the autosave at [param path] where nothing was
## written since its moment and no Save is being made, and say so in
## "wrote". Edited since, it is held, not written ([member _held]): one act
## overtook it, and the autosave made once that settles has the act; the
## person going on building, it lands at their next edit ([method touch]).
func _land(got: Dictionary, path: String) -> void:
	if not got.has("part"):
		return
	var part: String = str(got["part"])
	_written.lock.lock()
	var ticket: int = _written.ticket
	var saving: int = _written.saving
	_written.lock.unlock()
	if ticket != int(got["ticket"]) or saving > 0 or not _still_made_as(got):
		DirAccess.remove_absolute(part)
		got["edited"] = true
		return
	if _written.edits() == int(got["edits"]):
		if _moved_over(part, path, str(got.get("sha", "")), got.get("journal", {})):
			got["wrote"] = int(got["size"])
		return
	_drop_held()
	var held: String = path + HELD_SUFFIX
	if DirAccess.rename_absolute(part, held) != OK:
		DirAccess.remove_absolute(part)
	else:
		_held = {"path": held, "to": path, "ticket": ticket, "at": int(got["at"]),
			"after": _dirty_at, "size": int(got["size"]), "sha": str(got.get("sha", "")),
			"title": str(got["title"]), "file": str(got["file"]), "known_sum": str(got["known_sum"]),
			"md5": str(got.get("md5", "")), "doc": str(got.get("doc", "")),
			"journal": got.get("journal", {}), "as_opened": bool(got.get("as_opened", false))}
	got["edited"] = true


## Whether the model on the baseplate is still the one an autosave's file was
## made as ([param made]: its "title" and the saved model, "file", it was
## begun under): that file lands under that name and file or not at all. A
## file held one frame after an Open landed as the model opened, the tab's
## autosave_file.json naming it, and a kill then brought the saved model back
## bound to no file (savereview9 F1).
func _still_made_as(made: Dictionary) -> bool:
	return str(made.get("title", title)) == title and str(made.get("file", _known_path)) == _known_path


## The model on the baseplate is another, or begun afresh: the world cleared
## (an open, New, Clear, a design laid in its place) or a model begun
## ([method _begin_as]). No autosave of the one before lands after it: one
## being made is let go, as a write of the file would let it go, and one held
## is dropped now, its file with it.
func _model_left() -> void:
	_written.lock.lock()
	_written.ticket += 1
	_written.lock.unlock()
	_drop_held()


## [param part] moved over the autosave [param path], as a write of it: no
## snapshot made before it lands after it, nor one held. Its journal
## [param said] written beside it first, named by the bytes' SHA-256
## [param sha] ([method _journal_ahead]).
func _moved_over(part: String, path: String, sha: String, said: Dictionary) -> bool:
	# The tab's record speaks for the tab's autosave alone: a window's other
	# document keeps its work in its own journal, and writes none of it.
	var landing: String = _journal_ahead(sha, said) if journal.is_empty() else ""
	_written.lock.lock()
	var moved: bool = DirAccess.rename_absolute(part, path) == OK
	if moved:
		_written.ticket += 1
	_written.lock.unlock()
	if moved:
		_landed = landing
	else:
		DirAccess.remove_absolute(part)
	_drop_held()
	return moved


## An autosave overtaken by an edit made after its moment ([method _land]):
## {path of its file, the autosave it is "to", the "ticket" it may land at,
## its moment "at", the edit "after" which it was held, its "size", and the
## "title" and saved model ("file") it was made as}, or {}.
## Written at an edit made [constant KEPT_ON_MS] after that one, as someone
## who keeps building has no other: a file of the model before one act is
## never written after it (savereview7), and one dropped at every edit kept
## none at all for a person who kept on (savereview8 F1).
var _held: Dictionary = {}
const KEPT_ON_MS := 500
## What the autosave's files beside it are called: [member _held]'s, and the
## worker's while it writes one ([method _snapshot_text]), "<autosave>.<usec>
## .part". Swept at start ([method _sweep_leftovers]).
const HELD_SUFFIX := ".held"
const PART_SUFFIX := ".part"


## [member _held] written over its autosave now, at an edit [constant
## KEPT_ON_MS] after the one that overtook it, under the name and file it was
## made as; let go where a write of the file or a Save came since, or the
## model is no longer that one ([method _still_made_as]).
func _land_held() -> void:
	if _held.is_empty():
		return
	_written.lock.lock()
	var ticket: int = _written.ticket
	var saving: int = _written.saving
	_written.lock.unlock()
	if ticket != int(_held["ticket"]) or saving > 0 or not _still_made_as(_held):
		_drop_held()
		return
	if Time.get_ticks_msec() - int(_held["after"]) < KEPT_ON_MS:
		return
	var held: Dictionary = _held
	_held = {}
	var path: String = str(held["to"])
	if not _moved_over(str(held["path"]), path, str(held["sha"]), held.get("journal", {})):
		return
	_tell_page_wrote_as(path, int(held["size"]), str(held["sha"]))
	_keep_own_file(str(held["title"]), str(held["known_sum"]), str(held.get("md5", "")),
		str(held.get("doc", "")), bool(held.get("as_opened", false)))
	_unwritten_at = int(held["at"])


func _drop_held() -> void:
	if _held.is_empty():
		return
	DirAccess.remove_absolute(str(_held["path"]))
	_held = {}



## Whether the model changed after the moment [param got]
## ([method _snapshot_text]'s) was taken at.
func _changed_since(got: Dictionary) -> bool:
	var then: Array = got["moment"]
	var now: Array = _model_now()
	return now[0] != then[0] or now[1] != then[1] or not is_same(now[2], then[2]) \
		or _dirty_at != int(got["dirty_at"])


## The model's text as [method to_text] makes it, of the model as it is at one
## moment: a snapshot of it taken a slice of [param pace] at a time
## (BrickWorld.snapshot_paced, [method _snapshot_store]) and the text made
## from that on a worker, so no frame holds more than a slice of it. {} once
## [param still] says, as a slice begins, that it is not wanted, or another
## model is on the baseplate. Else {"text"; "moment" ([method _model_now] at
## the snapshot), "dirty_at" and "at" (ms) then, "title"}. [param worked_at],
## when valid, gives to_text's [param worked] at the moment, on this thread.
## [param form]: to_text's text ([constant MADE_TEXT]), with what the model
## is beyond its parts ([constant MADE_IDENTITY], [method _with_identity]),
## or what Save writes of it ([constant MADE_SAVED], [method _saving] and
## [method _with_bom]).
##
## Given [param write_to] (the autosave's path) the saved form is written
## beside it on the worker as [method _write] writes it, and no "text":
## "part", that file, and its "size", with the "ticket" and "edits" of the
## moment, for [method _land] to move over it; or "refused" saying why (a
## model of no parts over one with some), or neither for a write of the same
## file or a Save made since the moment. [param kept_apart]: a text for the
## app's own models ([method _metas_asked]).
func _snapshot_text(title_now: String, with_steps: bool, worked_at: Callable,
		pace: FramePace, still: Callable, write_to: String = "", form: int = MADE_TEXT,
		patch_or_stop: bool = false, kept_apart: bool = false) -> Dictionary:
	# The file's ticket as it begins, with the title it is begun under: a
	# write of the file or a Save under another name while the snapshot is
	# taken is newer than all of it. Taken at the moment, a Save As made in
	# the slices let the old name's autosave land after it (autosave_bytes,
	# edit then Save; savereview7, save as 1 frame into the making).
	var file: Written = _written
	file.lock.lock()
	var ticket: int = file.ticket
	file.lock.unlock()
	# And the saved model it is, with the title: what the autosave is written
	# as ([method _keep_own_file]), so it lands only while it is still that.
	# With the bytes of that file the work is made against, as known at its
	# moment: said beside it, what a restore checks the file by.
	var known: String = _known_path
	var known_sum: String = _known_sum
	# And the document it is, said in the record with them.
	var doc: String = doc_id
	var copies: Array = await world.snapshot_paced(pace, still)
	if copies.is_empty():
		return {}
	# The moment: this frame, the snapshot's last.
	var began: int = Time.get_ticks_usec()
	var worked: Dictionary = worked_at.call() if worked_at.is_valid() else {}
	var twin: ModelStore = _snapshot_store(copies[0], copies[1], kept_apart)
	# A version of the library at the moment (PartLibrary.begin_reading), all
	# the writer reads of it: a part made while it writes waits for nothing,
	# where it waited for the autosave (twofix2 N1).
	var reading: PartLibrary = library.begin_reading()
	twin.library = reading
	for copy: Variant in copies:
		if copy is BrickWorld:
			(copy as BrickWorld).library = reading
	twin._patch_or_stop = patch_or_stop
	# And the autosave's journal as the work is at the moment ([method journal_said]):
	# written beside it as it lands ([method _land]), never into it.
	var got: Dictionary = {"moment": _model_now(), "dirty_at": _dirty_at,
		"at": Time.get_ticks_msec(), "title": title_now, "file": known, "known_sum": known_sum,
		"doc": doc, "journal": journal_said(title_now) if not write_to.is_empty() else {},
		"as_opened": _as_it_opened()}
	var said: Dictionary = world.snapshot_said.duplicate()
	said["store_ms"] = (Time.get_ticks_usec() - began) / 1000.0
	var edits: int = file.edits()
	# The worker's own file beside the autosave, landed on this thread
	# ([method _land]): one a making, as one let go may still be writing.
	var part: String = "" if write_to.is_empty() \
		else "%s.%d%s" % [write_to, Time.get_ticks_usec(), PART_SUFFIX]
	# Another model put on the baseplate meanwhile moves the ticket
	# ([method _model_left]): this one's text is not written over its autosave.
	var made_form: int = MADE_SAVED if not write_to.is_empty() else form
	var sent: int = Time.get_ticks_usec()
	var made: Dictionary = await WorkerTasks.awaited(func() -> Variant:
		return twin._made_on_worker(title_now, with_steps, worked, made_form, write_to, ticket, file,
			part),
		"write the model's file", reading)
	said["worker_ms"] = (Time.get_ticks_usec() - sent) / 1000.0
	last_snapshot = said
	# Its world gone while the worker wrote (its tab closed, the window gone):
	# nothing of it lands, and nothing reads the world freed. Read, it crashed
	# a probe that closed the window with a hidden castle's autosave on a
	# worker (docedit8, editrev5's quit case, 1 run in 3).
	if not is_instance_valid(world):
		WorkerTasks.let_go(copies)
		if not part.is_empty():
			DirAccess.remove_absolute(part)
		return {}
	if world.generation() == copies[0].generation():
		_took_from(twin)
	else:
		made = {}
	WorkerTasks.let_go(copies)
	if made.is_empty():
		if not part.is_empty():
			DirAccess.remove_absolute(part)
		return {}
	got.merge(made)
	got["ticket"] = ticket
	got["edits"] = edits
	if made.has("count"):
		_save_counted = [made["text"], made["count"], made["lines"], made["packed"], made["sha"],
			made["md5"]]
	return got


## A store of the model as it is now, for its text to be made from on a worker
## while the model goes on changing ([method _snapshot_text]): the world's
## snapshot [param stand] (BrickWorld.snapshot_paced) its world and
## [param home] its model as built, and everything else the writer reads of
## this store copied now, each table its own; each part held and not shown
## ([method _held_placements]) its own copy. The app's own lines are worked
## out now, on this thread, as the writer worked them out from the live model
## ([method _metas_asked]: a motion's joint found again, the pins). It hooks
## nothing into the builder, and reads of it only the covers its worker's
## cache keeps (Builder.boxes_for). [param kept_apart]: for the app's own
## models.
func _snapshot_store(stand: BrickWorld, home: BrickWorld, kept_apart: bool = false) -> ModelStore:
	var twin := ModelStore.new()
	twin._is_snapshot = true
	twin._source_lock = _source_lock
	twin.keeps = false
	twin.read_only = read_only
	twin.library = library
	twin.builder = builder
	twin.scenery = scenery.duplicate()
	twin.title = title
	twin.emptied = emptied
	var copies: Dictionary = {}
	var coming: Array[LdrModel.Placement] = []
	for placement: LdrModel.Placement in awaited:
		coming.append(_placement_copy(placement, copies))
	twin.awaited = coming
	twin._absent = _absent.map(func(placement: LdrModel.Placement) -> LdrModel.Placement:
		return _placement_copy(placement, copies))
	twin._awaited_in = _awaited_in
	twin._held_files = _held_files.duplicate(true)
	var source: SourceFile = _live_source()
	if source != null:
		for placement: LdrModel.Placement in source.not_shown:
			_placement_copy(placement, copies)
		twin._source = source.snapshot(copies)
	twin._opened_in = _opened_in
	twin._writing_whole = _writing_whole
	twin._left_out_said = _left_out_said.duplicate()
	twin._lifted_by = _lifted_by
	twin._metas_read = _metas_read
	twin._metas_in = _metas_in
	twin._eol_opened = _eol_opened
	twin._bom_opened = _bom_opened
	twin.last_whole = last_whole
	twin.moved = moved.duplicate()
	twin.bin_sets = bin_sets.duplicate()
	twin.credit = credit.duplicate(true)
	twin.credit_given = credit_given
	# Who made it, as the live model says now, on this thread: the twin's whole
	# answer ([member made_with]), never worked out again from the history.
	twin._made = made_with
	twin.reference = reference.duplicate(true)
	twin.remixed_from = remixed_from
	twin.remixed_from_version = remixed_from_version
	twin.share_id = share_id
	twin._metas_then = _metas_asked(source, kept_apart)
	# A lock's part numbered again since (an undo put it back under a new
	# number, Builder._live) is found now, on this thread, in the snapshot's
	# own copy of the locks: on the worker the twin asks the live builder
	# nothing but covers ([method _lock_lines]).
	if stand.motions != null and builder != null:
		for lock: Motions.Lock in stand.motions.locks:
			for joint: Motions.Joint in [lock.a, lock.b]:
				if joint.lead != 0 and stand.get_brick(joint.lead) == null:
					joint.lead = builder._live(joint.lead)
	twin.world = stand
	twin._home = home
	if home != null:
		home.held = twin._held_placements
		home.names_held = twin.names_held
	return twin


## How the last text made from a snapshot went, for a probe to weigh
## (BrickWorld.snapshot_said, and "store_ms", its moment's copy of this store,
## and "worker_ms", the text made on a worker).
var last_snapshot: Dictionary = {}


## Whether this store is a snapshot's ([method _snapshot_store]): written from
## on a worker, never written to the person's files by itself.
var _is_snapshot: bool = false
## A snapshot store's model as built while a section is broken out
## (BrickWorld.snapshot_paced's home), null otherwise.
var _home: BrickWorld = null
## A snapshot store's [method _metas_asked], worked out at its moment.
var _metas_then: Dictionary = {}
## A snapshot store asked for someone else's file written back as it was
## alone ([method _text_paced]): no text where it cannot be, as [method
## paces] finds it, and the order is worked out over frames for it then.
var _patch_or_stop: bool = false


## [param placement] copied, every field its own, kept in [param copies]
## (placement -> its copy): a snapshot's ([method _snapshot_store]). A step
## edit numbers a held part's placement in place (AuthorSteps.held_name).
static func _placement_copy(placement: LdrModel.Placement, copies: Dictionary) -> LdrModel.Placement:
	if copies.has(placement):
		return copies[placement]
	var copy := LdrModel.Placement.new(placement.part_id, placement.color_code,
		placement.transform, placement.step)
	copy.group = placement.group
	copy.unit = placement.unit
	copy.mirrored = placement.mirrored
	copy.local = placement.local
	copy.frame = placement.frame
	copy.line = placement.line
	copy.copy = placement.copy
	copy.copies_in = placement.copies_in.duplicate(true)
	copy.within = placement.within
	copy.built = placement.built.duplicate(true)
	copy.origin = placement.origin
	copy.reference = placement.reference
	copy.landed = placement.landed
	copy.held_key = placement.held_key
	copies[placement] = copy
	return copy


## The forms of a text [method _snapshot_text] makes.
const MADE_TEXT := 0
const MADE_IDENTITY := 1
const MADE_SAVED := 2


## On a worker, a snapshot store's ([method _snapshot_text]): the text in
## [param form], and given [param path] its saved form written as [method
## _write] writes it to [param part] beside it, for [method _land] to move
## over it; not written once a write of the file or a Save came since
## [param ticket] (in [param file]).
func _made_on_worker(title_now: String, with_steps: bool, worked: Dictionary, form: int,
		path: String, ticket: int, file: Written, part: String = "") -> Dictionary:
	var made: Array = []
	_source_lock.lock()
	# Asked for the patch alone, as paces() tests it: where _text_into writes
	# the file whole whatever its patch, the patch made first, as paces does.
	if _patch_or_stop and (_writing_whole or not write_over_files):
		if _source_text(title_now) == null:
			_source_lock.unlock()
			return {"unpatched": true}
		_patch_or_stop = false
	_text_into(made, title_now, with_steps, worked)
	if made[0] == null:
		_source_lock.unlock()
		return {"unpatched": true}
	var text: String = str(made[0])
	if form == MADE_IDENTITY:
		text = _with_identity(text)
	elif form == MADE_SAVED:
		text = _with_bom(_saving(title_now, with_steps, text))
	_source_lock.unlock()
	if path.is_empty():
		# A save's text: its parts counted here too, for the version it
		# is kept as (ModelVersions.keep), 300 ms of Orthanc's Save; and
		# its placing lines, what the store knows the saved file by
		# (know), read back from the file on the main thread before.
		# And on the web its bytes' hash, which the page is told
		# ([method _tell_page_wrote]): 663 KB of Orthanc's off the frame.
		# And their MD5, what the store knows the file's bytes by
		# ([member _known_sum]).
		if form == MADE_SAVED:
			var utf8: PackedByteArray = text.to_utf8_buffer()
			# And their SHA-256 everywhere: what the file is known by once
			# written ([FileBinding]), and on the web what the page is told.
			return {"text": text, "count": ModelStore.count_in(text), "lines": _brick_lines(text),
				"packed": utf8.compress(FileAccess.COMPRESSION_GZIP),
				"sha": sha256_of(utf8), "md5": md5_of(utf8)}
		return {"text": text}
	var out: Dictionary = {"wrote": -1, "refused": ""}
	# Not written at all once a write of the file or a Save has come since
	# the moment: [method _land] would not land it.
	file.lock.lock()
	var wanted: bool = file.ticket == ticket and file.saving == 0
	file.lock.unlock()
	if not wanted:
		# Made again once it may be: dropped while a Save of the same name
		# was made, the autosave stayed without the edit until the next one.
		out["edited"] = true
		return out
	if not emptied and not _has_parts(text) and FileAccess.file_exists(path) \
			and _count_bricks(path) > 0:
		out["refused"] = ("Not saved: there are no parts on the baseplate, and “%s” has %d. "
			% [title_now, _count_bricks(path)]
			+ "Clear the baseplate first if it is meant to be empty.")
		return out
	# Written beside it, whole; moved over it on the main thread (as
	# PartForge moves a part's file), so it lands between frames, with what
	# the person did since known, and nothing meets it half written.
	var bytes: PackedByteArray = text.to_utf8_buffer()
	var written: FileAccess = FileAccess.open(part, FileAccess.WRITE)
	if written == null:
		return out
	written.store_buffer(bytes)
	written.close()
	out["part"] = part
	out["size"] = bytes.size()
	# Their SHA-256: what the journal names this autosave by ([constant
	# JOURNAL_FILE]), and on the web what the page is told.
	out["sha"] = sha256_of(bytes)
	# And their MD5, which the record beside the autosave names it by
	# ([method _keep_own_file]): hashed here, off the frame it lands in.
	out["md5"] = md5_of(bytes)
	return out


## What a snapshot store's write said of itself, as this store's own: how the
## last write of someone else's file was made, what it kept, and what it
## leaves out, said once.
func _took_from(twin: ModelStore) -> void:
	last_whole = twin.last_whole
	var source: SourceFile = _live_source()
	if source != null and twin._source != null:
		source.kept_why = twin._source.kept_why
		source.kept_counts = twin._source.kept_counts
		if not twin._left_out_later.is_empty():
			_say_left_out(source, twin._left_out_later)


## The autosave's file, written on the main thread and from a snapshot on a
## worker ([method _made_on_worker]): each write under [member lock], and
## [member ticket] moved by each, so a snapshot's write made after a newer
## one (write_now as a page reloads) is not made.
class Written extends RefCounted:
	var lock := Mutex.new()
	var ticket: int = 0
	## Saves being made ([method ModelStore.save_as_paced]), under [member
	## lock]: no autosave is written meanwhile. The save holds every change,
	## and the autosave after it says its name.
	var saving: int = 0
	## The model's edits ([method ModelStore.touch]) counted, under a lock
	## of their own: an edit never waits on a worker's write.
	var _edits_lock := Mutex.new()
	var _edits: int = 0

	func edited() -> void:
		_edits_lock.lock()
		_edits += 1
		_edits_lock.unlock()

	func edits() -> int:
		_edits_lock.lock()
		var count: int = _edits
		_edits_lock.unlock()
		return count


var _written := Written.new()
## Held while a snapshot's text is made on a worker ([method _made_on_worker])
## and while the file's reads are changed in place ([method _put_moved]),
## which a snapshot shares: a read's part never changes under the text.
var _source_lock := Mutex.new()


## Write the working model now rather than when it settles, as a reload
## is about to take the page away (UpdateOffer). The file to wait on until
## it is stored (ModelStore.stored), or "" when there is nothing to keep.
func write_now() -> String:
	if not keeps or read_only:
		return ""
	# Half a model being laid is not written over the working model.
	if laying:
		return own_autosave() if FileAccess.file_exists(own_autosave()) else ""
	# A change made this frame, before the watch has had its turn.
	_hear()
	# One being made a slice at a time is not written yet: written now, and
	# the one going let go. Nobody's model is never written ([member unkept]).
	if (_pending or _autosaving) and not _unkept_now():
		_pending = false
		_autosaving = false
		_autosaves += 1
		_autosave_is_model = _write(own_autosave(), title)
		_unwritten_at = -1
	return own_autosave() if FileAccess.file_exists(own_autosave()) else ""


## The working model written by the next [method tick], not once the change
## has settled: over frames when it is big, as tick writes one. A model just
## opened from the page's address is (Main._address_once_kept), which lets
## the address go once it is kept ([method written], [method stored]):
## written in one go ([method write_now]) a big set held a frame for it, 512
## ms in a browser for 1,327 parts (progress_check, 2026-10-15).
func write_soon() -> void:
	if _pending:
		_dirty_at = mini(_dirty_at, Time.get_ticks_msec() - AUTOSAVE_DELAY_MS)


## Whether the working model, as it is now, is written to the autosave (its
## way into the browser's storage is [method stored]'s), or is never written
## by this run.
func written() -> bool:
	return not keeps or read_only or _unkept_now() or (not _pending and not _autosaving and not laying)


## Whether the model on the baseplate is nobody's to keep now ([member unkept]).
func _unkept_now() -> bool:
	return unkept.is_valid() and bool(unkept.call())


## Restore the working model from the last session, if there is one. How
## many of its parts come back: put down now, or on their way (on the web,
## parts not fetched yet go down as they arrive, and nothing may be opened
## over them meanwhile). 0 when there is none, or none of it can be had.
##
## Main opens the sample car when this is 0, and the car's autosave wrote
## over the working model a few seconds later: one none of whose parts were
## in this build's catalogue went for good, and nothing said so. So a model
## with parts that cannot be opened is kept first, as it was, among the
## person's models ([method _keep_unopened]).
##
## The newest of the autosave and the saved model it is: a Save after the last
## autosave landed is brought back from its file ([method _saved_since]).
func restore() -> int:
	_saves_said = {}
	_landed = ""
	var newer: Dictionary = _saved_since()
	if not newer.is_empty():
		_restore_begun()
		var back: int = _restored_from_save(newer, open(str(newer["path"])))
		if back >= 0:
			return back
	var text: String = _autosaved()
	return _restored(text, open_text(text, autosave().get_file())) if not text.is_empty() else 0


## [method restore], once what the parts the model carries are drawn from has
## been fetched, where this build has not got it (on the web: [method
## open_text_fetched]). What the app does at start-up. [param file]: the
## person's file the tab was bound to when it was left (Main._home_file_left),
## "" for none: its work is kept as that file is, whoever wrote it, and read
## from the file itself when it is that file ([method _work_or_file]).
## [param dotted]: the tab said it had unsaved changes when it was left
## (tabs.json's "dirty"), so an older build's floor line is its own
## ([method same_model]'s floor_may_go).
func restore_fetched(file: String = "", dotted: bool = false) -> int:
	# The start's own open, carried past the save's fetch (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	_saves_said = {}
	_landed = ""
	var newer: Dictionary = _saved_since()
	if not newer.is_empty():
		_restore_begun()
		var back: int = _restored_from_save(newer, await open_fetched(str(newer["path"])))
		if back >= 0:
			return back
	var text: String = _autosaved()
	if text.is_empty():
		return 0
	var opened: String = _work_or_file(text, read_kept(autosave()).model, file, dotted)
	return _restored(text, await open_text_fetched(by, opened, autosave().get_file(), null, null, "",
		not file.is_empty()))


## A window's other document brought back from its own journal (documents step
## 5: a tab tabs.json lists at a start, or a closed tab reopened): [param text]
## the work as the journal kept it, [param said] what bound it then ([method
## journal_said]: its file and the bytes it was made against). Bound as the
## tab's own autosave is by its journal ([method _bind_restored]): known as its
## file when the file still holds those bytes, else bound unread, and Save
## asks. How many parts came back, as [method restore_fetched] says it.
## [param file]: the person's file the tab is bound to (DocView.disk), "" for
## none: the work kept as that file is, whoever wrote it ([method
## restore_fetched]'s); [param dotted] as there.
func restore_journal(text: String, said: Dictionary, file: String = "", dotted: bool = false) -> int:
	var by: Builder.Intent = Builder.carry()
	_saves_said = {}
	_landed = ""
	unrestored = ""
	left_empty = false
	_left = {"own": false, "said": "", "record": {}, "sum": "", "time": 0, "journal": said}
	var opened: String = _work_or_file(text, text.to_utf8_buffer(), file, dotted)
	return _restored(text, await open_text_fetched(by, opened, own_autosave().get_file(), null, null, "",
		not file.is_empty()))


## What [method _autosaved] does first, for a restore from a save: nothing
## said of the last start, and the autosave's leftovers swept.
func _restore_begun() -> void:
	unrestored = ""
	left_empty = false
	_sweep_leftovers(autosave())


## The working model's text from the last session, or "". "" too for one
## with no parts anywhere, which is begun again as it was left, under its
## name ([member left_empty]). One whose model places nothing, with a
## sub-model the file keeps that nothing places (its last copy taken off,
## kt5check F5), is opened, so the next save keeps that too
## ([method _restored]). "" for the first visit's car as it ships, byte for
## byte ([member first_visit_example]): nobody's model, which builds before
## simplestart2 wrote there once the store listened (a signed-in first visit),
## and which came back as the person's, unsaved, not an example (simplesave
## F1). The start then goes on as a first visit's: the model saved last, the
## bare baseplate of a signed-in start, or the car again, untouched.
func _autosaved() -> String:
	unrestored = ""
	left_empty = false
	var path: String = autosave()
	var kept: Kept = read_kept(path)
	# And the record and the journal beside it, with it: what binds the work it
	# holds ([method _bind_restored]), read before the open's waits.
	_left = _left_beside(kept)
	_sweep_leftovers(path)
	# The model's bytes, not the file's: an autosave an older build wrote with
	# its journal line first was never the example byte for byte (bindrev2 N3).
	if not kept.model.is_empty() and not first_visit_example.is_empty() \
			and kept.model == FileAccess.get_file_as_bytes(first_visit_example):
		return ""
	var text: String = LdrModel.text_of(kept.model) if kept.found else ""
	if text.is_empty() or LdrModel.placing_at(text) >= 0:
		return text
	var name: String = title_in(text, "")
	# A picture laid to build over comes back with it: the first thing a
	# person tracing a plan does, before any part.
	_begin_as(name if not name.is_empty() else UNTITLED, ReferenceImage.read(text))
	# And what the person set on it before any part, as naming it for the
	# work keeps (name_for_work): the colours hidden inside it and the sets
	# its bin was built from, each in the autosave. Begun afresh they were
	# gone after a reload (picrev AS0), with nothing to bring them back.
	var metas: MetaIndex = MetaIndex.of_text(text)
	hidden_scheme = HiddenColours.read_from(metas)
	bin_sets = SetBin.read_from(metas)
	_bind_restored(text)
	left_empty = true
	return ""


## What a making of the autosave at [param path] leaves beside it when the app
## is stopped before it lands: the worker's "<autosave>.<usec>.part" and the
## held "<autosave>.held" ([method _land]). Removed once the autosave itself
## is read, at start: by those names only, in its own folder, never another
## file; and none while this run makes or holds one of its own. Each kill in a
## making left its .part, up to the whole model's text (664 KB of Orthanc's),
## each under a name of its own, and nothing removed them (savereview9 F2).
func _sweep_leftovers(path: String) -> void:
	if _autosaving or not _held.is_empty():
		return
	var folder: String = path.get_base_dir()
	var own: String = path.get_file()
	for name: String in DirAccess.get_files_at(folder):
		if _left_by_autosave(name, own):
			DirAccess.remove_absolute(folder.path_join(name))


## Whether [param name] is a file a making of the autosave [param own] leaves
## beside it: "<own>.held", or "<own>.<digits>.part".
static func _left_by_autosave(name: String, own: String) -> bool:
	if name == own + HELD_SUFFIX:
		return true
	if not name.begins_with(own + ".") or not name.ends_with(PART_SUFFIX):
		return false
	var stamp: String = name.substr(own.length() + 1, name.length() - own.length() - 1 - PART_SUFFIX.length())
	return not stamp.is_empty() and stamp.lstrip("0123456789").is_empty()


## The working model came back with no parts because it had none: the
## person left the baseplate empty (New, Clear, the last part taken off), or
## the tab was opened by New tab. Main shows it so, not the sample car a
## first visit is shown, which is what a reload after New brought back.
var left_empty: bool = false


## How many parts of [param text], opened as [param result], came back, the
## model kept first when none could be ([method restore]).
func _restored(text: String, result: Dictionary) -> int:
	# What is awaited is this model's only when it opened: one that did not
	# leaves the last model's there.
	var opened: bool = str(result["error"]).is_empty()
	# Nowhere else but the autosave, perhaps never saved.
	if opened:
		_opened_whole = -1
		_autosave_is_model = true
		# Nor is its text a file of the person's: a save works it out.
		world.outside += 1
		# Which saved model it is, if any: as the tab kept it.
		_bind_restored(text)
		# Opened from a file it went by the name of (journal_said): that file's
		# still, whatever the work says on its lines of the app's (_meta_families).
		var source: SourceFile = _live_source()
		var journal: Dictionary = _left.get("journal", {})
		if source != null and journal.has("file_name"):
			source.file_name = str(journal["file_name"])
			source.file_says = str(journal.get("file_says", ""))
			source.kept_copy = bool(journal.get("kept_copy", false))
			# The work of the app's own copy says the person's line in its
			# place (_meta_families), and is read as that line's file.
			if journal.has("file_had"):
				source.file_had = str(journal["file_had"])
				if not source.kept_copy:
					source.from_file_line = source.file_had
			# Its Library credit given again, as at the file's open: its work
			# carries none (credit_given, Main._credit_from_disk).
			# Once: a kept copy's open asked already (_open_into), and a desktop
			# tab's restore asks nowhere else (Main._load_journal asked again,
			# and its reset blanked the first's credit: creditreview).
			if brought_opened.is_valid() and not source.file_name.is_empty() \
					and _credit_asked != model_now():
				_credit_asked = model_now()
				brought_opened.call_deferred(self, text, source.file_name)
	var back: int = int(result["placed"]) + (awaited.size() if opened else 0)
	if back > 0:
		return back
	var parts: int = count_in(text)
	if parts > 0:
		# Never said with no reason: "could not be opened: ." was all one
		# whose sub-model nothing placed was told (sfreview F2).
		var why: String = str(result["error"])
		_keep_unopened(text, why if not why.is_empty()
			else "none of its %d parts came back" % parts)
	elif opened:
		# A model that places nothing, as the person left it: begun again so,
		# its file kept for the next save, the blocks it keeps with it, not
		# the sample in its place (sfreview F2).
		left_empty = true
	return back


## What the person is told when the working model could not be opened at
## start-up and was kept ([method restore]), or "".
var unrestored: String = ""
## The working model could not be opened at start-up, and was kept: Main
## says so above the model, in [param words].
signal not_restored(words: String)


## Keep [param text], the working model that could not be opened, where the
## person finds their models (File › Open, and Download my models on the
## web), under its name and "- could not open"; or nowhere new when it is
## saved as it is already. A later build that has its parts opens it. When it
## cannot be written anywhere, this tab keeps no working model, so the file
## is not written over either.
func _keep_unopened(text: String, why: String) -> void:
	var name: String = title_in(text, "")
	if name.is_empty():
		name = "Working model"
	var kept: String = name
	var same: String = saved_path(name)
	if not FileAccess.file_exists(same) \
			or _brick_lines(FileAccess.get_file_as_string(same)) != _brick_lines(text):
		kept = unused_name("%s - could not open" % name)
		# Written apart from the model, as keep_unopened_copy writes a link's:
		# never its file. Bound to it (_store), Save of the model called as the
		# work wrote the person's new work over the only copy of what this build
		# could not open (bindrev2 N2).
		if not NewerBuild.may_write(saved_path(kept)) or not _write_saved(saved_path(kept), text):
			keeps = false
			# Whole sentences, so each language words its own tab and window
			# (a German "dieser Tab", "dieses Fenster"), not a word put in.
			unrestored = ("Your last model, “%s”, could not be opened: %s. It could not be "
				+ "copied anywhere, so it is left as it was and this tab keeps nothing "
				+ "until it is reloaded." if OS.has_feature("web") else "Your last model, “%s”, "
				+ "could not be opened: %s. It could not be copied anywhere, so it is left as it "
				+ "was and this window keeps nothing until it is reloaded.") % [name, why]
			push_warning("could not keep the working model that did not open: " + why)
			not_restored.emit(unrestored)
			return
		# The account is sent it too (CloudModels), as any save of the person's.
		kept_save.emit(saved_path(kept))
	# As File › Open lists it: by its file's name.
	unrestored = ("Your last model, “%s”, could not be opened: %s. It is kept as it was, "
		+ "as “%s” in File › Open.") % [name, why, saved_path(kept).get_file().get_basename()]
	push_warning("the working model did not open (%s); kept as %s" % [why, saved_path(kept)])
	not_restored.emit(unrestored)


## Save the model on the baseplate in the person's models as [param name]:
## never over a saved model that is not this one unless [param over], the
## person having chosen to replace it ([method _saved_over_another]).
## A link's model ([param text], called [param name]) that could not be
## opened here because none of its parts can be shown in this build, kept in
## the person's models as it was shared: under a name no saved model has,
## credited to the link [param remix] (its version [param remix_version],
## [param credited]) as a copy saved here is, so a later build that has its
## parts opens it. Its file's name, or "" when it could not be written. Not a
## save of the model on the baseplate, which goes on being the model it was
## ([member _known_path] untouched). Kept nowhere, the link's parts were in no
## file while the example car stood in its place (viewreview F2).
func keep_unopened_copy(text: String, name: String, remix: String, remix_version: int,
		credited: Dictionary) -> String:
	if read_only or count_in(text) <= 0:
		return ""
	var kept: String = unused_name(name)
	var path: String = saved_path(kept)
	var credited_text: String = with_share(text, "", remix, remix_version, credited)
	if not NewerBuild.may_write(path) or not _write_saved(path,
			credited_text if kept == name else retitled(credited_text, kept)):
		return ""
	# The account is sent it too (CloudModels), as any save of the person's.
	kept_save.emit(path)
	return path.get_file().get_basename()


## [param to]: the file to write, the model's own ([method save_target]) for
## the person's Save; else the file [param name] names (Save as).
func save_as(name: String, over: bool = false, to: String = "") -> bool:
	if _safe_name(name).is_empty():
		return false
	var path: String = to if not to.is_empty() else saved_path(name)
	if _saved_over_another(path, name, over) or _saved_over_elsewhere(path, name):
		return false
	var was: Array = [title, _known_path]
	var replaced: String = _replacing(path)
	# Unedited since its file was read or written: that text, and nothing
	# worked out. Otherwise pre261's save, as it was.
	var moment: Array = _moment()
	var as_kept: bool = _kept_now(path, name)
	# Into the app's own models, which open by the title line: the name said
	# there (_metas_asked).
	if (_store_bytes(path, _kept_bytes, true, "", true, over) if as_kept
			else _write(path, name, true, "", true, true, over, path.begins_with(SAVE_DIR))):
		title = name
		# The name it is bound under now (save_target).
		binding.name = name
		example = false
		named_unsaved = false
		_views_kept = world.saved_views
		_lights_kept = world.scene_lights
		_program_kept = world.program
		_keep_stored(path.get_base_dir(), name, moment)
		_saved_beside(replaced)
		_autosave_follows(was)
		_say_saved(name, str(was[1]).is_empty())
		return true
	return false


## Whether the last save was the model's first: it had no file of its own
## before it. Main offers Share it once then (firstshare).
var first_save: bool = false


## [signal saved], and on the web the page told ([constant SAVED_JS]);
## [param first]: the model had no file of its own before ([member first_save]).
func _say_saved(name: String, first: bool) -> void:
	first_save = first
	made_again = lost_elsewhere
	lost_elsewhere = false
	if OS.has_feature("web") and keeping_by_name:
		JavaScriptBridge.eval(KEPT_JS, true)
	elif OS.has_feature("web"):
		JavaScriptBridge.eval(SAVED_JS, true)
	saved.emit(name)


## The autosave written again at the next frame when a save changed the
## model's name or the saved model it is: a reload brings it back under the
## name it was saved as, Saving into that file. A save wrote nothing to it,
## so a link's copy saved as "Train (copy)" after its autosave was written
## came back as "Train", and Save wrote it over the person's own Train
## (viewreview F1, 2026-11-24). No change to the model: nothing else is
## marked so.
func _autosave_follows(was: Array) -> void:
	if was[0] == title and was[1] == _known_path:
		return
	_pending = true
	# The autosave says the name: one made before it is not written now,
	# however late (an edit only defers it, AUTOSAVE_BEGIN_BY_MS). The save
	# holds every change, and the next autosave is made at once; written,
	# the old name's went in between (autosave_bytes, edit then Save).
	_written.lock.lock()
	_written.ticket += 1
	_written.lock.unlock()
	_drop_held()
	_autosave_is_model = false
	_dirty_at = mini(_dirty_at, Time.get_ticks_msec() - AUTOSAVE_DELAY_MS)


## Write the model on the baseplate to [param path] in the person's models
## as Save writes them (kept as a version, never empty over a model with
## parts, the page told), with its build steps, and without making it the
## model's name: save_model over MCP, which names a file of its own.
##
## Through the gate ([method _gate_write]), in the frame it writes: the
## model's own file only while it holds what this window knew, a file this
## document wrote before only while it holds that, any other only when it is
## not there. The model's own file ([member binding]), or its title's while it
## has none, is the model once written; another is written apart from it and
## known by this model ([member _apart]), the model's own file still watched
## for saves from elsewhere.
func save_file(path: String, file_title: String = "Model") -> bool:
	var moment: Array = _moment()
	var as_kept: bool = _kept_now(path, file_title)
	# The model's own file: what was written is the moment's file. Another
	# file of it leaves that as it was, and holds nothing of what it wrote.
	var own: bool = is_own_file(path) or (binding == null and path == saved_path(file_title))
	var replaced: String = _replacing(path)
	var ok: bool = _store_kept(path, own) if as_kept else _write(path, file_title, true, "", own, own)
	if ok:
		_views_kept = world.saved_views
		_lights_kept = world.scene_lights
		_program_kept = world.program
		if own:
			_keep_stored(path.get_base_dir(), file_title, moment)
	if not own:
		if ok:
			_saved_as = path
	elif ok:
		_saved_beside(replaced)
	return ok


## The file on the person's computer the model on the baseplate was opened from
## (ModelBar.bind_file), "" for none: one this open read, so a Save with no
## edit since leaves it as it is ([method unedited_from]).
var file_opened: String = ""


## Whether the model is as it was opened from the file at [param path], which
## holds what was read: a Save then has nothing to write there, and writes
## nothing, byte for byte the person's (self_attack). Written, an unedited
## telescope.mpd lost its first line's description and gained STEP and COPY
## lines (deskfiles).
func unedited_from(path: String, known: FileBinding) -> bool:
	return not path.is_empty() and path == file_opened and _as_it_opened() and known != null \
		and FileAccess.file_exists(path) and known.holds_known()


## What the person's file the model opened from calls it on its first line, to
## head a write of that file: its own description kept, never the file's name
## the model is called by (ModelBar.file_title); [param name] where the file
## said none or the model was not opened from a file of the person's. Asked of
## the file's source as it was written (SourceFile.said_title), an edited
## telescope.mpd, written whole, was headed "My scope" all the same.
func heading_for(name: String) -> String:
	return file_heading if (not file_opened.is_empty() or heading_kept) and not file_heading.is_empty() \
		else name


## A model a start brought back bound to a file of the person's, called by its
## tab's name (Main.restore_tabs, _load_journal): a write of the file is headed
## as its text heads it ([method heading_for]), never by that name. Not
## [member file_opened], which says an unedited Save writes nothing, and the
## work brought back may hold changes the file has not (deskreopen).
var heading_kept: bool = false


## Called [param name], its tab's name (the file's, or one typed since), by a
## start that brought it back bound to a file of the person's ([member
## heading_kept]): the name no write of it says, as the open of that file made
## it ([method _metas_asked]). Left the name its work's first line gave, the
## next write of a Red car brought back so said "Red car", and the start after
## put the dot on it.
func called_as_bound(name: String) -> void:
	title = name
	heading_kept = true
	var source: SourceFile = _live_source()
	if source != null:
		source.own_title = name


## What the file the last open read calls its model on its first line, "" for
## none ([method heading_for]).
var file_heading: String = ""


## Whether the model on the baseplate was opened from a file someone else
## wrote: its own model's head names an author other than Brickworks, or
## none (LdrModel.author, _open_into's foreign); a sub-model's Author line
## says nothing of the file. Its parts are where its author put them, and its
## open offers to move none (SeatOffer.check_opened).
var someone_elses: bool = false


## Whether the model goes by the name of the file it was opened from
## (SourceFile.file_name), not renamed since: kept by that name or by none,
## never numbered (KeepByName.keepable).
func named_by_file() -> bool:
	var source: SourceFile = _live_source()
	return source != null and not source.file_name.is_empty() and title == source.file_name


## The title a file given back to the person is written with, [param name]
## the model's (File › Export): while the model goes by its file's name, what
## that file says itself, read at its open (SourceFile.file_says), so the
## export keeps every line the file had and says no name of the app's: its
## file's name says it. Else [param name], said on a line of the app's
## (TITLE_META) where the title line says another. Two OMR files headed "0
## main" came back as main.mpd and main 2.mpd, the second with "0 !BRICKWORKS
## TITLE main 2" in it (APP_UX15 F1).
func title_given(name: String) -> String:
	var source: SourceFile = _live_source()
	if source == null or source.file_name.is_empty() or name != source.file_name:
		return name
	return source.file_says


## The model as it stands written by the person's Save to [param path], the
## file on their computer it is bound to (ModelBar.disk), and to no saved
## model of the app's: a saved model of another's had its name (ModelBar
## ._on_save). Saved work there, as [method save_file]'s file apart is, the
## page and the tab told as any Save tells them.
func saved_to_file(path: String, name: String) -> void:
	_saved_as = path
	_views_kept = world.saved_views
	_lights_kept = world.scene_lights
	_program_kept = world.program
	named_unsaved = false
	example = false
	_say_saved(name, not has_own_file())


## The last file [method save_file] wrote that is not the title's own: the
## model as it stands there is saved work ([method has_unsaved_work]).
var _saved_as: String = ""
## The views kept with the model (SavedViews) as it was opened or last saved
## to its file, in the window's coordinates: others now are work not saved.
var _views_kept: Array = []
## The lights placed in the model (SceneLights) as it was opened or last saved
## to its file, in the window's coordinates: others now are work not saved.
var _lights_kept: Array = []
## And the program for its motors (HubProgram), the same: it is in no part's
## line, so a program typed since a save was no work to lose, and New asked
## nothing (hpreview F2).
var _program_kept: String = ""
## What the open read of the model's lights (SceneLights.of_model): the lines
## it read, those it could not, and its sub-models' own, each as the file has
## them, written back with the lights wherever the model is written. The
## model's, not the tab's: kept for the world's generation the model was laid
## in ([member _lights_in]) and asked for only through [method _lights_now],
## so whatever empties the world or lays another model in it (Clear, a mosaic,
## Brick Art, a design asked for, another open) leaves them behind without
## being told to, as [member _absent] are. Kept in this tab before, a Clear
## wrote the cleared model's lines into the next model's file (lreview,
## 2026-11-07).
var _lights_read: Dictionary = {}
var _lights_in: int = -1
## The open's one reading of the app's own lines in the model's file
## (MetaIndex), each line a reader took marked so: those none took are
## written back as the file had them, where it had them, wherever the model
## is written (MetaIndex.lines_for). The model's, kept for the world's
## generation it was laid in as [member _lights_read] is ([method _metas_now]).
var _metas_read: MetaIndex = null
var _metas_in: int = -1
## The line end of the file the model was opened from (MetaIndex.eol): the
## app's own file, written whole, is written in it too.
var _eol_opened: String = "\n"
## Whether that file began with a byte-order mark (LdrModel.text_of): the
## open reads past it, as every reader of the text does not, and a save of
## the model writes it back first ([method _write]).
var _bom_opened: bool = false
## The floor's line as the open settled it (ModelFloor.to_meta), when the
## file said none it could read: someone else's file is not given one while
## the model stands on that (an unedited save is the file, hscheck).
var _floor_unsaid: String = ""
## The light lines of the model on the baseplate its open could not read, in
## words (SceneLights.unread_words), for every way of opening to say: "" for
## none, and for a model that is not the one opened.
var lights_unread_words: String:
	get:
		return SceneLights.unread_words(_lights_now().get("why", {}))


## The motion lines of the model on the baseplate its open could not read,
## kept to be written back (Motions.unread_words): "" for none.
var motions_unread_words: String:
	get:
		if world == null or world.motions == null:
			return ""
		# And the lock lines it could not read (a joint locked, jointlock).
		var said := PackedStringArray()
		for words: String in [world.motions.unread_words(), world.motions.lock_unread_words()]:
			if not words.is_empty():
				said.append(words)
		return "; ".join(said)
## What the last write said of the joints of the model's motions whose part
## is gone ([method _motion_lines]): "" for none.
var motions_gone_words: String = ""


## The open's reading of the model's lights ([member _lights_read]) while the
## model on the baseplate is the one it was read with; {} once it is not.
func _lights_now() -> Dictionary:
	if world == null or world.generation() != _lights_in:
		return {}
	return _lights_read


## The open's reading of the app's lines ([member _metas_read]) while the
## model on the baseplate is the one it was read from; null once it is not.
## The page pictures the file was opened with has (LDraw's !DATA named
## brickworks-page-...), by name, lower case, every page's and not the
## model's alone: a new one is given a name none of them has
## (BookletSheet.free_name).
func pictures_in_file() -> PackedStringArray:
	var metas: MetaIndex = _metas_now()
	return metas.pictures if metas != null else PackedStringArray()


func _metas_now() -> MetaIndex:
	if world == null or world.generation() != _metas_in:
		return null
	return _metas_read


## The model's program as this build cannot run it, kept in the file as
## written (ProgramLine.unread_words): "" for none.
var program_unread_words: String:
	get:
		var metas: MetaIndex = _metas_now()
		return ProgramLine.unread_words(world.program if world != null else "",
			metas.untaken(["PROGRAM"]) if metas != null else PackedStringArray())


## The view lines of the model on the baseplate its open could not read,
## kept in the file as they are, and those of a name an earlier one has
## (SavedViews.unread_words): "" for none.
var views_unread_words: String:
	get:
		var metas: MetaIndex = _metas_now()
		return SavedViews.unread_words(metas.untaken(["VIEW"]), metas.beaten(["VIEW"])) \
			if metas != null else ""


## The saved file the model on the baseplate is, as this tab or window last
## read or wrote it, so a save of it from another one is noticed: offered
## as a reload ([method saved_elsewhere]), and never saved over unasked.
## Saved models are the person's, shared by every tab and window on
## purpose; until 2026-10-13 one tab's Save went over another's in silence,
## and on the web the other tab's next autosave deleted it outright (the
## page's user:// sync, src/boot/shell.html).
##
## The one file Save writes over unasked: the saved model this one was
## opened from or last saved to, here or in this tab before a reload (the
## autosave's [constant OWN_FILE]); "" for a model that is no saved model
## (begun here, a file from elsewhere, a link's copy not saved yet, a set's
## version, an example). A saved model that merely has its name is another
## model, and Save asks first ([member taken]). It was the name alone: a
## link's copy brought back by a reload under the link's name wrote itself
## over the person's own model of that name (viewreview F1, 2026-11-24).
##
## Held as the document's [FileBinding] (docmodel.md, step 2): the file, and
## its bytes as this window last read or wrote them. Save writes its path, and
## every write of a person's file goes through [WriteGate], which compares the
## file with those bytes in the frame it writes. Null for no saved model.
## The name it is bound under ([member FileBinding.name]) is said by whoever
## binds it, and only an open, a Save, a Save as or a rename says a new one:
## filled from the title, a name typed in the field became the bound name at
## Keep mine or a restart, and Save wrote over another window's save of the
## file (bindrev F2).
var binding: FileBinding = null
## The binding's file, "" for none: what Main and the probes read.
var _known_path: String:
	get:
		return binding.path if binding != null else ""
## Its last write (s) as known; [constant UNREAD_TIME] when bound unread; 0
## for none.
var _known_time: int:
	get:
		return 0 if binding == null else (UNREAD_TIME if binding.unread else binding.known_mtime)
## And the MD5 of that file's bytes as this tab last read or wrote them ("" for
## none there then, or known unread): said beside the autosave with the work
## made against it, so a restore knows the file by its bytes, not as found
## ([method _bind_restored]).
var _known_sum: String:
	get:
		return "" if binding == null or binding.unread else binding.known_md5
## The files this model wrote that are not its own ([member binding]), each
## as its [FileBinding]: a session's save_model to a name of its own. Written
## again only while they hold what was written there. They are the model's, as
## its own file is: let go with it when another model is put on the baseplate
## ([method _another_document]), put back with it by an undo
## ([method identity]). Kept by path whatever the model, a session that saved
## the person's First wrote Second into First.ldr once Second was open (gaterev
## G1). Keyed by the document's id instead, a Clear and its undo left the
## model with none, and a write that found none was written whatever the file
## held (bindrev F1): a file this model knows nothing of is written only where
## none is.
var _apart: Dictionary = {}
## Why the last save was not made, in words, or "".
var refused: String = ""
## The name the last save was refused because a saved model that is not
## this one has it ([member _known_path]), or "": the person is asked for
## another, or whether to replace that model (ModelBar).
var taken: String = ""
## A save was not made because another tab or window saved this model since
## this one read it: the person is asked which to keep (Main's ReloadOffer).
signal saved_by_another(name: String)


## The file a model called [param name] is saved in. Where the rule before
## restorefix3 named it otherwise ([method _safe_name_was]: a title over 60
## characters with a space at the 60th, or three spaces in a row) and that
## file is there, that file: the model saved there goes on saving there, with
## its versions, as every build before this one saves it. Named anew, its next
## Save wrote a second file beside the first with no word, two entries in File
## › Open that differ by a space no one sees, and Versions lost its history
## (rfrev3 L1a). Never renamed: a window of an older build names it the same,
## so the two still save one file.
## [param base] in the person's language, or the first "<base> 2", "<base> 3"…
## no saved model has: the name the studio keeps a model under with no
## question (KeepByName, the guided house's Save on its card). "" when all
## up to 999 are taken.
static func free_name(base: String) -> String:
	var wanted: String = TranslationServer.translate(base)
	if not FileAccess.file_exists(saved_path(wanted)):
		return wanted
	for n: int in range(2, 1000):
		var tried: String = "%s %d" % [wanted, n]
		if not FileAccess.file_exists(saved_path(tried)):
			return tried
	return ""


static func saved_path(name: String) -> String:
	var clean: String = _safe_name(name)
	var unmarked: String = _safe_name_unmarked(name)
	# Before restorefix3, which kept no marks either: its file by the rule of
	# its day, against that day's rule.
	var was: String = _safe_name_was(name)
	if was != unmarked and not was.is_empty() and FileAccess.file_exists(SAVE_DIR + was + ".ldr"):
		return SAVE_DIR + was + ".ldr"
	# A name with marks saved before they were kept (rel-m503 and before):
	# "Robin's tower" in "Robins tower.ldr". That file while nothing has the
	# name's own yet and its own title says the name: a model called "Robins
	# tower" is another, and "Robin's tower" saved now gets a file of its own.
	if unmarked != clean and not unmarked.is_empty() and not FileAccess.file_exists(SAVE_DIR + clean + ".ldr") \
			and _titled(SAVE_DIR + unmarked + ".ldr", name):
		return SAVE_DIR + unmarked + ".ldr"
	return SAVE_DIR + clean + ".ldr"


## Whether the model saved at [param path] says it is called [param name]
## (its head alone read).
static func _titled(path: String, name: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var said: String = title_in(file.get_buffer(4096).get_string_from_utf8(), "")
	return said.strip_edges() == name.strip_edges()


## The saved model listed as [param name] (an Entry's: its file's name, or
## the name its file says where that file is its own, [method _own_name]):
## its file. A model saved before [constant NAME_MARKS] is listed as
## "Robin's tower" from "Robins tower.ldr", and its Rename and Delete looked
## for "Robin's tower.ldr", which is not there.
static func listed_file(name: String) -> String:
	var bare: String = SAVE_DIR + name + ".ldr"
	if FileAccess.file_exists(bare):
		return bare
	var named: String = saved_path(name)
	return named if FileAccess.file_exists(named) else bare


## This tab now takes [param path] to hold what is on disk, the model called
## [param name] there ([member FileBinding.name]; "" for none said: only the
## name whose file it is addresses it).
func know(path: String, name: String = "") -> void:
	binding = FileBinding.read(path)
	binding.name = name


## The person chose to go on with the work on the baseplate over the file at
## [param path] as it is now (ReloadOffer's Keep mine): it is known so, and
## Save writes over it. And the choice is said beside the autosave
## ([constant OWN_FILE]), so the next start has nothing to ask: the autosave on
## disk holding the model, its record is written now with the file's bytes and
## the autosave's; otherwise the autosave is written soon, its record with it.
## Kept in this run only, a correct autosave bound unread was asked about at
## every start until the person edited or saved, Reload beside Keep each time
## (rfrev2 N2).
##
## [param seen]: the SHA-256 of the file the person was asked about (the
## offer's, ReloadOffer). Saved over again before the press, the file is known
## as those bytes, not as it is now: the next Save finds the third save there
## and asks again, never writing over what nobody was asked about.
##
## The model's name as that file goes on being what it was bound under: a
## name typed since stays a Save as (bindrev F2).
func keep_mine(path: String, seen: String = "") -> void:
	var name: String = binding.name if is_own_file(path) else ""
	var now: FileBinding = FileBinding.read(path)
	binding = now if seen.is_empty() or now.known_sha == seen else FileBinding.of_sha(path, seen)
	binding.name = name
	if not keeps or read_only:
		return
	_hear()
	if _autosave_is_model and not _pending and not _autosaving and _held.is_empty() \
			and FileAccess.file_exists(autosave()):
		_keep_own_file(title, _known_sum, _autosave_sum_now(), doc_id, _as_it_opened())
	else:
		_pending = true


## [method know] of the file at [param path] as an open or a restore read it,
## [param bytes], its last write's time [param time] (s) taken before that read,
## 0 for no file then. Known by the bytes the model was made from, not read
## again later: an open on the web waits seconds for its parts, and the file
## as found after that was taken for the model's, a save of it made by another
## tab meanwhile with it, and Save wrote over that save unasked (rfrev R4). The
## time before the read: a write after it moves the file's time on, and is
## looked at ([method _changed_since_known]). [param name]: the model's name as
## that file ([member FileBinding.name]): the title an open gave it, the name a
## restore's journal says.
func _know_read(path: String, bytes: PackedByteArray, time: int, name: String) -> void:
	binding = FileBinding.of_bytes(path, bytes, time)
	binding.name = name


## When the file at [param path] was last written (s), 0 for no file.
static func _time_of(path: String) -> int:
	return FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0


## Whether the model is bound to its saved file unread ([method _know_unread]):
## a restore found the file changed since the work knew it, or could not say
## what the work knew. The person is asked as for a save made elsewhere, in
## words that name no other tab or window (ReloadOffer).
func known_unread() -> bool:
	return binding != null and binding.unread


## [method know] of a file just written: [param size] bytes, their SHA-256
## [param sha] and MD5 [param md5], not read back. A save of Orthanc read
## 660 KB and sorted its 10,000 lines on the main thread here, 20 ms of the
## frame the save ended in (savecopy3); the worker that made the text hashes it.
## [param name]: the model's name as that file.
func _know_written(path: String, size: int, sha: String, md5: String, name: String) -> void:
	binding = FileBinding.new()
	binding.path = path
	binding.name = name
	binding.wrote(size, sha, md5)


## The hex MD5 of [param bytes]: what a file is known by beside the autosave
## ([member _known_sum]).
static func md5_of(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


## Whether another tab or window saved the model on the baseplate since this
## one last read or wrote it: its own file ([member binding]) holds other
## bytes. Asked every couple of seconds (Main), which offers to reload it;
## true until the person has chosen. The model's own file, whatever its name
## names: the title's file was looked at, so a model opened from stall.ldr
## but called "Market Stall" was never offered a save made over stall.ldr.
## Not while the name in the field is another ([method save_target]): Save
## makes that name's file and leaves this one as it was saved, so nothing is
## to be chosen; named so again, Save's gate finds the change and asks.
func saved_elsewhere() -> bool:
	if binding == null or title == UNTITLED or example or read_only \
			or save_target(title) != binding.path:
		return false
	return binding.changed_cheap()


## Whether the model on the baseplate is a saved model of the person's: one
## Save writes over unasked ([member _known_path]). An example or a new model
## has none.
func has_own_file() -> bool:
	return not _known_path.is_empty()


## Whether [param path] is the saved model the model on the baseplate is
## ([member binding]): the one Save writes over unasked.
func is_own_file(path: String) -> bool:
	return binding != null and not path.is_empty() and FileBinding.same_path(path, binding.path)


## The model's own file ([member binding]'s), "" for none.
func own_file() -> String:
	return _known_path


## The one way a model's name becomes a file in the person's models: the file
## the model called [param name] is. Save writes it, Versions lists its saves,
## a version opened is bound to it, "saved" waits on it, and the look for saves
## made elsewhere asks only of it. Its own file while the name is the one it
## was bound under ([member FileBinding.name]; docmodel.md: the save target is
## the binding's path), else the file that name names: a name typed in the
## field since is a Save as, as it always was. A title becomes a file's name
## only for a new model or another name.
func save_target(name: String) -> String:
	if binding != null and binding.path.begins_with(SAVE_DIR) \
			and (name == binding.name or saved_path(name) == binding.path):
		return binding.path
	return saved_path(name)


## What the model is called as its own file ([member FileBinding.name]): what an
## offer about that file names; the title where nothing said one.
func own_name() -> String:
	return binding.name if binding != null and not binding.name.is_empty() else title


## The model on the baseplate is no saved model (yet): opened from text,
## begun, or brought back with nothing to say it is one.
func _forget_known() -> void:
	binding = null


## The file the model is, as [member binding] holds it: a copy, or null.
func _known_now() -> Variant:
	return binding.copy() if binding != null else null


## [member binding] put back as [method identity] kept it ("known": what
## [method FileBinding.said] said), or as a copy.
func _know_again(known: Variant) -> void:
	binding = (known as FileBinding).copy() if known is FileBinding else FileBinding.of_said(known)


## The files the model wrote apart from its own ([member _apart]) as plain
## values, for [method identity].
func _apart_said() -> Dictionary:
	var said: Dictionary = {}
	for path: String in _apart:
		said[path] = (_apart[path] as FileBinding).said()
	return said


func _apart_again(said: Variant) -> void:
	_apart = {}
	if said is Dictionary:
		for path: Variant in said:
			var known: FileBinding = FileBinding.of_said((said as Dictionary)[path])
			if known != null:
				_apart[known.path] = known


## Whether the model's own file at [param path] changed since this window
## knew it: by size and time first, by its bytes where those cannot tell
## ([method FileBinding.changed_cheap]). The look before a Save makes its
## text; the Save's write asks again, by the bytes, in the frame it writes
## ([method _gate_write]).
func _changed_since_known(path: String) -> bool:
	return is_own_file(path) and binding.changed_cheap()


## The bytes the file at [param path] must hold for this model to write it, by
## the binding it knows the file by: its own file's ([member binding]), a file
## it wrote apart from that ([member _apart]); one it knows nothing of only
## where no file is ([constant WriteGate.NONE]); whatever is there only for a
## file the person chose to replace ([param over]), never because nothing is
## known (bindrev F1, N3).
func _expect_at(path: String, over: bool) -> String:
	if is_own_file(path):
		# Bound unread: no bytes are the ones it knew, so a file there is
		# asked about; one gone is made again.
		return binding.expect()
	if over:
		return WriteGate.ANY
	var apart: FileBinding = _apart.get(path)
	return apart.expect() if apart != null else WriteGate.NONE


## What no file's SHA-256 is: the bytes a file bound unread is expected to hold.
const UNREAD_SUM := FileBinding.UNREAD


## Whether this model wrote [param path] apart from its own file
## ([member _apart]) or it is its own: a session may save over it again, its
## bytes compared by the gate as it writes.
func knows_file(path: String) -> bool:
	return is_own_file(path) or _apart.has(path)


## [param path] written by this model apart from its own file: [param size]
## bytes hashed [param sha].
func _wrote_apart(path: String, size: int, sha: String) -> void:
	var known := FileBinding.new()
	known.path = path
	known.wrote(size, sha, "")
	_apart[path] = known


## [param bytes] written to [param path] through the gate ([WriteGate]), in
## this frame: the model's own file only while it holds what this window knew
## ([member binding]), a file this document wrote only while it holds that, a
## new one only while it is not there (unless the person chose to replace it,
## [param over]). Refused, [member refused] says why, and a save over the
## model's own file made elsewhere raises the reload offer
## ([signal saved_by_another]).
func _gate_write(path: String, bytes: PackedByteArray, over: bool) -> bool:
	var own: bool = is_own_file(path)
	var result: int = WriteGate.write(path, bytes, _expect_at(path, over))
	if result == WriteGate.WRITTEN:
		return true
	var name: String = own_name() if own else path.get_file().get_basename()
	match result:
		WriteGate.NEWER_BUILD:
			refused = NewerBuild.REFUSAL
		WriteGate.IO_FAILED:
			refused = "“%s” could not be written" % path.get_file()
		_:
			if own:
				_say_saved_over(name)
			elif result == WriteGate.TAKEN:
				taken = name
				refused = "“%s” is a saved model already, and this is not it: not saved" % name
			else:
				refused = ("%s was saved in %s since this one wrote it: not written over"
					% [path.get_file(), TabSession.elsewhere()])
	push_warning("kept %s: %s" % [path, refused])
	return false


## Refuses, saying why, a save over a saved model that is not this one: one
## it was not opened from nor saved to, which only has the name it is to be
## saved under ([member _known_path]); unless the person chose to replace it
## ([param over]). The person is asked for another name, or whether to
## replace it ([member taken], ModelBar). Saved anyway, a link's copy called
## by the link's name went over the person's own model of that name; as did
## a model from a file, a set's version, an example, or one renamed in its
## field to a saved model's name.
func _saved_over_another(path: String, name: String, over: bool) -> bool:
	taken = ""
	refused = ""
	if over or is_own_file(path) or not FileAccess.file_exists(path):
		return false
	# A file this model wrote apart from its own ([member _apart]: a session's
	# save_model of the name typed) that still holds what it wrote is this
	# model's, not another's: asked about, the person was told it was "not it"
	# (bindrev2 N1). The write compares the bytes again ([method _gate_write]).
	var apart: FileBinding = _apart.get(path)
	if apart != null and apart.holds_known():
		return false
	taken = name
	refused = "“%s” is a saved model already, and this is not it: not saved" % name
	return true


## Refuses, saying why, a save over a model another tab or window saved
## since this one read it. The person is asked which to keep instead.
## Asked before the text is made, so nothing is made for a save that cannot
## be; the write asks again in its own frame ([method _gate_write]).
func _saved_over_elsewhere(path: String, _name: String) -> bool:
	refused = ""
	if not _changed_since_known(path):
		return false
	_say_saved_over(own_name())
	return true


## [member refused] for a save over the model's own file, called
## [param name], that another tab or window saved since this one read it, and
## the reload offer raised ([signal saved_by_another]): about the model's own
## file ([member binding]), which the offer carries with this document.
func _say_saved_over(name: String) -> void:
	# Bound unread at a restore, nobody is known to have saved it: a kill in
	# the middle of a Save leaves its file so too (rfrev R3).
	if known_unread():
		refused = (tr("“%s” changed since this tab last saw it — reload it, or keep yours and save again")
			if OS.has_feature("web") else
			tr("“%s” changed since this window last saw it — reload it, or keep yours and save again")) % name
	else:
		refused = ("“%s” was saved in %s since this one opened it — "
			+ "reload it, or keep yours and save again") % [name, TabSession.elsewhere()]
	saved_by_another.emit(name)


## [member prompt] while the model is still a copy of its template, else {}:
## one opened, begun or cleared since is not that copy, nor does it enter.
func prompt_now() -> Dictionary:
	if remixed_from.is_empty() or str(prompt.get("template", "")) != remixed_from:
		return {}
	return prompt


## The model on the baseplate is a new one, nothing of it saved, called
## [param name] for what is going down on it.
##
## When the example car of a first visit made room for a design, it went
## and its name stayed: the tower built in its place was "Example Car for
## Demonstration of LDRAW Library" in the bar, and Save saved it as that.
## A name a saved model has already gets a number after it, so Save never
## writes over somebody's model with new work. With [param picture], the
## picture to build over the person laid ([member reference]) stays on it.
func begin(name: String, picture: Dictionary = {}) -> void:
	var wanted: String = name.strip_edges()
	_begin_as(UNTITLED if wanted.is_empty() or wanted == UNTITLED else _free_name(wanted), picture)


## [method begin] under [param named] as it is, with the picture to build
## over [param picture] keeps (ReferenceImage.read), or none.
func _begin_as(named: String, picture: Dictionary = {}) -> void:
	_unsaved_as(named)
	someone_elses = false
	# New work is not the model that was shared: publishing it must not
	# replace that one at its link, nor say it was copied from one.
	share_id = ""
	remixed_from = ""
	remixed_from_version = 0
	credit = {}
	credit_given = false
	credit_needs = {}
	from_set = ""
	hidden_scheme = {}
	pins = PinnedComments.new()
	bin_sets = PackedStringArray()
	reference = picture
	begun.emit(title)


## What naming a model for the work going down on it changes of it
## ([method name_for_work], [method _unsaved_as]), as [method identity] keys
## it.
const NAMING: Array[String] = ["title", "emptied", "example", "views_kept", "lights_kept",
	"program_kept", "known", "source", "opened"]


## The model on the baseplate named [param name] for the work going down on
## it (Main._name_for_work): no saved model, as [method begin] makes it, a
## name a saved model has with a number after it. But the same model still,
## and what it holds beside its parts is still on it: the picture to build
## over, the colours hidden inside it, the sets its bin was built from, the
## link it is shared at, the credit it carries and the comments pinned to
## it, each the person's and each in what Save writes. Begun afresh, as it
## was, a picture laid on a bare Untitled baseplate went the moment the
## design asked for over it named the model, with no step to bring it back
## (ukrev5's RP0, picdrop); and one laid while the run worked went at the
## run's next design's name.
##
## Returns what it was in what this changes, and only that ([method
## _naming]), for the step that gives the name back ([method put_identity]):
## its undo leaves the rest as it is then, so a picture laid while the run
## worked, with an undo step of its own beneath the run's, outlives the
## run's undo.
func name_for_work(name: String) -> Dictionary:
	var was: Dictionary = _naming()
	var wanted: String = name.strip_edges()
	var bins: PackedStringArray = bin_sets
	var lift_was: Vector3 = _lift_now()
	_unsaved_as(UNTITLED if wanted.is_empty() or wanted == UNTITLED else _free_name(wanted))
	_frame_moved(Vector3.ZERO, lift_was)
	begun.emit(title)
	# The bin's listener sets a model begun to the bin's sets (PartsBin): this
	# one keeps its own.
	bin_sets = bins
	return was


## The one way the model's frame moves: where it stands in the world, and the
## lift ([method lift]) that takes it to its file's coordinates. Every move of
## it comes here once it is made, so all that is kept with the model moves
## together, and a step made before it gives back after it exactly what it
## took (picrev2 F1, P1, P5):
## - [param world_by], how far the model moved in the world (the web's
##   settle, [method _settle]; zero for a naming, a Clear, a naming's undo,
##   which change only the lift). Its parts, its views and lights, its
##   sub-models' frames and every place the history keeps in the world, undo
##   and redo alike (Builder.move_history), move by as much: none of those is
##   a step, so nothing else would carry them.
## - [param lift_was], the lift before. What is kept in the file's
##   coordinates (the picture to build over, the cut) is said again by as
##   far as the model now lies from where it did in its file: [param
##   world_by] less how far the lift followed it. A settle of the model its
##   file is lifts with it and moves no such place; a naming of a lifted file
##   moves them all by the lift it drops.
## The history is never changed by a lift alone: a naming and a Clear are
## steps, whose undo gives the lift back, and a place kept in the world is
## the same under any lift.
func _frame_moved(world_by: Vector3, lift_was: Vector3) -> void:
	if world_by != Vector3.ZERO and world != null:
		# The views it keeps look at it where it now stands (SavedViews), the
		# lights placed in it light it there (SceneLights), and the frames its
		# sub-models' lines are in go with it, their copies too.
		world.saved_views = SavedViews.moved(world.saved_views, world_by)
		_views_kept = SavedViews.moved(_views_kept, world_by)
		world.scene_lights = SceneLights.moved(world.scene_lights, world_by)
		_lights_kept = SceneLights.moved(_lights_kept, world_by)
		var framed_at: Dictionary = {}
		for path: String in world.section_frames:
			framed_at[path] = (world.section_frames[path] as Transform3D).translated(world_by)
		world.section_frames = framed_at
		# The model's, not the baseplate laid under it.
		ModelDocument.edit_world(world, "lift", func() -> void:
			for brick: BrickWorld.Brick in world.bricks():
				if scenery.has(brick.id):
					continue
				var to: Transform3D = brick.transform.translated(world_by)
				builder.lattice.release(brick.id)
				world.move_brick(brick.id, to)
				builder.register(brick.id, brick.part_id, to))
		builder.move_history(world_by, {"store": _identity_moved, "reference": ReferenceImage.moved})
	var file_by: Vector3 = world_by - (_lift_now() - lift_was)
	if file_by != Vector3.ZERO:
		reference = _reference_moved(reference, file_by)
		if world != null:
			world.cut_kept = CutShape.moved(world.cut_kept, file_by * LdrModel.FLIP)
	if world_by != Vector3.ZERO:
		framed.emit(world_by)


## [param kept] (ReferenceImage.said, the file's coordinates) moved [param by],
## rounded as a file writes it.
static func _reference_moved(kept: Dictionary, by: Vector3) -> Dictionary:
	if kept.is_empty() or by == Vector3.ZERO:
		return kept
	var out: Dictionary = kept.duplicate(true)
	var at: Array = kept["at"]
	out["at"] = [snappedf(float(at[0]) + by.x, 0.001), snappedf(float(at[1]) + by.y, 0.001),
		snappedf(float(at[2]) + by.z, 0.001)]
	return out


## A step's [param kept] ([method identity], or a name's: [method _naming])
## after the model moved [param by] in the world ([method _frame_moved]):
## what it keeps in the world moved with the model (views, lights), and its
## lift with them, so put back ([method put_identity]) it stands the model
## where it now is and writes it where its file has it. One that was no
## file's (lift none) is written where it stands, so what it keeps in the
## file's coordinates moves with the model as well.
func _identity_moved(kept: Dictionary, by: Vector3) -> Dictionary:
	var out: Dictionary = kept.duplicate()
	for key: String in ["views", "views_kept"]:
		if out.get(key) is Array:
			out[key] = SavedViews.moved(out[key], by)
	for key: String in ["lights", "lights_kept"]:
		if out.get(key) is Array:
			out[key] = SceneLights.moved(out[key], by)
	if out.has("lifted_by"):
		out["lifted_by"] = float(out["lifted_by"]) + by.y
	if out.has("opened") and not bool(out["opened"]):
		if out.get("reference") is Dictionary:
			out["reference"] = _reference_moved(out["reference"], by)
		if out.get("cut") is Dictionary:
			out["cut"] = CutShape.moved(out["cut"], by * LdrModel.FLIP)
	return out


## The world emptied in place (BrickWorld.clear, which numbers it afresh):
## the bar's Clear, a mosaic or LEGO Art laid over the model. The lift its
## file was opened with goes with its parts ([method lift]: none for a world
## not the one opened), and the picture to build over stays where it lies
## (main's cleared), so its place in the file's coordinates is said again
## under none. Left in the opened file's, a lifted model cleared and saved
## wrote its picture 24 LDU under where it lay, and it opened there.
## Every other clear begins or opens a model, which sets the picture after.
func _emptied_in_place() -> void:
	if world != null and _opened_in >= 0 and _opened_in == world.generation() - 1:
		_frame_moved(Vector3.ZERO, Vector3(0.0, _lifted_by, 0.0))


## What [method begin] and [method name_for_work] both make of the model:
## called [param named], begun as the person's, no saved model nor anybody's
## file.
func _unsaved_as(named: String) -> void:
	# No autosave of the model before lands under this one.
	_model_left()
	title = named
	# Begun empty by the person: the autosave may keep it so.
	emptied = true
	example = false
	named_unsaved = false
	lost_elsewhere = false
	# A new model is no saved model, whatever it comes to be called.
	_forget_known()
	_views_kept = []
	_lights_kept = []
	_program_kept = ""
	# Begun empty here, who lays each part from now on is known. Named as a
	# design stands, its parts are still whoever laid them.
	if world == null or _is_empty():
		made_with = "hand"
	# Nobody's file: written whole, where it stands.
	_source = null
	_opened_in = -1


## What [method _unsaved_as] changes, as [method identity] says it: what a
## name's step puts back ([method put_identity] knows it by "naming").
func _naming() -> Dictionary:
	var all: Dictionary = identity()
	var out: Dictionary = {"naming": true}
	for key: String in NAMING:
		out[key] = all[key]
	return out


## What the model on the baseplate is, beside its parts and the tables the
## history keeps: what [method begin] begins afresh, the file it came from
## and the world's views, cut and lights. A clear kept for its undo holds it
## (Builder's "store" step, Main.clear_model), so the undo gives the model
## back under its name, written into its file as before: undone, a session's
## clear left the parts as an untitled model, its file's lines lost
## (copyfaults). And what it holds that is not on the baseplate ("awaited":
## the parts on their way, [member awaited], or null when it holds none of
## them, nor [member _absent]): undone, a clear of the app's own file with a
## part the catalogue lacks saved without it, and so did the autosave
## (cfcheck).
func identity() -> Dictionary:
	return {"title": title, "emptied": emptied, "example": example, "example_file": _example_file,
		"share_id": share_id,
		"remixed_from": remixed_from, "remixed_from_version": remixed_from_version,
		"credit": credit.duplicate(true), "credit_given": credit_given, "credit_needs": credit_needs,
		"from_set": from_set,
		"hidden_scheme": hidden_scheme.duplicate(true), "pins": pins,
		"bin_sets": bin_sets.duplicate(), "views_kept": _views_kept,
		"lights_kept": _lights_kept, "program_kept": _program_kept,
		"reference": reference.duplicate(true),
		# The files it is and wrote, by the bytes known there, as values: a
		# moment that holds them is compared by them (Main._room_moment).
		"source": _live_source(), "known": binding.said() if binding != null else null,
		"apart": _apart_said(),
		"opened": world != null and world.generation() == _opened_in, "lifted_by": _lifted_by,
		"awaited": awaited.duplicate() if world != null and world.generation() == _awaited_in
			else null,
		"absent": _absent.duplicate() if world != null and world.generation() == _awaited_in
			else null,
		"held_files": _held_files.duplicate(),
		"lights_read": _lights_now(),
		"metas": _metas_now(), "floor_unsaid": _floor_unsaid, "bom": _bom_opened,
		"views": world.saved_views.duplicate(true) if world != null else [],
		"cut": world.cut_kept.duplicate(true) if world != null else {},
		"lights": world.scene_lights.duplicate(true) if world != null else []}


## The model made what [param kept] ([method identity]) says, in the world
## as it now is; returns what it was, for the step that puts that back.
##
## A name's step ([method name_for_work]) holds only what the name changed,
## and only that is put back: the rest stays as it is now. Put back whole,
## the undo of a run that named a bare model took off a picture to build
## over laid while it worked, whose own step was still beneath (picdrop).
func put_identity(kept: Dictionary) -> Dictionary:
	if bool(kept.get("naming", false)):
		return _put_naming(kept)
	# The parts the step this reverses put down as they landed ("landed",
	# below): taken off again and on their way once more, in what it was. A
	# redo of a clear left the part that had landed at its undo on the bare
	# baseplate (cf2check).
	for landed: Array in kept.get("landed", []):
		var brick_id: int = builder._live(int(landed[0]))
		if world.get_brick(brick_id) != null:
			builder._apply({"undo": "remove", "brick": brick_id})
			awaited.append(landed[1])
	var was: Dictionary = identity()
	title = str(kept["title"])
	example = bool(kept["example"])
	_example_file = str(kept.get("example_file", ""))
	share_id = str(kept["share_id"])
	remixed_from = str(kept["remixed_from"])
	remixed_from_version = int(kept["remixed_from_version"])
	credit = (kept["credit"] as Dictionary).duplicate(true)
	credit_given = bool(kept.get("credit_given", false))
	credit_needs = kept.get("credit_needs", {}) as Dictionary
	from_set = str(kept["from_set"])
	hidden_scheme = (kept["hidden_scheme"] as Dictionary).duplicate(true)
	pins = kept["pins"]
	_views_kept = kept["views_kept"]
	_lights_kept = kept["lights_kept"]
	_program_kept = str(kept.get("program_kept", ""))
	# The saved model it was, if any: an undone clear Saves into its file as
	# before, not asked as a model that only has its name.
	if kept.has("known"):
		_know_again(kept["known"])
	# And the files it wrote apart from it, known by what it wrote there: a
	# session's file of its own name is its again, written only while it
	# holds that.
	if kept.has("apart"):
		_apart_again(kept["apart"])
	reference = (kept["reference"] as Dictionary).duplicate(true)
	# Who made the model before its parts: only a clear's step says it
	# (Main._clear_undone), as it begins another model. A name's step
	# (Main.named_in) leaves it to the parts, which its own step takes off.
	if kept.has("made_with"):
		was["made_with"] = _made
		_made = str(kept["made_with"])
	# Opened from a file, it stands as that file was lifted to (lift), and is
	# written back down by as much: undone, a clear's model was saved 16 LDU
	# from where its file had it.
	_source = kept["source"]
	_opened_in = world.generation() if bool(kept["opened"]) else -1
	# What it holds that is not on the baseplate is this model's again: kept
	# in what a save writes, and a part still on its way put down here when
	# it lands (place_awaited); one that landed since the clear, at the end.
	var waiting: Variant = kept.get("awaited")
	_awaited_in = world.generation() if waiting is Array else -1
	if waiting is Array:
		awaited.assign(waiting)
	# And what the catalogue has not got: a model put into another one begun
	# empty holds its own there (_claim_held), and an undo past it gives the
	# one before its own back.
	var absent: Variant = kept.get("absent")
	if absent is Array:
		_absent = (absent as Array).duplicate()
	_held_files = (kept.get("held_files", {}) as Dictionary).duplicate()
	_lifted_by = float(kept["lifted_by"])
	_lights_read = kept["lights_read"]
	_lights_in = world.generation() if not _lights_read.is_empty() else -1
	_metas_read = kept.get("metas")
	_metas_in = world.generation() if _metas_read != null else -1
	_eol_opened = _metas_read.eol if _metas_read != null else "\n"
	_bom_opened = bool(kept.get("bom", false))
	_floor_unsaid = str(kept.get("floor_unsaid", ""))
	world.saved_views = (kept["views"] as Array).duplicate(true)
	world.cut_kept = (kept["cut"] as Dictionary).duplicate(true)
	world.scene_lights = (kept["lights"] as Array).duplicate(true)
	# Said as a model begun is, its name on the bar, and the picture to build
	# over read again; then what a listener to that sets afresh, as it was.
	begun.emit(title)
	emptied = bool(kept["emptied"])
	bin_sets = (kept["bin_sets"] as PackedStringArray).duplicate()
	# Put down in this step, not after it, so its reverse takes them off.
	was["landed"] = _land_arrived()
	return was


## A name's step ([method _naming]) put back: the name and what naming made
## of the model ([method _unsaved_as]), and nothing more. Returns what it was
## in the same, for the step that puts that back.
func _put_naming(kept: Dictionary) -> Dictionary:
	var was: Dictionary = _naming()
	var bins: PackedStringArray = bin_sets
	var lift_was: Vector3 = _lift_now()
	title = str(kept["title"])
	example = bool(kept["example"])
	_views_kept = kept["views_kept"]
	_lights_kept = kept["lights_kept"]
	_program_kept = str(kept["program_kept"])
	_know_again(kept["known"])
	_source = kept["source"]
	_opened_in = world.generation() if bool(kept["opened"]) else -1
	_frame_moved(Vector3.ZERO, lift_was)
	# Said as put_identity says it, its name on the bar; the bin's listener
	# leaves this model its own sets.
	begun.emit(title)
	emptied = bool(kept["emptied"])
	bin_sets = bins
	return was


## Put down each part of [member awaited] the catalogue has to hand now:
## those that arrived while the model was cleared, given back by its undo
## (put_identity), which place_awaited let go of then. Returns each as
## [its brick, its placement].
func _land_arrived() -> Array:
	var parts: Dictionary = {}
	for placement: LdrModel.Placement in awaited:
		if library != null and library.is_resident(placement.part_id):
			parts[placement.part_id] = true
	var landed: Array = []
	for part_id: String in parts:
		place_awaited(part_id, landed)
	return landed


## [param name], or it with a number after it when a saved model has it.
static func _free_name(name: String) -> String:
	var tried: String = name
	for n: int in range(2, 100):
		if not FileAccess.file_exists(saved_path(tried)):
			break
		tried = "%s %d" % [name.left(50), n]
	return tried


## What to call the model a brief asks for: the thing, without the asking
## or what is said about it. "Build the Tower of Orthanc from Lord of the
## Rings, about 40 cm tall" is the Tower of Orthanc.
static func name_for(brief: String) -> String:
	var text: String = brief.strip_edges()
	for stop: String in [".", ",", ";", ":", "!", "?", "\n", "(", " - ", " — ", " – "]:
		var at: int = text.find(stop)
		if at > 0:
			text = text.left(at)
	var words: PackedStringArray = text.split(" ", false)
	const ASKING := ["please", "can", "could", "would", "will", "you", "i", "i'd",
		"id", "i'm", "want", "like", "love", "to", "see", "build", "make", "design",
		"create", "do", "me", "us", "a", "an", "the", "some", "my", "lego", "brick",
		"model", "version", "of", "let's", "lets", "how", "about"]
	while not words.is_empty() and words[0].to_lower() in ASKING:
		words.remove_at(0)
	# Up to where the brief goes on to say what it should be like.
	const SAYING := ["with", "that", "which", "from", "for", "in", "on", "at",
		"about", "using", "made", "where", "who", "like", "inspired", "based",
		"built", "around", "roughly", "approximately"]
	var kept := PackedStringArray()
	for word: String in words:
		if not kept.is_empty() and word.to_lower() in SAYING:
			break
		kept.append(word)
		if kept.size() == 6:
			break
	var named: String = " ".join(kept).lstrip("\"'“‘").rstrip("\"'”’")
	if named.is_empty():
		return UNTITLED
	# Not capitalize(), which makes a double decker bus A Double Decker Bus.
	return named.left(1).to_upper() + named.substr(1)


## The world's generation a model was opened in, as it came, from somewhere
## that still has it as it is: a file of the person's, an example, the
## library, a save. Until it is changed, putting it away loses nothing
## ([method has_unsaved_work]). Not the working model restored at start-up,
## a version opened under its model's name, or a model Undo put back: those
## are nowhere else as they stand. -1 for none.
var _opened_whole: int = -1
## And how many parts it had, those on their way counted: a part put down or
## taken off past the history changes it.
var _opened_parts: int = 0
## The world's generation in which steps Undo could take back were forgotten
## over the model as it stood ([method forgot]): what they did is in it with
## nothing to undo, so nothing to undo no longer says it is as it was
## opened. -1 for none. A part painted, then a Build together session begun
## over it (Together.start forgets the history), and New put the paint away
## without a word (simplestart3, 2026-11-28). The next model, opened or
## cleared for, is in a generation of its own.
var _forgot_in: int = -1


## Steps Undo could take back were forgotten over the model as it stands
## (Builder.forgot_hook, whoever forgot them): the model is changed past its
## history, for New ([member _forgot_in]) and the autosave alike
## ([method touch]). Every open and every clear for another model forgets
## the history once the world is empty: nothing of the person's is lost there,
## and nothing is marked.
##
## Who laid the parts [param gone] took off stays said ([member made_with]):
## no step holds them now, so what the model was before its parts holds it.
func forgot(gone: Array = []) -> void:
	if world == null or world.brick_count() == 0:
		return
	for way: String in MADE_WAYS:
		if _raised(_made, way) != _made:
			for step: Variant in gone:
				if step is Dictionary and _took_off(step, way):
					_made = way
					break
	_forgot_in = world.generation()
	touch()


## Whether steps were forgotten over this model ([member _forgot_in]).
func _forgot_now() -> bool:
	return world != null and _forgot_in == world.generation()


## The model's parts, those still on their way counted: the same as each
## arrives.
func _parts_with_awaited() -> int:
	return world.brick_count() - scenery.size() + awaited.size()


## The file the example on the baseplate came from (EXAMPLE_DIR), kept
## beside [member example] wherever that is set: which example it is.
var _example_file: String = ""
## The first visit's car as it ships, its file's bytes ([member
## first_visit_example]), read once.
var _shipped_bytes := PackedByteArray()
## And what can be counted of it without writing anything, read from the
## same file once ([method _read_shipped]): how many parts it has, and
## ([method _tally]) how many of them are in a sub-assembly and how many of
## each part in each colour go on in each step. [] until read.
var _shipped_counts: Array = []
## Whether that file has none of the app's own lines ("0 !BRICKWORKS"): then
## a cut kept, a light, a view or a program is a line the car has not got.
var _shipped_plain: bool = false
## What [method as_shipped] last found past its quick refusals, and what it
## was found of: every input of the counts and the write it compares that is
## not in the world's parts (its name, the lines past its parts, the parts on
## their way and held, the floor's plates), with the world's generation,
## revision and changes marked past the history (outside) and the tree's
## writes (BrickWorld.paths_written) for its parts and their places, none of
## which the counts or the write move. These say only when to count and
## write it out again: the answer is always the counts and the bytes. Kept
## for the whole answer, not only the write: 61 parts counted at every ask
## cost 2 ms an ask in a loaded run, where the 100 asks of simplestart4's
## cache case may cost 5 ms in all.
var _written_of: Array = []
var _written_shipped: bool = false


## Whether the model on the baseplate is the first visit's car exactly as it
## ships: what Save would write of it now ([method saved_text]: every line
## the file keeps, its parts, steps, cut, lights, views, program, floor and
## name) is the car's file byte for byte; nothing to undo or redo (the
## person's steps are theirs to come back to: a paint undone, then Simple's
## plate, threw its Redo away, simplesave); nothing in hand; laid whole.
## Never counts of what was done to it: a guest's parts and a session's
## start and end left the history empty over a car built on (carreview F1),
## a cut kept with the car is in no step (carrev2 F3), and a part lifted and
## put back where it stood marked a change that changed nothing (carrev2 F2).
## Main.car_untouched asks it, and New of the car ([method
## has_unsaved_work]). Written out only while the car is the model shown,
## only once everything counted of it is the car's ([method
## _counts_as_shipped]), and counted and written again only when what they
## are made from moved ([member _written_of]): so an ask never costs more
## than a write of the car's own 61 parts (15 ms in a loaded headless run),
## and one asked again costs its key. Written out first, Orthanc put into the
## car cost 3.2 s on every New, Open and start over it, and Brick Art laid on
## it 0.9 to 1.6 s (carrev3 F1).
func as_shipped() -> bool:
	if not _is_first_car() or laying or builder.holds_lift() or builder.history_depth() > 0 \
			or not builder._redo.is_empty():
		return false
	# Not kept while there is nothing to compare with: no catalogue yet.
	if _shipped_counts.is_empty() and not _read_shipped():
		return false
	var of: Array = [world.generation(), world.revision, world.outside, BrickWorld.paths_written,
		title, _forgot_in, _said_now(), awaited.size(), world.brick_count(), scenery.size(),
		_held_count()]
	if of == _written_of:
		return _written_shipped
	_written_of = of
	_written_shipped = _counts_as_shipped() and saved_text().to_utf8_buffer() == _shipped_bytes
	return _written_shipped


## Whether everything that can be counted of the model without writing it is
## the car's as it ships ([member _shipped_counts]): its parts, those on
## their way and those the catalogue has not got among them, asked first and
## alone, so a model of another size is answered for nothing; then, the car's
## file having none of the app's lines, no cut kept, light, view or program;
## then how many are in a sub-assembly, and how many of each part in each
## colour go on in each step (a paint, a part swapped, a step changed). False
## says the car is touched: true only that its bytes are worth comparing (a
## part moved, a name, the floor and the rest are the bytes' to say).
func _counts_as_shipped() -> bool:
	if _shipped_counts.is_empty() and not _read_shipped():
		return false
	if world.brick_count() - scenery.size() + _held_count() != int(_shipped_counts[0]):
		return false
	if _shipped_plain and (not world.cut_kept.is_empty() or not world.scene_lights.is_empty()
			or not world.saved_views.is_empty() or not world.program.is_empty()):
		return false
	var rows: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			rows.append([brick.unit, brick.group, brick.part_id, brick.color_code, brick.step])
	# A placement's number as a part put down has it (BrickWorld._place).
	for placement: LdrModel.Placement in _held_placements():
		rows.append([placement.unit, placement.group, library.resolve(placement.part_id),
			placement.color_code, placement.step])
	return _tally(rows) == _shipped_counts[1]


## How many parts [method _held_placements] holds, without gathering them.
func _held_count() -> int:
	if world == null or world.generation() != _awaited_in:
		return 0
	var source: SourceFile = _live_source()
	return awaited.size() + _absent.size() + (source.not_shown.size() if source != null else 0)


## [param rows], a part's [unit, group, part, colour, step] each, counted: how
## many are in a sub-assembly (of a unit or a group), and "part colour step"
## -> how many there are of it.
static func _tally(rows: Array) -> Array:
	var inside: int = 0
	var each: Dictionary = {}
	for row: Array in rows:
		if not str(row[0]).is_empty() or not str(row[1]).is_empty():
			inside += 1
		var key: String = "%s %d %d" % [row[2], row[3], row[4]]
		each[key] = int(each.get(key, 0)) + 1
	return [inside, each]


## Read the car's file ([member first_visit_example]) for what [method
## _counts_as_shipped] compares, once: its bytes, its parts as an open puts
## them down (LdrModel.flatten with the catalogue's parts, then _as_placed:
## a file's steps nobody gave are none, the car's all -1, and a part's number
## and colour as the open makes them), and whether it has any of the app's
## lines. False when there is no such file or no catalogue yet.
func _read_shipped() -> bool:
	if library == null:
		return false
	if _shipped_bytes.is_empty():
		_shipped_bytes = FileAccess.get_file_as_bytes(first_visit_example)
	if _shipped_bytes.is_empty():
		return false
	var text: String = LdrModel.text_of(_shipped_bytes)
	var model: LdrModel = LdrModel.parse(text)
	var placements: Array = model.flatten(library.parts)
	_as_placed(placements, library, model.steps_are_kept())
	var rows: Array = []
	for placement: LdrModel.Placement in placements:
		rows.append([placement.unit, placement.group, library.resolve(placement.part_id),
			placement.color_code, placement.step])
	_shipped_counts = [placements.size(), _tally(rows)]
	_shipped_plain = not text.contains("!BRICKWORKS")
	return true


## Whether the example on the baseplate is the first visit's car, opened
## from its file ([member _example_file]).
func _is_first_car() -> bool:
	return example and world != null and builder != null and not first_visit_example.is_empty() \
		and _example_file == first_visit_example


## Whether the model is as it was opened, from somewhere that still has it
## ([member _opened_whole]): nothing to undo or redo, nothing forgotten, its
## parts the same. Said beside its autosave ([method _keep_own_file],
## [method journal_said]) so that a restore of it is as opened too.
func _as_it_opened() -> bool:
	return _opened_whole == world.generation() and not _forgot_now() and builder != null \
		and builder.history_depth() == 0 and builder._redo.is_empty() \
		and _parts_with_awaited() == _opened_parts


## Brought back as it was opened from its file, the file still holding those
## bytes (a restore that bound it read): as opened again ([method _as_it_opened]).
## Restored, it was judged by whether the app's own save would write the file
## byte for byte, and a file the app did not write (another program's lines,
## a page's) put the unsaved dot on a tab nobody had touched (personfixA).
## The work a start brought back for a tab bound to the person's file at
## [param path] (ModelBar.disk: Main.restore_tabs, _load_journal), read from
## [param kept], the bytes the restore opened: when those are what the file
## holds now, byte for byte, or the text an open of it reads (a Studio .io's),
## the work is that file as it opened, and is so again ([method _as_it_opened]):
## no dot, and a Save with no edit leaves the file as it is
## ([member file_opened], [method unedited_from]). A restore took any work it
## read for work kept nowhere else ([method _restored]), and the file it is
## bound to was never compared with it: a file opened and never changed came
## back with the dot, and closing it asked to save (deskreopen). Work that is
## not the file, unsaved changes, keeps its dot. True when it was the file.
##
## Or the work 0.20.5 and before kept of a file Brickworks wrote, never edited:
## that build wrote it whole, its parts in the world's order and its floor said
## on a line of its own, and the first start of the next build put the dot on
## it all the same (deskfloor). The same model as the file, line for line but
## for those two ([method same_model]), is the file as it opened too; not the
## floor line of a tab that said it had unsaved changes ([param dotted],
## tabs.json's "dirty"): 0.20.5 wrote a floor the person chose the same way as
## the one its open laid, and only its dot told them apart (floorrev's gap).
func opened_again_from(path: String, kept: PackedByteArray, dotted: bool = false) -> bool:
	if world == null or file_kept_as(path, kept, library, dotted).is_empty():
		return false
	_opened_whole = world.generation()
	_opened_parts = _parts_with_awaited()
	file_opened = path
	return true


## The text an open of the person's file at [param path] reads, when
## [param kept], the work a tab kept of it, is that file: its bytes, the text
## an open of it reads (a Studio .io's), or the same model an older build
## wrote whole ([method same_model]; its floor line taken off only when the tab
## had no dot, not [param dotted]). "" when it is not, or there is no such
## file.
static func file_kept_as(path: String, kept: PackedByteArray, in_library: PartLibrary,
		dotted: bool = false) -> String:
	if path.is_empty() or kept.is_empty() or not FileAccess.file_exists(path):
		return ""
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var read: Dictionary = ModelFilePicker.read(bytes, path.get_file(), in_library)
	if not str(read["error"]).is_empty():
		return LdrModel.text_of(bytes) if bytes == kept else ""
	var text: String = str(read["text"])
	var work: String = LdrModel.text_of(kept)
	if bytes == kept or text == work or same_model(work, text, not dotted):
		return text
	return ""


## The text a start brings back for a tab: its work [param text] (kept as
## [param kept]), or the text of the person's file it is bound to,
## [param file], when the work is that file ([method file_kept_as]). Read from
## the file, the work is kept as the file is (SourceFile), so its next write is
## the file with what changed: an older build's whole write read in its place
## stayed in the world's order, the floor said, at every write from then.
## [param dotted]: the tab was left with its dot ([method opened_again_from]).
func _work_or_file(text: String, kept: PackedByteArray, file: String, dotted: bool = false) -> String:
	if file.is_empty():
		return text
	var read: String = file_kept_as(file, kept, library, dotted)
	return read if not read.is_empty() else text


## Whether [param work], a tab's work an older build kept of the person's file
## [param file] by writing it whole, is the model that file holds: line for
## line, but for the order of the parts between two other lines (a whole write
## puts each step's bottom to top, _in_own_heights) and one line of the app's
## the file has none of, the floor an open of it lays and does not say
## (ModelFloor.unsaid), and that only in a whole write, whose parts are in
## another order: a patch keeps the file's order, so a floor said in one is the
## person's, even the one "New models start on" says now (floorrev F1). With
## [param floor_may_go] false (the tab was left with its dot) no floor line is
## taken off: 0.20.5's whole write of a floor the person chose, also that
## setting, is the same bytes as its open's own, and only the dot said which.
## Every other line as the file has it, in its place:
## a part moved, turned, painted, added, taken off or put in another step, a
## step, a sub-model, a name, a view, a light, a pin or any other line of the
## app's changed, and it is not the same model. The order of the parts within
## a step is nothing the model keeps: the app's own models are written in the
## world's order at every save.
static func same_model(work: String, file: String, floor_may_go: bool = true) -> bool:
	var ours: PackedStringArray = work.split("\n")
	var theirs: PackedStringArray = file.split("\n")
	# The floor an open of the file lays, by the rule the open itself keeps
	# (_open_into's foreign: LdrModel's author), never a reading of its own.
	var floor_off: bool = false
	if floor_may_go and ours.size() == theirs.size() + 1 and not _says_floor(theirs):
		var parsed: LdrModel = LdrModel.parse(file, "model")
		var laid: String = ModelFloor.unsaid(parsed == null
			or parsed.author.strip_edges() != "Brickworks").to_meta()
		var at: int = ours.find(laid)
		if at < 0:
			at = ours.find(laid + "\r")
		if at >= 0:
			ours.remove_at(at)
			floor_off = true
	if ours.size() != theirs.size():
		return false
	# Taken for the open's own only in a whole write (an older build's, which
	# always puts each step's parts in the world's order): a patch of the file
	# keeps its order, so a FLOOR line in one is the person's choice, even of
	# the floor "New models start on" says now (floorrev F1).
	var reordered: bool = false
	var n: int = 0
	while n < ours.size():
		if not _is_part_line(ours[n]) or not _is_part_line(theirs[n]):
			if ours[n] != theirs[n]:
				return false
			n += 1
			continue
		var run_ours: Array = []
		var run_theirs: Array = []
		var end: int = n
		while end < ours.size() and _is_part_line(ours[end]) and _is_part_line(theirs[end]):
			run_ours.append(ours[end])
			run_theirs.append(theirs[end])
			end += 1
		if run_ours != run_theirs:
			reordered = true
		run_ours.sort()
		run_theirs.sort()
		if run_ours != run_theirs:
			return false
		n = end
	return reordered or not floor_off


## Whether any of [param lines] is a FLOOR line of the app's, as its reader
## reads one (any case).
static func _says_floor(lines: PackedStringArray) -> bool:
	for line: String in lines:
		if line.strip_edges().to_upper().begins_with(ModelFloor.META.strip_edges()):
			return true
	return false


## Whether [param line] draws something: an LDraw line of type 1 to 5.
static func _is_part_line(line: String) -> bool:
	var trimmed: String = line.strip_edges()
	return trimmed.length() > 1 and trimmed[0] in ["1", "2", "3", "4", "5"] \
		and trimmed[1] in [" ", "\t"]


func _opened_again_if(said: Dictionary) -> void:
	if bool(said.get("as_opened", false)) and binding != null and not binding.unread:
		_opened_whole = world.generation()
		_opened_parts = _parts_with_awaited()


## Whether starting a new model would lose anything: bricks that are not
## in a saved model under this name, exactly as they stand.
func has_unsaved_work() -> bool:
	# Parts lifted into hand and not put down are a move begun: the file has
	# them where they stood, and closing would lose the move, so it asks.
	# Up to handkeep, a figure in hand after Ctrl+S was nothing unsaved, and
	# closing lost it (figreview2 F3).
	if builder != null and builder.holds_lift():
		return true
	# A name given to a model with no file yet ([member named_unsaved]).
	if named_unsaved:
		return true
	# A view saved, changed or taken out since the model was opened or saved
	# (SavedViews) is the person's work, whatever else is as it was: the
	# file is the only place it is kept.
	if not SavedViews.same(world.saved_views, _views_kept) \
			and world.brick_count() - scenery.size() > 0:
		return true
	# So is a light placed, changed or taken out (SceneLights).
	if not SceneLights.same(world.scene_lights, _lights_kept) \
			and world.brick_count() - scenery.size() > 0:
		return true
	# And the program for its motors, typed or set (HubProgram).
	if world.program != _program_kept and world.brick_count() - scenery.size() > 0:
		return true
	# An example as it shipped is nobody's work: New on the first visit's
	# car, untouched, asked whether to save it. The car is that by what Save
	# would write of it, the one rule ([method as_shipped]): a guest's parts,
	# or a cut kept, with nothing to undo were somebody's (carreview F1,
	# carrev2 F3). Touched, it is saved where a save holds it as it stands, as
	# any model is: a session's save_model of the car with a light put in
	# wrote lights_car.ldr, and the car still said it had changes not saved.
	if _is_first_car():
		return not as_shipped() and not _held_by_a_save()
	# Another example, while there is nothing to undo (an Open forgets the
	# history) and nothing done was forgotten ([method forgot]).
	if example and builder != null and builder.history_depth() == 0 and not _forgot_now():
		return false
	# Nor a model as it was opened, from somewhere that still has it: a file
	# of the person's opened twice over asked whether to save the first. Not
	# when steps were forgotten over it ([method forgot]): a part painted,
	# then a session begun, left nothing to undo.
	if _as_it_opened():
		return false
	# Nor an empty baseplate, unless a picture to build over is laid on it.
	if world.brick_count() - scenery.size() <= 0 and reference.is_empty():
		return false
	return not _held_by_a_save()


## Whether a file the model was saved to holds it as it stands: its own file,
## its title's, or the last it was saved to under another name.
##
## The model written out and compared only when there is a saved one to
## compare it with: on Orthanc that is a third of a second, and New asks
## this before it can ask anything else.
## Saved under another name is saved too: a session's save_model
## "small-observatory.ldr" of Small Observatory, and its open_model a
## moment later said the model had changes that were not saved.
func _held_by_a_save() -> bool:
	var written: String = ""
	var now := PackedStringArray()
	var own_now := PackedStringArray()
	# The model's own file first, whatever its name (Save writes it,
	# save_target): saved into stall.ldr, "Market Stall" was compared with
	# another model's Market Stall.ldr and New asked after every Save.
	var looked: Dictionary = {}
	for kept: String in [_known_path, saved_path(title) if title != UNTITLED else "", _saved_as]:
		if kept.is_empty() or looked.has(kept) or not FileAccess.file_exists(kept):
			continue
		looked[kept] = true
		if written.is_empty():
			# As a save writes it, its lines beyond the parts with it
			# (_with_identity), its build order not worked out again.
			written = _saving(UNTITLED, false)
			now = _brick_lines(written)
			own_now = _app_lines(written)
		# The picture to build over too (ReferenceImage): changed alone, it is
		# not what was saved.
		var text: String = FileAccess.get_file_as_string(kept)
		if not ReferenceImage.same(ReferenceImage.read(text), reference):
			continue
		# And the app's own lines: a motion kept, a step's look or name, the
		# floor, each written in no part's line, were nothing to lose, and
		# New started over without a word (smalls6 item 4).
		if _brick_lines(text) == now and _app_lines(text) == own_now:
			return true
		# A save written in the steps a person sees puts a copy's parts in
		# the section that places them (AuthorSteps.IN_PARENT), and its
		# lines are not the copy's own: the observatory saved over MCP said
		# at once that it had changes that were not saved (mcp_walk3). The
		# same parts in the same copies are the same model, and its own lines
		# the same lines, whichever section has them.
		if text.contains(LdrModel.IN_META) and _placed_lines(text) == _placed_lines(written) \
				and _app_lines(text, false) == _app_lines(written, false):
			return true
	return false


## The app's own lines of [param text] ("0 !BRICKWORKS …", in any case), and
## in a model of the author's steps each turned step's ROTSTEP, sorted: what
## an edit that writes no part's line changes. [param placed]: a step's own
## lines (its look and name, BookletLooks.WORDS) each said with the section
## and step they are in, so one moved to another step is a change, and the
## rest with their section, wherever in it the writer puts them. A section
## by its name, not its place in the file: a save writes its sections in the
## order its steps put their copies on, and one written without steps in
## another, so a nested model saved said at once it had changes not saved
## (unit_steps, keepbytes). Not the TITLE, which a save under another name
## writes, nor FROM_FILE, which only the app's own copy carries, nor
## WORKED_STEPS, a save's worked-out order, which
## [method has_unsaved_work] does not work out again, nor the copies' COPY
## and IN, which the parts' own lines are compared for.
static func _app_lines(text: String, placed: bool = true) -> PackedStringArray:
	var lines := PackedStringArray()
	var authored: bool = text.contains(LdrModel.AUTHORED_META)
	var section: String = ""
	var step: int = 0
	for line: String in text.trim_prefix(LdrModel.bom()).split("\n"):
		var bare: String = line.strip_edges()
		if not bare.begins_with("0"):
			continue
		var fields: PackedStringArray = LdrModel._fields(bare)
		if fields.size() < 2 or fields[0] != "0":
			continue
		var keyword: String = fields[1].to_upper()
		if keyword == "FILE":
			section = " ".join(fields.slice(2)).to_lower()
			step = 0
		elif keyword == "STEP":
			step += 1
		elif keyword == "ROTSTEP":
			if authored:
				lines.append("%s %d %s" % [section, step, bare] if placed else bare)
			step += 1
		elif keyword == "!BRICKWORKS" and fields.size() > 2:
			var word: String = fields[2].to_upper()
			if word in ["TITLE", "FROM_FILE", "WORKED_STEPS", "COPY", "IN"]:
				continue
			if not placed:
				lines.append(bare)
				continue
			lines.append("%s %d %s" % [section, step if authored and word in BookletLooks.WORDS
				else 0, bare])
	lines.sort()
	return lines


## The parts [param text] places, each with its colour, its sub-model copy
## and where it stands in the model, whichever section of the file has it.
func _placed_lines(text: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var model: LdrModel = LdrModel.parse(text, "saved")
	if model == null or library == null:
		return lines
	for placement: LdrModel.Placement in model.flatten(library.parts):
		var t: Transform3D = placement.transform
		var numbers := PackedStringArray()
		for v: Vector3 in [t.origin / 100.0, t.basis.x, t.basis.y, t.basis.z]:
			# Composed in another order, the same place differs in its last
			# digits; + 0.0 makes -0 read as 0.
			for n: float in [v.x, v.y, v.z]:
				numbers.append("%.4f" % (snappedf(n, 0.0001) + 0.0))
		lines.append("%s %d %s %s" % [placement.part_id, placement.color_code,
			Assemblies.path_from(placement.group, placement.unit), " ".join(numbers)])
	lines.sort()
	return lines


static func _brick_lines(text: String) -> PackedStringArray:
	var lines := PackedStringArray()
	for line: String in text.split("\n"):
		if LdrModel.is_placing(line):
			lines.append(line.lstrip(LdrModel.SPACE).rstrip(LdrModel.SPACE))
	lines.sort()
	return lines


func list_saved() -> Array[Entry]:
	var found: Array[Entry] = _saved_unread()
	for entry: Entry in found:
		entry.bricks = _counted_bricks(entry)
	return found


## The [param count] models saved last, newest first, as File › Open recent
## lists them: only those counted, each from [member _counted] unless its
## file changed since. Every model on the shelf was read and counted each
## time the submenu opened, on the main thread: with 50 saved models the
## menu froze for the reading and opened late (menufix, 2026-11-27).
func recent_saved(count: int) -> Array[Entry]:
	var found: Array[Entry] = _saved_unread().slice(0, count)
	for entry: Entry in found:
		entry.bricks = _counted_bricks(entry)
	return found


## The [param count] models saved last counted ahead of File › Open recent,
## one a frame: eight counted at once held one frame for 150 ms (menufix).
func warm_recent(count: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for entry: Entry in _saved_unread().slice(0, count):
		_counted_bricks(entry)
		if tree != null:
			await tree.process_frame


## The saved models' names and times, newest first, without reading any.
func _saved_unread() -> Array[Entry]:
	var found: Array[Entry] = []
	var dir: DirAccess = DirAccess.open(SAVE_DIR)
	if dir == null:
		return found
	for file_name: String in dir.get_files():
		if not file_name.ends_with(".ldr"):
			continue
		var entry := Entry.new()
		entry.path = SAVE_DIR + file_name
		entry.name = file_name.substr(0, file_name.length() - 4)
		entry.modified = FileAccess.get_modified_time(entry.path)
		found.append(entry)
	found.sort_custom(func(a: Entry, b: Entry) -> bool:
		return a.modified > b.modified)
	return found


## Each saved model's bricks as counted, by its path, with the time and the
## size its file had then: [modified, size, bricks, name], the name the
## model's own as its file says it (_own_name; "" for the file's). A file
## read again only once it changed, here or in another window.
var _counted: Dictionary = {}


## [param entry]'s bricks, counted, and its name made the model's own: the
## name a file is saved under is made safe for every platform (_safe_name),
## so a copy called "My first house, my version" is the file "My first house
## my version", and Welcome back, File › Open and Open recent named it so
## (uxaudit11).
func _counted_bricks(entry: Entry) -> int:
	var file: FileAccess = FileAccess.open(entry.path, FileAccess.READ)
	if file == null:
		return 0
	var size: int = file.get_length()
	var known: Array = _counted.get(entry.path, [])
	if known.size() >= 3 and int(known[0]) == entry.modified and int(known[1]) == size:
		# Counted as it was saved here: its name read from its head alone.
		if known.size() < 4:
			known.append(_own_name(entry.path, file.get_buffer(4096).get_string_from_utf8()))
		if not str(known[3]).is_empty():
			entry.name = str(known[3])
		return int(known[2])
	var text: String = file.get_as_text()
	var bricks: int = count_in(text)
	var own: String = _own_name(entry.path, text)
	_counted[entry.path] = [entry.modified, size, bricks, own]
	if not own.is_empty():
		entry.name = own
	return bricks


## The model's name as the file at [param path] says it ([param text], its
## head at least), when that name is this file's: saved under it, it is
## saved here (saved_path), so opening, renaming or deleting by it reaches
## this file. "" for none, or a name some other file would be saved under
## (a file renamed outside the app keeps its own name).
static func _own_name(path: String, text: String) -> String:
	var said: String = title_in(text, "")
	return said if not said.is_empty() and saved_path(said) == path else ""


## Whether any model is saved here: without reading each, as list_saved does.
static func any_saved() -> bool:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		return false
	for file_name: String in DirAccess.get_files_at(SAVE_DIR):
		if file_name.ends_with(".ldr"):
			return true
	return false


## The models that ship with the app, prettied up for a menu.
func list_examples() -> Array[Entry]:
	var found: Array[Entry] = []
	var dir: DirAccess = DirAccess.open(EXAMPLE_DIR)
	if dir == null:
		return found
	for file_name: String in dir.get_files():
		# The exported build strips nothing from names, but the editor
		# leaves an .import beside anything it has looked at.
		if not file_name.ends_with(".ldr"):
			continue
		var entry := Entry.new()
		entry.path = EXAMPLE_DIR + file_name
		var text: String = FileAccess.get_file_as_string(entry.path)
		entry.name = title_in(text, file_name)
		entry.bricks = count_in(text)
		entry.example = true
		found.append(entry)
	found.sort_custom(func(a: Entry, b: Entry) -> bool:
		return a.name < b.name)
	return found


func delete(path: String) -> bool:
	# Nor take anything away, for a model shared by link and looked at.
	if read_only:
		return false
	return DirAccess.remove_absolute(path) == OK


## A saved model the person deleted, renamed or put back (File, Open, Rename
## or delete saved models…; SavedModelsDialog): the account is told too
## (CloudModels).
signal removed_save(name: String)
signal renamed_save(from: String, to: String)
signal put_back_save(name: String)

## Where a deleted model is kept for Undo: in this tab's own folder, the
## newest [constant OPENS_KEPT].
const DELETED := "deleted/"


## Delete the saved model called [param name] (its file's name, as Open
## lists it): the copy kept for Undo ([method put_back]), or "" when
## nothing was deleted. Its versions stay (File, Versions…).
func delete_saved(name: String) -> String:
	var path: String = listed_file(name)
	if read_only or not FileAccess.file_exists(path) or not NewerBuild.may_write(path):
		return ""
	# Told by its file's own name (the account's row, a tab bound to it).
	var stem: String = path.get_file().get_basename()
	DirAccess.make_dir_recursive_absolute(TabSession.path(DELETED))
	var kept: String = TabSession.path(DELETED + "%d-%s.ldr" % [
		int(Time.get_unix_time_from_system() * 1000.0), name])
	# Written, not moved: on the web a written file is what makes the
	# browser store user:// again, the delete with it (src/boot/shell.html).
	var text: String = FileAccess.get_file_as_string(path)
	var file: FileAccess = FileAccess.open(kept, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(text)
	file.close()
	if DirAccess.remove_absolute(path) != OK:
		DirAccess.remove_absolute(kept)
		return ""
	_tell_page_wrote(kept, text.to_utf8_buffer())
	var held: PackedStringArray = DirAccess.get_files_at(TabSession.path(DELETED))
	held.sort()
	for n: int in maxi(held.size() - OPENS_KEPT, 0):
		DirAccess.remove_absolute(TabSession.path(DELETED + held[n]))
	removed_save.emit(stem)
	return kept


## The model [method delete_saved] kept at [param kept] saved again, under
## its own name or, when a model has that now, the next free one: the name
## it has, or "" when it could not be.
func put_back(kept: String) -> String:
	var text: String = FileAccess.get_file_as_string(kept) if FileAccess.file_exists(kept) else ""
	if text.is_empty() or read_only:
		return ""
	var stem: String = kept.get_file().get_basename()
	var was: String = stem.substr(stem.find("-") + 1)
	var name: String = _free_name(was)
	var path: String = SAVE_DIR + name + ".ldr"
	if not NewerBuild.may_write(path) \
			or not _write_saved(path, text if name == was else retitled(text, name)):
		return ""
	DirAccess.remove_absolute(kept)
	put_back_save.emit(name)
	return name


## Why a name is refused as a saved model's ([method _safe_name]).
const NAME_RULE := "A name is letters, numbers, spaces and - _ ' & , ! ( ), at most 60."
## The last rename this store made: {"from", "to" (the files), "sha" (the
## SHA-256 of the file as it was renamed)}, for another tab bound to that
## file to follow it ([method follow_rename]).
var last_rename: Dictionary = {}


## The saved model called [param from] called [param to] now, the name in
## its file and its versions (File, Versions…) going with it: "" when it is,
## or why not, in words. [param from] is the name the list gives it
## ([method listed_file]).
func rename_saved(from: String, to: String) -> String:
	var wanted: String = to.strip_edges()
	var path: String = listed_file(from)
	if read_only or not FileAccess.file_exists(path):
		return "“%s” is not saved here any more." % from
	if wanted.is_empty() or wanted == UNTITLED or _safe_name(wanted) != wanted:
		return NAME_RULE
	# The file's own name from here on: what the versions' folder, the
	# account's row and every tab bound to it know it by.
	from = path.get_file().get_basename()
	if wanted == from:
		return ""
	last_rename = {"from": path, "to": SAVE_DIR + wanted + ".ldr",
		"sha": FileBinding.sha_of(FileAccess.get_file_as_bytes(path))}
	var target: String = SAVE_DIR + wanted + ".ldr"
	# By the folder's own list: a name that differs only in case is the
	# same file on Windows and macOS, and another model on Linux.
	if DirAccess.get_files_at(SAVE_DIR).has(wanted + ".ldr"):
		return "“%s” is a saved model already. Choose another name." % wanted
	if not NewerBuild.may_write(target):
		return NewerBuild.REFUSAL
	# The model on the baseplate, when it is this one, goes on being its file
	# by what this window knew of it: renamed as it holds that, it is known as
	# written; saved elsewhere first, it is not, and the next Save asks. Known
	# as found, that save was written over by the next Save (gaterev rename).
	var ours: bool = is_own_file(path)
	var held: bool = ours and binding.holds_known()
	var was: String = binding.known_sha if ours else ""
	# A name that differs only in case is the same file on a disk that folds
	# case: written over, as it is renamed in place.
	if not _write_saved(target, retitled(FileAccess.get_file_as_string(path), wanted),
			WriteGate.ANY if FileBinding.same_path(path, target) else WriteGate.NONE):
		return "“%s” could not be written." % wanted
	_renamed = {}
	if ours:
		_renamed = {"to": target, "binding": FileBinding.read(target) if held
			else (FileBinding.unread_at(target) if binding.unread or was.is_empty()
				else FileBinding.of_sha(target, was))}
	var listed: PackedStringArray = DirAccess.get_files_at(SAVE_DIR)
	if listed.has(from + ".ldr") and listed.has(wanted + ".ldr"):
		DirAccess.remove_absolute(path)
	var versions: String = ModelVersions.folder(from)
	if DirAccess.dir_exists_absolute(versions) and not DirAccess.dir_exists_absolute(ModelVersions.folder(wanted)):
		DirAccess.rename_absolute(versions, ModelVersions.folder(wanted))
	# The model on the baseplate takes the name when it is this one (Main).
	renamed_save.emit(from, wanted)
	return ""


## [param text] written as the saved model at [param path], the page told:
## not a save of the model on the baseplate ([method _store]), so this tab
## goes on knowing its own file as it did.
##
## Through the gate ([WriteGate]): a name found free a moment before is
## written only while nothing is there ([param expect]).
static func _write_saved(path: String, text: String, expect: String = WriteGate.NONE) -> bool:
	var bytes: PackedByteArray = text.to_utf8_buffer()
	if WriteGate.write(path, bytes, expect) != WriteGate.WRITTEN:
		return false
	_tell_page_wrote(path, bytes)
	return true


## What [method rename_saved] knew of the model on the baseplate's own file as
## it renamed it: {"to": the new file, "binding": as it is known there}, {} for
## none. Taken by Main as the model takes the new name ([method know_renamed]).
var _renamed: Dictionary = {}


## The model on the baseplate is the saved model renamed to [param path], its
## name as that file [param name] now (a rename is one of the three things
## that say the bound name): known as [method rename_saved] knew it there; a
## rename it did not make, bound unread, so Save asks before it goes over a
## file nobody here has read. Known as found, a save made there before the
## rename was written over.
func know_renamed(path: String, name: String) -> void:
	if str(_renamed.get("to", "")) == path:
		binding = (_renamed["binding"] as FileBinding).copy()
	else:
		binding = FileBinding.unread_at(path)
	binding.name = name
	_renamed = {}


## Another tab's store renamed a saved model ([param moved], its [member
## last_rename]; [param from] and [param to] the names, as the file's and the
## new): this model, when that file is its own, goes on being it under the new
## name as the tab that renamed it does ([method know_renamed]), known as
## written where it knew the file as it was renamed, and its title follows
## where it was the file's name. A tab of "My build" renamed "Robin's tower"
## in File › Open in another tab said "My build ●" after (uxaudit15 #8), and
## its next Save wrote "My build" back. Whether it was its own.
func follow_rename(moved: Dictionary, from: String, to: String) -> bool:
	var path: String = str(moved.get("from", ""))
	var target: String = str(moved.get("to", ""))
	if example or path.is_empty() or target.is_empty() or not is_own_file(path):
		return false
	var was: String = binding.known_sha
	var held: bool = not binding.unread and not was.is_empty() and was == str(moved.get("sha", ""))
	binding = FileBinding.read(target) if held \
		else (FileBinding.unread_at(target) if binding.unread or was.is_empty() else FileBinding.of_sha(target, was))
	binding.name = to
	if names_file(title, from):
		title = to
	return true


## Whether [param name] is the name the saved file [param stem] (its name
## without .ldr) was saved under: the stem itself, or a name a rule of now or
## before makes it ("Robin's tower" for "Robins tower", saved before
## [constant NAME_MARKS]).
static func names_file(name: String, stem: String) -> bool:
	return not stem.is_empty() and (name == stem or _safe_name(name) == stem
		or _safe_name_unmarked(name) == stem or _safe_name_was(name) == stem)


## This model's own file was deleted by this window ([method delete_saved],
## in any tab's File › Open), or, [param elsewhere], by the account's word
## (CloudModels.deleted_elsewhere): it is not saved anywhere now, so its tab
## says so (the unsaved dot) and closing it asks, whatever was done to it
## since it was opened. Its Save writes it again under its name, said as
## making it again when it went elsewhere ([member made_again]). Whether it
## was its own.
func lost_file(path: String, elsewhere: bool = false) -> bool:
	if example or path.is_empty() or not is_own_file(path) or FileAccess.file_exists(path):
		return false
	named_unsaved = true
	lost_elsewhere = lost_elsewhere or elsewhere
	return true


## Its own file was deleted elsewhere ([method lost_file]) and nothing has
## been saved or opened in it since.
var lost_elsewhere: bool = false
## The last save made the model again after it was deleted elsewhere: what
## the bar says of it (ModelBar._saved_words), so a Save the person pressed
## out of habit is never a silent undoing of the delete (deskwalk026 F1).
var made_again: bool = false


## [param text] with its model called [param name]: the first line that
## names it, or the line a save of someone else's file names it with
## ([constant TITLE_META]), or that line put in. A saved model opens under
## the name in its file, so a file renamed alone opened, and saved, under
## its old one: over the model that has it.
static func retitled(text: String, name: String) -> String:
	var metas: MetaIndex = MetaIndex.of_text(text)
	var named: MetaIndex.Family = MetaIndex.family(["TITLE"], PackedStringArray([TITLE_META + name]))
	if not title_meta_from(metas).is_empty():
		return metas.write(text, [named])
	var was: String = title_in(text, "")
	var cut: int = text.find("\n")
	var first: String = text if cut < 0 else text.left(cut)
	if not was.is_empty() and first.strip_edges() == "0 " + was:
		# Its line end kept: a CRLF file's first line came back in "\n" alone.
		return "0 " + name + ("\r" if first.ends_with("\r") else "") \
			+ (text.substr(cut) if cut >= 0 else "\n")
	return metas.write(text, [named])


## Replace what is on screen with a model from disk. Returns how many
## bricks landed.
## Open a saved model from a path.
##
## The same code as [method open_text], because the difference between
## them was doing real harm. This one placed whatever it could and said
## nothing about the rest — and on the web most geometry is fetched
## rather than shipped, so reopening your own model dropped every part
## outside the packed set, reported the truncated count as a success,
## and then the autosave wrote the truncated model back over the file.
## Which is to say: it quietly deleted parts of somebody's model and
## then made that permanent.
func open(path: String) -> int:
	var at: int = _time_of(path)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var text: String = _file_text(path, bytes)
	if text.is_empty():
		return 0
	return _opened_from(path, open_text(text, path.get_file()), bytes, text, at)


## [method open], once what the parts the file carries are drawn from has
## been fetched, where this build has not got it ([method open_text_fetched]).
func open_fetched(path: String, job: Working.Job = null) -> int:
	# Whoever opens, as the open is asked (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	var at: int = _time_of(path)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var text: String = _file_text(path, bytes)
	if text.is_empty():
		return 0
	return _opened_from(path, await open_text_fetched(by, text, path.get_file(), null, job), bytes, text, at)


## Why the last open left the model on the baseplate as it was, in words
## ("it is empty", "there are no parts in that file"), or "" when it opened.
## A model of no parts opens too: its parts placed are 0 either way, and a
## caller that took 0 for "not opened" said "Opened … 0 parts" of a model it
## had not opened, with the last one still there to be saved under its name
## (desktop060, 2026-10-23).
var not_opened: String = ""


## The text of the file at [param path], read as [param bytes] just now (read
## here when not given); "" with [member not_opened] saying why when there
## is none to open.
func _file_text(path: String, bytes: PackedByteArray = PackedByteArray()) -> String:
	var text: String = LdrModel.text_of(kept_of(bytes if not bytes.is_empty()
		else FileAccess.get_file_as_bytes(path)).model)
	if not text.is_empty():
		return text
	not_opened = ("there is no such file" if not FileAccess.file_exists(path)
		else "it could not be read" if FileAccess.get_open_error() != OK
		else "it is empty")
	return ""


## [param result], an open of the file at [param path] read as [param bytes],
## [param text] as text, its last write at [param time] (s) as the read began:
## the moment the open kept is this file's, and so is the file the model is
## known as ([method _know_read]).
func _opened_from(path: String, result: Dictionary, bytes: PackedByteArray, text: String,
		time: int) -> int:
	if str(result["error"]).is_empty():
		example = path.begins_with(EXAMPLE_DIR)
		named_unsaved = false
		lost_elsewhere = false
		_example_file = path if example else ""
		# An open says the name the model has as its file: the one it opened
		# under.
		if path.begins_with(SAVE_DIR):
			_know_read(path, bytes, time, title)
		# The moment the open kept is this file's, its bytes as read, in its
		# folder, under the name the model now has.
		_kept_bytes = bytes
		_kept_parts = _has_parts(text)
		_kept_dir = path.get_base_dir()
		_kept_name = title
	return int(result["placed"])


## The model just opened from [param path], a saved model's file, called by
## the name it is saved under, [param name], whatever its first line says:
## an account's model is the file SAVE_DIR + name + ".ldr" (CloudModels), and
## /profile's Your models opened "Harbour boat" as "Boat", its file's first
## line, so a later Save wrote a copy beside it (toolsB, 2026-12-18). Its
## tab, Save and the account then name it alike. [param placed] its parts.
##
## A title that names the file by a rule of now or before is its name already
## ([method names_file]): "Robin's tower" in Robins tower.ldr stays so.
func named_as_saved(path: String, name: String, placed: int) -> void:
	if name.is_empty() or names_file(title, name) or _known_path != path:
		return
	title = name
	_kept_name = name
	binding.name = name
	loaded.emit(title, placed)


## What the opens in this tab took off the baseplate, so each can be undone:
## {path, name, example}, a copy of the model as it stood, what it was
## called and whether it was an example, the newest last (Edit, Undo with nothing else to undo, and History). An open
## replaced a model of 254 parts not saved with no question, Undo greyed and
## History empty, and those parts were in no file (walk180, D6 and A11,
## 2026-10-23). Opens ask first now (ModelBar.ask_to_replace); this is what
## makes a slip cost nothing, whoever opened, a Claude session too.
var opened_over: Array[Dictionary] = []
## And what an undone open took off in turn, for Redo, the newest last.
var undone_over: Array[Dictionary] = []
## How many of each are kept: the oldest goes.
const OPENS_KEPT := 10
## Where the copies are, in this tab's own folder (TabSession): the window's
## first document's here, each other document's in a folder of its own under
## it ([method aside_folder]).
const SET_ASIDE := "opened_over/"


## Where this store keeps the copies its opens took off: its own, so one
## document's first open, which forgets a run before's ([method
## _forget_opens]), never deletes another document's (editrev5 F3: an open
## in a new tab took the first tab's copy, and its Undo could not read it).
## The window's first document's is the tab's folder, as it always was; each
## other's is named by its journal, which a tab brought back at the next
## start keeps.
func aside_folder() -> String:
	if journal.is_empty():
		return TabSession.path(SET_ASIDE)
	return aside_folder_of(journal)


## The set-aside folder of the document whose journal is [param path].
static func aside_folder_of(path: String) -> String:
	return TabSession.path(SET_ASIDE + path.get_file().get_basename() + "/")
## The world's generation the latest open laid its model in. Once anything
## else empties the world (New, Clear), those opens are not undone: an Undo
## after New does not put back a model opened before it.
var _opens_in: int = -1
## The open going is Undo's ("undo") or Redo's ("redo") of one, or neither.
var _reopening: String = ""
var _asides: int = 0


## Keep the model on the baseplate, before an open takes it off, for Undo
## ([member opened_over]); or, while Undo is reopening one, for Redo. Nothing
## for nothing there: an empty baseplate, half a model still being laid, a
## run that keeps nothing. The autosave copied when it holds the model as it
## stands, as it does once the model has been still a moment: made again,
## Orthanc's held a frame half as long again as the open's longest. Otherwise
## made, a big one over frames when [param paced], as the autosave makes it.
func _set_aside(paced: bool) -> void:
	if world.generation() != _opens_in:
		_forget_opens()
	# An empty baseplate with a picture laid to build over is kept too.
	if not keeps or read_only or laying or (_is_empty() and reference.is_empty()):
		return
	var folder: String = aside_folder()
	DirAccess.make_dir_recursive_absolute(folder)
	_asides += 1
	var path: String = folder + "%d-%d.ldr" % [int(Time.get_unix_time_from_system() * 1000.0), _asides]
	_hear()
	var kept: bool = _autosave_is_model and not _pending and not _autosaving \
		and _copy_kept(own_autosave(), path)
	if not kept:
		var text: String = await _model_text(paced)
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_warning("could not keep the model an open replaced (%d)" % FileAccess.get_open_error())
			return
		file.store_string(text)
		file.close()
	var into: Array[Dictionary] = undone_over if _reopening == "undo" else opened_over
	if _reopening.is_empty():
		_drop(undone_over, 0)
	# An example stays one, and which: put back as it shipped, it is nobody's
	# work to save, and put back with a guest's parts in it, it is
	# (as_shipped reads what it is).
	# And the saved model it was, if any: put back, it Saves into that file.
	into.append({"path": path, "name": title, "example": example, "file": _example_file,
		"known": _known_now(), "apart": _apart_said()})
	_drop(into, OPENS_KEPT)


## The model's parts as a publish sends them, for the challenge's rules
## ticked as it is built (ChallengeLine): a big model's from a snapshot, made
## on a worker as the autosave is ([method _snapshot_text]), so no frame
## writes a big one whole. "" when another model was put on the baseplate
## meanwhile, to be asked again.
func text_for_rules() -> String:
	if not _snapshots():
		return to_text(title)
	var got: Dictionary = await _snapshot_text(title, false, Callable(), FramePace.light(),
		func() -> bool: return true)
	return str(got.get("text", ""))


## The model on the baseplate as the autosave writes it, a big one from a
## snapshot made on a worker when [param paced] ([method _snapshot_text]).
func _model_text(paced: bool) -> String:
	if paced and _snapshots():
		var got: Dictionary = await _snapshot_text(title, false, Callable(), FramePace.light(),
			func() -> bool: return true, "", MADE_IDENTITY)
		if not got.is_empty():
			return str(got["text"])
	return _with_identity(to_text(title))


## Whether a text of the model is made from a snapshot on a worker
## ([method _snapshot_text]): a big one's, in a running app; a small one's
## in one go, as before, in a few ms.
func _snapshots() -> bool:
	return world.brick_count() - scenery.size() >= PACED_FROM \
		and Engine.get_main_loop() is SceneTree


## [param text] with what the model is beyond its parts written under its
## title, in one go (MetaIndex): the picture to build over, the sets its bin
## was built from, the link it is shared at and the one it was copied from,
## who made it and who laid its parts; each line of them its open could not
## read where the file had it. What a save writes, and the autosave; not an
## export.
func _with_identity(text: String) -> String:
	var metas: MetaIndex = _metas_now()
	return MetaIndex.written(text, [
		_family(metas, ["REFERENCE", "REFERENCE_PICTURE"], ReferenceImage.lines_of(reference)),
		_family(metas, ["BIN"], SetBin.lines_of(bin_sets), MetaIndex.TITLE, SetBin.said_in)]
		+ _share_families(metas, share_id, remixed_from, remixed_from_version, credit_written(), made_with,
			credit_written().is_empty()))


## [member credit] as a file of the model says it: none for a credit the
## Library gave a file the person brought ([member credit_given]).
func credit_written() -> Dictionary:
	return {} if credit_given else credit


## The copies of [param kept] past the newest [param leaving], deleted.
static func _drop(kept: Array[Dictionary], leaving: int) -> void:
	while kept.size() > leaving:
		DirAccess.remove_absolute(str(kept.pop_front()["path"]))


## No open to undo or redo any more, and their copies gone: those of a run
## before this one too, in this document's own folder only ([method
## aside_folder]; another document's, in folders under the first's, stay).
func _forget_opens() -> void:
	opened_over.clear()
	undone_over.clear()
	var folder: String = aside_folder()
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)


## Whether Undo (or with [param again], Redo) can reopen what an open took
## off: nothing has emptied the world since, and for Redo nothing has been
## done since the Undo.
func can_reopen(again: bool = false) -> bool:
	if world == null or laying or world.generation() != _opens_in:
		return false
	if not again:
		return not opened_over.is_empty()
	return not undone_over.is_empty() and builder != null and builder.history_depth() == 0 \
		and builder._redo.is_empty()


## The open Undo (or Redo, [param again]) would take back (or do again), in
## words, as the history says a step: "opened “Car” in place of “Harbour
## Tug”", or "opened “Car” again" of a save of it; "" when there is none.
func reopen_words(again: bool = false) -> String:
	if not can_reopen(again):
		return ""
	var other: String = str((undone_over if again else opened_over).back()["name"])
	if other == title:
		# A save of it, or another tab's: the same model as it was before.
		return "opened “%s” again" % title
	return "opened “%s” in place of “%s”" % ([other, title] if again else [title, other])


## Whose the open Undo (or Redo, [param again]) would take back (or do
## again) is: the session's that opened (Builder.BY, [method opened_by]), ""
## the person's.
func reopen_whose(again: bool = false) -> String:
	if not can_reopen(again):
		return ""
	return Builder.whose((undone_over if again else opened_over).back())


## The newest open made by the session [param actor] (AppTools._open), for
## its undo to be the session's: an open is the person's unless the code
## that made it says.
func opened_by(actor: String, since: Dictionary) -> void:
	if not opened_over.is_empty() and not is_same(opened_over.back(), since):
		opened_over.back()[Builder.BY] = actor


## Undo the latest open, or with [param again] redo the latest undone: the
## model it took off put back as it stood, under its name, and the one on
## the baseplate kept in turn for the other. How many parts landed; -1 when
## it did not open, [member not_opened] saying why, nothing changed.
func reopen(again: bool = false, job: Working.Job = null) -> int:
	# Whoever takes the open back, as it is asked (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	if not can_reopen(again):
		not_opened = "there is no open to %s" % ("redo" if again else "undo")
		return -1
	var stack: Array[Dictionary] = undone_over if again else opened_over
	var entry: Dictionary = stack.back()
	# A copy of the autosave, read as one ([method read_kept]): read raw, the
	# journal line an older build wrote first in it was put back into the model,
	# and Save wrote it as line 1 of the person's file (bindrev2 F1).
	var text: String = LdrModel.text_of(read_kept(str(entry["path"])).model)
	if text.is_empty():
		not_opened = "its copy could not be read"
		return -1
	_reopening = "redo" if again else "undo"
	# What this takes off is set aside for the other, as the open's maker's.
	var other: Array[Dictionary] = opened_over if again else undone_over
	var newest: Dictionary = other.back() if not other.is_empty() else {}
	var result: Dictionary = await open_text_fetched(by, text, str(entry["path"]).get_file(), null, job)
	_reopening = ""
	if not other.is_empty() and not is_same(other.back(), newest):
		Builder.carry_whose(entry, other.back())
	if not str(result["error"]).is_empty():
		return -1
	stack.erase(entry)
	DirAccess.remove_absolute(str(entry["path"]))
	example = bool(entry["example"])
	_example_file = str(entry.get("file", ""))
	_know_again(entry.get("known"))
	_apart_again(entry.get("apart", {}))
	_opened_whole = -1
	if title != str(entry["name"]):
		title = str(entry["name"])
		loaded.emit(title, int(result["placed"]))
	return int(result["placed"])


## The saves of the model on the baseplate kept as versions, newest first:
## none for a model never saved (ModelVersions). Those of the file its name
## is ([method save_target]): by the name's file, "Market Stall" saved in
## stall.ldr listed Market Stall.ldr's (bindrev N1).
func versions() -> Array[ModelVersions.Version]:
	if title == UNTITLED or example:
		return [] as Array[ModelVersions.Version]
	return ModelVersions.of(save_target(title).get_file().get_basename())


## Open the version at [param path] on the baseplate, as the model it is a
## version of: under its name, [param called] or the model on the
## baseplate's, so Save makes it the newest save again. How many parts
## landed; 0 with [member not_opened] saying why when it could not be read,
## and nothing is changed.
func open_version(path: String, called: String = "", job: Working.Job = null) -> int:
	# Whoever opens it, as it is asked (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	var text: String = ModelVersions.read(path)
	if text.is_empty():
		not_opened = "it could not be read"
		return 0
	var name: String = called if not called.is_empty() else title
	var was: Variant = _known_now()
	var was_path: String = (was as FileBinding).path if was is FileBinding else ""
	# Its name's file as it is now, before the open's waits: what Save then
	# writes over, read after them, took another tab's save meanwhile with it.
	# The file that name is ([method save_target]): by the name's file, a
	# version of stall.ldr's "Market Stall" was bound to Market Stall.ldr, and
	# Save wrote that model (bindrev N1).
	var own: String = save_target(name)
	var own_at: int = _time_of(own) if was_path != own else 0
	var own_bytes: PackedByteArray = FileAccess.get_file_as_bytes(own) if own_at > 0 \
		else PackedByteArray()
	var result: Dictionary = await open_text_fetched(by, text, name, null, job)
	# Not by the parts placed or on their way: those on their way may be the
	# last model's, and that model was renamed for the one that did not open.
	if not str(result["error"]).is_empty():
		return 0
	# Not what its name's file holds: Save makes it the newest save.
	_opened_whole = -1
	# The name it is saved under, whatever its first line says.
	if title != name:
		title = name
		loaded.emit(title, int(result["placed"]))
	# A save of that model, opened as it: Save writes into its file. Known as
	# this tab knew it, where it did: taken as found, a save of it made
	# elsewhere since was written over by the version unasked.
	if was_path == own:
		_know_again(was)
	else:
		_know_read(own, own_bytes, own_at, name)
	return int(result["placed"])


## What a file calls its model: its first line, as LDraw has it, unless
## that is a placeholder, and then its file name. The autosave written
## before it kept the name said "Working model", which is no name; Studio
## starts every model "Untitled Model", whatever it is called.
static func _title_of(model: LdrModel, file_name: String) -> String:
	var said: String = model.main.title if model.main != null else ""
	if not said.is_empty() and not said in ["Working model", "Model", "model", "Untitled Model"]:
		return said
	var stem: String = file_name.get_basename()
	if stem.is_empty() or stem == autosave().get_file().get_basename():
		return UNTITLED
	return stem.capitalize()


## What a file's first line calls its model, read without parsing the
## rest: the examples list showed orthanc.ldr as "Orthanc" while the file,
## and so the bar, the share link and the booklet, called it Wizard's
## Tower. An MPD names its first section, then the title.
static func title_in(text: String, file_name: String) -> String:
	var named: String = title_meta_in(text.left(4096))
	if not named.is_empty():
		return named
	for line: String in text.left(4096).split("\n", false):
		var said: String = line.strip_edges()
		if said.is_empty():
			continue
		# Its words however they are spaced: "0\tFILE" is a FILE line.
		var words: PackedStringArray = LdrModel._fields(said)
		if words[0] != "0":
			break
		if words.size() > 1 and words[1].to_upper() == "FILE":
			continue
		said = said.substr(1).strip_edges()
		# A meta line is never the title, and the app writes its own (share,
		# remix, credit, made with) after a file's first line: for an .mpd
		# that is its 0 FILE, so they stood before the title, and a model a
		# Claude session touched (made with assistant) lost its name in the
		# autosave (m166's suite, 2026-10-24). Read past them.
		if said.begins_with("!"):
			continue
		if said.is_empty() or said.begins_with("Name:") \
				or said.begins_with("Author:") or said in ["Working model", "Model", "model",
				"Untitled Model"]:
			break
		return said
	return file_name.get_basename().capitalize()


## Open a model from text rather than from a path.
##
## Which is what opening somebody's own file means in a browser, where
## there is no path to open — and, since it is the same code either
## way, what opening one means on the desktop too.
##
## Parts the catalogue does not have are counted and reported rather
## than skipped in silence: an .ldr from elsewhere will use parts this
## does not carry, and "opened, 340 of 500 parts" is a true answer where
## "opened" is not.
##
## [param parsed]: the file already parsed, as [method open_text_fetched]
## has it, so it is not parsed twice.
func open_text(text: String, name: String = "model", parsed: LdrModel = null) -> Dictionary:
	var out: Array = []
	var asking: int = _asking()
	_open_into(out, text, name, parsed, null)
	_asked(asking)
	not_opened = str(out[0]["error"])
	return out[0]


## A model of this many parts or more opened over frames
## ([method open_text_fetched]) is laid a slice at a time; one of fewer in
## the one frame, as it always was.
const LAID_IN_SLICES_FROM := 200
## The least each slice of laying it is.
const LAID_SLICE_US := 40000

## The world's generation a model is being laid in a slice at a time, or -1:
## see [member laying].
var _laying_in: int = -1
## While a model opened over frames is being laid: from the world being
## cleared for it until every part is down and the model has its name. Its
## parts are not drawn meanwhile (BrickWorld.hold_drawing), the person's
## edits and Claude's tools wait for it (Shell.can, CommandSocket), and the
## autosave writes nothing ([method tick]): what is down is not the model.
## Over when the world is cleared again, by whatever clears it.
var laying: bool:
	get:
		return world != null and _laying_in >= 0 and _laying_in == world.generation()
## How many of its parts are not down yet, while [member laying].
var still_to_lay: int = 0
## Whether the model being laid holds the world's drawing (_let_go).
var _holding: bool = false
## A big model laid over frames is drawn once its parts are down, before
## the lattice is told of them ([signal shown]); the slices from then on
## are at least this long.
const SHOWN_SLICE_US := 250000

## A big model opened over frames is on the screen, every part down whose
## geometry is here, and is still being laid ([member laying]): the view is
## framed on it now, not once it is whole (Main).
signal shown


## [method open_text], its answer put in [param out]. With [param job] (it
## is then a coroutine) a model of [constant LAID_IN_SLICES_FROM] parts or
## more is opened a slice at a time, the job counting it: what its text says
## besides its parts read on a worker, then its parts laid over frames
## ([member laying]). 8466-1 from the library held a browser's one thread
## 3.3 to 4.2 s laying its 1,234 parts in one frame, and a desktop's 790 ms:
## 0.65 s of that was reading its 36 MB for its meta lines and keeping it as
## its file (SourceFile), the rest each part put down and told to the
## lattice.
func _open_into(out: Array, text: String, name: String, parsed: LdrModel,
		job: Working.Job, called: String = "", persons: bool = false) -> void:
	# Whoever opens, carried to the clear frames on (Builder.carry): the
	# clear is their own edit, and moves their model on with it, so a
	# session's open_model goes on in the model it opened; another's open
	# meanwhile refuses this one's clear.
	var by: Builder.Intent = Builder.carry()
	open_phases = {}
	_phase_at = Time.get_ticks_usec()
	_phase_frame = Engine.get_process_frames()
	var bom: bool = text.begins_with(LdrModel.bom())
	text = text.substr(1) if bom else text
	var model: LdrModel = parsed if parsed != null else LdrModel.parse(text, name)
	_phase("parse")
	if model == null:
		out.append({"placed": 0, "missing": 0, "error": "that is not an LDraw file"})
		return
	# Opened by a person, the frame given back between the reading's steps
	# whenever its slice is spent: where there are no threads each was in
	# one frame with the next, Orthanc's first frame 0.8 s (paceweigh). The
	# model on the baseplate is not touched until it is cleared, below.
	await _between_phases(job)
	# A part made in the app it carries as other text than this library's
	# part of its name is someone else's: opened, kept and saved under a name
	# of its own, the person's own untouched (CustomParts.own_names). The
	# file is kept (SourceFile) as renamed, so a save writes it so.
	var owned: Dictionary = CustomParts.own_names(library, text, model, name)
	text = owned["text"]
	model = owned["model"]
	renamed = owned["names"]
	# Parts the file brought with it, made here or somewhere else, join
	# the library before anything asks whether the library has them: with a
	# job, built over frames. A worker reading the library meanwhile reads a
	# version of it (PartLibrary.begin_reading), and nothing waits for it.
	var taken: Array = []
	if job != null:
		await CustomParts.take_into(taken, library, model, job)
	else:
		CustomParts.take_into(taken, library, model, null)
	var carried: Dictionary = taken[0]
	for problem: String in carried["problems"]:
		push_warning("could not build a part the file carries: " + problem)
	_phase("carried")
	await _between_phases(job)

	var flattened: Array = model.flatten(library.parts)
	_phase("flatten")
	await _between_phases(job)
	# The steps the file carries go on to every part: an author's, and the
	# app's own saved ones, kept as they were saved and still no one's
	# (LdrModel.steps_are_saved, BrickWorld.steps_own). Worked out afresh
	# only for a file with none (stepkeep2).
	var authored: bool = model.steps_are_kept()
	# Each part's number as the file has it, before it is made what is put
	# down: what the list of moved and missing parts names ([member moved]).
	var numbers_said: PackedStringArray = MovedParts.said_of(flattened)
	var read_as: Dictionary = {}
	var mirrored_lines: Dictionary = _as_placed(flattened, library, authored, read_as)
	model.kept_lines["read_as"] = read_as
	# A model saved with no parts opens as that: an empty model under its
	# name. It was refused as "no parts", and the model before it was left
	# on the baseplate for a save to write under this one's name.
	if flattened.is_empty():
		var why: String = _why_not_a_model(text)
		if not why.is_empty():
			out.append({"placed": 0, "missing": 0, "waiting": 0, "error": why})
			return

	# Everything decided before anything is destroyed.
	#
	# Tearing the world down and then discovering that not one part
	# could be placed leaves the person with an empty baseplate where
	# their model was, and — because the count was never checked — a
	# message saying it opened.
	var known: Array = []
	var missing: Dictionary = {}
	var waiting: Dictionary = {}
	var made_again: Dictionary = {}
	for item: Variant in flattened:
		var placement: LdrModel.Placement = item
		# A piece the app makes itself (a band's, a coil's) whose FILE
		# section the file has lost, as a tool that cannot read one drops
		# it: made again from its name, as the tool made it. A band went
		# off the baseplate whole without (springs, 2026-10-30).
		if not library.parts.has(placement.part_id) and Bands.is_piece_id(placement.part_id) \
				and not made_again.has(placement.part_id):
			made_again[placement.part_id] = Bands.piece_part(library, placement.part_id)
		if not library.parts.has(placement.part_id):
			missing[placement.part_id] = int(missing.get(placement.part_id, 0)) + 1
		elif not library.is_resident(placement.part_id):
			# In the catalogue but not yet fetched, which on the web is
			# most of it. Counted apart from missing, because asking for
			# it and trying again is an answer and "this part does not
			# exist" is not.
			waiting[placement.part_id] = true
			known.append(placement)
		else:
			known.append(placement)
	# Each asked for now, by the name it is laid under, before anything is
	# laid: on its way while the rest of the open goes on, and joined, not
	# asked again, by the part laid that wants it (PartLibrary.request_mesh).
	# Most were asked as the file was read (ask_geometry); this is a mirrored
	# part's other hand, and an open of text read here. Not one whose fetch
	# failed since this open asked: it is not coming.
	library.want(waiting.keys().filter(func(id: String) -> bool: return not _gave_up.has(id)))
	var listed: Dictionary = MovedParts.listing(flattened, numbers_said, missing, library,
		MovedParts.own_lines(model))

	_phase("known")
	await _between_phases(job)
	# Why each part the file carries that is not here could not be drawn.
	var unbuilt: Dictionary = {}
	for id: String in carried["unbuilt"]:
		if missing.has(id):
			unbuilt[id] = carried["unbuilt"][id]
	if known.is_empty() and not flattened.is_empty():
		out.append({"placed": 0, "missing": missing.size(), "waiting": 0,
			"missing_ids": missing, "unbuilt": unbuilt,
			"error": "none of the %d parts in that file are in the library (%s)%s"
				% [missing.size(), named_counts(missing),
					"" if unbuilt.is_empty() else ": " + unbuilt_words(unbuilt)]})
		return

	var paced: bool = job != null and known.size() >= LAID_IN_SLICES_FROM
	var foreign: bool = model.author.strip_edges() != "Brickworks"
	# Someone else's file is kept, so a save writes back what nobody changed
	# as it was (SourceFile); so is a file of the person's, whoever wrote it:
	# one given or picked on the desktop ([param called], bound to it), and its
	# tab's work a start brings back ([param persons]). Only the app's own are
	# written whole, as always: its models, the examples, the guide's house.
	# Taken for the app's own by its "Author: Brickworks", Lighthouse.ldr given
	# and never edited was written whole into its tab's work, its floor said and
	# its parts in the world's order, and came back with the dot (deskfloor).
	# Made before the model is stood on the ground: the file's coordinates.
	# With what the text says besides its parts, read from the whole of it:
	# on a worker for a big model, the frames going on.
	var keeps: bool = foreign or persons or (not called.strip_edges().is_empty()
		and not OS.has_feature("web"))
	var absent: Array = flattened.filter(func(p: LdrModel.Placement) -> bool:
		return not library.parts.has(p.part_id))
	var reading: Callable = func() -> Dictionary:
		return _read_text(text, model, known, mirrored_lines, authored, absent, foreign, keeps)
	var read: Dictionary
	if paced:
		# Read while the geometry on its way comes, as neither needs the
		# other: read after it, a big file's read (0.3 s of 10297-1's open,
		# 0.65 s of 8466-1's) began only once the last part had come.
		var geometry: Callable = func() -> void:
			if not waiting.is_empty():
				await _await_geometry(waiting, job)
				_phase("geometry")
		read = await _off_frame(reading, geometry)
	else:
		read = reading.call()
	var source: SourceFile = read["source"]
	_phase("source")

	# What is on the baseplate kept first, so the open can be undone.
	await _set_aside(job != null)
	if Builder.on(by, ModelDocument.edit_world.bind(world, "open", func() -> bool:
		world.clear()
		return true)) == null:
		out.append({"placed": 0, "missing": 0, "waiting": 0, "error": ModelDocument.last_refusal})
		return
	builder.lattice.clear()
	builder.forget_history()
	scenery.clear()
	awaited.clear()
	_session_puts.clear()
	_told_not_coming = false
	_phase("clear")
	_source = source
	_opened_in = world.generation()
	_opens_in = world.generation()
	# Whatever arrives from now is put down in this model (place_awaited).
	_awaited_in = world.generation()
	# What the file holds that is not on the baseplate: kept in it, and said.
	unshown = missing.duplicate()
	if source != null and not missing.is_empty():
		unshown = source.unshown(absent)
	elif not missing.is_empty():
		unshown = _unshown_of(absent)
	# The app's own file carries them itself (_text_into).
	_absent = absent if source == null else []
	_held_files = (carried["files"] as Dictionary).duplicate()

	# Which copy of the file each copy is, by its path, wherever an edit
	# takes it (Builder.regroup): its parts' lines (SourceFile.patch).
	if source != null:
		world.unit_chains = model.unit_chains.duplicate()
	# Each sub-model copy's step in the one that places it, by its path.
	if authored:
		world.unit_steps = model.unit_steps.duplicate()
	world.steps_own = model.steps_are_saved()
	# And how its booklet shows them: ROTSTEP's turns and the app's own
	# lines (BookletLooks); where the steps are not the author's, only the
	# whole booklet's, its page set up and guides (_read_text).
	world.step_looks = read["looks"]
	# A sub-model's own lights and views, by its definition, wherever an
	# edit takes its copies (BrickWorld.section_lines).
	world.section_lines = Assemblies.lines_of(model)
	# And each section's name in the file, a whole write's again.
	world.section_files = model.file_names()
	# And every line of its sections it does not read, beside the line it
	# was beside: a whole write writes it there again (LdrModel.kept_lines).
	world.kept_lines = model.kept_lines
	# Stood on the ground before anything is placed, from every part in it;
	# and brought down onto it, when another tool drew it up in the air.
	var up: Vector3 = lift_for(known, foreign)
	_phase("lift")
	var laying_in: int = world.generation()
	if paced:
		_laying_in = laying_in
		still_to_lay = known.size()
		world.hold_drawing()
		_holding = true
		# Nothing of it is drawn meanwhile, only the bar: long slices, as
		# each frame given back costs its own drawing (8466-1 in a browser
		# drawing in software was laid in 7.4 s of short slices where its
		# one frame took 6.1 s).
		job.slices_of(LAID_SLICE_US)
		job.percent = true
		job.count(0, known.size() * 2)
		# Each part's geometry to hand first, a slice at a time: on the
		# desktop it is read from disk when it is first asked for.
		var asked: Dictionary = {}
		for item: Variant in known:
			var part_id: String = (item as LdrModel.Placement).part_id
			if not asked.has(part_id):
				asked[part_id] = true
				library.mesh_for(part_id)
			if job.due():
				await job.next()
				if world.generation() != laying_in:
					_put_away(out, job)
					return
	# A turned part's cover is the slow half of putting it down, and depends
	# on nothing but the part and its turn: all of them set going at once,
	# first, and worked out while the parts are drawn.
	_unregistered = []
	if not lattice_later and paced:
		await builder.prepare_covers(known, job)
		if world.generation() != laying_in:
			_put_away(out, job)
			return
	elif not lattice_later:
		builder.prepare_covers(known)
	_phase("covers")
	var down: Array[int] = []
	# A slice of parts at a time, each slice one edit of the model
	# (ModelDocument.edit), never one a part: the edit closes before the
	# slice gives the frame back (_lay_some).
	var laid_to: int = 0
	while laid_to < known.size():
		laid_to = int(ModelDocument.edit_world(world, "open", _lay_some.bind(known, laid_to, up, down,
			job if paced else null)))
		if laid_to < known.size():
			job.count(down.size())
			await job.next()
			if world.generation() != laying_in:
				_put_away(out, job)
				return
	var placed: int = down.size() - down.count(0)
	_phase("draw")
	if paced:
		# Drawn now, every part down whose geometry is here, and the rest
		# done with it on the screen: the covers, the lattice told of each
		# part, what arrived meanwhile. The hotel's 3,164 parts were nothing
		# to look at until all of that was (walk180, A8). Still being laid:
		# edits, Claude's tools, the autosave and whatever reads the model as
		# built wait (BrickWorld.is_being_laid). Once it is drawn a browser
		# drawing in software takes half a second a frame whatever the slice,
		# so the slices are long from here.
		var floor_said: ModelFloor = read["floor"]
		model_floor = floor_said if floor_said != null else ModelFloor.unsaid(foreign)
		world.laying = true
		world.rebuild_slice_us = SHOWN_SLICE_US
		_let_go()
		job.slices_of(SHOWN_SLICE_US)
		shown.emit()
		_phase("shown")
	# Then the lattice told of each, in the same order, once the covers are in.
	if not lattice_later:
		while paced and not builder.covers_ready():
			await job.next()
			if world.generation() != laying_in:
				_put_away(out, job)
				return
		builder.finish_covers()
	_phase("covered")
	for n: int in known.size():
		if down[n] != 0:
			var placement: LdrModel.Placement = known[n]
			if lattice_later:
				_unregistered.append([down[n], placement.part_id, placement.transform])
			else:
				builder.register(down[n], placement.part_id, placement.transform)
		if paced and job.due():
			job.count(known.size() + n)
			still_to_lay = known.size() - n
			await job.next()
			if world.generation() != laying_in:
				_put_away(out, job)
				return
	if paced:
		# What arrived while the rest went down, down now: it was not put
		# down then (place_awaited), as the model was not whole. A slice at
		# a time too, as 8466-1's put down at once were 0.86 s of a
		# browser's frame; and looked over again until a look finds none,
		# as more may arrive between slices.
		var landed: bool = false
		var landing: bool = true
		while landing:
			landing = false
			var still: Array[LdrModel.Placement] = []
			for placement: LdrModel.Placement in awaited:
				if not library.is_resident(placement.part_id):
					still.append(placement)
					continue
				var at: Transform3D = awaited_at(placement)
				var brick_id: int = ModelDocument.edit_world(world, "open", world.add_brick.bind(
					placement.part_id, placement.color_code, at, 0, ""))
				if brick_id == 0:
					still.append(placement)
					continue
				world.get_brick(brick_id).group = placement.group
				world.get_brick(brick_id).unit = placement.unit
				world.get_brick(brick_id).step = placement.step
				world.get_brick(brick_id).origin = placement.origin
				builder.register(brick_id, placement.part_id, at)
				placed += 1
				landing = true
				if job.due():
					await job.next()
					if world.generation() != laying_in:
						_put_away(out, job)
						return
			awaited = still
			landed = landed or landing
		_laying_in = -1
		world.laying = false
		world.rebuild_slice_us = FramePace.LEAST_US
		still_to_lay = 0
		job.count(known.size() * 2)
		if landed and awaited.is_empty():
			_settle()
	_phase("place")

	# The ones that were not to hand are on their way, asked for before any
	# was laid, and each is put down as it arrives (place_awaited): asked
	# again here, each is moved ahead of the bin's pictures, never fetched
	# twice. One whose fetch failed since this open asked for it is not
	# coming, and is named ([member lost]).
	var asked_for: Dictionary = {}
	lost = {}
	var coming: bool = false
	for placement: LdrModel.Placement in awaited:
		var part_id: String = placement.part_id
		if _gave_up.has(part_id) and not library.is_on_its_way(part_id):
			lost[part_id] = int(lost.get(part_id, 0)) + 1
			continue
		coming = true
		if not asked_for.has(part_id):
			asked_for[part_id] = true
			library.request_mesh(part_id, true)
	# Said here, with the open: not_coming says it of a part whose fetch
	# fails from now, once none is on its way.
	_told_not_coming = not lost.is_empty() and not coming
	# The app's own file is written whole from what is down, a moved part by
	# the number it moved to: only someone else's keeps the old one.
	if source == null:
		for number: String in listed.keys():
			if str(listed[number]["kind"]) == MovedParts.MOVED:
				listed.erase(number)
	moved = listed

	# A model from a file: nobody emptied the baseplate. Unless the file
	# itself is empty: then it is kept so, as one begun empty is (begin).
	emptied = flattened.is_empty()
	title = _title_of(model, name)
	# Opened from text, it is no saved model, whatever it is called: the opens
	# of one say which once it is open (_opened_from, open_version, reopen, a
	# restore's _bind_restored). Left as the last model's file, or taken for
	# the saved model of its name, Save wrote it over that model.
	_forget_known()
	if source != null:
		source.own_title = title
		source.said_title = model.main.title if model.main != null else ""
		var named: String = read["title"]
		if not named.is_empty():
			title = named
		source.file_says = named if not named.is_empty() else source.said_title
	# A file of the person's on the desktop: called as the file is, the name
	# Files shows and Save writes (ModelBar.disk). Called by its first line,
	# "Red car.ldr" was "Car", "Bay from Studio.io" "Bay From Studio", and
	# Ctrl+S wrote a "Car.ldr" in the app's own folder, never the file
	# (desktopwalk 1 and 7). That first line stays the file's own: a save
	# under the file's name says no other (_meta_families' TITLE).
	# On the web only a file kept as it is: one the app wrote, written whole,
	# went out headed with the file's name in place of its title line.
	if not called.strip_edges().is_empty() and (source != null or not OS.has_feature("web")):
		title = called.strip_edges()
		if source != null:
			source.own_title = title
			source.file_name = title
	# The app's own copy of a file it went by the name of (a kept model:
	# FROM_FILE_META), opened by no file name of the person's (File › Open, a
	# start, a version): that file's still, its line of the app's naming it the
	# app's own, not the file's. A file the person opened goes by its own
	# name, and its lines are its own: 10179-1.ldr from an All my models zip
	# lost two of them, and falcon.ldr took the name "10179-1".
	var from_file: Dictionary = read["from_file"]
	if source != null:
		source.from_file_line = str(read["from_file_line"])
	if source != null and not from_file.is_empty() and called.strip_edges().is_empty():
		source.file_name = str(from_file.get("name", ""))
		source.file_says = str(from_file.get("title", ""))
		source.kept_copy = true
		# And the person's own line its file had, which the app's took the
		# place of (SourceFile.own_from_file).
		source.file_had = str(from_file.get("had", ""))
	# Bound again by whoever opened a person's file, once it is open; its first
	# line kept to head a write of it (heading_for).
	file_opened = ""
	heading_kept = false
	file_heading = model.main.title if model.main != null else ""
	someone_elses = foreign
	share_id = read["share"]
	remixed_from = read["remix"]
	remixed_from_version = read["remix_version"] if not remixed_from.is_empty() else 0
	credit = read["credit"]
	credit_given = false
	credit_needs = {}
	# The app's own copy of a file the person brought (FROM_FILE: kept by its
	# name, a tab brought back, File › Open of it): its credit held to the
	# Library again, as at the file's own open (Main._credit_from_disk), never
	# taken from a line the file may have carried in (filecredit).
	if source != null and source.kept_copy and brought_opened.is_valid():
		_credit_asked = model_now()
		brought_opened.call_deferred(self, text, source.file_name)
	made_with = read["made"]
	var said: ModelFloor = read["floor"]
	model_floor = said if said != null else ModelFloor.unsaid(foreign)
	_floor_unsaid = model_floor.to_meta() if said == null else ""
	from_set = read["set"]
	hidden_scheme = read["hidden"]
	world.cut_kept = read["cut"]
	# The views it keeps (SavedViews), where the model now stands.
	world.saved_views = SavedViews.placed(read["views"], _lift_now())
	# Their names drawn as written in every language (Language.keep_name).
	for view: Dictionary in world.saved_views:
		Language.keep_name(str(view["name"]))
	_views_kept = world.saved_views
	# The lights placed in it (SceneLights), where the model now stands; and
	# its light lines this cannot read, kept to be written back, and said.
	var lit: Dictionary = read["lights"]
	world.scene_lights = SceneLights.placed(lit["lights"], _lift_now())
	_lights_kept = world.scene_lights
	_lights_read = lit
	_lights_in = _opened_in
	# Every app line it has, each its reader took marked so: those none took
	# go back as they are, where they were (MetaIndex.lines_for).
	_metas_read = read["metas"]
	_metas_in = _opened_in
	_eol_opened = _metas_read.eol
	_bom_opened = bom
	pins = read["pins"]
	bin_sets = read["bin"]
	reference = read["reference"]
	# The program for its motors (HubProgram), as written.
	world.program = read["program"]
	_program_kept = world.program
	world.motions = read["motions"]
	if not world.motions.is_empty():
		# Where each part stood as the file has it: a joint is measured from
		# here, so a door saved open is known to be open (Motions.Joint.at).
		for brick: BrickWorld.Brick in world.bricks():
			world.motions.snapshot[brick.id] = brick.transform
		_find_joints()
	elif not world.motions.locks.is_empty():
		_find_joints()
	# A lock line naming parts the model has not got, nor has on its way:
	# said once at the open, kept in the file as it is (jlreview L2).
	world.motions.locks_unfound = _locks_unfound()
	example = false
	_opened_whole = world.generation()
	_opened_parts = _parts_with_awaited()
	# Where each part not on the baseplate is in the tree, carried by every
	# change from now (BrickWorld.held_paths): a rename or a Make round its
	# copy takes it with it (place_awaited, _text_into).
	var held: Dictionary = {}
	for placement: LdrModel.Placement in _held_placements():
		var open: String = Assemblies.path_from(placement.group, placement.unit)
		if not open.is_empty():
			held[open] = open
	world.held_paths = held
	# And the frame each sub-model's own lines are in, for each of its copies
	# as the file placed it, carried with it from now (BrickWorld
	# .section_frames).
	if not world.section_lines.is_empty():
		var tree := Assemblies.new()
		tree.world = world
		tree.builder = builder
		tree.library = library
		tree.scenery = scenery
		world.section_frames = tree.frames_read(model, up)
	_phase("meta")
	loaded.emit(title, placed)
	_phase("loaded")
	# The model down as its file says it: an unedited save writes the file.
	# Its bytes, folder and name are a path open's alone (_opened_from): an
	# open of text kept none, as no save's folder is "".
	_keep_moment(PackedByteArray(), false, "", "")
	# Still arriving: those asked for now, not every part whose geometry was
	# not read yet. A desktop reads it from disk as each is put down, and a
	# Studio file opened there said "4 are still arriving" of parts it had
	# drawn.
	out.append({"placed": placed, "missing": missing.size(),
		"waiting": asked_for.size(), "missing_ids": missing, "error": "", "lost": lost,
		"moved": listed, "unshown": unshown, "kept": source != null or not _absent.is_empty(),
		"unbuilt": unbuilt, "lights_unread": lights_unread_words,
		"motions_unread": motions_unread_words, "views_unread": views_unread_words,
		"program_unread": program_unread_words})


## A file's placements made what this library puts down, in place: Studio's
## names as LDraw's, a retired number as the part it became, a part drawn
## in one colour only as the part it draws, and a mirrored copy's parts each
## where its reflection is, in its other hand where it has one. Steps the
## file's author did not give are cleared ([param authored]). The mirrored
## placements' lines ("line|unit" -> true), for SourceFile. What an open and
## a model put into this one ([method held_from]) both read a file as.
##
## And into [param read_as], each part put down otherwise than its line
## places it, by its origin (Placement.origin) -> [the part put down, the
## turn and shift that take it to where its line puts it (in its own axes,
## so it holds wherever the part is moved), the part its line names]: a
## mirrored copy's part in its reflection, a retired number moved. A whole
## write reads a copy's frame, and writes the lines of the copy a section is
## written from, by those while each holds (Assemblies._read_vote,
## Assemblies.as_lined, Assemblies.line_of).
static func _as_placed(flattened: Array, library: PartLibrary, authored: bool,
		read_as: Dictionary = {}) -> Dictionary:
	var mirrored_lines: Dictionary = {}
	for item: Variant in flattened:
		var placement: LdrModel.Placement = item
		if not authored:
			placement.step = -1
		placement.part_id = studio_part(placement.part_id, library)
		var lined: Transform3D = placement.transform
		var named: String = placement.part_id
		if placement.mirrored:
			mirrored_lines["%d|%s" % [placement.line, placement.unit]] = true
			Assemblies.unmirror(placement, library)
		# Before the lift is worked out from it and before it waits for
		# geometry by the right name.
		as_moved(placement, library)
		# A part LDraw draws in one colour only, kept for old files, as the
		# part it draws in that colour (303923, 3039 in blue): drawn the same,
		# and the parts list and a BrickLink order name a part made now.
		var colour: int = library.current_colour(placement.part_id)
		if colour >= 0:
			placement.part_id = library.current(placement.part_id)
			placement.color_code = colour
		# By the part put down: recorded by the name before, a mirrored
		# 303923's line was never its 3039's (Assemblies.line_of), and it
		# voted from its reflection (mirrorreview N3).
		if not placement.origin.is_empty() and placement.transform != lined:
			read_as[placement.origin] = [placement.part_id,
				placement.transform.affine_inverse() * lined, named]
	return mirrored_lines


## Why [param text], which places no part, is not a model to open: "" for
## an LDraw model with nothing in it, every line of its model a comment or a
## meta line as a model saved empty is, here or by any LDraw tool, its
## sub-models' parts placed by nothing (the last copy of its one sub-model
## taken off and saved: its block is kept, kt5check F5, and the file was
## refused at the next open). A file of anything else places nothing because
## it is not a model, and opening it would put an empty baseplate where the
## person's model was.
static func _why_not_a_model(text: String) -> String:
	var lines: int = 0
	var drawn: bool = false
	var files: int = 0
	for raw: String in text.trim_prefix(LdrModel.bom()).split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		lines += 1
		if line[0] not in "012345" or (line.length() > 1 and line[1] not in " \t"):
			return "that is not an LDraw file"
		if LdrModel.section_word(line) == "FILE":
			files += 1
		# A line drawn in a sub-model's section, after the first FILE, is
		# one nothing placed: the model itself still has nothing in it.
		drawn = drawn or (line[0] != "0" and files <= 1)
	if lines == 0:
		return "it is empty"
	return "there are no parts in that file" if drawn else ""


## What a model's [param text] says besides its parts, and the file kept as
## it is when it is someone else's ([param foreign]) or the person's
## ([param keeps]): read from the whole text and from nothing else, so on any
## thread.
static func _read_text(text: String, model: LdrModel, known: Array, mirrored_lines: Dictionary,
		authored: bool, absent: Array, foreign: bool, keeps: bool) -> Dictionary:
	# Every line of the app's own found once, by its section (MetaIndex), and
	# each feature's taken from there: the model's own alone, a sub-model's
	# its own (lightpaths). Each reader scanned the whole text, a dozen times
	# over an open.
	var metas: MetaIndex = MetaIndex.of_text(text)
	return {
		"metas": metas,
		"source": SourceFile.make(text, model, known, mirrored_lines, authored, absent)
			if keeps else null,
		# A step's look is kept by its step's number, which means nothing
		# where the steps are not the author's; the booklet's own, its page
		# set up and guides with it, is the whole booklet's either way. Read
		# only with the author's steps, a model of the app's own steps lost
		# its page setup at every open (pagesetup2, 2026-11-06).
		"looks": BookletLooks.read(text, model._assembly_names(), model.main_key)
			if authored else BookletLooks.booklet_wide(BookletLooks.read(text,
				model._assembly_names(), model.main_key)),
		"title": title_meta_from(metas) if foreign else "",
		"from_file": from_file_from(metas),
		"from_file_line": from_file_line(metas),
		"share": share_from(metas),
		"remix": remix_from(metas),
		"remix_version": remix_version_from(metas),
		"credit": credit_from(metas),
		"made": made_from(metas),
		"floor": ModelFloor.read_from(metas),
		"set": set_from(metas, text),
		"bin": SetBin.read_from(metas),
		"reference": ReferenceImage.read_from(metas),
		"hidden": HiddenColours.read_from(metas),
		"cut": CutShape.read_from(metas),
		"views": SavedViews.read_from(metas),
		"lights": SceneLights.read_from(metas),
		"motions": Motions.read_from(metas),
		"program": ProgramLine.read_from(metas),
		"pins": PinnedComments.read_from(metas),
	}


## [param work] done on a worker, the frames going on meanwhile: what it
## returns. [param meanwhile], a coroutine, is awaited on this thread while
## the worker works.
static func _off_frame(work: Callable, meanwhile: Callable = Callable()) -> Variant:
	var done: Array = [null]
	var task: int = WorkerTasks.add(func() -> void: done[0] = work.call(), false,
		"read a model's text")
	if meanwhile.is_valid():
		await meanwhile.call()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	return done[0]


## The open's parts [param known] put down from [param from], each lifted by
## [param up], until [param job] says the slice is spent (none: to the end);
## each part's brick id into [param down], 0 for one whose geometry is not
## here yet, which waits in [member awaited]. Where the next slice starts.
## Run inside one edit of the model a slice (_open_into). A file's part is
## nobody's here: the file's MADE line says who made it (made_with), whoever
## opens it, a session's call too. Its geometry is asked for first: on the
## desktop it is read from disk when it is asked for, and only a part that
## still has none is waited for.
func _lay_some(known: Array, from: int, up: Vector3, down: Array[int], job: Working.Job) -> int:
	var at: int = from
	while at < known.size():
		var placement: LdrModel.Placement = known[at]
		at += 1
		placement.transform.origin += up
		var brick_id: int = world.add_brick(placement.part_id, placement.color_code, placement.transform, 0, "")
		down.append(brick_id)
		if brick_id == 0:
			awaited.append(placement)
		else:
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			brick.group = placement.group
			brick.unit = placement.unit
			brick.step = placement.step
			brick.origin = placement.origin
		if job != null and job.due():
			break
	return at


## A model being laid a slice at a time put away before it was whole: the
## world was cleared under it. What has been done of it stays undone.
func _put_away(out: Array, job: Working.Job) -> void:
	still_to_lay = 0
	_let_go()
	world.laying = false
	world.rebuild_slice_us = FramePace.LEAST_US
	job.count(0)
	out.append({"placed": 0, "missing": 0, "waiting": 0,
		"error": "it was put away before all of it was down"})


## The model being laid let go of, to be drawn from the end of this frame a
## slice of the batches a frame (BrickWorld.rebuilds_in_slices): once, as
## another may hold the drawing too (Assistant._apply).
func _let_go() -> void:
	if _holding:
		_holding = false
		world.release_drawing()


## The lattice told of a model's parts after it is on screen, a slice at a
## time (register_later), not as it opens: the shared model's viewer, whose
## parts are only looked at. It is what is under a pointer there, nothing
## more, and on 4,000 parts of a slowed phone it was over a second before
## the model was up.
var lattice_later: bool = false
var _unregistered: Array = []


## The parts open_text left the lattice to be told of, told now, a slice a
## frame, of at least [param least_us] (FramePace). A model opened again
## meanwhile starts its own list.
func register_later(least_us: int = FramePace.LEAST_US) -> void:
	var pace := FramePace.new(least_us)
	var list: Array = _unregistered
	while not list.is_empty() and is_same(list, _unregistered):
		var item: Array = list.pop_back()
		if world.get_brick(int(item[0])) != null:
			builder.register(int(item[0]), str(item[1]), item[2])
		if pace.due():
			await pace.next()


## [method open_text], once the LDraw library's own files the parts the file
## carries are drawn from, which this build has not got, have been fetched
## (CustomParts.fetch_sources): on the web and in a desktop download, the
## subparts and parts no build ships. At once, with nothing fetched or
## waited for, in a checkout and for a file that needs nothing.
## [param parsed] is [param text] already read (ModelBar.read_off_frame).
## With [param job], the work the status bar shows (File, Open, the
## library, a version), over frames: a big file read on a worker, its
## flexible parts built on workers, and a big model laid a slice at a time
## ([method _open_into]), the job counting it.
##
## [param by] is whoever opens, carried from where the open was asked, before
## its first wait (Builder.carry): the open lands only in the model that was
## open then. Taken here, after a caller's fetch or read on a worker, it was
## a ticket on whatever was open by then, and the open went down over a model
## a session had opened and changed meanwhile (editrev4 F2).
## [param called]: the model's name as the person's file is named ([method
## ModelBar.file_title]), whatever its first line says; "" for the file's own
## ([method _title_of]). [param persons]: the work of a tab
## bound to a file of the person's, which a start brings back: kept as that
## file is, whoever wrote it ([method _open_into]).
func open_text_fetched(by: Builder.Intent, text: String, name: String = "model",
		parsed: LdrModel = null, job: Working.Job = null, called: String = "",
		persons: bool = false) -> Dictionary:
	var began: int = Time.get_ticks_usec()
	var model: LdrModel = parsed
	if model == null and job != null and text.length() >= READ_OFF_FRAME_FROM:
		model = await _off_frame(func() -> LdrModel: return LdrModel.parse(text, name))
	elif model == null:
		model = LdrModel.parse(text, name)
	if model == null:
		var read: Variant = Builder.on(by, open_text.bind(text, name))
		if read == null:
			not_opened = ModelDocument.last_refusal
			return {"placed": 0, "missing": 0, "waiting": 0, "error": not_opened}
		return read
	# Every open, with a job or not: the viewer of a shared link, the working
	# model put back at start-up, a session's open_model, Together. Asked only
	# with a job, a file's own parts waited for its carried parts' LDraw files
	# and their copies' geometry (fetch_sources) before any was asked.
	var asking: int = _asking()
	ask_geometry(model)
	if job != null and not model.generated.is_empty():
		await CustomParts.warm_skins(library, model)
	var parsed_in: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	await CustomParts.fetch_sources(library, model, job == null)
	# And the skins that waited for a file fetched just now, built the same
	# way: built by the open, each was waited for in its frame (8466-1's
	# zdampedshock1 spring, 1.5 s of a browser's).
	if job != null and not model.generated.is_empty():
		await CustomParts.warm_skins(library, model)
	var fetched_in: float = (Time.get_ticks_usec() - began) / 1000.0
	var out: Array = []
	if job != null:
		await Builder.on_wait(by, _open_into.bind(out, text, name, model, job, called, persons))
	else:
		Builder.on(by, _open_into.bind(out, text, name, model, null, called, persons))
	if out.is_empty():
		# Refused: another model was opened since this one was asked for.
		out.append({"placed": 0, "missing": 0, "waiting": 0, "error": ModelDocument.last_refusal})
	_asked(asking)
	not_opened = str(out[0]["error"])
	open_phases["parse"] = parsed_in
	open_phases["fetch"] = fetched_in
	return out[0]


## A file this long or longer is read on a worker when it is opened over
## frames: 8466-1's 36 MB took 1.2 s of a desktop's frame to read.
const READ_OFF_FRAME_FROM := 262144


## The geometry of [param model]'s parts this build has not got, asked for
## as soon as the file is read: fetched while the rest of the open goes on,
## and waited for before the model is drawn (_await_geometry). The parts the
## file's own copies are of first, as its carried parts wait for those alone
## (CustomParts._fetch_copied). Asked again, nothing is asked twice. The
## parts named, by the name each is laid under.
func ask_geometry(model: LdrModel) -> Array:
	return ask_geometry_in(library, model)


## [method ask_geometry] of [param in_library], with no store yet: the model
## a page's address opens, asked for as soon as the catalogue is read, before
## the studio is made and its parts bin asks for its own (Main._ask_early_model).
## With [param quick], a part LDraw keeps only for old files is asked for by
## its own number, not the one made now that the open lays, unless the index
## of those is made already (PartLibrary.current_here): made then, on the
## page's thread, it held the app's start 1.4 s, or waited as long on the
## worker making it for the parts bin's search (viewopen, 2026-11-24).
## The caller asks again, not quick, once it is made.
static func ask_geometry_in(in_library: PartLibrary, model: LdrModel, quick: bool = false) -> Array:
	var named: Array = _parts_named_in(model, in_library, not quick or in_library.current_here())
	in_library.want(named)
	in_library.want(CustomParts.copied_parts(in_library, model), true)
	return named


## Every part [param model] places, by the name it is laid under
## ([method _open_into]: Studio's, a retired number's, a part LDraw draws in
## one colour as the part it draws), each once: what its open asks the
## geometry of. A sub-model's name is among them, and asks for nothing.
## Without [param current], a part LDraw keeps for old files by its own name.
static func _parts_named_in(model: LdrModel, in_library: PartLibrary, current: bool = true) -> Array:
	var named: Dictionary = {}
	for sub: LdrModel.SubModel in model.submodels.values():
		for placement: LdrModel.Placement in sub.placements:
			named[placement.part_id] = true
	var out: Dictionary = {}
	for part_id: String in named:
		var real: String = in_library.resolve(studio_part(part_id, in_library))
		if current and in_library.current_colour(real) >= 0:
			real = in_library.current(real)
		out[real] = true
	return out.keys()


## The parts whose geometry could not be fetched since the open on the
## baseplate asked for it, id -> why (PartLibrary.fetch_failed). Its lay does
## not ask for them again (PartLibrary.held_back), and its answer names those
## it holds ("lost"): a fetch that failed while a big model was being laid
## was said by nothing (not_coming waits for the laying), and one that failed
## before was asked for again by every part laid that wanted it.
var _gave_up: Dictionary = {}
## The model on the baseplate's parts whose geometry could not be fetched as
## it opened, id -> how many, held as [member awaited] are: kept in the file
## a save writes, and said with the open (ModelBar.left_out_words).
var lost: Dictionary = {}
## The model on the baseplate's file's numbers that LDraw has moved or keeps
## as an alias of another part, and those the library has no file for, as
## its open found them (MovedParts.listing): number -> {kind, to, name, by,
## colour, count, in, lines}. Offered to the person as the model opens, in
## the bar over it (MovedOffer), a part with no file asked about in the list
## (MovedPartsDialog), and told to a session (open_model); [method
## replace_moved] writes the moved and alias ones as the parts they point to.
var moved: Dictionary = {}
## [member moved] changed by a replace, its undo or its redo, not by an open.
signal moved_changed()
## Which open is asking, and whether one is, between its first ask and the
## end of its lay ([method _asking], [method _asked]).
var _asks: int = 0
var _asking_now: bool = false


## Missing and moved parts' Update all and Replace checked (MovedOffer,
## MovedPartsDialog), and open_model replace_moved=true: each of [param
## numbers] that [member moved] lists as moved or an alias written in the
## file as the part it points to, in every line its listing counted, in the
## model and every sub-model (MovedParts.line_with), and each part on the
## baseplate an alias placed made the part it is of. Nothing is laid again: a
## moved part is drawn as its part already, where its stub put it, and an
## alias is the same shape as its part. So it is one step of the history,
## with every edit before it still under it to undo, and one undo puts back
## the file as Save wrote it, byte for byte (mvreview F3: laid again from the
## text, an edit made before it lost its undo). Not while a model is being
## laid, nor in a model only looked at. {"lines" changed, "parts" (number ->
## lines or parts), "words" (what Undo says), "error" ("" when it was done)};
## nothing changed on an error.
func replace_moved(numbers: Array) -> Dictionary:
	var asked: Dictionary = {}
	for number: Variant in numbers:
		var key: String = str(number).strip_edges().to_lower().trim_suffix(".dat")
		var row: Dictionary = moved.get(key, {})
		if not row.is_empty() and str(row["kind"]) != MovedParts.MISSING:
			asked[key] = row
	if asked.is_empty():
		return {"lines": 0, "parts": {}, "words": "",
			"error": "none of those is a moved or alias part of this model"}
	if laying or read_only or world == null or builder == null:
		return {"lines": 0, "parts": {}, "words": "",
			"error": "the model is still being laid" if laying else "this model is only looked at"}
	# The file's lines as the listing counted them: Save writes them, a whole
	# write (the app's own file) writes the parts.
	var source: SourceFile = _live_source()
	var now: Dictionary = {"source": source, "lines": {}, "reads": [], "awaited": [],
		"moved": moved.duplicate()}
	var parts: Dictionary = {}
	var swaps: Dictionary = {}      ## an alias as it is laid -> the part it is of
	for key: String in asked:
		var row: Dictionary = asked[key]
		(now["moved"] as Dictionary).erase(key)
		var alias: String = studio_part(key, library) if str(row["kind"]) == MovedParts.ALIAS else ""
		if not alias.is_empty():
			swaps[alias] = str(row["to"])
		if source == null:
			continue
		for line: int in (row.get("lines", {}) as Dictionary):
			if line < 0 or line >= source.lines.size():
				continue
			var was: String = str((now["lines"] as Dictionary).get(line, source.lines[line]))
			var made: String = MovedParts.line_with(was, str(row["to"]),
				row.get("by", Transform3D.IDENTITY), int(row.get("colour", -1)))
			if made == was:
				continue
			now["lines"][line] = made
			parts[key] = int(parts.get(key, 0)) + 1
			# The parts the file read from it, the alias's now its part's: a
			# save pairs each with its line as it was.
			for read: SourceFile.Read in source.by_line.get(line, []):
				if read.part_id == alias:
					(now["reads"] as Array).append([read, str(row["to"])])
	# On their way still: each put down as its part when it lands.
	if not swaps.is_empty() and world.generation() == _awaited_in:
		for placement: LdrModel.Placement in awaited:
			if swaps.has(placement.part_id):
				(now["awaited"] as Array).append([placement, swaps[placement.part_id]])
	var renamed: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if swaps.has(brick.part_id) and not scenery.has(brick.id):
			renamed.append(brick.id)
	if source == null:
		for key: String in asked:
			var alias: String = studio_part(key, library)
			for brick_id: int in renamed:
				if world.get_brick(brick_id).part_id == alias:
					parts[key] = int(parts.get(key, 0)) + 1
	if (now["lines"] as Dictionary).is_empty() and renamed.is_empty() \
			and (now["awaited"] as Array).is_empty():
		return {"lines": 0, "parts": {}, "words": "",
			"error": "none of their lines is in the file now"}
	var steps: Array = [{"undo": "put", "put": _put_moved, "kept": _put_moved(now)}]
	# Each alias's part made its part: the same shape where it stands, under
	# the same number, so a step before it that names it still finds it.
	for brick_id: int in renamed:
		var to: String = swaps[world.get_brick(brick_id).part_id]
		var off: Dictionary = builder._apply({"undo": "remove", "brick": brick_id})
		var on: Dictionary = builder._apply({"undo": "add", "part": to, "color": off["color"],
			"transform": off["transform"], "group": off["group"], "unit": off["unit"],
			"step": off["step"], "was": brick_id, "cover": off.get("cover"),
			"maker": off.get("maker", "")})
		steps.append(on)
		steps.append(off)
	var words: String = replaced_words(parts, asked)
	builder.record(steps, words)
	# Every copy changed alike already: no copy follows it (Assemblies.after_edit).
	builder.settled = builder.last_step()
	touch()
	var lines: int = (now["lines"] as Dictionary).size()
	return {"lines": lines, "parts": parts, "words": words, "error": ""}


## A replace of moved parts' step, put ([param kept], what [method
## replace_moved] or this gave): the file's lines it names put in the file
## the model was opened from, the parts the file read and those on their
## way named as it says, and the list of moved parts as it was. How each was,
## for the way back. A file opened since is not the one it names: left.
func _put_moved(kept: Dictionary) -> Dictionary:
	var source: SourceFile = kept["source"]
	var was: Dictionary = {"source": source, "lines": {}, "reads": [], "awaited": [],
		"moved": moved}
	if source != null and source == _source:
		# New arrays put in whole: a save being written on a worker reads
		# the ones it began with.
		var lines: PackedStringArray = source.lines.duplicate()
		var original: PackedStringArray = source.original.duplicate()
		for line: int in (kept["lines"] as Dictionary):
			(was["lines"] as Dictionary)[line] = source.lines[line]
			lines[line] = str(kept["lines"][line])
			original[line] = str(kept["lines"][line])
		source.lines = lines
		source.original = original
	# The file's reads are changed in place: never while a text is made from
	# them on a worker (_made_on_worker), which this waits out.
	_source_lock.lock()
	for pair: Array in kept["reads"]:
		var read: SourceFile.Read = pair[0]
		(was["reads"] as Array).append([read, read.part_id])
		read.part_id = str(pair[1])
	_source_lock.unlock()
	for pair: Array in kept["awaited"]:
		var placement: LdrModel.Placement = pair[0]
		(was["awaited"] as Array).append([placement, placement.part_id])
		placement.part_id = str(pair[1])
	moved = kept["moved"]
	moved_changed.emit()
	return was


## What a replace of [param parts] (number -> lines), as [param rows] list
## them, did, as the bar, Undo and Redo say it: "replaced 2 moved part
## numbers (3023 → 3023b, 3660 → 3660a)".
static func replaced_words(parts: Dictionary, rows: Dictionary) -> String:
	var pairs := PackedStringArray()
	for number: String in parts:
		pairs.append("%s → %s" % [number, str((rows.get(number, {}) as Dictionary).get("to", "?"))])
	var shown: String = ", ".join(pairs.slice(0, 3)) + (", …" if pairs.size() > 3 else "")
	return ("replaced 1 moved part number (%s)" if pairs.size() == 1
		else "replaced %d moved part numbers (%s)" % [pairs.size(), "%s"]) % shown


## An open begins asking: what the last one heard fail forgotten. Its number.
func _asking() -> int:
	_asks += 1
	_asking_now = true
	_gave_up.clear()
	library.held_back.clear()
	if not library.fetch_failed.is_connected(_fetch_failed):
		library.fetch_failed.connect(_fetch_failed)
	return _asks


## Open [param asking] is laid: what failed meanwhile may be asked for again,
## unless another open has begun asking since.
func _asked(asking: int) -> void:
	if asking == _asks:
		_asking_now = false
		library.held_back.clear()


func _fetch_failed(part_id: String, why: String) -> void:
	_gave_up[part_id] = why
	var info: PartLibrary.PartInfo = library.parts.get(part_id)
	if _asking_now and info != null:
		library.held_back[info.mesh_hash] = true


## The most a big model's open waits for the geometry on its way before it
## is laid without it, and the most it waits with none arriving: what comes
## after is put down as it comes (place_awaited).
const GEOMETRY_WAIT_MS := 20000
const GEOMETRY_STALL_MS := 4000


## Until the geometry of [param waiting] (part id -> true) on its way has
## come, or [constant GEOMETRY_WAIT_MS] or [constant GEOMETRY_STALL_MS], the
## job's slices given back. While nothing of the model is drawn a browser's frames
## are quick, and each fetch is polled once a frame: put down after the
## model was drawn, each came in a frame of the whole model drawn in
## software, two a second, and 10297-1's last 126 parts took 55 s to come
## so (walk180, A8).
func _await_geometry(waiting: Dictionary, job: Working.Job) -> void:
	var began: int = Time.get_ticks_msec()
	var came_at: int = began
	var left: int = waiting.size()
	while true:
		var now_left: int = 0
		for part_id: String in waiting:
			if library.is_on_its_way(part_id):
				now_left += 1
		if now_left < left:
			came_at = Time.get_ticks_msec()
		left = now_left
		if left == 0 or Time.get_ticks_msec() - began >= GEOMETRY_WAIT_MS \
				or Time.get_ticks_msec() - came_at >= GEOMETRY_STALL_MS:
			return
		await job.next()


## What the last [method open_text] spent, phase by phase, in ms, in order:
## parse, carried, flatten, known, geometry (waiting for what is on its way),
## source, clear, lift, covers (set going), draw (the world), shown (the view
## framed on it), covered (waiting for the covers), place (the lattice),
## meta and the store's own [signal loaded] handlers (bigmodel_probe --open
## says it).
var open_phases: Dictionary = {}
var _phase_at: int = 0
## The parts made in the app the last model opened carried as someone
## else's under a name a part here has, each old id -> the name it was
## opened under (CustomParts.own_names): what Build together's joiner reads
## the session's older names by (Together._lay_snapshot).
var renamed: Dictionary = {}


func _phase(name: String) -> void:
	var now: int = Time.get_ticks_usec()
	open_phases[name] = (now - _phase_at) / 1000.0
	# A frame's share of it (FrameLaps), where the phase began this frame:
	# one that waited for frames is not one frame's work.
	if Engine.get_process_frames() == _phase_frame:
		FrameLaps.add(StringName("open." + name), _phase_at)
	_phase_at = now
	_phase_frame = Engine.get_process_frames()


## The frame [member _phase_at] was taken in.
var _phase_frame: int = -1


## An open's frame given back between two of its phases whenever [param
## job]'s slice is spent (none without a job), the next phase timed from
## the frame it begins in.
func _between_phases(job: Working.Job) -> void:
	if job == null or not job.due():
		return
	await job.next()
	_phase_at = Time.get_ticks_usec()
	_phase_frame = Engine.get_process_frames()


## Part numbers and how many of each, as a person reads them: "3626cpr9
## ×2, 973pb999", the first [param most], then "…".
static func named_counts(counts: Dictionary, most: int = 6) -> String:
	var named := PackedStringArray()
	for id: String in counts:
		named.append(id if int(counts[id]) == 1 else "%s ×%d" % [id, int(counts[id])])
	return ", ".join(named.slice(0, most)) + (", …" if named.size() > most else "")


## Why each part a file carries could not be drawn ([param unbuilt], id ->
## why, from CustomParts.take_into), as an open says it: "m1a2b3c4 could not
## be drawn: it uses files this build does not have: 3001.dat (fetching
## 3001.dat: the parts store could not be reached)". At most [param most].
static func unbuilt_words(unbuilt: Dictionary, most: int = 2) -> String:
	var said := PackedStringArray()
	for id: String in unbuilt:
		said.append("%s could not be drawn: %s" % [id, unbuilt[id]])
	return "; ".join(said.slice(0, most)) + ("; …" if said.size() > most else "")


## [param placements] not on the baseplate, by number, as an open says them
## (ModelBar.left_out_words): a band or a coil whose pieces could not be made
## named once, by the sub-model it is, as SourceFile.unshown names someone
## else's flexible parts, not as the hundred pieces it is drawn with.
static func _unshown_of(placements: Array) -> Dictionary:
	var out: Dictionary = {}
	var counted: Dictionary = {}
	for item: Variant in placements:
		var placement: LdrModel.Placement = item
		var named: String = placement.part_id
		if Bands.is_piece_id(placement.part_id) and not placement.unit.is_empty():
			if counted.has(placement.unit):
				continue
			counted[placement.unit] = true
			named = "%s (flexible)" % Assemblies.definition(Assemblies.leaf(placement.unit))
		out[named] = int(out.get(named, 0)) + 1
	return out


## [param unit] and the sub-models it is in, put among [param instances]
## where they are not, at [param frame] as the rest are: a sub-model with
## nothing of it on the baseplate (Assemblies.file_frames finds none) whose
## parts the file is written with still. Each a definition of its own, as a
## copy that went its own way is; and the file's own copy keeps its name:
## copies with parts on the baseplate under that name were put down since (a
## paste of another model's Sub, HB2), and go by a name of their own, as
## file_frames names a copy that went its own way. Up to 2026-11-11 the
## file's own went as "Sub+", and its lights and views were written with the
## pasted copy's parts.
static func _hold_unit(instances: Dictionary, unit: String, frame: Transform3D) -> void:
	var path: String = ""
	for leaf: String in unit.split("/", false):
		path = leaf if path.is_empty() else path + "/" + leaf
		if instances.has(path):
			continue
		var def: String = Assemblies.definition(leaf)
		var named: Callable = func(name: String) -> Array:
			return instances.keys().filter(func(other: String) -> bool:
				return str((instances[other] as Dictionary)["def"]) == name)
		var placed: Array = named.call(def)
		# A name of its own where it needs one, as every writer gives one: its
		# number, or the next of its definition free (LdrModel.own_name).
		var names: Dictionary = {}
		for other: String in instances:
			names[str((instances[other] as Dictionary)["def"])] = true
		if placed.any(func(other: String) -> bool: return bool((instances[other] as Dictionary).get("held", false))):
			def = LdrModel.own_name(def, 0, names, instances.keys())
		elif not placed.is_empty():
			var own: String = LdrModel.own_name(def,
				Assemblies.copy_of(Assemblies.leaf(str(placed[0]))), names, instances.keys())
			for other: String in placed:
				(instances[other] as Dictionary)["def"] = own
		instances[path] = {"frame": frame, "def": def, "held": true}


## The LDraw part a Studio model means by [param part_id].
##
## A retired number as the part it became, where its stub puts it
## (PartLibrary.moved_by), and in the colour its stub draws it in where it
## gives one, as LDraw draws it: 86037a's 4548064a white whatever the line
## says (PartLibrary.moved_colour). Every reader that puts a file's parts
## down as the open does calls it, so a compare or a shared page sees the
## part the open drew.
static func as_moved(placement: LdrModel.Placement, library: PartLibrary) -> void:
	var real: String = library.resolve(placement.part_id)
	if real == placement.part_id:
		return
	placement.transform = placement.transform * library.moved_by(placement.part_id)
	var stub_colour: int = library.moved_colour(placement.part_id)
	if stub_colour >= 0:
		placement.color_code = stub_colour
	placement.part_id = real


## Studio draws parts its copy of LDraw had not got yet itself, and names
## them by BrickLink's number with "bl_" before it: a Studio set from 2025
## used bl_5095, a curved slope LDraw has since drawn as 5095. Where the
## library has that number it is that part; where it has not (a print only
## BrickLink knows, bl_3068pb2483), the name is kept, and the part is left
## out and named like any other the library has not got.
static func studio_part(part_id: String, library: PartLibrary) -> String:
	if part_id.begins_with("bl_") and not library.parts.has(part_id) \
			and library.parts.has(part_id.substr(3)):
		return part_id.substr(3)
	return part_id


## The file the model on the baseplate was opened from, when it is someone
## else's (SourceFile): a save writes it back with only what changed. Null
## for a model made here or saved by Brickworks, which is written whole.
## Only while the world is the one it was opened into ([member _opened_in]).
var _source: SourceFile = null
var _opened_in: int = -1
## Parts the file holds that are not on the baseplate, by number, how many
## of each: not in the library, or a flexible part's skin. Kept in the file
## when it is someone else's, and said when it opens.
var unshown: Dictionary = {}
const TITLE_META := "0 !BRICKWORKS TITLE "
## In the app's own copy of a file the model goes by the name of (a kept
## model): {"name": that file's name, "title": what it says itself}
## (SourceFile.file_name, file_says). Written there alone (_meta_families).
const FROM_FILE_META := "0 !BRICKWORKS FROM_FILE "


## Why steps [param early] and [param late] of [param section] (AuthorSteps'
## section) cannot be one step, as the file the model was opened from has
## them: the line between them that starts the later (SourceFile
## .retrieve_between), or "".
func retrieve_between(section: String, early: int, late: int) -> String:
	var source: SourceFile = _live_source()
	if source == null or not source.retrieves_in(section):
		return ""
	var origins: Array = [[], []]
	var units: Dictionary = {}       ## a copy put on in one -> which
	for item: Dictionary in AuthorSteps.items_of(world, section, scenery):
		var which: int = [early, late].find(int(item["step"]))
		if which < 0:
			continue
		if item.has("brick"):
			var brick: BrickWorld.Brick = world.get_brick(int(item["brick"]))
			if brick != null and not brick.origin.is_empty():
				(origins[which] as Array).append(brick.origin)
		elif item.has("unit"):
			units[str(item["unit"])] = which
	if not units.is_empty():
		for brick: BrickWorld.Brick in world.bricks():
			if brick.origin.is_empty():
				continue
			var path: String = Assemblies.path_of(brick)
			while not path.is_empty() and not units.has(path):
				path = Assemblies.parent_of(path)
			if not path.is_empty():
				(origins[int(units[path])] as Array).append(brick.origin)
	return source.retrieve_between(section, origins[0], origins[1])


## The first of the file's buffer RETRIEVEs beginning a step that the model
## now has in one step with the step before it (SourceFile.retrieve_joined),
## in the sections of [param paths] (the paths an edit moved parts in) and
## those a copy among them goes on in with its parts: [the line, the parts
## of the step before it, of the step it begins (brick ids; a copy's by one
## of its parts)]; [] for none. Read after Previous, Next or To step,
## before it is kept: two steps made one across a RETRIEVE are refused as a
## merge is (Shell.change_steps), or what the earlier put on is never shown
## in LPub3D (mkreview M1). Asks nothing of a file without one, nor reads
## the model for a section without.
func retrieve_joined(paths: Array) -> Array:
	var source: SourceFile = _live_source()
	if source == null or not source.has_retrieves():
		return []
	var sections: Array = []
	for path: String in paths:
		var at: String = AuthorSteps.home(world, path)
		while true:
			if not sections.has(at) and source.retrieves_in(at):
				sections.append(at)
			# A copy given no step goes on with its lowest part, so a part
			# moved in it can move it in the one above (AuthorSteps.unit_step).
			if at.is_empty() or world.unit_steps.has(at):
				break
			at = AuthorSteps.home(world, Assemblies.parent_of(at))
	if sections.is_empty():
		return []
	var by_section: Dictionary = AuthorSteps.items_in(world, sections, scenery)
	var first: Dictionary = {}      ## a path -> its first part, in the model's order
	for section: String in sections:
		var items: Array = []
		var units: Dictionary = {}      ## a copy put on in this section -> its step
		for item: Dictionary in by_section[section]:
			if item.has("brick"):
				var brick: BrickWorld.Brick = world.get_brick(int(item["brick"]))
				if brick != null and not brick.origin.is_empty():
					items.append([brick.origin, int(item["step"]), brick.id])
			elif item.has("unit"):
				units[str(item["unit"])] = int(item["step"])
		if not units.is_empty():
			if first.is_empty():
				for brick: BrickWorld.Brick in world.bricks():
					if not brick.origin.is_empty():
						var path: String = Assemblies.path_of(brick)
						if not first.has(path):
							first[path] = brick
			var given: Dictionary = {}
			for path: String in first:
				var up: String = path
				while not up.is_empty() and not units.has(up):
					up = Assemblies.parent_of(up)
				if not up.is_empty() and not given.has(up):
					given[up] = true
					var brick: BrickWorld.Brick = first[path]
					items.append([brick.origin, int(units[up]), brick.id])
		var joined: Array = source.retrieve_joined(section, items)
		if not joined.is_empty():
			var sides: Array = [[], []]
			for which: int in 2:
				for index: int in joined[which + 1]:
					(sides[which] as Array).append(int(items[index][2]))
			return [joined[0], sides[0], sides[1]]
	return []


## The lines of the file the model on the baseplate was opened from, as it
## was opened, while it is still that model; empty else. SetCheck reads them
## to know the model is a library set's own file, so its parts' places
## (BrickWorld.Brick.origin) are the set's lines.
func opened_lines() -> PackedStringArray:
	var source: SourceFile = _live_source()
	return source.original if source != null else PackedStringArray()


## Someone else's file the model on the baseplate is still the model of
## (SourceFile), or null: the Model tab lists that file's sub-models from it,
## in its order and by its names (Outliner). Read only.
func opened_source() -> SourceFile:
	return _live_source()


## The keys of the opened file's sections nothing in the model is read
## through, as a write carries them (SourceFile.unplaced_into): a sub-model
## the file never places, or one whose every copy was taken off. Empty for a
## model made here. Read only: the Model tab lists them as not placed.
func unplaced_sections() -> Array:
	var source: SourceFile = _live_source()
	if source == null:
		return []
	var origins: Array = []
	if world.generation() == _awaited_in:
		for placement: LdrModel.Placement in awaited:
			origins.append(placement.origin)
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id) and not brick.origin.is_empty():
			origins.append(brick.origin)
	return source._unplaced(origins)


## The source the model on the baseplate is still the model of, or null.
func _live_source() -> SourceFile:
	if _source == null or world == null or world.generation() != _opened_in:
		return null
	return _source


## How far the model on the baseplate was moved to stand on the ground when
## it opened: taken off again when it is written, so the file keeps its
## coordinates. Zero for a model made here.
## Brings a motion's joint's AT up to where it stands now (MotionPlayer.
## rebase), asked of each as the model is written, so the file says where
## it stood; unset, what the motion last knew is written.
var motion_rebase: Callable = Callable()


## The part each joint of the model's motions takes hold of, found once
## its parts are where the file put them: as the model opens, and as parts
## still on their way arrive. Found later, by where the file had it, a part
## a drive or a hand had moved first was not found, and its joint was
## written stale: the door and the wheels were gone at the next open
## (drivereview F1).
func _find_joints() -> void:
	var motions: Motions = world.motions
	if motions == null:
		return
	var found_in: Array = motions.joints.duplicate()
	# And the two parts of each joint locked (jointlock), found the same way.
	for lock: Motions.Lock in motions.locks:
		found_in.append_array([lock.a, lock.b])
	for joint: Motions.Joint in found_in:
		if joint.by == "part" and world.get_brick(joint.lead) == null:
			# Only a part found: a lead of 0 is a joint not found since the
			# file was read, its place the file's (Motions.part_at).
			var found: int = Motions.part_at(joint, world, _lift_now())
			if found != 0:
				joint.lead = found


## The model's motions as lines (Motions.lines), each joint's ref and where
## it stands written as the model now is: its part's number, colour and
## place as it stands, in the file's coordinates, and how far it stands from
## where it was built. A joint whose part is gone is written as it was, and
## said ([member motions_gone_words]).
func _motion_lines() -> PackedStringArray:
	var motions: Motions = world.motions
	motions_gone_words = ""
	if motions == null or not motions.has_lines():
		return PackedStringArray()
	var back: Vector3 = _lift_now()
	var gone: Array = []
	for joint: Motions.Joint in motions.joints:
		if motion_rebase.is_valid():
			motion_rebase.call(joint)
		if joint.by != "part":
			continue
		var lead: BrickWorld.Brick = world.get_brick(joint.lead) if joint.lead != 0 else null
		if lead == null or lead.part_id != joint.part:
			lead = world.get_brick(Motions.part_at(joint, world, back))
		if lead == null:
			if not _awaits(joint, back):
				gone.append(joint)
			continue
		joint.lead = lead.id
		joint.colour = lead.color_code
		# Where it is built: a section broken out is written where it was
		# pulled from, as its parts' own lines are ([method _source_asked]).
		joint.place = (Motions.stands(lead, world).origin - back) * LdrModel.FLIP
	motions_gone_words = _gone_words(motions, gone)
	# Those it could not read are written where the file had them
	# (_meta_families), not after the rest.
	return motions.lines({}, false)


## The model's joints locked as lines (Motions.lock_lines), each part's ref
## as it stands now, as a motion's joint is written ([method _motion_lines]).
## A lock whose part was taken off goes with it: an undo that brings the part
## back brings the lock (Motions.lock_part follows it). One whose part was
## never found since the file was read (still on its way, or a file's line
## naming a part not there) is written as the file had it.
func _lock_lines() -> PackedStringArray:
	var motions: Motions = world.motions
	if motions == null or motions.locks.is_empty():
		return PackedStringArray()
	var back: Vector3 = _lift_now()
	var out := PackedStringArray()
	for lock: Motions.Lock in motions.locks:
		var kept: bool = true
		for joint: Motions.Joint in [lock.a, lock.b]:
			# A snapshot's locks were numbered as the live model's at its moment
			# ([method _snapshot_store]); its builder is the live one.
			var id: int = Motions.lock_part(joint, world, null if _is_snapshot else builder)
			if id == 0 and joint.lead == 0:
				id = Motions.part_at(joint, world, back)
			var part: BrickWorld.Brick = world.get_brick(id) if id != 0 else null
			if part == null:
				kept = kept and joint.lead == 0
				continue
			joint.lead = part.id
			joint.colour = part.color_code
			joint.place = (Motions.stands(part, world).origin - back) * LdrModel.FLIP
		if kept:
			out.append("%s %s" % [Motions.LOCK_META, lock.ref_words()])
	return out


## The lock lines, as the file has them, of each lock with a part the model
## has not got and has not on its way ([method _awaits]): what the open
## names (Motions.lock_unread_words).
func _locks_unfound() -> PackedStringArray:
	var out := PackedStringArray()
	if world.motions == null:
		return out
	var back: Vector3 = _lift_now()
	for lock: Motions.Lock in world.motions.locks:
		for joint: Motions.Joint in [lock.a, lock.b]:
			if joint.lead == 0 and not _awaits(joint, back):
				out.append("%s %s" % [Motions.LOCK_META, lock.ref_words()])
				break
	return out


## Whether [param joint]'s part is one still on its way (the web fetches
## some after the model opens): not gone, only not here yet.
func _awaits(joint: Motions.Joint, back: Vector3) -> bool:
	if world.generation() != _awaited_in:
		return false
	# Both where the model now stands: a joint not found since the file was
	# read where the drives kept since moved it (Motions.part_at), the part
	# where they moved it (awaited_at).
	var place: Vector3 = world.motions.moved_place(joint) if joint.lead == 0 and world.motions != null \
		else joint.place
	var want: Vector3 = place * LdrModel.FLIP + back
	for placement: LdrModel.Placement in awaited:
		if placement.part_id == joint.part and placement.color_code == joint.colour \
				and awaited_at(placement).origin.distance_to(want) < Motions.PLACE_SLACK:
			return true
	return false


## What a save says of [param gone], joints whose part the model no longer
## has: each motion that moves one, by name, and the part, kept in the file
## where it was. "" for none.
func _gone_words(motions: Motions, gone: Array) -> String:
	if gone.is_empty():
		return ""
	var said := PackedStringArray()
	for joint: Motions.Joint in gone:
		var names := PackedStringArray()
		for motion: Motions.Motion in motions.list:
			if motion.joints().has(joint):
				names.append(Motions.quoted(motion.name))
		var info: PartLibrary.PartInfo = library.parts.get(joint.part) if library != null else null
		said.append("%s (%s, %s, colour %d)" % [", ".join(names), PartWords.english(info.name) if info != null
			else "part", joint.part, joint.colour])
	return ("a motion's joint has no part where it was, kept in the file as it was: %s" if gone.size() == 1
		else "%d motions' joints have no part where they were, kept in the file as they were: %s") % (
		[", ".join(said)] if gone.size() == 1 else [gone.size(), "; ".join(said)])


## How far the model was lifted to stand on the ground as it opened: a
## file's coordinates are a part's place less this.
func lift() -> Vector3:
	return _lift_now()


func _lift_now() -> Vector3:
	if world == null or world.generation() != _opened_in:
		return Vector3.ZERO
	return Vector3(0.0, _lifted_by, 0.0)


## Where [param brick]'s line of the file puts it, as the inspector's LDU shows
## it (lduinspector, APP_UX15 F4): [its x, y and z as the line writes them,
## LDraw's axes, Y down; the turn from the line's space to the world's]. The
## file's own words where its line still says where the part stands, so
## "10.123456" reads as written; else the numbers a save writes it with
## (LdrModel.numbers_text): the model's lift taken off, a kept drive's move
## and a section broken out undone, in the sub-model of the file it was read
## in ([method _source_asked], SourceFile.write). A part of a sub-assembly the
## app made, which a save frames as it writes it, is in the model's space.
func line_place(brick: BrickWorld.Brick) -> Array:
	var whole: Transform3D = world.motions.moved if world.motions != null else Transform3D.IDENTITY
	var lifted := Transform3D(Basis.IDENTITY, _lift_now())
	var at: Transform3D = whole.affine_inverse() * lifted.affine_inverse() * world.home_of(brick)
	var source: SourceFile = _live_source()
	var frame: Transform3D = Transform3D.IDENTITY
	if source != null:
		frame = source.unit_frames.get(brick.unit, Transform3D.IDENTITY)
	var turn: Basis = whole.basis * frame.basis
	var read: SourceFile.Read = source.by_origin.get(brick.origin) \
		if source != null and not brick.origin.is_empty() else null
	if read != null and not read.mirrored and read.part_id == brick.part_id \
			and read.colour == brick.color_code and read.line < source.lines.size() \
			and SourceFile._same(read.at, at):
		var words: PackedStringArray = LdrModel._fields(source.lines[read.line].strip_edges())
		# Its type-1 line, after a meta's words where one hides it (MLCAD HIDE,
		# GHOST).
		for first: int in mini(words.size(), 4):
			if words[first] != "1" or words.size() < first + 15:
				continue
			var numbers := PackedFloat64Array()
			for k: int in 12:
				numbers.append(words[first + 2 + k].to_float())
			var said: Transform3D = (source.unit_frames.get(read.unit, Transform3D.IDENTITY) as Transform3D) \
				* LdrModel.to_transform(numbers)
			if SourceFile._same(said, read.at):
				return [words.slice(first + 2, first + 5), turn]
	var local: Transform3D = frame.affine_inverse() * at
	return [LdrModel.numbers_text(LdrModel.from_transform(local)).split(" ").slice(0, 3), turn]


## Someone else's file an edit has it written whole (live's write, not a
## patch: SourceFile.patch), with [param words] saying how many of its own
## lines of which kind that leaves out. Said once for each file opened, as
## the edit is made, never as a refusal: the model saves all the same
## (main.gd puts it on the bar).
signal lines_left_out(words: String)
## How the last write of someone else's file was made: "" a patch of it,
## else why it was written as live writes it (a probe's to read).
var last_whole: String = ""
## Whether someone else's file is patched at all: false writes it as live
## does, for a probe to hold the two side by side.
static var patch_files: bool = true
## Whether someone else's file is written over itself at all: false sends
## every save of it to the whole write, as any change no patch can say does,
## for a probe to hold the whole write to the file (the reviews' flag).
static var write_over_files: bool = true
## Whether a whole write of someone else's file keeps the file's line for
## each line it writes from one that still says it (SourceFile.kept_said):
## false writes every line anew, as pre261 did, for a probe to hold the two
## side by side.
static var keep_file_lines: bool = true
## The sources [signal lines_left_out] was said for, by instance id.
var _left_out_said: Dictionary = {}
## A snapshot store's [method _say_left_out]: what the live store says once
## the text is made ([method _took_from]).
var _left_out_later: Dictionary = {}


func _say_left_out(source: SourceFile, drops: Dictionary) -> void:
	if drops.is_empty() or _left_out_said.has(source.first_id()):
		return
	_left_out_said[source.first_id()] = true
	if _is_snapshot:
		_left_out_later = drops
		return
	var words: String = left_out_words(title, drops)
	print("Brickworks: " + words)
	lines_left_out.emit(words)


## What [signal lines_left_out] says of the model [param name], whose
## written text leaves out [param drops] (SourceFile.left_out_of).
static func left_out_words(name: String, drops: Dictionary) -> String:
	var count: int = 0
	var kinds := PackedStringArray()
	var named: Array = drops.keys()
	named.sort_custom(func(a: String, b: String) -> bool:
		return int(drops[a]) > int(drops[b]) or int(drops[a]) == int(drops[b]) and a < b)
	for kind: String in named:
		var many: int = drops[kind]
		count += many
		match kind:
			"comment":
				kinds.append(("%d comment" if many == 1 else "%d comments") % many)
			"header":
				kinds.append(("%d header line" if many == 1 else "%d header lines") % many)
			"other":
				kinds.append(("%d other line" if many == 1 else "%d other lines") % many)
			_:
				kinds.append(("%d %s line" if many == 1 else "%d %s lines") % [many, kind])
	# Each kind a part of its own after the sentence: in a pattern's place,
	# "1 comment; 1 header line" was a line's parts, which a place never takes
	# (Language), so the whole line stood in English in every language (reds4).
	return "After this change, saving “%s” writes it afresh: %d of its file's lines won't be kept · %s" \
		% [name, count, " · ".join(kinds)]


## The parts put down outside the author's steps in a model with steps of
## its own, numbered as the file numbers them (AuthorSteps.numbers_for_file:
## each in one step after its section's last), or by [param numbers], the
## steps a whole write gave its parts (brick id -> step): {"bricks": id ->
## step, "sections": section -> the first of those steps}, or {} for none.
## The whole write numbers them after the worked-out steps' too
## (_text_into's with_steps), and numbered here without, the step of a
## sub-model's turned to its end was looked for among the steps written and
## not found: its "0 ROTSTEP END" was written "0 STEP", and the part put on
## at its end came back turned (s5review F6, mergekeep).
func _loose_steps(authored: bool, numbers: Dictionary = {}) -> Dictionary:
	if not authored:
		return {}
	var any: bool = false
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 and not scenery.has(brick.id):
			any = true
			break
	if not any:
		return {}
	if numbers.is_empty():
		numbers = AuthorSteps.numbers_for_file(world, world.library, scenery)["bricks"]
	var loose: Dictionary = {}
	var sections: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if brick.step < 0 and numbers.has(brick.id) and not scenery.has(brick.id):
			var step: int = int(numbers[brick.id])
			loose[brick.id] = step
			var section: String = AuthorSteps.home(world, Assemblies.path_of(brick))
			sections[section] = mini(int(sections.get(section, step)), step)
	return {"bricks": loose, "sections": sections}


## [param loose] ([method _loose_steps]) with each section's parts put in
## the step the author's "0 ROTSTEP END" starts, where a turn in force after
## the section's last step with parts is ended so by the author: they are
## written just after that line (SourceFile._head_after_turn_end), in the
## usual view as the booklet shows them, and no line of the author's is
## written again. Up to s5fix they went in the empty step before it, and the
## line ending the last step was written "0 ROTSTEP END" for them (s5review:
## 5540-1's plane).
static func _past_turn_ends(world: BrickWorld, loose: Dictionary) -> Dictionary:
	if loose.is_empty() or world.step_looks.is_empty():
		return loose
	var sections: Dictionary = loose["sections"]
	var moved: Dictionary = {}
	for section: String in sections:
		var step: int = int(sections[section])
		if BookletLooks.turn_at(world, section, step).is_empty():
			continue
		var head: String = BookletLooks.definition_of(section) + "|"
		var ended: int = -1
		for name: String in world.step_looks:
			var tail: String = name.substr(head.length())
			if name.begins_with(head) and tail.is_valid_int() and tail.to_int() > step \
					and str((world.step_looks[name] as Dictionary).get("turn", "")) == "end" \
					and (ended < 0 or tail.to_int() < ended):
				ended = tail.to_int()
		if ended >= 0 and BookletLooks.turn_at(world, section, ended).is_empty():
			moved[section] = ended
	if moved.is_empty():
		return loose
	var bricks: Dictionary = (loose["bricks"] as Dictionary).duplicate()
	for id: int in bricks:
		var section: String = AuthorSteps.home(world, Assemblies.path_of(world.get_brick(id)))
		if moved.has(section):
			bricks[id] = moved[section]
	return {"bricks": bricks, "sections": sections.merged(moved, true)}


## [param looks] with the step of the parts put down outside the author's
## steps ([param loose], [method _loose_steps]) in the usual view, as the
## booklet shows it (a page of such parts has no turn, BookletLooks.turn_at):
## where a turn holds to the end of its section, "0 ROTSTEP END" ends the
## step before it. Up to smalls5 the file let the turn hold, and the part
## put on top after a turned last step opened again upside down (streview
## addturn). [param written], each section's steps as written whole
## (BookletLooks.as_written's keys), where they are not the model's.
static func _looks_with_loose(world: BrickWorld, looks: Dictionary, loose: Dictionary,
		written: Dictionary = {}) -> Dictionary:
	if loose.is_empty() or world.step_looks.is_empty():
		return looks
	var sections: Dictionary = loose["sections"]
	for section: String in sections:
		var step: int = int(sections[section])
		if BookletLooks.turn_at(world, section, step).is_empty():
			continue
		var definition: String = BookletLooks.definition_of(section)
		var at: int = step
		if written.has(definition):
			at = (written[definition] as Array).find(step)
			if at < 0:
				continue
		var name: String = BookletLooks.key(definition, at)
		var look: Dictionary = (looks.get(name, {}) as Dictionary).duplicate(true)
		if look.has("turn"):
			continue
		look["turn"] = "end"
		looks[name] = look
	return looks


## The source file with the model on the baseplate written into it, or null
## when there is none or the change cannot be written into it as it is.
func _source_text(title_now: String) -> Variant:
	var asked: Dictionary = _source_asked(title_now)
	return null if asked.is_empty() else _source_text_of(asked)


## What someone else's file is written back from: its source, and the
## model's parts and what else is written into it as they stand now, copied,
## so it is written on a worker while the model goes on changing
## ([method _source_written]). {} when there is no source. [param kept_apart]:
## for the app's own models ([method _metas_asked]).
func _source_asked(title_now: String, kept_apart: bool = false) -> Dictionary:
	var source: SourceFile = _live_source()
	if source == null:
		return {}
	# The kept drives' rigid move of the whole model (Motions.moved) taken
	# off the parts, so the file pairs them as they were and keeps every
	# sub-model's lines, then put on its main model's lines alone
	# ([method _source_written]): a drive kept rewrote every line of a file,
	# and one with a sub-model placed twice was written whole (drivereview F2).
	var whole: Transform3D = world.motions.moved if world.motions != null else Transform3D.IDENTITY
	var lifted := Transform3D(Basis.IDENTITY, _lift_now())
	var unmoved: Transform3D = lifted * whole.affine_inverse() * lifted.affine_inverse()
	var bricks: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		# A section broken out is written where it was pulled from: its
		# parts as they stand there (BrickWorld.home_of).
		var home := BrickWorld.Brick.new(brick.id, brick.part_id, brick.color_code,
			unmoved * (brick.transform if world.broken_out.is_empty() else world.home_of(brick)))
		# A copy to be written, no change to the model's tree: counted, every
		# write of a model with a sub-assembly moved what the untouched car's
		# answer and Assemblies' index are kept by, and each ask of the rule
		# wrote the whole model again (carrev3 F1).
		BrickWorld._same_paths(home, brick)
		home.step = brick.step
		home.hidden = brick.hidden
		home.origin = brick.origin
		bricks.append(home)
	# A part put down outside the author's steps (step -1) is in a step of
	# its own after the last, as the whole write numbers it
	# (AuthorSteps.numbers_for_file) and the booklet shows it: up to smalls5
	# a patch wrote it at the end of the file's last step, so after a last
	# step with no STEP line to end it it joined that step (streview: 358-1,
	# 30 pages opened again as 29).
	var loose: Dictionary = _past_turn_ends(world, _loose_steps(source.authored))
	if not loose.is_empty():
		var numbers: Dictionary = loose["bricks"]
		for home: BrickWorld.Brick in bricks:
			if home.step < 0 and numbers.has(home.id):
				home.step = int(numbers[home.id])
	# In an order of their own, not the world's: which line a part is paired
	# with and where a part put down goes in the file follow it, and two
	# copies of a model built in another order (Together) wrote two files.
	bricks = _in_brick_order(bricks)
	# What is on its way: by its line and copy for the whole write
	# (SourceFile.write), by its place in the file for a patch; each -> the
	# step it is in now, as is each part the app cannot show (BrickWorld.held):
	# read here, as the model stands, for a write on a worker.
	var waiting: Dictionary = {}
	var waiting_lines: Dictionary = {}
	if world.generation() == _awaited_in:
		for placement: LdrModel.Placement in awaited:
			waiting_lines["%d|%s" % [placement.line, placement.unit]] = placement.step
			waiting[placement.origin] = placement.step
	var unshown_steps: Dictionary = {}
	for placement: LdrModel.Placement in source.not_shown:
		# One a paste or a model put in brought was read from no line.
		if not placement.origin.is_empty():
			unshown_steps[placement.origin] = placement.step
	var asked: Dictionary = {"source": source, "bricks": bricks, "lift": _lift_now(),
		"waiting": waiting, "waiting_lines": waiting_lines, "held": unshown_steps, "moved": whole,
		"library": library, "title": title_now,
		"unit_steps": world.unit_steps.duplicate(true) if source.authored else {},
		"looks": _looks_with_loose(world, world.step_looks.duplicate(true), loose),
		"authored": AuthorSteps.any(world, scenery),
		# The files of the parts made here it places, which the file is
		# written carrying where it has not got them (SourceFile
		# .parts_carried_into), as a model of the app's own does
		# ([method _text_into]). Read here: the library is this thread's.
		# Never a flexible part's skin: the file's own lines are the part
		# (a rope's sub-model), and the skin only how the app draws them.
		"carry": _files_carried(false)}.merged(_metas_asked(source, kept_apart))
	# A model put into it whole (held_from) is grafted into the patch of the
	# file's own parts: its sections as the model written whole has them
	# (SourceFile.grafted). Written whole here, on this thread.
	var roots: Dictionary = _graft_roots(source) if whole.is_equal_approx(Transform3D.IDENTITY) \
		else {}
	# One the app cannot show that no line of the file placed, out of every
	# model put in (one taken apart): the patch has no line for it, and it
	# went from the save (im2review ungrouped).
	for placement: LdrModel.Placement in _held_placements():
		if placement.origin.is_empty() and not roots.has(_top_of(world.held_path(placement))):
			asked["unpatched"] = "a part the app cannot show, put in, is out of the model put in"
			break
	if not roots.is_empty():
		_writing_whole = true
		var written: String = to_text(title_now)
		_writing_whole = false
		var own: Array = bricks.filter(func(brick: BrickWorld.Brick) -> bool:
			return not roots.has(_top_of(Assemblies.path_of(brick))))
		# A file with no steps is one step once the model put in has steps
		# (AuthorSteps.one_step): its parts in it are in none of its own.
		if not source.authored:
			for brick: BrickWorld.Brick in own:
				if brick.step == 0:
					brick.step = -1
		var own_steps: Dictionary = {}
		for path: String in world.unit_steps:
			if not roots.has(_top_of(path)):
				own_steps[path] = world.unit_steps[path]
		asked["grafts"] = {"roots": roots, "whole": written, "bricks": own,
			"unit_steps": own_steps if source.authored else {},
			"steps_now": world.unit_steps.duplicate(true)}
	return asked


## Whether a write of the model is the whole one a model put into someone
## else's file is grafted from ([method _source_asked]): not the file's.
var _writing_whole: bool = false


## The first copy of [param path], "" for none.
static func _top_of(path: String) -> String:
	return Assemblies.segments(path)[0] if not path.is_empty() else ""


## The copies at the model's top level that are models put into someone
## else's file ([param source]) whole: no part in them read from the file,
## no line of the file placing them, and no sub-model in them the file has
## (SourceFile.grafted). Each path -> true.
func _graft_roots(source: SourceFile) -> Dictionary:
	var file_defs: Dictionary = {}
	for path: String in source.unit_sections:
		file_defs[Assemblies.definition(Assemblies.leaf(path))] = true
	var may: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		_graft_may(may, Assemblies.path_of(brick), brick.origin, file_defs)
	for placement: LdrModel.Placement in _held_placements():
		_graft_may(may, world.held_path(placement), placement.origin, file_defs)
	var out: Dictionary = {}
	for top: String in may:
		if bool(may[top]) and not source.unit_lines.has(top) and not source.unit_sections.has(top):
			out[top] = true
	return out


static func _graft_may(may: Dictionary, path: String, origin: String, file_defs: Dictionary) -> void:
	if path.is_empty():
		return
	var top: String = _top_of(path)
	var fresh: bool = origin.is_empty()
	for segment: String in Assemblies.segments(path):
		if file_defs.has(Assemblies.definition(segment)):
			fresh = false
	may[top] = bool(may.get(top, true)) and fresh


## What the app's own lines in the model are written from (_meta_families),
## copied as the model stands now: someone else's file's [param source], or
## null for the app's own file. [param kept_apart]: written into the app's
## own models (save_as), which open again by the title line.
##
## The name the open made of the person's file's name ("Red car" of Red
## car.ldr, SourceFile.own_title) is said by no write while the model is
## bound to that file (desktop, [member file_opened] or [member
## heading_kept]): the file and the tab's own work, which a start brings back
## bound and called as the file is (Main.restore_tabs), are opened again by
## that name. Said, an unedited Red car's autosave was no longer the file, and
## every restart put the unsaved dot on it (0.20.6's reopen_check 5 and 6).
## Written anywhere else, or by a model bound to no file (a page's file on the
## web, called by its file's name), it is opened again by its title line, so
## the name is said (keepA: a dropped corner_shop.ldr headed "0 Corner Shop",
## kept as "corner_shop", came back "Corner Shop").
func _metas_asked(source: SourceFile, kept_apart: bool = false) -> Dictionary:
	if _is_snapshot:
		return _metas_then.duplicate()
	var by_file: bool = source != null and not kept_apart \
		and (not file_opened.is_empty() or heading_kept)
	return {"metas": _metas_now(), "elsewhere": source != null,
		"own_title": source.own_title if by_file else "",
		"said_title": source.said_title if source != null else "",
		"kept_apart": kept_apart, "file_name": source.file_name if source != null else "",
		"file_says": source.file_says if source != null else "",
		"kept_copy": source != null and source.kept_copy,
		"file_had": source.own_from_file() if source != null else "",
		"floor": model_floor, "floor_unsaid": _floor_unsaid,
		"hidden": hidden_scheme.duplicate(true),
		"cut": world.cut_kept.duplicate(true),
		"views": SavedViews.in_file(world.saved_views, _lift_now()),
		"lights": SceneLights.in_file(world.scene_lights, _lift_now()),
		"lights_read": _lights_now(),
		"motions": _motion_lines(),
		"motions_unread": world.motions.unread.duplicate() if world.motions != null
			else PackedStringArray(),
		"locks": _lock_lines(),
		"program": world.program,
		"pins": pins.lines(world, _lift_now()), "set": from_set}


## The source file with the parts [method _source_asked] copied written into
## it, or null when the model is written whole: the patch of the file
## (SourceFile.patch) where the gate passes it, else what live wrote
## (SourceFile.write). Reads only what it is given, so on any thread.
static func _source_text_of(asked: Dictionary) -> Variant:
	var written: Variant = _source_written(asked)
	return null if written == null else str(written)


## Someone else's file written for the change, with what else the app keeps
## in it: a hose's path, the floor, the hidden colours, the motions, the
## booklet's looks and the set it is. A patch of the file where the edit is
## one (SourceFile.patch) and the gate passes what is written
## (SourceFile.gate); else what live wrote, the file with the change
## (SourceFile.write), or null for the model written whole. Never refused:
## keeptext4 refused what its gate did not pass, and the work went with the
## next open (kt4review). On any thread: the autosave makes it on a worker
## ([method _text_into]). Says in [param asked] "whole", why it was not a
## patch, and "drops", what of the file's lines live's write leaves out.
static func _source_written(asked: Dictionary) -> Variant:
	var source: SourceFile = asked["source"]
	var library: PartLibrary = asked["library"]
	# A model put in whole: the file's own parts patched, then it grafted in.
	var grafts: Dictionary = asked.get("grafts", {})
	var own: Array = grafts["bricks"] if not grafts.is_empty() else asked["bricks"]
	var own_steps: Dictionary = grafts["unit_steps"] if not grafts.is_empty() else asked["unit_steps"]
	var unpatched: String = asked.get("unpatched", "")
	var plan: SourceFile.Plan = source.patch(own, asked["lift"], asked["waiting"],
		library, own_steps, asked.get("held", {})) if patch_files and unpatched.is_empty() else null
	var why: String = plan.why if plan != null else unpatched if not unpatched.is_empty() \
		else "patches are off"
	if why.is_empty():
		var patched: String = source.app_lines_placed(_written_with(asked, "\n".join(plan.out)))
		why = source.gate(plan, patched, library, asked["waiting"], own_steps)
		if why.is_empty():
			# The kept drives' rigid move put on the main model's lines once
			# the gate has passed the patch of the parts as they were
			# ([method _source_asked]).
			var kept: String = Motions.moved_into(patched, asked.get("moved", Transform3D.IDENTITY))
			if grafts.is_empty():
				asked["whole"] = ""
				return source.parts_carried_into(kept, asked.get("carry", {}))
			var grafted: String = source.grafted(kept, plan, grafts["roots"], grafts["whole"],
				grafts["steps_now"], library.parts)
			if not grafted.begins_with("why: "):
				asked["whole"] = ""
				return source.parts_carried_into(grafted, asked.get("carry", {}))
			why = grafted.trim_prefix("why: ")
	asked["whole"] = why
	_said_whole(source, why)
	var written: Variant = source.write(asked["bricks"], asked["lift"], asked["waiting_lines"],
		library, asked["unit_steps"], asked.get("held", {}))
	if written == null:
		asked["whole"] = why + " (the model written whole)"
		return null
	var kept: String = _written_with(asked, Motions.moved_into(str(written),
		asked.get("moved", Transform3D.IDENTITY)))
	if not asked.get("drops_said", false):
		asked["drops"] = source.left_out_of(kept)
	return source.parts_carried_into(kept, asked.get("carry", {}))


## [param kept], the file with the change, and what else the app keeps in
## it ([method _source_written]): its own lines, written in one go
## ([method _meta_families]), and the booklet's looks.
static func _written_with(asked: Dictionary, kept: String) -> String:
	# A hose LDCad laid, bent by a grab: its path where it now lies.
	kept = LdcadPath.written_into(kept, asked["source"], asked["library"])
	var here: MetaIndex = MetaIndex.of_text(kept)
	kept = here.write(kept, _meta_families(asked, here, kept))
	return _looks_into(kept, asked["looks"], asked["authored"], Callable(), here)


## The app's own lines in the model as [param asked] ([method _metas_asked])
## says they are now, each feature's a family (MetaIndex.Family) in the order
## a model the app writes whole has them: under its title the set it is, its
## lights, views, cut, hidden colours and the name a save gave someone
## else's file; at the end of its head the floor, the motions, the program
## and the pins.
## Each with the lines of it the open could not read where the file had them
## (MetaIndex.lines_for). [param here] is the text [param text] being written,
## read (MetaIndex.of_text). From what it is given alone, so on any thread.
##
## An app line is put in only where what it says is not what the file says
## already: someone else's file says nothing of a floor, so it stands on the
## grid, and an unedited save wrote "FLOOR GRID" into it; a name it has as
## its own is not said again (hscheck).
static func _meta_families(asked: Dictionary, here: MetaIndex, text: String) -> Array:
	var metas: MetaIndex = asked.get("metas")
	var elsewhere: bool = bool(asked.get("elsewhere", false))
	var out: Array = []
	# The set it is: named by the file's own header (the LDraw model
	# repository's) and by no line of the app's, it is the file's as it was.
	var number: String = asked["set"]
	if not number.is_empty() and (here.has(["FROM_SET"]) or _set_said(text) != number):
		out.append(_family(metas, ["FROM_SET"], PackedStringArray([SET_META + number]),
			MetaIndex.TITLE, _set_read))
	# Each light read and not changed is its line as the file has it already
	# (SceneLights.lines_now).
	out.append(_family(metas, ["LIGHT"], SceneLights.lines_now(asked["lights"],
		asked["lights_read"])))
	out.append(_family(metas, ["VIEW"], SavedViews.lines_of(asked["views"]), MetaIndex.TITLE,
		SavedViews._parsed))
	var cut: Dictionary = asked["cut"]
	out.append(_family(metas, ["CUT_AWAY"], PackedStringArray([CutShape.META
		+ JSON.stringify(cut)]) if not cut.is_empty() else PackedStringArray(), MetaIndex.TITLE,
		CutShape._parsed))
	var hidden: Dictionary = asked["hidden"]
	out.append(_family(metas, ["HIDDEN_COLOURS"], PackedStringArray([HiddenColours.META
		+ JSON.stringify(hidden)]) if not (hidden.get("groups", []) as Array).is_empty()
		else PackedStringArray(), MetaIndex.TITLE, HiddenColours.said_in))
	if elsewhere:
		# Said when the name is not one the file has as its own (its title
		# line, or while it is bound to the person's file the name the open
		# made of that file's, "" otherwise: _metas_asked), or when the file
		# says it on a line of the app's already, which an unedited save keeps.
		var title_now: String = asked["title"]
		var said_now: bool = metas != null and metas.own(["TITLE"]).any(
			func(line: MetaIndex.Line) -> bool: return line.said == title_now)
		out.append(_family(metas, ["TITLE"], PackedStringArray([TITLE_META + title_now])
			if not title_now.is_empty() and (said_now or not title_now in [
				str(asked["own_title"]), str(asked.get("said_title", ""))])
			else PackedStringArray(), MetaIndex.TITLE, _title_read))
		# The app's own copy of a file it went by the name of (kept_apart): which
		# file, and what that file says itself, so the copy opened again is that
		# file's still (_open_into), renamed since or not. Said in no other write:
		# taken out of a file given back that the app's own copy was, and left as
		# written in a file of the person's (SourceFile.kept_copy).
		# A file's own FROM_FILE line goes with the app's ("had"), and back in
		# its place where that is taken out (SourceFile.own_from_file).
		var file_name: String = str(asked.get("file_name", ""))
		var had: String = str(asked.get("file_had", ""))
		if bool(asked.get("kept_apart", false)) and not file_name.is_empty():
			var said: Dictionary = {"name": file_name, "title": str(asked.get("file_says", ""))}
			if not had.is_empty():
				said["had"] = had
			out.append(_family(metas, ["FROM_FILE"], PackedStringArray([FROM_FILE_META + JSON.stringify(
				said)]), MetaIndex.TITLE, _from_file_read))
		elif bool(asked.get("kept_copy", false)):
			out.append(_family(metas, ["FROM_FILE"], PackedStringArray([had] if not had.is_empty()
				else []), MetaIndex.TITLE, _from_file_read))
		# The steps a shared link carries (SharedPages) go: a save is no share.
		# Its PAGE lines alone, each "PAGE {...}": a step's "PAGE NEW" or
		# "PAGE ALONE" is the booklet's (BookletLooks), kept where it is. Up
		# to 2026-11-18 every save of a file took those out too, and the
		# looks put each back after the line before it: above the first
		# step's turn once that step was the model's first (mergekeep).
		var pages := PackedStringArray()
		for line: MetaIndex.Line in here.anywhere(["PAGE"]):
			if not line.said.begins_with("{"):
				pages.append(line.raw)
		out.append(MetaIndex.family(["PAGES", "PAGE"], pages, MetaIndex.TITLE, true))
	var ground: ModelFloor = asked["floor"]
	if ground != null:
		var said: bool = metas != null and metas.own(["FLOOR"]).any(
			func(line: MetaIndex.Line) -> bool: return line.taken)
		var line: String = ground.to_meta()
		out.append(_family(metas, ["FLOOR"], PackedStringArray() if elsewhere and not said
			and line == str(asked.get("floor_unsaid", "")) else PackedStringArray([line]),
			MetaIndex.HEAD, ModelFloor.said_in))
	# The motions keep their own list of the lines they could not read, one
	# let go once the next open would read it into a motion (Motions
	# ._settle_unread).
	out.append(_family(metas, ["MOTION*"], asked["motions"], MetaIndex.HEAD, Callable(),
		asked["motions_unread"]))
	# The joints locked (jointlock): a lock read and not changed is its line
	# as the file has it.
	out.append(_family(metas, ["LOCK"], asked.get("locks", PackedStringArray()), MetaIndex.HEAD,
		Motions.lock_parsed))
	# The program for its motors (HubProgram): its line as the file has it
	# when it says the same text, so an unedited save is the file.
	var program: String = ProgramLine.line_of(str(asked.get("program", "")))
	out.append(_family(metas, ["PROGRAM"], PackedStringArray([program]) if not program.is_empty()
		else PackedStringArray(), MetaIndex.HEAD, ProgramLine.parsed))
	# Pins are said by when each was made (PinnedComments._order), whatever
	# order the file has them in.
	out.append(_family(metas, ["PIN"], asked["pins"], MetaIndex.HEAD, PinnedComments.said_in,
		null, true))
	# And the lines of a word no reader here reads (a later build's): where
	# the file has them, and at the end of the head of a model written whole.
	if metas != null:
		out.append(metas.unclaimed())
	return out


## A family of [param words] of [param now], with the lines of them
## [param metas] (the open's reading, or null) had and did not take where
## the file had them, as its readers marked them (MetaIndex.lines_for).
## With [param read] (what a line says -> what its reader reads, null for
## nothing) a line of [param now] that says what a line taken said is that
## line as the file has it: "0 !BrickWorks floor baseplate 32 32 2" read
## and said again in capitals is the file's line, and an unedited save is
## the file (mlcheck F4). [param unread]: the feature's own list of the
## lines it keeps unread (Motions.unread). [param any_order]: the feature
## says its lines in an order of its own (MetaIndex.lines_for).
static func _family(metas: MetaIndex, words: Array, now: PackedStringArray,
		at: int = MetaIndex.TITLE, read: Callable = Callable(),
		unread: Variant = null, any_order: bool = false) -> MetaIndex.Family:
	if metas == null:
		return MetaIndex.family(words, now, at)
	if read.is_valid():
		now = metas.as_written(words, now, read)
	return MetaIndex.family(words, metas.lines_for(words, now, unread, any_order), at)


## Why each source was last written as live writes it, said on the console
## once for each reason: the autosave writes it again a second after each
## change. Written from workers, so under a lock.
static var _whole_said: Dictionary = {}
static var _whole_lock: Mutex = Mutex.new()


static func _said_whole(source: SourceFile, why: String) -> void:
	var key: String = "%d|%s" % [source.first_id(), why]
	_whole_lock.lock()
	var said: bool = _whole_said.has(key)
	if not said:
		if _whole_said.size() > 200:
			_whole_said.clear()
		_whole_said[key] = true
	_whole_lock.unlock()
	if not said:
		print("Brickworks: %s is written as live writes it, not a patch: %s" % [
			source.own_title if not source.own_title.is_empty() else "the model", why])


## The name a save of someone else's file gave its model, or "".
static func title_meta_in(text: String) -> String:
	return title_meta_from(MetaIndex.of_text(text))


## [method title_meta_in] from the model's own lines read once (MetaIndex):
## a sub-model's TITLE is its own.
static func title_meta_from(metas: MetaIndex) -> String:
	var found: Variant = metas.first_read("TITLE", _title_read)
	return str(found) if found != null else ""


static func _title_read(said: String) -> Variant:
	return said if not said.is_empty() else null


## What a model's FROM_FILE_META line says, taken; {} for none.
static func from_file_from(metas: MetaIndex) -> Dictionary:
	var found: Variant = metas.first_read("FROM_FILE", _from_file_read)
	return found if found is Dictionary else {}


## The FROM_FILE_META line [method from_file_from] reads, as the file has it
## (its line end aside); "" for none.
static func from_file_line(metas: MetaIndex) -> String:
	for line: MetaIndex.Line in metas.own(["FROM_FILE"]):
		if _from_file_read(line.said) != null:
			return line.raw.trim_suffix("\r")
	return ""


static func _from_file_read(said: String) -> Variant:
	var parsed: Variant = JSON.parse_string(said) if said.begins_with("{") else null
	return parsed if parsed is Dictionary and not str((parsed as Dictionary).get("name", "")).is_empty() \
		else null


## Placements whose geometry is on its way, put down as each part arrives.
##
## There were two ways to open a model. The app's own, for the sample on a
## first visit, waited for parts that were not yet fetched and put them
## down later, and did not stand the model on the ground; this one stood it
## on the ground and dropped the parts that had not arrived. So on the web
## a first visit saved the car buried to its axles, a reload lifted it a
## brick, and New said the model had changed. Main opens through here now.
var awaited: Array[LdrModel.Placement] = []
var _awaited_in: int = -1
## Placements of the app's own file whose part the catalogue has not got
## (a newer build's, say), in the file's coordinates: written back where it
## had them, as [member awaited] are. Someone else's file keeps its own
## (SourceFile). Until 2026-10-20 they went from the app's own: a save, or an
## autosave once the model was edited, wrote it without them.
var _absent: Array = []
## The files of the parts this model's file carried that could not be built,
## and of those a model put into it carried, by part id -> {name -> text}
## (CustomParts.take_into's "files"): a whole write carries them for the
## parts it holds unshown ([method _part_files]). This model's alone: up to
## 2026-11-12 they were the app's, kept from every file opened, and a model
## of the app's own placing a part named as one the lab carried was saved
## with the lab's file of it (im3check leak).
var _held_files: Dictionary = {}
## Whether [method not_coming] has said this model's count.
var _told_not_coming: bool = false


## [param part_id] could not be fetched, asked again too
## (PartLibrary.RETRY_AFTER). How many of the open model's parts could not
## be loaded, the first time that leaves none of them on its way; 0 before,
## and after. They stay awaited: kept in the file a save writes, and put down
## if they arrive after all. Until 2026-10-20 a part whose fetch failed
## waited for ever and nothing said so (m115's preview: a crane short its
## 3709b).
func not_coming(part_id: String) -> int:
	if _told_not_coming or laying or awaited.is_empty() or world.generation() != _awaited_in \
			or not awaited.any(func(p: LdrModel.Placement) -> bool: return p.part_id == part_id):
		return 0
	for placement: LdrModel.Placement in awaited:
		if library.is_on_its_way(placement.part_id):
			return 0
	_told_not_coming = true
	return awaited.size()


## The one answer to where a part of the open model's file stands now that
## the world does not hold, or did not when the model opened: one on its way
## ([member awaited], [method awaited_at]), one the catalogue has not got
## ([member _absent], someone else's SourceFile.not_shown), one that landed
## late ([method _follow_motions]). [param in_file]: where the file has it,
## in the file's coordinates (LdrModel.to_transform's, the model not
## lifted); answered in them, moved with the whole model by the drives kept
## since it opened (Motions.moved), as every part here was. Read where the
## file had them, a drive kept while the web was still fetching left them
## where the model had been (drvcheck D), and so did a save of a part the
## catalogue lacks, Compare, and an undo or a redo of the drive once they
## had landed (drvrecheck F1, F3).
func held_place(in_file: Transform3D) -> Transform3D:
	var whole: Transform3D = world.motions.moved if world.motions != null else Transform3D.IDENTITY
	if whole.is_equal_approx(Transform3D.IDENTITY):
		return in_file
	return whole * in_file


## Where [param placement], one of [member awaited], stands now in the
## world ([method held_place]): its place is the world's as the model
## opened, lifted.
func awaited_at(placement: LdrModel.Placement) -> Transform3D:
	var lifted := Transform3D(Basis.IDENTITY, _lift_now())
	var in_file: Transform3D = lifted.affine_inverse() * placement.transform
	var now: Transform3D = held_place(in_file)
	return placement.transform if now == in_file else lifted * now


## Where the parts still on their way will stand, a stud's box round each
## one's place ([method awaited_at]); an empty box when none is. A view framed
## on the open model frames them too: framed on the parts landed alone, a
## browser opened the 797-part corner shop on a close-up of the one wall whose
## parts had come (uxaudit5 item 8).
const AWAITED_REACH := Vector3(20.0, 24.0, 20.0)


func awaited_box() -> AABB:
	var box := AABB()
	if world == null or world.generation() != _awaited_in:
		return box
	var first: bool = true
	for placement: LdrModel.Placement in awaited:
		var at: Vector3 = awaited_at(placement).origin
		var one := AABB(at - AWAITED_REACH, AWAITED_REACH * 2.0)
		box = one if first else box.merge(one)
		first = false
	return box


## [member awaited], copies, each where it stands now ([method
## awaited_at]): what Compare holds the parts on their way as
## (ModelDiff.parts_of_world). Compared where the file had them, a drive
## kept while they came said every one of them moved (drvrecheck F3).
func awaited_now() -> Array:
	var out: Array = []
	if world.generation() != _awaited_in:
		return out
	for placement: LdrModel.Placement in awaited:
		var now := LdrModel.Placement.new(placement.part_id, placement.color_code,
			awaited_at(placement), placement.step)
		now.unit = world.held_path(placement)
		now.group = Assemblies.group_of(now.unit)
		now.line = placement.line
		now.origin = placement.origin
		out.append(now)
	return out


## Put down what was waiting for [param part_id]. Returns how many landed;
## none once the world has been cleared since the model opened. Each landed
## goes into [param landed_into] as [its brick, its placement]. In one edit
## of the model (ModelDocument.edit).
func place_awaited(part_id: String, landed_into: Array = []) -> int:
	return ModelDocument.edit_world(world, "arrived", _place_awaited_now.bind(part_id, landed_into))


func _place_awaited_now(part_id: String, landed_into: Array) -> int:
	# Not into a model still being laid: what arrived meanwhile is put down
	# once it is whole (_open_into). Nor into a step still being made of
	# motions played one after another (hold_landings).
	if awaited.is_empty() or laying or _holding_in == world.generation():
		return 0
	if world.generation() != _awaited_in:
		awaited.clear()
		_session_puts.clear()
		return 0
	var still: Array[LdrModel.Placement] = []
	var landed: int = 0
	for placement: LdrModel.Placement in awaited:
		# One a session puts down, where the session has it (Together).
		if placement.part_id != part_id or _session_puts.has(placement):
			still.append(placement)
			continue
		var at: Transform3D = awaited_at(placement)
		var brick_id: int = world.add_brick(placement.part_id, placement.color_code, at, 0, "")
		if brick_id != 0:
			world.get_brick(brick_id).group = placement.group
			world.get_brick(brick_id).unit = placement.unit
			# In its copy where that is now (BrickWorld.held_path): a rename or
			# a Make round it since the open moved it.
			var open: String = BrickWorld.held_key(placement)
			var now: String = world.held_path(placement)
			if now != Assemblies.path_from(placement.group, placement.unit):
				world.get_brick(brick_id).unit = now
				world.get_brick(brick_id).group = Assemblies.group_of(now)
			if not open.is_empty():
				world.held_landed[brick_id] = open
			world.get_brick(brick_id).step = placement.step
			world.get_brick(brick_id).origin = placement.origin
			# A step edit made while it came is undone on it (Builder "heldstep").
			placement.landed = brick_id
			builder.register(brick_id, placement.part_id, at)
			landed += 1
			landed_into.append([brick_id, placement])
			# Landed after the steps the history holds were made: none of
			# their moves carries it (_follow_motions).
			if _late_in != world.generation():
				_late.clear()
				_late_in = world.generation()
			_late[brick_id] = true
	awaited = still
	if landed > 0:
		_find_joints()
	if awaited.is_empty():
		_settle()
	return landed


## Those of [member awaited] a live session puts down as they come, where
## the session has them then (Together._held_by_store): placement -> true.
## Still on their way here, and written so, until it does.
var _session_puts: Dictionary = {}


## [param placement], one of [member awaited], put down by a session as it
## comes ([param on]) or here again, where the model stands then.
func session_puts(placement: LdrModel.Placement, on: bool) -> void:
	if on:
		_session_puts[placement] = true
	else:
		_session_puts.erase(placement)


## [param placement] no more on its way: a session put it down or took it
## off, or the session's model never had it.
func drop_awaited(placement: LdrModel.Placement) -> void:
	awaited.erase(placement)
	_session_puts.erase(placement)


## The model this holds what arrives in awaited for (its world's
## generation), -1 for none: motions played one after another and kept as
## one step are being played (MotionPlayer.pace_on, a sequence or a link's
## press of one, a slice a frame).
var _holding_in: int = -1

## Signalled with how many parts were put down once a hold let go of them
## ([method hold_landings]), as they would have been as they came.
signal held_landed(count: int)


## With [param on], what arrives waits in [member awaited] until this is
## called again without, and is put down then: a run of motions kept as one
## step is being made. Put down between two of its motions, a part was
## moved by the second as the parts that step moves itself are, so its undo
## took it back only to where it had landed, a whole drive from its tyre,
## and an undone sequence's racer was saved with its rims out of its tyres
## (drvcheck3 L1). Put down once the step is whole, the step has none of it,
## and an undo or a redo carries it as it carries every part that landed
## late (_follow_motions). Held for the model open now only: one opened
## meanwhile lands its parts as they come. Returns how many it put down.
func hold_landings(on: bool) -> int:
	if on:
		_holding_in = world.generation()
		return 0
	if _holding_in < 0:
		return 0
	_holding_in = -1
	var landed: Array = _land_arrived()
	if not landed.is_empty():
		held_landed.emit(landed.size())
	return landed.size()


## The parts put down after the model opened ([method place_awaited]), id ->
## true, while it is the one open ([member _late_in]): an undo or a redo
## of a drive kept before they came moves the model and not them.
var _late: Dictionary = {}
var _late_in: int = -1


## An undo or a redo put the model's motions back (Builder.motions_hook):
## each part that landed late and that it did not move itself goes where
## the model now stands, from where it stood under [param had], the whole
## move (Motions.moved) the motions had before; and the joints the
## motions put back look for their parts again. Left where they were, the
## racer's rims stood a whole drive from their tyres and three of its four
## wheel joints found nothing, and a save kept them there (drvrecheck F1).
func _follow_motions(had: Transform3D, moved_itself: Dictionary) -> void:
	if _late_in == world.generation():
		var lifted := Transform3D(Basis.IDENTITY, _lift_now())
		var unmoved: Transform3D = had.affine_inverse() * lifted.affine_inverse()
		for id: Variant in _late:
			var now_id: int = builder._live(int(id))
			var brick: BrickWorld.Brick = world.get_brick(now_id)
			if brick == null or moved_itself.has(now_id) or scenery.has(now_id):
				continue
			var to: Transform3D = lifted * held_place(unmoved * brick.transform)
			if not to.is_equal_approx(brick.transform):
				builder.put_at(now_id, to)
	_find_joints()


## How far the model was lifted when it opened, and whether that was worked
## out without the geometry of a turned part that could be the lowest: on
## the web, where a part outside the pack is fetched after the model opens.
var _lifted_by: float = 0.0
var _lift_unsure: bool = false
var _lowers: bool = false


## Once every part has arrived, the model down to where it stands by its
## parts' shapes, if the lift it opened with stood it on a turned part's box
## instead. The same height as a desktop, which has every part's geometry,
## stands it at; done before the model is whole, so it is the height saved.
func _settle() -> void:
	if not _lift_unsure:
		return
	_lift_unsure = false
	# The model's, not the baseplate laid under it.
	var standing: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			standing.append([brick.part_id, brick.transform])
	var now: float = lowest_of(standing)
	if now == INF or _lift_unsure:
		_lift_unsure = false
		return
	var by: float = _lift_from(now - _lifted_by, _lowers) - _lifted_by
	if absf(by) < 0.001:
		return
	# The lift follows the model while it is its file's ([method lift]), so
	# it is written where it was; after a naming it is written where it stands.
	var lift_was: Vector3 = _lift_now()
	_lifted_by += by
	_frame_moved(Vector3(0.0, by, 0.0), lift_was)


## How far [param placements] must come up to stand on the ground: zero
## when nothing is below it.
##
## The ground here is zero and nothing is meant to go under it. Other
## people's files do not know that: the LDraw demonstration car, which is
## what this app opens the very first time anybody runs it, is built
## around an origin one brick lower, and arrived buried to the axles in
## the baseplate. The model comes up rather than the plate going down,
## because the plate is where everything else is measured from.
##
## From the catalogue's bounds of every part, so the answer is the same
## whatever geometry has arrived yet. It was measured on the bricks
## already placed, and on the web which those are depends on the network.
## Except a part turned off the grid, whose box hangs below it wherever it
## does not fill the box (Lbm.PartMesh.lowest_at): a model on its wheels,
## drawn spun on their axles, stood on their boxes 12 LDU up. That is
## measured by the part's geometry, and where that has not arrived yet the
## box stands in until it has (_settle).
##
## With [param lower] a model drawn up in the air comes down onto the ground
## as well: a file another tool wrote, whose origin is that tool's. One this
## app saved keeps the height it was saved at, as it always has.
func lift_for(placements: Array, lower: bool = false) -> Vector3:
	var pairs: Array = []
	for item: Variant in placements:
		var placement: LdrModel.Placement = item
		pairs.append([placement.part_id, placement.transform])
	_lift_unsure = false
	_lowers = lower
	_lifted_by = _lift_from(lowest_of(pairs), lower)
	return Vector3(0.0, _lifted_by, 0.0)


## How far [param placements] must come up to stand on the ground, as [method
## lift_for] works it out, for parts that are not the model being opened: a
## design put into the model (BestOfTwo's second). The model's own lift, the
## one its file is written back by, is left as it is. Worked out by [method
## lift_for], the second's lift became the model's: [method identity] moved
## as the second was read, so BestOfTwo held every second as "saved, renamed
## or shared meanwhile" (tfq3), and a model opened from a file was written
## back by the second's lift instead of its file's ([method lift]).
func lift_of(placements: Array) -> Vector3:
	var pairs: Array = []
	for item: Variant in placements:
		var placement: LdrModel.Placement = item
		pairs.append([placement.part_id, placement.transform])
	var unsure: bool = _lift_unsure
	var up: float = _lift_from(lowest_of(pairs))
	_lift_unsure = unsure
	return Vector3(0.0, up, 0.0)


## How far up a model whose lowest point is [param lowest] comes: to the
## next whole cell, so what stood on the lattice still does. And with
## [param lower], down by whole cells when it is drawn up in the air: a file
## from another tool has its origin wherever that tool put it, and 30285's
## dinosaur, drawn 21 LDU above the ground and stood there held by nothing,
## was called floating in every part. Within a cell of the ground it stays.
static func _lift_from(lowest: float, lower: bool = false) -> float:
	if lowest == INF:
		return 0.0
	if lowest < -0.001:
		return ceilf(-lowest / BrickLattice.CELL - 0.001) * BrickLattice.CELL
	if lower and lowest >= BrickLattice.CELL - 0.001:
		return -floorf((lowest + 0.001) / BrickLattice.CELL) * BrickLattice.CELL
	return 0.0


## The lowest point of these parts, [part id, Transform3D] each, in LDU. By
## the catalogue's boxes, lowest first, and by its geometry for a turned
## part whose box reaches lower than anything found so far: a box is never
## above the part in it, so a part whose box does not reach that low cannot
## be lower, and only the few parts at the bottom are measured. A turned
## part whose geometry is not to hand is taken at its box, and the lift is
## then unsure ([member _lift_unsure]).
func lowest_of(pairs: Array) -> float:
	var rows: Array = []   ## [how low the box reaches, part id, transform, exact]
	for pair: Array in pairs:
		var info: PartLibrary.PartInfo = library.parts.get(str(pair[0]))
		if info == null:
			continue
		var at: Transform3D = pair[1]
		var box: AABB = at * info.bounds
		# A baseplate stands with its top on the ground, as the one laid
		# under every model does, not its underside: a model saved with its
		# own plate came back four LDU higher than it went, every part on
		# the plate off the lattice the ground is laid on.
		if info.category == "Baseplate" and FloorLayer.is_upright(at):
			rows.append([box.end.y - FloorLayer.STUD_HIGH, "", at, true])
		else:
			rows.append([box.position.y, str(pair[0]), at,
				BrickLattice.is_square_to_grid(at.basis.orthonormalized())])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var lowest: float = INF
	for row: Array in rows:
		if float(row[0]) >= lowest:
			break
		if bool(row[3]):
			lowest = float(row[0])
			continue
		var mesh: Lbm.PartMesh = library.mesh_for(str(row[1]))
		if mesh == null:
			_lift_unsure = true
			lowest = float(row[0])
			continue
		lowest = minf(lowest, mesh.lowest_at(row[2]))
	return lowest


## The model as LDraw text, for export or for handing to something else.
## The model as an .ldr file.
##
## [param with_steps] works out the build order and writes it as the
## "0 STEP" lines every LDraw reader understands, so the order survives
## leaving this app. Off by default because the autosave calls this: the
## order costs 96 ms at 400 bricks, 552 at a thousand and 2.2 seconds at
## two thousand — it compares every brick with every other — and the
## autosave fires a second after each change. A saved or exported file
## is worth that wait; a keystroke is not.
##
## A model with the author's steps (AuthorSteps) always writes them, the
## autosave too, since they are the model's and cost nothing to write;
## and says so in the file, so they are kept when it is opened again.
## [param kept_apart]: for the app's own models ([method _metas_asked]).
func to_text(title: String = "Model", with_steps: bool = false,
		worked: Dictionary = {}, kept_apart: bool = false) -> String:
	var made: Array = []
	_text_into(made, title, with_steps, worked, kept_apart)
	return str(made[0])


## [method to_text] into [param made], in one go: a big model's on a worker,
## from a snapshot store ([method _snapshot_text]).
func _text_into(made: Array, title: String, with_steps: bool, worked: Dictionary,
		kept_apart: bool = false) -> void:
	## brick id -> which step it belongs to, and each sub-assembly copy's
	## path -> the step it goes on in.
	var step_of: Dictionary = {}
	var unit_steps: Dictionary = {}
	# Someone else's file: written back as it was, with what changed.
	var asked: Dictionary = {} if _writing_whole or not write_over_files \
		else _source_asked(title, kept_apart)
	# What a write of someone else's file leaves out is said of what Save
	# writes, under the model's own name. Never of the tab's dot's own, which
	# compares the parts of one called Untitled (_held_by_a_save): made as a
	# part went down, before its copy followed at the frame's end, it was
	# written whole for a part in one copy and not the other, its first line,
	# the file's name, said as a comment not kept, and the bar said "1 of its
	# file's lines won't be kept" of a Save that kept all 62 (uxplan15 F3).
	var judged: bool = title == self.title
	if not write_over_files and not _writing_whole and _live_source() != null:
		last_whole = "every save written whole (write_over_files)"
	if not asked.is_empty():
		asked["drops_said"] = _left_out_said.has((asked["source"] as SourceFile).first_id())
		var kept: Variant = _source_written(asked)
		if judged:
			_say_left_out(asked["source"], asked.get("drops", {}))
		last_whole = str(asked.get("whole", ""))
		if kept != null:
			made.append(kept)
			return
		# A snapshot's asked for the patch alone ([member _patch_or_stop]).
		if _patch_or_stop:
			made.append(null)
			return
	# A section broken out is written where it was pulled from: the whole
	# file, frames and steps, from the model as built (BrickWorld.home_of):
	# a snapshot's own copy of it, or one made now.
	var model: BrickWorld = world if world.broken_out.is_empty() \
		else _home if _home != null else world.copy_at_home()
	var authored: bool = AuthorSteps.any(model, scenery)
	if not worked.is_empty() and not authored:
		step_of = worked["bricks"]
		unit_steps = worked["units"]
	elif authored or (with_steps and world.library != null):
		var numbers: Dictionary = AuthorSteps.numbers_for_file(model, world.library,
			scenery, with_steps) if authored \
			else AuthorSteps.numbers_from_plan(model, world.library, scenery)
		step_of = numbers["bricks"]
		unit_steps = numbers["units"]

	# In the file's coordinates, not where the model was stood for the view.
	var back := Transform3D(Basis.IDENTITY, -_lift_now())
	var placements: Array = []
	var steps_now: Dictionary = {}
	for item: Variant in model.bricks():
		var brick: BrickWorld.Brick = item
		if model.get_brick(brick.id) != brick or scenery.has(brick.id):
			continue
		var placement := LdrModel.Placement.new(
			brick.part_id, brick.color_code, back * brick.transform,
			int(step_of.get(brick.id, 0)))
		placement.group = brick.group
		placement.unit = Assemblies.path_of(brick)
		# Its line in the file, which the lines kept beside it are written
		# beside again (LdrModel.kept_lines).
		placement.origin = brick.origin
		placements.append(placement)
		# And its step in the model, against the step its line was read in
		# (SourceFile.paths_as_read): a path's piece put in another step is
		# an edit of the path.
		if not brick.origin.is_empty():
			steps_now[brick.origin] = brick.step
	# In build order where there is one, and bottom to top otherwise, so
	# the file reads the way it would be built. Sorting by height alone
	# put a pin above the beam it goes into, because a pin sits at the
	# middle of a hole and the beam starts lower.
	#
	# And the same file every time for the same model: parts at one
	# height went out in whatever order the world held them, which a
	# reopen changes, so saving a model twice wrote two files. Two
	# figures standing on one plate swapped places in it.
	#
	# Sorted by a key each, compared by the engine: the same order as a
	# comparison written out here, which took a quarter of a second of
	# Orthanc's every save, export and autosave.
	placements = _in_file_order(placements)
	# Someone else's file written whole: each LDCad path it holds as the file
	# read it is written as LDCad wrote it, its section and each line placing
	# a copy of it the file's (SourceFile.paths_as_read, paths_into).
	var paths_kept: Dictionary = _live_source().paths_as_read(placements, world.section_files, steps_now) \
		if _live_source() != null and not _writing_whole and keep_file_lines else {}
	var path_units: Dictionary = paths_kept.get("units", {})
	var path_frames: Dictionary = paths_kept.get("frames", {})
	## A kept path's skin -> the sections of the paths it is in: its part's
	## file is left out only where every one of those went in as the file
	## has it (below, after paths_into).
	var skins_in: Dictionary = {}
	# A made part goes out inside the file, or the file means nothing
	# anywhere the part was not made: and so does one the file carries that
	# could not be built, which the model holds unshown (below), as the file
	# had it (CustomParts.unbuilt). Written from the parts here alone, a model
	# of the app's own lost the file of such a part at its first save, and
	# kept a reference to nothing.
	var used: Dictionary = {}
	for item: Variant in placements:
		# Not a kept path's skin: its section draws what LDCad generated. Its
		# pieces are written as before, the file's own parts among them.
		var placement: LdrModel.Placement = item
		if path_units.has(placement.unit) and library != null and library.parts.has(placement.part_id) \
				and (library.parts[placement.part_id] as PartLibrary.PartInfo).category == CustomParts.SKIN_CATEGORY:
			(skins_in.get_or_add(placement.part_id, {}) as Dictionary)[path_units[placement.unit]] = true
			continue
		used[placement.part_id] = true
	for part_id: String in skins_in.keys():
		if used.has(part_id):
			skins_in.erase(part_id)
	for item: Variant in _held_placements():
		used[(item as LdrModel.Placement).part_id] = true
	var embedded: Dictionary = _part_files(used.keys())
	# And the pictures the file carried, which the TEXMAP lines a whole write
	# keeps name (LdrModel.kept_lines), each once: none was a part's, and
	# every one went at the first whole write (wholekeep).
	embedded.merge(world.kept_lines.get("data", {}))
	# Sub-assemblies, nested or copied, go out as a tree of sub-models: each
	# definition once, every copy a reference to it (LdrModel.write_tree).
	var tree := Assemblies.new()
	tree.world = model
	tree.builder = builder
	tree.library = library
	tree.scenery = scenery
	# A sub-model the app made at the file's origin, wherever the model was
	# stood as it opened (Assemblies._first_frame).
	tree.lift = lift
	var figures: Dictionary = figure_frames(model)
	# What is not on the baseplate and goes out in its copy too: each copy
	# compared by what it holds of them as well (Assemblies.file_frames).
	var coming: Array = []
	var unseen: Array = []
	var holding: Array = []
	if world.generation() == _awaited_in:
		var source: SourceFile = _live_source()
		coming = awaited if source == null else source.in_own_steps(awaited)
		unseen = _absent if source == null else source.in_own_steps(source.not_shown)
		for placement: LdrModel.Placement in coming + unseen:
			holding.append([world.held_path(placement), placement.part_id, placement.color_code])
	# Laid on each other by the steps this save writes.
	var instances: Dictionary = tree.file_frames(figures, holding, unit_steps)
	# Every frame moved with the parts, so each part is where it was in it.
	# And each copy listed where the booklet builds it among those its step
	# puts on: by its first part (AuthorSteps.first_under), as a file read
	# again numbers them.
	var first: Dictionary = AuthorSteps.first_under(model, scenery)
	for path: Variant in instances:
		var entry: Dictionary = instances[path]
		entry["frame"] = back * (entry["frame"] as Transform3D)
		if first.has(path):
			entry["first"] = int(first[path])
		# A path's copy where its line places it, its parts on their lines
		# where the file read them (paths_as_read): fitted to them, the first
		# copy's frame was the model's origin and the line was written anew.
		if path_frames.has(path):
			entry["frame"] = path_frames[path]
	# What has not arrived, or could not be fetched, goes out last, where the
	# file had it, and so does what the catalogue has not got. Someone else's
	# file carries below what it cannot write so (carried_into); the app's own
	# was saved without them: a model saved on a phone that lost a part's
	# fetch lost the part (fetch_retry_probe, 2026-10-20). Each in its step
	# and its sub-model, someone else's file's too (SourceFile.in_own_steps):
	# carried, theirs went in the model's last step (hscheck Sa).
	if world.generation() == _awaited_in:
		# Awaited parts were stood on the ground with the rest; the absent are
		# in the file's coordinates. Both where the model now stands
		# (held_place): kept, a drive left them where it had been (drvrecheck F3).
		var held_at: Array = []
		for waiting: LdrModel.Placement in coming:
			held_at.append([waiting, back * awaited_at(waiting)])
		for absent: LdrModel.Placement in unseen:
			held_at.append([absent, held_place(absent.transform)])
		for pair: Array in held_at:
			var waiting: LdrModel.Placement = pair[0]
			# One of no step is in its section's one step, as its parts are
			# written: written in a step of its own before theirs, it opened
			# again as a step someone gave it.
			var held := LdrModel.Placement.new(waiting.part_id, waiting.color_code,
				pair[1], maxi(waiting.step, 0))
			held.group = waiting.group
			held.origin = waiting.origin
			# In its sub-model, as the file had it: one with nothing on the
			# baseplate (a band whose pieces could not be made) is written
			# still, not its parts loose in the model.
			var unit: String = world.held_path(waiting)
			_hold_unit(instances, unit, back * Transform3D(Basis.IDENTITY, _lift_now()))
			held.group = Assemblies.group_of(unit)
			held.unit = unit
			placements.append(held)
	for group: Variant in figures:
		figures[group] = back * (figures[group] as Transform3D)
	var known: Dictionary = library.parts if library != null else {}
	# Someone else's file written whole: what it holds that is not on the
	# baseplate, kept (SourceFile.carried_into), in the file's coordinates...
	var waiting: Array = []
	# ...and the places in the file of what the model holds, which say what
	# of the file's sub-models nothing in the model is read through
	# (SourceFile.unplaced_into).
	var origins: Array = []
	if _live_source() != null:
		if world.generation() == _awaited_in:
			for placement: LdrModel.Placement in awaited:
				var held := LdrModel.Placement.new(placement.part_id, placement.color_code,
					Transform3D(Basis.IDENTITY, -_lift_now()) * placement.transform,
					placement.step)
				held.unit = placement.unit
				held.line = placement.line
				waiting.append(held)
				origins.append(placement.origin)
		for brick: BrickWorld.Brick in world.bricks():
			if not scenery.has(brick.id) and not brick.origin.is_empty():
				origins.append(brick.origin)
		# And each LDCad path it places, by the first line of the section
		# it was read from: its pieces are what LDCad generated along the
		# path, and a hose a grab bent has them all laid anew (FlexFollow),
		# none read through the file, and is the file's hose still, its path
		# written where it now lies (LdcadPath). Taken for one placed by
		# nothing, its section was written again as the file had it, the
		# old path with it, beside the model's under a name of its own
		# (grab_probe 42080-1, smalls1). A sub-model emptied by hand and
		# filled again is not one: its block is kept (fidelity_probe).
		for path: Variant in instances:
			var read: String = LdrModel._key(str(world.section_files.get(
				(instances[path] as Dictionary)["def"], "")))
			if _live_source().flexible.has(read) and _live_source().sections.has(read):
				origins.append(str(int((_live_source().sections[read] as Array)[0])))
		# The sections it carries as it has them keep their names: no
		# sub-model the model places is named as one, or that one is taken
		# for it and lost (SourceFile.kept_keys).
		var kept: Dictionary = _live_source().kept_keys(waiting, origins)
		if not kept.is_empty():
			known = known.merged(kept)
	# A sub-model written in the frame the file gave its copy
	# (Assemblies.file_frames): its parts as their lines have them, not their
	# reflections, nor the Mirror tool's images of them (Assemblies.as_lined).
	var named: PackedStringArray = Assemblies.as_lined(placements, instances, unit_steps,
		world.kept_lines.get("read_as", {}), library)
	if not named.is_empty():
		embedded.merge(_part_files(Array(named)))
	# And bottom to top as it stands in that frame (_in_own_heights).
	placements = _in_own_heights(placements, instances, unit_steps)
	# One list of each section's steps, from the parts as they are written,
	# what has not arrived and what the catalogue has not got among them: the
	# writer writes those, and the booklet's looks go on them
	# (BookletLooks.as_written). A step the file had empty that the booklet
	# is set up on is one of them (with_kept_steps).
	var steps: Dictionary = {}
	if authored and BookletLooks.any_step_look(world):
		steps = BookletLooks.with_kept_steps(world.step_looks,
			LdrModel.steps_written(placements, instances, unit_steps))
	# A sub-model's own lights, views and motions in its own section, by its
	# definition; one that has none, every copy built in its parent's steps,
	# after the IN line of one of its copies (Assemblies.lines_within).
	# Each copy built in the model's own steps whose section its file had is
	# written as that section, placed by its line (LdrModel.built_sections):
	# its sub-model's own lines in it, by the steps the save writes.
	var sectioned: Dictionary = LdrModel.built_sections(placements, instances, unit_steps,
		world.section_files, steps, world.kept_lines) if not instances.is_empty() else {}
	var units_written: Dictionary = sectioned.get("units", unit_steps)
	# With each copy it made a definition of its own by its steps ("Wing 2"),
	# as file_frames makes one by its parts: its section, lines and name.
	instances = sectioned.get("instances", instances)
	# Someone else's file written whole: each line written from a line of the
	# file (a part's origin, a copy's line) is that line where it still says
	# it, read back to be sure (SourceFile.kept_said). The writer says which
	# line each is from; nothing is paired by place, step or words after.
	var tally: Dictionary = {}
	var keep: Callable = _live_source().kept_said.bind(library, tally) \
		if _live_source() != null and not _writing_whole and keep_file_lines else Callable()
	# A kept path's copy placed by its line, which its pieces cannot say: its
	# section's lines are none of the kept lines' (LdrModel.parse drops them).
	var names_out: Dictionary = {}
	var carried: Dictionary = world.kept_lines if path_frames.is_empty() \
		else world.kept_lines.merged({"lined": paths_kept["lines"], "names_out": names_out})
	var text: String = LdrModel.write_tree(placements, title, "Brickworks", instances, embedded,
		unit_steps, known, steps, tree.lines_written(world, instances, back, units_written),
		world.section_files, tree.lines_within(world, instances, back, units_written),
		carried, sectioned, keep) \
		if not instances.is_empty() \
		else LdrModel.write_ldr(placements, title, "Brickworks", figures, embedded, known, steps,
			world.section_files, world.kept_lines, keep)
	if not path_units.is_empty():
		# Each section by the very name this write gave its definition
		# (names_out): a name worked out again beside it was another
		# sub-model's where two came to one (writereview round 3 A).
		var put: Array = _live_source().paths_into(text, paths_kept["keys"], names_out)
		text = put[0]
		# A skin whose path's section did not go in (a copy built in its
		# parent's steps, after IN lines, has none; one written under a name
		# not found) is still placed by its reference: its part's file goes
		# with it, or the hose's body is gone in every program (writereview #4).
		var wanted: Array = []
		for part_id: String in skins_in:
			for key: String in skins_in[part_id]:
				if not (put[1] as Dictionary).has(key):
					wanted.append(part_id)
					break
		if not wanted.is_empty():
			var more: Dictionary = _part_files(wanted)
			for name: Variant in more.keys():
				if text.begins_with("0 FILE %s\n" % name) or text.contains("\n0 FILE %s\n" % name):
					more.erase(name)
			if not text.ends_with("\n"):
				text += "\n"
			text += LdrModel.carried_text(more)
	# Not the app's own steps read back from its file (BrickWorld.steps_own):
	# kept, and still no one's, the file says no more than it did.
	if authored and not model.steps_own:
		text = with_authored_steps(text)
	# Someone else's model written whole: still theirs, under their terms,
	# its steps still no one's when Brickworks worked them out.
	if _live_source() != null:
		text = _with_header(text, _live_source().header(), authored, _live_source().headed_ours())
		# And what it holds that is not on the baseplate, kept: each where
		# the model now stands (held_place), those the app cannot show as
		# well as those on their way.
		text = _live_source().carried_into(text, waiting, held_place, keep)
		# Each line not kept that it was written from, said (a probe reads it).
		if keep.is_valid():
			var why: String = _kept_said(tally)
			_live_source().kept_why = why
			_live_source().kept_counts = {"kept": int(tally.get("kept", 0)),
				"kept_words": int(tally.get("kept_words", 0)), "anew": (tally.get("anew", []) as Array).size()}
			if not why.is_empty():
				last_whole += ("; " if not last_whole.is_empty() else "") + why
		# And each sub-model of the file nothing in the model is read
		# through, as the file had it: one it never placed, and one whose
		# last copy was taken off (kt5check F5).
		text = _live_source().unplaced_into(text, origins)
		# And LDCad's hoses keep their paths, where they now lie.
		text = LdcadPath.written_into(text, _live_source(), library)
	# What it stands on goes with it, everywhere it goes: the autosave, a
	# save, an export, a shared link. Another program reads past the line.
	# And every other line of the app's own, in one go (_meta_families), each
	# its open could not read where the file had it. Written whole, the
	# model's name is its first line, so none says it again.
	var metas_asked: Dictionary = _metas_asked(_live_source(), kept_apart)
	metas_asked["title"] = title
	metas_asked["own_title"] = title
	var here: MetaIndex = MetaIndex.of_text(text)
	text = here.write(text, _meta_families(metas_asked, here, text))
	text = _with_looks(text, true, steps, here, step_of)
	if model != world and model != _home:
		model.free()
	# In the line ends of the file it was opened from: a model of the app's
	# own saved by Studio on Windows came back in "\n" alone.
	if _eol_opened == "\r\n" and _metas_now() != null:
		text = text.replace("\r\n", "\n").replace("\n", "\r\n")
	# Someone else's file written whole: what of its own lines that leaves
	# out, said once as it is edited.
	var source: SourceFile = _live_source()
	# Not the whole write a model put into it is grafted from: the file is
	# patched, its lines kept (SourceFile.grafted).
	if judged and source != null and not _writing_whole and not _left_out_said.has(source.first_id()):
		_say_left_out(source, source.left_out_of(text))
	made.append(text)


## What a whole write's [param tally] (SourceFile.kept_said) says of the lines
## it did not keep: "" when every one written from a line of the file that
## still says it is that line; else how many were written anew, the first
## few by their lines and why their read-back differed.
static func _kept_said(tally: Dictionary) -> String:
	var anew: Array = tally.get("anew", [])
	if anew.is_empty():
		return ""
	var named := PackedStringArray()
	for pair: Array in anew.slice(0, 3):
		named.append("line %d: %s" % [int(pair[0]) + 1, str(pair[1])])
	return "%d line%s written anew, read back otherwise as the file's (%s%s)" % [anew.size(),
		"" if anew.size() == 1 else "s", "; ".join(named), "; ..." if anew.size() > 3 else ""]


## [param text] with how the booklet shows each step written into it
## (BookletLooks): ROTSTEP for a turn, the app's own lines for the rest. A
## model with no steps of its own is left alone. [param whole]: the text was
## written whole, each section's steps [param steps] (LdrModel.steps_written)
## one after another (BookletLooks.as_written), not written back over the
## file it came from, its parts in the steps [param numbers] (brick id ->
## step) gave them.
func _with_looks(text: String, whole: bool = false, steps: Dictionary = {},
		here: MetaIndex = null, numbers: Dictionary = {}) -> String:
	var authored: bool = AuthorSteps.any(world, scenery)
	var loose: Dictionary = _loose_steps(authored, numbers) if whole else {}
	var written: Callable = func() -> Dictionary:
		return _looks_with_loose(world, BookletLooks.as_written(world, steps).duplicate(true), loose, steps)
	return _looks_into(text, world.step_looks, authored, written if whole else Callable(), here)


## [method _with_looks] on any thread: [param looks] as the world has them,
## [param authored] whether its parts have the author's steps, and
## [param written] what gives the looks written, worked out only when they
## are; [param looks] when not given.
static func _looks_into(text: String, looks: Dictionary, authored: bool,
		written: Callable = Callable(), here: MetaIndex = null) -> String:
	if looks.is_empty() and not BookletLooks.written_in(here if here != null
			else MetaIndex.of_text(text)):
		return text
	# Steps not the author's: the app has only the whole booklet's looks
	# (_read_text), and each step's own, its notes and their pictures, stay
	# as the file has them; the file byte for byte when the whole booklet's
	# are as it says. Up to 2026-11-07 someone else's file marked worked
	# lost its step notes at the first save once its page setup was read
	# (ps2review).
	if not authored and BookletLooks.booklet_wide(BookletLooks.read(text, {}, "")) \
			== BookletLooks.booklet_wide(looks):
		return text
	var parsed: LdrModel = LdrModel.parse(text, "model")
	var names: Dictionary = parsed._assembly_names()
	var main_key: String = parsed.main_key
	if not authored:
		looks = BookletLooks.with_booklet_wide(BookletLooks.read(text, names, main_key), looks)
	return BookletLooks.written_into(text, written.call() if written.is_valid() else looks,
		names, main_key)


## After an edit kept in the history: a step it took the last part off goes
## with its look, in the same undo (BookletLooks.emptied), and a sub-model it
## left no copy of with its own lights and views (Assemblies.lines_follow),
## so an undo brings them back. Called once each step of the history is made: by hand
## (Main._on_model_edited), by a session (CommandSocket), by the assistant's
## change to a selection. Not for an undo or a redo, whose step has it in
## already (Builder.settled). Parts lifted into hand are the model's where
## they stood until put down, and make no step (Builder._take_into_hand): an
## edit made while they are held follows as any other, and so does the move
## that puts them down.
func looks_follow_edit() -> void:
	if builder == null or world == null:
		return
	var step: Dictionary = builder.last_step()
	if step.is_empty() or is_same(step, builder.settled) or is_same(step, _looks_followed):
		return
	var held: Array = _held_placements()
	builder.extend_last(BookletLooks.emptied(world, step, scenery, held))
	if _held_go_with(step):
		held = _held_placements()
	_steps_follow_grafts(step)
	_steps_follow_saved(step)
	_held_follow(Assemblies.moves_in(builder, step))
	Assemblies.lines_follow(builder, step, held)
	Assemblies.out_follow(builder, step)
	_looks_followed = builder.last_step()


## After [param step], on a model whose steps are the app's own saved ones
## (BrickWorld.steps_own): each part it put down in the step of what it rests
## on, and each it moved where its step would leave it in the air after what
## it rests on now, in the same undo (AuthorSteps.follow_saved). Every other
## part keeps its step, so the booklet saved is the booklet reopened, edited
## only where the edit was.
func _steps_follow_saved(step: Dictionary) -> void:
	if not world.steps_own or builder.lattice == null:
		return
	var added: Array = []
	var moved: Array = []
	_bricks_edited(step, added, moved)
	if added.is_empty() and moved.is_empty():
		return
	builder.extend_last(AuthorSteps.follow_saved(world, builder.lattice, added, moved, scenery))


## The parts [param step] put down ([param added]) and moved ([param moved]),
## by their ids now, its groups read through: a part picked up and put down
## is moved (Builder._put_carried).
func _bricks_edited(step: Dictionary, added: Array, moved: Array) -> void:
	match str(step.get("undo", "")):
		"group":
			for inner: Variant in step.get("steps", []):
				if inner is Dictionary:
					_bricks_edited(inner, added, moved)
		"remove":
			(moved if bool(step.get("moved", false)) else added).append(
				builder._live(int(step["brick"])))
		"move":
			moved.append(builder._live(int(step["brick"])))


## After [param step] took the last model put into someone else's file with
## no steps off it: the file's parts out of the one step that model's steps
## put them in (AuthorSteps.one_step, Builder._bring_steps), in the same
## undo, so the model is the file's again and a save keeps the file as it
## was. Up to 2026-11-12 they stayed in that step, and the car, the shed put
## into it deleted, was written whole: its header and 8 comments lost, and
## AUTHORED_STEPS gained (im3check delete_undo). Not while a model put in
## stays, nor once a step past the first is made.
func _steps_follow_grafts(step: Dictionary) -> void:
	var source: SourceFile = _live_source()
	if source == null or source.authored or not AuthorSteps.any(world, scenery) \
			or Assemblies.copies_emptied(builder, step).is_empty() \
			or not _graft_roots(source).is_empty():
		return
	var back: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		if brick.step > 0:
			return
		if brick.step == 0:
			back.append({"undo": "restep", "brick": brick.id, "step": -1})
	# A copy the edit took off keeps its entry, which no write reads: the
	# shed's roof, on in its second step, is no step of the car's.
	var standing: Dictionary = AuthorSteps.paths_in(world, scenery)
	for item: Variant in _held_placements():
		var at: String = ""
		for segment: String in Assemblies.segments(world.held_path(item as LdrModel.Placement)):
			at = Assemblies.join(at, segment)
			standing[at] = true
	for path: String in world.unit_steps:
		if not standing.has(path):
			continue
		if int(world.unit_steps[path]) > 0 or int(world.unit_steps[path]) < -1:
			return
		if int(world.unit_steps[path]) == 0:
			back.append({"undo": "unitstep", "unit": path, "step": -1})
	for item: Variant in _held_placements():
		var placement: LdrModel.Placement = item
		if placement.step > 0:
			return
		if placement.step == 0:
			back.append({"undo": "heldstep", "held": placement, "step": -1})
	builder.extend_last(back.map(func(entry: Dictionary) -> Dictionary:
		return builder._apply(entry)))


## The parts not on the baseplate (awaited, _absent, and someone else's
## file's SourceFile.not_shown) in a copy [param step] took the last parts of
## off the model taken out with them, in that step, so its Undo puts them
## back ("held", [method _held_undo]): a copy deleted is gone whole. Up to
## 2026-11-11 they stayed, and a save wrote the copy still, its part on its
## way alone in it, under its name, and the pasted copy that took its place
## went by another (pccheck HA_5); landed, the part made the copy again.
## Someone else's file's stayed in the steps and, written whole, in the file.
## Whether any went.
func _held_go_with(step: Dictionary) -> bool:
	var source: SourceFile = _live_source()
	var unseen: Array = source.not_shown if source != null else []
	if world.generation() != _awaited_in \
			or (awaited.is_empty() and _absent.is_empty() and unseen.is_empty()):
		return false
	var emptied: Array = Assemblies.copies_emptied(builder, step)
	if emptied.is_empty():
		return false
	var gone: Array = []
	for pair: Array in [[awaited, "awaited"], [_absent, "absent"], [unseen, "unseen"]]:
		for placement: LdrModel.Placement in pair[0]:
			var path: String = world.held_path(placement)
			if emptied.any(func(copy: String) -> bool: return Assemblies.within(path, copy)):
				gone.append([placement, pair[1]])
	if gone.is_empty():
		return false
	builder.held_hook = _held_undo
	_held_undo({"undo": "held", "take": gone})
	builder.extend_last([{"undo": "held", "put": gone}])
	return true


## What a copy of [param parts] (Carry.gather's: copied, cut, duplicated)
## brings of the parts not on the baseplate (awaited, _absent, someone else's
## file's SourceFile.not_shown): those in each copy every part of which is
## among them, each {path: the copy it is in, part, color, at: where it
## stands in the world, step, kind: "awaited", "absent" or "unseen"}. A copy
## of some of a sub-model's parts brings only those.
func _held_carried(parts: Array) -> Array:
	var out: Array = []
	var held: Array = _held_kinds()
	if held.is_empty() or parts.is_empty():
		return out
	var given: Dictionary = {}
	for item: Dictionary in parts:
		var at: String = ""
		for segment: String in Assemblies.segments(Assemblies.path_from(str(item.get("group", "")),
				str(item.get("unit", "")))):
			at = Assemblies.join(at, segment)
			given[at] = int(given.get(at, 0)) + 1
	if given.is_empty():
		return out
	var standing: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var at: String = ""
		for segment: String in Assemblies.segments(Assemblies.path_of(brick)):
			at = Assemblies.join(at, segment)
			standing[at] = int(standing.get(at, 0)) + 1
	var whole: Array = given.keys().filter(func(path: String) -> bool:
		return int(given[path]) >= int(standing.get(path, 0)))
	for pair: Array in held:
		var placement: LdrModel.Placement = pair[0]
		var path: String = world.held_path(placement)
		if not whole.any(func(copy: String) -> bool: return Assemblies.within(path, copy)):
			continue
		out.append({"path": path, "part": placement.part_id, "color": placement.color_code,
			"at": _held_world(placement, str(pair[1])), "step": placement.step, "kind": pair[1]})
	return out


## Each of [param into] ([[one of _held_carried's, the path of the copy a
## paste put down that holds it, and how that copy was moved when the copies
## were each moved apart: a Pattern's]]) put in that copy, where its move or
## [param moved] (Carry.moved) puts it, as one of the kind it was: kept in what a save
## writes, and one on its way landing there. In the paste's step, so its
## Undo takes them out with the copy and its Redo puts them back. None into a
## model that is not the one opened (a Clear kept for its undo holds that
## one's): the pasted copy's parts on the baseplate alone, as before.
func _held_put(into: Array, moved: Transform3D) -> void:
	if into.is_empty() or world == null:
		return
	# A model put into this one holds its own (held_from), whatever this one
	# held before.
	if into.any(func(pair: Array) -> bool: return bool((pair[0] as Dictionary).get("brought", false))):
		_claim_held()
	if world.generation() != _awaited_in:
		return
	var source: SourceFile = _live_source()
	var added: Array = []
	var paths: Dictionary = world.held_paths.duplicate()
	for pair: Array in into:
		var one: Dictionary = pair[0]
		var path: String = str(pair[1])
		var kind: String = str(one["kind"])
		# A part of a model put in that the library has not got: held as
		# this model holds its own, someone else's file's in it, the app's
		# own written with it.
		if kind == "brought":
			kind = "unseen" if source != null else "absent"
			# Its file as the model put in carried it: this model's now.
			if not (one.get("files", {}) as Dictionary).is_empty():
				_held_files[str(one["part"])] = one["files"]
		if path.is_empty() or (kind == "unseen" and source == null):
			continue
		var move: Transform3D = pair[2] if pair.size() > 2 else moved
		var placement := LdrModel.Placement.new(str(one["part"]), int(one["color"]),
			_held_from_world(move * (one["at"] as Transform3D), kind), int(one["step"]))
		placement.group = Assemblies.group_of(path)
		placement.unit = path
		placement.held_key = "%s@%d" % [path, placement.get_instance_id()]
		paths[placement.held_key] = path
		added.append([placement, kind])
	if added.is_empty():
		return
	builder.held_hook = _held_undo
	_held_undo({"undo": "held", "put": added})
	builder.extend_last([{"undo": "held", "take": added},
		{"undo": "heldpaths", "paths": world.held_paths}])
	world.held_paths = paths


## The parts not on the baseplate of the model opened, each [placement, its
## kind] ([method _held_go_with]'s kinds); none for another model.
func _held_kinds() -> Array:
	var out: Array = []
	if world == null or world.generation() != _awaited_in:
		return out
	var source: SourceFile = _live_source()
	for pair: Array in [[awaited, "awaited"], [_absent, "absent"],
			[source.not_shown if source != null else [], "unseen"]]:
		for placement: LdrModel.Placement in pair[0]:
			out.append([placement, pair[1]])
	return out


## Where [param placement], of [param kind], stands in the world now: one on
## its way as it lands (awaited_at), one the catalogue lacks where a save
## writes it (held_place), lifted as the model is.
func _held_world(placement: LdrModel.Placement, kind: String) -> Transform3D:
	if kind == "awaited":
		return awaited_at(placement)
	return Transform3D(Basis.IDENTITY, _lift_now()) * held_place(placement.transform)


## The place a placement of [param kind] keeps for standing at [param at] in
## the world now: [method _held_world] undone.
func _held_from_world(at: Transform3D, kind: String) -> Transform3D:
	var lifted := Transform3D(Basis.IDENTITY, _lift_now())
	var whole: Transform3D = world.motions.moved if world.motions != null else Transform3D.IDENTITY
	if kind == "awaited":
		return lifted * whole.affine_inverse() * lifted.affine_inverse() * at
	return whole.affine_inverse() * lifted.affine_inverse() * at


## A history step's "held" ([method _held_go_with]): the parts not on the
## baseplate it names put back ("put") or taken out ("take"), each [placement,
## "awaited", "absent" or "unseen"]. Returns its reverse (Builder.held_hook).
## Someone else's file's go from its place too (SourceFile.unshown_origins),
## so its save neither steps their line nor keeps the section for them.
func _held_undo(step: Dictionary) -> Dictionary:
	var source: SourceFile = _live_source()
	for pair: Variant in step.get("take", []):
		var placement: LdrModel.Placement = (pair as Array)[0]
		match str((pair as Array)[1]):
			"awaited":
				awaited.erase(placement)
			"absent":
				_absent.erase(placement)
			"unseen":
				if source != null:
					source.not_shown.erase(placement)
					if not placement.origin.is_empty():
						source.unshown_origins.erase(placement.origin)
	var waiting: bool = false
	for pair: Variant in step.get("put", []):
		var placement: LdrModel.Placement = (pair as Array)[0]
		# One that had landed is put back as its brick (Builder "held").
		if placement.landed != 0:
			continue
		match str((pair as Array)[1]):
			"awaited":
				if not awaited.has(placement):
					awaited.append(placement)
					waiting = true
			"absent":
				if not _absent.has(placement):
					_absent.append(placement)
			"unseen":
				if source != null and not source.not_shown.has(placement):
					source.not_shown.append(placement)
					# One a paste put down was read from no line of the file.
					if not placement.origin.is_empty():
						source.unshown_origins[placement.origin] = placement
	# Put back on its way after its part came: it lands now, in this step,
	# so its reverse takes it off (Builder "held"). Up to 2026-11-12 it
	# waited for a part that had come, and was shown nowhere (pcredesign H_u2).
	if waiting:
		_land_arrived()
	return {"undo": "held", "put": step.get("take", []), "take": step.get("put", [])}


## The history step [method looks_follow_edit] last asked about.
var _looks_followed: Dictionary = {}


## What the file has that is not on the baseplate and is written back in its
## steps: parts on their way, and the parts the catalogue has not got, the
## app's own file's and someone else's (SourceFile.not_shown). This model's
## only while it is the one opened. A step edit numbers their steps with the
## rest (BrickWorld.held).
func _held_placements() -> Array:
	var out: Array = []
	if world != null and world.generation() == _awaited_in:
		out.append_array(awaited)
		out.append_array(_absent)
		var source: SourceFile = _live_source()
		if source != null:
			out.append_array(source.not_shown)
	return out


# -- a model put into this one ------------------------------------------------


## The names this model's file holds that nothing on the baseplate shows
## (BrickWorld.names_held, Assemblies.names_taken): someone else's file's
## every section and the name its model is written under, the files of every part the model carries, a part the app
## cannot show or still on its way, and what each is drawn from. A brought
## model's part named as one of these is given another name (IntoModel).
func names_held() -> Array:
	var out: Array = []
	if world == null:
		return out
	var source: SourceFile = _live_source()
	if source != null:
		for key: String in source.sections:
			out.append(key)
		# A file with no FILE line: the name its model is written under once
		# a model goes into it (SourceFile.main_file).
		if source.main_key.is_empty():
			out.append(source.main_file())
	for name: String in _files_carried().keys():
		out.append(name)
	for placement: LdrModel.Placement in _held_placements():
		out.append(placement.part_id + ".dat")
	return out


## The part files a whole write of this model carries ([method _text_into]),
## by name -> text: those of the parts made here or carried by the file, on
## the baseplate or held (CustomParts.sources_for). With [param skins] false,
## not a flexible part's skin.
func _files_carried(skins: bool = true) -> Dictionary:
	var used: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		used[brick.part_id] = true
	for placement: LdrModel.Placement in _held_placements():
		used[placement.part_id] = true
	if not skins:
		for part_id: String in used.keys():
			if CustomParts.is_skin(part_id):
				used.erase(part_id)
	return _part_files(used.keys())


## The files a whole write of this model carries for [param part_ids]: those
## of the parts made here or carried by a file (CustomParts.sources_for), and
## of one it holds that could not be built, as the file it came in had them
## ([member _held_files]): this model's own, never another's.
func _part_files(part_ids: Array) -> Dictionary:
	var out: Dictionary = CustomParts.sources_for(library, part_ids)
	if world == null or world.generation() != _awaited_in:
		return out
	for part_id: Variant in part_ids:
		if not library.parts.has(str(part_id)) and _held_files.has(str(part_id)):
			out.merge(_held_files[str(part_id)])
	return out


## This model's lists of what it holds and does not show made its own, when
## it has none yet: a model begun by New, or emptied, holds the parts of a
## model put into it that the app cannot show as an open holds its own.
## What another model's lists held is not this one's.
func _claim_held() -> void:
	if world == null or world.generation() == _awaited_in:
		return
	_awaited_in = world.generation()
	awaited.clear()
	_absent = []
	_held_files = {}


## [param text], a model's file called [param file_name], read to be put
## into this one whole (File, Import, Into this model…; the library's Put in
## this model; open_model into=true): as an open reads it, every name it
## defines free here first (IntoModel.renamed), its own model a sub-model
## named [param called] (else as it is titled), its parts the parts in hand
## (Carry.framed), each where its file has it. [param credited] ({by,
## licence, page}) says whose it is where the file does not, in its
## sub-model's header (credit_lines). With a [param job] it is a coroutine.
## {"items", "name" (its sub-model's name), "root" (its copy's path in
## hand), "units" (each copy's step in the one that places it, by path in
## hand; the whole's -1), "held" (its parts the app cannot show:
## [{path, part, color, at, step, kind}], put in with it, Builder
## .held_put), "lines" (each sub-model's own lines, its header's author and
## licence among them), "frames" (where each copy's lines' frame stands),
## "looks" (its steps' booklet looks), "files" (each section's file name),
## "parts", "steps", "motions" (how many of its own model's motions its
## sub-model keeps), "missing" (part -> how many the library has not got),
## "unshown" (part -> how many it cannot show), "renamed" (each name given
## another), "steps_saved" (its steps are the app's own saved ones, still no
## one's: LdrModel.steps_are_saved), "error"}.
func held_from(text: String, file_name: String, job: Working.Job = null,
		called: String = "", credited: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"items": [], "name": "", "root": "", "units": {}, "held": [],
		"lines": {}, "frames": {}, "looks": {}, "files": {}, "parts": 0, "steps": 0,
		"missing": {}, "unshown": {}, "renamed": {}, "error": ""}
	if world == null or library == null:
		out["error"] = "no model is open"
		return out
	var carried: Dictionary = {}
	var files_here: Dictionary = _files_carried()
	for name: String in files_here:
		carried[LdrModel._key(name)] = _plain_section(str(files_here[name]))
	var shares: Callable = func(name: String, content: String) -> bool:
		return carried.get(LdrModel._key(name), null) == _plain_section(content)
	# A part made in the app it carries as other text than the library's of
	# its name comes in under a name of its own (CustomParts.own_names), as an
	# open's does, before its sections are named apart from the model's: up
	# to then IntoModel took it for a sub-model of the same name as one here
	# and called it "<id>_2", another name each time.
	if text.findn("FILE bw-") >= 0:
		text = CustomParts.own_names(library, text, LdrModel.parse(text, file_name), file_name)["text"]
	var named: Dictionary = IntoModel.renamed(text, file_name, Assemblies.names_in(world),
		called, shares)
	if not str(named["error"]).is_empty():
		out["error"] = named["error"]
		return out
	var model: LdrModel = LdrModel.parse(str(named["text"]), str(named["file"]))
	if model == null or model.main == null:
		out["error"] = "that is not an LDraw file"
		return out
	# And one its sections' names gave it (a FILE line not found above).
	model = CustomParts.own_names(library, str(named["text"]), model, str(named["file"]))["model"]
	# The parts it carries join the library first, as an open's do; but one
	# the library has already is drawn as the model open draws it, never by
	# the file put into it (as a paste: Carry.from_ldraw).
	var took: Array = []
	if job != null:
		await CustomParts.take_into(took, library, model, job, false)
	else:
		CustomParts.take_into(took, library, model, null, false)
	var flattened: Array = model.flatten(library.parts)
	# The steps it carries, as an open keeps them (LdrModel.steps_are_kept):
	# an author's, and the app's own saved ones. Up to sk2fix2 only an
	# author's were: the station, which opens in its saved steps, put into a
	# model whole had all 535 of its parts planned afresh (sk2review NOTE 6,
	# a sibling stepkeep2's switch to steps_are_kept missed).
	var authored: bool = model.steps_are_kept()
	_as_placed(flattened, library, authored)
	var missing: Dictionary = {}
	var waiting: Dictionary = {}
	for item: Variant in flattened:
		var placement: LdrModel.Placement = item
		if not library.parts.has(placement.part_id):
			missing[placement.part_id] = int(missing.get(placement.part_id, 0)) + 1
		elif not library.is_resident(placement.part_id):
			waiting[placement.part_id] = true
	if flattened.is_empty():
		out["error"] = "it has no parts"
		return out
	if missing.size() > 0 and flattened.all(func(p: LdrModel.Placement) -> bool:
			return missing.has(p.part_id)):
		out["error"] = "none of the %d parts in it are in the library (%s)" % [
			missing.size(), named_counts(missing)]
		return out
	# Carry frames the hand by every part's box: what is on its way is
	# waited for, as a big open waits.
	if not waiting.is_empty():
		await _await_geometry(waiting, job if job != null else Working.Job.new())
	var def: String = str(named["def"])
	var root: String = def + "#1"
	var placed: Array = []
	var held: Array = []
	var unshown: Dictionary = {}
	var own_steps: Dictionary = {}
	for item: Variant in flattened:
		var placement: LdrModel.Placement = item
		var inner: String = Assemblies.path_from(placement.group, placement.unit)
		var path: String = root if inner.is_empty() else Assemblies.join(root, inner)
		if inner.is_empty() and placement.step >= 0:
			own_steps[placement.step] = true
		if library.parts.has(placement.part_id) and library.mesh_for(placement.part_id) != null:
			placed.append({"part": placement.part_id, "color": placement.color_code,
				"at": placement.transform, "group": Assemblies.group_of(path), "unit": path,
				"step": placement.step})
			continue
		# Kept, in its sub-model and step, where its file has it: written
		# whole, someone else's, or on its way (ModelStore._held_put).
		held.append({"path": path, "part": placement.part_id, "color": placement.color_code,
			"at": placement.transform, "step": placement.step,
			"kind": "awaited" if library.parts.has(placement.part_id) else "brought",
			"brought": true, "files": (took[0]["files"] as Dictionary).get(placement.part_id, {})})
		unshown[placement.part_id] = int(unshown.get(placement.part_id, 0)) + 1
	if placed.is_empty():
		out["error"] = "none of its parts could be drawn"
		return out
	# Each copy's step in the one that places it; none where its author gave
	# none (Builder._bring_steps puts it in its parent's first where the
	# model it goes into has steps).
	var units: Dictionary = {root: -1}
	for unit: String in model.unit_steps:
		var step: int = int(model.unit_steps[unit]) if authored else -1
		units[Assemblies.join(root, unit)] = step
		if not unit.contains("/") and step >= 0:
			own_steps[step] = true
	Language.keep_name(def)
	var defs: Dictionary = named["defs"]
	for kind: Variant in defs.values():
		Language.keep_name(str(kind))
	# Each sub-model's own lines, its header's author and licence among them
	# (LdrModel.section_lines); its own model's lights and whose it is, its
	# sub-model's here.
	var lines: Dictionary = Assemblies.lines_of(model)
	var own := PackedStringArray()
	var credit: PackedStringArray = _main_credit(str(named["text"]), model)
	if credit.is_empty():
		credit = credit_lines(credited)
	own.append_array(credit)
	own.append_array(model.light_lines)
	# And its views and motions, its sub-model's own here as its lights are:
	# a view one of the sub-model's, a motion kept in it as its file has it,
	# played where it is the model (held_words says so). Up to 2026-11-12
	# they were left out without a word (im3check: the observatory's 4
	# motions went). And its program (HubProgram), kept in its sub-model and
	# not run: the model it went into runs its own.
	var motions: int = 0
	for line: MetaIndex.Line in MetaIndex.of_text(str(named["text"])).own(["VIEW", "MOTION*",
			"PROGRAM"]):
		own.append(line.raw)
		motions += 1 if line.word == "MOTION" else 0
	# And the notes in its head ("0 // ..."), its sub-model's here, written
	# under its name. What it has that nothing here can keep is said
	# (ModelBar.held_words): up to 2026-11-14 all three went without a word.
	var head: Dictionary = _own_head(str(named["text"]), model, authored)
	own.append_array(head["notes"])
	if not own.is_empty():
		lines[def] = own
	# Each of its sub-models whose header names no one is its model's
	# author's: written under their name, not this model's.
	if not credit.is_empty():
		for kind: Variant in defs:
			var sub: String = str(defs[kind])
			if str(kind).is_empty() or sub == def:
				continue
			var had: PackedStringArray = lines.get(sub, PackedStringArray())
			if not Array(had).any(func(line: String) -> bool:
					return line.to_upper().begins_with("0 AUTHOR:")):
				lines[sub] = credit + had
	# Where each copy's lines' frame stands, in hand as its file has it.
	var frames: Dictionary = {}
	for unit: String in model.unit_frames:
		frames[Assemblies.join(root, unit)] = model.unit_frames[unit]
	# A copy built in its parent's steps: the section building it's
	# (LdrModel.unit_kept).
	for unit: String in model.unit_kept:
		frames[Assemblies.join(root, unit)] = (model.unit_kept[unit] as Dictionary)["frame"]
	frames[root] = Transform3D.IDENTITY
	# The booklet looks of its steps, its own model's as its sub-model's
	# here; the whole booklet's (its pages, its guides) are this model's.
	var looks: Dictionary = {}
	if authored:
		var read: Dictionary = BookletLooks.read(str(named["text"]), model._assembly_names(),
			model.main_key)
		for key: String in read:
			if key == BookletLooks.DATA:
				looks[key] = read[key]
				continue
			if key == BookletLooks.BOOKLET:
				continue
			var kind: String = key.get_slice("|", 0)
			var rest: String = key.substr(kind.length())
			if kind.is_empty():
				if not rest.substr(1).is_valid_int():
					continue
				kind = def
			looks[kind + rest] = read[key]
	# Each section's file name, a whole write's again.
	var files: Dictionary = model.file_names()
	if files.has(""):
		files[def] = files[""]
		files.erase("")
	var renamed: Dictionary = {}
	for kind: Variant in defs:
		if not str(kind).is_empty() and str(defs[kind]) != str(kind):
			renamed[kind] = defs[kind]
	for key: Variant in named["files"]:
		renamed[key] = named["files"][key]
	# Into someone else's file nobody gave steps: given steps, it would be
	# written afresh, its own lines lost (Builder._bring_steps).
	var source: SourceFile = _live_source()
	out.merge({"items": Carry.framed(placed, library), "name": def, "root": root,
		"units": units, "held": held, "lines": lines, "frames": frames, "looks": looks,
		"files": files, "parts": placed.size() + held.size(), "steps": own_steps.size(),
		"motions": motions, "bfc": head["bfc"], "rotsteps": head["rotsteps"],
		"missing": missing, "unshown": unshown, "renamed": renamed,
		"host_flat": source != null and not source.authored,
		"steps_saved": model.steps_are_saved()}, true)
	return out


## A section's text compared as content: its lines, no FILE, NOFILE or
## blank ones, without their ends.
static func _plain_section(text: String) -> String:
	var out := PackedStringArray()
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		var line: String = raw.strip_edges()
		var word: String = LdrModel.section_word(line)
		if line.is_empty() or word == "FILE" or word == "NOFILE":
			continue
		out.append(line)
	return "\n".join(out)


## What [param text]'s own model (its first section, [param model]'s main)
## has of its own besides its parts and the app's lines: {"notes": the
## comments in its head ("0 // ..."), as the file has them, kept as its
## sub-model's here; "bfc": how many BFC lines it has, which say how the faces
## of the file they head are wound, and a model's section here heads no file
## (none the app writes whole has one); "rotsteps": how many ROTSTEP lines
## turn the view after one of its steps, where [param authored] is not: its
## steps are worked out here, as they are when it is opened alone, so there
## is no step of its for them to stay with (an author's go with its steps'
## looks, BookletLooks)}.
static func _own_head(text: String, model: LdrModel, authored: bool) -> Dictionary:
	var out: Dictionary = {"notes": PackedStringArray(), "bfc": 0, "rotsteps": 0}
	var notes := PackedStringArray()
	var span: Vector2i = model.main.span if model.main != null else Vector2i(0, 0)
	var lines: PackedStringArray = text.split("\n")
	var in_head: bool = true
	for n: int in range(span.x + 1, mini(span.y, lines.size())):
		var line: String = lines[n].strip_edges()
		var words: PackedStringArray = LdrModel._fields(line)
		if words.size() < 2 or words[0] != "0":
			in_head = in_head and not LdrModel.is_placing(line)
			continue
		var word: String = words[1].to_upper()
		if word == "STEP" or word == "ROTSTEP":
			in_head = false
			if word == "ROTSTEP" and not authored:
				out["rotsteps"] = int(out["rotsteps"]) + 1
		elif word == "BFC":
			out["bfc"] = int(out["bfc"]) + 1
		elif in_head and words[1].begins_with("//"):
			notes.append(lines[n].trim_suffix("\r"))
	out["notes"] = notes
	return out


## Whose [param model]'s own model is and on what terms, as its header says
## ("0 Author:", "0 !LICENSE"): none when it is the app's.
static func _main_credit(text: String, model: LdrModel) -> PackedStringArray:
	var out := PackedStringArray()
	var span: Vector2i = model.main.span if model.main != null else Vector2i(0, 0)
	var lines: PackedStringArray = text.split("\n")
	for n: int in range(span.x, mini(span.y, lines.size())):
		var line: String = lines[n].strip_edges()
		if LdrModel.is_placing(line) or SourceFile._is_step(line):
			break
		var words: PackedStringArray = LdrModel._fields(line)
		if words.size() < 2 or words[0] != "0":
			continue
		var word: String = words[1].to_upper()
		if word == "AUTHOR:" or word == "!LICENSE":
			out.append(" ".join(words))
	for line: String in out:
		if line.to_upper().begins_with("0 AUTHOR:") and line.substr(9).strip_edges() == "Brickworks":
			return PackedStringArray()
	return out


## [param credited] ({by, licence, page}: ModelLibrary.credit_of,
## SharedModels.credit_of) as LDraw's header says it: "0 Author: <by>",
## "0 !LICENSE Licensed under <licence> : see <page>". None without a name.
static func credit_lines(credited: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var by: String = str(credited.get("by", "")).strip_edges()
	if by.is_empty():
		return out
	out.append("0 Author: " + by)
	var licence: String = str(credited.get("licence", "")).strip_edges()
	var page: String = str(credited.get("page", "")).strip_edges()
	if not licence.is_empty():
		out.append("0 !LICENSE Licensed under %s%s" % [licence,
			" : see " + page if not page.is_empty() else ""])
	return out


## After an edit that moved parts ([param moves]: brick id -> how it moved,
## Assemblies.moves_in; Builder's put-down of a move): each part the model
## holds and does not show moved with its copy where every part of that
## copy on the baseplate moved alike, in the same step, so its Undo puts it
## back. A copy only some of whose parts moved, or not alike, is the same
## sub-model changed: the part stays. Up to 2026-11-12 it stayed whatever
## moved, and a save wrote it where its copy had been (im2review moved).
func _held_follow(moves: Dictionary) -> void:
	if moves.is_empty() or world == null:
		return
	var kinds: Array = _held_kinds()
	if kinds.is_empty():
		return
	var how: Dictionary = {}     ## a copy's path -> its parts' one move, or null
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var at: String = ""
		for segment: String in Assemblies.segments(Assemblies.path_of(brick)):
			at = Assemblies.join(at, segment)
			var moved: Variant = moves.get(brick.id)
			if moved == null:
				how[at] = null
			elif not how.has(at):
				how[at] = moved
			elif how[at] != null and not (how[at] as Transform3D).is_equal_approx(moved):
				how[at] = null
	var changes: Array = []
	for pair: Array in kinds:
		var placement: LdrModel.Placement = pair[0]
		var path: String = world.held_path(placement)
		var moved: Variant = null
		while not path.is_empty():
			if how.has(path):
				moved = how[path]
				break
			path = Assemblies.parent_of(path)
		if moved == null:
			continue
		var kind: String = pair[1]
		var now: Transform3D = _held_from_world((moved as Transform3D) * _held_world(placement, kind),
			kind)
		changes.append([placement, now])
	if changes.is_empty():
		return
	builder.extend_last([builder._apply({"undo": "heldmoved", "moves": changes})])


## [param text], written whole, under [param header] (SourceFile.header)
## in place of its own author line.
static func _with_header(text: String, header: PackedStringArray, authored: bool,
		ours: Dictionary = {}) -> String:
	var at: int = text.find("\n0 Author: Brickworks\n")
	if at < 0:
		return text
	var lines: PackedStringArray = header.duplicate()
	if not authored:
		lines.append(LdrModel.WORKED_META)
	var rest: String = text.substr(at + "\n0 Author: Brickworks\n".length())
	# Each sub-model under the author's name too: the model is still theirs.
	# A file that names no author is given none, in any sub-model: headed
	# "0 Author: Brickworks", it opened again as the app's own, and its parts
	# a fraction off their studs were offered to be moved (looseask review F2).
	# But a sub-model the file itself heads so ([param ours],
	# SourceFile.headed_ours) keeps its line, as the file has it.
	var author: String = ""
	for line: String in header:
		if line.begins_with("0 Author:"):
			author = line
			break
	var written := PackedStringArray()
	var section: String = ""
	for line: String in rest.split("\n"):
		if line.begins_with("0 FILE "):
			section = line.substr(7).strip_edges().to_lower()
		elif line == "0 Author: Brickworks" and not ours.has(section):
			if author.is_empty():
				continue
			line = author
		written.append(line)
	rest = "\n".join(written)
	var head: String = ""
	for line: String in lines:
		head += line + "\n"
	return text.substr(0, at + 1) + head + rest


## [param text] with the set it came from on a line under the model's title
## (LdrModel.into_main), and any it had taken out: after an .mpd's first
## line, its 0 FILE, it stood above the title, as the app's other lines did;
## and a file's own, left where it was, went below the lines the next save
## put in above it, so no two saves were the same (copyfaults).
static func with_set(text: String, number: String) -> String:
	if number.is_empty():
		return text
	return MetaIndex.written(text, [MetaIndex.family(["FROM_SET"],
		PackedStringArray([SET_META + number]))])


## The real set a model's text is, or empty: its own line, else the
## LDraw model repository's header ("0 !LDRAW_ORG Model", "0 Name: 10182 -
## Main Model.ldr"), read from the head of the file only.
static func set_in(text: String) -> String:
	return set_from(MetaIndex.of_text(text), text)


## [method set_in] with the model's own lines read once (MetaIndex).
static func set_from(metas: MetaIndex, text: String) -> String:
	var kept: Variant = metas.first_read("FROM_SET", _set_read)
	if kept != null:
		return str(kept)
	return _set_said(text)


static func _set_read(said: String) -> Variant:
	return said if RegEx.create_from_string("^[0-9A-Za-z-]{1,20}$").search(said) != null else null


## The set the head of [param text] says it is, as the LDraw model
## repository's files say it, or "".
static func _set_said(text: String) -> String:
	var head: String = text.left(4000)
	if not RegEx.create_from_string("(?m)^0 !LDRAW_ORG (Unofficial_)?Model\\b").search(head):
		return ""
	var named: RegExMatch = RegEx.create_from_string(
		"(?m)^0 Name:\\s*([0-9]{3,7}(-[0-9]+)?)").search(head)
	return named.get_string(1) if named != null else "set"


## [method to_text] with the build order, for a save or an export: on a big
## model the order is worked out a slice at a time (Instructions.plan_paced)
## with [param job] counting it, and the page goes on drawing.
##
## Worked out in one go, it held a browser for seconds on Orthanc: "when I
## clicked 'Save and then new' it seemingly froze the app" (the owner,
## 2026-10-13). "" when the job was cancelled.
##
## Of the model [param model] ([method model_now]) the press was made on, its
## own when not given: "" with [member refused] saying so when another is on
## the baseplate by the time it would be written ([method _another_opened]).
##
## A big model's text is made from a snapshot of it on a worker ([method
## _snapshot_text]): made in one go, Orthanc's first Save held a frame for
## 1.5 s (siorev5 F5).
func to_text_paced(title: String, job: Working.Job, model: int = -1) -> String:
	return await _text_paced(title, job, model, MADE_TEXT)


## [method to_text_paced]'s text in [param form] ([method _snapshot_text]);
## [param kept_apart]: for the app's own models ([method _metas_asked]).
func _text_paced(title: String, job: Working.Job, model: int, form: int,
		kept_apart: bool = false) -> String:
	var mine: int = model_now() if model < 0 else model
	if _another_opened(mine):
		return ""
	var still: Callable = func() -> bool: return not job.cancelled and model_now() == mine
	if not _snapshots():
		if not paces():
			return _made_now(title, form, {}, kept_apart)
	elif AuthorSteps.any(world, scenery) or world.library == null:
		# Its own steps, or none worked out: made whole on a worker.
		var got: Dictionary = await _snapshot_text(title, true, Callable(), FramePace.light(),
			still, "", form, false, kept_apart)
		return "" if got.is_empty() or _another_opened(mine) or job.cancelled else str(got["text"])
	elif _live_source() != null:
		# Someone else's file, written back as it was with what changed
		# where it can be (paces' own test, made on the worker, not here): only
		# a model it cannot be written into has its order worked out.
		var got: Dictionary = await _snapshot_text(title, true, Callable(), FramePace.light(),
			still, "", form, true, kept_apart)
		if got.is_empty() or _another_opened(mine) or job.cancelled:
			return ""
		if got.has("text"):
			return str(got["text"])
	# Another model opened or begun while the order is worked out stops the
	# work at its next slice: each slice after an await read bricks of the
	# world as it is then, gone, and every one of them was a script error
	# (wholetext2_probe paced_during open).
	var stop: Callable = func() -> void: job.cancel()
	world.cleared.connect(stop)
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(
		world, world.library, scenery, {}, job)
	world.cleared.disconnect(stop)
	# Asked first, so the words say it when that is why the work stopped.
	if _another_opened(mine) or job.cancelled or steps.is_empty():
		return ""
	job.say("Writing %s parts…" % Working.comma(world.brick_count() - scenery.size()))
	job.count(0, 0)
	await job.next()
	if _another_opened(mine):
		return ""
	# The order's numbers as the model is at the snapshot's moment, on this
	# thread: the plan's steps hold the world's own bricks.
	var numbers: Callable = func() -> Dictionary:
		return AuthorSteps.numbers_of(world, steps, scenery, AuthorSteps.in_place_plan(world, steps))
	if not _snapshots():
		return _made_now(title, form, numbers.call(), kept_apart)
	var got: Dictionary = await _snapshot_text(title, true, numbers, FramePace.light(), still, "", form,
		false, kept_apart)
	return "" if got.is_empty() or _another_opened(mine) or job.cancelled else str(got["text"])


## [method _text_paced]'s text made now, in one go.
func _made_now(title_now: String, form: int, worked: Dictionary, kept_apart: bool = false) -> String:
	var text: String = to_text(title_now, true, worked, kept_apart)
	if form == MADE_IDENTITY:
		return _with_identity(text)
	if form == MADE_SAVED:
		return _with_bom(_saving(title_now, true, text))
	return text


## Which model is on the baseplate: another once one is opened over it or a
## new one begun, each of which clears the world (BrickWorld.generation). A
## save takes it at the press and writes nothing once it is another.
func model_now() -> int:
	return world.generation()


## The file this model was opened from or saved to ("" for none): never a
## name taken from it (NameQuestion). Read only.
func known_path() -> String:
	return _known_path


## The model on the baseplate as it is now: which one ([method model_now])
## and how far it is edited. Any edit, an undo or a redo, a session's or a
## Together peer's change ([member BrickWorld.outside]) or another model
## opened moves it; the open's own follow-ups ([method as_opened]: a part on
## its way landing, the floor laid) do not. Cheap enough to ask every frame.
func edition() -> Array:
	var depth: int = builder.history_depth() if builder != null else 0
	return [world.generation(), world.revision - _opened_moves, world.outside, depth,
		builder.last_step() if depth > 0 else null]


## A question for a long draw or export of the model (Instructions' booklet,
## a render, a picture, a 3D file), asked as it goes: whether the model on
## the baseplate is still the one it began on, unedited since this was
## called. Instructions drew one model's steps under another's name when a
## model was opened while it drew (tworev3 plainswitch).
func still_as_now() -> Callable:
	var began: Array = edition()
	return func() -> bool:
		var now: Array = edition()
		return now.slice(0, -1) == began.slice(0, -1) and is_same(now[-1], began[-1])


## What a save, an export or a share says when another model was put on the
## baseplate while it was being written: nothing was written.
const ANOTHER_OPENED := "Not saved: another model was opened"


## Whether the model on the baseplate is no longer [param model] ([method
## model_now]), saying so in [member refused]. A Save of 10030-1 that waited
## on a worker wrote the model opened meanwhile under 10030-1's name, in the
## app and over the person's file on disk (wholereview2 F1); Export's write
## did so at the base too, in the frames its bar was shown in.
func _another_opened(model: int) -> bool:
	if model_now() == model:
		return false
	refused = ANOTHER_OPENED
	return true


## A model this big has its build order worked out a slice at a time when
## it is saved or exported; a smaller one in one go, as before.
const PACED_FROM := 300


## Whether this model's build order is worked out a slice at a time.
func paces() -> bool:
	return not AuthorSteps.any(world, scenery) and world.library != null \
		and world.brick_count() - scenery.size() >= PACED_FROM \
		and _source_text(title) == null


## Whether writing this model (a save, an export, a share) is said on the
## bar before it begins, and so made apart from the frame: one paced or made
## on a worker, and one this big however it is written.
## A model with its author's steps is written in one go, and the Wizard's
## Tower's 10,105 parts held a frame for 0.4 to 0.9 s with nothing said once
## it had them (9d7c5ba3, command_probe). At a thousand parts that is 26 to
## 46 ms here, and a browser drawing in software takes several times longer.
func says_writing() -> bool:
	# The size first: paces() writes someone else's file to find out. And a
	# model whose text is made on a worker from a snapshot ([method
	# _snapshots]): 10194-1's 1,073 parts, its own steps, were Save's frame
	# of a second in one go (savecopy3_probe at load 49).
	return (world.library != null and world.brick_count() - scenery.size() >= SAID_WRITING_FROM) \
		or _snapshots() or paces()


const SAID_WRITING_FROM := 2000


## The model's text with its build order, for an export or a share: on a
## big model worked out a slice at a time, the status bar saying
## [param doing] and counting, with Cancel ([method to_text_paced]). ""
## when it was cancelled, or when another model than [param model] (the one
## the press was made on, [method model_now]; now's when not given) is on the
## baseplate by then, [member refused] saying so.
func text_for_file(title: String, doing: String, model: int = -1) -> String:
	var mine: int = model_now() if model < 0 else model
	if _another_opened(mine):
		return ""
	if not says_writing():
		return to_text(title, true)
	var job: Working.Job = Working.begin(doing, 0, true)
	await job.shown()
	var text: String = await to_text_paced(title, job, mine)
	job.end()
	return "" if _another_opened(mine) or job.cancelled else text


## [method save_as], its build order worked out a slice at a time
## ([method to_text_paced]). False when it was not saved, cancelled too, and
## when another model than [param model] (the one the press was made on,
## [method model_now]; now's when not given) is on the baseplate by the time
## it would be written, [member refused] saying so: written, it was that
## model under this one's name, and the store's name was set to this one's.
func save_as_paced(name: String, job: Working.Job, over: bool = false, model: int = -1,
		to: String = "") -> bool:
	# No autosave written while it is made (Written.saving): one that landed
	# in the middle wrote the model under the name it had, between the file
	# before and the one after (autosave_bytes, edit then Save).
	_written.lock.lock()
	_written.saving += 1
	_written.lock.unlock()
	var saved: bool = await _save_as_paced(name, job, over, model, to)
	_written.lock.lock()
	_written.saving -= 1
	_written.lock.unlock()
	return saved


func _save_as_paced(name: String, job: Working.Job, over: bool, model: int, to: String = "") -> bool:
	var mine: int = model_now() if model < 0 else model
	if _safe_name(name).is_empty():
		return false
	var path: String = to if not to.is_empty() else saved_path(name)
	if _saved_over_another(path, name, over) or _saved_over_elsewhere(path, name):
		return false
	if _another_opened(mine):
		return false
	var was: Array = [title, _known_path]
	# Unedited: its file's text, written in this frame, with no order
	# worked out over frames.
	var moment: Array = _moment()
	var ok: bool = false
	# What it writes over, as known when it writes.
	var replaced: String = ""
	if _kept_now(path, name):
		replaced = _replacing(path)
		ok = _store_bytes(path, _kept_bytes, true, "", true, over)
	else:
		# What Save writes, made from a snapshot on a worker when big: the
		# frame that wrote it whole held Orthanc's first Save 1.5 s. Another
		# window's save landing meanwhile is found by the write's gate, in the
		# frame it writes (_gate_write), not by the look before.
		var text: String = await _text_paced(name, job, mine, MADE_SAVED, path.begins_with(SAVE_DIR))
		if _another_opened(mine) or text.is_empty() or job.cancelled:
			return false
		replaced = _replacing(path)
		ok = _write_made(path, name, text, true, true, over)
	if ok:
		title = name
		binding.name = name
		example = false
		_views_kept = world.saved_views
		_lights_kept = world.scene_lights
		_program_kept = world.program
		# Kept as the moment it was made from: changed while its order was
		# worked out, the next save works it out again (_kept_now).
		_keep_stored(path.get_base_dir(), name, moment)
		_saved_beside(replaced)
		_autosave_follows(was)
		_say_saved(name, str(was[1]).is_empty())
		return true
	return false


## [param placements] ([method _in_file_order]'s) with the parts of each
## section written from a copy not standing upright ([param instances]'
## "master"s, Assemblies.file_frames) bottom to top in that copy's frame, as
## the section stands, each in a place one of them had: a sub-model is built
## the same whichever of its copies it is written from. By the window's
## heights, a wing whose first copy was placed upside down ("1 16 0 0 0 1 0
## 0 0 -1 0 0 0 1") was listed top first, its plate after its bricks, and
## the app's own file saved unedited was not the file (mirrorreview F4).
## Upright, turned on the ground or mirrored, a section's heights are the
## window's less one number, and nothing moves.
static func _in_own_heights(placements: Array, instances: Dictionary,
		unit_steps: Dictionary) -> Array:
	var frames: Dictionary = {}
	for path: String in instances:
		var entry: Dictionary = instances[path]
		var frame: Transform3D = entry["frame"]
		if bool(entry.get("master", false)) \
				and not (frame.basis.y.normalized()).is_equal_approx(Vector3.UP):
			frames[path] = frame.affine_inverse()
	if frames.is_empty():
		return placements
	var slots: Dictionary = {}
	for n: int in placements.size():
		var home: String = LdrModel._home_in((placements[n] as LdrModel.Placement).unit, unit_steps)
		if frames.has(home):
			(slots.get_or_add(home, []) as Array).append(n)
	var ordered: Array = placements.duplicate()
	for home: String in slots:
		var at: Array = slots[home]
		var keys: Array = []
		for n: int in at:
			var placement: LdrModel.Placement = placements[n]
			var own: Transform3D = (frames[home] as Transform3D) * placement.transform
			keys.append([placement.step, roundi(own.origin.y * 1000.0), n])
		keys.sort()
		for k: int in keys.size():
			ordered[int(at[k])] = placements[int((keys[k] as Array)[2])]
	return ordered


## [param placements] in the order a file lists them: by step, then height,
## group, part, across, along and colour. Heights a hair apart are one
## height: rounded to a thousandth of an LDU, finer than any part sits.
static func _in_file_order(placements: Array) -> Array:
	var keys: Array = []
	keys.resize(placements.size())
	for n: int in placements.size():
		var placement: LdrModel.Placement = placements[n]
		var at: Vector3 = placement.transform.origin
		# And two of a part in one place turned two ways by how each is
		# turned, not by which the world held first: two copies of a model
		# built in another order (Together) wrote them the other way round.
		var turn: Basis = placement.transform.basis
		keys[n] = [placement.step, roundi(at.y * 1000.0), placement.group,
			placement.part_id, roundi(at.x * 1000.0), roundi(at.z * 1000.0),
			placement.color_code, _turn_key(turn.x), _turn_key(turn.y), _turn_key(turn.z), n]
	keys.sort()
	var ordered: Array = []
	ordered.resize(keys.size())
	for n: int in keys.size():
		ordered[n] = placements[int((keys[n] as Array)[10])]
	return ordered


## [param bricks] in an order of what each is and where, whatever order
## they were put down in ([method _in_file_order]'s, for bricks).
static func _in_brick_order(bricks: Array) -> Array:
	var keys: Array = []
	keys.resize(bricks.size())
	for n: int in bricks.size():
		var brick: BrickWorld.Brick = bricks[n]
		var at: Vector3 = brick.transform.origin
		var turn: Basis = brick.transform.basis
		keys[n] = [brick.step, brick.unit, brick.group, brick.part_id, roundi(at.y * 1000.0),
			roundi(at.x * 1000.0), roundi(at.z * 1000.0), brick.color_code, _turn_key(turn.x),
			_turn_key(turn.y), _turn_key(turn.z), n]
	keys.sort()
	var ordered: Array = []
	ordered.resize(keys.size())
	for n: int in keys.size():
		ordered[n] = bricks[int((keys[n] as Array)[11])]
	return ordered


## A column of a part's turn as one number, to the thousandth.
static func _turn_key(column: Vector3) -> int:
	return ((roundi(column.x * 1000.0) + 1001) * 2003 + roundi(column.y * 1000.0) + 1001) * 2003 \
		+ roundi(column.z * 1000.0) + 1001


## [param text] saying its steps are its author's, under the model's own
## header (after its Author line), where LdrModel looks for it; with no
## Author line in the model's own section, under its title (LdrModel
## .into_main), not after an .mpd's 0 FILE nor in a sub-model's header.
static func with_authored_steps(text: String) -> String:
	var span: Vector2i = LdrModel.main_span(text)
	var at: int = text.find("\n0 Author: ", maxi(span.x - 1, 0))
	if at < 0 or at >= span.y:
		return LdrModel.into_main(text, PackedStringArray([LdrModel.AUTHORED_META]))
	var cut: int = text.find("\n", at + 1)
	return LdrModel.lines_at(text, text.length() if cut < 0 else cut + 1,
		PackedStringArray([LdrModel.AUTHORED_META]))


## Each minifigure in the model, by its group, and the frame it stands
## in: so a figure goes out as a sub-model of its own, standing at its
## origin and placed where it stands, the way real sets' files keep them.
func figure_frames(from: BrickWorld = null) -> Dictionary:
	var members: Dictionary = {}
	for brick: BrickWorld.Brick in (from if from != null else world).bricks():
		if brick.group.is_empty() or scenery.has(brick.id):
			continue
		if not members.has(brick.group):
			members[brick.group] = []
		(members[brick.group] as Array).append(brick)
	var frames: Dictionary = {}
	for group: String in members:
		if Minifig.is_figure(members[group], library):
			var frame: Variant = Minifig.frame_of(members[group], library)
			if frame != null:
				frames[group] = frame
	return frames


## Send the model to the person as a file.
##
## On desktop this is a write. In a browser a page cannot write to disk,
## so the bytes are handed to the browser as a download instead — the
## same model either way, by two entirely different mechanisms.
func export_to(path: String, title: String = "Model") -> bool:
	return _export_text(path, to_text(title, true))


## [method export_to] from a person's press: a big model's build order
## worked out a slice at a time, said and counted ([method text_for_file]).
## False when it was cancelled or not written, and when another model than
## [param model] (the press's, [method model_now]) is on the baseplate by then
## ([method text_for_file]): the file the person chose is left as it was.
## [param known]: the file is the model's on the person's computer, which each
## Save writes again ([member ModelBar.disk]), written only while it holds
## what that binding knew ([method _export_text]).
func export_paced(path: String, title: String = "Model", model: int = -1,
		known: FileBinding = null) -> bool:
	var mine: int = model_now() if model < 0 else model
	var text: String = await text_for_file(title, "Exporting %s…" % path.get_file(), mine)
	return not text.is_empty() and not _another_opened(mine) and _export_text(path, text, known)


## Through the gate too ([WriteGate]). The file on the person's computer the
## model is saved to ([member ModelBar.disk], [param known]), which every Save
## writes again, only while it holds what that binding knew: the bytes there
## when the person chose it in the save dialog, then what this model last
## wrote there. Written with no check, a change another program (LDCad, an
## editor, a sync tool) made to it between two Saves was written over in
## silence (gaterev G3); checked against a table the model lost at a Clear and
## its undo, the same (bindrev F1). Any other: a file the person chose in a
## dialog that asked about one there, or a name nothing has: whatever it holds.
func _export_text(path: String, text: String, known: FileBinding = null) -> bool:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(
			text.to_utf8_buffer(), path.get_file(), "text/plain")
		return true
	var bytes: PackedByteArray = text.to_utf8_buffer()
	var result: int = WriteGate.write(path, bytes, WriteGate.ANY) if known == null \
		else (known.write(bytes) if known.path == path else WriteGate.write(path, bytes, WriteGate.NONE))
	if result != WriteGate.WRITTEN:
		refused = ("%s changed on this computer since this window last wrote it: not written over. "
			% path.get_file() + "Save as to write it again.") if result in [WriteGate.CHANGED_ELSEWHERE,
			WriteGate.TAKEN] else "could not write %s" % path
		push_error(refused)
		return false
	return true


func _write(path: String, title: String, with_steps: bool = false,
		written: String = "", keep: bool = false, binds: bool = true, over: bool = false,
		kept_apart: bool = false) -> bool:
	if read_only:
		return false
	# A newer build is live: this tab stores nothing outside its own session
	# until it reloads (NewerBuild), so a save there is refused, saying why.
	if not NewerBuild.may_write(path):
		refused = NewerBuild.REFUSAL
		return false
	return _write_made(path, title, _saving(title, with_steps, written, kept_apart), keep, binds, over)


## [method _write] of [param text], what Save writes of the model
## ([method _saving]) made already.
func _write_made(path: String, title: String, text: String, keep: bool = false, binds: bool = true,
		over: bool = false) -> bool:
	if read_only:
		return false
	if not NewerBuild.may_write(path):
		refused = NewerBuild.REFUSAL
		return false
	# Never a model of no parts over a file that has some, unless the person
	# emptied the baseplate ([member emptied]). The autosave fires on its
	# own a few seconds after any change, so whatever left the baseplate
	# bare, it wrote that over the model it had.
	if not emptied and not _has_parts(text) and FileAccess.file_exists(path) \
			and _count_bricks(path) > 0:
		refused = ("Not saved: there are no parts on the baseplate, and “%s” has %d. "
			% [title, _count_bricks(path)]
			+ "Clear the baseplate first if it is meant to be empty.")
		push_warning("kept %s: refused to write a model of no parts over it" % path)
		return false
	# The autosave's file is written from a snapshot on a worker too
	# (_made_on_worker): one write at a time, and this one the newest.
	var working: bool = path == own_autosave()
	# The records beside the tab's autosave are its alone (a window's other
	# document keeps its work in its own journal, [member journal]).
	var recorded: bool = working and journal.is_empty()
	if working:
		_drop_held()
		_written.lock.lock()
		_written.ticket += 1
	var as_written: String = _with_bom(text)
	var bytes: PackedByteArray = as_written.to_utf8_buffer()
	# The autosave's journal beside it, first: the file the work is and the
	# bytes it was made against ([method _journal_ahead]).
	var landing: String = _journal_ahead(sha256_of(bytes), journal_said(title)) if recorded else ""
	var stored: bool = _store_bytes(path, bytes, keep, as_written, binds, over)
	if working:
		_written.lock.unlock()
	if not stored:
		return false
	if working:
		_landed = landing
	if recorded:
		_keep_own_file(title, _known_sum, md5_of(bytes), doc_id, _as_it_opened())
	return true


## Beside this tab's autosave: the name it was last written under, the saved
## model it is ([member _known_path]) and that file's bytes as the work was
## made against them ([member _known_sum]), {title, file, known}, so a reload
## brings back which file Save writes and not only the name, and whether that
## file is still what the work knew ([method _bind_restored]). And, from a
## Save of that file until the next autosave lands, the file it wrote and its
## bytes, {saved_file, saved}: the newest of the two then is that file
## ([method _saved_beside]). A file of its own, not a line in the autosave,
## so nothing of it reaches a file of the person's.
##
## And the MD5 of the autosave it was written beside, "autosave" ("" for none):
## it says all that of that autosave only. The two are written apart, and
## stored apart: on the web the engine copies user:// to the browser's storage
## file by file (IDBFS.syncfs lists the changed files, walks the stored keys
## over frames, then stores each listed file as it is by then), so a record
## written in that walk was stored with a Save while the autosave beside it
## waited for the next copy; a tab dying then left the older autosave beside a
## record that called the newer save its file, and the older work was bound to
## it known, and written over it at the first Save (rfrev R1, gaterev G2 again).
## On the desktop a kill between the two writes left the same. Named by its
## bytes, a record beside another autosave than its own, older or newer, is
## found out at the restore, and says nothing ([method _bind_restored]).
##
## And what this window's own Saves wrote to that file ([member _saves_said]),
## carried in each record until the next Save: "wrote", the bytes each Save
## wrote over and wrote, every one older than the work; "last_saved", the
## bytes the last Save wrote, "last_after", the autosave it came after, and
## "last_doc", the document it was of ([member doc_id]).
## One sum of the file could not tell the file older than the work (this
## window's Save never stored) from the work older than the file (its
## autosave never stored) from a change made elsewhere: each start asked,
## in words that were not true, and Reload dropped the newest work (rfrev2 N1).
const OWN_FILE := "autosave_file.json"
## The autosave's journal (docmodel.md, section 3.3: each document's journal):
## for each of the last autosaves, named by the SHA-256 of its bytes
## ("autosave_sha"), the file its work is and what that held as the work was
## made against it ([method journal_said]). Its own file beside the autosave,
## never a line in it: the app says nothing about a model inside the model's
## text. docbind put it there, first in the autosave, and every raw read of the
## autosave or of a copy of one carried it into a model (bindrev2 F1: Undo of
## an open, then Save, wrote it as line 1 of the person's file, one more each
## round).
##
## Written in the frame the autosave lands, before it ([method _journal_ahead]),
## so the two are never stored apart: a kill between the two writes leaves the
## autosave before beside a journal that still names it (the entries before are
## kept), and the web's copy, which lists the files it stores at one moment and
## takes them at another, finds the two changed in one frame, so both or
## neither. The record ([constant OWN_FILE]) is written after the autosave, and
## names it by its MD5: beside another autosave, it says nothing, and the work
## is bound by its journal instead ([method _bind_restored]).
##
## Bytes alone do not name one landing: an undo back to the model before a
## Save makes its autosave again byte for byte, now made against the Save's
## file, and the record of the first (the Save's note on it) named the second
## as well, and bound the work to the file before the Save: the start asked
## about the person's own Save (rfrev undo_after_note). So each entry and the
## record written after it say the landing too ("landed", [member _landed]): a
## record of an earlier landing of the same bytes says nothing of this one.
const JOURNAL_FILE := "autosave_journal.json"
## Entries kept: the autosave on disk is the last or the one before it, unless
## a move over it failed.
const JOURNALS_KEPT := 4
## The line docbind and docbind2 (never released) wrote first in the autosave
## for the journal. Never written: taken off at the one place a model's bytes
## are read so ([method kept_of]: every autosave and copy of one, every file
## opened), and what it said read as that autosave's journal.
## tests/test_journal_out_of_models.py fails the build if anything else names it.
const LEGACY_JOURNAL := "0 !BRICKWORKS JOURNAL "


## The journal for the work on the baseplate as it is now, called
## [param title_now]: {"title", "doc" ([member doc_id]), and for a saved model
## "file" (in SAVE_DIR), "bound_as" ([member FileBinding.name]) and
## "known_sha", the SHA-256 of that file as the work was made against it, or
## "unread"}.
func journal_said(title_now: String) -> Dictionary:
	var said: Dictionary = {"title": title_now, "doc": doc_id}
	# Opened from a file it went by the name of ([method named_by_file]): that
	# name and what the file says itself come back with it ([method _restored]),
	# named so or renamed since.
	var source: SourceFile = _live_source()
	if source != null and not source.file_name.is_empty():
		said["file_name"] = source.file_name
		said["file_says"] = source.file_says
		said["kept_copy"] = source.kept_copy
		# And the person's own FROM_FILE line, whatever line of it the work
		# says (SourceFile.own_from_file), where there is one.
		if not source.own_from_file().is_empty():
			said["file_had"] = source.own_from_file()
	if binding != null and binding.path.begins_with(SAVE_DIR):
		said["file"] = binding.path.trim_prefix(SAVE_DIR)
		# And the name the model has as that file, which a restore gives back:
		# not the title, which may be a name typed since (bindrev F2).
		said["bound_as"] = binding.name
		if binding.unread:
			said["unread"] = true
		else:
			said["known_sha"] = binding.known_sha
			# As it was opened from that file ([method _opened_again_if]).
			if _as_it_opened():
				said["as_opened"] = true
	return said


## [param said] ([method journal_said]) written into the journal as that of the
## autosave whose bytes hash to [param sha], before those bytes land over it:
## the newest entry, the newest [constant JOURNALS_KEPT] kept in all. Whole,
## moved over the last, so a kill in it leaves the last as it was. The landing
## it names ("landed"), for [member _landed] once the bytes land; "" when it
## could not be written.
static func _journal_ahead(sha: String, said: Dictionary) -> String:
	if sha.is_empty() or said.is_empty():
		return ""
	var entries: Array = []
	for entry: Dictionary in _journal_entries():
		if str(entry.get("autosave_sha", "")) != sha:
			entries.append(entry)
	var mine: Dictionary = said.duplicate()
	mine["autosave_sha"] = sha
	var landing: String = "%d-%08x" % [Time.get_ticks_usec(), randi()]
	mine["landed"] = landing
	entries.append(mine)
	while entries.size() > JOURNALS_KEPT:
		entries.pop_front()
	var path: String = TabSession.path(JOURNAL_FILE)
	var bytes: PackedByteArray = JSON.stringify({"journal": entries}).to_utf8_buffer()
	var part: String = path + ".new"
	var file := FileAccess.open(part, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_buffer(bytes)
	file.close()
	if DirAccess.rename_absolute(part, path) != OK:
		DirAccess.remove_absolute(part)
		return ""
	_tell_page_wrote(path, bytes)
	return landing


## The landing of the autosave on disk as this store last wrote it or a restore
## read it from the journal ([method _journal_ahead]), "" for none known: said
## in each record written beside it ([method _keep_own_file]).
var _landed: String = ""


## The journal's entries as stored, oldest first; [] for none.
static func _journal_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var path: String = TabSession.path(JOURNAL_FILE)
	if not FileAccess.file_exists(path):
		return entries
	var reading := JSON.new()
	if reading.parse(FileAccess.get_file_as_string(path)) != OK or not reading.data is Dictionary:
		return entries
	var listed: Variant = (reading.data as Dictionary).get("journal", [])
	if listed is Array:
		for entry: Variant in listed:
			if entry is Dictionary:
				entries.append(entry)
	return entries


## The journal of the autosave [param kept] ([method read_kept]): the newest
## entry that names its bytes; else what the line an older build wrote first in
## it said; {} for none.
static func _journal_of(kept: Kept) -> Dictionary:
	if not kept.found:
		return {}
	var entries: Array[Dictionary] = _journal_entries()
	if not entries.is_empty():
		var sha: String = sha256_of(kept.stored)
		for n: int in range(entries.size() - 1, -1, -1):
			if str(entries[n].get("autosave_sha", "")) == sha:
				return entries[n]
	return kept.legacy


## An autosave, or a copy of one (Undo of an open's, [method _set_aside]), as
## read ([method read_kept]).
class Kept extends RefCounted:
	## Whether there was a file.
	var found: bool = false
	## The file's bytes as stored: what the record ([constant OWN_FILE]) and the
	## journal ([constant JOURNAL_FILE]) name it by.
	var stored := PackedByteArray()
	## The model's bytes: [member stored] without a journal line an older build
	## wrote first ([constant LEGACY_JOURNAL]).
	var model := PackedByteArray()
	## What that line said, {} for none.
	var legacy: Dictionary = {}


## The one read of an autosave or of a copy of one: every read of either goes
## through here, and only the model's bytes ([member Kept.model]) are opened,
## copied or compared as a model.
static func read_kept(path: String) -> Kept:
	if not FileAccess.file_exists(path):
		return Kept.new()
	return kept_of(FileAccess.get_file_as_bytes(path))


## [param stored], a file's bytes as read, as a model's: the one place a
## journal line an older build wrote first ([constant LEGACY_JOURNAL]) is taken
## off. Every autosave and copy of one is read so ([method read_kept]), and every
## file opened ([method _file_text]): docbind2's own bug left the line as line 1
## of the person's file, and opened so it stays out of the model, and out of
## the next Save.
static func kept_of(stored: PackedByteArray) -> Kept:
	var kept := Kept.new()
	kept.found = true
	kept.stored = stored
	kept.model = kept.stored
	var head: PackedByteArray = LEGACY_JOURNAL.to_utf8_buffer()
	if kept.stored.size() < head.size() or kept.stored.slice(0, head.size()) != head:
		return kept
	var cut: int = kept.stored.find(10)
	var reading := JSON.new()
	if reading.parse(kept.stored.slice(head.size(), kept.stored.size() if cut < 0 else cut)
			.get_string_from_utf8().strip_edges()) == OK and reading.data is Dictionary:
		kept.legacy = reading.data
	kept.model = PackedByteArray() if cut < 0 else kept.stored.slice(cut + 1)
	return kept


## The autosave at [param from] copied to [param to] as its model
## ([method read_kept]); false where it could not be read or written.
static func _copy_kept(from: String, to: String) -> bool:
	var kept: Kept = read_kept(from)
	if kept.model.is_empty():
		return false
	var file := FileAccess.open(to, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(kept.model)
	file.close()
	return true


## What [constant OWN_FILE] was last written with, not written again the same.
var _own_file_said: String = ""
## What this window's Saves of the model's file said, as [constant OWN_FILE]
## carries it: {"file" (in SAVE_DIR), "wrote" (the MD5s each Save wrote over
## and wrote there, the newest last, [constant SAVES_KEPT] at most),
## "last_saved", "last_after", "last_at", "last_doc"}, or {}. Set by each Save
## ([method _saved_beside]) and by a restore that trusts the record it read;
## said in each record of that file until the next Save.
var _saves_said: Dictionary = {}
const SAVES_KEPT := 8


## [constant OWN_FILE] of an autosave just written under [param written_title],
## its bytes' MD5 [param autosave_sum], from the model as it was when the file it
## is ([member _known_path]) held the bytes [param known_sum] ("" for no file
## there then): taken at the autosave's moment, not as it lands, so one made
## before a Save says the file before it. Any Save's note is let go: this
## autosave is as new. What this window's Saves wrote to that file goes on
## being said ([member _saves_said]): no Save lands between an autosave's
## moment and its landing (each lets the autosave being made go), so all of
## it is older than this autosave's work. And the document the work is
## ([member doc_id]) as it was at that moment, [param written_doc].
func _keep_own_file(written_title: String, known_sum: String, autosave_sum: String,
		written_doc: String, as_opened: bool = false) -> void:
	var record: Dictionary = {"title": written_title,
		"file": _known_path.trim_prefix(SAVE_DIR) if _known_path.begins_with(SAVE_DIR) else "",
		"autosave": autosave_sum}
	if not written_doc.is_empty():
		record["doc"] = written_doc
	# The work as it was opened from that file, at the autosave's moment
	# ([method _as_it_opened]): a restore of it is as opened too.
	if as_opened and not str(record["file"]).is_empty():
		record["as_opened"] = true
	# The landing it is of, as the journal names it ([constant JOURNAL_FILE]).
	if not _landed.is_empty():
		record["landed"] = _landed
	if not str(record["file"]).is_empty():
		record["known"] = known_sum
		# The name the model has as that file (FileBinding.name), as the journal
		# says it.
		record["bound_as"] = binding.name if binding != null else ""
		if str(_saves_said.get("file", "")) == str(record["file"]):
			record["wrote"] = _saves_said["wrote"]
			record["last_saved"] = _saves_said["last_saved"]
			record["last_after"] = _saves_said["last_after"]
			record["last_at"] = _saves_said.get("last_at", 0)
			record["last_doc"] = str(_saves_said.get("last_doc", ""))
	_write_own_file(JSON.stringify(record))


## [member _saves_said] after a Save of [param file] wrote the bytes [param saved]
## over [param replaced] ("" for none known), the autosave on disk then
## [param after], the file's last write then [param at] (s), and the
## document whose model it wrote [param doc] ([member doc_id]):
## [param prior]'s sums kept when they are of the same file.
##
## The time is what lets the sums speak (rfrev3 F1, F2). A sum says which bytes
## this window wrote or replaced, not that this window put them there: another
## window putting back the bytes the first Save replaced (Versions, Keep mine
## and an unedited Save, git) left the file as this window's own older Save
## would, and the restore took it for one, and wrote over that choice unasked.
## And an autosave byte for byte the one a Save came after need not be it: an
## undo back to the model before the Save makes it again. So each is trusted
## only as this window's writes leave it: the file not written after the last
## Save ("last_at"), the autosave on disk not written after the Save that is
## brought back ([method _saved_since]). Anything else asks. The web's storage
## gives each file back the time it was written in the tab that wrote it (IDBFS
## keeps a file's mtime with its bytes and sets it again at the load), on the
## same clock as this window's own writes; the desktop's is the file system's.
static func _saves_after(prior: Dictionary, file: String, replaced: String, saved: String,
		after: String, at: int, doc: String) -> Dictionary:
	var wrote: Array = (prior.get("wrote", []) as Array).duplicate() \
		if str(prior.get("file", "")) == file else []
	for sum: String in [replaced, saved]:
		if not sum.is_empty():
			wrote.erase(sum)
			wrote.append(sum)
	while wrote.size() > SAVES_KEPT:
		wrote.pop_front()
	return {"file": file, "wrote": wrote, "last_saved": saved, "last_after": after, "last_at": at,
		"last_doc": doc}


## [member _saves_said] as the record [param record] carries it, {} for none.
static func _saves_of(record: Dictionary) -> Dictionary:
	var file: String = str(record.get("file", ""))
	var wrote: Variant = record.get("wrote", [])
	if file.is_empty() or not record.has("last_saved") or not wrote is Array:
		return {}
	var sums: Array = []
	for sum: Variant in wrote:
		if sum is String and not (sum as String).is_empty():
			sums.append(sum)
	return {"file": file, "wrote": sums, "last_saved": str(record["last_saved"]),
		"last_after": str(record.get("last_after", "")), "last_at": int(record.get("last_at", 0)),
		"last_doc": str(record.get("last_doc", ""))}


## The MD5 of the autosave as it is on disk now, "" for none: what a record
## beside it is checked by ([constant OWN_FILE]).
static func _autosave_sum_now() -> String:
	var kept: Kept = read_kept(autosave())
	return md5_of(kept.stored) if kept.found else ""


func _write_own_file(said: String) -> void:
	# The record speaks for the tab's autosave alone: a window's other
	# document keeps its work in its own journal ([member journal]).
	if not journal.is_empty():
		return
	var path: String = TabSession.path(OWN_FILE)
	if said == _own_file_said and FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(said)
	file.close()
	_own_file_said = said
	_tell_page_wrote(path, said.to_utf8_buffer())


## What [constant OWN_FILE] says now.
static func _own_record() -> Dictionary:
	var path: String = TabSession.path(OWN_FILE)
	var said: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var reading := JSON.new()
	return reading.data if not said.is_empty() and reading.parse(said) == OK \
		and reading.data is Dictionary else {}


## A Save just wrote the model's own file ([member _known_path], its bytes
## [member _known_sum]): until the next autosave lands, that file is newer than
## the autosave, which holds the work as it was a few seconds before at best.
## Said beside it ([constant OWN_FILE]: saved_file, saved), so a tab or window
## killed in that time (a phone's browser throwing a hidden tab away, a crash)
## brings this save back, not the older work ([method _saved_since]). Taken as
## the newer save's work, the older autosave was bound to it, and its first
## Save wrote it over the save, the last edits gone (gaterev G2, live too). And
## no autosave begun before the Save lands after it: its record would say the
## file before this one.
##
## [param replaced]: the MD5 of what the Save wrote over, as this window knew
## that file ("" for no file there, or another file than the model's). With
## the bytes it wrote, said in every record after it until the next Save
## ([member _saves_said]); the note itself says it too ("saved_over"), and
## leaves the record's own "wrote" as its autosave had it: older than that
## autosave's work, which this Save is not.
func _saved_beside(replaced: String) -> void:
	if not keeps or not _known_path.begins_with(SAVE_DIR) or _known_sum.is_empty():
		return
	_written.lock.lock()
	_written.ticket += 1
	_written.lock.unlock()
	_drop_held()
	var file: String = _known_path.trim_prefix(SAVE_DIR)
	var record: Dictionary = _own_record()
	record["saved_file"] = file
	record["saved"] = _known_sum
	record["saved_over"] = replaced
	# When the Save left the file ([method _saves_after]).
	record["saved_at"] = _known_time
	# And the document it saved. The record's "doc" stays its autosave's: a
	# model opened and saved before its own autosave landed is another than
	# that autosave's, and came back from this Save with its id (spinerev F1).
	# Nor is "doc" set to this one: a restore that refuses this Save brings
	# that autosave's work back by it ([method _bind_restored]).
	record["saved_doc"] = doc_id
	# The note is of the autosave the record is beside: one from before this
	# build named none, and is named here as it is on disk.
	if not record.has("autosave"):
		record["autosave"] = _autosave_sum_now()
	_write_own_file(JSON.stringify(record))
	_saves_said = _saves_after(_saves_said, file, replaced, _known_sum, str(record["autosave"]),
		_known_time, doc_id)


## What a Save of [param path] writes over, as this window knows that file: the
## MD5 [method _saved_beside] is given, "" for another file than the model's.
func _replacing(path: String) -> String:
	return _known_sum if is_own_file(path) else ""


## The person's saved model a Save in this tab wrote after its autosave was last
## written, as [constant OWN_FILE] says it ([method _saved_beside]), while that
## file still holds the bytes it wrote and some parts: the newest of the
## autosave and the saved file, brought back in place of the autosave's work.
## {} when there is none, or the file has changed since, or the autosave beside
## the note is not the one it was written after: stored apart from it, a newer
## autosave's work was taken back to the older save.
##
## Or the last Save's note as the records after it carry it ("last_saved",
## "last_after"): the record is of a later autosave than the one on disk, and
## the one on disk is the very one that Save came after. The later autosave
## and its record were stored, the record without it (the web's copy listed
## the record and the file, and the autosave waited for the next): the file
## holds what that Save wrote, newer than the work on disk, and comes back.
## Taken as the autosave's, the older work came back and the person was asked
## (rfrev R1's last order). An autosave on disk that is not the one before
## that Save may be newer than it (a kill between an autosave's move and its
## record's write): that one is asked about ([method _bind_restored]).
##
## {"path" of the save, "saves": [member _saves_said] once it is back, "doc":
## the document that Save was of, as its note says it ("saved_doc",
## "last_doc"), never the record's "doc": that is its autosave's, and the work
## brought back is not that autosave (spinerev F1)}.
func _saved_since() -> Dictionary:
	var record: Dictionary = _own_record()
	var on_disk: String = _autosave_sum_now()
	var beside: String = str(record.get("autosave", ""))
	var file: String = ""
	var sum: String = ""
	var saves: Dictionary = {}
	# When that Save left the file (s), 0 when the record does not say.
	var at: int = 0
	var doc: String = ""
	if record.has("saved_file") and beside == on_disk:
		file = str(record.get("saved_file", ""))
		sum = str(record.get("saved", ""))
		at = int(record.get("saved_at", 0))
		doc = str(record.get("saved_doc", ""))
		saves = _saves_after(_saves_of(record), file, str(record.get("saved_over", "")), sum, beside, at,
			doc)
	elif beside != on_disk and record.has("last_after") and str(record["last_after"]) == on_disk:
		file = str(record.get("file", ""))
		sum = str(record.get("last_saved", ""))
		saves = _saves_of(record)
		at = int(saves.get("last_at", 0))
		doc = str(saves.get("last_doc", ""))
	# The autosave on disk named by its bytes is the one the Save came after
	# only if it was written no later than that Save: an undo back to the model
	# before the Save writes those bytes again, and the Save brought back over
	# that newer autosave dropped the undo, unasked (rfrev3 F2). Asked instead.
	if file.is_empty() or sum.is_empty() or not file.ends_with(".ldr") or at <= 0 \
			or _time_of(autosave()) > at:
		return {}
	var path: String = SAVE_DIR + file
	if not FileAccess.file_exists(path):
		return {}
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var text: String = LdrModel.text_of(bytes)
	if md5_of(bytes) != sum or not _has_parts(text):
		return {}
	# A file the app names: as the rule names it now, or as its title names it
	# (a name the old rule made, which Save goes on writing: saved_path).
	if _safe_name(file.get_basename()) != file.get_basename() \
			and saved_path(title_in(text, file)) != path:
		return {}
	return {"path": path, "saves": saves, "doc": doc}


## [method restore] from the save [param newer] ([method _saved_since]): opened
## as File › Open opens it, [param placed] parts placed, and the autosave
## written again from it at the next tick, as the model on the baseplate now.
## None placed ([member not_opened] saying why), the autosave's work instead.
func _restored_from_save(newer: Dictionary, placed: int) -> int:
	if not is_own_file(str(newer["path"])):
		return -1
	_saves_said = newer["saves"]
	_document_from(str(newer["doc"]))
	_autosave_is_model = false
	_pending = true
	_dirty_at = mini(_dirty_at, Time.get_ticks_msec() - AUTOSAVE_DELAY_MS)
	return placed + awaited.size()


## The saved model the working model just brought back is
## ([member _known_path]), as [constant OWN_FILE] says it: the file it names
## when it was written under the name the model came back with; none when it
## names another (it was written apart from the autosave, and Save asks
## rather than guess). An autosave from before it was written beside one
## (2026-11-24) is the saved model of its name, when there is one, as every
## restore took it then, unless the two came from different places: a link's
## copy (REMIX), a set's version (FROM_SET) or a shared model (SHARE) is not
## the person's model of that name, and Save asks. [param text] is the work
## brought back, the autosave's.
##
## Which file is not all: whether it still holds what the work knew of it, by
## its bytes ([method _know_if_same]). The file as found was taken for it, so
## one saved since (by this tab after its last autosave, or elsewhere) was
## known as the work's, and Save wrote the older work over it unasked.
##
## The record says so only of the autosave it names by its bytes ("autosave"):
## beside another (one of them stored without the other, or a kill between
## their writes), it says nothing of this work, and the file is never known
## as its: bound unread, Save asks. A record from before it named one is known
## by its "known" bytes when it has them, else, like none at all, judged by
## time ([method _know_by_time]).
##
## Beside its own autosave, the record knows more than the one file it was made
## against: the bytes this window's Saves wrote over and wrote before that
## ("wrote"). The file holding one of them, last written no later than this
## window's last Save left it ("last_at"), is older than the work: this
## window's last Save never reached storage, while the autosave after it did
## (the web's copy of a Save that the tab did not outlive). The work is bound
## to it known, and its first Save writes the newest work over it. Taken as a
## change made elsewhere, the start asked, said the file "changed", and Reload
## dropped the newest work (rfrev2 N1). A file that is none of them was
## changed elsewhere, and is asked about. And what the record says of those
## Saves goes on being said ([member _saves_said]).
func _bind_restored(text: String) -> void:
	var left: Dictionary = _left
	# The record beside another autosave than this one, or none: the work's
	# journal, which names this autosave by its bytes, says which file it is,
	# what that held, and the document it was ([constant JOURNAL_FILE]).
	# A record from before records named their autosave ({title, file}) is read
	# as it always was; one that names another autosave, or none at all, says
	# nothing of this work.
	var record: Dictionary = left.get("record", {})
	var journal: Dictionary = left.get("journal", {})
	# The landing on disk, as the journal names it: what a record written
	# beside it from now on says ([method _keep_own_file]).
	_landed = str(journal.get("landed", ""))
	# A record of an earlier landing of the same bytes (an undo back to the
	# model before a Save: the Save's note on the first) says nothing of this
	# one ([constant JOURNAL_FILE]).
	var earlier: bool = record.has("landed") and not _landed.is_empty() and str(record["landed"]) != _landed
	var apart: bool = not bool(left.get("own", false)) or record.is_empty() or earlier \
		or (record.has("autosave") and str(record["autosave"]) != str(left.get("sum", "")))
	if apart and not journal.is_empty():
		_own_file_said = str(left.get("said", ""))
		_document_from(str(journal.get("doc", "")))
		_bind_journal(journal)
		return
	if not bool(left.get("own", false)):
		_forget_known()
		var own: String = saved_path(title)
		if title != UNTITLED and FileAccess.file_exists(own) \
				and _came_from(text) == _came_from(FileAccess.get_file_as_string(own)):
			_know_by_time(own, text, int(left.get("time", 0)))
		return
	_own_file_said = str(left.get("said", ""))
	var kept: Dictionary = left.get("record", {})
	# The document the work was, where the record is of this autosave by its
	# bytes, whatever file it names: beside another, it says nothing of it.
	if not str(left.get("sum", "")).is_empty() and str(kept.get("autosave", "")) == str(left["sum"]):
		_document_from(str(kept.get("doc", "")))
	var file: String = str(kept.get("file", ""))
	var path: String = SAVE_DIR + file
	# The record's title and the model's compared by the file each names, not
	# by their text: a title typed with two spaces in a row is kept so in the
	# record and read back from the autosave with one, and the record was
	# refused, the work bound to no file, its first Save refused (rfrev3 L1b).
	# And the file is one the app names: as the rule names it now, or the
	# title's own file (one the old rule named, saved_path).
	if file.is_empty() or saved_path(str(kept.get("title", ""))) != saved_path(title) \
			or (path != saved_path(title) and _safe_name(file.get_basename()) != file.get_basename()):
		_forget_known()
		return
	# The name the model has as that file, as the record says it.
	var bound_as: String = _bound_as(kept)
	if not kept.has("autosave"):
		_know_by_time(path, text, int(left.get("time", 0)), str(kept.get("known", "")))
	elif str(kept["autosave"]) == str(left.get("sum", "")):
		_saves_said = _saves_of(kept)
		_know_if_same(path, [str(kept.get("known", ""))], _saves_said.get("wrote", []),
			int(_saves_said.get("last_at", 0)))
		# Known as the file it was opened from, unchanged: as opened again
		# only where the file holds the bytes it was opened from.
		if binding != null and binding.path == path and binding.known_md5 == str(kept.get("known", "")):
			_opened_again_if(kept)
	else:
		_know_if_same(path, [])
	if binding != null:
		binding.name = bound_as


## The name a restore gives back as the model's name as its file
## ([member FileBinding.name]): what the journal or the record [param said]
## says ("bound_as"), never the title the work came back with, which may be a
## name typed after the file was bound (bindrev F2). "" when it says none (a
## record from before it did): only the name whose file it is addresses it.
static func _bound_as(said: Dictionary) -> String:
	var bound_as: Variant = said.get("bound_as", "")
	return bound_as if bound_as is String else ""


## The work brought back bound by its journal [param journal]
## ([constant JOURNAL_FILE]): the file it names known when that holds the
## bytes the work was made against, by their SHA-256;
## otherwise bound unread, and Save asks. A name that is no file the app names
## binds nothing.
func _bind_journal(journal: Dictionary) -> void:
	var file: String = str(journal.get("file", ""))
	if file.is_empty() or file.get_file() != file or not file.ends_with(".ldr") \
			or (SAVE_DIR + file != saved_path(title) and _safe_name(file.get_basename()) != file.get_basename()):
		_forget_known()
		return
	var path: String = SAVE_DIR + file
	var at: int = _time_of(path)
	if at == 0:
		know(path, _bound_as(journal))
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if not bool(journal.get("unread", false)) and FileBinding.sha_of(bytes) == str(journal.get("known_sha", "")):
		_know_read(path, bytes, at, _bound_as(journal))
		_opened_again_if(journal)
	else:
		_know_unread(path, _bound_as(journal))


## What the last session left beside its autosave, read with the autosave at a
## restore ([method _autosaved]), before anything else could change either:
## {"own": whether [constant OWN_FILE] was there, "said": its text, "record":
## it read, "sum": the autosave's MD5, "time": the autosave's last write (s),
## "journal": its journal ([method _journal_of])}.
var _left: Dictionary = {}


## [member _left] of the autosave read as [param kept] ([method read_kept]).
func _left_beside(kept: Kept) -> Dictionary:
	var path: String = TabSession.path(OWN_FILE)
	var own: bool = FileAccess.file_exists(path)
	var said: String = FileAccess.get_file_as_string(path) if own else ""
	var reading := JSON.new()
	var record: Dictionary = reading.data if own and reading.parse(said) == OK \
		and reading.data is Dictionary else {}
	return {"own": own, "said": said, "record": record,
		"sum": md5_of(kept.stored) if kept.found else "",
		"time": FileAccess.get_modified_time(autosave()) if kept.found else 0,
		"journal": _journal_of(kept)}


## The work brought back bound to the saved model at [param path]: known as
## that file when the file holds bytes the work is newer than, their MD5s
## [param sums] (the bytes it was made against; none the record can speak for:
## []), or [param ours] (those this window's Saves wrote over and wrote before)
## with the file last written no later than this window's last Save left it,
## [param ours_by] (s): put there by this window, not put back by another
## (rfrev3 F1, [method _saves_after]). Otherwise the file has
## changed since the work knew it, or nothing says what the work knew, and it
## is bound to it unread ([method _know_unread]): Save asks before it goes over
## that file, and the look for saves made elsewhere offers to reload it. No
## file there now: Save makes it, as before.
func _know_if_same(path: String, sums: Array, ours: Array = [], ours_by: int = 0) -> void:
	var at: int = _time_of(path)
	if at == 0:
		know(path)
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var sum: String = md5_of(bytes)
	if sums.has(sum) or (ours.has(sum) and at <= ours_by):
		_know_read(path, bytes, at, "")
	else:
		_know_unread(path)


## [method _know_if_same] for a record that names no autosave, from before it
## did: live's {title, file}, or {title, file, known} with the bytes the work
## was made against ([param known]), or none at all. The work brought back,
## [param text], is known as the file at [param path] when the file holds
## [param known]: the file this window last saw, the work newer, whatever the
## times say. By time alone, a file written in the autosave's second or after
## it (its bytes put back unchanged, a copy that keeps no times) was asked
## about, "changed since this window last saw it", byte for byte what it saw,
## where every build before wrote unasked (gaterev beside_same, restorefix4).
## Times decide only what bytes cannot: with no [param known], or another file
## than it, the file is known when it was last written before the autosave
## ([param autosave_time], s), so the work was made after it, or when its
## placing lines are the work's. Otherwise bound unread. By placing lines alone,
## the usual tab, unsaved work over its unchanged file, was bound unread at the
## first start after this came: "saved in another tab", Save refused, and
## Reload dropped the person's work (rfrev R2).
func _know_by_time(path: String, text: String, autosave_time: int, known: String = "") -> void:
	var at: int = _time_of(path)
	if at == 0:
		know(path)
		return
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if (not known.is_empty() and md5_of(bytes) == known) or (autosave_time > 0 and at < autosave_time) \
			or _brick_lines(bytes.get_string_from_utf8()) == _brick_lines(text):
		_know_read(path, bytes, at, "")
	else:
		_know_unread(path)


## The model is the saved model at [param path], but not as it holds now:
## another tab, window or program saved it after the work on the baseplate
## was made against it. Save writes over it only once the person has chosen
## (ReloadOffer, which [method saved_elsewhere] raises; Keep mine reads it as
## it is). [param name]: the model's name as that file, as the restore said it.
func _know_unread(path: String, name: String = "") -> void:
	binding = FileBinding.unread_at(path)
	binding.name = name


## [member _known_time] of a file known unread ([method _know_unread]): no
## file's time.
const UNREAD_TIME := -1


## Where a model's text says it came from: its link, the link it was copied
## from and the set it is a version of, as its head's lines say them.
static func _came_from(text: String) -> PackedStringArray:
	var said := PackedStringArray()
	for line: String in text.left(8192).split("\n", false):
		var kept: String = line.strip_edges()
		for meta: String in [SHARE_META, REMIX_META, SET_META]:
			if kept.begins_with(meta.strip_edges() + " "):
				said.append(kept)
	return said


## What a save of the model on the baseplate called [param title] writes,
## but its BOM ([method _with_bom]): [param written], else its text with its
## steps when [param with_steps], with what it is beyond its parts.
## [param kept_apart]: for the app's own models ([method _metas_asked]).
func _saving(title: String, with_steps: bool = true, written: String = "",
		kept_apart: bool = false) -> String:
	var text: String = _with_identity(written if not written.is_empty()
		else to_text(title, with_steps, {}, kept_apart))
	# A patch of someone else's file: the lines just put in end as its
	# lines do, above any line that says what the next part is, as the
	# patch's own (SourceFile.app_lines_placed); each came with "\n" alone
	# into a CRLF file (keep_text's metas). Live's write is left as live's.
	var source: SourceFile = _live_source()
	if source != null and last_whole.is_empty():
		text = source.app_lines_placed(text)
	return text


## [param text] beginning with a BOM where the file opened did.
func _with_bom(text: String) -> String:
	if _bom_opened and _metas_now() != null and not text.begins_with(LdrModel.bom()):
		return LdrModel.bom() + text
	return text


## What Save writes of the model on the baseplate now, byte for byte.
func saved_text() -> String:
	return _with_bom(_saving(title))


## [param text] written to [param path] as it is, the page told; in the
## person's models, kept as a version too. With [param keep] (a save), what
## was written is held for the save to keep ([method _keep_stored]).
func _store(path: String, text: String, keep: bool = false) -> bool:
	return _store_bytes(path, text.to_utf8_buffer(), keep, text)


## [method _store] of [param bytes] as they are: the kept file of an
## unedited save, a Latin-1 one too. [param text] is them read as text, for
## the version kept; read from them when not given.
##
## A file of the person's models goes through the gate ([method _gate_write]):
## written only while it holds what this window expects, in this frame. With
## [param binds] the model is that file once it is written ([member binding]:
## a Save, a session's save of the model's own file); without, it was written
## apart from it, a session's file of its own name ([member _apart]).
## [param over]: the person chose to replace the model of that name.
func _store_bytes(path: String, bytes: PackedByteArray, keep: bool = false, text: String = "",
		binds: bool = true, over: bool = false) -> bool:
	# The bytes are this text's own ([method _store]), not a file's kept as it was.
	var own: bool = not text.is_empty()
	# Its placing lines, parts and bytes' hash taken on the worker that made
	# its text (_save_counted) where this is that text; else here.
	var made: bool = own and text.length() == str(_save_counted[0]).length() \
		and text == str(_save_counted[0])
	var person: bool = path.begins_with(SAVE_DIR)
	# The name the model has as its own file goes on being that name when its
	# own file is written again, whatever the title is now (a session's save of
	# it after a name was typed); a new file's is said by the Save that binds it.
	var bound_as: String = binding.name if is_own_file(path) else title
	if person:
		if not _gate_write(path, bytes, over):
			return false
	else:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("could not write %s (%d)" % [path, FileAccess.get_open_error()])
			return false
		file.store_buffer(bytes)
		file.close()
	# What the person's file is known by from now on: hashed on the worker that
	# made its text, else here.
	var sha: String = str(_save_counted[4]) if made and not str(_save_counted[4]).is_empty() \
		else (FileBinding.sha_of(bytes) if person else "")
	if not sha.is_empty():
		_tell_page_wrote_as(path, bytes.size(), sha)
	else:
		_tell_page_wrote(path, bytes)
	if text.is_empty() and (keep or person):
		text = LdrModel.text_of(bytes)
	if person:
		var md5: String = str(_save_counted[5]) if made else md5_of(bytes)
		if binds:
			_know_written(path, bytes.size(), sha, md5, bound_as)
			# Its own file now, known by its binding alone.
			_apart.erase(path)
		else:
			_wrote_apart(path, bytes.size(), sha)
		# Each save kept as a version too, the last 20 (File, Versions…).
		var count: int = int(_save_counted[1]) if made else -1
		var packed: PackedByteArray = _save_counted[3] if made else PackedByteArray()
		_save_counted = ["", -1, PackedStringArray(), PackedByteArray(), "", ""]
		# Its parts as the worker counted them, for Open recent: counted
		# ahead half a second after each save (Shell._warm_recent), the file
		# was read back and Orthanc's 10,105 parts counted on this thread, a
		# frame of 300 ms after the save had ended (savecopy3).
		if count >= 0:
			_counted[path] = [FileAccess.get_modified_time(path), bytes.size(), count]
		var kept: String = ModelVersions.keep(path.get_file().get_basename(), text, bytes, count,
			packed)
		if not kept.is_empty():
			_tell_page_wrote(kept, FileAccess.get_file_as_bytes(kept))
		# A browser asked to keep the person's models, now that there are some;
		# never at the studio's own keeping (KeepByName), where Firefox's
		# question would come out of nowhere at a pause (the lead, 12-11).
		if not keeping_by_name and not _writing_link:
			StorageKeep.ask()
		kept_save.emit(path)
	# Last, as what this call wrote: a write the signal led to is not it.
	if keep:
		_stored = bytes
		_stored_parts = _has_parts(text)
	return true


## The bytes a save's [method _store] wrote, as it wrote them, and whether
## they hold parts, until the save keeps them ([method _keep_stored]). Held
## for a save alone: an autosave's held a second copy of the model as text,
## 10 to 20 MB of 42082's, for as long as the model was open (kbk3review L1).
var _stored := PackedByteArray()
var _stored_parts: bool = false
## A save's text as a worker made it, its parts counted and its placing
## lines taken there ([method _made_on_worker]), and its version's gzip
## made there too, on the web its bytes' SHA-256, and their MD5 everywhere,
## until the save stores it: [text, count, lines, packed, sha, md5].
var _save_counted: Array = ["", -1, PackedStringArray(), PackedByteArray(), "", ""]


## An unedited save writes the file the model was opened from, or last saved
## to, as it is: one fast path in front of the save. keepbytes and kbkeep
## (11-18 to 11-20) made the save itself keep an unedited file's bytes, and
## each round broke another save; this leaves the save as it was and writes
## the kept bytes only when nothing can have changed since they were read or
## written. The file's bytes as read or written, never text: a String is 4
## bytes a character, and a 36 MB file kept 137.6 MB (kbk3review L1), and a
## Latin-1 file came back as UTF-8. Whether they hold parts, and the moment
## they stand for ([method _moment]):
var _kept_bytes := PackedByteArray()
var _kept_parts: bool = false
## the folder it was read from or written to, "" for an open of no file;
var _kept_dir: String = ""
## the name the model had then;
var _kept_name: String = ""
## and the moment, [] for none.
var _kept_at: Array = []
## While the open's own follow-ups run ([method as_opened]): the floor laid
## under the model just opened, parts on their way landing where its file
## has them. What they move of the world's revision, all told, is not the
## model's change ([method _moment]).
var _as_opened: int = 0
var _opened_moves: int = 0


## What says the model is as it was: the world's generation; its revision,
## less what the open's own follow-ups moved; the revision of every change
## made past the history (BrickWorld.outside: whatever marks the model
## changed, a Together peer's, a session's, a floor's, a restore); and the
## history's newest step, by identity, and depth; what the file says past
## its parts and steps, by value ([method _said_now]); and the model's
## parts with those on their way, which a part landing leaves as it was and
## one more or fewer on its way does not: a save writes those too
## (_text_into), and the kept text of a model since short of one wrote the
## file without it, so the file was not the model and Versions asked
## whether to save it (eohang). Any change at all moves one of them, so a
## save at the same moment writes what was kept.
func _moment() -> Array:
	if world == null or builder == null:
		return []
	var depth: int = builder.history_depth()
	return [world.generation(), world.revision - _opened_moves, world.outside, depth,
		builder.last_step() if depth > 0 else null, _said_now(), _parts_with_awaited()]


## The model's lines past its parts and steps, as a save writes them from:
## each value an edit that is no step of the history changes (a view turned
## or deleted, a light, the program, the cut, the hidden colours, the floor,
## a pin, a motion or lock, the set, the share, the picture to build over,
## the bin, the booklet's looks), copied, so a later save compares it by
## value. mlattack: a view turned, the cut, the hidden colours or the link
## cleared, each saved as it was opened while the moment was the history's.
func _said_now() -> Array:
	var pin_fields: Array = []
	for pin: PinnedComments.Pin in pins.list:
		pin_fields.append(pin.fields())
	var motion_lines := PackedStringArray()
	var lock_words := PackedStringArray()
	if world.motions != null:
		motion_lines = world.motions.lines()
		for lock: Motions.Lock in world.motions.locks:
			lock_words.append(lock.ref_words())
	return [world.saved_views.duplicate(true), world.scene_lights.duplicate(true),
		world.program, world.cut_kept.duplicate(true), hidden_scheme.duplicate(true),
		model_floor.to_meta() if model_floor != null else "", _floor_unsaid, pin_fields,
		motion_lines, lock_words, from_set, share_id, remixed_from, remixed_from_version,
		credit.duplicate(true), made_with, reference.duplicate(true), bin_sets.duplicate(),
		world.step_looks.duplicate(true)]


## Whether a save of the model called [param name] to [param path] writes
## the kept bytes: the same moment, the same name, its own file in the same
## folder, and nothing pre261's save would refuse (read_only, a newer
## build, a model of no parts).
func _kept_now(path: String, name: String) -> bool:
	if _kept_at.is_empty() or _kept_bytes.is_empty() or read_only or name != _kept_name \
			or (path != saved_path(name) and not is_own_file(path)) or path.get_base_dir() != _kept_dir:
		return false
	# The moment before the text is read: an edited save asks only this.
	var now: Array = _moment()
	if now.size() != _kept_at.size() or now[0] != _kept_at[0] or now[1] != _kept_at[1] \
			or now[2] != _kept_at[2] or now[3] != _kept_at[3] or not is_same(now[4], _kept_at[4]) \
			or now[5] != _kept_at[5] or now[6] != _kept_at[6]:
		return false
	return NewerBuild.may_write(path) and _kept_parts


## The kept bytes written to [param path] by a save, held again as written.
func _store_kept(path: String, binds: bool = true) -> bool:
	return _store_bytes(path, _kept_bytes, true, "", binds)


## Keep [param bytes], the file as it was read from or written to
## [param dir] for the model called [param name], whether they hold
## [param parts], standing for [param moment] (now, when not given). An
## open of no file keeps none: its folder is "", which no save's is.
func _keep_moment(bytes: PackedByteArray, parts: bool, dir: String, name: String,
		moment: Array = []) -> void:
	_kept_bytes = bytes
	_kept_parts = parts
	_kept_dir = dir
	_kept_name = name
	_kept_at = moment if not moment.is_empty() else _moment()


## What the save's [method _store] wrote, kept for [param name] in
## [param dir] at [param moment], and let go of as the save's own: one copy
## of the file held, not two.
func _keep_stored(dir: String, name: String, moment: Array) -> void:
	_keep_moment(_stored, _stored_parts, dir, name, moment)
	_stored = PackedByteArray()


## Run [param work], the open's own follow-up (Main: the floor laid under a
## model just opened, a part on its way landing), as no change to the moment
## an unedited save keeps: its touch and the world's revision it moves.
func as_opened(work: Callable) -> void:
	var revision: int = world.revision if world != null else 0
	_as_opened += 1
	work.call()
	_as_opened -= 1
	if world != null:
		_opened_moves += world.revision - revision


## Whether LDraw [param text]'s model places anything: a line of type 1 in
## its own section (LdrModel.main_span), as parse reads it. Not one in a
## block the file keeps that nothing places (kt5check F5): a model emptied
## by accident, kept with one, went over the saved model it emptied
## (sfreview F2). Read without parsing it, since the autosave asks on every
## write.
static func _has_parts(text: String) -> bool:
	var span: Vector2i = LdrModel.main_span(text)
	var at: int = LdrModel.placing_at(text, maxi(span.x - 1, 0))
	return at >= 0 and at < span.y


## [param text] with the link it is shared at and the link it was copied
## from, each on a line under the model's title (MetaIndex: inside the
## model itself, for an .mpd, not above its title), and who laid its parts
## ([member made_with]) when that is known; in place of any it had, each
## kept where it was when it says the same.
static func with_share(text: String, id: String, remix: String = "", remix_version: int = 0,
		credited: Dictionary = {}, made: String = "", credit_left: bool = false) -> String:
	return MetaIndex.written(text, _share_families(null, id, remix, remix_version, credited,
		made, credit_left))


## The families of [method with_share]'s lines, with those of them
## [param metas] (the open's reading, or null) could not read.
## [param credit_left]: the CREDIT lines left as the text has them, the app
## saying none (credit_written's {}): a line the file says of itself, which
## no open takes (Main._credit_from_disk), is the file's, kept in every copy.
static func _share_families(metas: MetaIndex, id: String, remix: String, remix_version: int,
		credited: Dictionary, made: String, credit_left: bool = false) -> Array:
	var out: Array = [
		_family(metas, ["SHARE"], PackedStringArray([SHARE_META + id]) if not id.is_empty()
			else PackedStringArray(), MetaIndex.TITLE, _link_read),
		_family(metas, ["REMIX"], PackedStringArray([REMIX_META + remix])
			if not remix.is_empty() else PackedStringArray(), MetaIndex.TITLE, _link_read),
		_family(metas, ["REMIX_VERSION"], PackedStringArray([REMIX_VERSION_META + str(remix_version)])
			if not remix.is_empty() and remix_version > 0 else PackedStringArray(), MetaIndex.TITLE,
			_version_read),
		_family(metas, ["MADE"], PackedStringArray([MADE_META + made]) if made in MADE_WAYS
			else PackedStringArray(), MetaIndex.TITLE, _made_read),
	]
	if not credit_left:
		out.insert(3, _family(metas, ["CREDIT"], PackedStringArray([CREDIT_META + JSON.stringify(credited)])
			if not credited.is_empty() else PackedStringArray(), MetaIndex.TITLE, _credit_read))
	return out


## Who a model's text says made it ([member credit]), or {}: each of by,
## licence, page, from and name a line of words, the page an https address.
static func credit_in(text: String) -> Dictionary:
	return credit_from(MetaIndex.of_text(text))


## [method credit_in] from the model's own lines read once (MetaIndex).
static func credit_from(metas: MetaIndex) -> Dictionary:
	var found: Variant = metas.first_read("CREDIT", _credit_read)
	return found if found != null else {}


## What a CREDIT line says ([member credit]), or null for one it is not.
static func _credit_read(said: String) -> Variant:
	var json := JSON.new()
	if not said.begins_with("{") or json.parse(said) != OK or not json.data is Dictionary:
		return null
	var out: Dictionary = {}
	for key: String in ["by", "licence", "page", "from", "name"]:
		var value: Variant = (json.data as Dictionary).get(key)
		if value is String and not (value as String).is_empty():
			out[key] = (value as String).replace("\n", " ").left(200)
	if not str(out.get("page", "")).begins_with("https://"):
		out.erase("page")
	return out


## Who a model's text says laid its parts ([member made_with]), or empty
## when it does not say.
static func made_in(text: String) -> String:
	return made_from(MetaIndex.of_text(text))


static func made_from(metas: MetaIndex) -> String:
	var found: Variant = metas.first_read("MADE", _made_read)
	return str(found) if found != null else ""


static func _made_read(said: String) -> Variant:
	return said if said in MADE_WAYS else null


## The link a model's text says it is shared at, or empty.
static func share_in(text: String) -> String:
	return share_from(MetaIndex.of_text(text))


static func share_from(metas: MetaIndex) -> String:
	return _link_from(metas, "SHARE")


## Which version of that link a model's text says it was copied from, or 0.
static func remix_version_in(text: String) -> int:
	return remix_version_from(MetaIndex.of_text(text))


static func remix_version_from(metas: MetaIndex) -> int:
	var found: Variant = metas.first_read("REMIX_VERSION", _version_read)
	return int(found) if found != null else 0


static func _version_read(said: String) -> Variant:
	return said.to_int() if RegEx.create_from_string("^[1-9][0-9]{0,5}$").search(said) != null \
		else null


## The link a model's text says it was copied from, or empty.
static func remix_in(text: String) -> String:
	return remix_from(MetaIndex.of_text(text))


static func remix_from(metas: MetaIndex) -> String:
	return _link_from(metas, "REMIX")


## The first of the model's own lines of [param word] that says a link's ten
## letters and digits, or "".
static func _link_from(metas: MetaIndex, word: String) -> String:
	var found: Variant = metas.first_read(word, _link_read)
	return str(found) if found != null else ""


static func _link_read(said: String) -> Variant:
	return said if RegEx.create_from_string("^[A-Za-z0-9]{10}$").search(said) != null else null


## [param name], or the first of "name (copy)", "name (copy 2)"… that no
## saved model has yet: so a copy never writes over one of the person's own.
func unused_name(name: String) -> String:
	var tried: String = name
	var n: int = 1
	while FileAccess.file_exists(saved_path(tried)):
		tried = "%s (copy)" % name if n == 1 else "%s (copy %d)" % [name, n]
		n += 1
	return tried


## On the web, tell the page a file was written, so it can watch for it
## to reach the browser's storage (the shell's brickworksWrote).
##
## user:// there is IndexedDB, written by the engine on its own schedule:
## a save reached it 25 to 52 s after Save on a loaded machine, and a tab
## closed before then lost the save. The page knows when it has really
## landed; the app says "saved" only then (stored), and the page warns
## before a tab with a write still on its way is closed.
##
## Landed means these [param bytes]: the page is told their SHA-256 and
## counts the write stored only once the browser's copy hashes the same. By
## length and time alone, an older copy of the same length (a brick moved
## one stud, a colour changed) was taken for it (pfrev2, 2026-11-30).
static func _tell_page_wrote(path: String, bytes: PackedByteArray) -> void:
	if OS.has_feature("web"):
		_tell_page_wrote_as(path, bytes.size(), sha256_of(bytes))


## [method _tell_page_wrote] of bytes hashed already, on the worker that
## wrote them ([method _made_on_worker]): [param size] of them, and their
## hex SHA-256 [param sha].
static func _tell_page_wrote_as(path: String, size: int, sha: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.brickworksWrote && window.brickworksWrote(%s, %d, %s)"
		% [JSON.stringify(ProjectSettings.globalize_path(path)), size, JSON.stringify(sha)], true)


## The hex SHA-256 of [param bytes], as the page hashes the browser's copy
## of a file ([method _tell_page_wrote]).
static func sha256_of(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


## Whether a file written here has reached the browser's storage. Always
## true off the web, where a written file is on disk.
static func stored(path: String) -> bool:
	if not OS.has_feature("web"):
		return true
	var answer: Variant = JavaScriptBridge.eval(
		"window.brickworksStored ? window.brickworksStored(%s) : true"
		% JSON.stringify(ProjectSettings.globalize_path(path)), true)
	return answer == null or bool(answer)


static func _count_bricks(path: String) -> int:
	return count_in(FileAccess.get_file_as_string(path))


## How many bricks a model's text opens as, counted the way the app counts
## the model on the baseplate: each copy of a sub-model as the parts in
## it. The Open list counted a sub-model's reference as a brick and its
## parts once however many copies there were, and said "My House — 14
## bricks" of a house the app called 13 (brickworks.diy, 2026-10-12).
## Not the lines inside a part the file carries: a made 2 x 7 brick is
## twenty-odd references to studs and tubes, and one brick.
static func count_in(text: String) -> int:
	# Each section by its name: the files its lines refer to, and whether
	# it declares a part. The model is the first FILE section, empty or not,
	# as LdrModel.parse reads it, or the lines of a file with none: the first
	# with any lines, it was a sub-model nothing places, after a model left
	# empty, and a model of no parts was counted as that one's (sfreview F2).
	var refs: Dictionary = {}
	var is_part: Dictionary = {}
	var order: Array[String] = []
	var name: String = ""
	var named: bool = false     ## the section being read is a FILE section
	var model: Variant = null   ## the first FILE section's name
	var lines := PackedStringArray()
	var head := PackedStringArray()
	var blocks: Dictionary = {}
	for raw: String in (text + "\n0 NOFILE").split("\n"):
		# Trimmed of LDraw's space alone, as LdrModel.parse trims a line: by
		# the engine's strip_edges, a reference to a sub-model named in
		# control characters lost its name, and its parts were not counted
		# (ofcheck F3: names2, 31 of the 32 the open has).
		var line: String = raw.lstrip(LdrModel.SPACE).rstrip(LdrModel.SPACE)
		# Each section keyed as the open keys it (LdrModel.section_key): the
		# first block of a name the one a reference means, and the model's
		# own by none, so a later block of its name is that one.
		var word: String = LdrModel.section_word(raw) if line.begins_with("0") else ""
		if word == "FILE" or word == "NOFILE":
			if (named or not lines.is_empty()) and not refs.has(name):
				refs[name] = lines
				is_part[name] = LdrModel.declares_part(head)
				order.append(name)
			if named and model == null:
				model = name
			named = word == "FILE"
			name = LdrModel.section_key(raw, blocks) if named else ""
			lines = PackedStringArray()
			head = PackedStringArray()
			continue
		if head.size() < 16:
			head.append(line)
		if line.begins_with("1"):
			var fields: PackedStringArray = LdrModel._fields(line)
			if fields.size() >= 15 and fields[0] == "1":
				lines.append(LdrModel._key(LdrModel.reference_of(raw)))
	if model != null:
		return _bricks_in(model, refs, is_part, 0)
	if order.is_empty():
		return 0
	return _bricks_in(order[0], refs, is_part, 0)


static func _bricks_in(section: String, refs: Dictionary, is_part: Dictionary,
		depth: int) -> int:
	var count: int = 0
	for named: String in refs[section]:
		if depth < 32 and refs.has(named) and named != section and not bool(is_part[named]):
			count += _bricks_in(named, refs, is_part, depth + 1)
		else:
			count += 1
	return count


## Keep a name to something that can be a filename on every platform. And a
## name made so is made again the same: every check that a file's name is the
## app's own (a restore's, a rename's) asks that of it. Every run of spaces is
## one, and none is left at either end after the cut to 60 either. One
## replace of two spaces left two of three ("A   B" was saved as "A  B"),
## and a cut at a space left one at the end; such a file's own name was not
## its own, and every restore refused it (rfrev2 L1). Letters of any script,
## numbers, spaces, - and _, and the marks people name builds with
## ([constant NAME_MARKS]).
static func _safe_name(name: String) -> String:
	return _name_with(name, NAME_MARKS)


## The marks a model's name keeps besides letters, numbers, spaces, - and _
## (keepA, uxaudit15 #8): "Robin's tower", "Dad’s house", "Bricks & more",
## "Tower (big), v2!". Rename refused them all ("A name is letters, numbers,
## spaces, - and _"), and a Save dropped them from the file's name. Each is
## one a file's name holds on Windows, macOS and Linux and in a browser's
## storage, as the account's row takes it (api/models.js NAME_BAD,
## account_models_name), and goes in a link's query once encoded (its
## callers' uri_encode). No "." (Windows takes "x." for "x", and a name
## ending in one is no file there), nor : / \ * ? " < > |, which a system
## refuses.
const NAME_MARKS := "'’&,!()"


## [method _safe_name] as it was to rel-m503, with none of [constant
## NAME_MARKS]: "Robin's tower" saved then is the file "Robins tower.ldr",
## which [method saved_path] goes on finding under its name.
static func _safe_name_unmarked(name: String) -> String:
	return _name_with(name, "")


## [param name]'s letters, numbers, spaces, - and _, and those of [param
## marks]: every run of spaces one, none at either end, at most 60.
static func _name_with(name: String, marks: String) -> String:
	var out: String = ""
	for character: String in name.strip_edges():
		if character.is_valid_identifier() or character in " -_" or (not marks.is_empty() and character in marks):
			out += character
		elif character.to_lower() != character.to_upper() or character.is_valid_int():
			out += character
	return " ".join(out.split(" ", false)).substr(0, 60).strip_edges()


## [method _safe_name] as it was before restorefix3: one replace of two spaces,
## and a cut to 60 that could end in a space. The name of a file saved then,
## which [method saved_path] goes on finding.
static func _safe_name_was(name: String) -> String:
	var out: String = ""
	for character: String in name.strip_edges():
		if character.is_valid_identifier() or character in " -_":
			out += character
		elif character.to_lower() != character.to_upper() or character.is_valid_int():
			out += character
	return out.strip_edges().replace("  ", " ").substr(0, 60)
