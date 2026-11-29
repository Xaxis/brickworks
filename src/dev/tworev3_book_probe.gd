## tworev3's plain cases, kept for instrbind: Instructions bound to the model
## it was pressed on (ModelStore.still_as_now, BookletMaker.bound).
##
##   godot --path . --resolution 1280x720 --script src/dev/tworev3_book_probe.gd -- --tworev3-book=plainedit,plainswitch,midswitch,midedit,whole
##
## Windowed: the booklets' pictures are drawn. TWOREV_OUT=/abs/dir keeps the
## booklets there.
##
## Cases (21011-1, settled 600 frames first; a delete or an open in a frame
## of Instructions' own):
## - plainedit / plainswitch (tworev3): a part deleted, or the red fox opened,
##   in the frame Instructions' maker begins. The booklet is of the model it
##   was pressed on as it is, or none and the bar says so; never the first
##   model's name and steps drawn of the fox (tworev3 F1: "Brandenburg Gate",
##   679 pieces, on pre261).
## - midswitch / midedit: the same once its first pictures are drawn. It
##   stops, writes nothing (no file, no .part), says so and never "wrote";
##   and Instructions pressed after draws the model now open, under its own
##   name, whole.
## - whole: the control: Instructions with nothing changed writes the model
##   whole, as before.
## Script errors, if any, follow the case's header in the log.
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 1800.0
const STUCK_MS := 240000
const OUT := "user://tworev3"
const FOX := "res://tools/web/gallery_seeds/red_fox.ldr"
const SHARES := "res://vendor/omr/files/21011-1.mpd"
## What the bar says when it stops (Main.BOOKLET_CHANGED), as a probe of
## pre261, which has no such words, still reads it.
const STOPPED := "Instructions stopped: the model changed"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _socket: CommandSocket
var _next: int = 0
var _out: String = ""
var _heard: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String) -> String:
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--%s=" % name):
			return given.substr(name.length() + 3)
	return ""


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("tworev3 book probe: FAILED, not finished in %d s" % int(WATCHDOG))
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
	_library = _store.library
	_store.keeps = false
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_out = OS.get_environment("TWOREV_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(_out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	(_main.get("_bar") as ModelBar).said.connect(func(text: String) -> void: _heard.append(text))
	print("keeping the booklets in %s" % _out)
	for name: String in _arg("tworev3-book").split(",", false):
		print("\n== %s" % name)
		var before: int = _failures
		match name:
			"plainedit": await _case_plain(false)
			"plainswitch": await _case_plain(true)
			"midedit": await _case_mid(false)
			"midswitch": await _case_mid(true)
			"whole": await _case_whole()
			_: _check("a case named %s" % name, false)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
		# One case stuck leaves the booklet busy: the rest would only say so.
		if BookletMaker.busy:
			print("  (the booklet is still busy: the cases after this one are not run)")
			break
	print("\ntworev3 book probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## The booklet maker drawing now, or null.
func _maker_now() -> Node:
	for child: Node in _main.get_children():
		if child is BookletMaker and not child.is_queued_for_deletion():
			return child
	return null


func _plain_into(out: Array, to: String) -> void:
	out.append(await _main.call("_export_booklet", to))


func _wait_ms(out: Array, most_ms: int) -> int:
	var began: int = Time.get_ticks_msec()
	while out.is_empty() and Time.get_ticks_msec() - began < most_ms:
		await process_frame
	return Time.get_ticks_msec() - began


func _pieces_now() -> int:
	return Inventory.of(_world, _store.library, _store.scenery).pieces


## The booklet written to [param to]: [its text, its pieces, its title].
func _page_at(to: String) -> Array:
	var page: String = FileAccess.get_file_as_string(to) if FileAccess.file_exists(to) else ""
	var titled: String = ""
	var title_at: RegExMatch = RegEx.create_from_string("<title>([^<]*)</title>").search(page)
	if title_at != null:
		titled = title_at.get_string(1)
	return [page, _pieces_of(page), titled]


## plainedit / plainswitch: the same delete or open in the frame plain
## Instructions' maker begins (tworev3's: pre261's path, no press).
func _case_plain(switch: bool) -> void:
	var dir: String = _out.path_join("plainswitch" if switch else "plainedit")
	DirAccess.make_dir_recursive_absolute(dir)
	await _open("t3_plain_bakery", FileAccess.get_file_as_string(SHARES))
	await _frames(600)
	var plan: Array[Instructions.Step] = _plan_now()
	var a_part: int = plan[plan.size() - 1].brick_ids[0]
	var whole_before: int = _pieces_now()
	var to: String = dir.path_join("plain_instructions.html")
	var out: Array = []
	_heard.clear()
	_plain_into(out, to)
	var began: int = Time.get_ticks_msec()
	var maker: Node = null
	while out.is_empty() and Time.get_ticks_msec() - began < STUCK_MS:
		maker = _maker_now()
		if maker != null:
			break
		await process_frame
	if not _check("control: Instructions' maker begun (%d ms)" % (Time.get_ticks_msec() - began), maker != null):
		return
	if switch:
		_main.call("clear_model")
		_store.open_text(FileAccess.get_file_as_string(FOX), "t3_plain_fox")
		await _frames(2)
		print("  opened the red fox (%d pieces) as Instructions' maker began" % _pieces_now())
	else:
		_builder.selection.clear()
		_builder.selection[a_part] = true
		print("  deleted part %d (%d removed) as Instructions' maker began" % [a_part,
			_builder.remove_selection()])
	var waited: int = await _wait_ms(out, STUCK_MS)
	var got: Array = _page_at(to)
	var page: String = got[0]
	var now: int = _pieces_now()
	var said: String = str(out[0]) if not out.is_empty() else ""
	print("  Instructions %s after %d ms: %s" % ["answered" if not out.is_empty() else "NOT answered", waited,
		said.left(200)])
	print("  its booklet: %d bytes, %d pieces, titled \"%s\"; the model %d now, %d before"
		% [page.length(), got[1], got[2], now, whole_before])
	print("  the bar said: %s" % str(_heard).left(300))
	_check("Instructions ends and leaves the booklet free (busy %s)" % BookletMaker.busy,
		not out.is_empty() and not BookletMaker.busy)
	if switch:
		_check("...and writes no booklet of the bakery's steps over the fox (%d pieces, \"%s\")"
			% [got[1], got[2]], page.is_empty() or got[1] == whole_before)
	else:
		_check("...and its booklet is of the model as it was or as it is (%d pieces)" % got[1],
			page.is_empty() or got[1] in [whole_before, now])
	_said_right(page, said)


## With no booklet written, the answer and the bar say it stopped, never
## "wrote" (instrbind).
func _said_right(page: String, said: String) -> void:
	if not page.is_empty():
		return
	_check("no booklet, and it says so: \"%s\", never \"wrote\"" % said.left(80),
		said == STOPPED and STOPPED in _heard and not said.begins_with("wrote"))


## midswitch / midedit: the fox opened, or a part of the model deleted, once
## the booklet's first pictures are drawn.
func _case_mid(switch: bool) -> void:
	var dir: String = _out.path_join("midswitch" if switch else "midedit")
	DirAccess.make_dir_recursive_absolute(dir)
	await _open("t3_mid_gate", FileAccess.get_file_as_string(SHARES))
	await _frames(600)
	var plan: Array[Instructions.Step] = _plan_now()
	var a_part: int = plan[0].brick_ids[0]
	var whole_before: int = _pieces_now()
	var to: String = dir.path_join("mid_instructions.html")
	var out: Array = []
	_heard.clear()
	_plain_into(out, to)
	var began: int = Time.get_ticks_msec()
	var maker: Node = null
	var drawn: int = 0
	while out.is_empty() and Time.get_ticks_msec() - began < STUCK_MS:
		maker = _maker_now()
		if maker != null:
			drawn = (maker.get("measured") as Array).size()
			if drawn >= 3:
				break
		await process_frame
	if not _check("control: the booklet's first pictures drawn (%d, %d ms)" % [drawn,
			Time.get_ticks_msec() - began], maker != null and drawn >= 3 and out.is_empty()):
		await _wait_ms(out, STUCK_MS)
		return
	var other: int = -1
	var edited: int = -1
	if switch:
		_main.call("clear_model")
		_store.open_text(FileAccess.get_file_as_string(FOX), "t3_mid_fox")
		await _frames(2)
		other = _pieces_now()
		print("  opened the red fox (%d pieces) after %d pictures" % [other, drawn])
	else:
		_builder.selection.clear()
		_builder.selection[a_part] = true
		print("  deleted part %d of step 1 (%d removed) after %d pictures" % [a_part,
			_builder.remove_selection(), drawn])
		# Counted as the parts list counts it, at once; the floor laid round
		# what is left a few frames on can take one more in (21011-1: 362
		# pieces, 361 at the delete, 360 once the floor is laid, pre261 too).
		edited = _pieces_now()
	var waited: int = await _wait_ms(out, STUCK_MS)
	var got: Array = _page_at(to)
	var said: String = str(out[0]) if not out.is_empty() else ""
	print("  Instructions %s after %d ms: %s" % ["answered" if not out.is_empty() else "NOT answered", waited,
		said.left(200)])
	print("  its booklet: %d bytes, %d pieces, titled \"%s\"" % [str(got[0]).length(), got[1], got[2]])
	print("  the bar said: %s" % str(_heard).left(300))
	_check("Instructions ends and leaves the booklet free (busy %s)" % BookletMaker.busy,
		not out.is_empty() and not BookletMaker.busy)
	_check("...writes no booklet (%d bytes) and leaves no part of one (.part %s)" % [str(got[0]).length(),
		FileAccess.file_exists(to + ".part")], str(got[0]).is_empty() and not FileAccess.file_exists(to + ".part"))
	_said_right(got[0], said)
	_check("...and leaves no booklet to Save from (BookletOut %s)" % _main.get("_booklet_out"),
		not is_instance_valid(_main.get("_booklet_out")))
	# Pressed again: the model open now, whole, under its own name.
	var again_to: String = dir.path_join("again_instructions.html")
	var again: Array = []
	_heard.clear()
	_plain_into(again, again_to)
	await _wait_ms(again, STUCK_MS)
	var after: Array = _page_at(again_to)
	var now: int = _pieces_now()
	var name: String = (_main.get("_bar") as ModelBar).model_name()
	print("  pressed again: %s; %d pieces, titled \"%s\" (the model %d, \"%s\")" % [str(again).left(120),
		after[1], after[2], now, name])
	_check("Instructions pressed again draws the model open now, whole (%d pieces of %d)" % [after[1], now],
		after[1] == now and str(again[0] if not again.is_empty() else "").begins_with("wrote"))
	_check("...under its own name (\"%s\")" % after[2], str(after[2]).contains(name)
		and (not switch or not str(after[2]).contains("Brandenburg")))
	if not switch:
		_check("...of the model edited (%d pieces now, %d at the delete, %d before)" % [
			now, edited, whole_before], now < whole_before and edited < whole_before)


## whole: Instructions with nothing changed writes the model whole.
func _case_whole() -> void:
	var dir: String = _out.path_join("whole")
	DirAccess.make_dir_recursive_absolute(dir)
	await _open("t3_whole_gate", FileAccess.get_file_as_string(SHARES))
	await _frames(240)
	var to: String = dir.path_join("whole_instructions.html")
	var out: Array = []
	_heard.clear()
	_plain_into(out, to)
	var waited: int = await _wait_ms(out, STUCK_MS)
	var got: Array = _page_at(to)
	var now: int = _pieces_now()
	print("  Instructions after %d ms: %s; %d pieces, titled \"%s\" (the model %d)" % [waited,
		str(out).left(160), got[1], got[2], now])
	_check("control: Instructions undisturbed writes the model whole (%d pieces of %d)" % [got[1], now],
		got[1] == now and not out.is_empty() and str(out[0]).begins_with("wrote"))
	_check("...and its booklet is kept to Save from", is_instance_valid(_main.get("_booklet_out")))


func _plan_now() -> Array[Instructions.Step]:
	return Instructions.plan(_world, _library, _store.scenery, {}, true)


func _put(name: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(MODELS + name + ".ldr", FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _open(name: String, text: String) -> void:
	_put(name, text)
	_main.call("clear_model")
	await _frames(4)
	print("  open %s: %s" % [name, (await _one("open_model", {"name": name})).get_slice("\n", 0).left(140)])
	await _settled()


func _settled() -> void:
	for _n: int in 3000:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(8)


func _one(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text += str((block as Dictionary).get("text", ""))
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


static func _pieces_of(page: String) -> int:
	var found: RegExMatch = RegEx.create_from_string("([0-9]+) pieces").search(page)
	return found.get_string(1).to_int() if found != null else -1
