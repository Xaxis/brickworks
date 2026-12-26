## saverev: an independent review's attacks on the two-window save line with
## the reopen check (twowin3/4 + reopencheck/2), run alike on pre261 and the
## line merged (no name only the line has is called unguarded). Every save is
## a session's save_model (the app's save_model, as CommandSocket calls it,
## or over the socket), or the person's Save (the store's save_as as the bar
## calls it for a small model, the bar's paced Save for a big one). "Another
## window" is a write of the file's bytes, from a thread of this probe when it
## must land while the main thread is in a save.
##   godot --headless --path . --script src/dev/saverev_probe.gd
##   SAVEREV_CASES=misbind_keep,misbind_reload,midtext,midpaced,revert,keeptime,renamed
##   SAVEREV_TRIES=N (midtext/midpaced: landings tried, 3 by default)  SAVEREV_OUT=/abs/dir
## A line "FINDING" marks what the review reports; INV checks hold on any tree
## that never loses a save made elsewhere.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 5400.0
const GATEHOUSE := "res://tests/fixtures/steps/gatehouse.mpd"
const ORTHANC := "res://models/orthanc.ldr"
const CASES := ["misbind_keep", "misbind_reload", "revert", "keeptime", "renamed", "midtext",
	"midpaced"]

var _failures: int = 0
var _checks: int = 0
var _findings: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _shell: Node
var _socket: CommandSocket
var _rpc_id: int = 0
var _out: String = ""
var _tag: String = ""
var _tree: String = ""
## When the probe's thread's write of "another window's" save landed (usec).
var _landed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool, finding: bool = false) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else ("FAIL" if not finding else "FAIL FINDING"), what])
	if not ok:
		_failures += 1
		if finding:
			_findings += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("saverev probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")
	_out = OS.get_environment("SAVEREV_OUT")
	_tree = "line" if "took_elsewhere" in _store else "pre261"
	print("TREE %s" % _tree)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("SAVEREV_CASES").split(",", false))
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
	print("\nsaverev probe [%s]: %d checks, %s, %d FINDING" % [_tree, _checks, "all passed"
		if _failures == 0 else "%d FAILED" % _failures, _findings])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- sessions, files and acts ---------------------------------------------------------


## A later session: a socket of its own, so nothing this one saved before counts.
func _session() -> void:
	if _socket != null:
		_socket.queue_free()
		await _frames(2)
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	await _frames(2)


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text := PackedStringArray()
	if answer is Dictionary:
		if (answer as Dictionary).has("error"):
			text.append("ERROR " + JSON.stringify(answer["error"]))
		for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			if str((block as Dictionary).get("type", "")) == "text":
				text.append(str((block as Dictionary).get("text", "")))
	var lines: PackedStringArray = "\n".join(text).split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path)


static func _text(bytes: PackedByteArray) -> String:
	return bytes.get_string_from_utf8()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _keep(label: String, bytes: PackedByteArray) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_put(_out.path_join("%s_%s_%s.ldr" % [_tree, _tag, label]), bytes)


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


func _settled() -> void:
	for _n: int in 3000:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


func _open(path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename(),
		"discard_changes": true})
	await _settled()
	print("  open %s: %s (title %s, %d parts)" % [path.get_file(), said.get_slice("\n", 0).left(120),
		_store.title, _world.brick_count()])
	return said


func _paint(index: int = 0) -> void:
	var brick: BrickWorld.Brick = _world.bricks()[index]
	var colour: int = 4 if brick.color_code != 4 else 1
	var painted: bool = _builder.paint_brick(brick.id, colour)
	_store.touch()
	await _frames(4)
	print("  painted brick %d (%s) %d: %s" % [brick.id, brick.part_id, colour, painted])


## The text with one placing line's colour changed to another of the same
## number of digits: a save elsewhere the same size as the file.
static func _recoloured(text: String, skip: int = 0) -> String:
	var lines: PackedStringArray = text.split("\n")
	var seen: int = 0
	var swap: Dictionary = {"4": "1", "1": "4", "15": "14", "14": "15", "71": "72", "72": "71",
		"0": "2", "2": "0", "7": "8", "8": "7", "19": "28", "28": "19"}
	for n: int in lines.size():
		var words: PackedStringArray = lines[n].strip_edges().split(" ", false)
		if words.size() > 14 and words[0] == "1" and swap.has(words[1]):
			seen += 1
			if seen <= skip:
				continue
			lines[n] = lines[n].replace("1 %s " % words[1], "1 %s " % str(swap[words[1]]))
			return "\n".join(lines)
	return text


func _gatehouse(title: String = "") -> String:
	var text: String = FileAccess.get_file_as_string(GATEHOUSE)
	if not title.is_empty():
		text = text.replace("0 Gatehouse\n", "0 %s\n" % title)
	return text


func _offer() -> ReloadOffer:
	return _main.get("_reload_offer")


## Another window's save written by a thread [param delay_ms] after it starts.
func _land(path: String, bytes: PackedByteArray, delay_ms: int) -> void:
	OS.delay_msec(delay_ms)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	_landed = Time.get_ticks_usec()


# -- cases ---------------------------------------------------------------------------


## A model whose file is not its title's (stall.ldr, first line "Market Stall",
## as save_model "stall.ldr" writes and every OMR set is), beside the person's
## other model of that title (Market Stall.ldr, what Save of the title writes).
## Another window saves stall.ldr; the session's save_model over it is refused
## (right) and the reload offer is raised. Returns [stall path, other path,
## theirs, other's bytes], or [] when no offer came (pre261: refused as
## another model, no offer).
func _misbind() -> Array:
	_clear_models()
	await _session()
	var stall: String = MODELS + "stall.ldr"
	var other: String = ModelStore.saved_path("Market Stall")
	_put(stall, _gatehouse("Market Stall").to_utf8_buffer())
	var others := ("0 Market Stall\n0 Name: Market Stall.ldr\n0 Author: the person\n"
		+ "1 2 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n").to_utf8_buffer()
	_put(other, others)
	await _open(stall)
	print("  title %s; own file %s; Save writes %s" % [_store.title, stall.get_file(),
		ModelStore.saved_path(_store.title).get_file()])
	_check("the model opened from stall.ldr is bound to it", _store.is_own_file(stall))
	await _paint(0)
	await _frames(70)
	OS.delay_msec(1100)
	var theirs: PackedByteArray = _recoloured(_text(_bytes(stall)), 1).to_utf8_buffer()
	_put(stall, theirs)
	var said: String = await _say("save_model", {"name": "stall.ldr"})
	print("  save_model stall.ldr: %s" % said.get_slice("\n", 0).left(220))
	_check("INV save_model over stall.ldr saved elsewhere: not written, theirs on disk",
		_bytes(stall) == theirs)
	await _frames(10)
	var offer: ReloadOffer = _offer()
	if offer == null or not offer.showing():
		print("  no reload offer raised")
		return []
	var named: String = str(offer.get("_name"))
	# The file the offer acts on: its own, where it carries one (docbind: the
	# offer carries the document and its file); else the file its name names.
	var acts: String = str(offer.get("_path")) if "_path" in offer and not str(offer.get("_path")).is_empty() \
		else ModelStore.saved_path(named)
	# Its words, a String since the offer is asked as every question is
	# (56fc4fdf4, a BwDialog): read as the Label it was, the cast stopped the
	# case here, before any check of Keep mine or Reload.
	print("  offer: \"%s\" (names %s, Reload opens %s)" % [offer.words().left(160),
		named, acts.get_file()])
	_check("the offer's Reload and Keep mine act on stall.ldr, the file saved elsewhere (they act on %s)"
		% acts.get_file(), acts == stall, true)
	return [stall, other, theirs, others]


func _case_misbind_keep() -> void:
	var got: Array = await _misbind()
	if got.is_empty():
		return
	_offer().keep()
	await _frames(4)
	print("  Keep mine: own file now %s" % ("stall.ldr" if _store.is_own_file(got[0])
		else "Market Stall.ldr" if _store.is_own_file(got[1]) else "none"))
	_check("after Keep mine the model is still bound to stall.ldr, not to Market Stall.ldr",
		_store.is_own_file(got[0]) and not _store.is_own_file(got[1]), true)
	await _paint(1)
	# The person's Save, as the bar calls it for a model this small.
	var saved: bool = _store.save_as(_store.title)
	print("  person's Save of “%s”: %s; taken \"%s\" refused \"%s\"" % [_store.title, saved,
		_store.taken, _store.refused.left(120)])
	_keep("other_after", _bytes(got[1]))
	_check("INV the person's other model Market Stall.ldr is not written over unasked",
		_bytes(got[1]) == got[3], true)
	_check("INV stall.ldr still holds the other window's save", _bytes(got[0]) == got[2])


func _case_misbind_reload() -> void:
	var got: Array = await _misbind()
	if got.is_empty():
		return
	var parts: int = ModelStore._brick_lines(_text(got[2])).size()
	_offer().reload()
	await _frames(10)
	await _settled()
	print("  Reload: %d parts on the baseplate, title %s, own file %s" % [_world.brick_count(),
		_store.title, "stall.ldr" if _store.is_own_file(got[0]) else "Market Stall.ldr"
		if _store.is_own_file(got[1]) else "none"])
	_check("Reload opens the other window's save of stall.ldr (bound to it)",
		_store.is_own_file(got[0]), true)


## A paced Save took in another window's look (margin 21) at its first check;
## while its text was made that window put the margin back (Undo, saved) and
## changed another look (title). twinrev2 R2's sibling: found is neither the
## base nor what was merged, so it is merged against the base again, and the
## margin the other window took back is written. Driven through the store's
## own checks in the order the paced loop makes them.
func _case_revert() -> void:
	if not "took_elsewhere" in _store:
		print("  pre261 has no merge: nothing to run")
		return
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	await _open(path)
	var base: PackedByteArray = _bytes(path)
	print("  page set up: %s" % _shell.call("page_setup", {"margin": 21.0}).left(80))
	_store.save_as(_store.title)
	var theirs1: PackedByteArray = _bytes(path)
	_put(path, base)
	await _open(path)
	print("  page set up: %s" % _shell.call("page_setup", {"title": "Theirs two"}).left(80))
	_store.save_as(_store.title)
	var theirs2: PackedByteArray = _bytes(path)
	_put(path, base)
	await _open(path)
	var margin_base: Variant = _margin()
	await _paint(0)
	await _frames(70)
	OS.delay_msec(1100)
	_put(path, theirs1)
	var first: bool = bool(_store.call("_saved_over_elsewhere", path, _store.title))
	var merged: PackedByteArray = _store.get("_merged_from")
	print("  first check: refused %s, took \"%s\", margin now %s" % [first,
		_store.get("took_elsewhere"), _margin()])
	_put(path, theirs2)
	var last: bool = bool(_store.call("_saved_over_elsewhere", path, _store.title, merged))
	print("  last check: refused %s, took \"%s\", margin now %s (base %s); refused \"%s\""
		% [last, _store.get("took_elsewhere"), _margin(), margin_base, _store.refused.left(100)])
	_check("the other window's margin put back (%s) is not written over with the one it took back"
		% margin_base, last or is_equal_approx(float(_margin()), float(margin_base)), true)


func _margin() -> float:
	return BookletSheet.of(_world).margin


## A same-size save elsewhere whose time is kept (a copy, a sync tool): the
## poll and Save. Save compares bytes and asks; the poll is by stamp.
func _case_keeptime() -> void:
	_clear_models()
	await _session()
	var path: String = ModelStore.saved_path("Gatehouse")
	_put(path, _gatehouse().to_utf8_buffer())
	var time: int = FileAccess.get_modified_time(path)
	await _open(path)
	await _frames(70)
	OS.delay_msec(2500)
	var theirs: PackedByteArray = _recoloured(_text(_bytes(path)), 0).to_utf8_buffer()
	_check("theirs is the file's size", theirs.size() == _bytes(path).size())
	_put(path, theirs)
	var out: Array = []
	OS.execute("touch", ["-m", "-d", "@%d" % time, ProjectSettings.globalize_path(path)], out)
	print("  time kept: %s (was %d)" % [FileAccess.get_modified_time(path) == time, time])
	var poll: bool = _store.saved_elsewhere()
	print("  poll: saved elsewhere %s" % poll)
	_check("the poll sees a same-size save whose time was kept (LOW: Save still asks)", poll)
	await _paint(0)
	var saved: bool = _store.save_as(_store.title)
	_check("INV Save over it asks, theirs on disk", not saved and _bytes(path) == theirs)


## stall.ldr renamed elsewhere (to stall2.ldr) after this window opened it;
## save_model "stall.ldr": a new file written, the renamed one untouched.
func _case_renamed() -> void:
	_clear_models()
	await _session()
	var stall: String = MODELS + "stall.ldr"
	_put(stall, _gatehouse("Market Stall").to_utf8_buffer())
	await _open(stall)
	await _paint(0)
	var moved: String = MODELS + "stall2.ldr"
	DirAccess.rename_absolute(stall, moved)
	var kept: PackedByteArray = _bytes(moved)
	var said: String = await _say("save_model", {"name": "stall.ldr"})
	print("  save_model stall.ldr after a rename: %s" % said.get_slice("\n", 0).left(200))
	_check("INV the renamed stall2.ldr untouched", _bytes(moved) == kept)
	var second: String = await _say("save_model", {"name": "stall.ldr"})
	print("  save_model again: %s" % second.get_slice("\n", 0).left(200))
	_check("INV the renamed stall2.ldr still untouched", _bytes(moved) == kept)


## Orthanc: the session's save_model (save_file, its text made whole in one
## frame) with another window's save landing while the text is made. The
## check is before the text; is the write?
func _case_midtext() -> void:
	await _mid(false)


## The same for the person's paced Save (checked again in the frame it writes).
func _case_midpaced() -> void:
	await _mid(true)


func _mid(paced: bool) -> void:
	_clear_models()
	await _session()
	var text: String = FileAccess.get_file_as_string(ORTHANC)
	var path: String = ModelStore.saved_path(ModelStore.title_in(text, "orthanc.ldr"))
	_put(path, text.to_utf8_buffer())
	await _open(path)
	if _world.brick_count() < 2000:
		_check("Orthanc opened (%d parts)" % _world.brick_count(), false)
		return
	# How long the save takes here, edited: the landings are put inside it.
	await _paint(0)
	var started: int = Time.get_ticks_usec()
	var ok: bool = await _save_now(path, paced)
	var whole: int = Time.get_ticks_usec() - started
	print("  %s save timed: %s in %.0f ms" % ["paced" if paced else "save_model", ok, whole / 1000.0])
	var tries: int = maxi(int(OS.get_environment("SAVEREV_TRIES")), 3)
	var lost: int = 0
	var inside: int = 0
	for n: int in tries:
		await _frames(70)
		OS.delay_msec(1100)
		await _paint(n + 1)
		var theirs: PackedByteArray = _recoloured(_text(_bytes(path)), 5 + n).to_utf8_buffer()
		var delay: int = int(whole / 1000.0 * (0.25 + 0.5 * n / maxf(tries - 1, 1)))
		_landed = 0
		var thread := Thread.new()
		thread.start(_land.bind(path, theirs, delay))
		var t0: int = Time.get_ticks_usec()
		var wrote: bool = await _save_now(path, paced)
		var t1: int = Time.get_ticks_usec()
		thread.wait_to_finish()
		var now: PackedByteArray = _bytes(path)
		var landed_in: bool = _landed > t0 and _landed < t1
		inside += 1 if landed_in else 0
		var overwritten: bool = landed_in and wrote and now != theirs
		lost += 1 if overwritten else 0
		print("  try %d: theirs landed at %+.0f ms of a %.0f ms save (%s); saved %s; disk is %s; refused \"%s\""
			% [n, (_landed - t0) / 1000.0, (t1 - t0) / 1000.0, "inside" if landed_in else "outside",
			wrote, "theirs" if now == theirs else "this window's", _store.refused.left(90)])
		if overwritten:
			_keep("theirs_%d" % n, theirs)
			_keep("disk_%d" % n, now)
		# Put the window back on the file as it now is.
		if not wrote:
			var offer: ReloadOffer = _offer()
			if offer != null and offer.showing():
				offer.keep()
			_store.know(path)
	print("  %d of %d landings inside the save" % [inside, tries])
	_check("INV no save landing inside %s is written over in silence (%d of %d were)"
		% ["the paced Save" if paced else "save_model's save", lost, inside], lost == 0, true)


func _save_now(path: String, paced: bool) -> bool:
	if not paced:
		return bool(_main.call("save_model", path))
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	return not answer.is_empty() and bool(answer[0])


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())
