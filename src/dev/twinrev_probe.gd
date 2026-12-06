## twinrev: an independent review's attacks on twowin (Save checks the file's
## bytes against what this window read; booklet looks merged three ways).
## Each case: this window (A) knows the model's file as "base"; another
## window (B) saves "theirs" over it; A then changes something and saves.
## Runs in pre261 and in the branch alike (no name only the branch has);
## every check prints, and a FINDING line marks what a reviewer reports.
##   godot --headless --path . --script src/dev/twinrev_probe.gd
##   TWINREV_CASES=oldbuild_own,...   TWINREV_OUT=/abs/dir (bytes of every race)
##   TWINREV_FIX=/abs/dir  (pagesetup2's old_build: made/ and m267_saved/)
##   TWINREV_KT=/abs/dir   (kt4review's fixtures, for plain)
##   TWINREV_ROUNDS=N      (timing: saves of Orthanc timed)
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 5400.0
const CASES := ["oldbuild_own", "oldbuild_own_unedited", "oldbuild_foreign", "samesecond",
	"samesecond_natural", "paced", "readonly", "removed", "saveas", "saveas_same", "twice",
	"twice_looks", "clash", "colour", "deletion", "subcolour", "submodel_add", "stepname_paint",
	"stepname_margin", "undo", "autosave_mid", "restart", "plain", "pollcost"]
const GATEHOUSE := "res://tests/fixtures/steps/gatehouse.mpd"
const ORTHANC := "res://models/orthanc.ldr"
const BASE_MARGIN := 14.0
const THEIR_MARGIN := 21.0
const MY_MARGIN := 17.0

var _failures: int = 0
var _checks: int = 0
var _findings: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _bar: ModelBar
var _socket: Variant
var _rpc_id: int = 0
var _out: String = ""
var _branch: bool = false
var _tag: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


## A check whose failure is a reviewer's finding (data lost or words untrue).
func _expect(what: String, ok: bool) -> bool:
	if not ok:
		_findings += 1
		print("  FINDING [%s] %s" % [_tag, what])
	return _check(what, ok)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("twinrev probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_out = OS.get_environment("TWINREV_OUT")
	_branch = "took_elsewhere" in _store
	print("TREE %s" % ["branch" if _branch else "pre261"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("TWINREV_CASES").split(",", false))
	if cases.is_empty():
		cases = CASES.duplicate()
	for name: String in cases:
		_tag = name
		print("\n== %s" % name)
		var before: int = _failures
		var started: int = Time.get_ticks_msec()
		if has_method("_case_" + name):
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\ntwinrev probe (%s): %d checks, %s, %d findings" % ["branch" if _branch else "pre261",
		_checks, "all passed" if _failures == 0 else "%d FAILED" % _failures, _findings])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- files and acts ------------------------------------------------------------------


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _text(bytes: PackedByteArray) -> String:
	return bytes.get_string_from_utf8()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _keep(label: String, bytes: PackedByteArray) -> void:
	if _out.is_empty():
		return
	var dir: String = _out.path_join("pre261" if not _branch else "branch")
	DirAccess.make_dir_recursive_absolute(dir)
	_put(dir.path_join("%s_%s.ldr" % [_tag, label]), bytes)


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


static func _named(text: String, file: String) -> String:
	return ModelStore.saved_path(ModelStore.title_in(text, file))


func _open(path: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var name: String = path.get_file().get_basename()
	var said: String = await _say("open_model", {"name": name})
	await _settled()
	if not said.begins_with("Opened"):
		print("  open %s: %s" % [name, said.get_slice("\n", 0).left(160)])


func _settled() -> void:
	for _n: int in 3000:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 6000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var ok: bool = not answer.is_empty() and bool(answer[0])
	var said: String = (_bar.get("_status") as Label).text
	return [ok, said]


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	if answer is Dictionary:
		if (answer as Dictionary).has("error"):
			text = "ERROR " + JSON.stringify(answer["error"])
		for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			text += str(block.get("text", ""))
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


func _margin(value: float) -> void:
	print("  page set up margin %s: %s" % [value, _shell.page_setup({"margin": value}).left(90)])


func _title(words: String) -> void:
	print("  page set up title %s: %s" % [words, _shell.page_setup({"title": words}).left(90)])


func _name_step(step: int, words: String) -> void:
	var undo: Array = BookletLooks.change(_world, BookletLooks.key("", step), {"name": words})
	_builder.record(undo, "named step %d" % step)
	_store.touch()
	print("  step %d named %s (%d undo)" % [step, words, undo.size()])


## A part of the model painted another colour: the first in a sub-model's
## copy when [param in_sub], else the first placed in the model itself, or
## the [param nth] from the end when it is negative.
func _paint(in_sub: bool = false, nth: int = 0) -> int:
	var bricks: Array = _world.bricks()
	var pick: BrickWorld.Brick = null
	var own: Array = []
	for brick: BrickWorld.Brick in bricks:
		var sub: bool = not Assemblies.path_of(brick).is_empty()
		if sub == in_sub:
			own.append(brick)
	if own.is_empty():
		own = bricks
	pick = own[nth % own.size()] if nth >= 0 else own[own.size() + nth]
	var colour: int = 4 if pick.color_code != 4 else 1
	var painted: bool = _builder.paint_brick(pick.id, colour)
	_store.touch()
	print("  painted brick %d (%s) %d -> %d: %s" % [pick.id, pick.part_id, pick.color_code, colour,
		painted])
	return pick.id


## The model in the file at [param path], opened: its page set up, step 2's
## name, its placing lines, its parts.
func _reopened(path: String) -> Dictionary:
	await _open(path)
	var sheet: BookletSheet = BookletSheet.of(_world)
	var look: Dictionary = _world.step_looks.get(BookletLooks.key("", 2), {})
	var guides: Variant = (_world.step_looks.get(BookletLooks.BOOKLET, {}) as Dictionary).get("guides")
	return {"margin": sheet.margin, "title": sheet.title, "picture": sheet.picture,
		"paper": sheet.paper, "portrait": sheet.portrait, "guides": guides,
		"name": str(look.get("name", "")), "lines": ModelStore._brick_lines(_text(_bytes(path))),
		"parts": _world.brick_count(), "images": BookletLooks.images(_world).keys()}


func _offer_showing() -> bool:
	var offer: ReloadOffer = _main.get("_reload_offer")
	return offer != null and offer.showing()


func _dismiss_offer() -> void:
	var offer: ReloadOffer = _main.get("_reload_offer")
	if offer != null:
		offer.dismiss()


## gatehouse saved whole by this build with a page set up (margin 14): the
## base both windows have. Returns its path, the window knowing its bytes.
func _gatehouse_base() -> String:
	var fixture: String = FileAccess.get_file_as_string(GATEHOUSE)
	var path: String = _named(fixture, "gatehouse.mpd")
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	_dismiss_offer()
	_put(path, fixture.to_utf8_buffer())
	await _open(path)
	_margin(BASE_MARGIN)
	var first: Array = await _save()
	if not bool(first[0]):
		_check("the base saved (%s)" % _store.refused, false)
	return path


## B's save of the base at [param path]: [param act] done and saved here,
## its bytes kept; then the base put back and opened, so this window (A)
## knows the base. Returns [base, theirs].
func _their_save(path: String, act: Callable) -> Array:
	var base: PackedByteArray = _bytes(path)
	await act.call()
	var made: Array = await _save()
	if not bool(made[0]):
		_check("the other window's save made (%s)" % _store.refused, false)
	var other: PackedByteArray = _bytes(path)
	_check("the other window's save differs from the base", other != base)
	_put(path, base)
	await _open(path)
	_keep("base", base)
	_keep("theirs", other)
	return [base, other]


## B's save landing: more than a second after A read the file.
func _land(path: String, bytes: PackedByteArray) -> void:
	await _frames(30)
	OS.delay_msec(1100)
	_put(path, bytes)


## A Save here that must not write over B's: refused, said, offered, B's
## bytes on disk as they landed.
func _asked(path: String, theirs: PackedByteArray, what: String) -> Array:
	var saved: Array = await _save()
	await _frames(6)
	var now: PackedByteArray = _bytes(path)
	_keep("after", now)
	print("  saved: %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(200),
		str(saved[1]).left(200)])
	_expect("%s: not written over in silence (refused, asked)" % what,
		not bool(saved[0]) and not _store.refused.is_empty())
	_expect("%s: the other window's save on disk as it landed" % what, now == theirs)
	_dismiss_offer()
	return saved


# -- cases ---------------------------------------------------------------------------


## The old build's own save, as rel-m267's code wrote it (pagesetup2's
## m267_saved, run on these files), saved under the name it was opened
## with: its three name lines (or TITLE) as the file has them. [base, theirs].
func _old_build_pair(kind: String) -> Array:
	var fix: String = OS.get_environment("TWINREV_FIX")
	var made: PackedStringArray = FileAccess.get_file_as_string(fix.path_join("made/%s.mpd" % kind)).split("\n")
	var old: PackedStringArray = FileAccess.get_file_as_string(fix.path_join("m267_saved/%s.mpd" % kind)).split("\n")
	if made.size() < 4 or old.size() < 4:
		_check("pagesetup2's files for %s in %s" % [kind, fix], false)
		return []
	if kind == "foreign":
		# Saved as "foreign" there; as the same model, its TITLE is the base's.
		old[1] = made[1]
	else:
		# The app's own: its FILE, title and Name lines are the model's name;
		# the base given the name the old build wrote, so the two name it alike.
		for n: int in 3:
			made[n] = old[n]
	return ["\n".join(made).to_utf8_buffer(), "\n".join(old).to_utf8_buffer()]


func _old_build(kind: String, edit: bool) -> void:
	var pair: Array = _old_build_pair(kind)
	if pair.is_empty():
		return
	var base: PackedByteArray = pair[0]
	var theirs: PackedByteArray = pair[1]
	_keep("base", base)
	_keep("theirs", theirs)
	var path: String = _named(_text(base), kind + ".mpd")
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	_put(path, base)
	await _open(path)
	var sheet: BookletSheet = BookletSheet.of(_world)
	print("  A opened %s: margin %s picture \"%s\" paper %s portrait %s, %d parts" % [path.get_file(),
		sheet.margin, sheet.picture, sheet.paper, sheet.portrait, _world.brick_count()])
	_check("the base has its page set up (picture %s)" % sheet.picture, not sheet.picture.is_empty())
	await _land(path, theirs)
	var offered: bool = _store.saved_elsewhere()
	print("  the old build's save landed: saved_elsewhere %s" % offered)
	if edit:
		_paint()
	var saved: Array = await _save()
	var now: PackedByteArray = _bytes(path)
	_keep("after", now)
	print("  saved: %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(160),
		str(saved[1]).left(240)])
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, picture \"%s\", paper %s portrait %s, guides %s, images %s" % [
		got["margin"], got["picture"], got["paper"], got["portrait"], got["guides"], got["images"]])
	var page_kept: bool = not str(got["picture"]).is_empty() and bool(got["portrait"])
	if bool(saved[0]):
		_expect("A's page set up (A4 portrait, the picture behind its pages) is in the file after A's "
			+ "Save, as A had it (an old build dropped it, and nobody chose to)", page_kept)
		_expect("the bar does not say a page set up was kept when it was taken off",
			page_kept or not str(saved[1]).contains("page set up"))
	else:
		print("  asked: the old build's save is on disk as it landed: %s" % [now == theirs])


func _case_oldbuild_own() -> void:
	await _old_build("own_worked", true)


func _case_oldbuild_own_unedited() -> void:
	await _old_build("own_worked", false)


func _case_oldbuild_foreign() -> void:
	await _old_build("foreign", true)


## B's save lands in the second A read the file, the same size: the file
## replaced by a copy of the same size and second (a sync tool's cp -p, or
## the two saves in one second). Its mtime set to A's known time.
func _case_samesecond() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	var theirs: PackedByteArray = pair[1]
	_check("their save is the base's size (%d, %d)" % [theirs.size(), (pair[0] as PackedByteArray).size()],
		theirs.size() == (pair[0] as PackedByteArray).size())
	var known: int = int(_store.get("_known_time"))
	_put(path, theirs)
	var stamp: int = FileAccess.get_modified_time(path)
	if stamp != known:
		var out: Array = []
		OS.execute("touch", ["-m", "-d", "@%d" % known, ProjectSettings.globalize_path(path)], out, true)
	print("  landed at %d, A knew %d; now %d" % [stamp, known, FileAccess.get_modified_time(path)])
	var poll: bool = _store.saved_elsewhere()
	_title("Same second")
	var saved: Array = await _save()
	_keep("after", _bytes(path))
	print("  poll %s; saved %s; refused \"%s\"; bar \"%s\"" % [poll, saved[0], _store.refused.left(120),
		str(saved[1]).left(160)])
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])
	_expect("a save of the same size in the same second: B's margin %s kept or asked (got %s, saved %s)"
		% [THEIR_MARGIN, got["margin"], saved[0]], not bool(saved[0])
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))


## The same without setting any time: A saves, B's save of the same size
## lands within that second (tried until it does).
func _case_samesecond_natural() -> void:
	var path: String = await _gatehouse_base()
	var words: Array = ["Alpha", "Bravo", "Delta", "Gamma", "Kappa", "Sigma", "Omega", "Theta"]
	var landed: bool = false
	for n: int in words.size():
		_title(str(words[n]))
		var mine: Array = await _save()
		var known: int = int(_store.get("_known_time"))
		var written: String = _text(_bytes(path))
		var theirs: PackedByteArray = written.replace("MARGIN %d" % int(BASE_MARGIN),
			"MARGIN %d" % int(THEIR_MARGIN)).to_utf8_buffer()
		_put(path, theirs)
		if FileAccess.get_modified_time(path) == known and bool(mine[0]):
			landed = true
			_keep("theirs", theirs)
			print("  try %d: B's save landed in A's second %d" % [n + 1, known])
			break
		print("  try %d: the second turned (%d vs %d); again" % [n + 1, FileAccess.get_modified_time(path), known])
		_put(path, written.to_utf8_buffer())
		await _open(path)
		OS.delay_msec(50)
	if not _check("B's save landed in the second A wrote", landed):
		return
	_paint()
	var saved: Array = await _save()
	_keep("after", _bytes(path))
	print("  saved %s; refused \"%s\"" % [saved[0], _store.refused.left(120)])
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s" % got["margin"])
	_expect("B's margin %s, saved in the second A wrote, kept or asked (got %s, saved %s)" % [
		THEIR_MARGIN, got["margin"], saved[0]], not bool(saved[0])
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))


## Orthanc: A's paced Save is making its text on a worker when B's save (a
## part painted) lands; nothing then checks again before the write.
func _case_paced() -> void:
	var fixture: PackedByteArray = FileAccess.get_file_as_bytes(ORTHANC)
	var path: String = _named(_text(fixture), "orthanc.ldr")
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	_put(path, fixture)
	await _open(path)
	print("  Orthanc open: %d parts; says_writing %s" % [_world.brick_count(), _store.says_writing()])
	# B's save: the base with its last part line another colour.
	var lines: PackedStringArray = _text(fixture).split("\n")
	for n: int in range(lines.size() - 1, -1, -1):
		var fields: PackedStringArray = lines[n].strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1":
			fields[1] = "1" if fields[1] != "1" else "4"
			lines[n] = " ".join(fields)
			break
	var theirs: PackedByteArray = "\n".join(lines).to_utf8_buffer()
	await _frames(30)
	OS.delay_msec(1100)
	_paint()
	var answer: Array = []
	var started: int = Time.get_ticks_msec()
	_saved_into(answer)
	# Until the paced save is under way (Written.saving): its check of the
	# file made, its text being made; then B's save lands.
	var frames: int = 0
	var written: Variant = _store.get("_written")
	var saving: int = 0
	while answer.is_empty() and frames < 600 and saving <= 0:
		await process_frame
		frames += 1
		saving = int((written as Object).get("saving")) if written is Object else -1
	await process_frame
	frames += 1
	_put(path, theirs)
	var mid: bool = answer.is_empty()
	print("  B's save landed %d frames, %d ms into A's Save; still saving %s (saving %d)" % [frames,
		Time.get_ticks_msec() - started, mid, saving])
	for _n: int in 6000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var now: PackedByteArray = _bytes(path)
	_keep("theirs", theirs)
	_keep("after", now)
	var said: String = (_bar.get("_status") as Label).text
	print("  saved %s; refused \"%s\"; bar \"%s\"; poll after %s" % [answer, _store.refused.left(120),
		said.left(120), _store.saved_elsewhere()])
	if not _check("B's save landed while A's Save was under way", mid):
		return
	var lost: bool = not answer.is_empty() and bool(answer[0]) and now != theirs \
		and ModelStore._brick_lines(_text(now)) != ModelStore._brick_lines(_text(theirs))
	var theirs_lines: PackedStringArray = ModelStore._brick_lines(_text(theirs))
	var now_lines: PackedStringArray = ModelStore._brick_lines(_text(now))
	var kept_theirs: int = 0
	for line: String in theirs_lines:
		if now_lines.has(line):
			kept_theirs += 1
	print("  B's placing lines in the file after: %d of %d" % [kept_theirs, theirs_lines.size()])
	_expect("B's part, saved while A's paced Save made its text, kept or asked (written over in "
		+ "silence: %s)" % lost, not lost)


## B's look saved, then the file made read-only: A's Save cannot write.
## Then writable again: A's Save keeps B's look and A's.
func _case_readonly() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	var real: String = ProjectSettings.globalize_path(path)
	var out: Array = []
	OS.execute("chmod", ["444", real], out, true)
	_title("Read only")
	var depth: int = _builder.history_depth()
	var saved: Array = await _save()
	print("  read-only: saved %s; refused \"%s\"; bar \"%s\"; history %d -> %d" % [saved[0],
		_store.refused.left(160), str(saved[1]).left(200), depth, _builder.history_depth()])
	_check("read-only: not saved", not bool(saved[0]))
	_expect("read-only: B's save on disk as it landed", _bytes(path) == pair[1])
	_expect("read-only: the bar says it was not saved (\"%s\")" % str(saved[1]).left(120),
		not str(saved[1]).begins_with("saved"))
	print("  A's margin now %s (B's %s)" % [BookletSheet.of(_world).margin, THEIR_MARGIN])
	_dismiss_offer()
	OS.execute("chmod", ["644", real], out, true)
	var again: Array = await _save()
	print("  writable: saved %s; refused \"%s\"; bar \"%s\"" % [again[0], _store.refused.left(160),
		str(again[1]).left(200)])
	_keep("after", _bytes(path))
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])
	_expect("writable again: B's margin kept or asked", not bool(again[0])
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))
	_expect("writable again: A's title kept when saved", not bool(again[0])
		or str(got["title"]) == "Read only")


## The file removed after A read it: Save writes it again, A's model.
func _case_removed() -> void:
	var path: String = await _gatehouse_base()
	await _open(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_title("Removed")
	var saved: Array = await _save()
	print("  removed: saved %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(120),
		str(saved[1]).left(160)])
	_check("removed: written again", bool(saved[0]) and FileAccess.file_exists(path))
	var got: Dictionary = await _reopened(path)
	_check("removed: A's title and margin in it", str(got["title"]) == "Removed"
		and is_equal_approx(float(got["margin"]), BASE_MARGIN))


## B's look saved; A saves as another name: B's file untouched, and A's
## next Saves write A's file only.
func _case_saveas() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	_title("Saved as")
	var ok: bool = _store.save_as("Twinrev other")
	await _frames(6)
	var other: String = ModelStore.saved_path("Twinrev other")
	print("  save as: %s; refused \"%s\"; title now %s" % [ok, _store.refused.left(120), _store.title])
	_check("saved as another name", ok and FileAccess.file_exists(other))
	_expect("save as: B's file untouched", _bytes(path) == pair[1])
	_margin(MY_MARGIN)
	var saved: Array = await _save()
	print("  then Save: %s; bar \"%s\"" % [saved[0], str(saved[1]).left(160)])
	_expect("then Save: B's file still untouched", _bytes(path) == pair[1])
	_dismiss_offer()


## Save as the model's own name, replacing it (over): as Save.
func _case_saveas_same() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	_title("Same name")
	var ok: bool = _store.save_as(_store.title, true)
	await _frames(6)
	print("  save as the same name (over): %s; refused \"%s\"" % [ok, _store.refused.left(160)])
	_keep("after", _bytes(path))
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])
	_expect("save as the same name: B's margin kept or asked", not ok
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))


## B saves a look, then a part: the second offered, and Save asks.
func _case_twice() -> void:
	var path: String = await _gatehouse_base()
	var base: PackedByteArray = _bytes(path)
	_margin(THEIR_MARGIN)
	await _save()
	var first: PackedByteArray = _bytes(path)
	_paint()
	await _save()
	var second: PackedByteArray = _bytes(path)
	_put(path, base)
	await _open(path)
	await _land(path, first)
	var poll1: bool = _store.saved_elsewhere()
	await _land(path, second)
	var poll2: bool = _store.saved_elsewhere()
	print("  polls: after the look %s, after the part %s" % [poll1, poll2])
	_check("after the part: the reload offered", poll2)
	_title("Twice")
	await _asked(path, second, "B saved a look, then a part")


## B saves a look twice (margin, then a step's name): both kept with A's.
func _case_twice_looks() -> void:
	var path: String = await _gatehouse_base()
	var base: PackedByteArray = _bytes(path)
	_margin(THEIR_MARGIN)
	await _save()
	var first: PackedByteArray = _bytes(path)
	_name_step(2, "Roof")
	await _save()
	var second: PackedByteArray = _bytes(path)
	_put(path, base)
	await _open(path)
	await _land(path, first)
	await _land(path, second)
	_title("Twice looks")
	var saved: Array = await _save()
	print("  saved %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(120),
		str(saved[1]).left(200)])
	_keep("after", _bytes(path))
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, step 2 \"%s\", title \"%s\"" % [got["margin"], got["name"], got["title"]])
	_expect("B's two looks kept or asked", not bool(saved[0])
		or (is_equal_approx(float(got["margin"]), THEIR_MARGIN) and str(got["name"]) == "Roof"))
	_expect("A's title kept when saved", not bool(saved[0]) or str(got["title"]) == "Twice looks")


## Both change the margin: asked, B's on disk, the words true.
func _case_clash() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	_margin(MY_MARGIN)
	var saved: Array = await _asked(path, pair[1], "both changed the margin")
	_expect("the ask names another window", str(saved[1]).contains("another window"))


func _case_colour() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _paint())
	await _land(path, pair[1])
	_title("Colour")
	await _asked(path, pair[1], "a part's colour saved there")


func _case_deletion() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void:
		var brick: BrickWorld.Brick = _world.bricks()[-1]
		print("  removed brick %d: %s" % [brick.id, _builder.remove_brick_id(brick.id)])
		_store.touch())
	await _land(path, pair[1])
	_title("Deletion")
	await _asked(path, pair[1], "a part deleted there")


func _case_subcolour() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _paint(true))
	await _land(path, pair[1])
	_title("Sub colour")
	await _asked(path, pair[1], "a sub-model's part painted there")


func _case_submodel_add() -> void:
	var path: String = await _gatehouse_base()
	var base: PackedByteArray = _bytes(path)
	var theirs: PackedByteArray = (_text(base).trim_suffix("\n") + "\n0 FILE twinrev_extra.ldr\n"
		+ "0 Extra\n0 Name: twinrev_extra.ldr\n0 Author: Brickworks\n"
		+ "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 STEP\n0 NOFILE\n").to_utf8_buffer()
	await _open(path)
	await _land(path, theirs)
	_title("Sub added")
	await _asked(path, theirs, "a sub-model added there")


## B names a step; A paints a part: asked (the steps here may not be B's).
func _case_stepname_paint() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _name_step(2, "Roof"))
	await _land(path, pair[1])
	_paint()
	await _asked(path, pair[1], "a step named there, a part painted here")


## B names a step; A changes the margin: both kept.
func _case_stepname_margin() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _name_step(2, "Roof"))
	await _land(path, pair[1])
	_margin(MY_MARGIN)
	var saved: Array = await _save()
	print("  saved %s; bar \"%s\"" % [saved[0], str(saved[1]).left(200)])
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, step 2 \"%s\"" % [got["margin"], got["name"]])
	_expect("B's step name kept or asked", not bool(saved[0]) or str(got["name"]) == "Roof")
	_expect("A's margin kept when saved", not bool(saved[0])
		or is_equal_approx(float(got["margin"]), MY_MARGIN))


## After the merged Save, Undo: what it takes back, and the next Save.
func _case_undo() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	_title("Undo here")
	var saved: Array = await _save()
	print("  saved %s; bar \"%s\"" % [saved[0], str(saved[1]).left(200)])
	print("  history: %s" % [_builder.history_words(4)])
	_builder.undo()
	await _frames(6)
	var sheet: BookletSheet = BookletSheet.of(_world)
	print("  undone once: margin %s, title \"%s\", unsaved work %s" % [sheet.margin, sheet.title,
		_store.has_unsaved_work()])
	# A Save that took B's look in made that its own step, and Undo takes back
	# that, not A's title. A Save that asked instead (docbind: the gate asks at
	# any byte of B's) made no step: Undo takes back A's own last edit, as ever.
	_check("Undo leaves A's title (or the Save asked, and took nothing in to undo)",
		sheet.title == "Undo here" or not bool(saved[0]))
	_check("after Undo the model is work not saved (or nothing changed)", _store.has_unsaved_work()
		or is_equal_approx(sheet.margin, THEIR_MARGIN))
	var again: Array = await _save()
	print("  Save after Undo: %s; refused \"%s\"" % [again[0], _store.refused.left(120)])
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])


## B's look landed; A's edit autosaved before A's Save: the merge as without.
func _case_autosave_mid() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	await _land(path, pair[1])
	_title("Autosaved")
	_store.keeps = true
	var kept: String = _store.write_now()
	await _frames(30)
	_store.keeps = false
	var auto: String = FileAccess.get_file_as_string(ModelStore.autosave())
	print("  autosave written (%s): %s" % [kept, auto.contains("Autosaved")])
	var saved: Array = await _save()
	print("  saved %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(120),
		str(saved[1]).left(200)])
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])
	_expect("after an autosave: B's margin kept or asked", not bool(saved[0])
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))


## A's unsaved edit is in the autosave when A's window goes (a reload, a
## crash, a quit); B saves meanwhile; A comes back, its working model
## restored (ModelStore.restore, _bind_restored), and saves.
func _case_restart() -> void:
	var path: String = await _gatehouse_base()
	var pair: Array = await _their_save(path, func() -> void: _margin(THEIR_MARGIN))
	_title("Restarted")
	_store.keeps = true
	var kept: String = _store.write_now()
	await _frames(30)
	var own: String = FileAccess.get_file_as_string(TabSession.path("autosave_file.json"))
	print("  autosave %s: has the edit %s; beside it %s" % [kept,
		FileAccess.get_file_as_string(ModelStore.autosave()).contains("Restarted"), own])
	await _land(path, pair[1])
	var back: int = _store.restore()
	await _settled()
	_store.keeps = false
	print("  restored %d parts as \"%s\"; booklet title \"%s\"; offered %s" % [back, _store.title,
		BookletSheet.of(_world).title, _store.saved_elsewhere()])
	_check("restored A's edit", BookletSheet.of(_world).title == "Restarted")
	var saved: Array = await _save()
	_keep("after", _bytes(path))
	print("  saved %s; refused \"%s\"; bar \"%s\"" % [saved[0], _store.refused.left(120),
		str(saved[1]).left(160)])
	_dismiss_offer()
	var got: Dictionary = await _reopened(path)
	print("  reopened: margin %s, title \"%s\"" % [got["margin"], got["title"]])
	_expect("after a restore: B's margin, saved while A was away, kept or asked (got %s, saved %s)"
		% [got["margin"], saved[0]], not bool(saved[0])
		or is_equal_approx(float(got["margin"]), THEIR_MARGIN))


## Each model opened and saved unedited: byte for byte the file, and again.
func _case_plain() -> void:
	var kt: String = OS.get_environment("TWINREV_KT")
	var fix: String = OS.get_environment("TWINREV_FIX")
	var sources: Array = ["res://models/castle.ldr", "res://models/orrery.ldr",
		"res://models/station.ldr", GATEHOUSE, "res://tests/fixtures/steps/nested_own.ldr",
		kt.path_join("lpub.ldr"), kt.path_join("mlcad.ldr"), kt.path_join("leocad.ldr"),
		kt.path_join("studio.ldr"), kt.path_join("nest.mpd"), kt.path_join("header.mpd"),
		fix.path_join("made/own_worked.mpd")]
	for source: String in sources:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
		if bytes.is_empty():
			_check("%s there" % source, false)
			continue
		var path: String = _named(_text(bytes), source.get_file())
		_main.call("clear_model")
		await _frames(4)
		_clear_models()
		_put(path, bytes)
		await _open(path)
		var first: Array = await _save()
		var once: PackedByteArray = _bytes(path)
		var second: Array = await _save()
		var twice: PackedByteArray = _bytes(path)
		_tag = "plain_" + source.get_file().get_basename()
		_keep("saved", once)
		print("  %s: %d parts, saved %s/%s, %d -> %d bytes, md5 %s" % [source.get_file(),
			_world.brick_count(), first[0], second[0], bytes.size(), once.size(), once.hex_encode().md5_text()])
		_expect("%s: unedited Save writes the file byte for byte, and again" % source.get_file(),
			bool(first[0]) and bool(second[0]) and once == bytes and twice == bytes)
	_tag = "plain"


## Orthanc: a look saved in another window, then the second's look made 20
## times (Main asks every second): each one's time.
func _case_pollcost() -> void:
	var fixture: PackedByteArray = FileAccess.get_file_as_bytes(ORTHANC)
	var path: String = _named(_text(fixture), "orthanc.ldr")
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	_put(path, fixture)
	await _open(path)
	var text: String = _text(fixture)
	var cut: int = text.find("\n1 ")
	var theirs: String = text.substr(0, cut + 1) + "0 !BRICKWORKS PAGE_SETUP A4 PORTRAIT MARGIN 12\n" \
		+ text.substr(cut + 1)
	await _land(path, theirs.to_utf8_buffer())
	var times: Array = []
	var said: Array = []
	for n: int in 20:
		var started: int = Time.get_ticks_usec()
		said.append(_store.saved_elsewhere())
		times.append((Time.get_ticks_usec() - started) / 1000.0)
	var later: Array = times.slice(1)
	later.sort()
	print("  saved_elsewhere x20 on Orthanc after a look saved there: first %.2f ms, then median %.2f ms, "
		% [times[0], later[later.size() / 2]] + "most %.2f ms; said %s" % [later[-1], said.slice(0, 3)])
	_check("measured", true)


## Orthanc's Save timed: a part painted, Save pressed, until it answers;
## and the frame's longest while it runs.
func _case_timing() -> void:
	var rounds: int = maxi(int(OS.get_environment("TWINREV_ROUNDS")), 1)
	var fixture: PackedByteArray = FileAccess.get_file_as_bytes(ORTHANC)
	var path: String = _named(_text(fixture), "orthanc.ldr")
	_main.call("clear_model")
	await _frames(4)
	_clear_models()
	_put(path, fixture)
	await _open(path)
	var times: Array = []
	var worst: Array = []
	for n: int in rounds + 1:
		_paint(false, n)
		await _frames(10)
		var answer: Array = []
		var started: int = Time.get_ticks_usec()
		var last: int = started
		var longest: int = 0
		_saved_into(answer)
		while answer.is_empty():
			await process_frame
			var now: int = Time.get_ticks_usec()
			longest = maxi(longest, now - last)
			last = now
		var took: float = (Time.get_ticks_usec() - started) / 1000.0
		print("  TIME round %d: saved %s in %.1f ms, longest frame %.1f ms" % [n, answer[0], took,
			longest / 1000.0])
		if n > 0:
			times.append(took)
			worst.append(longest / 1000.0)
		await _frames(30)
	times.sort()
	worst.sort()
	print("  TIMING %s: Save median %.1f ms (min %.1f, max %.1f), longest frame median %.1f ms over %d" % [
		"branch" if _branch else "pre261", times[times.size() / 2], times[0], times[-1],
		worst[worst.size() / 2], times.size()])
	_check("timed", true)
