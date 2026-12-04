## picrev2: a fresh review of picdrop2 (a picture's undo keeps its place across
## a change of the model's lift). Every way the lift changes under a picture to
## build over, with the picture laid, moved, sized, faded and taken away before
## and after it: each Ctrl+Z and Ctrl+Y puts the picture back where that step
## had it over the model, and the file it would save says so. Runs the same on
## pre261 and on picdrop2's tip: the way each keeps a picture's steps is printed
## first.
##
##   godot --headless --path . --script src/dev/picrev2_probe.gd -- --headless-ok
##
## --prv2=su,lv,... runs those cases alone.
##
##   su   the web's settle (ModelStore._settle) with the picture's steps, and a
##        part's, made before it: Ctrl+Z x3, Ctrl+Y x3, Save, reopened
##   sn   the settle after a naming: the picture goes with the model
##   lv   a lifted Untitled file emptied by hand; a picture laid; a design names
##        it (lift 24 to none); moved, sized and faded while the run works;
##        moved and taken away after it: Ctrl+Z all the way, Ctrl+Y all the way
##   lp   a lifted file of someone's: the picture laid, its lowest part deleted,
##        the picture moved, a part laid lower than the rest, moved again:
##        Ctrl+Z and Ctrl+Y all the way; Save and reopened (sha256)
##   cu   a lifted file with a picture; a session's clear_model (kept); a new
##        picture laid and moved on the bare plate: Ctrl+Z x3, Ctrl+Y x3
##   ae   the autosave of a lifted Untitled file emptied by hand with a picture,
##        restored as a reload restores it; ae1 the same with its part kept
##   fc   (picdrop3) the settle with a cut on and a part deleted before it:
##        the cut goes with the model, the file's cut stays; Ctrl+Z puts the
##        part back over the model, its lattice cover moved with it, and the
##        file is the one before the delete, by sha256
##   cn   (picdrop3) a cut on a lifted Untitled file, the model named for work
##        (lift to none), then the settle: the cut the file keeps lies over
##        the model each time
##
## The person's acts are the app's own calls (ReferenceImage.take and its
## _changed after a drag or a field, remove_picture, Builder selection moves,
## the shell's delete, the bar's Save, a real Ctrl+Z through Input); the design
## runs through a stand-in Messages API on picrev2's ports (14090-14099).
extends SceneTree

const CHAT := "probe-picrev2-chat"
const KEY := "sk-ant-probe-picrev2-0000000000000000000000000000000000000"

var _failures: int = 0
var _main: Node
var _socket: CommandSocket
var _next: int = 0
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _shell: Shell
var _assistant: Assistant
var _api: _Api = null
var _ended: Array = []
var _colour: int = 0


## The Messages API, stood in for: each request answered with the next of
## [member replies]; from the [member hold_from]th on, none answered while
## [member held].
class _Api extends Node:
	var replies: Array = []
	var answered: int = 0
	var waiting: int = 0
	var port: int = 0
	var hold_from: int = -1
	var held: bool = false
	var _server := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for wanted: int in range(14090, 14100):
			if _server.listen(wanted, "127.0.0.1") == OK:
				port = wanted
				return

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_peers.append([_server.take_connection(), PackedByteArray()])
		var pending: int = 0
		for one: Array in _peers.duplicate():
			var peer: StreamPeerTCP = one[0]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_peers.erase(one)
				continue
			if peer.get_available_bytes() > 0:
				one[1] = (one[1] as PackedByteArray) \
					+ (peer.get_data(peer.get_available_bytes())[1] as PackedByteArray)
			var got: PackedByteArray = one[1]
			var text: String = got.get_string_from_utf8()
			var cut: int = text.find("\r\n\r\n")
			if cut < 0:
				continue
			var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)") \
				.search(text.left(cut))
			if length != null and got.size() < cut + 4 + int(length.get_string(1)):
				continue
			if held and hold_from >= 0 and answered >= hold_from:
				pending += 1
				continue
			answered += 1
			var reply: Dictionary = replies.pop_front() if not replies.is_empty() \
				else {"content": [{"type": "text", "text": "Done."}], "stop_reason": "end_turn"}
			var bytes: PackedByteArray = JSON.stringify(reply).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n"
				+ "Content-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()).to_utf8_buffer())
			peer.put_data(bytes)
			peer.disconnect_from_host()
			_peers.erase(one)
		waiting = pending

	func _exit_tree() -> void:
		_server.stop()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cases := PackedStringArray(["su", "sn", "lv", "lp", "cu", "ae", "ae1", "fc", "cn"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--prv2="):
			cases = arg.trim_prefix("--prv2=").split(",")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0
	SaveTo.native = false
	Account.where = "user://probe_picrev2_session.json"
	Account._clear()
	CollectionStore.where = "user://probe_picrev2_collection.json"
	DirAccess.remove_absolute(CollectionStore.where)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null and _main.get("_bar") != null:
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	# The person's app keeps its working model (a probe's store keeps none).
	_store.keeps = true
	_bar = _main.get("_bar")
	_shell = _main.get("_shell")
	_assistant = _main.get("_assistant")
	_assistant.finished.connect(func(ok: bool, summary: String) -> void: _ended.append([ok, summary]))
	Assistant.brickbench = false
	OwnKey._this_visit = KEY
	ShellPrefs.put("assistant", "on")
	print("picrev2_probe: store %s; a picture's steps kept %s" % [
		"names for work (name_for_work)" if _store.has_method("name_for_work") else "begins to name (pre261)",
		"in the world (_in_world, picdrop2)" if _reference().has_method("_in_world")
			else "in the file's coordinates"])
	for one: String in cases:
		match one:
			"su": await _settle_under_steps()
			"sn": await _settle_after_naming()
			"lv": await _lifted_many()
			"lp": await _lower_and_lowest()
			"cu": await _cleared_undone()
			"ae": await _autosave_lifted(true)
			"ae1": await _autosave_lifted(false)
			"fc": await _settle_with_cut()
			"cn": await _cut_named()
	_quit()


# ---- the web's settle under steps made before it ------------------------------------------------


## As picdrop2's ST stands the model: opened on a turned part's box 8 LDU too
## low (lift 16 for 24), every part 8 under, the lift unsure. Then the
## picture laid and moved, a part moved, each its own step, and only then the
## settle (ModelStore._settle: the model comes up 8 once the part arrives).
func _settle_under_steps() -> void:
	print("\nSU the web's settle with the picture's steps (and a part's) made before it; Ctrl+Z x3, Ctrl+Y x3; Save")
	var path: String = await _open_lifted("su", "Lifted Wall SU", "Someone Else",
		["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	var lift_open: Vector3 = _store.lift()
	if not _check("SU a file of someone's, two parts, lifted (lift %s)" % lift_open,
			_parts() == 2 and lift_open != Vector3.ZERO):
		return
	var down := Vector3(0.0, -8.0, 0.0)
	var up: Vector3 = -down
	_store.set("_lifted_by", lift_open.y + down.y)
	_store.set("_lift_unsure", true)
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var to: Transform3D = brick.transform.translated(down)
		_builder.lattice.release(brick.id)
		_world.move_brick(brick.id, to)
		_builder.register(brick.id, brick.part_id, to)
	_builder.forget_history()
	await _frames(4)
	var s0: Dictionary = _state()
	_lay_picture("picrev2 su.png")
	await _frames(6)
	var s1: Dictionary = _state()
	_move_picture(Vector3(40.0, 0.0, 20.0))
	await _frames(4)
	var s2: Dictionary = _state()
	# A part moved as one step of its own (Builder.move_bricks, as a drag's
	# let-go keeps it).
	var part: int = _brick_of_colour(1)
	var part_was: Vector3 = _world.get_brick(part).transform.origin
	var moved: int = _builder.move_bricks({part: _world.get_brick(part).transform.translated(
		Vector3(0.0, 0.0, 40.0))})
	await _frames(4)
	var part_moved: Vector3 = _world.get_brick(part).transform.origin
	print("    MEASURE SU before the settle: lift %s, history %d; laid at %s (file %s), moved to %s (file %s); part %s -> %s (%d moved)"
		% [_store.lift(), _builder.history_depth(), s1["centre"], str(s1["at"]), s2["centre"], str(s2["at"]),
		part_was, part_moved, moved])
	if not _check("SU three steps before the settle: the lay, the picture's move, the part's move (history %d)"
			% _builder.history_depth(), moved == 1 and _builder.history_depth() == 3):
		return
	_store.call("_settle")
	await _frames(6)
	var settled: Dictionary = _state()
	print("    MEASURE SU settled: lift %s, picture at %s (moved to %s, up %s), the file says %s; part at %s" % [
		_store.lift(), settled["centre"], s2["centre"], up, str(settled["at"]),
		_world.get_brick(part).transform.origin])
	_check("SU settled: the model came up by 8 (lift %s, opened %s)" % [_store.lift(), lift_open],
		_store.lift().distance_to(lift_open) < 0.01)
	_check("SU settled: the picture went up with the model (off by %.3f) [picdrop2's ST]"
		% settled["centre"].distance_to(s2["centre"] + up), settled["centre"].distance_to(s2["centre"] + up) < 0.01)
	var top: String = _store.saved_text()
	await _undo()
	var part_at: Vector3 = _world.get_brick(part).transform.origin if _world.get_brick(part) != null \
		else Vector3.INF
	print("    MEASURE SU Ctrl+Z (the part's move): part at %s (stood at %s over the model)" % [part_at, part_was + up])
	_check("SU Ctrl+Z of a part's move made before the settle: where it stood over the model (off by %.3f) [parts' steps, for comparison]"
		% part_at.distance_to(part_was + up), part_at.distance_to(part_was + up) < 0.01)
	await _undo()
	_expect("SU Ctrl+Z of the picture's move made before the settle", s1, up)
	_check("SU ...and the file would keep it where it was laid (%s, laid %s)" % [
		str(_store.reference.get("at", "none")), str(s1["at"])], _same_at(_store.reference.get("at"), s1["at"]))
	await _undo()
	_expect("SU Ctrl+Z of the lay", s0, up)
	await _redo()
	_expect("SU Ctrl+Y of the lay", s1, up)
	await _redo()
	_expect("SU Ctrl+Y of the move", s2, up)
	await _redo()
	part_at = _world.get_brick(part).transform.origin if _world.get_brick(part) != null else Vector3.INF
	_check("SU Ctrl+Y of the part's move: where it was moved over the model (off by %.3f) [parts' steps]"
		% part_at.distance_to(part_moved + up), part_at.distance_to(part_moved + up) < 0.01)
	var again: String = _store.saved_text()
	_check("SU Ctrl+Y x3: the file as before the Ctrl+Z, by sha256 (%s)" % _diff(top, again),
		again.sha256_text() == top.sha256_text())
	var kept: Dictionary = await _save_reopen("SU", path, 1)
	_check("SU Save wrote the picture where it was moved (%s, moved %s)" % [str(kept.get("at", "none")),
		str(s2["at"])], _same_at(kept.get("at"), s2["at"]))


## The settle after a naming: a lifted Untitled file opened on the box as SU
## stands it, a picture laid, the model named for work (Main._name_for_work,
## as a design's first reply names it) while its last part is on its way,
## then the settle. The picture goes with the model it was laid over.
func _settle_after_naming() -> void:
	print("\nSN a lifted Untitled file stood on the box, a picture laid, named for work, then the web's settle")
	await _open_lifted("sn", "Untitled", "Someone Else", ["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	var lift_open: Vector3 = _store.lift()
	if not _check("SN an Untitled file, one part, lifted (lift %s)" % lift_open, _parts() == 1
			and lift_open != Vector3.ZERO and _store.title == ModelStore.UNTITLED):
		return
	var down := Vector3(0.0, -8.0, 0.0)
	_store.set("_lifted_by", lift_open.y + down.y)
	_store.set("_lift_unsure", true)
	var part: int = _brick_of_colour(4)
	var to: Transform3D = _world.get_brick(part).transform.translated(down)
	_builder.lattice.release(part)
	_world.move_brick(part, to)
	_builder.register(part, _world.get_brick(part).part_id, to)
	_builder.forget_history()
	_lay_picture("picrev2 sn.png")
	await _frames(6)
	var rel: Vector3 = _reference().centre - _world.get_brick(part).transform.origin
	_main.call("_name_for_work", "Wall SN")
	await _frames(4)
	print("    MEASURE SN named %s: lift %s, picture at %s, part at %s" % [_store.title, _store.lift(),
		_reference().centre, _world.get_brick(part).transform.origin])
	_store.call("_settle")
	await _frames(6)
	var rel2: Vector3 = _reference().centre - _world.get_brick(part).transform.origin
	var kept: Dictionary = ReferenceImage.read(_store.saved_text())
	print("    MEASURE SN settled: lift %s, picture at %s, part at %s; from the part %s (was %s); the file says %s" % [
		_store.lift(), _reference().centre, _world.get_brick(part).transform.origin, rel2, rel,
		str(kept.get("at", "none"))])
	_check("SN settled after the naming: the picture went with the model (off by %.3f)" % rel2.distance_to(rel),
		rel2.distance_to(rel) < 0.01)


## The model stood 8 LDU low on a turned part's box, as SU stands it: the
## lift 8 less than the open's and unsure, every part 8 under.
func _stand_low() -> void:
	var down := Vector3(0.0, -8.0, 0.0)
	_store.set("_lifted_by", _store.lift().y + down.y)
	_store.set("_lift_unsure", true)
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var to: Transform3D = brick.transform.translated(down)
		_builder.lattice.release(brick.id)
		_world.move_brick(brick.id, to)
		_builder.register(brick.id, brick.part_id, to)
	_builder.forget_history()
	await _frames(4)


## Where the cut the model keeps (BrickWorld.cut_kept, a plane across y in
## the file's coordinates) stands in the world under the lift now.
func _kept_cut_y() -> float:
	var kept: Dictionary = _world.cut_kept
	if kept.is_empty() or str(kept.get("axis")) != "y":
		return INF
	return float(kept["at"]) * LdrModel.FLIP.y + _store.lift().y


## picdrop3: the settle with a cut on and a part deleted before it. The cut
## shown goes up with the model and the file's stays; Ctrl+Z of the delete
## puts the part back over the model with its cover moved by whole cells, and
## the file is the one before the delete, by sha256.
func _settle_with_cut() -> void:
	print("\nFC the web's settle with a cut on and a part deleted before it; Ctrl+Z")
	var see: SeeInside = _shell.see_inside
	var path: String = await _open_lifted("fc", "Lifted Wall FC", "Someone Else",
		["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
			"1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	if not _check("FC a file of someone's, three parts, lifted (lift %s)" % _store.lift(),
			_parts() == 3 and _store.lift() != Vector3.ZERO):
		return
	await _stand_low()
	see.cut_along(1)
	await _frames(4)
	var cut_was: float = see.at
	var kept_was: Dictionary = _world.cut_kept.duplicate(true)
	var part: int = _brick_of_colour(1)
	var part_was: Vector3 = _world.get_brick(part).transform.origin
	var cover_was: PackedInt32Array = (_builder.lattice.cover_of(part)[0] as PackedInt32Array).duplicate()
	var top: String = _store.saved_text()
	_builder.clear_selection()
	_builder.select_brick(part, false)
	_shell.run("delete")
	await _frames(8)
	print("    MEASURE FC before the settle: cut %s at y %.3f, kept %s; %d parts, history %d" % [see.cutting,
		cut_was, str(kept_was), _parts(), _builder.history_depth()])
	if not _check("FC a cut on and the blue part deleted, a step (%d parts, history %d)" % [_parts(),
			_builder.history_depth()], see.cutting and _parts() == 2 and _builder.history_depth() == 1):
		return
	_store.call("_settle")
	await _frames(6)
	var up := Vector3(0.0, 8.0, 0.0)
	print("    MEASURE FC settled: lift %s; cut at y %.3f (was %.3f), kept %s; the kept one stands at y %.3f" % [
		_store.lift(), see.at, cut_was, str(_world.cut_kept), _kept_cut_y()])
	_check("FC settled: the cut went up with the model (at %.3f, was %.3f)" % [see.at, cut_was],
		absf(see.at - (cut_was + up.y)) < 0.01)
	_check("FC settled: the file's cut is the one before (%s, was %s)" % [str(_world.cut_kept), str(kept_was)],
		_world.cut_kept == kept_was)
	await _undo()
	var back: int = _brick_of_colour(1)
	var back_at: Vector3 = _world.get_brick(back).transform.origin if back != 0 else Vector3.INF
	var cover_now: PackedInt32Array = _builder.lattice.cover_of(back)[0] if back != 0 else PackedInt32Array()
	print("    MEASURE FC Ctrl+Z: the blue part at %s (stood at %s over the model); cover %d boxes" % [back_at,
		part_was + up, cover_now.size() / 6])
	_check("FC Ctrl+Z of a delete made before the settle: the part where it stood over the model (off by %.3f)"
		% back_at.distance_to(part_was + up), back_at.distance_to(part_was + up) < 0.01)
	_check("FC ...its cover moved with it by whole cells (%d boxes, same as before moved %s)" % [
		cover_now.size() / 6, Vector3i(0, 4, 0)],
		cover_now == BrickLattice.moved_by(cover_was, Vector3i(0, 4, 0)))
	var again: String = _store.saved_text()
	_check("FC ...and the file is the one before the delete, by sha256 (%s)" % _diff(top, again),
		again.sha256_text() == top.sha256_text())
	see.set_cut(false)
	await _frames(2)
	print("    MEASURE FC opened from %s" % path.get_file())


## picdrop3: a cut on a lifted Untitled file, the model named for work (lift
## to none) as a design's first reply names it, then the settle: the cut the
## file keeps stands where the cut is shown, over the model, each time.
func _cut_named() -> void:
	print("\nCN a cut on a lifted Untitled file; named for work; then the web's settle")
	var see: SeeInside = _shell.see_inside
	await _open_lifted("cn", "Untitled", "Someone Else",
		["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	if not _check("CN an Untitled file, two parts, lifted (lift %s)" % _store.lift(), _parts() == 2
			and _store.lift() != Vector3.ZERO and _store.title == ModelStore.UNTITLED):
		return
	await _stand_low()
	see.cut_along(1)
	await _frames(4)
	var part: int = _brick_of_colour(4)
	var rel: float = see.at - _world.get_brick(part).transform.origin.y
	print("    MEASURE CN cut at y %.3f, kept %s (stands at %.3f); lift %s" % [see.at, str(_world.cut_kept),
		_kept_cut_y(), _store.lift()])
	_check("CN the cut kept stands where it is shown (%.3f, shown %.3f)" % [_kept_cut_y(), see.at],
		absf(_kept_cut_y() - see.at) < 0.01)
	_main.call("_name_for_work", "Wall CN")
	await _frames(4)
	print("    MEASURE CN named %s: lift %s; cut at y %.3f, kept %s (stands at %.3f)" % [_store.title,
		_store.lift(), see.at, str(_world.cut_kept), _kept_cut_y()])
	_check("CN named: the cut kept still stands where it is shown, over the model (%.3f, shown %.3f)"
		% [_kept_cut_y(), see.at], absf(_kept_cut_y() - see.at) < 0.01)
	_store.call("_settle")
	await _frames(6)
	var rel2: float = see.at - _world.get_brick(part).transform.origin.y
	print("    MEASURE CN settled: lift %s; cut at y %.3f, kept %s (stands at %.3f); from the part %.3f (was %.3f)"
		% [_store.lift(), see.at, str(_world.cut_kept), _kept_cut_y(), rel2, rel])
	_check("CN settled after the naming: the cut went with the model (from the part %.3f, was %.3f)" % [rel2, rel],
		absf(rel2 - rel) < 0.01)
	_check("CN ...and the cut kept stands where it is shown (%.3f, shown %.3f)" % [_kept_cut_y(), see.at],
		absf(_kept_cut_y() - see.at) < 0.01)
	var said: Dictionary = CutShape.read(_store.saved_text())
	_check("CN ...and the file says that cut (%s)" % str(said), said == _world.cut_kept)
	see.set_cut(false)
	await _frames(2)


## The bar's Save, then the model reopened from what it wrote: the picture
## where it was over the part of colour [param anchor], the written file
## unwritten by the open, and no file written but the one the model is
## saved as. Returns the picture the written file holds.
func _save_reopen(name: String, opened: String, anchor: int) -> Dictionary:
	var rel: Vector3 = _reference().centre - _world.get_brick(_brick_of_colour(anchor)).transform.origin
	var before: String = FileAccess.get_sha256(opened)
	var said: String = await _save()
	var target: String = opened if FileAccess.get_sha256(opened) != before \
		else ModelStore.saved_path(_store.title)
	var text: String = FileAccess.get_file_as_string(target)
	var sum: String = FileAccess.get_sha256(target)
	print("    MEASURE %s Save (%s): wrote %s, sha256 %s; opened from %s (%s -> %s); %s" % [name, said,
		target.get_file(), sum.left(16), opened.get_file(), before.left(12), FileAccess.get_sha256(opened).left(12),
		_line_of(text, "REFERENCE {").left(100)])
	_check("%s Save wrote the model (%s)" % [name, said], said == "saved" and not text.is_empty())
	await _say("clear_model", {})
	await _frames(6)
	_main.call("_open", target)
	await _until_laid()
	var found: int = _brick_of_colour(anchor)
	var rel2: Vector3 = _reference().centre - _world.get_brick(found).transform.origin if found != 0 \
		else Vector3.INF
	print("    MEASURE %s reopened %s: %d parts, lift %s, picture at %s, from the part %s (was %s)" % [name,
		target.get_file(), _parts(), _store.lift(), _reference().centre, rel2, rel])
	_check("%s reopened: the picture where it was over the model (off by %.3f)" % [name, rel2.distance_to(rel)],
		_reference().has_picture() and rel2.distance_to(rel) < 0.01)
	_check("%s reopened: the file unwritten by the open (sha256)" % name, FileAccess.get_sha256(target) == sum)
	return ReferenceImage.read(text)


# ---- a naming among many steps ------------------------------------------------------------------


## The lifted Untitled file emptied by hand (lift 24); a picture laid; the
## design names it (lift none); the picture moved, sized and faded while the
## run works; the run kept; moved again and taken away.
func _lifted_many() -> void:
	print("\nLV a lifted Untitled file emptied; a picture laid; a design names it; moved, sized, faded mid-run; moved, taken away after")
	if not await _lifted_bare("LV"):
		return
	_builder.forget_history()
	var states: Array = [_state()]
	_lay_picture("picrev2 lv.png")
	await _frames(6)
	states.append(_state())
	if not await _design_down("lv", "Wall LV", ""):
		await _done_api()
		return
	print("    MEASURE LV named %s: lift %s, picture at %s (laid at %s)" % [_store.title, _store.lift(),
		_reference().centre, states[1]["centre"]])
	_move_picture(Vector3(40.0, 0.0, 20.0))
	await _frames(4)
	states.append(_state())
	_reference().width = 900.0
	_reference().call("_changed", "sized the reference picture", "width")
	await _frames(4)
	states.append(_state())
	_reference().opacity = 0.3
	_reference().call("_changed", "faded the reference picture", "opacity")
	await _frames(4)
	states.append(_state())
	await _release()
	states.append(_state())
	_move_picture(Vector3(-20.0, 0.0, 10.0))
	await _frames(4)
	states.append(_state())
	_reference().remove_picture()
	await _frames(4)
	states.append(_state())
	print("    MEASURE LV history %d for %d acts; lift %s" % [_builder.history_depth(), states.size() - 1,
		_store.lift()])
	await _walk("LV", states)
	await _done_api()


# ---- a part laid lower, the lowest deleted ------------------------------------------------------


## A lifted file of someone's (its lowest part on the ground's line): the
## picture laid, the lowest part deleted, the picture moved, a part laid lower
## than the rest, the picture moved again. The lift is the open's throughout.
func _lower_and_lowest() -> void:
	print("\nLP a lifted file: picture laid, lowest part deleted, picture moved, a part laid lower, moved again")
	var path: String = await _open_lifted("lp", "Lifted Wall LP", "Someone Else",
		["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 40 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	var lift_open: Vector3 = _store.lift()
	if not _check("LP a file of someone's, two parts, lifted (lift %s)" % lift_open,
			_parts() == 2 and lift_open != Vector3.ZERO):
		return
	_builder.forget_history()
	var states: Array = [_state()]
	_lay_picture("picrev2 lp.png")
	await _frames(6)
	states.append(_state())
	var lowest: int = _brick_of_colour(4)
	_builder.select_brick(lowest, false)
	await _frames(2)
	_shell.run("delete")
	await _frames(8)
	states.append(_state())
	print("    MEASURE LP lowest deleted: %d parts, lift %s" % [_parts(), _store.lift()])
	_move_picture(Vector3(30.0, 0.0, -20.0))
	await _frames(4)
	states.append(_state())
	var low: int = _builder.put_part("3001", 2, Transform3D(Basis.IDENTITY, Vector3(-80.0, 0.0, 0.0)))
	await _frames(4)
	if low != 0:
		states.append(_state())
	print("    MEASURE LP a part laid lower than the rest (%d at %s): lift %s" % [low,
		_world.get_brick(low).transform.origin if low != 0 else Vector3.INF, _store.lift()])
	_move_picture(Vector3(-10.0, 0.0, 30.0))
	await _frames(4)
	states.append(_state())
	_check("LP the lift is the open's throughout (%s, opened %s)" % [_store.lift(), lift_open],
		_store.lift().distance_to(lift_open) < 0.01)
	await _walk("LP", states)
	await _save_reopen("LP", path, 1)


# ---- a session's clear undone -------------------------------------------------------------------


## A lifted file with a picture; a session's clear_model, kept for its undo
## (lift to none, the picture with it); a new picture laid and moved on the
## bare plate; Ctrl+Z x3 (the first model back with its picture), Ctrl+Y x3.
func _cleared_undone() -> void:
	print("\nCU a lifted file with a picture; a session's clear_model; a new picture laid and moved; Ctrl+Z x3, Ctrl+Y x3")
	await _open_lifted("cu", "Lifted Wall CU", "Someone Else", ["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	if not _check("CU a file of someone's, lifted (lift %s)" % _store.lift(), _parts() == 1
			and _store.lift() != Vector3.ZERO):
		return
	_builder.forget_history()
	_lay_picture("picrev2 cu a.png")
	await _frames(6)
	var states: Array = []
	states.append(_state())
	await _say("clear_model", {})
	await _frames(10)
	states.append(_state())
	print("    MEASURE CU cleared: title %s, %d parts, lift %s, history %d, picture %s" % [_store.title, _parts(),
		_store.lift(), _builder.history_depth(), _reference().has_picture()])
	_lay_picture("picrev2 cu b.png")
	await _frames(6)
	states.append(_state())
	_move_picture(Vector3(-40.0, 0.0, 30.0))
	await _frames(4)
	states.append(_state())
	await _walk("CU", states)


# ---- the autosave of a lifted model -------------------------------------------------------------


## A lifted Untitled file emptied by hand ([param empty]), or one of someone's
## with its part, a picture laid; the autosave written and restored as a
## reload restores it. The picture comes back where it lay over the model.
func _autosave_lifted(empty: bool) -> void:
	var name: String = "AE" if empty else "AE1"
	print("\n%s the autosave of a lifted %s with a picture, restored" % [name,
		"Untitled file emptied by hand" if empty else "file of someone's, its part on it"])
	var path: String = ""
	if empty:
		if not await _lifted_bare(name):
			return
	else:
		path = await _open_lifted("ae1", "Lifted Wall AE1", "Someone Else",
			["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat"])
		if not _check("%s a file of someone's, lifted (lift %s)" % [name, _store.lift()], _parts() == 1
				and _store.lift() != Vector3.ZERO):
			return
	var file_sum: String = FileAccess.get_sha256(path) if not path.is_empty() else ""
	_lay_picture("picrev2 %s.png" % name.to_lower())
	await _frames(6)
	var laid: Dictionary = _state()
	var anchor: Vector3 = Vector3.ZERO if empty else _world.get_brick(_brick_of_colour(4)).transform.origin
	_store.write_now()
	await _frames(4)
	var auto: String = FileAccess.get_file_as_string(ModelStore.autosave())
	var auto_sum: String = FileAccess.get_sha256(ModelStore.autosave())
	var in_auto: Dictionary = ReferenceImage.read(auto)
	print("    MEASURE %s autosave: %d bytes, sha256 %s; its picture at %s, laid at %s under lift %s" % [name,
		auto.length(), auto_sum.left(16), str(in_auto.get("at", "none")), laid["centre"], laid["lift"]])
	_check("%s the autosave holds the picture where it lies in the file (%s)" % [name, str(in_auto.get("at"))],
		_same_at(in_auto.get("at"), laid["at"]))
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ModelStore.autosave())
	_store.keeps = false
	await _say("clear_model", {})
	await _frames(4)
	var back_file: FileAccess = FileAccess.open(ModelStore.autosave(), FileAccess.WRITE)
	back_file.store_buffer(bytes)
	back_file.close()
	_store.keeps = true
	var back: int = _store.restore()
	await _until_laid()
	await _frames(4)
	var anchor2: Vector3 = Vector3.ZERO if empty else (_world.get_brick(_brick_of_colour(4)).transform.origin
		if _brick_of_colour(4) != 0 else Vector3.INF)
	var off: float = (_reference().centre - anchor2).distance_to(laid["centre"] - anchor)
	print("    MEASURE %s restored (%d): title %s, %d parts, lift %s, picture %s at %s (laid at %s), the file says %s" % [
		name, back, _store.title, _parts(), _store.lift(), _reference().has_picture(), _reference().centre,
		laid["centre"], str(_store.reference.get("at", "none"))])
	_check("%s restored: the picture where it lay over the model (off by %.3f)" % [name, off],
		_reference().has_picture() and off < 0.01)
	if not path.is_empty():
		_check("%s restored: the file it was opened from unwritten (sha256)" % name,
			FileAccess.get_sha256(path) == file_sum)


# ---- the walk -----------------------------------------------------------------------------------


## The picture as it is: shown, its centre in the world, width, opacity, the
## plane it is on, the lift, and where the file it would save puts it.
func _state() -> Dictionary:
	var picture: ReferenceImage = _reference()
	return {"shown": picture.has_picture(), "centre": picture.centre, "width": picture.width,
		"opacity": picture.opacity, "on": picture.on, "lift": _store.lift(),
		"at": _store.reference.get("at", null), "depth": _builder.history_depth()}


## The picture as [param want] had it, its place moved by [param by] (the
## model moved under it since), and the file saying where it now lies.
func _expect(label: String, want: Dictionary, by: Vector3 = Vector3.ZERO) -> bool:
	var got: Dictionary = _state()
	var ok: bool = bool(got["shown"]) == bool(want["shown"])
	var off: float = 0.0
	if ok and bool(want["shown"]):
		off = (got["centre"] as Vector3).distance_to((want["centre"] as Vector3) + by)
		ok = off < 0.01 and absf(float(got["width"]) - float(want["width"])) < 0.01 \
			and absf(float(got["opacity"]) - float(want["opacity"])) < 0.002 and got["on"] == want["on"]
	var lies: bool = _file_says_where_it_lies()
	print("    MEASURE %s: shown %s at %s (want %s at %s), width %s, opacity %s, lift %s, the file says %s" % [label,
		got["shown"], got["centre"], want["shown"], (want["centre"] as Vector3) + by, got["width"], got["opacity"],
		got["lift"], str(got["at"])])
	return _check("%s: the picture %s (off by %.3f)%s" % [label, "where that step had it" if bool(want["shown"])
		else "gone", off, "" if lies else "; the file says it elsewhere"], ok and lies)


## Ctrl+Z through every step [param states] was taken after, then Ctrl+Y
## through them again: each as that step had it, and the file as at the top.
func _walk(name: String, states: Array) -> void:
	var top: String = _store.saved_text()
	var n: int = states.size() - 1
	for k: int in range(1, n + 1):
		await _undo()
		_expect("%s Ctrl+Z %d of %d" % [name, k, n], states[n - k])
	for k: int in range(1, n + 1):
		await _redo()
		_expect("%s Ctrl+Y %d of %d" % [name, k, n], states[k])
	var again: String = _store.saved_text()
	_check("%s Ctrl+Y all the way: the file as at the top, by sha256 (%s)" % [name, _diff(top, again)],
		again.sha256_text() == top.sha256_text())


func _file_says_where_it_lies() -> bool:
	var picture: ReferenceImage = _reference()
	if not picture.has_picture():
		return _store.reference.is_empty()
	var at: Variant = _store.reference.get("at")
	if not at is Array:
		return false
	return Vector3(at[0], at[1], at[2]).distance_to(picture.centre - _store.lift()) < 0.01


func _same_at(one: Variant, other: Variant) -> bool:
	if not one is Array or not other is Array:
		return false
	return Vector3(one[0], one[1], one[2]).distance_to(Vector3(other[0], other[1], other[2])) < 0.01


# ---- the model and the run ----------------------------------------------------------------------


## A file of someone's ([param lines] its parts), written and opened: its path.
func _open_lifted(id: String, title: String, author: String, lines: Array) -> String:
	await _say("clear_model", {})
	await _frames(4)
	var path: String = "user://picrev2_%s.ldr" % id
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("0 %s\r\n0 Name: picrev2_%s.ldr\r\n0 Author: %s\r\n" % [title, id, author]
		+ "\r\n".join(PackedStringArray(lines)) + "\r\n")
	file.close()
	_main.call("_open", ProjectSettings.globalize_path(path))
	await _until_laid()
	_main.set("_sample_untouched", false)
	print("    MEASURE %s opened: title %s, %d parts, lift %s" % [id.to_upper(), _store.title, _parts(), _store.lift()])
	return ProjectSettings.globalize_path(path)


## A file called Untitled from another program (lifted 24 LDU to stand on the
## ground), opened, its part taken off by the person (Select all, Delete).
func _lifted_bare(name: String) -> bool:
	await _open_lifted(name.to_lower(), "Untitled", "Someone Else", ["1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat"])
	_shell.run("select_all")
	await _frames(4)
	_shell.run("delete")
	await _frames(10)
	print("    MEASURE %s emptied: title %s, %d parts, lift %s" % [name, _store.title, _parts(), _store.lift()])
	return _check("%s an Untitled file, lifted, its parts off (title %s, %d parts, lift %s)" % [name,
		_store.title, _parts(), _store.lift()], _store.title == ModelStore.UNTITLED and _parts() == 0
		and _store.lift() != Vector3.ZERO)


func _brick_of_colour(code: int) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.color_code == code:
			return brick.id
	return 0


func _design_reply(id: String, name: String, floor: String, wide: int,
		at: Vector3i = Vector3i.ZERO) -> Dictionary:
	var wall: Array = []
	for x: int in wide:
		wall.append({"part": "3001", "color": 4, "x": at.x + x * 4, "y": at.y, "z": at.z})
	var input: Dictionary = {"name": name, "description": "a short red wall", "bricks": wall}
	if not floor.is_empty():
		input["floor"] = floor
	return {"content": [{"type": "tool_use", "id": "toolu_probe_picrev2_" + id, "name": "submit_design",
		"input": input}], "stop_reason": "tool_use"}


func _start_api(replies: Array, hold_from: int) -> void:
	_assistant.forget_built()
	_assistant.forget_conversation()
	_api = _Api.new()
	root.add_child(_api)
	_assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	_assistant.stream_replies = false
	_ended = []
	_api.replies = replies
	_api.hold_from = hold_from
	_api.held = true
	var chat: ChatPanel = _main.get("_chat")
	chat._input.text = "a short red wall"
	chat._sketch_first.button_pressed = false
	chat._on_send()


## The panel's design called [param title] down, its run waiting on the API
## after it. False when it never stood.
func _design_down(id: String, title: String, floor: String, more: Array = []) -> bool:
	var count: int = _world.brick_count()
	_start_api([_design_reply(id, title, floor, 4)] + more, 1)
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and _api.waiting == 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)
	var laid: int = _world.brick_count() - count
	print("    MEASURE design down: %d laid, title %s, run %s, held requests %d, history %d" % [laid,
		_store.title, "ended" if not _ended.is_empty() else "at work", _api.waiting, _builder.history_depth()])
	return _check("the design stands, its run at work (laid %d, ended %s)" % [laid, str(_ended)],
		_ended.is_empty() and laid > 0)


func _release() -> void:
	_api.held = false
	var until: int = Time.get_ticks_msec() + 240000
	while _ended.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(20)
	_check("the run ended well (%s)" % str(_ended).left(120), not _ended.is_empty() and bool(_ended[0][0]))


func _done_api() -> void:
	if _api != null:
		_api.held = false
		await _frames(4)
		_api.queue_free()
		_api = null
		await _frames(4)


# ---- helpers ------------------------------------------------------------------------------------


func _reference() -> ReferenceImage:
	return _main.get("_reference")


## A picture to build over taken as the chooser hands it on, its own colour
## each time, so its bytes say which it is.
func _lay_picture(called: String) -> void:
	_colour += 1
	var image := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.1 + 0.07 * (_colour % 10), 0.5, 0.9 - 0.06 * (_colour % 10)))
	image.fill_rect(Rect2i(4 + _colour, 8, 24, 16), Color(0.9, 0.3, 0.1))
	_reference().take(image, called)
	var dialog: Variant = _reference().get("_dialog")
	if dialog is Window:
		(dialog as Window).hide()


## The picture moved by [param by] as the person's drag lets it go
## (ReferenceImage's release: _changed after the drag).
func _move_picture(by: Vector3) -> void:
	var picture: ReferenceImage = _reference()
	picture.centre += by
	picture.call("_changed", "moved the reference picture")


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _line_of(text: String, word: String) -> String:
	for line: String in text.split("\n"):
		if line.begins_with("0 !BRICKWORKS") and line.contains(word):
			return line.strip_edges()
	return ""


func _until_laid() -> void:
	var until: int = Time.get_ticks_msec() + 60000
	await _frames(4)
	while (_store.laying or not _store.awaited.is_empty()) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(10)


## The person's Save (ModelBar._on_save); a question it asks is cancelled
## with its own Cancel button after 300 frames.
func _save() -> String:
	var done: Array = []
	var go: Callable = func() -> void:
		var ok: bool = await _bar._on_save()
		done.append(ok)
	go.call()
	for _n: int in 300:
		if not done.is_empty():
			break
		await process_frame
	if done.is_empty():
		(_bar.get("_ask_name") as ConfirmationDialog).get_cancel_button().pressed.emit()
		for _n: int in 60:
			if not done.is_empty():
				break
			await process_frame
		await _frames(4)
		return "asked a name, cancelled (%s)" % [done]
	await _frames(4)
	return "saved" if bool(done[0]) else "not saved: " + str(_bar.call("status_text")).left(80)


func _diff(a: String, b: String) -> String:
	if a == b:
		return "the same"
	var left: PackedStringArray = a.split("\n")
	var right: PackedStringArray = b.split("\n")
	var gone: String = ""
	var new: String = ""
	for line: String in left:
		if not right.has(line):
			gone = line
			break
	for line: String in right:
		if not left.has(line):
			new = line
			break
	return "%d -> %d bytes; was \"%s\", now \"%s\"" % [a.length(), b.length(), gone.left(70), new.left(70)]


func _undo() -> void:
	var depth: int = _builder.history_depth()
	_key(KEY_Z)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() < depth:
			break
	await _frames(8)


func _redo() -> void:
	var depth: int = _builder.history_depth()
	_key(KEY_Y)
	for _n: int in 600:
		await process_frame
		if _builder.history_depth() > depth:
			break
	await _frames(8)


## Ctrl and a key, as the person presses them. A window up over the app
## takes every key instead: said as a FAIL of its own.
func _key(code: Key) -> void:
	root.gui_release_focus()
	for sub: Window in root.get_embedded_subwindows():
		if sub.visible and not Tooltips.is_tooltip(sub):
			_check("the person's key reaches the app (\"%s\" is up over it)" % sub.title, false)
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = true
		event.pressed = pressed
		Input.parse_input_event(event)


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var job := RegEx.create_from_string("^(Tab [^.]*\\. )?Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(2))})
		polls += 1
		if not said.contains("is still going"):
			break
		await _frames(30)
	return said


func _one(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var params: Dictionary = {"name": tool, "arguments": arguments,
		"_meta": {CommandSocket.CHAT_KEY: {"chat": CHAT}}}
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": params})
	var text := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text.append(str((block as Dictionary).get("text", "")))
	return "\n".join(text)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _quit() -> void:
	if _socket != null:
		_socket.stop()
	if _api != null:
		_api.queue_free()
	OwnKey._this_visit = ""
	DirAccess.remove_absolute(CollectionStore.where)
	print("picrev2_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)
