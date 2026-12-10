## Build together: two people build one model at once, live, each in their
## own browser or desktop app (File, Build together…; api/together.js,
## supabase/together.sql, docs/TOGETHER.md).
##
## The owner starts a session and is given a link; a signed-in person who
## opens it joins, and is given the model as it began and every change since.
## From then on every change either side makes to a part (put down, moved,
## turned, painted, taken off, put in a sub-model or a step) is sent as the
## part's whole state, by an id the session gives it (a uid: who first put
## it down and a count), and the server numbers every change in one order.
##
## Each side puts the numbered changes down in that order, and keeps its own
## changes shown until they come back numbered: a part another moved while
## mine was on its way stays where I put it until mine is numbered, and ends
## where the later of the two put it. So a part two people move at once
## settles the same way on both sides, and once nothing is on its way the
## model is the same everywhere, part for part, and its file byte for byte.
##
## Undo is each person's own. A step undone puts back the parts it changed,
## as they were, only where they are still as that step left them: a part
## somebody else has changed since is theirs now, and is left, and the line
## says so. Nobody's undo takes back anybody else's part.
##
## Each person sees where the others are working, in a colour each: their
## pointer, the parts they have selected outlined, and Follow on a name
## takes this view where theirs goes until the person moves it themselves.
## Comments pinned to parts (PinnedComments) go as the model's own state do.
## What is on its way when a page goes is kept with the tab and sent again
## when it comes back, and sent as the page goes too; a model too big for
## one request starts in parts.
##
## Nothing here runs outside a session: _process returns at once.
class_name Together
extends Node

## The owner took [param who] out ([method remove]): their name, and how many
## parts they put down that are still in the model, theirs to keep or take
## away ([method take_away]).
signal removed(who: String, name: String, parts: int)

## The session started, joined, ended or left, or who is in it changed.
signal changed
## Something to say on the status line: another side changed a part this
## side was changing, an undo left a part somebody changed since.
signal said(words: String)
## A session that was open to watchers ended: {watch, peak, model}, as the
## server said it (api/together.js end). Main keeps it as a version in the
## model's log (Share progress) when the model is shared.
signal watched_ended(watched: Dictionary)

var world: BrickWorld
var builder: Builder
var store: ModelStore
var account: Account
var bar: ModelBar
## The view, whose framing the owner's session carries to whoever joins.
var camera: CadCamera
var base_url: String = ""
## More headers for every request: a probe's pass through a protected
## preview deployment (src/dev/together_probe.gd).
var extra_headers: PackedStringArray = PackedStringArray()

## In a session now (asleep out of one, Wake: a session begun wakes it).
var live: bool = false
## This side started it.
var owns: bool = false
## The session's link, to send to the other person.
var link: String = ""
## Who is in it, as the server says: [{who, name, owner, me, here}].
var people: Array = []
## Why the last session stopped, for the panel to say.
var ended_words: String = ""
## Building now (buildlive): the owner's session open to watchers, at a
## page of its own (/live/<watch>) listed first in the home feed and on
## their profile: {watch, link, watchers}, or {} while it is not.
var watch: Dictionary = {}
## Who asked to build from the watch page and has no seat yet, the oldest
## first: [{who, name}]. A watcher's line and ask come in the session's log
## from the client "watching", each with its name as "~by".
var asks: Array = []
const WATCHING := "watching"
## The last change number put down here.
var seq: int = 0
## The time from a change sent here to its number coming back, in ms, the
## last [constant TIMES_KEPT]: the panel and tools/web/together_flow.mjs.
var round_trips: Array[int] = []
const TIMES_KEPT := 200

## In as a guest (togetherguest, api/together.js guest_join): {pass, client,
## name} as the server gave them, {} with an account. Held for the session
## only: never kept with the tab or the app.
var guest: Dictionary = {}
## Whether the owner turned the link off (op=link): nobody new joins by it.
var link_off: bool = false
## Who put each part down, by the client its uid begins with (a uid is its
## first client and a count): that client's who, learnt from the changes as
## they come (api/together.js authorOf); and each who's name as last heard,
## kept after they go, so their parts stay named as theirs.
var _who_of_client: Dictionary = {}
var _names_seen: Dictionary = {}
## Guests whose first part the owner was told of, by who.
var _first_part_said: Dictionary = {}
var _token: String = ""
var _client: String = ""
var _cid: int = 0
var _next_uid: int = 0
var _generation: int = -1
## The session, begun with [member _generation] (Builder.carry): another side's
## change lands as it, on its model (Builder.on), refused in another.
var _by: Builder.Intent = Builder.Intent.new()
## brick id -> uid, and uid -> brick id.
var _uids: Dictionary = {}
var _ids: Dictionary = {}
## uid -> state as the numbered changes have it, every side the same.
var _confirmed: Dictionary = {}
## uid -> state as this world has it: what a change here is told from.
var _shown: Dictionary = {}
## This side's changes not yet back numbered, oldest first: [{cid, changes,
## at}]. The first [member _in_flight] of them are on their way.
var _pending: Array = []
var _in_flight: int = 0
## uid -> state of a part another side put down whose geometry is still on
## its way here (the web fetches what it has not got).
var _awaiting: Dictionary = {}
## uid -> the model store's own of a part on its way here as this side
## joined (ModelStore.awaited, LdrModel.Placement): put down by the session
## as it comes, where the session has it then, and the store's let go
## (ModelStore.session_puts). Landed by both, each such part came twice
## here, and the second copy went to every side as a part of this one's.
var _held_by_store: Dictionary = {}
## The whole model's move (Motions.moved) here as the session began here,
## and as the session last had it: a drive kept here moves the parts on their
## way with the model ([method _diff]), as it moves every part here.
var _moved_base := Transform3D.IDENTITY
var _moved_seen := Transform3D.IDENTITY
## Each person's own steps: [{forward: {uid: state}, back: {uid: state}}].
var _undo: Array = []
var _redo: Array = []
var _open_back: Dictionary = {}
var _open_forward: Dictionary = {}
var _open_at: int = 0
var _heard: Array = []
var _polling: int = 0
var _seen: String = ""
var _sending: bool = false
## uid -> this side's last change to it as it came back numbered: {"at": when,
## "was": the session's state before it, "now": its own}. Another's change to
## it numbered within [constant OVERTAKEN_MS] of it that undid it was made
## without seeing it (a change takes about that long to reach the other
## side), and is said, so a change overtaken is never silent (_overtook).
var _mine_at: Dictionary = {}
const OVERTAKEN_MS := 1500

## What the model is besides its parts, carried the same way, each by a key
## of its own with its words as the file has them (_meta_now): its name, the
## floor, the colours of hidden parts, motions, the booklet's looks, the
## steps of sub-assembly copies, sections broken out, and the lights placed
## in it (SceneLights, as JSON in the file's coordinates); and the drives
## kept since the session began, the whole model's move (_moved_words),
## which no file has. And "~part:<id>":
## the LDraw files of a part made in the app, sent once with the first part
## of it put down, so the other side can draw it.
const META_KEYS: Array[String] = ["~title", "~floor", "~hidden", "~motions", "~looks",
	"~unit_steps", "~broken",
	# lights (APP_UX5 #7): the lights placed in the model.
	"~lights",
	# drive3 (drvcheck3 T): the whole model's move by the drives kept.
	"~moved"]
## And each sub-model's own lights and views (BrickWorld.section_lines), a key
## each, "~sublines:<its name>", as a comment pinned to a part is: sent with
## the change that renames, makes or takes one apart, so both sides write the
## same. Up to 2026-11-11 none were carried, and the other side's file had
## none after a rename; then one key held them all, and of two people
## changing two sub-models' at once the later took the other's back (pccheck
## T2), and an Undo found the key changed since and left its lines out while
## it took the light it had moved out of the model's (T4).
const SUBLINES_KEY := "~sublines:"
## And where the frame those are in stands for each copy (BrickWorld
## .section_frames), a key each, "~frame:<its path>": part of the copy, sent
## with the change that moves, makes, renames or takes it apart. Up to
## 2026-11-12 each sub-model's key held every copy's frame, and of two people
## moving two copies of one at once the later put the other's frame back
## where it had been: its lights stood 12 LDU off its parts on both sides
## (pc2check T6), and an undo of a take-apart doubled its light (T7).
const FRAME_KEY := "~frame:"
const MADE_PART := "~part:"
## A comment pinned to a part, a key each (PinnedComments.session_words), so
## two people pinning at once both keep theirs.
const PIN_KEY := "~pin:"
## How often the model's own state is read for a change of it.
const META_MS := 250
var _meta_at: int = 0
var _parts_sent: Dictionary = {}
## A part made in the app by an older one (whose names two people's parts
## can share) goes to the session under a name of its text
## (CustomParts.carried_name) and comes back to its own: each side reads the
## session's names as its own parts (moulds4). Up to then a joiner who had
## another part of the same name drew theirs as the joiner's, and a save
## wrote the joiner's over it. Name here -> the session's, and back; an
## older app's own name for its part, other than the one here, -> the name
## it was given here.
var _wire_of: Dictionary = {}
var _local_of: Dictionary = {}

## The highest cid put down of each copy: a send taken twice (its answer lost
## on the way back, sent again) is put down once, the same everywhere.
var _last_cid: Dictionary = {}

## The chat, oldest first: [{who, name, text, mine}]. Why this person may not
## chat, in words, or "" (api/together.js: comments' rule, and an account
## under 13 is not shown it).
var messages: Array = []
var chat_words: String = ""
const MESSAGES_KEPT := 200

## Where each other person is working, drawn in the view: who -> a marker.
var _markers: Dictionary = {}
## The parts each other person has selected, outlined in their colour as
## this side's own selection is in yellow: who -> a SelectionOutline, and
## who -> the brick ids it outlines.
var _outlines: Dictionary = {}
var _outlined: Dictionary = {}
var _point_at: int = 0
var _pointed: Variant = null
## Sends of this side's point on their way. A part pointed out, or taken
## back, goes at once beside one still out: behind it, it waited out that
## send's whole trip, 120-240 ms of the live site's under load, where a
## person puts the pointer on the part and presses Alt-W at once (pointfix,
## 2026-11-15). The server keeps the later of two (api/together.js point);
## sent while another was out, the point is sent once more after both, so
## whichever the server had last, it has this one's.
var _pointing: int = 0
var _overlapped: bool = false
const POINT_MS := 250
## A pointer that leaves the model is said gone only once it has stayed off
## it this long. Crossing a gap between two parts, it went out and came back
## on the others' screens, each a frame of their own: on a page drawing the
## rich car in software, half a second each, the second waiting for the
## first (presence, 2026-10-30: 33 of 40 moves on the rich car).
const OFF_MS := 250
var _off_at: int = -1
## The others' dots, this many texture pixels across, drawn at a fixed size
## on the screen as their names are.
const DOT_PIXELS := 32
const POINTER_PIXEL := 0.0012
## The most of this side's selection the others are shown.
const SELECTED_SENT := 500
## Whose view this side follows (their who), or "": Follow on their name.
## Followed until this person moves the view themselves, or they leave.
var following: String = ""
## The view as this side last set it to theirs: anything else is a move of
## this person's own.
var _follow_set: Variant = null
var _followed: Variant = null
## Where the view is drawn, for the frame and the line said while following
## (Main's model column); unset, nothing is drawn.
var banner_parent: Control = null
var _banner: PanelContainer
var _banner_words: Label
var _banner_frame: Panel
## The colour the frame and its name were last styled in.
var _banner_colour: Color = Color(0, 0, 0, 0)
const MARKER_COLOURS: Array[Color] = [Color("#e8590c"), Color("#1c7ed6"), Color("#2f9e44"),
	Color("#ae3ec9"), Color("#f08c00"), Color("#0c8599")]

## Whether this copy keeps the session it is in with the tab
## (TabSession.path), so a reload or a restart goes back into it by itself.
var keeps_place: bool = true
## This side's changes on their way, kept with the tab's session
## (TabSession) as they are made: in a browser the site's localStorage under
## the session's id, which the page that takes the session up next reads,
## this tab reloaded or the next tab opened after it was closed; a file of
## the session's on the desktop. That page goes back into the session and
## sends them ([method _restore_pending]). And as it goes, the page sends
## them itself (pagehide, a fetch kept alive), and the desktop app as it
## quits ([method _exit_tree]).
##
## The page's own send as it goes is not enough alone: a page closed while
## its thread is in a long frame (a model drawn in software, 600 ms and
## more) is torn down without its pagehide ever running, and what it held
## never left (tools/web/together_close.mjs, 2026-10-30: 29 of 30 lost with
## each frame held 600 ms, none since).
const PENDING_KEY := "together_pending.json"
## A change sent is a fetch kept alive past the page up to this size, so one
## on its way as the page closes still arrives. A page's fetches kept alive
## take 64 KB at most between them: the send as it goes takes the rest.
const KEPT_ALIVE_SEND := 16000
const KEPT_ALIVE_GOODBYE := 48000
## The last number the server had when this side joined: changes are sent
## once those are down, so what a page sent before it went is known first.
var _catch_up_to: int = 0
## This person's sign-in, as the last request carried it: the page's own
## send as it goes uses it.
var _session_token: String = ""
## For checks: sends held (a page about to go with changes on their way),
## and the page's own send as it goes left off.
var hold_sends: bool = false
var send_as_page_goes: bool = true
## A model's snapshot longer than this goes in parts (api/together.js
## upload), not in the start's one request: Vercel takes 4.5 MB at most.
var parts_above: int = 3_500_000
## And the most of a part; a check makes both small to send a small model
## in several.
var part_chars: int = 2_000_000
## The most of one send, in characters of its changes: a big paste went
## as one request over Vercel's limit and was sent again for ever.
const SEND_CHARS := 1_500_000
## The most parts' changes in one op: a bigger change goes as several.
const OP_PARTS := 1000

## Where the time of a change goes, for tools/web/together_timing.mjs and
## the page: the last change sent (queued, sent, answered, unix ms) and the
## last taken (the poll answered, the changes put down, how long that took),
## and the most a frame, a capture and a read of the model's own state took
## lately (ms).
var timing: Dictionary = {}
var _worst: Dictionary = {}
var _worst_at: int = 0

## A step left open this long with nothing more to it is closed: a change
## that kept no history step of the builder's (a pose, a tool's).
const STEP_IDLE_MS := 1500
const STATE_PARTS := 6


func _process(delta: float) -> void:
	if OS.has_feature("web"):
		_tell_page()
	if not live:
		if store != null and store.paced_always:
			store.paced_always = false
		# Out of a session, asleep at rest (Wake) once the page has been
		# told since the last thing that happened: a check's question
		# (brickworksTogetherAsk) and a session begun wake it.
		if not _answering and (not OS.has_feature("web") or not Wake.owed(_page_at)):
			Wake.rest(self)
		return
	store.paced_always = true
	_note_worst("frame_ms", delta * 1000.0)
	timing["autosave_ms"] = snappedf(store.last_write_ms, 0.1)
	# The model was replaced under the session: another opened, New, Clear.
	if world.generation() != _generation:
		_stop("You opened another model, so you left the session." if not owns
			else "You opened another model, so the session ended.", true)
		return
	var began: int = Time.get_ticks_usec()
	_capture()
	_note_worst("capture_ms", (Time.get_ticks_usec() - began) / 1000.0)
	if not _open_back.is_empty() and Time.get_ticks_msec() - _open_at > STEP_IDLE_MS:
		_close_step()
	_flush()
	_expire_looks()
	_point()
	_follow_step()
	# The others' selections drawn again round parts that moved.
	if not _outlined.is_empty() and world.revision != _presence_revision:
		_presence_revision = world.revision
		_outlined.clear()
		_show_presence()
	if Time.get_ticks_msec() - _healed_at > HEAL_MS:
		_healed_at = Time.get_ticks_msec()
		_heal()


## How often what this side shows is checked against what the numbered
## changes say it should be.
const HEAL_MS := 2000
var _healed_at: int = 0
var _presence_revision: int = -1
## What the last pass put back: not tried again straight after, so a state
## this side cannot show as given (a part it has no geometry for) is not put
## down every two seconds.
var _healed: Dictionary = {}


## Put back whatever this side shows that the numbered changes say otherwise
## and that no change of its own on the way explains: a part whose geometry
## came after it was put down (a part made in the app on the other side,
## built after its first part arrived), or anything else that slipped. Said
## on the console and kept in [member timing] ("healed"), so it can be named.
func _heal() -> void:
	var mended: PackedStringArray = PackedStringArray()
	var tried: Dictionary = _healed
	_healed = {}
	for uid: String in _confirmed:
		if _mine_on_the_way(uid) or _open_back.has(uid) or tried.has(uid):
			continue
		var wanted: Variant = _confirmed[uid]
		if uid.begins_with("~"):
			if _shown.get(uid) != wanted and str(wanted) != "":
				_put_meta(uid, str(wanted))
				if _shown.get(uid) == wanted:
					mended.append(uid)
			continue
		var brick_id: int = int(_ids.get(uid, 0))
		var brick: BrickWorld.Brick = world.get_brick(brick_id) if brick_id != 0 else null
		var now: Variant = state_of(brick) if brick != null else _awaiting.get(uid)
		if now != wanted:
			_put(uid, wanted)
			mended.append(uid)
	for uid: String in _shown.keys():
		if not uid.begins_with("~") and not _confirmed.has(uid) and not _mine_on_the_way(uid) \
				and not _open_back.has(uid) and _ids.has(uid) and not tried.has(uid):
			_put(uid, null)
			mended.append(uid)
	if mended.is_empty():
		return
	for uid: String in mended:
		_healed[uid] = true
	_heard = _model_now()
	timing["healed"] = int(timing.get("healed", 0)) + mended.size()
	timing["healed_last"] = Array(mended.slice(0, 8))
	print("together: put back %d part%s the numbered changes say otherwise of: %s" % [mended.size(),
		"" if mended.size() == 1 else "s", ", ".join(mended.slice(0, 8))])


## The most [param what] took in the last two seconds, kept in [member timing].
func _note_worst(what: String, ms: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _worst_at > 2000:
		timing["worst"] = _worst
		_worst = {}
		_worst_at = now
	_worst[what] = maxf(float(_worst.get(what, 0.0)), snappedf(ms, 0.1))


static func _unix_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


# -- starting, joining, ending ---------------------------------------------

## Start a session on the model on the baseplate. "" when it started, or why
## not.
## The document a live session builds in: it keeps it while the window shows
## another (documents step 4, DocRebind.holding), and its people's edits land
## there; null out of a session, when it follows the window's model.
func holds_document() -> ModelDocument:
	return world.document if live and world != null else null


func start() -> String:
	if live:
		return ""
	if account == null or not account.signed_in():
		return "Sign in to build together."
	if store.laying or not store.awaited.is_empty():
		return "The model is still opening. Try again in a moment."
	var snapshot: Dictionary = _begin_own()
	snapshot["text"] = store.to_text(store.title)
	# How the owner is looking at it, for whoever joins to open on: framed
	# on its parts alone, a joiner opened at a stud 107 pixels across on the
	# owner's gear (walk256, BT1).
	if camera != null:
		snapshot["view"] = camera.aim()
	var whole: String = JSON.stringify(snapshot, "", false, true)
	var got: Array
	if whole.length() <= parts_above:
		got = await _ask("start", {"title": store.title, "snapshot": snapshot})
	else:
		got = await _start_in_parts(snapshot, whole.length())
	if int(got[0]) != 200:
		_reset()
		return _trouble(got, "Could not start the session")
	var body: Dictionary = got[1]
	_token = str(body.get("s", ""))
	link = str(body.get("link", ""))
	chat_words = str(body.get("chat", ""))
	# Comments that may not be said to the others (chat's rule) stay in this
	# model, as they are, and out of the session's.
	var held: int = (body.get("held", []) as Array).size()
	if held > 0:
		said.emit("%s kept in your model and out of the session: %s" % [
			"A comment is" if held == 1 else "%d comments are" % held,
			chat_words if not chat_words.is_empty() else "they say something others may not be shown."])
	_keep_place()
	# Steps from before the session undo nothing in it: they would put back
	# parts somebody else may have changed since.
	builder.forget_history()
	live = true
	set_process(true)
	_heard = _model_now()
	ended_words = ""
	changed.emit()
	_poll_loop()
	return ""


## This side begun as the owner of a session on the model on the baseplate:
## a uid for every part, and the model's own state, as the snapshot has
## them ({lift, bricks, meta}).
func _begin_own() -> Dictionary:
	_reset()
	_client = _new_client()
	owns = true
	_generation = world.generation()
	_by = Builder.carry()
	# What the lift settles to later would move every part, on every side.
	store._lift_unsure = false
	_moved_base = _moved_now()
	_moved_seen = _moved_base
	var bricks: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		var uid: String = "%s.%d" % [_client, _next_uid]
		_next_uid += 1
		_map(uid, brick.id)
		var state: Array = state_of(brick)
		_shown[uid] = state
		_confirmed[uid] = state
		# By the session's name for its part (_wire_name).
		var sent: Array = state.duplicate()
		sent[0] = _wire_name(str(state[0]))
		bricks.append([uid] + sent)
	var meta: Dictionary = _meta_now()
	for key: String in meta:
		_shown[key] = meta[key]
		_confirmed[key] = meta[key]
	return {"lift": store.lift().y, "bricks": bricks, "meta": meta}


## For a probe in the real app with no server (together_pins_probe): this
## side in a session of its own whose changes are kept and never sent, and
## [param others] in it as a poll gives them ({who, name, here, at, sel,
## view}, at and sel by this side's uids, uid_of). Its uids are this side's.
func check_alone(others: Array) -> void:
	if not live:
		_begin_own()
		keeps_place = false
		hold_sends = true
		_offline = true
		_token = "probe"
		live = true
		set_process(true)
		_heard = _model_now()
	people = [{"who": "00000000", "name": "You", "me": true, "here": true, "owner": true}] + others
	_show_presence()
	changed.emit()


## A probe's session with no server: nothing asked of one.
var _offline: bool = false


## A model too big for one request: the session begun with no snapshot,
## then the snapshot's JSON sent in parts. What start answers, or the first
## trouble on the way (and the session ended then).
func _start_in_parts(snapshot: Dictionary, bytes: int) -> Array:
	var count: int = ceili(float(bytes) / part_chars)
	var meta: Dictionary = snapshot.get("meta", {}) as Dictionary
	var pins: Dictionary = {}
	for key: String in _pin_keys(snapshot):
		pins[key] = meta[key]
	var got: Array = await _ask("start", {"title": store.title, "stored": count, "bytes": bytes, "pins": pins})
	if int(got[0]) != 200:
		return got
	var token: String = str((got[1] as Dictionary).get("s", ""))
	# Its comments go in start's [pins], where the server checks them and
	# keeps them from an account under 13; none in the parts. Shorter, in as
	# many parts as start was told.
	var whole: String = JSON.stringify(_pins_out(snapshot, [], true), "", false, true)
	var size: int = ceili(float(whole.length()) / count)
	for n: int in count:
		var sent: Array = []
		for attempt: int in 3:
			sent = await _ask("upload", {"s": token, "n": n, "text": whole.substr(n * size, size)}, 90.0)
			if int(sent[0]) == 200 or int(sent[0]) in [400, 403, 404, 410, 413]:
				break
		if int(sent[0]) != 200:
			await _ask("end", {"s": token})
			return sent
	timing["parts"] = count
	return got


## The keys of the comments [param snapshot] carries.
static func _pin_keys(snapshot: Dictionary) -> Array:
	return (snapshot.get("meta", {}) as Dictionary).keys().filter(
		func(key: Variant) -> bool: return str(key).begins_with(PIN_KEY))


## [param snapshot] without the comments [param keys] name, or without any
## when [param every]: their keys, and their lines in its file (as
## api/together.js takes them out).
static func _pins_out(snapshot: Dictionary, keys: Array, every: bool = false) -> Dictionary:
	if keys.is_empty() and not every:
		return snapshot
	if every:
		keys = _pin_keys(snapshot)
	var out: Dictionary = snapshot.duplicate()
	var meta: Dictionary = (snapshot.get("meta", {}) as Dictionary).duplicate()
	for key: Variant in keys:
		meta.erase(str(key))
	out["meta"] = meta
	var text: String = str(snapshot.get("text", ""))
	if not text.contains(PinnedComments.META):
		return out
	var kept := PackedStringArray()
	for line: String in text.split("\n"):
		if line.begins_with(PinnedComments.META):
			var said: Variant = JSON.parse_string(line.substr(PinnedComments.META.length()))
			if every or not said is Dictionary or keys.has(PIN_KEY + str((said as Dictionary).get("id", ""))):
				continue
		kept.append(line)
	out["text"] = "\n".join(kept)
	return out


## A big model's snapshot, read back a part at a time; null when it could
## not be.
func _snapshot_in_parts(token: String, count: int) -> Variant:
	var whole := PackedStringArray()
	for n: int in count:
		var until: int = Time.get_ticks_msec() + 60000
		var got: Array = []
		while Time.get_ticks_msec() < until:
			got = await _ask("snapshot", {"s": token, "n": n}, 90.0)
			# Still on its way from the owner: a moment later.
			if int(got[0]) != 409 and int(got[0]) != 0:
				break
			await get_tree().create_timer(1.0).timeout
		if int(got[0]) != 200:
			return null
		whole.append(str((got[1] as Dictionary).get("text", "")))
	timing["parts"] = count
	var parsed: Variant = JSON.parse_string("".join(whole))
	return parsed if parsed is Dictionary else null


## Join by a link, or its secret alone. The model here is replaced by the
## session's (asked first when it has changes not saved, but not when
## [param rejoining]: this tab was in that session before a reload or a
## restart, and what is on its baseplate is the session's). "" when joined,
## or why not.
func join(address: String, rejoining: bool = false) -> String:
	# The join's open, carried from here past the server's answer and the
	# question to the open, whose ticket it then holds for the session's
	# changes (_by).
	var by: Builder.Intent = Builder.carry()
	var token: String = TogetherLink.secret_in(address)
	if token.is_empty():
		return "That is not a Build together link."
	if live:
		if token == _token:
			return ""
		return "Leave this session first."
	if account == null or not account.signed_in():
		return "Sign in to build together."
	# With the account: a pass from a session this side was a guest in is not it.
	guest = {}
	var got: Array = await _ask("join", {"s": token})
	if int(got[0]) != 200:
		# Ended, or this account taken out: not gone back into after a reload.
		if int(got[0]) in [403, 404, 410] and TogetherLink.secret_in(TogetherLink.kept_secret()) == token:
			_forget_place()
			_forget_pending()
		return _trouble(got, "Could not join")
	return await _joined(token, got[1], by, rejoining, {})


## Join by a link with [param name] alone, no account (togetherguest,
## api/together.js guest_join): the server checks the name as a profile's,
## gives this side a pass and a client of its own, and the model is the
## session's as [method join] makes it. "" when in, or why not, in the
## server's own words.
func join_as_guest(address: String, name: String) -> String:
	var by: Builder.Intent = Builder.carry()
	var token: String = TogetherLink.secret_in(address)
	if token.is_empty():
		return "That is not a Build together link."
	if live:
		return "" if token == _token else "Leave this session first."
	guest = {}
	var got: Array = await _ask("guest_join", {"s": token, "name": name, "device": TogetherLink.guest_device()})
	var given: Variant = (got[1] as Dictionary).get("guest") if int(got[0]) == 200 else null
	if not given is Dictionary or str((given as Dictionary).get("pass", "")).is_empty():
		if int(got[0]) == 0:
			return "Brickworks could not be reached. Try again in a moment."
		var why: String = str((got[1] as Dictionary).get("error", "")) if got[1] is Dictionary else ""
		return (why.left(1).to_upper() + why.substr(1) + ("" if why.ends_with(".") else ".")) if not why.is_empty() \
			else "Could not join just now. Try again in a minute."
	var trouble: String = await _joined(token, got[1], by, false, given)
	if not trouble.is_empty() and not live:
		guest = {}
	return trouble


## The name this side was in by as a guest before it signed in ("" for
## none): what Build together's name field offers them to keep (reds10).
var was_guest: String = ""
## Asking op=member now: a second ask waits for none.
var _becoming: bool = false
## Whether the age question was answered 13 or over when the chat words were
## last asked: answered since, they are asked again ([method become_member]).
var _chat_over_13: Variant = null


## Somebody in as a guest who signed in since (reds10): their account a member
## of the session from now on, as api/together.js member makes it, the model,
## what they put down and what is on its way all kept, never joined again.
## The guest they were has left; their parts stay named as the guest's. Chat
## opens once the account may chat (comments' rule: the age question answered,
## 13 or over), and once it has answered since, the chat words are asked
## again here. Called whenever the account changes; does nothing otherwise.
## "" when done or nothing to do, or why not.
func become_member() -> String:
	if not live or _becoming or account == null or not account.signed_in():
		return ""
	var as_guest: bool = not guest.is_empty()
	# A member already: the chat words asked again only once the age question
	# was answered since they were last said, as no poll says them again.
	if not as_guest and (chat_words.is_empty() or account.over_13 != true or _chat_over_13 == true):
		return ""
	_becoming = true
	var token: String = _token
	var asked: Dictionary = {"s": token}
	if as_guest:
		asked["pass"] = str(guest.get("pass", ""))
	_chat_over_13 = account.over_13
	var got: Array = await _ask("member", asked)
	_becoming = false
	if not live or token != _token:
		return ""
	if int(got[0]) != 200:
		return _trouble(got, "Could not keep you in with your account")
	var body: Dictionary = got[1]
	if as_guest:
		# What is on its way goes as the guest sent it, under their pass; from
		# here on what this side puts down comes from the account's client,
		# and is named as theirs (authorOf).
		while _sending and live:
			await get_tree().process_frame
		if not live or token != _token:
			return ""
		was_guest = str(guest.get("name", ""))
		guest = {}
		_session_token = await account.access_token()
		_client = _new_client()
		_keep_place()
		# A poll waiting with the pass is let go; the next asks as the account.
		_poll_loop()
	people = TogetherWords.people(body.get("people"))
	_seen = str(body.get("seen", ""))
	chat_words = str(body.get("chat", ""))
	changed.emit()
	if as_guest:
		said.emit(String(TranslationServer.translate(
			"You're in with your account now: everything you put down is still here, named as yours.")) \
			if chat_words.is_empty() else String(TranslationServer.translate(
			"You're in with your account now. Chat opens once you answer one question.")))
	elif chat_words.is_empty():
		said.emit(String(TranslationServer.translate("Chat is open: say hello to the others.")))
	return ""


## In: the session's model opened here as [param body] (a join's answer) has
## it, as a guest when [param as_guest] is their pass ({} for an account).
func _joined(token: String, body: Dictionary, by: Builder.Intent, rejoining: bool, as_guest: Dictionary) -> String:
	# A guest's pass for what is asked before it is in (a big model's parts).
	guest = as_guest
	var snapshot: Variant = body.get("snapshot")
	if snapshot is Dictionary and (snapshot as Dictionary).has("stored"):
		# A big model's comments are the session's, checked by the server and
		# none to an account under 13; whatever its parts hold, none from them.
		var pins: Variant = (snapshot as Dictionary).get("pins", {})
		snapshot = await _snapshot_in_parts(token, int((snapshot as Dictionary)["stored"]))
		if snapshot is Dictionary:
			snapshot = _pins_out(snapshot, [], true)
			var meta: Dictionary = (snapshot as Dictionary).get("meta", {}) as Dictionary
			for key: Variant in (pins if pins is Dictionary else {}):
				if str(key).begins_with(PIN_KEY) and (pins as Dictionary)[key] is String:
					meta[str(key)] = (pins as Dictionary)[key]
			snapshot["meta"] = meta
	if not snapshot is Dictionary:
		return "The session sent no model."
	var title: String = str(body.get("title", "Model"))
	if bar != null and not rejoining \
			and not await bar.ask_to_replace("“%s” to build together" % title, by):
		return "Not joined: the model here is kept."
	var text: String = str((snapshot as Dictionary).get("text", ""))
	if bar != null:
		var opened: Dictionary = ModelBar.refused_open(await Builder.on_wait(by,
			bar.open_text_with_progress.bind(text, title)))
		if not str(opened["error"]).is_empty():
			return "Could not open the session's model: %s" % opened["error"]
	else:
		var opened: Dictionary = await store.open_text_fetched(by, text, title)
		if not str(opened["error"]).is_empty():
			return "Could not open the session's model: %s" % opened["error"]
	# Parts on their way, and a big model laid over frames, down first.
	var until: int = Time.get_ticks_msec() + 90000
	while (store.laying or not store.awaited.is_empty()) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	# The session's model, as the open left it: another opened meanwhile is
	# never joined to it.
	if not by.admitted():
		return "Not joined: %s" % ModelDocument.last_refusal
	_reset()
	_client = _new_client()
	# A guest's changes come from the client the server gave them, which no
	# account's is: each side knows a guest's part by it.
	guest = as_guest
	if not guest.is_empty():
		_client = str(guest.get("client", _client))
	owns = bool(body.get("owner", false))
	_token = token
	link = str(body.get("link", ""))
	_generation = world.generation()
	_by = by
	store._lift_unsure = false
	_lay_snapshot(snapshot as Dictionary)
	# Sent once what the server had as this side joined is down here.
	_catch_up_to = int(body.get("seq", 0))
	if rejoining:
		_restore_pending()
	# Its floor laid, as any model opened is, and the view on it as the
	# owner had it when the session began.
	if bar != null:
		bar.opened.emit(world.brick_count())
	if camera != null:
		camera.aim_at((snapshot as Dictionary).get("view"))
	builder.forget_history()
	people = TogetherWords.people(body.get("people"))
	_seen = str(body.get("seen", ""))
	chat_words = str(body.get("chat", ""))
	_chat_over_13 = account.over_13 if account != null and guest.is_empty() else null
	_keep_place()
	live = true
	set_process(true)
	_heard = _model_now()
	ended_words = ""
	changed.emit()
	_poll_loop()
	return ""


## The changes this tab had on their way when it went, as it kept them
## ([method _keep_pending]): sent again as the same copy (its client and
## counts), so one the server numbered before the page went is known by its
## count and put down once, and shown here at once over the session's.
func _restore_pending() -> void:
	var words: String = _kept_pending_words()
	var kept: Variant = JSON.parse_string(words) if not words.is_empty() else null
	if not kept is Dictionary or str((kept as Dictionary).get("s", "")) != _token:
		_forget_pending()
		return
	var client: String = str(kept.get("client", ""))
	if RegEx.create_from_string("^[a-z0-9]{6,16}$").search(client) == null:
		return
	_client = client
	_cid = int(kept.get("cid", 0))
	_next_uid = maxi(_next_uid, int(kept.get("next_uid", 0)))
	var restored: int = 0
	for item: Variant in kept.get("ops", []):
		if not item is Dictionary or not (item as Dictionary).get("changes") is Dictionary:
			continue
		# Kept by the session's names (_keep_pending): read as here.
		var changes: Dictionary = _local_changes((item as Dictionary)["changes"])
		_pending.append({"cid": int(item.get("cid", 0)), "changes": changes, "at": Time.get_ticks_msec(),
			"queued": _unix_ms()})
		for uid: String in changes:
			if uid == "~chat" or uid.begins_with(MADE_PART):
				if uid.begins_with(MADE_PART):
					_add_made(uid.substr(MADE_PART.length()), str(changes[uid]))
				continue
			if uid.begins_with("~"):
				_put(uid, changes[uid])
			else:
				var state: Variant = _as_state(changes[uid])
				if state != null or changes[uid] == null:
					_put(uid, state)
			restored += 1
	timing["restored"] = restored
	if restored > 0:
		said.emit("Sent again: %s you changed just before the page went." % _parts(restored))


## The owner ends the session for everyone; the model stays the owner's, and
## saves as it always does.
func end() -> void:
	if not live or not owns:
		return
	var token: String = _token
	var watched: bool = not watch.is_empty()
	_capture()
	await _flush_all()
	_stop("You ended the session. The model is yours, as it always was.")
	var got: Array = await _ask("end", {"s": token})
	var answer: Variant = got[1].get("watched") if int(got[0]) == 200 else null
	if answer is Dictionary:
		watched_ended.emit(answer)
	elif watched:
		watched_ended.emit({})


## Leave the session; the model as it stands stays on this baseplate.
func leave() -> void:
	if not live:
		return
	if owns:
		await end()
		return
	var token: String = _token
	_capture()
	await _flush_all()
	_stop("You left the session. What was built is still here, as yours to keep or not.")
	await _ask("leave", {"s": token})


## The owner takes [param who] out of the session: refused from then on (a
## guest from that device or address too). Their parts stay, named as
## theirs, until the owner takes them away ([method take_away], offered by
## [signal removed]).
func remove(who: String) -> void:
	if not live or not owns:
		return
	var name: String = _name_of(who)
	var got: Array = await _ask("remove", {"s": _token, "who": who})
	if int(got[0]) != 200:
		# Said, never let go of quietly: the × pressed and nothing changed
		# read as done (togetherguest's flow, a sign-in check timed out).
		said.emit(_trouble(got, "Could not take %s out" % name))
		return
	people = TogetherWords.people((got[1] as Dictionary)["people"]) \
		if (got[1] as Dictionary).has("people") else people
	changed.emit()
	removed.emit(who, name, parts_of(who).size())


## The bricks [param who] put down that are still in the model.
func parts_of(who: String) -> Array[int]:
	var out: Array[int] = []
	if who.is_empty():
		return out
	for uid: String in _ids:
		if str(_who_of_client.get(uid.get_slice(".", 0), "")) == who and world.get_brick(int(_ids[uid])) != null:
			out.append(int(_ids[uid]))
	return out


## The owner's choice once [param who] is out: every part they put down that
## is still in the model taken off, as one step of the owner's own (their
## Undo puts them back). How many went.
func take_away(who: String) -> int:
	if not live or not owns:
		return 0
	var bricks: Array[int] = parts_of(who)
	if bricks.is_empty():
		return 0
	builder.clear_selection()
	for brick_id: int in bricks:
		builder.select_brick(brick_id, true)
	var done: int = builder.remove_selection()
	builder.clear_selection()
	_edited()
	return done


## Who put [param uid]'s part down, as the others are shown them ("" when it
## was there as the session began, or is not known here).
func made_by(uid: String) -> String:
	var who: String = str(_who_of_client.get(uid.get_slice(".", 0), ""))
	return str(_names_seen.get(who, "")) if not who.is_empty() else ""


## The owner turns the link off (nobody new joins by it, with an account or
## without) or on again. "" when done, or why not.
func set_link_off(off: bool) -> String:
	if not live or not owns:
		return ""
	var got: Array = await _ask("link", {"s": _token, "off": off})
	if int(got[0]) != 200:
		return _trouble(got, "Could not change the link")
	link_off = off
	changed.emit()
	return ""


func _stop(words: String, tell_server: bool = false) -> void:
	var token: String = _token if not _offline else ""
	var was_owner: bool = owns
	live = false
	watch = {}
	asks = []
	_forget_place()
	_forget_pending()
	following = ""
	_show_presence()
	# The points put away by that; their outlines' targets let go of too,
	# as _expire_looks runs only in a session.
	for who: String in _look_outlines.keys():
		_let_go_of_look_outline(who)
	_show_banner()
	ended_words = words
	_polling += 1
	# Steps from the session undo nothing after it: other people's parts.
	builder.forget_history()
	said.emit(words)
	changed.emit()
	if tell_server and not token.is_empty():
		await _ask("end" if was_owner else "leave", {"s": token})


func _reset() -> void:
	live = false
	owns = false
	link = ""
	guest = {}
	was_guest = ""
	_chat_over_13 = null
	link_off = false
	_who_of_client.clear()
	_names_seen.clear()
	_first_part_said.clear()
	_made_by_at = []
	_made_by_kept = {}
	watch = {}
	asks = []
	people = []
	seq = 0
	_token = ""
	_cid = 0
	_next_uid = 0
	_uids.clear()
	_ids.clear()
	_confirmed.clear()
	_shown.clear()
	_pending.clear()
	_in_flight = 0
	_awaiting.clear()
	for uid: String in _held_by_store:
		store.session_puts(_held_by_store[uid], false)
	_held_by_store.clear()
	_moved_base = Transform3D.IDENTITY
	_moved_seen = Transform3D.IDENTITY
	_undo.clear()
	_redo.clear()
	_open_back.clear()
	_open_forward.clear()
	_seen = ""
	_polling += 1
	_page_poll = -1
	_mine_at.clear()
	_parts_sent.clear()
	_wire_of.clear()
	_local_of.clear()
	_last_cid.clear()
	messages.clear()
	chat_words = ""
	_pointed = null
	_off_at = -1
	_look = {}
	_look_due = false
	for key: String in _looks.keys():
		_drop_look(key)
	for who: String in _look_outlines.keys():
		_let_go_of_look_outline(who)
	_looks_heard.clear()
	following = ""
	_catch_up_to = 0
	_offline = false
	round_trips.clear()


static func _new_client() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(5)
	var out: String = ""
	for b: int in bytes:
		out += "%02x" % b
	return out


# -- a part's state ----------------------------------------------------------

## What a part is, as the session sends it: [part, colour, its transform as
## 12 numbers, group, unit, step].
static func state_of(brick: BrickWorld.Brick) -> Array:
	return [brick.part_id, brick.color_code, numbers_of(brick.transform), brick.group, brick.unit, brick.step]


## [param t]'s 12 numbers, in a state's order ([method transform_of]'s).
static func numbers_of(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]


static func transform_of(numbers: Array) -> Transform3D:
	var n: Array = numbers
	return Transform3D(Basis(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]),
		Vector3(n[6], n[7], n[8])), Vector3(n[9], n[10], n[11]))


## [param given] as JSON gave it back: its numbers as numbers, so it
## compares equal to one read off a part here. Null for anything that is
## not a part's state: its part a name of the library's, its colour and step
## numbers, its place 12 finite numbers.
static func _as_state(given: Variant) -> Variant:
	if not given is Array or (given as Array).size() != STATE_PARTS:
		return null
	var s: Array = given
	if not TogetherWords.part_named(s[0]) or not TogetherWords.number(s[1], 2147483647.0) \
			or not TogetherWords.numbers(s[2], 12) or not s[3] is String or not s[4] is String \
			or (s[3] as String).length() > 200 or (s[4] as String).length() > 400 \
			or not TogetherWords.number(s[5], 2147483647.0):
		return null
	var numbers: Array = []
	for value: Variant in s[2]:
		numbers.append(float(value))
	var at: Transform3D = transform_of(numbers)
	# A part at no size is no part (LdrModel.has_size): an older build that
	# opened 42125-1 had five, and sent them on.
	if not LdrModel.has_size(at.basis):
		return null
	# Its numbers as a part here holds them. JSON reads some back a hair
	# off the ones sent (0.9879999756813049 as ...482), so a part tilted
	# off the square, put down where the session had it, then read off,
	# was not what it had been given: a redo after a drive's undo, for one
	# who had joined, left a steering's four parts behind, "changed since"
	# (drvcheck3 T).
	return [s[0], int(s[1]), numbers_of(at), s[3], s[4], int(s[5])]


## The session's name for the part [param part] here ([member _wire_of]).
func _wire_name(part: String) -> String:
	if not part.begins_with("bw-") or builder == null or builder.library == null:
		return part
	if not _wire_of.has(part):
		var wire: String = CustomParts.carried_name(builder.library, part)
		_wire_of[part] = wire
		if wire != part:
			_local_of[wire] = part
	return _wire_of[part]


## The part here of the session's name [param wire] ([member _local_of]).
func _local_name(wire: String) -> String:
	if _local_of.has(wire):
		return _local_of[wire]
	if not wire.begins_with("bw-") or builder == null or builder.library == null:
		return wire
	var part: String = CustomParts.local_name(builder.library, wire)
	if part != wire:
		_local_of[wire] = part
	return part


## [param changes] as the session has them: each part's state by the
## session's name for its part. A copy: the changes kept here stay as here.
func _wire_changes(changes: Dictionary) -> Dictionary:
	var out: Dictionary = changes
	for uid: String in changes:
		var state: Variant = changes[uid]
		if state is Array and not uid.begins_with("~") and not (state as Array).is_empty() \
				and (state as Array)[0] is String:
			var wire: String = _wire_name((state as Array)[0])
			if wire != (state as Array)[0]:
				if is_same(out, changes):
					out = changes.duplicate()
				var given: Array = (state as Array).duplicate()
				given[0] = wire
				out[uid] = given
	return out


## [param changes] from the session as here: each part's state by the name
## of its part here. A copy.
func _local_changes(changes: Dictionary) -> Dictionary:
	var out: Dictionary = changes
	for uid: String in changes:
		var state: Variant = changes[uid]
		if state is Array and not uid.begins_with("~") and not (state as Array).is_empty() \
				and (state as Array)[0] is String:
			var part: String = _local_name((state as Array)[0])
			if part != (state as Array)[0]:
				if is_same(out, changes):
					out = changes.duplicate()
				var given: Array = (state as Array).duplicate()
				given[0] = part
				out[uid] = given
	return out


func _map(uid: String, brick_id: int) -> void:
	_uids[brick_id] = uid
	_ids[uid] = brick_id


func _unmap(uid: String) -> void:
	_uids.erase(_ids.get(uid, 0))
	_ids.erase(uid)


static func _place_key(at: Vector3) -> String:
	return "|%d,%d,%d" % [roundi(at.x * 10.0), roundi(at.y * 10.0), roundi(at.z * 10.0)]


## The model's parts as the session began, matched to the parts the file
## opened here (by part, colour, sub-model and nearest place), so what the
## file carries beyond its parts (sub-models, motions, the floor) is the
## file's. Then each set exactly as the owner had it, and the lift too.
func _lay_snapshot(snapshot: Dictionary) -> void:
	Builder.on(_by, ModelDocument.edit_world.bind(world, "together", _lay_snapshot_now.bind(snapshot)))


func _lay_snapshot_now(snapshot: Dictionary) -> void:
	# A part of the model's that an older app named as one of this side's
	# opened here under a name of its own (ModelStore.renamed): the session's
	# name for it is that one here.
	for old: String in store.renamed:
		_local_of[old] = store.renamed[old]
	var lift_here: float = store.lift().y
	var lift_there: float = float(snapshot.get("lift")) \
		if TogetherWords.number(snapshot.get("lift")) else 0.0
	var candidates: Dictionary = {}
	# And by where each stands, so a part is found at once where the file
	# put it: looked for among every part of its kind, 25,600 plates took a
	# joiner 68 s.
	var placed: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if store.scenery.has(brick.id):
			continue
		var key: String = "%s|%d|%s" % [brick.part_id, brick.color_code, brick.unit]
		if not candidates.has(key):
			candidates[key] = []
		(candidates[key] as Array).append(brick.id)
		var where: String = key + _place_key(brick.transform.origin - Vector3(0, lift_here, 0))
		if not placed.has(where):
			placed[where] = []
		(placed[where] as Array).append(brick.id)
	var taken: Dictionary = {}
	# The parts the file has still on their way here, by kind, each where
	# it stands as the model opened: the session's own, put down by it.
	var waiting: Dictionary = {}
	if store._awaited_in == world.generation():
		for placement: LdrModel.Placement in store.awaited:
			var key: String = "%s|%d|%s" % [placement.part_id, placement.color_code, placement.unit]
			if not waiting.has(key):
				waiting[key] = []
			(waiting[key] as Array).append(placement)
	var unmatched: Array = []
	for entry: Variant in snapshot.get("bricks", []):
		if not entry is Array or (entry as Array).size() != STATE_PARTS + 1 \
				or not TogetherWords.uid(entry[0]):
			continue
		var uid: String = entry[0]
		var state: Variant = _as_state((entry as Array).slice(1))
		if state == null:
			continue
		# Its part by its name here (_local_name).
		state[0] = _local_name(str(state[0]))
		var at: Transform3D = transform_of(state[2])
		var key: String = "%s|%d|%s" % [state[0], state[1], state[4]]
		var best: int = 0
		var best_off: float = INF
		var looked: Array = placed.get(key + _place_key(at.origin - Vector3(0, lift_there, 0)), [])
		for pass_n: int in 2:
			for brick_id: int in looked:
				if taken.has(brick_id):
					continue
				var here: Transform3D = world.get_brick(brick_id).transform
				var off: float = (here.origin - Vector3(0, lift_here, 0)).distance_to(
					at.origin - Vector3(0, lift_there, 0)) + (here.basis.x - at.basis.x).length() \
					+ (here.basis.y - at.basis.y).length() + (here.basis.z - at.basis.z).length()
				if off < best_off:
					best_off = off
					best = brick_id
			if best != 0 and best_off < 2.0:
				break
			# Not where the file had it: the nearest of its kind.
			looked = candidates.get(key, [])
		if best != 0 and best_off < 2.0:
			taken[best] = true
			_map(uid, best)
		else:
			unmatched.append([uid, key, at])
		_put(uid, state)
		_confirmed[uid] = state
	for one: Array in unmatched:
		_pair_waiting(str(one[0]), waiting.get(one[1], []), one[2], lift_here, lift_there)
	# What the file has on its way that the owner's model has not: off, as
	# a part of it here is.
	for key: String in waiting:
		for placement: LdrModel.Placement in waiting[key]:
			store.drop_awaited(placement)
	# What the file had that the owner's model has not: off.
	for key: String in candidates:
		for brick_id: int in candidates[key]:
			if taken.has(brick_id):
				continue
			builder.lattice.release(brick_id)
			world.remove_brick(brick_id)
	if store._opened_in == world.generation():
		store._lifted_by = lift_there
	# The model's own state as the owner had it, exactly: where each copy's
	# lights stand as theirs do, none found here by reading the file; the
	# drives kept since the session began on the move this side opened with.
	_moved_base = _moved_now()
	_moved_seen = _moved_base
	var meta: Dictionary = snapshot.get("meta", {}) as Dictionary
	if meta.keys().any(func(key: Variant) -> bool: return str(key).begins_with(FRAME_KEY)):
		world.section_frames = {}
	for key: String in meta:
		if _carried(key):
			_put_meta(key, str(meta[key]))
			_confirmed[key] = str(meta[key])
	var now: Dictionary = _meta_now()
	for key: String in now:
		_shown[key] = now[key]


## [param uid], a part of the session's not found here as this side
## joined, paired with the one of [param waiting] (the model store's parts of
## its kind on their way, taken from it) nearest [param at]: the same part.
## One the session is still waiting for, the session puts down; one it has
## put down already, the store has no more on its way.
func _pair_waiting(uid: String, waiting: Array, at: Transform3D, lift_here: float, lift_there: float) -> void:
	var best: LdrModel.Placement = null
	var nearest: float = INF
	for placement: LdrModel.Placement in waiting:
		var off: float = (store.awaited_at(placement).origin - Vector3(0, lift_here, 0)).distance_to(
			at.origin - Vector3(0, lift_there, 0))
		if off < nearest:
			nearest = off
			best = placement
	if best == null:
		return
	waiting.erase(best)
	if _awaiting.has(uid):
		_held_by_store[uid] = best
		store.session_puts(best, true)
	else:
		store.drop_awaited(best)


# -- changes made here --------------------------------------------------------

func _model_now() -> Array:
	return [world.revision, builder.history_depth(), builder.last_step()]


## An edit made here that waits for its sub-model's other copies to follow
## it at the frame's end (Main._edited_soon), followed now, or taken back
## where a copy cannot take it (Assemblies.after_edit): () -> void, Main's.
var settle_edit: Callable = Callable()


## What changed in the model since it was last looked at, told from what the
## session last had: sent, and kept for this side's undo. An edit still to be
## followed by its copies is followed first, so one they refuse is taken back
## before it is ever sent, and one they take goes with their change
## (followfix). Waiting for the frame's end instead sent a tool's change a
## frame after the tool's answer.
func _capture() -> void:
	if settle_edit.is_valid():
		settle_edit.call()
	var now: Array = _model_now()
	if not _heard.is_empty() and now[0] == _heard[0] and now[1] == _heard[1] \
			and is_same(now[2], _heard[2]):
		# Nothing of the parts: the model's own state, now and then (a name
		# typed changes no part).
		if Time.get_ticks_msec() - _meta_at > META_MS:
			var meta_only: Dictionary = _diff({})
			if not meta_only.is_empty():
				_note_step(meta_only)
				_queue(meta_only)
				_close_step()
		return
	var stepped: bool = _heard.is_empty() or now[1] != _heard[1] or not is_same(now[2], _heard[2])
	# A step of the builder's can change what the world keeps no event for
	# (a part's sub-model, its step): every part looked at then.
	var touched: Variant = null if stepped \
		else _touched_since(int(_heard[0]) if not _heard.is_empty() else -1)
	_heard = now
	var changes: Dictionary = _diff(touched)
	if not changes.is_empty():
		_note_step(changes)
		_queue(changes)
	# A step of the builder's ended: one undo for all of it.
	if stepped and not _open_back.is_empty():
		_close_step()


## The bricks the world says changed since [param revision], or null when it
## cannot say (its history trimmed, or a change it keeps no event for).
func _touched_since(revision: int) -> Variant:
	if revision < 0:
		return null
	var count: int = world.revision - revision
	if count <= 0:
		return {}
	if count > world.history.size() or not world.keeps_history:
		return null
	var out: Dictionary = {}
	for n: int in range(world.history.size() - count, world.history.size()):
		var event: Dictionary = world.history[n]
		if str(event.get("op", "")) == "clear":
			return null
		if event.has("id"):
			out[int(event["id"])] = true
	return out


## {uid: state | null} for what differs from what the session had, among
## [param touched] (brick ids), or every part when that is null. A part put
## down here is given a uid of this side's.
func _diff(touched: Variant) -> Dictionary:
	var changes: Dictionary = {}
	var ids: Array = (touched as Dictionary).keys() if touched is Dictionary else []
	if touched == null:
		for brick: BrickWorld.Brick in world.bricks():
			ids.append(brick.id)
		# Parts gone, the whole way round.
		for uid: String in _shown.keys():
			if uid.begins_with("~"):
				continue
			var brick_id: int = int(_ids.get(uid, 0))
			if brick_id == 0 or world.get_brick(brick_id) == null:
				if not _awaiting.has(uid):
					changes[uid] = null
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var uid: String = str(_uids.get(brick_id, ""))
		if brick == null:
			if not uid.is_empty() and _shown.has(uid):
				changes[uid] = null
			continue
		if store.scenery.has(brick_id):
			continue
		if uid.is_empty():
			uid = "%s.%d" % [_client, _next_uid]
			_next_uid += 1
			_map(uid, brick_id)
		var state: Array = state_of(brick)
		if _shown.get(uid) != state:
			changes[uid] = state
	for uid: String in changes:
		if changes[uid] == null:
			_shown.erase(uid)
			_unmap(uid)
		else:
			_shown[uid] = changes[uid]
	_follow_drive(changes)
	# A part made in the app goes with its first part put down: its files.
	var made: Array = []
	for uid: String in changes:
		if changes[uid] is Array:
			var part: String = str((changes[uid] as Array)[0])
			if not _parts_sent.has(part) and not builder.library.custom_source(part).is_empty():
				_parts_sent[part] = true
				made.append(part)
	# Under the session's name for it (_wire_name), its files named so.
	for part: String in made:
		var carried: Array = CustomParts.carried_files(builder.library, part)
		changes[MADE_PART + _wire_name(part)] = var_to_str(carried[1])
	# And what the model is besides its parts, when it may have changed.
	if touched == null or Time.get_ticks_msec() - _meta_at > META_MS:
		_meta_at = Time.get_ticks_msec()
		var reading: int = Time.get_ticks_usec()
		var meta: Dictionary = _meta_now()
		_note_worst("meta_ms", (Time.get_ticks_usec() - reading) / 1000.0)
		for key: String in meta:
			if _shown.get(key) != meta[key]:
				changes[key] = meta[key]
				_shown[key] = meta[key]
		# A pin taken back here (its pinning undone), or a sub-model's lights
		# and views gone with it: "" to the others.
		for key: String in _shown.keys():
			if (key.begins_with(PIN_KEY) or key.begins_with(SUBLINES_KEY)
					or key.begins_with(FRAME_KEY)) and not meta.has(key) and str(_shown[key]) != "":
				changes[key] = ""
				_shown[key] = ""
	return changes


## A drive kept here since the session last had the model's whole move
## (Motions.moved): each part still on its way here moved into [param
## changes] by it, as the drive moved every part here. Left where they
## were, they stayed where the model had stood on every side, and came
## down there.
func _follow_drive(changes: Dictionary) -> void:
	var now: Transform3D = _moved_now()
	if now.is_equal_approx(_moved_seen):
		return
	var lifted := Transform3D(Basis.IDENTITY, store.lift())
	var by: Transform3D = lifted * now * _moved_seen.affine_inverse() * lifted.affine_inverse()
	_moved_seen = now
	for uid: String in _awaiting.keys():
		var s: Array = (_awaiting[uid] as Array).duplicate()
		s[2] = numbers_of(by * transform_of(s[2]))
		_awaiting[uid] = s
		_shown[uid] = s
		changes[uid] = s


## [param changes] into the step this side's next undo takes back: what each
## part was before the step, and what the step left it.
func _note_step(changes: Dictionary) -> void:
	for uid: String in changes:
		if uid.begins_with(MADE_PART):
			continue
		if not _open_back.has(uid):
			_open_back[uid] = _was(uid)
		_open_forward[uid] = changes[uid]
	_open_at = Time.get_ticks_msec()
	_redo.clear()


## What [param uid] was before the change being noted: the last state the
## session had of it, from the step open or the steps before, or null.
func _was(uid: String) -> Variant:
	for n: int in range(_pending.size() - 1, -1, -1):
		var earlier: Dictionary = (_pending[n] as Dictionary)["changes"]
		if earlier.has(uid):
			return earlier[uid]
	return _confirmed.get(uid)


func _close_step() -> void:
	if _open_back.is_empty():
		return
	_undo.append({"back": _open_back, "forward": _open_forward})
	_open_back = {}
	_open_forward = {}


func _queue(changes: Dictionary) -> void:
	# Comments alone (_talks), and a big change as several of OP_PARTS parts,
	# the model's own state and a made part's files with the first. What the
	# session's server does not carry stays here (_drop_unknown).
	var parts: Array = []
	var first: Dictionary = {}
	var pins: Dictionary = {}
	for key: String in changes:
		if key.begins_with("~") and not _carried_here(key):
			# Kept here alone ([method _drop_unknown]). Up to 2026-11-11 an
			# undo found no state of it before the step and put none: undoing
			# a Make took the sub-model's lights out of this side's own file.
			_confirm(key, changes[key])
			continue
		if key.begins_with(PIN_KEY):
			pins[key] = changes[key]
		elif key.begins_with("~"):
			first[key] = changes[key]
		else:
			parts.append(key)
	var ops: Array = []
	var n: int = 0
	while n < parts.size() or (ops.is_empty() and not first.is_empty()):
		var op: Dictionary = first if ops.is_empty() else {}
		for uid: String in parts.slice(n, n + OP_PARTS):
			op[uid] = changes[uid]
		n += OP_PARTS
		ops.append(op)
	if not pins.is_empty():
		ops.append(pins)
	for op: Dictionary in ops:
		_pending.append({"cid": _cid, "changes": op, "at": Time.get_ticks_msec(), "queued": _unix_ms()})
		_cid += 1
	_keep_pending()


## Send what is waiting, as one request, unless one is on its way.
func _flush() -> void:
	if _sending or _in_flight >= _pending.size() or hold_sends or seq < _catch_up_to:
		return
	_sending = true
	# A chat line or a pinned comment goes alone, so one refused takes
	# nothing else with it; and no more than SEND_CHARS at once.
	var going: Array = []
	var chars: int = 0
	for n: int in range(_in_flight, mini(_pending.size(), _in_flight + 200)):
		var op: Dictionary = _pending[n]
		var talk: bool = _talks(op["changes"])
		var size: int = JSON.stringify(op["changes"]).length()
		if not going.is_empty() and (talk or chars + size > SEND_CHARS):
			break
		going.append({"cid": op["cid"], "changes": _wire_changes(op["changes"])})
		chars += size
		if talk:
			break
	_in_flight += going.size()
	var token: String = _token
	var keys: Dictionary = {}
	for op: Dictionary in going:
		for key: String in op["changes"]:
			keys[key.left(12) if key.begins_with("~") else "part"] = true
	var sent: Dictionary = {"cid": going[-1]["cid"], "queued": int((_pending[_in_flight - 1] as Dictionary)
		.get("queued", 0)), "sent": _unix_ms(), "ops": going.size(), "keys": keys.keys(),
		"bytes": JSON.stringify(going).length()}
	var got: Array = await _ask("send", {"s": token, "client": _client, "ops": going})
	sent["answered"] = _unix_ms()
	timing["sent"] = sent
	if token != _token or not live:
		_sending = false
		return
	var code: int = int(got[0])
	if code == 410 or code == 403 or code == 404:
		_sending = false
		_stop(_refused_words(code, got))
		return
	if code == 422 and going.size() == 1 and _talks(going[0]["changes"]):
		# A chat line or a comment refused (under 13, words a stranger may
		# not be shown): said, not sent again, and a comment put back as the
		# session has it.
		_pending.remove_at(_in_flight - 1)
		_in_flight -= 1
		_sending = false
		var why: String = _refused_words(code, got)
		chat_words = why if why.contains("13") else chat_words
		for key: String in going[0]["changes"]:
			if key.begins_with(PIN_KEY) and not _mine_on_the_way(key):
				_put(key, _confirmed.get(key, ""))
		_keep_pending()
		said.emit(why)
		changed.emit()
		return
	if code != 200:
		# Not taken: sent again, from the first not numbered, in a moment.
		_in_flight = maxi(0, _in_flight - going.size())
		var refused: Array = _refused_key(got) if code == 400 else []
		if not refused.is_empty() and (_drop_unknown(str(refused[1])) if refused[0] == "unknown"
				else _drop_long(str(refused[1]))):
			# A key of the model's own state the session's server does not
			# know (a newer build's, on an older server): left out from now,
			# said once, and the rest sent at once. Up to 2026-11-11 it was
			# sent again, refused again, every second, and nothing after it
			# arrived (pccheck). One it knows, longer than it keeps: that
			# change of it alone, said once.
			_sending = false
			_flush()
			return
		said.emit("Could not reach the session; trying again.")
		await get_tree().create_timer(1.0).timeout
		_sending = false
		return
	_sending = false
	# What was changed meanwhile goes now, not at the next frame: a frame
	# drawn in software is 600 ms and more, all of it a change not yet on
	# its way if the page is closed.
	_flush()


## The model's own state the session's server does not carry, by the start
## of its keys ("~sublines:"), each refused once (_drop_unknown): never sent.
var _not_carried: Dictionary = {}


## The key of the model's own state a 400 named: ["unknown", it] for no
## state the server knows (api/together.js checkOps: "that is not a part's
## state: <its first 20 characters>"), ["long", it] for a value of one longer
## than it keeps ("that is too long to carry: <the key>"); [] for any other
## refusal. Up to 2026-11-12 a value too long had the first answer, and a
## sub-model's lights and views past 200,000 characters stopped every
## sub-model's from being sent (pc2check T9).
static func _refused_key(got: Array) -> Array:
	var why: String = str((got[1] as Dictionary).get("error", "")) if got[1] is Dictionary else ""
	for pair: Array in [["unknown", "that is not a part's state: "], ["long", "that is too long to carry: "]]:
		if why.begins_with(str(pair[1])):
			var key: String = why.substr(str(pair[1]).length()).strip_edges()
			return [pair[0], key] if key.begins_with("~") else []
	return []


## Every change of [param named]'s kind (the key the server named, cut
## short: those that begin as it does, or as far as its ":") taken out of
## what is not yet numbered, and none sent from now ([member _not_carried]),
## said once. False when there is nothing to take out: then it is sent
## again as any refusal is.
func _drop_unknown(named: String) -> bool:
	if named.is_empty():
		return false
	var kind: String = named.substr(0, named.find(":") + 1) if named.contains(":") else named
	# A sub-model's lights and views and where they stand for each copy are
	# one thing to carry: neither without the other.
	var kinds: Array = [SUBLINES_KEY, FRAME_KEY] if kind in [SUBLINES_KEY, FRAME_KEY] else [kind]
	var dropped: bool = false
	for n: int in range(_in_flight, _pending.size()):
		var changes: Dictionary = (_pending[n] as Dictionary)["changes"]
		for key: String in changes.keys():
			if kinds.any(func(one: String) -> bool: return key.begins_with(one)):
				# Kept here alone from now: as it is here is as the session has
				# it, so an undo puts back what it was here (_was).
				_confirm(key, changes[key])
				changes.erase(key)
				dropped = true
	for n: int in range(_pending.size() - 1, _in_flight - 1, -1):
		if ((_pending[n] as Dictionary)["changes"] as Dictionary).is_empty():
			_pending.remove_at(n)
	if not dropped:
		return false
	if not _not_carried.has(kinds[0]):
		said.emit(TogetherWords.not_carried(kinds[0]))
	for one: String in kinds:
		_not_carried[one] = true
	_keep_pending()
	return true


## The changes of [param named], a key the session's server keeps but not
## as long as this side has it, taken out of what is not yet numbered and
## kept here alone, said once for it. False when there is none to take out.
## A change of it later is sent, and taken out so, again.
func _drop_long(named: String) -> bool:
	var dropped: bool = false
	for n: int in range(_in_flight, _pending.size()):
		var changes: Dictionary = (_pending[n] as Dictionary)["changes"]
		if changes.has(named):
			_confirm(named, changes[named])
			changes.erase(named)
			dropped = true
	for n: int in range(_pending.size() - 1, _in_flight - 1, -1):
		if ((_pending[n] as Dictionary)["changes"] as Dictionary).is_empty():
			_pending.remove_at(n)
	if not dropped:
		return false
	if not _too_long.has(named):
		said.emit(TogetherWords.too_long(named))
	_too_long[named] = true
	_keep_pending()
	return true


## The keys [method _drop_long] has said of.
var _too_long: Dictionary = {}


## Whether [param key] is one the session's server was found not to carry.
func _carried_here(key: String) -> bool:
	for kind: String in _not_carried:
		if key.begins_with(kind):
			return false
	return true


## Whether [param changes] are words to the others (a chat line, a comment),
## which go alone and may be refused.
static func _talks(changes: Dictionary) -> bool:
	if changes.has("~chat"):
		return true
	for key: String in changes:
		if key.begins_with(PIN_KEY):
			return true
	return false


func _flush_all() -> void:
	var until: int = Time.get_ticks_msec() + 8000
	while live and (_sending or _in_flight < _pending.size()) and Time.get_ticks_msec() < until:
		_flush()
		await get_tree().process_frame


## The most the desktop app's quit waits for its changes on their way to be
## taken.
const GOODBYE_MS := 3000


## The desktop app quitting (its window closed, File, Quit) with changes on
## their way: sent in the quit itself, as a page sends them as it goes,
## since nothing awaited finishes then. Kept in the session's file until
## the server has them, so if this fails the app sends them when it is
## next opened.
func _exit_tree() -> void:
	if OS.has_feature("web") or not live or not send_as_page_goes or _session_token.is_empty():
		return
	_capture()
	if _pending.is_empty():
		return
	var ops: Array = []
	for op: Dictionary in _pending:
		ops.append({"cid": op["cid"], "changes": _wire_changes(op["changes"])})
	var began: int = Time.get_ticks_msec()
	var code: int = _send_now(JSON.stringify({"s": _token, "client": _client, "ops": ops}, "", false, true))
	print("Build together: %d change%s on their way sent as the app quit: %s in %d ms" % [ops.size(),
		"" if ops.size() == 1 else "s", "taken" if code == 200 else "not taken (%d), kept for next time" % code,
		Time.get_ticks_msec() - began])
	if code == 200:
		_forget_pending()


## [param body] to op=send, the answer waited for here (GOODBYE_MS at most):
## its status, or 0.
func _send_now(body: String) -> int:
	var where: Dictionary = Streamer.split_url("%s/api/together?op=send" % base_url)
	var client := HTTPClient.new()
	var until: int = Time.get_ticks_msec() + GOODBYE_MS
	if client.connect_to_host(where["host"], where["port"], TLSOptions.client() if where["tls"] else null) != OK:
		return 0
	while client.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING] \
			and Time.get_ticks_msec() < until:
		client.poll()
		OS.delay_msec(5)
	var headers := PackedStringArray(["authorization: " + _authorization(_session_token),
		"content-type: application/json"])
	headers.append_array(extra_headers)
	if client.get_status() != HTTPClient.STATUS_CONNECTED \
			or client.request(HTTPClient.METHOD_POST, where["path"], headers, body) != OK:
		client.close()
		return 0
	while client.get_status() == HTTPClient.STATUS_REQUESTING and Time.get_ticks_msec() < until:
		client.poll()
		OS.delay_msec(5)
	var code: int = client.get_response_code() if client.has_response() else 0
	client.close()
	return code


# -- changes from the session -------------------------------------------------

func _poll_loop() -> void:
	_polling += 1
	var mine: int = _polling
	var token: String = _token
	while live and mine == _polling:
		var got: Array = await _ask("poll", {"s": token, "after": seq, "seen": _seen}, 30.0)
		if not live or mine != _polling:
			return
		var code: int = int(got[0])
		if code == 200:
			var body: Dictionary = got[1]
			var polled: int = _unix_ms()
			if bool(body.get("ended", false)):
				_stop("The owner ended the session. What was built is still here: a copy, yours to keep or not."
					if not owns else "The session has ended.")
				return
			if body.has("chat") and str(body["chat"]) != chat_words:
				chat_words = str(body["chat"])
				changed.emit()
			_heard_people(body, polled)
			var ops: Array = body.get("ops", []) as Array
			var taking: int = Time.get_ticks_usec()
			_take(ops)
			if not ops.is_empty():
				timing["taken"] = {"seq": int((ops[-1] as Dictionary).get("seq", 0)), "polled": polled,
					"applied": _unix_ms(), "take_ms": snappedf((Time.get_ticks_usec() - taking) / 1000.0, 0.1),
					"server": body.get("at", 0)}
			continue
		if code == 410 or code == 403 or code == 404:
			_stop(_refused_words(code, got))
			return
		await get_tree().create_timer(1.0).timeout


## Who is in it and where each is working, as the server said it at
## [param polled] (unix ms): a poll's answer, or a line of one still waiting
## (_on_page_heard).
func _heard_people(body: Dictionary, polled: int) -> void:
	_seen = str(body.get("seen", _seen))
	var now: Array = TogetherWords.people(body["people"]) if body.has("people") else people
	if now == people:
		return
	# A pointer moving is the view's; the panel redraws only for who is in
	# it, and whether each is here.
	var before: String = _people_words(people)
	people = now
	# Each name kept past their going: their parts stay named as theirs.
	for person: Variant in people:
		var shown: String = str((person as Dictionary).get("name", ""))
		_names_seen[str(person.get("who", ""))] = shown + (" (guest)" if bool(person.get("guest", false)) else "")
	timing["people_heard"] = polled
	timing["people_said"] = body.get("at", 0)
	# Another's doing, drawn as this person's own input is, held or not.
	GpuFence.answer()
	_show_presence()
	# A check reads the page as the dots move, not a frame later.
	if OS.has_feature("web"):
		_tell_page()
	if _people_words(people) != before:
		changed.emit()


## Numbered changes, put down in their order. Another side's change to a part
## this side has a change of its own on the way for waits: it is shown once
## this side's is numbered after it, or not at all if this side's comes later.
func _take(ops: Array) -> void:
	# What changed here this frame first, so it is not taken for theirs.
	_capture()
	var shown_again: Dictionary = {}
	var popped: bool = false
	for item: Variant in ops:
		if not item is Dictionary or not (item as Dictionary).get("changes", {}) is Dictionary:
			continue
		var op: Dictionary = item
		var number: int = int(op.get("seq", 0))
		if number <= seq:
			continue
		seq = number
		var changes: Dictionary = op.get("changes", {})
		# A send taken twice: its second time is nothing, on every side.
		var from: String = str(op.get("client", ""))
		var cid_now: int = int(op.get("cid", -1))
		if cid_now <= int(_last_cid.get(from, -1)):
			continue
		_last_cid[from] = cid_now
		# Whose client this is: every part whose uid begins with it is theirs.
		if from != WATCHING and not str(op.get("who", "")).is_empty():
			_who_of_client[from] = str(op.get("who", ""))
			if from != _client:
				_tell_first_part(str(op.get("who", "")), changes)
		if changes.has("~chat"):
			_heard_chat(op, from == _client)
		if from == WATCHING:
			_heard_watcher(op)
		# A part made in the app, before any part of it is put down.
		for key: String in changes:
			if key.begins_with(MADE_PART):
				_add_made(key.substr(MADE_PART.length()), str(changes[key]))
		# Each part by its name here (_local_name), this side's own too.
		changes = _local_changes(changes)
		if from == _client:
			var cid: int = int(op.get("cid", -1))
			while not _pending.is_empty() and int((_pending[0] as Dictionary)["cid"]) <= cid:
				var done: Dictionary = _pending.pop_front()
				_in_flight = maxi(0, _in_flight - 1)
				popped = true
				if int(done["cid"]) == cid:
					round_trips.append(Time.get_ticks_msec() - int(done["at"]))
					if round_trips.size() > TIMES_KEPT:
						round_trips.pop_front()
			for uid: String in changes:
				if uid == "~chat" or uid.begins_with(MADE_PART):
					continue
				var before: Variant = _confirmed.get(uid)
				_confirm(uid, changes[uid])
				# Sent before this page went and came back (_restore_pending):
				# not shown here yet, so put down as another's.
				if number <= _catch_up_to:
					shown_again[uid] = true
				else:
					_mine_at[uid] = {"at": Time.get_ticks_msec(), "was": before,
						"now": _confirmed.get(uid)}
			continue
		var overtaken: Array = []
		for uid: String in changes:
			if uid == "~chat" or uid.begins_with(MADE_PART):
				continue
			_confirm(uid, changes[uid])
			shown_again[uid] = true
			# Mine came back a moment ago and theirs, numbered after it,
			# undid it: theirs stands, and the person is told so.
			if _overtook(uid):
				overtaken.append(uid)
		for words: String in TogetherWords.overtaken(_name_of(str(op.get("who", ""))), overtaken):
			said.emit(words)
	var later: Array = []
	for uid: String in shown_again:
		if _mine_on_the_way(uid):
			continue
		if uid.begins_with("~"):
			later.append(uid)
			continue
		_put(uid, _confirmed.get(uid))
	# The model's own state after its parts: a floor is laid round them.
	for uid: String in later:
		_put(uid, _confirmed.get(uid))
	if not shown_again.is_empty():
		_heard = _model_now()
		builder._living_selection()
	if popped:
		_keep_pending()


## Whether another side's change to [param uid], just confirmed here, came
## within [constant OVERTAKEN_MS] of this side's own to it and undid what that
## did: a part's state not keeping a word of it that mine changed, the model's
## own state not what mine made it. Another's change made after it saw mine,
## keeping it, is theirs to make and said by nobody. Up to 2026-11-11 any
## change of theirs to it in that time was "a part you had just changed",
## said for every one: the model's lights, a sub-model's lights and views, a
## change made on top of mine (pccheck).
func _overtook(uid: String) -> bool:
	var mine: Variant = _mine_at.get(uid)
	if not mine is Dictionary:
		return false
	_mine_at.erase(uid)
	if Time.get_ticks_msec() - int((mine as Dictionary)["at"]) >= OVERTAKEN_MS:
		return false
	var made: Variant = (mine as Dictionary)["now"]
	var was: Variant = (mine as Dictionary)["was"]
	var theirs: Variant = _confirmed.get(uid)
	# What mine made new (a part put down, a comment pinned, a sub-model's
	# lines first given) another changes only once they have it: on top of
	# mine. Resolving a comment just pinned was said as overtaking it.
	if theirs == made or was == null or (was is String and (was as String).is_empty()):
		return false
	if uid.begins_with("~") or not made is Array or not theirs is Array or not was is Array \
			or (was as Array).size() != (made as Array).size():
		return true
	for n: int in (made as Array).size():
		if (made as Array)[n] != (was as Array)[n] and (theirs as Array)[n] != (made as Array)[n]:
			return true
	return false


## The owner told, once, when a guest's first part lands: what they put down
## is named as theirs (togetherguest).
func _tell_first_part(who: String, changes: Dictionary) -> void:
	if not owns or _first_part_said.has(who) or not bool(_person(who).get("guest", false)):
		return
	for key: String in changes:
		if not key.begins_with("~") and changes[key] != null:
			_first_part_said[who] = true
			said.emit(String(TranslationServer.translate(
				"%s put down their first part. Each one they add is named as theirs.")) % _name_of(who))
			return


static func _people_words(list: Array) -> String:
	return JSON.stringify(list.map(func(one: Variant) -> Array:
		var person: Dictionary = one
		return [person.get("who"), person.get("name"), person.get("here"), person.get("owner")]))


func _name_of(who: String) -> String:
	for person: Variant in people:
		if str((person as Dictionary).get("who", "")) == who:
			return str((person as Dictionary).get("name", "Someone"))
	return "Someone"


func _confirm(uid: String, given: Variant) -> void:
	if uid.begins_with("~"):
		if _carried(uid):
			_confirmed[uid] = str(given) if given != null else ""
		return
	if not TogetherWords.uid(uid):
		return
	var state: Variant = _as_state(given)
	if state == null:
		_confirmed.erase(uid)
	else:
		_confirmed[uid] = state


func _mine_on_the_way(uid: String) -> bool:
	for op: Dictionary in _pending:
		if (op["changes"] as Dictionary).has(uid):
			return true
	return false


## Set [param uid] in the world to [param state] (null: taken off), past the
## builder's history: another side's change is not this side's to undo.
func _put(uid: String, state: Variant) -> void:
	Builder.on(_by, ModelDocument.edit_world.bind(world, "together", _put_now.bind(uid, state)))


func _put_now(uid: String, state: Variant) -> void:
	# Another's change, past this side's history: a save works the model
	# out, never writes the file as it was opened (ModelStore._moment).
	world.outside += 1
	# And a person's, as one at this side's hand is (Builder.person_changes):
	# with no step here, BestOfTwo's second took a partner's part laid on the
	# first for the first's and swapped it away (tfqrev2 F3).
	builder.person_changes += 1
	if uid.begins_with("~"):
		_put_meta(uid, str(state) if state != null else "")
		return
	var brick_id: int = int(_ids.get(uid, 0))
	var brick: BrickWorld.Brick = world.get_brick(brick_id) if brick_id != 0 else null
	if state == null:
		_awaiting.erase(uid)
		_let_store_go(uid)
		if brick != null:
			builder.lattice.release(brick_id)
			world.remove_brick(brick_id)
			builder.selection.erase(brick_id)
		_unmap(uid)
		_shown.erase(uid)
		return
	var s: Array = state
	var at: Transform3D = transform_of(s[2])
	if brick != null and brick.part_id != str(s[0]):
		builder.lattice.release(brick_id)
		world.remove_brick(brick_id)
		_unmap(uid)
		brick = null
	if brick == null:
		brick_id = _scenery_at(str(s[0]), int(s[1]), at)
		if brick_id != 0:
			# The floor's own plate made part of the model on the other side:
			# the same plate here, not a second one on it.
			store.scenery.erase(brick_id)
		else:
			brick_id = world.add_brick(str(s[0]), int(s[1]), at)
		if brick_id == 0:
			# Its geometry is on its way: put down when it comes.
			_awaiting[uid] = s
			_shown[uid] = s
			if builder.library != null:
				builder.library.want([str(s[0])], true)
				if not builder.library.fetched.is_connected(_on_fetched):
					builder.library.fetched.connect(_on_fetched)
			return
		_awaiting.erase(uid)
		brick = world.get_brick(brick_id)
		brick.group = str(s[3])
		brick.unit = str(s[4])
		brick.step = int(s[5])
		_let_store_go(uid, brick)
		if builder.lattice.boxes_of(brick_id).is_empty():
			builder.register(brick_id, brick.part_id, brick.transform)
		_map(uid, brick_id)
	else:
		if brick.transform != at:
			builder.lattice.release(brick_id)
			world.move_brick(brick_id, at)
			builder.register(brick_id, brick.part_id, at)
		if brick.color_code != int(s[1]):
			world.recolor_brick(brick_id, int(s[1]))
		brick.group = str(s[3])
		brick.unit = str(s[4])
		brick.step = int(s[5])
	_shown[uid] = state_of(brick)


## [param uid] put down by the session as [param brick], or taken off: the
## model store has its own of it on its way no more ([member
## _held_by_store]). Put down, it is the file's line, as the store would
## have put it down (ModelStore.place_awaited): without its origin a save
## wrote it as a part put down here, a line of its own.
func _let_store_go(uid: String, brick: BrickWorld.Brick = null) -> void:
	if not _held_by_store.has(uid):
		return
	var placement: LdrModel.Placement = _held_by_store[uid]
	if brick != null:
		brick.origin = placement.origin
		placement.landed = brick.id
	store.drop_awaited(placement)
	_held_by_store.erase(uid)


func _on_fetched(part_id: String) -> void:
	if not live:
		return
	for uid: String in _awaiting.keys():
		var s: Array = _awaiting[uid]
		if str(s[0]) == part_id:
			_put(uid, s)
	# A lock of a part that was on its way holds from now (jointlock).
	if world.motions != null and not world.motions.locks.is_empty():
		world.motions.find_lock_parts(world, store.lift())
	_heard = _model_now()


# -- the model's own state, besides its parts ----------------------------------

## What the model is besides its parts, as words: each as the file has it, or
## as Godot writes the value (var_to_str), the same on every side.
func _meta_now() -> Dictionary:
	return {
		"~title": store.title,
		"~floor": store.model_floor.whole_words() if store.model_floor != null else "",
		"~hidden": var_to_str(store.hidden_scheme),
		# Not as a save rebases them (ModelStore._motion_lines): that
		# measures each joint on the model, and four times a second it held
		# a software-drawn browser's frames for seconds. Each side's save
		# rebases the same motions on the same model the same way.
		"~motions": _motion_words(),
		"~moved": _moved_words(),
		"~looks": var_to_str(world.step_looks),
		"~unit_steps": var_to_str(world.unit_steps),
		"~broken": _broken_words(),
		"~lights": JSON.stringify(SceneLights.in_file(world.scene_lights, store.lift())),
	}.merged(_pin_words()).merged(_sublines_words()).merged(_frame_words())


## Each sub-model's own lights and views (BrickWorld.section_lines), a key
## each ([constant SUBLINES_KEY]), as Godot writes the value: {"lines":
## PackedStringArray}. Where they stand for each copy goes by the copy
## ([method _frame_words]).
func _sublines_words() -> Dictionary:
	var out: Dictionary = {}
	for def: String in world.section_lines:
		out[SUBLINES_KEY + def] = var_to_str({"lines": PackedStringArray(world.section_lines[def])})
	return out


## Where the frame a sub-model's own lights and views are in stands for each
## of its copies (BrickWorld.section_frames, in the file's coordinates), a key
## each by the copy's path ([constant FRAME_KEY]), as Godot writes a
## Transform3D: what one person's move of one copy changes, and nothing of
## another's.
func _frame_words() -> Dictionary:
	var out: Dictionary = {}
	var back := Transform3D(Basis.IDENTITY, -store.lift())
	for path: String in world.section_frames:
		out[FRAME_KEY + path] = var_to_str(back * (world.section_frames[path] as Transform3D))
	return out


## The model's motions as the session carries them: each joint of a part's
## ref where its part stands as the session began, the drives kept since
## taken off it (they go as "~moved", [method _moved_words]), so the words
## are the same however far the model has been driven. As kept, a found
## joint's ref was where its part stood when last saved, a fetched part's
## where the drives had moved it, and read back every one was taken for
## where the file had it, the whole move for none: after an undo and a redo
## of a drive the rims on their way landed 1320 LDU from the model, and three
## of its four wheel joints found nothing (drvcheck3 T).
func _motion_words() -> String:
	var motions: Motions = world.motions
	if motions == null:
		return ""
	var back: Transform3D = (_moved_now() * _moved_base.affine_inverse()).affine_inverse()
	var lift: Vector3 = store.lift()
	var placed: Dictionary = {}
	# And each joint locked (jointlock): its two parts' refs placed as a
	# motion's joints are, so a lock or an unlock goes as any motions change
	# does, and another's words arriving keep it (jlreview H1: none went, and
	# another person's motions arriving took every lock here off).
	var refs: Array = motions.joints.duplicate()
	var locked: Dictionary = {}
	for lock: Motions.Lock in motions.locks:
		refs.append_array([lock.a, lock.b])
		locked[lock.a] = true
		locked[lock.b] = true
	for joint: Motions.Joint in refs:
		if joint.by != "part":
			continue
		# A lock's part followed through an undo that put it back as another
		# id, as the lock holds it (Motions.lock_part).
		var id: int = Motions.lock_part(joint, world, builder) if locked.has(joint) else joint.lead
		var lead: BrickWorld.Brick = world.get_brick(id) if id != 0 else null
		# Where it is built (Motions.stands), as a save writes it.
		var now: Vector3 = (Motions.stands(lead, world).origin - lift) * LdrModel.FLIP \
			if lead != null and lead.part_id == joint.part else motions.moved_place(joint)
		placed[joint] = (back * (now * LdrModel.FLIP)) * LdrModel.FLIP
	return "\n".join(motions.lines(placed) + motions.lock_lines(placed))


## The drives kept since the session began, as a move of the whole model
## in the file's coordinates (Motions.moved, on the move this side began
## with): "" for none, else its 12 numbers (Together.state_of's order). The
## same on every side, so each puts its own move back from it.
func _moved_words() -> String:
	var since: Transform3D = _moved_now() * _moved_base.affine_inverse()
	if since.is_equal_approx(Transform3D.IDENTITY):
		return ""
	return " ".join(numbers_of(Motions.tidied(since)).map(func(n: float) -> String: return String.num(n, 6)))


## The whole model's move here (Motions.moved).
func _moved_now() -> Transform3D:
	return world.motions.moved if world.motions != null else Transform3D.IDENTITY


## Each comment pinned to a part, a key of its own.
func _pin_words() -> Dictionary:
	var out: Dictionary = {}
	var lift: Vector3 = store.lift()
	for pin: PinnedComments.Pin in store.pins.list:
		out[PIN_KEY + pin.id] = PinnedComments.session_words(pin, world, lift, uid_of)
	return out


## Whether [param key] is the model's own state as a session carries it.
static func _carried(key: String) -> bool:
	return key in META_KEYS or key.begins_with(PIN_KEY) or key.begins_with(SUBLINES_KEY) \
		or key.begins_with(FRAME_KEY)


## Set the model's own state [param key] to [param words], past the history.
func _put_meta(key: String, words: String) -> void:
	if not _carried(key):
		return
	var counts: Dictionary = timing.get("meta_put", {})
	counts[key] = int(counts.get(key, 0)) + 1
	timing["meta_put"] = counts
	match key:
		"~title":
			if words.is_empty() or words == store.title:
				pass
			else:
				store.title = words
				if bar != null:
					bar._name.text = words
					bar.model_named.emit(words)
				changed.emit()
		"~floor":
			if builder.floor_hook.is_valid():
				builder.floor_hook.call(words)
			else:
				var chosen: ModelFloor = ModelFloor.parse(words)
				if chosen != null:
					store.model_floor = chosen
		"~hidden":
			var given: Dictionary = TogetherWords.dictionary(words, "hidden colours")
			store.hidden_scheme = HiddenColours.typed(given)
			if store.hidden_scheme.is_empty() and not given.is_empty():
				TogetherWords.left_out("hidden colours", "not a scheme")
		"~motions":
			_put_motions(words)
		"~moved":
			_put_moved(words)
		"~looks":
			var dropped := PackedStringArray()
			world.step_looks = BookletLooks.typed(TogetherWords.dictionary(words, "booklet looks"),
				dropped)
			TogetherWords.left_out_each("booklet looks", dropped)
		"~unit_steps":
			var dropped := PackedStringArray()
			world.unit_steps = TogetherWords.unit_steps(TogetherWords.dictionary(words,
				"steps of sub-assembly copies"), dropped)
			TogetherWords.left_out_each("steps of sub-assembly copies", dropped)
		"~broken":
			_broken_from(words)
		"~lights":
			# Read as every other side's words are (TogetherWords.read), then
			# each as a file's line is: whatever another side sends is data
			# of a light's shape, or left out. Words that are no list at all
			# change nothing here.
			var got: Array = TogetherWords.read(words) if not words.is_empty() else [true, []]
			if not bool(got[0]) or not got[1] is Array:
				TogetherWords.left_out("lights", str(got[1]) if not bool(got[0])
					else "not a list of lights")
				return
			var given: Array = got[1]
			var lights: Array = []
			for each: Variant in given:
				var light: Dictionary = SceneLights.parsed(each)
				# As a file's are: at most MOST, SUNS of them suns.
				if not light.is_empty() and SceneLights.joins(lights, light).is_empty():
					lights.append(light)
			if lights.size() != given.size():
				TogetherWords.left_out("lights", "not lights")
			world.scene_lights = SceneLights.placed(lights, store.lift())
		_ when key.begins_with(SUBLINES_KEY):
			_sublines_from(key.substr(SUBLINES_KEY.length()), words)
		_ when key.begins_with(FRAME_KEY):
			_frame_from(key.substr(FRAME_KEY.length()), words)
		_ when key.begins_with(PIN_KEY):
			store.pins.put_session_words(key.substr(PIN_KEY.length()), words, world, store.lift(),
				brick_of)
	store.touch()
	_shown[key] = _meta_now().get(key, "")


## One sub-model's lights and views, [param def]'s, as another side sent
## them ([method _sublines_words]): read as every other side's words are,
## then made precise (TogetherWords.sublines); none ("") when it has none
## now. Its copies' frames come by each copy ([method _frame_from]): those an
## older side sends with its lines, where the model stands here, too.
func _sublines_from(def: String, words: String) -> void:
	var lines: Dictionary = world.section_lines.duplicate()
	var frames: Dictionary = world.section_frames.duplicate()
	lines.erase(def)
	if not words.is_empty():
		var dropped := PackedStringArray()
		var given: Dictionary = TogetherWords.sublines(def, TogetherWords.dictionary(words,
			"sub-models' lights and views"), dropped)
		TogetherWords.left_out_each("sub-models' lights and views", dropped)
		if not given.is_empty():
			lines[def] = given["lines"]
			var lifted := Transform3D(Basis.IDENTITY, store.lift())
			for path: String in given["frames"]:
				frames[path] = lifted * (given["frames"][path] as Transform3D)
	world.section_lines = lines
	world.section_frames = frames


## Where one copy's frame stands, [param path]'s, as another side sent it
## ([method _frame_words]), where the model stands here; none ("") when it
## has none now. Every other copy's as it was.
func _frame_from(path: String, words: String) -> void:
	var frames: Dictionary = world.section_frames.duplicate()
	frames.erase(path)
	if not words.is_empty():
		var at: Variant = TogetherWords.frame(path, words)
		if at is Transform3D:
			frames[path] = Transform3D(Basis.IDENTITY, store.lift()) * (at as Transform3D)
	world.section_frames = frames


## Sections broken out, their parts named by uid rather than this side's
## numbers.
## The model's motions put back from the session's words (_motion_words):
## each joint's ref where the file here has it, the whole move here as it
## was. The move is the session's own key (_put_moved): put back through
## Motions.read, a drive's undo and redo here took it to none.
func _put_motions(words: String) -> void:
	var kept: Transform3D = _moved_now()
	var motions: Motions = Motions.read(words) if not words.is_empty() \
		else (Motions.new() if not kept.is_equal_approx(Transform3D.IDENTITY) else null)
	if motions != null:
		var home: Transform3D = _moved_base.affine_inverse()
		var refs: Array = motions.joints.duplicate()
		for lock: Motions.Lock in motions.locks:
			refs.append_array([lock.a, lock.b])
		for joint: Motions.Joint in refs:
			if joint.by == "part":
				joint.place = (home * (joint.place * LdrModel.FLIP)) * LdrModel.FLIP
		motions.moved = kept
	world.motions = motions
	_moved_seen = kept
	# A lock holds by its parts' ids (Motions.lock_part): found here at once,
	# the model's parts put down before its own state (_take).
	if motions != null and not motions.locks.is_empty():
		motions.find_lock_parts(world, store.lift())


## The whole model's move put back from the session's words (_moved_words):
## the drives kept since the session began, on the move this side began with.
func _put_moved(words: String) -> void:
	var since := Transform3D.IDENTITY
	if not words.is_empty():
		var given: PackedStringArray = words.split(" ", false)
		var numbers: Array = Array(given).map(func(one: String) -> float: return one.to_float())
		if given.size() != 12 or not Array(given).all(func(one: String) -> bool: return one.is_valid_float()) \
				or not TogetherWords.numbers(numbers, 12) or not LdrModel.has_size(transform_of(numbers).basis):
			TogetherWords.left_out("the whole model's move", "not twelve numbers of a move")
			return
		since = transform_of(numbers)
	var moved: Transform3D = since * _moved_base
	if world.motions == null:
		if moved.is_equal_approx(Transform3D.IDENTITY):
			_moved_seen = moved
			return
		world.motions = Motions.new()
	world.motions.moved = moved
	_moved_seen = moved


func _broken_words() -> String:
	var out: Dictionary = {}
	for section: String in world.broken_out:
		var record: Dictionary = (world.broken_out[section] as Dictionary).duplicate(true)
		var home: Dictionary = {}
		for brick_id: Variant in record.get("home", {}):
			home[str(_uids.get(int(brick_id), ""))] = record["home"][brick_id]
		record["home"] = home
		out[section] = record
	return var_to_str(out)


func _broken_from(words: String) -> void:
	var dropped := PackedStringArray()
	var given: Dictionary = TogetherWords.broken(TogetherWords.dictionary(words,
		"sections broken out"), dropped)
	TogetherWords.left_out_each("sections broken out", dropped)
	world.broken_out.clear()
	for section: String in given:
		var record: Dictionary = given[section]
		var home: Dictionary = {}
		for uid: String in record.get("home", {}):
			if _ids.has(uid):
				home[int(_ids[uid])] = record["home"][uid]
		record["home"] = home
		world.broken_out[section] = record


## The part made in the app [param part] on the other side: built here from
## its files, in memory alone. Only the part its key names, and only from
## files named as a part's are (TogetherWords.made_part): never one of the
## library's own, and never a file whose name the other side chose. A part
## of this side's by the session's name for it ([method _local_name]) is
## this side's. An older app sends its own name for its part: where this
## side has another part of that name, theirs is built under a name of its
## own (CustomParts.other_name), and the session's states of that name are
## read as it.
func _add_made(part: String, words: String) -> void:
	var library: PartLibrary = builder.library
	# An older app's own name for its part, one this side has a part of.
	var older: bool = not CustomParts.names_its_text(part) and library.parts.has(part) \
		and library.parts[part].custom
	if older or not library.parts.has(_local_name(part)):
		var dropped := PackedStringArray()
		var files: Dictionary = TogetherWords.made_part(part, TogetherWords.dictionary(words,
			"made part"), dropped)
		TogetherWords.left_out_each("made part %s" % part.left(80), dropped)
		if files.is_empty():
			pass
		elif not library.parts.has(part):
			CustomParts.add(library, files[part + ".dat"], part, false, files)
		else:
			var bytes_of: Dictionary = {}
			for name: String in files:
				if files[name] is PackedByteArray:
					bytes_of[name.to_lower()] = files[name]
			var other: Dictionary = CustomParts.other_name(library, part, files[part + ".dat"], bytes_of)
			var own: String = other["part"]
			if own.is_empty():
				_local_of.erase(part)
			else:
				if not library.parts.has(own):
					var theirs: Dictionary = CustomParts.files_renamed(files, {part: own}, other["pictures"])
					CustomParts.add(library, theirs[own + ".dat"], own, false, theirs)
				_local_of[part] = own
	for uid: String in _awaiting.keys():
		_put(uid, _awaiting[uid])


## A floor's own plate standing exactly where [param at] is, or 0.
func _scenery_at(part: String, colour: int, at: Transform3D) -> int:
	for brick_id: int in store.scenery:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null and brick.part_id == part and brick.color_code == colour \
				and brick.transform.is_equal_approx(at):
			return brick_id
	return 0


# -- comments pinned to parts --------------------------------------------------------

## Why this person may not pin or resolve a comment now, or "": in a session
## chat's rule holds (api/together.js: an account under 13, or not yet asked
## its age, may not), as a comment is words to the others.
func comment_words() -> String:
	return chat_words if live else ""


## Pin [param text] to the part [param brick_id], as this person: in a
## session by the name and colour the others see them by. One undo takes it
## back. The pin, or null.
func pin_comment(brick_id: int, text: String) -> PinnedComments.Pin:
	if not comment_words().is_empty() or world.get_brick(brick_id) == null \
			or text.strip_edges().is_empty():
		return null
	var lift: Vector3 = store.lift()
	var had: String = store.pins.words(world, lift)
	var mine: Dictionary = me() if live else {}
	var tint: String = "#" + (mine["colour"] as Color).to_html(false) if mine.has("colour") else ""
	var pin: PinnedComments.Pin = store.pins.add(brick_id, text, str(mine.get("name", "")), tint, world, lift)
	if pin == null:
		return null
	builder.record([{"undo": "pins", "pins": had}], "pinned a comment")
	store.touch()
	return pin


## Resolve the comment [param id], or with [param resolved] false open it
## again: kept either way. One undo takes it back.
func resolve_comment(id: String, resolved: bool = true) -> bool:
	var pin: PinnedComments.Pin = store.pins.named(id)
	if pin == null or pin.resolved == resolved or not comment_words().is_empty():
		return false
	var had: String = store.pins.words(world, store.lift())
	pin.resolved = resolved
	builder.record([{"undo": "pins", "pins": had}], "resolved a comment" if resolved
		else "opened a comment again")
	store.touch()
	return true


# -- chat -----------------------------------------------------------------------

## Say [param words] to the others. "" when sent, or why not.
func chat(words: String) -> String:
	if not live:
		return "Not in a session."
	if not chat_words.is_empty():
		return chat_words
	var line: String = words.strip_edges()
	if line.is_empty():
		return "Say something first."
	_queue({"~chat": line.left(280)})
	return ""


func _heard_chat(op: Dictionary, mine: bool) -> void:
	var line: String = str((op.get("changes", {}) as Dictionary).get("~chat", "")).left(280)
	if line.is_empty():
		return
	var by: Variant = (op.get("changes", {}) as Dictionary).get("~by")
	var name: String = "You" if mine else _name_of(str(op.get("who", ""))) \
		if not by is String or (by as String).is_empty() else (by as String).left(60)
	messages.append({"who": str(op.get("who", "")), "name": name, "text": line, "mine": mine})
	if messages.size() > MESSAGES_KEPT:
		messages.pop_front()
	if not mine:
		said.emit("%s: %s" % [name, line])
	changed.emit()


## A watcher's ask to build, or the seat the owner gave one: kept for the
## panel's Give a seat, said on the status line to the owner.
func _heard_watcher(op: Dictionary) -> void:
	var changes: Dictionary = op.get("changes", {})
	var who: String = str(op.get("who", ""))
	if changes.has("~ask"):
		var name: String = str(changes.get("~by", changes.get("~ask", ""))).left(60)
		if name.is_empty():
			name = "A watcher"
		asks = asks.filter(func(one: Variant) -> bool: return str((one as Dictionary)["who"]) != who)
		asks.append({"who": who, "name": name})
		if owns:
			said.emit("%s asks to build with you. Give them a seat in Build together." % name)
		changed.emit()
	if changes.has("~seat"):
		var seated: String = str(changes["~seat"])
		asks = asks.filter(func(one: Variant) -> bool: return str((one as Dictionary)["who"]) != seated)
		changed.emit()


# -- watching (buildlive) ---------------------------------------------------------

## Open the session to watchers: anyone may watch it at its own page, signed
## in chat and ask to build. "" when open, or why not. The model's shared
## page is named with it when it is the owner's (store.share_id).
func open_to_watchers() -> String:
	if not live or not owns:
		return "Only the owner of the session opens it to watchers."
	var body: Dictionary = {"s": _token}
	if RegEx.create_from_string("^[A-Za-z0-9]{10}$").search(store.share_id) != null:
		body["model"] = store.share_id
	var got: Array = await _ask("watch_open", body)
	if int(got[0]) != 200:
		return _trouble(got, "Could not open it to watchers")
	var answer: Dictionary = got[1]
	watch = {"watch": str(answer.get("watch", "")), "link": str(answer.get("link", "")),
		"watchers": int(answer.get("watchers", 0))}
	said.emit("Open to watchers: anyone with its page can watch you build, and ask to join.")
	changed.emit()
	return ""


## Close it to watchers again: its page says so, and it is listed no more.
func close_to_watchers() -> String:
	if watch.is_empty():
		return ""
	var got: Array = await _ask("watch_close", {"s": _token})
	if int(got[0]) != 200:
		return _trouble(got, "Could not close it to watchers")
	watch = {}
	asks.clear()
	changed.emit()
	return ""


## How many watch it now, asked of the server (the panel, while it is open).
func count_watchers() -> void:
	if watch.is_empty() or not live:
		return
	var got: Array = await _ask("watch_count", {"s": _token})
	if int(got[0]) != 200 or watch.is_empty():
		return
	var answer: Dictionary = got[1]
	if not bool(answer.get("open", false)):
		watch = {}
		changed.emit()
	elif int(answer.get("watchers", 0)) != int(watch.get("watchers", 0)):
		watch["watchers"] = int(answer.get("watchers", 0))
		changed.emit()


## Give [param who], who asked to build, a seat: they are in the session from
## now, and their watch page opens it in their studio. "" or why not.
func give_seat(who: String) -> String:
	if not live or not owns:
		return "Only the owner of the session gives a seat."
	var got: Array = await _ask("seat", {"s": _token, "who": who})
	if int(got[0]) != 200:
		return _trouble(got, "Could not give the seat")
	asks = asks.filter(func(one: Variant) -> bool: return str((one as Dictionary)["who"]) != who)
	changed.emit()
	return ""


# -- where each person is working ----------------------------------------------

## Where the pointer is on the model, or null: Main's, which looks under the
## mouse. Without it, the part under the builder's own aim.
var pointer_at: Callable = Callable()


## Where this person is working, as the others are shown it: the point in
## the model's space (the part in hand's ghost, or the part under the
## pointer; null when neither), the parts selected by uid, and the view.
func _pointer_now() -> Dictionary:
	var at: Variant = null
	if builder.has_preview():
		at = builder.ghost_transform().origin
	elif pointer_at.is_valid():
		at = pointer_at.call()
	elif builder.hovered_brick() != 0 and world.get_brick(builder.hovered_brick()) != null:
		at = world.get_brick(builder.hovered_brick()).transform.origin
	var point: Variant = null
	if at is Vector3:
		var v: Vector3 = at
		point = [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]
	var sel: Array = []
	for brick_id: Variant in builder.selection:
		var uid: String = uid_of(int(brick_id))
		if not uid.is_empty():
			sel.append(uid)
		if sel.size() >= SELECTED_SENT:
			break
	sel.sort()
	var view: Variant = null
	if camera != null:
		var aim: Dictionary = camera.aim()
		var focus: Array = aim["focus"]
		view = {"yaw": snappedf(float(aim["yaw"]), 0.0001), "pitch": snappedf(float(aim["pitch"]), 0.0001),
			"distance": snappedf(float(aim["distance"]), 0.01), "size": snappedf(float(aim["size"]), 0.01),
			"focus": [snappedf(float(focus[0]), 0.01), snappedf(float(focus[1]), 0.01),
				snappedf(float(focus[2]), 0.01)]}
	return {"at": point, "sel": sel, "view": view, "look": _look_now()}


## Sent a few times a second while it moves; a part pointed out, or taken
## back, at once (pointat).
func _point() -> void:
	if _offline or (_pointing > 0 and not _look_due) \
			or (Time.get_ticks_msec() - _point_at < POINT_MS and not _look_due):
		return
	var now: Dictionary = _pointer_now()
	if now == _pointed:
		_off_at = -1
		return
	var was: Dictionary = _pointed if _pointed is Dictionary else {}
	if now["at"] == null and was.get("at") != null and now["sel"] == was.get("sel") and now["view"] == was.get("view") \
			and now["look"] == was.get("look"):
		if _off_at < 0:
			_off_at = Time.get_ticks_msec()
		if Time.get_ticks_msec() - _off_at < OFF_MS:
			return
	_off_at = -1
	_point_at = Time.get_ticks_msec()
	if _pointing > 0:
		_overlapped = true
	_pointing += 1
	_pointed = now
	_look_due = false
	timing["pointed"] = _unix_ms()
	var asked: Dictionary = {"s": _token, "at": now["at"], "sel": now["sel"], "view": now["view"]}
	# pointat: its age on this side's clock, so the server times it from
	# when it was pointed out however often it is sent again.
	if now["look"] != null:
		asked["look"] = (now["look"] as Dictionary).merged({"age": Time.get_ticks_msec() - _look_at})
		timing["look_sent"] = _unix_ms()
	await _ask("point", asked)
	_pointing -= 1
	# Two were out at once: once both are back, sent again at the pointer's
	# pace, so the server's last is this side's last.
	if _pointing == 0 and _overlapped:
		_overlapped = false
		_pointed = null
	# Pointed out or taken back while this one was on its way: sent now,
	# not at the next frame's.
	if _look_due:
		_point()


## The colour [param who] is shown in, the same on every side: by their place
## among who is in it.
func colour_of(who: String) -> Color:
	for n: int in people.size():
		if str((people[n] as Dictionary).get("who", "")) == who:
			return MARKER_COLOURS[n % MARKER_COLOURS.size()]
	return MARKER_COLOURS[0]


## This person as the others see them: their name and colour.
func me() -> Dictionary:
	for person: Variant in people:
		if bool((person as Dictionary).get("me", false)):
			return {"who": str(person.get("who", "")), "name": str(person.get("name", "")),
				"colour": colour_of(str(person.get("who", "")))}
	return {}


## The others in the view, each in their colour: a dot and their name where
## they are working, and the parts they have selected outlined.
func _show_presence() -> void:
	var wanted: Dictionary = {}
	var selected: Dictionary = {}
	if live:
		for item: Variant in people:
			var person: Dictionary = item
			if bool(person.get("me", false)):
				continue
			var who: String = str(person["who"])
			var colour: Color = colour_of(who)
			if person.get("at") is Array:
				var at: Array = person["at"]
				wanted[who] = [Vector3(float(at[0]), float(at[1]), float(at[2])),
					str(person.get("name", "")), colour]
			var bricks: Dictionary = {}
			for uid: Variant in person.get("sel", []):
				var brick_id: int = brick_of(str(uid))
				if brick_id != 0 and world.get_brick(brick_id) != null:
					bricks[brick_id] = true
			if not bricks.is_empty():
				selected[who] = [bricks, colour]
	for who: String in _markers.keys():
		if not wanted.has(who):
			(_markers[who] as Node3D).queue_free()
			_markers.erase(who)
	for who: String in wanted:
		var marker: Node3D = _markers.get(who)
		if marker == null:
			marker = _marker(wanted[who][1], wanted[who][2])
			world.add_child(marker)
			_markers[who] = marker
		marker.position = wanted[who][0]
		(marker.get_child(1) as Label3D).text = wanted[who][1]
	for who: String in _outlines.keys():
		if not selected.has(who):
			(_outlines[who] as SelectionOutline).queue_free()
			_outlines.erase(who)
			_outlined.erase(who)
	for who: String in selected:
		var outline: SelectionOutline = _outlines.get(who)
		if outline == null:
			outline = SelectionOutline.new()
			outline.world = world
			outline.library = builder.library
			outline.colour = selected[who][1]
			add_child(outline)
			_outlines[who] = outline
		if _outlined.get(who) != selected[who][0]:
			_outlined[who] = selected[who][0]
			outline.colour = selected[who][1]
			outline.show_selection(selected[who][0])
	_show_looks()
	timing["presence_shown"] = _unix_ms()
	if not RenderingServer.frame_post_draw.is_connected(_presence_drawn):
		RenderingServer.frame_post_draw.connect(_presence_drawn, CONNECT_ONE_SHOT)


## When the frame the others were last placed in was drawn (handed to the
## graphics card): a check's measure of a pointer seen, not its own polling.
func _presence_drawn() -> void:
	timing["presence_drawn"] = _unix_ms()


## Their dot, with their name beside it: the same size on the screen however
## near the view is, as a cursor is, so it never hides the part they point
## at, and seen through the model.
static func _marker(name: String, colour: Color) -> Node3D:
	var marker := Node3D.new()
	marker.name = "TogetherPointer"
	var dot := Sprite3D.new()
	dot.texture = ImageTexture.create_from_image(_dot_image(colour))
	dot.pixel_size = POINTER_PIXEL
	dot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dot.fixed_size = true
	dot.no_depth_test = true
	dot.render_priority = 10
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(dot)
	var label := Label3D.new()
	label.text = name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = POINTER_PIXEL
	label.font_size = 28
	label.outline_size = 8
	label.modulate = colour
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.offset = Vector2(DOT_PIXELS * 0.6, 0)
	label.render_priority = 11
	# Its dark edge just under it, after the scene's own see-through things:
	# left at -1 it went before them, and a name over a windscreen or the
	# floor lost its edge there (pointat's pictures, 2026-11-13).
	label.outline_render_priority = 10
	marker.add_child(label)
	return marker


## A round dot in [param colour] with a white ring, DOT_PIXELS across.
static func _dot_image(colour: Color) -> Image:
	var image := Image.create_empty(DOT_PIXELS, DOT_PIXELS, false, Image.FORMAT_RGBA8)
	var middle: float = DOT_PIXELS / 2.0
	for y: int in DOT_PIXELS:
		for x: int in DOT_PIXELS:
			var off: float = Vector2(x + 0.5 - middle, y + 0.5 - middle).length()
			var paint: Color = colour if off <= middle - 5.0 else Color.WHITE
			paint.a = clampf(middle - off, 0.0, 1.0)
			image.set_pixel(x, y, paint)
	return image


## How many of the others' pointers are drawn now.
func pointers_shown() -> int:
	return _markers.size()


## Who -> how many of their selected parts are outlined here now.
func selections_shown() -> Dictionary:
	var out: Dictionary = {}
	for who: String in _outlined:
		out[who] = (_outlined[who] as Dictionary).size()
	return out


# -- a part pointed out (pointat, APP_UX8 #17) -------------------------------------
#
# "Look at this one": a part (or a few) pointed out to everyone in the
# session, as a player pings a place in a game. Alt-W over a part, or a
# part's right-click menu, Point it out to the others (Shell), or the
# person's Claude (point_at, AppTools). Every screen in the session, this
# one too, outlines it in the pointer's colour, wider than a selection's
# line, with their name over it, and the status bar says who points at
# what; for LOOK_MS from when it was pointed out, or until Esc: the
# pointer's own takes it back from everyone, anyone else's puts it away on
# their own screen.
#
# It goes with the pointer (op=point's look), not in the numbered changes:
# nothing of it is the model's, nobody joining later is shown an old one,
# and the server tells it to every poll at once on the session's channel,
# as a pointer moved. Its n is when it was pointed out (unix ms): a new one
# is never taken for one already shown or put away.

## How long a part pointed out stays shown, from when it was pointed out.
const LOOK_MS := 5000
## The most parts one point names (api/together.js LOOK_MOST).
const LOOK_PARTS := 50
## Its line: wider than a selection's (SelectionOutline.SELECTED_WIDTH).
const LOOK_WIDTH := 4.0
## Its name's size over the parts, as the others' pointers' names.
const LOOK_FONT := 30

## This person's own point while it is shown: {n, sel, at, claude}, or {};
## and when (ticks).
var _look: Dictionary = {}
var _look_at: int = 0
## Sent at once, not at the pointer's pace.
var _look_due: bool = false
## Every point shown here now: "who:n" -> {who, name, colour, bricks, ends
## (ticks), outline, marker}; and every one heard, shown or not, so one put
## away or gone is never shown again while the server still says it.
var _looks: Dictionary = {}
var _looks_heard: Dictionary = {}
## Each person's outline for their points, kept between them: who ->
## a SelectionOutline; and since when one has outlined nothing (ticks).
## A new outline makes three window-sized targets, and a browser waits for
## the card to finish everything asked of it before it makes one: on a
## preview under load the frames that first drew a point took 200-600 ms
## on both pages, every point (pointat_flow, 2026-11-13). Hidden between
## points and reused, a point is drawn in a frame like any other. Let go of
## after LOOK_KEPT_MS without one: a point is a few seconds, and points come
## in runs while people talk a model through; a person's targets are 60 MB
## of a 2x window's card memory (SelectionOutline._size_targets).
var _look_outlines: Dictionary = {}
var _look_idle: Dictionary = {}
const LOOK_KEPT_MS := 60000
## Who this side is, in a key of a point of its own.
const MINE := "me"


## Point [param bricks] (brick ids) out to everyone in the session, as the
## person does, or as their Claude does with [param by_claude]. "" or why
## not, in words.
func point_at(bricks: Array, by_claude: bool = false) -> String:
	if not live:
		return "Point a part out in a Build together session: start or join one from File, Build together…."
	var uids: Array = []
	var box := AABB()
	for given: Variant in bricks:
		var brick_id: int = int(given)
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var uid: String = uid_of(brick_id)
		if brick == null or uid.is_empty() or uid in uids:
			continue
		var info: PartLibrary.PartInfo = builder.library.parts.get(brick.part_id) if builder.library != null else null
		var part_box: AABB = brick.transform * info.bounds if info != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
		box = part_box if uids.is_empty() else box.merge(part_box)
		uids.append(uid)
		if uids.size() >= LOOK_PARTS:
			break
	if uids.is_empty():
		return "Put the pointer on a part, or select it, to point it out."
	var middle: Vector3 = box.get_center()
	_look = {"n": _unix_ms(), "sel": uids, "claude": by_claude,
		"at": [snappedf(middle.x, 0.1), snappedf(middle.y, 0.1), snappedf(middle.z, 0.1)]}
	_look_at = Time.get_ticks_msec()
	_look_due = true
	timing["looked"] = _unix_ms()
	# Sent before it is drawn here. In a browser the page's fetch goes out
	# only once the frame that asked it is over, and drawn in the same frame
	# the point waited for that frame: 200-600 ms on a preview under load,
	# more than half the bar's (pointat_flow, 2026-11-13: its send asked
	# 13 ms after the frame that drew it here, every round).
	_point()
	_show_looks_next_frame()
	return ""


## This person's own point drawn in a frame after this one, which only asks
## for it to go (point_at). By frames processed, not drawn: an idle window
## draws none until something changes (IdleDraw), and the status bar saying
## the same words as at the last point changed nothing, so waiting for a
## frame drawn waited 0.1-1.9 s for the next thing that did (pointat_flow,
## 2026-11-14). Twice: asked from a key, the next frame processed is this
## one's own, before it is drawn.
func _show_looks_next_frame() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_show_looks()


## What the status bar says once this person pointed a part out: to whom.
func pointed_words() -> String:
	var here: String = others_here()
	if here.is_empty():
		return "Pointed out for 5 seconds, but nobody else is here now."
	return "Pointed out to %s for 5 seconds. Esc takes it back." % here


## The others here now, by name: "Ann", "Ann and Bob", "Ann, Bob and Cy";
## "" for nobody.
func others_here() -> String:
	var here := PackedStringArray()
	for person: Variant in people:
		if not bool((person as Dictionary).get("me", false)) and bool((person as Dictionary).get("here", false)):
			here.append(str((person as Dictionary).get("name", "")))
	if here.size() <= 1:
		return "".join(here)
	return "%s and %s" % [", ".join(here.slice(0, here.size() - 1)), here[-1]]


## Take this person's point back from everyone (their Esc); true if there
## was one.
func take_back_look() -> bool:
	if _look.is_empty():
		return false
	_look = {}
	_look_due = true
	timing["look_taken"] = _unix_ms()
	_show_looks()
	_point()
	return true


## This person's point as it is sent, while it is shown; null else.
func _look_now() -> Variant:
	if _look.is_empty() or Time.get_ticks_msec() - _look_at >= LOOK_MS:
		return null
	return _look


## Esc: the points on this screen put away, this person's own taken back
## from everyone; true if there were any.
func put_away_looks() -> bool:
	if _looks.is_empty():
		return false
	take_back_look()
	for key: String in _looks.keys():
		_drop_look(key)
	return true


## The points shown here, as they should be now: this person's own, and
## each other person's that is new to this side (from now until LOOK_MS
## after it was pointed out, less how old it was when heard).
func _show_looks() -> void:
	var wanted: Dictionary = {}
	if live:
		var mine: Variant = _look_now()
		if mine != null:
			# On this person's own screen, theirs is "You" (or "Your Claude").
			wanted["%s:%d" % [MINE, int(mine["n"])]] = [MINE, "You", me().get("colour", MARKER_COLOURS[0]),
				mine, LOOK_MS - (Time.get_ticks_msec() - _look_at)]
		for item: Variant in people:
			var person: Dictionary = item
			if bool(person.get("me", false)) or not person.get("look") is Dictionary:
				continue
			var look: Dictionary = person["look"]
			var who: String = str(person.get("who", ""))
			wanted["%s:%d" % [who, int(look["n"])]] = [who, str(person.get("name", "Someone")), colour_of(who),
				look, LOOK_MS - int(look.get("age", 0))]
	for key: String in _looks.keys():
		if not wanted.has(key):
			_drop_look(key)
	for key: String in _looks_heard.keys():
		if not wanted.has(key):
			_looks_heard.erase(key)
	for key: String in wanted:
		if _looks_heard.has(key):
			continue
		_looks_heard[key] = true
		var said_look: Array = wanted[key]
		if int(said_look[4]) <= 0:
			continue
		var bricks: Dictionary = {}
		for uid: Variant in (said_look[3] as Dictionary).get("sel", []):
			var brick_id: int = brick_of(str(uid))
			if brick_id != 0 and world.get_brick(brick_id) != null:
				bricks[brick_id] = true
		if bricks.is_empty():
			continue
		var name: String = str(said_look[1])
		var by_claude: bool = bool((said_look[3] as Dictionary).get("claude", false))
		if by_claude:
			name = "Your Claude" if key.begins_with(MINE + ":") else "%s's Claude" % name
		_add_look(key, str(said_look[0]), name, said_look[2], bricks, int(said_look[4]), by_claude)
	_name_pointers()


## A person's pointer without its name while their point is shown: the point
## names them over the part, and with their pointer on that part, as Alt-W
## has it, the two names were drawn over each other (pointat_flow's
## pictures, 2026-11-13). The dot stays, in their colour.
func _name_pointers() -> void:
	var pointing: Dictionary = {}
	for key: String in _looks:
		pointing[str((_looks[key] as Dictionary).get("who", ""))] = true
	for who: String in _markers:
		var marker: Variant = _markers[who]
		if is_instance_valid(marker):
			((marker as Node3D).get_child(1) as Label3D).visible = not pointing.has(who)


## A point drawn: its parts outlined in [param colour], its name over them,
## and, someone else's, said on the status bar.
func _add_look(key: String, who: String, name: String, colour: Color, bricks: Dictionary, left_ms: int,
		by_claude: bool) -> void:
	var kept: Variant = _look_outlines.get(who)
	var outline: SelectionOutline = kept if is_instance_valid(kept) else null
	if outline == null:
		outline = SelectionOutline.new()
		outline.world = world
		outline.library = builder.library
		outline.colour = colour
		outline.width = LOOK_WIDTH
		add_child(outline)
		_look_outlines[who] = outline
	_look_idle.erase(who)
	outline.show_selection(bricks)
	var box := AABB()
	var first: bool = true
	for brick_id: int in bricks:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		var info: PartLibrary.PartInfo = builder.library.parts.get(brick.part_id) if builder.library != null else null
		var part_box: AABB = brick.transform * info.bounds if info != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
		box = part_box if first else box.merge(part_box)
		first = false
	var marker: Node3D = _look_marker(name, colour)
	world.add_child(marker)
	# Over the parts: the top of their box (+y is up here).
	marker.position = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	_looks[key] = {"who": who, "name": name, "colour": colour, "bricks": bricks,
		"ends": Time.get_ticks_msec() + left_ms, "outline": outline, "marker": marker}
	# Drawn held or not: another's, or Claude's, is no input of this window's.
	GpuFence.answer()
	timing["look_shown"] = _unix_ms()
	if not RenderingServer.frame_post_draw.is_connected(_look_drawn):
		RenderingServer.frame_post_draw.connect(_look_drawn, CONNECT_ONE_SHOT)
	# A check reads the page as it comes, not at the next line heard: this
	# person's own was read a whole trip late (pointat_flow).
	if OS.has_feature("web"):
		_tell_page()
	if who != MINE:
		said.emit("%s points at %s. Esc puts it away." % [name, _parts_words(bricks)])
	elif by_claude:
		said.emit("Your Claude points out %s to the others. Esc takes it back." % _parts_words(bricks))


## When the frame a point was last drawn in was drawn: a check's measure of
## a point seen, as [method _presence_drawn] is of a pointer.
func _look_drawn() -> void:
	timing["look_drawn"] = _unix_ms()


func _drop_look(key: String) -> void:
	var shown: Dictionary = _looks.get(key, {})
	_looks.erase(key)
	var marker: Variant = shown.get("marker")
	if marker is Node and is_instance_valid(marker):
		(marker as Node).queue_free()
	# Hidden, its targets kept for this person's next point (_look_outlines).
	var outline: Variant = shown.get("outline")
	if is_instance_valid(outline) and outline is SelectionOutline:
		(outline as SelectionOutline).visible = false
		_look_idle[str(shown.get("who", ""))] = Time.get_ticks_msec()
	timing["look_gone"] = _unix_ms()
	_name_pointers()
	if OS.has_feature("web"):
		_tell_page()


## The points whose time is up taken off; this person's own forgotten then.
func _expire_looks() -> void:
	var now: int = Time.get_ticks_msec()
	if not _look.is_empty() and now - _look_at >= LOOK_MS:
		_look = {}
	for key: String in _looks.keys():
		if now >= int((_looks[key] as Dictionary)["ends"]):
			_drop_look(key)
	for who: String in _look_idle.keys():
		if now - int(_look_idle[who]) >= LOOK_KEPT_MS:
			_let_go_of_look_outline(who)


## [param who]'s point outline freed, and its targets with it.
func _let_go_of_look_outline(who: String) -> void:
	var outline: Variant = _look_outlines.get(who)
	if is_instance_valid(outline):
		(outline as Node).queue_free()
	_look_outlines.erase(who)
	_look_idle.erase(who)


## The parts of a point, as the status bar names them: "Red Brick 2 x 4", or
## "3 parts".
func _parts_words(bricks: Dictionary) -> String:
	if bricks.size() != 1:
		return "%d parts" % bricks.size()
	var brick: BrickWorld.Brick = world.get_brick(int(bricks.keys()[0]))
	var library: PartLibrary = builder.library
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id) if library != null else null
	var colour: String = library.color(brick.color_code).name if library != null else ""
	return "%s %s" % [colour, PartWords.english(info.name) if info != null else brick.part_id]


## A point's name over its parts, in the pointer's colour, at a fixed size
## on the screen as the pointers' names are, and seen through the model.
static func _look_marker(name: String, colour: Color) -> Node3D:
	var marker := Node3D.new()
	marker.name = "TogetherLook"
	var label := Label3D.new()
	label.text = name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = POINTER_PIXEL
	label.font_size = LOOK_FONT
	label.outline_size = 10
	label.modulate = colour
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.offset = Vector2(0, DOT_PIXELS * 0.5)
	label.render_priority = 11
	label.outline_render_priority = 10
	marker.add_child(label)
	return marker


## The points shown here now, for checks: [{who, n, name, colour, parts,
## left (ms)}], this person's own as who "me".
func looks_shown() -> Array:
	var out: Array = []
	var now: int = Time.get_ticks_msec()
	for key: String in _looks:
		var shown: Dictionary = _looks[key]
		out.append({"who": shown["who"], "n": int(key.get_slice(":", 1)), "name": shown["name"],
			"colour": "#" + (shown["colour"] as Color).to_html(false),
			"parts": (shown["bricks"] as Dictionary).size(), "left": int(shown["ends"]) - now})
	return out


## Esc, while a point is shown here and no field has the keys: puts them
## away (the pointer's own taken back from everyone), and nothing else,
## as Esc closes the nearest thing first; the next Esc does what it did.
func _input(event: InputEvent) -> void:
	if _looks.is_empty():
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or key.keycode != KEY_ESCAPE or not key.pressed or key.echo:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	put_away_looks()
	get_viewport().set_input_as_handled()


# -- following another's view ----------------------------------------------------

## Follow [param who]'s view: this one goes where theirs goes, until this
## person moves it themselves or they leave. "" when following, or why not.
func follow(who: String) -> String:
	if not live:
		return "Not in a session."
	var person: Dictionary = _person(who)
	if person.is_empty() or bool(person.get("me", false)):
		return "Nobody like that is in this session."
	if camera == null:
		return "There is no view to follow with."
	following = who
	_followed = null
	_follow_set = null
	_follow_step()
	said.emit("Following %s. Move the view to stop." % str(person.get("name", "them")))
	changed.emit()
	return ""


## Stop following, saying [param words] when there are any.
func unfollow(words: String = "") -> void:
	if following.is_empty():
		return
	following = ""
	_followed = null
	_follow_set = null
	_show_banner()
	if not words.is_empty():
		said.emit(words)
	changed.emit()


func _person(who: String) -> Dictionary:
	for person: Variant in people:
		if str((person as Dictionary).get("who", "")) == who:
			return person
	return {}


## Each frame while following: this person's own move of the view stops it;
## their view, when it changed, is this one's.
func _follow_step() -> void:
	if following.is_empty():
		return
	var person: Dictionary = _person(following)
	var name: String = str(person.get("name", "them"))
	if person.is_empty() or not bool(person.get("here", false)):
		unfollow("%s left, so you stopped following them." % name)
		return
	if _follow_set != null and not _same_view(camera.aim(), _follow_set):
		unfollow("You moved the view, so you stopped following %s." % name)
		return
	var view: Variant = person.get("view")
	if view is Dictionary and view != _followed and camera.aim_at(view):
		_followed = view
		_follow_set = camera.aim()
		timing["followed"] = _unix_ms()
	_show_banner()


static func _same_view(a: Dictionary, b: Dictionary) -> bool:
	for key: String in ["yaw", "pitch", "distance", "size"]:
		if absf(float(a.get(key, 0.0)) - float(b.get(key, 0.0))) > 0.0005 * maxf(1.0, absf(float(b.get(key, 0.0)))):
			return false
	var fa: Array = a.get("focus", [0, 0, 0])
	var fb: Array = b.get("focus", [0, 0, 0])
	return Vector3(fa[0], fa[1], fa[2]).distance_to(Vector3(fb[0], fb[1], fb[2])) < 0.05


## While following, the view framed in their colour and their name over
## it, with Stop, as Figma frames a view it follows.
func _show_banner() -> void:
	if banner_parent == null or not is_instance_valid(banner_parent):
		return
	var on: bool = live and not following.is_empty()
	if not on:
		if _banner != null:
			_banner.visible = false
			_banner_frame.visible = false
		return
	var colour: Color = colour_of(following)
	if _banner == null:
		_banner_frame = Panel.new()
		_banner_frame.name = "FollowFrame"
		_banner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		banner_parent.add_child(_banner_frame)
		_banner = PanelContainer.new()
		_banner.name = "FollowBanner"
		_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_banner.position.y = 10
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_banner_words = Label.new()
		row.add_child(_banner_words)
		var stop := Button.new()
		stop.name = "StopFollowing"
		stop.text = "Stop"
		stop.focus_mode = Control.FOCUS_NONE
		stop.tooltip_text = "Stop following; the view stays where it is"
		stop.pressed.connect(func() -> void: unfollow())
		row.add_child(stop)
		_banner.add_child(row)
		banner_parent.add_child(_banner)
	# Styled again only when the colour changes, and moved only when the
	# middle has: this runs every frame while following, and a style set
	# anew draws the whole window again (IdleDraw). It did, every frame: on
	# the rich car in software the following browser never stood still, and
	# the owner's selection reached it 6.7 to 10.8 s after the click
	# (together_flow 5f, 2026-11-01; src/dev/idle_probe.gd).
	if colour != _banner_colour:
		_banner_colour = colour
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = colour
		frame.set_border_width_all(3)
		_banner_frame.add_theme_stylebox_override("panel", frame)
		var pill := StyleBoxFlat.new()
		pill.bg_color = colour.darkened(0.35)
		pill.set_corner_radius_all(14)
		pill.content_margin_left = 14
		pill.content_margin_right = 6
		pill.content_margin_top = 4
		pill.content_margin_bottom = 4
		_banner.add_theme_stylebox_override("panel", pill)
	var words: String = "Following %s" % str(_person(following).get("name", ""))
	if _banner_words.text != words:
		_banner_words.text = words
	_banner.visible = true
	_banner_frame.visible = true
	var middle: float = (banner_parent.size.x - _banner.size.x) / 2.0
	if _banner.position.x != middle:
		_banner.position.x = middle


## The Stop on the line said while following, for a check to press.
func stop_button() -> Button:
	return _banner.find_child("StopFollowing", true, false) as Button \
		if _banner != null and _banner.visible else null


# -- going back in after a reload -------------------------------------------------

func _keep_place() -> void:
	if not keeps_place:
		return
	var file := FileAccess.open(TabSession.path(TogetherLink.KEPT_FILE), FileAccess.WRITE)
	if file != null:
		file.store_string(_token)
		file.close()


func _forget_place() -> void:
	if keeps_place and FileAccess.file_exists(TabSession.path(TogetherLink.KEPT_FILE)):
		DirAccess.remove_absolute(TabSession.path(TogetherLink.KEPT_FILE))


## This side's changes on their way, kept with the tab (PENDING_KEY): every
## time one is queued or comes back numbered. In a browser, also what the
## page sends by itself as it goes.
func _keep_pending() -> void:
	if not keeps_place or _token.is_empty():
		return
	# By the session's names (_wire_changes): the page sends them as it goes,
	# and a restore reads them back as here (_restore_pending).
	var ops: Array = []
	for op: Dictionary in _pending:
		ops.append({"cid": op["cid"], "changes": _wire_changes(op["changes"])})
	if ops.is_empty():
		_forget_pending()
		return
	var words: String = JSON.stringify({"s": _token, "client": _client, "cid": _cid, "next_uid": _next_uid,
		"ops": ops}, "", false, true)
	if not OS.has_feature("web"):
		var file := FileAccess.open(TabSession.path(PENDING_KEY), FileAccess.WRITE)
		if file != null:
			file.store_string(words)
			file.close()
		return
	var going: Variant = null
	var body: String = JSON.stringify({"s": _token, "client": _client, "ops": ops}, "", false, true)
	if send_as_page_goes and not _session_token.is_empty() and body.to_utf8_buffer().size() < KEPT_ALIVE_GOODBYE:
		going = {"url": "%s/api/together?op=send" % base_url, "headers": _page_headers(_session_token),
			"body": body}
	# localStorage, or this tab's sessionStorage when the site's is full.
	JavaScriptBridge.eval(("(() => { const key = %s, words = %s;"
		+ " try { localStorage.setItem(key, words); try { sessionStorage.removeItem(key); } catch (e) {} }"
		+ " catch (e) { try { localStorage.removeItem(key); sessionStorage.setItem(key, words); } catch (e) {} }"
		+ " window.brickworksTogetherLeaving = %s;"
		+ " if (!window.brickworksTogetherGoodbye) { window.brickworksTogetherGoodbye = true;"
		+ " window.addEventListener('pagehide', () => { const going = window.brickworksTogetherLeaving;"
		+ " if (going) try { fetch(going.url, {method: 'POST', headers: going.headers, body: going.body,"
		+ " keepalive: true}); } catch (e) {} }); } })()") % [JSON.stringify(TogetherLink.page_key()), JSON.stringify(words),
		JSON.stringify(going)], true)


func _kept_pending_words() -> String:
	if OS.has_feature("web"):
		return TogetherLink.page_kept()
	var path: String = TabSession.path(PENDING_KEY)
	return FileAccess.get_file_as_string(path) if keeps_place and FileAccess.file_exists(path) else ""


func _forget_pending() -> void:
	if not keeps_place:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval(("(() => { const key = %s; try { localStorage.removeItem(key); } catch (e) {}"
			+ " try { sessionStorage.removeItem(key); } catch (e) {}"
			+ " window.brickworksTogetherLeaving = undefined; })()") % JSON.stringify(TogetherLink.page_key()), true)
	elif FileAccess.file_exists(TabSession.path(PENDING_KEY)):
		DirAccess.remove_absolute(TabSession.path(PENDING_KEY))


# -- each person's own undo ---------------------------------------------------

## Whether this side has a step of its own to undo (or redo).
func can_undo(again: bool = false) -> bool:
	return not (_redo if again else _undo).is_empty() or (not again and not _open_back.is_empty())


## Take back this side's last step, where nobody has changed its parts since.
## What was done, in words, or "" when there was nothing to undo.
func undo(again: bool = false) -> String:
	_capture()
	_close_step()
	var from: Array = _redo if again else _undo
	if from.is_empty():
		return ""
	var step: Dictionary = from.pop_back()
	var forward: Dictionary = step["forward"]
	var back: Dictionary = step["back"]
	var changes: Dictionary = {}
	var left: int = 0
	for uid: String in back:
		var now: Variant = _shown.get(uid)
		if now != forward[uid]:
			left += 1
			continue
		changes[uid] = back[uid]
	# A step that moved lights, the model's or a sub-model's, or where a
	# copy's stand, goes back whole or not at all once somebody else changed
	# any of those since: its parts are what those lights are with. A
	# sub-model taken apart, its light into the model's, undone with its
	# lines changed since, took the light out of the model's and put none
	# back (pccheck T4); held back with the lights alone, its parts went back
	# into the copy, whose sub-model lit it again beside the model's (pc2check
	# T7).
	var lit: Array = back.keys().filter(func(key: String) -> bool:
		return key == "~lights" or key.begins_with(SUBLINES_KEY) or key.begins_with(FRAME_KEY))
	var stays: Array = lit.filter(func(key: String) -> bool: return not changes.has(key))
	if not stays.is_empty():
		return "%s nothing: somebody else changed %s since" % ["redid" if again else "undid",
			TogetherWords.state_named(str(stays[0]))]
	var undone_forward: Dictionary = {}
	var undone_back: Dictionary = {}
	for uid: String in changes:
		undone_back[uid] = forward[uid]
		undone_forward[uid] = changes[uid]
		_put(uid, changes[uid])
	_heard = _model_now()
	builder._living_selection()
	if not changes.is_empty():
		_queue(changes)
		(_undo if again else _redo).append({"forward": undone_forward, "back": undone_back})
	var words: String = "%s %s" % ["redid" if again else "undid", _parts(changes.size())]
	if left > 0:
		words += "; left %s somebody else changed since" % _parts(left)
	return words


static func _parts(count: int) -> String:
	return "1 part" if count == 1 else "%d parts" % count


# -- the model as text, for checks --------------------------------------------

## The model's file as it would be saved: what both sides compare.
func model_text() -> String:
	return store.to_text(store.title)


## How many of this side's changes are still on their way.
func waiting() -> int:
	return _pending.size()


## The uid of [param brick_id], or "".
func uid_of(brick_id: int) -> String:
	return str(_uids.get(brick_id, ""))


## The brick of [param uid], or 0.
func brick_of(uid: String) -> int:
	return int(_ids.get(uid, 0))


# -- for checks --------------------------------------------------------------

## The app's own tools, as Claude calls them (CommandSocket.answer_rpc): a
## tool's name and arguments to the words it answers. Set by Main.
var run_tool: Callable = Callable()


## A change made as the keys and the mouse make it, through the builder's own
## place, move, paint and delete, on a part named by its uid; the model's name
## typed; any of the app's tools as Claude calls it ("uid:<uid>" in its
## arguments names a part, "#uid:<uid>" a joint); a chat line; and Undo and
## Redo as the Edit menu has them in a session. What
## tools/web/together_flow.mjs and src/dev/together_probe.gd drive.
##
## And for the others' view of this person: "select" (parts by uid, as a
## click selects them), "view" (the view turned to CadCamera.aim's words),
## "follow" and "unfollow" a person by who; "pin" a comment on a part by uid
## and "resolve" one by id, as the Comments panel does; and "hold" sends
## (a page about to go with changes on their way), with "goodbye" false for
## no send as the page goes; "parts_above" the size a snapshot goes in parts
## ("chars"), and of each part ("part").
func check_edit(edit: Dictionary) -> Dictionary:
	var op: String = str(edit.get("op", ""))
	# The model's own state read at once after this, not a moment later.
	_meta_at = 0
	match op:
		"select":
			builder.clear_selection()
			for uid: Variant in edit.get("uids", []):
				if brick_of(str(uid)) != 0:
					builder.select_brick(brick_of(str(uid)), true)
			return {"ok": builder.selection.size() == (edit.get("uids", []) as Array).size()}
		"view":
			return {"ok": camera != null and camera.aim_at(edit.get("view"))}
		"follow":
			var why: String = follow(str(edit.get("who", "")))
			return {"ok": why.is_empty(), "words": why}
		"unfollow":
			unfollow()
			return {"ok": true}
		"pin":
			var pin: PinnedComments.Pin = pin_comment(brick_of(str(edit.get("uid", ""))),
				str(edit.get("text", "")))
			_capture()
			return {"ok": pin != null, "id": pin.id if pin != null else ""}
		"resolve":
			var done: bool = resolve_comment(str(edit.get("id", "")), edit.get("open", false) != true)
			_capture()
			return {"ok": done}
		"hold":
			hold_sends = edit.get("on", true) == true
			send_as_page_goes = edit.get("goodbye", true) == true
			_keep_pending()
			return {"ok": true}
		"parts_above":
			parts_above = int(edit.get("chars", 3_500_000))
			part_chars = clampi(int(edit.get("part", 2_000_000)), 1000, 2_000_000)
			return {"ok": true}
	if op == "tool":
		if not run_tool.is_valid():
			return {"ok": false, "words": "no tools here"}
		var words: String = await run_tool.call(str(edit.get("name", "")),
			_with_bricks(edit.get("arguments", {})))
		_capture()
		return {"ok": true, "words": words}
	if op == "title":
		var name: String = str(edit.get("title", ""))
		if bar != null:
			bar._name.text = name
			bar._name.text_changed.emit(name)
		else:
			store.title = name
		_capture()
		return {"ok": store.title == name}
	if op == "chat":
		var trouble: String = chat(str(edit.get("text", "")))
		return {"ok": trouble.is_empty(), "words": trouble}
	if op == "undo" or op == "redo":
		var words: String = undo(op == "redo")
		return {"ok": not words.is_empty(), "words": words}
	if op == "place":
		var at := Transform3D(Basis.IDENTITY, Vector3(float(edit.get("x", 0)),
			float(edit.get("y", 0)), float(edit.get("z", 0))))
		# Never where a section out goes back to (BrickLattice.kept_met), as a
		# part put down any other way.
		var part_id: String = str(edit.get("part", "3001"))
		var mesh: Lbm.PartMesh = builder.library.mesh_for(part_id)
		if mesh != null and not builder.lattice.kept_met(builder.boxes_for(mesh, at)).is_empty():
			return {"ok": false, "words": "no room: where a section out goes back to"}
		var brick_id: int = ModelDocument.edit_world(world, "place",
			world.add_brick.bind(part_id, int(edit.get("colour", 4)), at))
		if brick_id == 0:
			return {"ok": false, "words": "no geometry"}
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		builder.lattice.occupy_boxes(brick_id, builder.boxes_for(
			builder.library.mesh_for(brick.part_id), brick.transform))
		builder.record([{"undo": "remove", "brick": brick_id}], "placed %s" % brick.part_id)
		_edited()
		return {"ok": true, "uid": uid_of(brick_id)}
	var brick_id: int = brick_of(str(edit.get("uid", "")))
	if brick_id == 0 or world.get_brick(brick_id) == null:
		return {"ok": false, "words": "no such part"}
	builder.clear_selection()
	builder.select_brick(brick_id, false)
	var done: int = 0
	match op:
		"move":
			var by: Array = edit.get("by", [0, 0, 0])
			done = builder.move_selection(Vector3i(int(by[0]), int(by[1]), int(by[2])))
		"paint":
			done = builder.paint_selection(int(edit.get("colour", 1)))
		"delete":
			done = builder.remove_selection()
	builder.clear_selection()
	_edited()
	return {"ok": done > 0}


## After a change [method check_edit] made as the keys and the mouse make it:
## what follows one made by hand follows it, in its step, before it is sent
## (ModelStore.looks_follow_edit: a sub-model it left no copy of takes its
## own lights and views, a step it emptied its look). Up to 2026-11-11 they
## stayed, and a sub-model made next of that name, on either side, had them.
func _edited() -> void:
	if store != null:
		store.looks_follow_edit()
	_capture()


## [param value] with each "uid:<uid>" a part's number here, and each
## "#uid:<uid>" a joint's ("#80").
func _with_bricks(value: Variant) -> Variant:
	if value is String:
		var said: String = value
		if said.begins_with("uid:"):
			return brick_of(said.substr(4))
		if said.begins_with("#uid:"):
			return "#%d" % brick_of(said.substr(5))
		return said
	if value is Array:
		return (value as Array).map(func(one: Variant) -> Variant: return _with_bricks(one))
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value:
			out[key] = _with_bricks(value[key])
		return out
	return value


## The uids of the parts, for a check to choose among.
func uids() -> Array:
	var out: Array = []
	for uid: String in _ids:
		out.append(uid)
	out.sort()
	return out


## The model's file and its SHA-256, as the save would write it.
func model_hash() -> String:
	return model_text().sha256_text()


var _page_at: int = 0
var _answering: bool = false


## What a browser check reads (window.brickworksTogether) and asks
## (window.brickworksTogetherAsk: a list of check_edit's edits, or {"text":
## true}; answered in window.brickworksTogetherDone), each frame in a
## session and twice a second out of one.
func _tell_page() -> void:
	var now: int = Time.get_ticks_msec()
	if not live and now - _page_at < 500:
		return
	_page_at = now
	if not _answering:
		_answer_page()
	var trips: Array = round_trips.slice(maxi(0, round_trips.size() - 100))
	JavaScriptBridge.eval("window.brickworksTogether = %s" % JSON.stringify({
		"live": live, "owner": owns, "link": link, "seq": seq, "waiting": waiting(),
		"people": people, "parts": _ids.size(), "trips": trips, "ended": ended_words,
		"can_undo": can_undo(), "messages": messages.slice(maxi(0, messages.size() - 20)),
		"chat_words": chat_words, "pointers": pointers_shown(), "timing": timing,
		"selections": selections_shown(), "following": following, "colours": _colours_words(),
		"view": camera.aim() if camera != null else null, "pins": _pins_words(),
		"held": hold_sends, "looks": looks_shown(),
		# togetherguest: in as a guest (by the name typed, never the pass), the
		# link off, and who put each part down that another put down.
		"guest": str(guest.get("name", "")), "link_off": link_off, "made_by": _made_by_words(),
		# reds10: the guest's name this side was in by before it signed in.
		"was_guest": was_guest}), true)


## Each part another put down, by uid, named as theirs: what a check reads.
## Worked out again only when a change came in (seq), not every frame.
var _made_by_kept: Dictionary = {}
var _made_by_at: Array = []


func _made_by_words() -> Dictionary:
	# Again when a change came in, a part was put down or taken off here, or
	# a name was heard: a part's change and its person's name can come apart.
	var now: Array = [seq, _ids.size(), _who_of_client.size(), _names_seen.size()]
	if _made_by_at == now:
		return _made_by_kept
	_made_by_at = now
	var out: Dictionary = {}
	_made_by_kept = out
	# Nobody else's change heard yet (this side's own client is learnt only
	# once one of its own comes back): nothing of anybody else's to name.
	if _who_of_client.is_empty():
		return out
	for uid: String in _ids:
		var client: String = uid.get_slice(".", 0)
		if client == _client or not _who_of_client.has(client):
			continue
		out[uid] = made_by(uid)
		if out.size() >= 200:
			break
	return out


func _colours_words() -> Dictionary:
	var out: Dictionary = {}
	for person: Variant in people:
		out[str((person as Dictionary).get("who", ""))] = "#" + colour_of(str(person.get("who", ""))).to_html(false)
	return out


func _pins_words() -> Array:
	var out: Array = []
	for pin: PinnedComments.Pin in store.pins.list:
		out.append({"id": pin.id, "text": pin.text, "by": pin.by, "resolved": pin.resolved,
			"uid": uid_of(pin.brick)})
	return out


## The page's asks, answered in order; one batch at a time.
func _answer_page() -> void:
	var asked: Variant = JavaScriptBridge.eval(
		"(() => { const a = window.brickworksTogetherAsk; window.brickworksTogetherAsk = undefined;"
		+ " return a === undefined ? '' : JSON.stringify(a); })()", true)
	if asked != null and not str(asked).is_empty():
		var asks: Variant = JSON.parse_string(str(asked))
		var answers: Array = []
		_answering = true
		for ask: Variant in (asks if asks is Array else [asks]):
			if not ask is Dictionary:
				continue
			var one: Dictionary = ask
			if one.has("op"):
				answers.append(await check_edit(one))
			elif bool(one.get("text", false)):
				var parts: Dictionary = {}
				for uid: String in _ids:
					var brick: BrickWorld.Brick = world.get_brick(int(_ids[uid]))
					if brick != null:
						parts[uid] = brick.part_id
				answers.append({"ok": true, "hash": model_hash(), "text": model_text(),
					"uids": uids(), "parts": parts, "seq": seq, "waiting": waiting()})
		JavaScriptBridge.eval("window.brickworksTogetherDone = %s" % JSON.stringify(answers), true)
		_answering = false


# -- the server ---------------------------------------------------------------

func _ask(op: String, body: Dictionary, timeout: float = 20.0) -> Array:
	# A guest's pass (togetherguest), or the account's sign-in; joining as a
	# guest asks with neither (_authorization).
	# A guest becoming a member (reds10) asks with the account's sign-in,
	# while every other ask goes on with the pass until the answer is in.
	var session: String = ""
	if not guest.is_empty() and op != "member":
		session = str(guest.get("pass", ""))
	elif op != "guest_join":
		session = await account.access_token() if account != null else ""
		if session.is_empty():
			return [401, {"error": "Sign in to build together."}]
	if session != _session_token and op != "guest_join" and op != "member":
		_session_token = session
		if not _pending.is_empty():
			_keep_pending()
	if OS.has_feature("web"):
		return await _ask_page(op, body, session, timeout)
	var http := HTTPRequest.new()
	http.timeout = timeout
	add_child(http)
	var headers := PackedStringArray(["content-type: application/json"])
	if not session.is_empty():
		headers.append("authorization: " + _authorization(session))
	headers.append_array(extra_headers)
	var sent: int = http.request("%s/api/together?op=%s" % [base_url, op], headers,
		HTTPClient.METHOD_POST, JSON.stringify(body, "", false, true))
	if sent != OK:
		http.queue_free()
		return [0, {}]
	var done: Array = await http.request_completed
	# A peer's edit, or who is in, can change what any panel shows (Wake).
	Wake.all("together")
	http.queue_free()
	return [int(done[1]) if int(done[0]) == HTTPRequest.RESULT_SUCCESS else 0,
		_parsed((done[3] as PackedByteArray).get_string_from_utf8())]


## An answer's JSON object, or {}: an answer timed out is empty, and a
## proxy's error page is not JSON; neither is said on the console.
static func _parsed(raw: String) -> Dictionary:
	var json := JSON.new()
	return json.data if not raw.is_empty() and json.parse(raw) == OK and json.data is Dictionary else {}


## In a browser, the page's own fetch, answered the moment the answer is in.
## HTTPRequest is polled once a frame and takes a frame for each of its
## states (sent, the head, the body), so a change from the other side waited
## two or three frames after it had arrived: in a browser drawing in software,
## at 150 ms a frame, half a second of every change (tools/web/
## together_timing.mjs, 2026-10-24).
##
## And a poll's answer read a line at a time (api/together.js poll, stream):
## who is in it and where each is working comes as it changes, taken the
## moment the page has it, while the poll waits on. Answered whole, a
## pointer moved while the next poll was asked waited out the turnaround:
## the page's frame (300 ms drawing in software) and a trip to the server
## and its database (presence, 2026-10-30).
var _page_answers: Dictionary = {}
var _page_answer: JavaScriptObject = null
var _page_heard: JavaScriptObject = null
var _page_asked: int = 0
## The poll whose lines are taken; a line of any other is not.
var _page_poll: int = -1
signal _page_answered(id: int)


func _ask_page(op: String, body: Dictionary, session: String, timeout: float) -> Array:
	if _page_answer == null:
		_page_answer = JavaScriptBridge.create_callback(_on_page_answer)
		JavaScriptBridge.get_interface("window").brickworksTogetherAnswer = _page_answer
		_page_heard = JavaScriptBridge.create_callback(_on_page_heard)
		JavaScriptBridge.get_interface("window").brickworksTogetherHeard = _page_heard
	_page_asked += 1
	var id: int = _page_asked
	if op == "poll":
		body = body.duplicate()
		body["stream"] = true
		_page_poll = id
	var words: String = JSON.stringify(body, "", false, true)
	# Changes on their way go on to the server if the page is closed meanwhile.
	var kept_alive: bool = op == "send" and words.to_utf8_buffer().size() < KEPT_ALIVE_SEND
	# Lines: each but the last ({"more": ...}) handed over as it comes, the
	# last the answer; a refusal after the first line is said in the last.
	PageFetch.asked("%s/api/together?op=%s" % [base_url, op])
	JavaScriptBridge.eval(("(() => { const stop = new AbortController(); setTimeout(() => stop.abort(), %d);"
		+ " fetch(%s, {method: 'POST', headers: %s, body: %s, signal: stop.signal, keepalive: %s})"
		+ ".then(async (r) => { if (!r.body || !(r.headers.get('content-type') || '').includes('ndjson'))"
		+ " return window.brickworksTogetherAnswer(%d, r.status, await r.text());"
		+ " const reader = r.body.getReader(), text = new TextDecoder(); let kept = '', last = '', code = r.status;"
		+ " const take = (line) => { if (line.startsWith('{\"more\":')) window.brickworksTogetherHeard(%d, line);"
		+ " else if (line) { last = line; if (line.startsWith('{\"refused\":')) code = JSON.parse(line).refused; } };"
		+ " for (;;) { const got = await reader.read();"
		+ " const now = got.done ? text.decode() : text.decode(got.value, {stream: true}); const cut = now.lastIndexOf('\\n');"
		+ " if (cut < 0) kept += now; else { (kept + now.slice(0, cut)).split('\\n').forEach(take); kept = now.slice(cut + 1); }"
		+ " if (got.done) { take(kept); break; } }"
		+ " window.brickworksTogetherAnswer(%d, code, last); })"
		+ ".catch(() => window.brickworksTogetherAnswer(%d, 0, '')); })()") % [int(timeout * 1000.0),
		JSON.stringify("%s/api/together?op=%s" % [base_url, op]), JSON.stringify(_page_headers(session)),
		JSON.stringify(words), "true" if kept_alive else "false", id, id, id, id], true)
	while not _page_answers.has(id):
		await _page_answered
	var got: Array = _page_answers[id]
	_page_answers.erase(id)
	return [int(got[0]), _parsed(str(got[1]))]


## The authorization a request carries with [param session]: a guest's pass
## ("Guest", api/together.js GUEST_PASS) while this side is in as one and asks
## with it, else the account's sign-in (a guest becoming a member asks so).
func _authorization(session: String) -> String:
	return ("Guest " if not guest.is_empty() and session == str(guest.get("pass", "")) else "Bearer ") + session


func _page_headers(session: String) -> Dictionary:
	var headers: Dictionary = {"content-type": "application/json"}
	if not session.is_empty():
		headers["authorization"] = _authorization(session)
	for line: String in extra_headers:
		headers[line.get_slice(":", 0).strip_edges()] = line.substr(line.find(":") + 1).strip_edges()
	return headers


func _on_page_answer(args: Array) -> void:
	Wake.all("together")
	_page_answers[int(args[0])] = [int(args[1]), str(args[2])]
	_page_answered.emit(int(args[0]))


## A line of the page's poll, which waits on: who is in it, now.
func _on_page_heard(args: Array) -> void:
	Wake.all("together")
	if live and int(args[0]) == _page_poll:
		_heard_people(_parsed(str(args[1])), _unix_ms())


static func _trouble(got: Array, doing: String) -> String:
	var why: String = str((got[1] as Dictionary).get("error", "")) if got[1] is Dictionary else ""
	if int(got[0]) == 0:
		return "%s: Brickworks could not be reached." % doing
	return "%s: %s." % [doing, why if not why.is_empty() else "the server said %d" % int(got[0])]


static func _refused_words(code: int, got: Array) -> String:
	var why: String = str((got[1] as Dictionary).get("error", "")) if got[1] is Dictionary else ""
	if code == 410:
		return "The owner ended the session. What was built is still here: a copy, yours to keep or not."
	if not why.is_empty():
		return why.substr(0, 1).to_upper() + why.substr(1) + "."
	return "The session refused this copy."
