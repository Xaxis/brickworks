## carrev2: a second review of simplestart2's one stamp (535bceb3c). The car is
## untouched, and a file "as it was opened", only while [world.generation(),
## world.outside] equals the stamp taken as it opened. world.outside counts
## every mark (a touch, the watch hearing the revision move, a session's call
## as it begins and ends), not what changed, so this probe attacks both sides:
## a model read as changed when nothing was (New asks over a file just opened),
## and one read as untouched when something was. Headless (a CPU slot), a
## phone's layout; --desktop for a desktop's. Run beside pre261 (the probes
## copied in) at the same moment: pre261's answer is the bar for "New asks".
##
##   godot --headless --path . --script src/dev/carrev2_probe.gd -- --headless-ok
##   tools/probe.sh carrev2_probe -- --headless-ok [--desktop] [--case=start,library,lift,refused,race,cut]
##
## --case= (all when not said):
##   start    a signed-in start with no model anywhere: the bare baseplate the
##            car comes onto once the account says it has none (Main._maybe_start:
##            _open, then _lay_baseplate, the store listening): it is the car
##            untouched (Simple's own plate, a design's room, New asks nothing).
##            Also the car opened by _open alone, as the other probes open it.
##   library  a set opened as its page opens it (?library=, Main._maybe_open_library)
##            and as a session's open_model library= opens it (AppTools), each
##            over the untouched car: New right after asks nothing.
##   lift     a part lifted into hand and put back where it stood (nothing
##            recorded, nothing changed): over the car, it is still the car
##            untouched (Simple's own plate, New asks nothing); over the
##            person's own file just opened, New asks nothing.
##   refused  a session's edit_model refused (no such part) over the person's
##            own file just opened: nothing changed, New asks nothing.
##   race     the person's own file opened (Main._open) and a part painted in
##            the same frame, then a session begun over it (forget_history):
##            New asks before the paint goes.
##   cut      a cut kept with the car (See inside, saved in its file): the car
##            is not untouched, and Simple does not put it away unasked.
## Exits non-zero when a check fails: a FAIL is a finding.
extends "res://src/dev/simplestart3_probe.gd"

const BOOK := "omr-99999-1"
const SET_NAME := "Carrev Probe Set"


## A library that answers with the house for any id, as empty_open_probe's.
class FakeLibrary extends ModelLibrary:
	var text: String = ""
	var called: String = ""

	func find(id: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"id": id, "name": called, "set": "", "file": "probe.ldr", "author": "Probe",
			"licence": "CCAL 2.0", "page": "https://library.ldraw.org/omr/sets/1"}

	func model_text(_entry: Dictionary, _job: Working.Job = null) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"text": text, "error": ""}


func _run() -> void:
	if not await _start("start,library,lift,refused,race,cut"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	var books := FakeLibrary.new()
	books.text = FileAccess.get_file_as_string(SS_HOUSE)
	books.called = SET_NAME
	root.add_child(books)
	_main.set("_model_library", books)
	for one: String in ["start", "library", "lift", "refused", "race", "cut"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"start":
				await _case_signed_start()
			"library":
				await _case_library()
			"lift":
				await _case_lift()
			"refused":
				await _case_refused_call()
			"race":
				await _case_race()
			"cut":
				await _case_cutkept()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "carrev2_probe"


## New pressed now: whether it asked (and the question put away unanswered).
##
## With document tabs on (always, for a person, since rel-m398), New over a
## model that is somebody's goes into a tab of its own beside it and asks
## nothing: the model stays as it was in its own tab, so nothing is lost
## (DocumentManager.untouched decides; only the untouched car or an empty
## Untitled is replaced in place, asking first if it has changes not saved).
## [member _new_beside] says New went beside and the model's tab kept it as it
## was. That new tab is then closed with its ×, as a person closes a tab they
## did not want (empty, nothing asked), so the model's own tab is shown again:
## this probe's _world, _builder and _store are that tab's. Left open, every
## case after it worked on a tab not shown (EDIT TRIPWIRE: "by the person's
## hand on document … which is not the one shown", redprobes2).
func _new_asks() -> bool:
	var bar: ModelBar = _bar()
	var docs: DocumentManager = _main.get("_docs")
	var was: DocView = docs.active()
	var text_was: String = _store.saved_text()
	_new_beside = false
	var ask: BwDialog = bar.get("_confirm_new")
	if ask != null:
		ask.close(BwDialog.Result.DISMISSED)
	await bar.ask_for_new()
	await _frames(4)
	ask = bar.get("_confirm_new")
	var asked: bool = ask != null
	if ask != null:
		ask.close(BwDialog.Result.DISMISSED)
	await _frames(2)
	var beside: DocView = docs.active()
	if beside != was and docs.views.has(was):
		_main.call("close_view", beside)
		for _n: int in 300:
			await process_frame
			var closing: BwDialog = bar.close_question()
			if closing != null:
				closing.close(BwDialog.Result.EXTRA)
			if not docs.views.has(beside):
				break
		await _frames(4)
		if docs.active() != was:
			_main.call("show_tab", was)
			await _frames(4)
		_new_beside = docs.active() == was and _store.saved_text() == text_was
		_note2("...New went into a tab of its own beside the model (closed again: %s), the model's tab kept it as it was: %s"
			% [str(not docs.views.has(beside)), str(_new_beside)])
	return asked


## New, pressed by [method _new_asks], went into a tab of its own and left the
## model as it was in its tab: nothing of it lost, nothing asked.
var _new_beside: bool = false


## Whether New kept the model: it asked before it went ([param asked]), or it
## went beside it, the model kept in its tab ([member _new_beside]).
func _new_keeps(asked: bool) -> bool:
	return asked or _new_beside


func _house_opened() -> bool:
	return _parts_now().size() == ModelStore.count_in(FileAccess.get_file_as_string(SS_HOUSE))


## The person's own file, Mine.ldr in their saves, opened as File › Open opens one.
func _own_path() -> String:
	var path: String = ModelStore.SAVE_DIR + "Mine.ldr"
	_write(path, FileAccess.get_file_as_string(SS_HOUSE))
	return path


func _marks() -> String:
	return "outside %d, generation %d, undo %d" % [_world.outside, _world.generation(),
		_builder.history_depth()]


# -- a signed-in start with no model: the car _maybe_start opens -------------------------


## A bare baseplate as a signed-in start leaves it (_start_bare), the store
## listening, nothing saved here.
func _bare_start() -> void:
	await _car_ready()
	_empty_saves()
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	await _frames(6)
	_main.set("_start_bare", true)
	_main.set("_start_decided", false)
	_main.set("_sample_untouched", false)


## The car that start ended on, judged: untouched, New, a design's room,
## Simple. [param how] says which way it came.
func _judge_start_car(how: String) -> void:
	await _frames(30)
	await _autosave_long()
	var opened: bool = _store.example and _parts_now().size() > 0
	var state: Dictionary = _state()
	_note2("%s: the car %s (%d parts, %d floor plates), %s; %s" % [how, "opened" if opened else "NOT opened",
		_parts_now().size(), _store.scenery.size(), _words_of(state), _marks()])
	if not _check("%s: ...the car is on the baseplate, so the checks after mean something" % how, opened):
		return
	_check("%s: ...Save would write the car as it ships" % how, not state["differs"])
	_check("%s: it is the car untouched (untouched %s)" % [how, str(state["untouched"])],
		state["untouched"])
	var unsaved: bool = _store.has_unsaved_work()
	_check("%s: ...New asks nothing over it (unsaved work %s)" % [how, str(unsaved)], not unsaved)
	var had: Array = _parts_now()
	var got: Array = await _simple_now(had)
	_note2("%s: ...then Simple: %s, asked %s" % [how, got[0], str(got[1])])
	_check("%s: ...Simple gives its own plate, as over the car untouched (%s, asked %s)" % [how, got[0],
		str(got[1])], got[0] == "plate" and not got[1])


func _case_signed_start() -> void:
	# As Main._maybe_start runs it, by its own call: an account signed in, with
	# no model here or there, its car opened on the bare baseplate.
	await _bare_start()
	var account: Account = _main.get("_account")
	var was: Account.State = account.state
	account.state = Account.State.SIGNED_IN
	_main.set("start_for_probe", true)
	var bare: bool = bool(_main.call("_still_bare"))
	_main.call("_maybe_start")
	var decided: bool = bool(_main.get("_start_decided"))
	_note2("Main._maybe_start over the bare baseplate (bare %s): decided %s, \"%s\"" % [str(bare),
		str(decided), _store.title])
	# Never the example car on a new device now (firstbuild4): the bare
	# baseplate stays, and over it what a signed-in start meets.
	await _frames(30)
	var opened: bool = _store.example and _parts_now().size() > 0
	_check("a signed-in start with no model: the bare baseplate stays, never the example car (%d parts)"
		% _parts_now().size(), not opened and bool(_main.call("_still_bare")))
	# Signed in is somebody seen before, if not on this device: Welcome back
	# over it, never the first visit's card (0a75e7a8b, 12-09: the pool account
	# on a new computer was told to build its first house).
	var welcome: RefCounted = _main.get("_welcome_shown")
	var start: Control = _main.get("_studio_start")
	var back: bool = start != null and bool(start.call("is_open"))
	var first: bool = welcome != null and bool(welcome.call("is_open"))
	_check("...Welcome back over it (%s), not the first visit's welcome (%s)" % [str(back), str(first)],
		back and not first)
	if welcome != null:
		welcome.call("put_away")
	if start != null:
		start.call("close", "probe")
	account.state = was
	_main.set("start_for_probe", false)
	await _to_full()

	# The two lines _maybe_start runs, by themselves (main.gd: _open, then
	# _lay_baseplate), whatever the account plumbing above did.
	await _bare_start()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _judge_start_car("the car opened then its floor laid, as _maybe_start does")
	await _to_full()

	# And a design asked for over that car: the room is made, the car goes.
	await _bare_start()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _frames(30)
	_main.call("_make_room", "Little wall")
	await _frames(6)
	var parts: int = _parts_now().size()
	_note2("a design asked for over that car: %d parts, \"%s\"" % [parts, _store.title])
	_check("a design asked for over a signed-in start's car takes the car off for its room (%d parts)"
		% parts, parts == 0)
	await _to_full()


# -- a set opened from its page, and by a session ------------------------------------------


func _case_library() -> void:
	await _car_ready()
	_main.set("_from_library", BOOK)
	await _main.call("_maybe_open_library")
	await _settled()
	var opened: bool = _house_opened()
	var unsaved: bool = _store.has_unsaved_work()
	_note2("a set opened as its page opens it: %s, \"%s\", %d parts, unsaved %s; %s; said \"%s\""
		% [str(opened), _store.title, _parts_now().size(), str(unsaved), _marks(), _bar().status_text()])
	_check("...the set opened, so the checks after mean something", opened)
	var asked: bool = await _new_asks()
	_check("a set just opened from its page (?library=): New asks nothing (asked %s, unsaved %s)"
		% [str(asked), str(unsaved)], opened and not asked)

	await _car_ready()
	var answer: String = str(await _tools.run("open_model", {"library": BOOK, "discard_changes": true})) \
		.replace("\n", " ").left(140)
	await _settled()
	opened = _house_opened()
	unsaved = _store.has_unsaved_work()
	_note2("a session's open_model library=: %s; \"%s\", unsaved %s; %s" % [answer, _store.title,
		str(unsaved), _marks()])
	_check("...the session's open put the set down", opened)
	asked = await _new_asks()
	_check("a set a session just opened (open_model library=): New asks nothing (asked %s)" % str(asked),
		opened and not asked)
	await _to_full()


# -- a part lifted and put back where it stood --------------------------------------------


func _lift_and_back() -> String:
	var id: int = int(_plain_ids()[0])
	var lifted: bool = _builder.lift_brick(id)
	await _frames(10)
	var held: bool = _builder.holds_lift()
	_builder.put_hand_back()
	await _frames(10)
	return "lifted %s, held %s, back %s" % [str(lifted), str(held), str(not _builder.holds_lift())]


func _case_lift() -> void:
	await _car_ready()
	var had: Array = _parts_now()
	var how: String = await _lift_and_back()
	await _autosave_long()
	var state: Dictionary = _state()
	_note2("the car, a part lifted and put back: %s; parts as they were %s; %s; %s" % [how,
		str(_parts_now() == had), _words_of(state), _marks()])
	_check("...Save would write the car as it ships, nothing changed", not state["differs"])
	_check("the car, a part lifted and put back where it stood: still the car untouched (untouched %s)"
		% str(state["untouched"]), state["untouched"])
	var unsaved: bool = _store.has_unsaved_work()
	_check("...New asks nothing over it (unsaved work %s)" % str(unsaved), not unsaved)
	var got: Array = await _simple_now(had)
	_note2("...then Simple: %s, asked %s" % [got[0], str(got[1])])
	_check("...and Simple gives its own plate, as over the car untouched (%s, asked %s)" % [got[0],
		str(got[1])], got[0] == "plate" and not got[1])

	await _car_ready()
	var opened: bool = await _open(_own_path())
	var fresh: bool = _store.has_unsaved_work()
	how = await _lift_and_back()
	var unsaved_after: bool = _store.has_unsaved_work()
	_note2("the person's own file just opened (unsaved %s), a part lifted and put back: %s; unsaved %s; %s"
		% [str(fresh), how, str(unsaved_after), _marks()])
	_check("...the file opened, and New would ask nothing over it then", opened and not fresh)
	var asked: bool = await _new_asks()
	_check("the person's own file just opened, a part lifted and put back: New asks nothing (asked %s)"
		% str(asked), not asked)
	_empty_saves()
	await _to_full()


# -- a session's call that changes nothing -------------------------------------------------


func _case_refused_call() -> void:
	var socket: Node = _socket()
	await _car_ready()
	var opened: bool = await _open(_own_path())
	var before: Array = _parts_now()
	var answer: String = str(await socket.call("_run", "edit_model", _add_call("no_such_part_x"), null)) \
		.replace("\n", " ").left(140)
	await _settled()
	var same: bool = _parts_now() == before
	var unsaved: bool = _store.has_unsaved_work()
	_note2("the person's own file just opened (%s), a session's edit_model refused: %s; parts as they were %s; unsaved %s; %s"
		% [str(opened), answer, str(same), str(unsaved), _marks()])
	_check("...nothing changed", opened and same)
	var asked: bool = await _new_asks()
	_check("the person's own file just opened, a session's refused call: New asks nothing (asked %s)"
		% str(asked), not asked)
	socket.queue_free()
	_empty_saves()
	await _to_full()


# -- an edit in the frame the open ends ----------------------------------------------------


func _case_race() -> void:
	await _car_ready()
	var path: String = _own_path()
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path(path))
	# The same frame: before the store's watch has heard the open.
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	var to: int = 1 if brick.color_code != 1 else 4
	_builder.paint_brick(brick.id, to)
	await _frames(30)
	var painted: bool = _store.has_unsaved_work()
	var together: Together = await _session_alone()
	_builder.forget_history()
	await _frames(4)
	var begun: bool = _store.has_unsaved_work()
	_note2("own file opened and a part painted in the same frame: unsaved %s; a session begun: unsaved %s; %s"
		% [str(painted), str(begun), _marks()])
	_check("...painted, New asks (unsaved work %s)" % str(painted), painted)
	_check("own file opened, painted in the frame it opened, then a session begun: New still asks before the paint goes (unsaved work %s)"
		% str(begun), begun)
	await together.end()
	await _frames(6)
	_empty_saves()
	await _to_full()


# -- a cut kept with the car ---------------------------------------------------------------


func _case_cutkept() -> void:
	await _car_ready()
	var shell: Shell = _main.get("_shell")
	var had: Array = _parts_now()
	shell.see_inside.set_cut(true)
	await _frames(10)
	await _autosave_long()
	var state: Dictionary = _state()
	_note2("the car, cut (See inside): cutting %s, kept %s" % [str(shell.see_inside.cutting),
		str(not _world.cut_kept.is_empty())])
	_judge("a cut kept with the car (See inside)", state)
	var got: Array = await _simple_now(had)
	_note2("...then Simple: %s, asked %s; cut kept still %s" % [got[0], str(got[1]),
		str(not _world.cut_kept.is_empty())])
	if state["differs"]:
		_check("a cut kept with the car, then Simple: kept or asked about, never put away unasked (%s, asked %s)"
			% [got[0], str(got[1])], got[0] == "kept" or got[1])
	shell.see_inside.set_cut(false)
	await _to_full()
