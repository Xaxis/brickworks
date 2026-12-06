## gaterev: an independent review's attacks on savegate (one gate where every
## model file is written), run the same on savegate and on pre261 (it names
## nothing only one of them has, asking `in` first), so each FAIL says
## whether live does the same. "Another window" is a save landing in the
## file: its bytes written there, as any other window, tab or program writes
## them; where a pre261 check goes by the file's time, its time is set to the
## second this window knew (`touch -d`), as a save in that same second has.
##   godot --headless --path . --script src/dev/gaterev_probe.gd
##   GATEREV_CASES=race,mcp,offer,restore,rename,submodel,plain,midmake
##   GATEREV_OUT=/abs/dir (the bytes each case leaves, to compare trees)
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 5400.0
const CASES := ["race", "mcp", "offer", "restore", "crashsave", "rename", "submodel", "plain",
	"midmake"]
const OMR := "res://vendor/omr/files/"
## Ten models opened and saved unedited, byte for byte.
const PLAIN := ["res://vendor/omr/files/1621-1.mpd", "res://vendor/omr/files/358-1.mpd",
	"res://vendor/omr/files/6054-1.mpd", "res://vendor/omr/files/6927-1.mpd",
	"res://vendor/omr/files/7140-1.mpd", "res://vendor/omr/files/5540-1.mpd",
	"res://tests/fixtures/steps/gatehouse.mpd", "res://tests/fixtures/steps/nested_own.ldr",
	"res://tests/fixtures/steps/lighthouse.ldr", "res://tests/fixtures/steps/row.mpd"]

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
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


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("gaterev probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_out = OS.get_environment("GATEREV_OUT")
	_branch = "_wrote" in _store or "binding" in _store
	print("TREE %s" % ["savegate" if _branch else "pre261"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var cases: Array = Array(OS.get_environment("GATEREV_CASES").split(",", false))
	if cases.is_empty():
		cases = CASES.duplicate()
	for name: String in cases:
		_tag = name
		print("\n== %s" % name)
		var before: int = _failures
		var started: int = Time.get_ticks_msec()
		if name in CASES:
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s (%.1f s)" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before), (Time.get_ticks_msec() - started) / 1000.0])
	print("\ngaterev probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- files and acts ------------------------------------------------------------------


static func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


static func _put(path: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


static func _md5(bytes: PackedByteArray) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	sum.update(bytes)
	return sum.finish().hex_encode()


## [param path]'s time set to [param second], as a save made in that second
## (or a copy that keeps its time) leaves it.
static func _time_to(path: String, second: int) -> void:
	var out: Array = []
	OS.execute("touch", ["-m", "-d", "@%d" % second, ProjectSettings.globalize_path(path)], out)


func _keep(label: String, bytes: PackedByteArray) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_put(_out.path_join("%s_%s.ldr" % [_tag, label]), bytes)


func _clear_models() -> void:
	var dir: DirAccess = DirAccess.open(MODELS)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)


static func _named(text: String, file: String) -> String:
	return ModelStore.saved_path(ModelStore.title_in(text, file))


## A small model of [param title], [param eol] line ends, a BOM first when
## [param bom]: three 2x4 bricks in two steps.
static func _small(title: String, eol: String = "\n", bom: bool = false) -> PackedByteArray:
	var lines := PackedStringArray(["0 " + title, "0 Name: " + title + ".ldr", "0 Author: gaterev",
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP", ""])
	var bytes: PackedByteArray = eol.join(lines).to_utf8_buffer()
	if bom:
		var with := PackedByteArray([0xEF, 0xBB, 0xBF])
		with.append_array(bytes)
		return with
	return bytes


## [param bytes] with the colour of the [param nth] part line changed by one
## digit: the same size, another file (another window's save of one colour).
static func _mutate(bytes: PackedByteArray, nth: int = 0, after: int = 0) -> PackedByteArray:
	var out: PackedByteArray = bytes.duplicate()
	var seen: int = 0
	var n: int = after
	while n < out.size() - 3:
		var line_start: bool = n == 0 or out[n - 1] == 10
		if line_start and out[n] == 49 and out[n + 1] == 32:
			var at: int = n + 2
			while at < out.size() and out[at] == 32:
				at += 1
			var end: int = at
			while end < out.size() and out[end] >= 48 and out[end] <= 57:
				end += 1
			if end > at:
				if seen == nth:
					var last: int = end - 1
					out[last] = 52 if out[last] != 52 else 49
					return out
				seen += 1
		n += 1
	return out


## The byte offset just past the [param nth] "0 FILE" line (0 for none).
static func _after_file(bytes: PackedByteArray, nth: int) -> int:
	var text: String = bytes.get_string_from_utf8()
	var at: int = -1
	for _n: int in nth:
		at = text.find("0 FILE", at + 1)
		if at < 0:
			return 0
	return text.substr(0, at).to_utf8_buffer().size() + 6


func _settled() -> void:
	for _n: int in 1800:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


## The saved model at [param path] opened as open_model opens it.
func _open(path: String) -> String:
	_main.call("clear_model")
	await _frames(4)
	var said: String = await _say("open_model", {"name": path.get_file().get_basename()})
	await _settled()
	if not said.begins_with("Opened"):
		print("  open %s: %s" % [path.get_file(), said.get_slice("\n", 0).left(160)])
	return said


## [param bytes] put at [param name]'s file in the person's models (the file
## the model's title names when [param path] is ""), every other file gone,
## and opened. The file.
func _fresh(bytes: PackedByteArray, file: String, path: String = "") -> String:
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	if path.is_empty():
		path = _named(bytes.get_string_from_utf8(), file)
	_put(path, bytes)
	await _open(path)
	return path


func _save() -> Array:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var said: String = (_bar.get("_status") as Label).text
	return [not answer.is_empty() and bool(answer[0]), said]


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


func _paint(which: int = 0) -> void:
	var bricks: Array = _world.bricks()
	if bricks.is_empty():
		print("  no brick to paint")
		return
	var brick: BrickWorld.Brick = bricks[which % bricks.size()]
	_builder.paint_brick(brick.id, 2 if brick.color_code != 2 else 25)
	_store.touch()


func _offer() -> ReloadOffer:
	return _main.get("_reload_offer")


func _offer_showing() -> bool:
	return _offer() != null and _offer().showing()


func _dismiss() -> void:
	if _offer() != null:
		_offer().dismiss()


## The once-a-second look for saves made elsewhere, now.
func _poll() -> void:
	_main.set("_tabs_looked", 0)
	_main.call("_watch_other_tabs")
	await _frames(2)


## The offer's file, where the tree keeps one ("" on pre261: a name only).
func _offer_path() -> String:
	var offer: ReloadOffer = _offer()
	if offer == null:
		return ""
	return str(offer.get("_path")) if "_path" in offer else ModelStore.saved_path(str(offer.get("_name")))


func _refused_said() -> String:
	return str(_store.refused).left(170)


## Another save of [param path] in the second this window knew it: its bytes
## [param theirs] (the same size), its time that second.
func _land(path: String, theirs: PackedByteArray) -> void:
	var second: int = FileAccess.get_modified_time(path)
	_put(path, theirs)
	_time_to(path, second)


# -- cases ---------------------------------------------------------------------------


## Two windows on one model, each saving within the same second at the same
## size, in both orders: the window that saves second never writes over the
## other's save in silence.
func _case_race() -> void:
	var base: PackedByteArray = _small("Race")
	# Order 1: the other window saves first, then this one.
	var path: String = await _fresh(base, "Race.ldr")
	var theirs: PackedByteArray = _mutate(base, 2)
	_check("their save is the same size", theirs.size() == base.size() and theirs != base)
	_land(path, theirs)
	_paint()
	var saved: Array = await _save()
	print("  order 1 saved %s; refused \"%s\"" % [saved[0], _refused_said()])
	_keep("order1", _bytes(path))
	_check("order 1 (theirs, then Save here, same second, same size): not written over",
		not bool(saved[0]) and _bytes(path) == theirs)
	_check("order 1: the reload offered", _offer_showing())
	_check("order 1: the offer is about the model's own file (%s)" % _offer_path().get_file(),
		_offer_path() == path)
	# Order 2: this one saves first, then the other window in that second,
	# then this one saves again.
	path = await _fresh(base, "Race.ldr")
	_paint()
	var first: Array = await _save()
	var mine: PackedByteArray = _bytes(path)
	_check("order 2: this window's first save written", bool(first[0]) and mine != base)
	var theirs2: PackedByteArray = _mutate(mine, 1)
	_land(path, theirs2)
	_paint(1)
	saved = await _save()
	print("  order 2 saved %s; refused \"%s\"" % [saved[0], _refused_said()])
	_keep("order2", _bytes(path))
	_check("order 2 (Save here, theirs in that second, Save here again): not written over",
		not bool(saved[0]) and _bytes(path) == theirs2)
	# The poll, for a save in the same second at the same size.
	path = await _fresh(base, "Race.ldr")
	await _frames(30)
	_land(path, _mutate(base, 0))
	await _poll()
	print("  poll after a same-second, same-size save: offer %s" % _offer_showing())
	_check("the poll offers the reload for a same-second, same-size save", _offer_showing())
	_dismiss()


## The designer's save_model over the opened file, over a named file of its
## own, and over either once another window saved there.
func _case_mcp() -> void:
	var base: PackedByteArray = _small("Session")
	var path: String = await _fresh(base, "Session.ldr")
	_paint()
	var said: String = await _say("save_model", {"name": "Session.ldr"})
	print("  save_model over its opened file: %s" % said.get_slice("\n", 0).left(150))
	var mine: PackedByteArray = _bytes(path)
	_check("save_model over the opened file, edited: written", said.begins_with("Written") and mine != base)
	var theirs: PackedByteArray = _mutate(mine, 0)
	_land(path, theirs)
	_paint(1)
	said = await _say("save_model", {"name": "Session.ldr"})
	print("  save_model after another window saved it: %s" % said.get_slice("\n", 0).left(150))
	_keep("own_after", _bytes(path))
	_check("save_model over the opened file another window saved since: not written over",
		_bytes(path) == theirs and not said.begins_with("Written"))
	_dismiss()
	# A named file of its own.
	path = await _fresh(base, "Session.ldr")
	_paint()
	var named: String = MODELS + "session named.ldr"
	said = await _say("save_model", {"name": "session named.ldr"})
	var wrote: PackedByteArray = _bytes(named)
	_check("save_model to a new named file: written (%s)" % said.get_slice("\n", 0).left(80),
		said.begins_with("Written") and not wrote.is_empty())
	_paint(1)
	said = await _say("save_model", {"name": "session named.ldr"})
	var again: PackedByteArray = _bytes(named)
	_check("save_model to its own named file again, nobody else saved it: written (%s)"
		% said.get_slice("\n", 0).left(80), said.begins_with("Written") and again != wrote)
	var theirs_named: PackedByteArray = _mutate(again, 1)
	_land(named, theirs_named)
	_paint(2)
	said = await _say("save_model", {"name": "session named.ldr"})
	print("  save_model to its named file another window saved since: %s" % said.get_slice("\n", 0).left(150))
	_keep("named_after", _bytes(named))
	_check("save_model to its named file another window saved since: not written over",
		_bytes(named) == theirs_named and not said.begins_with("Written"))
	_check("the opened file left as it was through the named saves", _bytes(path) == base)
	_dismiss()
	# The person's model saved by the session while it was open, then another
	# model opened by the person: the session's save_model under the first
	# one's name writes the second over the person's first model?
	var first: PackedByteArray = _small("First")
	var first_path: String = await _fresh(first, "First.ldr")
	_paint()
	said = await _say("save_model", {"name": "First.ldr"})
	var first_saved: PackedByteArray = _bytes(first_path)
	_check("save_model over the person's opened First: written (%s)" % said.get_slice("\n", 0).left(60),
		said.begins_with("Written") and first_saved != first)
	var second_path: String = ModelStore.saved_path("Second")
	_put(second_path, _small("Second", "\n"))
	await _open(second_path)
	print("  the person opened “%s”" % _store.title)
	_paint()
	said = await _say("save_model", {"name": "First.ldr"})
	print("  save_model First.ldr with Second on the baseplate: %s" % said.get_slice("\n", 0).left(150))
	_keep("first_after", _bytes(first_path))
	_check("save_model under the name of the person's other model (First) with Second open: First not written over",
		_bytes(first_path) == first_saved)
	_dismiss()


## Every offer's Keep mine and Reload: the file each writes or opens, and
## what it holds after, byte for byte.
func _case_offer() -> void:
	var base: PackedByteArray = _small("Offer")
	# The poll's offer, Keep mine: Save writes the model's own file.
	var path: String = await _fresh(base, "Offer.ldr")
	await _frames(30)
	var theirs: PackedByteArray = _mutate(base, 0)
	_land(path, theirs)
	await _poll()
	_check("poll: the reload offered", _offer_showing())
	_check("poll: the offer about the model's own file", _offer_path() == path)
	if _offer() != null and _offer_showing():
		_offer().keep()
	_paint(1)
	var saved: Array = await _save()
	var after: PackedByteArray = _bytes(path)
	_keep("keep_after", after)
	_check("Keep mine, then Save: written to the model's own file (%s)" % _refused_said(),
		bool(saved[0]) and after != theirs and after != base)
	_check("Keep mine, then Save: no other file written", DirAccess.get_files_at(MODELS).size() == 1)
	# Reload: the model as the other window saved it, saved unedited as it is.
	path = await _fresh(base, "Offer.ldr")
	await _frames(30)
	_land(path, theirs)
	await _poll()
	if _offer() != null and _offer_showing():
		_offer().reload()
	# theirs: the first part's colour 4 made 1.
	var colours: Array = []
	for _n: int in 900:
		colours = []
		for brick: BrickWorld.Brick in _world.bricks():
			colours.append(brick.color_code)
		colours.sort()
		if colours == [1, 1, 14]:
			break
		await process_frame
	await _settled()
	print("  reloaded colours %s" % [colours])
	_check("Reload: the model is the other window's save (colours 1, 1, 14)", colours == [1, 1, 14])
	saved = await _save()
	_check("Reload, then Save unedited: the file is the other window's save, byte for byte",
		bool(saved[0]) and _bytes(path) == theirs)
	# Keep mine, then a third save before the press: Save asks again.
	path = await _fresh(base, "Offer.ldr")
	await _frames(30)
	_land(path, theirs)
	await _poll()
	var third: PackedByteArray = _mutate(base, 1)
	_put(path, third)
	if _offer() != null and _offer_showing():
		_offer().keep()
	_paint(2)
	saved = await _save()
	_keep("third_after", _bytes(path))
	print("  after a third save, Keep mine then Save: saved %s; refused \"%s\"" % [saved[0], _refused_said()])
	_check("Keep mine on one save, a third landed before the press: Save asks again",
		not bool(saved[0]) and _bytes(path) == third)
	_dismiss()
	# The offer up, the person saves as another name, then presses Keep mine
	# on the offer still up: the model's next Save under its new name.
	path = await _fresh(base, "Offer.ldr")
	await _frames(30)
	_land(path, theirs)
	await _poll()
	var stale: bool = _offer_showing()
	_paint(1)
	var as_ok: bool = _store.save_as("Offer 2")
	await _frames(4)
	print("  stale offer %s about %s; Save as “Offer 2” %s; the offer still up %s" % [stale,
		_offer_path().get_file(), as_ok, _offer_showing()])
	if _offer_showing():
		_offer().keep()
	print("  after Keep mine: title “%s”, known %s" % [_store.title,
		str(_store.get("_known_path")).get_file()])
	_paint(2)
	var again: bool = _store.save_as(_store.title)
	print("  then Save as “%s”: %s; refused \"%s\"" % [_store.title, again, _store.refused])
	_check("Keep mine on an offer still up after Save as another name: the next Save writes the model's new file",
		again and as_ok)
	_check("Keep mine on an offer still up after Save as: the other window's Offer.ldr untouched",
		_bytes(path) == theirs)
	_dismiss()
	# A model whose file is not its title's (stall.ldr of "Market Stall"),
	# another model called Market Stall saved too: save_model refused over
	# stall.ldr saved elsewhere, then Keep mine, then save_model again.
	var other: PackedByteArray = _small("Market Stall")
	var stall_text: PackedByteArray = _small("Market Stall", "\n")
	stall_text = _mutate(stall_text, 2)
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	var stall: String = MODELS + "stall.ldr"
	var market: String = ModelStore.saved_path("Market Stall")
	_put(market, other)
	_put(stall, stall_text)
	await _open(stall)
	print("  opened stall.ldr as “%s”" % _store.title)
	_paint()
	var stall_theirs: PackedByteArray = _mutate(stall_text, 0)
	_land(stall, stall_theirs)
	var said: String = await _say("save_model", {"name": "stall.ldr"})
	print("  save_model stall.ldr after another window saved it: %s" % said.get_slice("\n", 0).left(150))
	_check("stall: save_model over stall.ldr saved elsewhere: not written over",
		_bytes(stall) == stall_theirs)
	print("  offer showing %s about %s" % [_offer_showing(), _offer_path()])
	_check("stall: the offer is about stall.ldr, not “Market Stall”'s file",
		not _offer_showing() or _offer_path() == stall)
	if _offer_showing():
		_offer().keep()
	else:
		# pre261: Keep mine as the person would press it on the offer it had.
		_store.call("know", stall)
	said = await _say("save_model", {"name": "stall.ldr"})
	print("  after Keep mine, save_model stall.ldr: %s" % said.get_slice("\n", 0).left(150))
	_check("stall: after Keep mine, save_model writes stall.ldr", said.begins_with("Written")
		and _bytes(stall) != stall_theirs)
	_check("stall: “Market Stall”'s own file, another model, untouched byte for byte",
		_bytes(market) == other)
	var bar_saved: bool = _store.save_as(_store.title)
	_check("stall: Save under the title (“Market Stall”, another model's file): refused, asked",
		not bar_saved and not str(_store.taken).is_empty() and _bytes(market) == other)
	# Reload from the refusal's offer: opens stall.ldr as saved elsewhere.
	_main.call("clear_model")
	await _frames(4)
	_dismiss()
	_clear_models()
	_put(market, other)
	_put(stall, stall_text)
	await _open(stall)
	_paint()
	_land(stall, stall_theirs)
	said = await _say("save_model", {"name": "stall.ldr"})
	if _offer_showing():
		print("  Reload on the offer about %s" % _offer_path())
		_offer().reload()
		await _frames(30)
		await _settled()
		var known: String = str(_store.get("_known_path"))
		_check("stall: Reload opened stall.ldr (known %s), not “Market Stall”'s file"
			% known.get_file(), known == stall)
		_check("stall: after Reload, both files as they were", _bytes(stall) == stall_theirs
			and _bytes(market) == other)
	else:
		_check("stall: a refusal offered the reload", false)
	_dismiss()


## Restore after a crash, with and without autosave_file.json, then the
## first Save.
func _case_restore() -> void:
	var base: PackedByteArray = _small("Restore")
	var work: PackedByteArray = _mutate(base, 1)
	var own_file: String = TabSession.path(ModelStore.OWN_FILE)
	for variant: String in ["beside_same", "beside_changed", "none_same", "none_changed"]:
		_main.call("clear_model")
		await _frames(4)
		_dismiss()
		_clear_models()
		var path: String = ModelStore.saved_path("Restore")
		_put(path, base)
		_put(ModelStore.autosave(), work)
		if variant.begins_with("beside"):
			_put(own_file, JSON.stringify({"title": "Restore", "file": "Restore.ldr",
				"known": _md5(base)}).to_utf8_buffer())
		elif FileAccess.file_exists(own_file):
			DirAccess.remove_absolute(own_file)
		var theirs: PackedByteArray = _mutate(base, 2)
		if variant == "none_same":
			_put(path, work)
		if variant.ends_with("changed"):
			_put(path, theirs)
		var held: PackedByteArray = _bytes(path)
		var back: int = _store.restore()
		await _settled()
		_bar._name.text = _store.title
		print("  %s: restored %d as “%s”, known %s" % [variant, back, _store.title,
			str(_store.get("_known_path")).get_file()])
		_paint(2)
		var saved: Array = await _save()
		var after: PackedByteArray = _bytes(path)
		_keep(variant, after)
		print("  %s: first Save %s; refused \"%s\"" % [variant, saved[0], _refused_said()])
		if variant.ends_with("changed"):
			_check("%s: the first Save does not write over a save made since the work was read"
				% variant, not bool(saved[0]) and after == held)
			if _offer_showing():
				_offer().keep()
				saved = await _save()
				_check("%s: Keep mine, then Save: written" % variant, bool(saved[0]) and _bytes(path) != held)
		else:
			_check("%s: the first Save writes, unasked" % variant, bool(saved[0]) and after != held)
		_dismiss()
	if FileAccess.file_exists(own_file):
		DirAccess.remove_absolute(own_file)


## Part lines of [param bytes] in colour [param colour].
static func _in_colour(bytes: PackedByteArray, colour: int) -> int:
	var count: int = 0
	for line: String in bytes.get_string_from_utf8().split("\n"):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1" and fields[1] == str(colour):
			count += 1
	return count


## A crash just after a Save made within the autosave's delay of the last
## edit: the autosave beside holds the work before that edit, the file the
## Save. Brought back, then saved: is the edit the Save holds kept?
func _case_crashsave() -> void:
	var base: PackedByteArray = _small("Crash")
	var path: String = await _fresh(base, "Crash.ldr")
	_store.keeps = true
	_paint(0)
	for _n: int in 1200:
		if _store.written():
			break
		await process_frame
	await _frames(10)
	var landed: PackedByteArray = _bytes(ModelStore.autosave())
	print("  autosave landed with the first edit: %d green part lines" % _in_colour(landed, 2))
	_paint(1)
	var saved: Array = await _save()
	_store.keeps = false
	var save_bytes: PackedByteArray = _bytes(path)
	var beside: String = FileAccess.get_file_as_string(TabSession.path(ModelStore.OWN_FILE))
	print("  Save %s: %d green part lines in the file; autosave_file.json %s" % [saved[0],
		_in_colour(save_bytes, 2), beside.left(160)])
	print("  the md5 of the saved file %s; of the autosave's %s" % [_md5(save_bytes), _md5(landed)])
	# The crash: the files as they are; the next start brings the work back.
	var auto_now: PackedByteArray = _bytes(ModelStore.autosave())
	_check("the crash: the autosave holds the work before the last edit (one green)",
		_in_colour(auto_now, 2) == 1 and _in_colour(save_bytes, 2) == 2)
	_main.call("clear_model")
	await _frames(4)
	_put(ModelStore.autosave(), auto_now)
	var back: int = _store.restore()
	await _settled()
	_bar._name.text = _store.title
	print("  restored %d as “%s”, known %s" % [back, _store.title, str(_store.get("_known_path")).get_file()])
	var first: Array = await _save()
	var after: PackedByteArray = _bytes(path)
	_keep("after", after)
	print("  first Save after the restore: %s, %d green part lines; refused \"%s\"" % [first[0],
		_in_colour(after, 2), _refused_said()])
	_check("the first Save after the restore keeps the edit the Save before the crash held, or asks",
		_in_colour(after, 2) == 2 or (not bool(first[0]) and after == save_bytes))
	_dismiss()


## A model opened and renamed (File, Rename saved models), its lines ended in
## CRLF, a BOM first, or plain: then edited and saved. And one renamed after
## another window saved it.
func _case_rename() -> void:
	for form: Array in [["Plain", "\n", false], ["Crlf", "\r\n", false], ["Bom", "\n", true],
			["Crlfbom", "\r\n", true]]:
		var name: String = str(form[0])
		var base: PackedByteArray = _small(name, str(form[1]), bool(form[2]))
		var path: String = await _fresh(base, name + ".ldr")
		_paint()
		var why: String = _store.rename_saved(name, name + " two")
		await _frames(4)
		var to: String = ModelStore.saved_path(name + " two")
		print("  %s: renamed (%s), title “%s”, file %s" % [name, why, _store.title, _bytes(to).size()])
		var saved: Array = await _save()
		print("  %s: Save after the rename %s; refused \"%s\"" % [name, saved[0], _refused_said()])
		_check("%s: renamed, then Save: written, nothing asked" % name,
			bool(saved[0]) and str(_store.refused).is_empty() and _bytes(to) != base)
		_check("%s: the old name's file gone" % name, not FileAccess.file_exists(path))
		_dismiss()
	# Saved elsewhere before the rename.
	var base2: PackedByteArray = _small("Moved")
	var path2: String = await _fresh(base2, "Moved.ldr")
	_paint()
	_land(path2, _mutate(base2, 2))
	_store.rename_saved("Moved", "Moved two")
	await _frames(4)
	var to2: String = ModelStore.saved_path("Moved two")
	var held: PackedByteArray = _bytes(to2)
	var saved2: Array = await _save()
	print("  saved elsewhere, then renamed here, then Save: %s; refused \"%s\"" % [saved2[0], _refused_said()])
	_check("saved elsewhere, then renamed here: Save does not write over that save",
		not bool(saved2[0]) and _bytes(to2) == held)
	_dismiss()


## A save elsewhere that changed one part in a sub-model's section, the same
## size, in the same second.
func _case_submodel() -> void:
	var base: PackedByteArray = FileAccess.get_file_as_bytes("res://tests/fixtures/steps/gatehouse.mpd")
	var path: String = await _fresh(base, "gatehouse.mpd")
	var theirs: PackedByteArray = _mutate(base, 0, _after_file(base, 2))
	_check("their save changed the sub-model's section alone, same size", theirs != base
		and theirs.size() == base.size() and _after_file(base, 2) > 0)
	_land(path, theirs)
	_paint()
	var saved: Array = await _save()
	_keep("after", _bytes(path))
	print("  saved %s; refused \"%s\"" % [saved[0], _refused_said()])
	_check("a sub-model's part saved elsewhere: not written over", not bool(saved[0])
		and _bytes(path) == theirs)
	_dismiss()


## Ten models opened and saved unedited, then by a session unedited: the
## file byte for byte as it was.
func _case_plain() -> void:
	for source: String in PLAIN:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(source)
		if bytes.is_empty():
			_check("%s there" % source, false)
			continue
		var path: String = await _fresh(bytes, source.get_file())
		var name: String = source.get_file().get_basename()
		var to: String = ModelStore.saved_path(_store.title)
		var saved: Array = await _save()
		var once: PackedByteArray = _bytes(to)
		_tag = "plain_" + name
		_keep("saved", once)
		_check("%s: Save unedited (%s): the file byte for byte (%d of %d bytes, %s)" % [name,
			saved[0], once.size(), bytes.size(), to.get_file()],
			bool(saved[0]) and once == bytes and to == path)
		var said: String = await _say("save_model", {"name": path.get_file()})
		_check("%s: save_model unedited: the file byte for byte (%s)" % [name,
			said.get_slice("\n", 0).left(90)], _bytes(path) == bytes)
		_tag = "plain"


## A big model's save, another window's landing while its text is made: the
## bar's Save (paced), a session's save_model (its text made in one frame,
## the other's write landing from another thread meanwhile), and a Save as
## a name another window took meanwhile.
func _case_midmake() -> void:
	var base: PackedByteArray = FileAccess.get_file_as_bytes("res://models/orthanc.ldr")
	var path: String = await _fresh(base, "orthanc.ldr")
	print("  opened “%s”: %d parts, %s" % [_store.title, _world.brick_count(), path.get_file()])
	# A session's save_model: the other's write lands from a thread 150 ms in.
	_paint()
	var theirs: PackedByteArray = _mutate(base, 5)
	var stamps: Array = []
	var thread := Thread.new()
	var began: int = Time.get_ticks_msec()
	thread.start(func() -> void:
		OS.delay_msec(150)
		_put(path, theirs)
		stamps.append(Time.get_ticks_msec()))
	var wrote: bool = bool(_main.call("save_model", path))
	var ended: int = Time.get_ticks_msec()
	thread.wait_to_finish()
	var landed: int = int(stamps[0]) if not stamps.is_empty() else -1
	print("  session save: %s in %d ms; their save landed at %d ms; refused \"%s\"" % [wrote,
		ended - began, landed - began, _refused_said()])
	_keep("session_after", _bytes(path))
	if landed < ended:
		_check("session save_model, a save landing mid-make: not written over",
			not wrote and _bytes(path) == theirs)
	else:
		print("  (their save landed after this save ended: not a mid-make race)")
	_dismiss()
	# The bar's Save, paced: the other's save lands at its third frame.
	path = await _fresh(base, "orthanc.ldr")
	_paint()
	var theirs2: PackedByteArray = _mutate(base, 7)
	var answer: Array = []
	_saved_into(answer)
	var frames: int = 0
	await _frames(3)
	var done_early: bool = not answer.is_empty()
	_put(path, theirs2)
	for _n: int in 6000:
		if not answer.is_empty():
			break
		frames += 1
		await process_frame
	await _frames(4)
	print("  bar Save (paced): %s, %d frames after their save landed (done before it: %s); refused \"%s\""
		% [answer, frames, done_early, _refused_said()])
	_keep("bar_after", _bytes(path))
	_check("the bar's Save, a save landing while its text is made: not written over",
		not done_early and not (not answer.is_empty() and bool(answer[0])) and _bytes(path) == theirs2)
	_dismiss()
	# Save as a name free at the press, taken by another window meanwhile.
	_paint(3)
	var taken_path: String = ModelStore.saved_path("Taken meanwhile")
	var others: PackedByteArray = _small("Taken meanwhile")
	var job: Working.Job = Working.begin("gaterev save as", 0, true)
	var result: Array = []
	var model: int = _store.model_now()
	(func() -> void:
		result.append(await _store.save_as_paced("Taken meanwhile", job, false, model))).call()
	await _frames(3)
	var early: bool = not result.is_empty()
	_put(taken_path, others)
	for _n: int in 6000:
		if not result.is_empty():
			break
		await process_frame
	job.end()
	await _frames(4)
	print("  Save as, the name taken meanwhile: %s (done before: %s); taken “%s”; refused \"%s\""
		% [result, early, _store.taken, _refused_said()])
	_keep("saveas_after", _bytes(taken_path))
	_check("Save as a name another window took while its text was made: not written over",
		not early and not (not result.is_empty() and bool(result[0])) and _bytes(taken_path) == others)
	_dismiss()
