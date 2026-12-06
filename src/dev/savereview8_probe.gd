## savereview8's repros for savecopy2 (the second review of the paced
## autosave): its catch-up walk, its "unchanged at the write" test, its 12 s
## write in one go, and its copies let go of on workers.
##
##   godot --headless --path . --script src/dev/savereview8_probe.gd -- \
##     --sr8-sets=orthanc,10194-1 --sr8-mode=catchup,steady,cost,stress,switch
##
## Run the same on a checkout before savecopy to compare (each mode says what
## it could not do there). For each set, opened from its file; "out" is
## Orthanc or 10194-1 with its top 40 parts broken out (--sr8-out=), so the
## autosave's copy home (savecopy2's kept copy) is made.
##
## catchup: a part painted, and k frames into its autosave's making (copies,
##   catch-up, text, the frame of its write) one of: a part deleted and the
##   delete undone 3 frames later (the same number back, a new Brick); a part
##   painted and painted back 3 frames later (its stamp moved twice, its
##   fields as copied); a sub-model renamed; a part moved a step later; the
##   section broken out put back home and broken out again 3 frames later
##   (the same parts, the same record). Checked: once settled, the autosave
##   is byte for byte the model written in one go then, and no other file was
##   written to it after the act.
## steady: a part painted every --sr8-every s for --sr8-for s at
##   --sr8-fps a second, as someone who keeps building: autosaves written,
##   the oldest paint not in it at its worst, the writes in one go (savecopy2's
##   12 s bound, ModelStore.last_write_ms moving), and every frame over 250 ms
##   (the person's hitches), with whether a part was in hand then. A part is
##   held in hand (Builder.lift_brick) from 1 s after each paint for 1.5 s,
##   as someone carrying a part; its paint is the next one. Each long frame
##   is named by what it held: the probe's paint, lift or put back, a write
##   in one go, a paced write, an autosave being made, or other.
## calm: one paint then nothing until its autosave is written, five times:
##   the longest frame that autosave cost, on either tree.
## pieces: the text writer's pieces no pace splits (AuthorSteps.any and
##   numbers_for_file, _in_file_order) and the whole to_text, timed 5 times.
## fresh: catchup again with the kept copy home let go of before each paint,
##   so every scene's autosave copies the model home over frames anew.
## cost: the copy home made in one go (copy_at_home, what pre261's autosave
##   makes in one frame) beside savecopy2's catch-up walk of a copy after one
##   paint, and after every part was hidden and shown (the steps bar's walk),
##   each timed 9 times, in the same run.
## stress: 60 s of edits, undos, redos, the section put back and broken out
##   again, a write as the app quits (write_now), a set-aside's paced text and
##   the challenge's text_for_rules, each at random frames, while autosaves
##   are made: still running at the end (a use after free or a race on a
##   worker crashes it), the autosave the model once settled.
## switch: another model opened k frames into an autosave's making: the
##   autosave once settled is the model opened, and no file of the model
##   before was written after the open.
extends SceneTree

const SETS := {
	"10176-1": "res://vendor/omr/files/10176-1.mpd",
	"10194-1": "res://vendor/omr/files/10194-1.mpd",
	"orthanc": "res://models/orthanc.ldr",
}

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _frame: int = 0
var _seen: String = ""
## Each write seen: [frame, ms, md5].
var _writes: Array = []
var _standing: Array = []
var _modes: PackedStringArray = PackedStringArray(["catchup", "steady", "cost", "stress", "switch"])
var _sets: Array = ["orthanc", "10194-1"]
var _out_sets: Array = ["orthanc"]
var _fps: int = 60
var _every: Array = [3.0]
var _for_s: float = 45.0
var _new: bool = false
var _rng := RandomNumberGenerator.new()
## The frame's start (usec) and the longest frames seen: [ms, in hand, frame].
var _frame_began: int = 0
var _long: Array = []
var _recording: bool = false


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _watch() -> void:
	_frame += 1
	var now_us: int = Time.get_ticks_usec()
	var ran_now: float = _main_ran_ms()
	if _recording and _frame_began > 0:
		var ms: float = (now_us - _frame_began) / 1000.0
		if ms > _long_ms:
			_long.append([ms, _held_now(), _frame])
			_ran_of[_frame] = ran_now - _ran_began
	_frame_began = now_us
	_ran_began = ran_now
	if not FileAccess.file_exists(ModelStore.autosave()):
		return
	var now: String = FileAccess.get_md5(ModelStore.autosave())
	if now != _seen:
		_seen = now
		_writes.append([_frame, Time.get_ticks_msec(), now])


## savecopy3: frames over this many ms are recorded (--sr8-long=, 250 as
## the review had it), each with the main thread's time on a CPU in it
## (/proc/self/schedstat), so a frame the box's load held is told from one
## the app's own work did.
var _long_ms: float = 250.0
var _ran_of: Dictionary = {}
var _ran_began: float = 0.0


static func _main_ran_ms() -> float:
	var stat: FileAccess = FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	if stat == null:
		return 0.0
	var fields: PackedStringArray = stat.get_line().split(" ", false)
	return fields[0].to_float() / 1e6 if fields.size() > 0 else 0.0


func _held_now() -> bool:
	for brick: BrickWorld.Brick in _standing:
		if _world.in_hand(brick.id):
			return true
	return false


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
		_watch()


func _run() -> void:
	await process_frame
	_rng.seed = 8
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sr8-sets="):
			_sets = Array(arg.trim_prefix("--sr8-sets=").split(",", false))
		elif arg.begins_with("--sr8-out="):
			_out_sets = Array(arg.trim_prefix("--sr8-out=").split(",", false))
		elif arg.begins_with("--sr8-mode="):
			_modes = arg.trim_prefix("--sr8-mode=").split(",", false)
		elif arg.begins_with("--sr8-fps="):
			_fps = int(arg.trim_prefix("--sr8-fps="))
		elif arg.begins_with("--sr8-every="):
			_every = Array(arg.trim_prefix("--sr8-every=").split(",", false)).map(
				func(word: String) -> float: return float(word))
		elif arg.begins_with("--sr8-for="):
			_for_s = float(arg.trim_prefix("--sr8-for="))
		elif arg.begins_with("--sr8-long="):
			_long_ms = float(arg.trim_prefix("--sr8-long="))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(90)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = true
	_new = _store.has_method("_paced_moment")  # callcheck: dynamic, which tree it runs on
	print("savecopy2 in this tree: %s" % str(_new))
	for name: String in _sets:
		if not SETS.has(name):
			_check("%s is a set this probe knows" % name, false)
			continue
		await _one_set(name)
	Engine.max_fps = 0
	print("")
	print("savereview8 probe: %s" % ("%d FAILED" % _failures if _failures > 0 else "0 FAIL"))
	quit(1 if _failures > 0 else 0)


func _settled(within_ms: int = 300000) -> bool:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		if not _world.is_being_laid() and _store.awaited.is_empty() and _store.written():
			await _frames(10)
			return true
	return false


func _into_making(within_ms: int = 60000) -> int:
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - began < within_ms:
		await process_frame
		_watch()
		frames += 1
		if bool(_store.get("_autosaving")):
			return frames
	return -1


func _open(name: String) -> bool:
	var placed: int = int(_main.call("_open", ProjectSettings.globalize_path(SETS[name])))
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	if placed <= 0:
		return false
	var settled: bool = await _settled()
	_standing = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not _store.scenery.has(brick.id))
	_standing.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool: return a.id < b.id)
	return settled


## The top 40 parts broken out, as autosave_bytes_probe does.
func _break_out() -> bool:
	var tops: Array = _standing.duplicate()
	tops.sort_custom(func(a: BrickWorld.Brick, b: BrickWorld.Brick) -> bool:
		return a.transform.origin.y > b.transform.origin.y \
			or a.transform.origin.y == b.transform.origin.y and a.id < b.id)
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in tops.slice(0, 40):
		ids.append(brick.id)
	_out_ids = ids
	_sections().break_out_parts(ids)
	_main.call("_on_model_edited")
	return not _world.broken_out.is_empty()


var _out_ids := PackedInt64Array()


func _sections() -> Sections:
	return (_main.get("_shell") as Node).get("sections").get("sections")


func _assemblies() -> Assemblies:
	return (_main.get("_shell") as Node).get("assemblies")


func _one_set(name: String) -> void:
	print("")
	print("%s:" % name)
	_check("%s opens and is written" % name, await _open(name))
	if _standing.is_empty():
		return
	if _modes.has("steady"):
		for every: float in _every:
			await _steady(name, "", every)
	if _modes.has("calm"):
		await _calm(name, "")
	if _modes.has("pieces"):
		await _pieces(name, "")
	if _modes.has("cost"):
		print("    %s (nothing out): cost" % name)
		await _cost(name)
	var prefix: String = ""
	if _out_sets.has(name):
		_check("%s: a section broken out" % name, _break_out())
		_check("%s: written with it out" % name, await _settled())
		prefix = "out, "
		if _modes.has("steady"):
			for every: float in _every:
				await _steady(name, prefix, every)
		if _modes.has("calm"):
			await _calm(name, prefix)
		if _modes.has("pieces"):
			await _pieces(name, prefix)
		if _modes.has("cost"):
			await _cost(name)
	if _modes.has("catchup"):
		await _catchup(name, prefix)
	if _modes.has("fresh") and not prefix.is_empty():
		_fresh = true
		await _catchup(name, prefix + "fresh copy home, ")
		_fresh = false
	if _modes.has("stress"):
		await _stress(name, prefix)
	if _modes.has("switch"):
		await _switch(name, prefix)


func _part(share: float) -> BrickWorld.Brick:
	var n: int = int(_standing.size() * fposmod(share, 1.0))
	for step: int in _standing.size():
		var brick: BrickWorld.Brick = _standing[(n + step) % _standing.size()]
		if not _out_ids.has(brick.id) and _world.get_brick(brick.id) == brick \
				and not _world.in_hand(brick.id):
			return brick
	return _standing[n]


func _paint(brick: BrickWorld.Brick) -> void:
	_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
	_main.call("_on_model_edited")


func _edited() -> void:
	_main.call("_on_model_edited")


## What is written in one go now: Save's own write without its steps, as the
## autosave writes it (savereview7_probe._one_go).
func _one_go() -> String:
	var text: String = _store.call("_with_bom", _store.call("_saving", _store.title, false, ""))
	# Its journal line first, where the build writes one (docbind).
	if _store.has_method("journal_line"):
		text = str(_store.call("journal_line", _store.title)) + text
	return _md5_of(text)


func _md5_of(text: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_MD5)
	hashing.update(text.to_utf8_buffer())
	return hashing.finish().hex_encode()


## fresh: each scene's autosave copies the model home anew over frames, as
## the first after a section is broken out does (savecopy2 keeps the copy
## for the next, ModelStore._kept_home): let go of here before its paint.
var _fresh: bool = false


func _forget_home() -> void:
	if _fresh and _store.has_method("_let_go_home"):  # callcheck: dynamic, savecopy2's tree only
		_store.call("_let_go_home")  # callcheck: dynamic, savecopy2's tree only


func _make_length(share: float) -> int:
	await _settled()
	_forget_home()
	_paint(_part(share))
	if await _into_making() < 0:
		return -1
	var frames: int = 0
	while bool(_store.get("_autosaving")) and frames < 100000:
		await process_frame
		_watch()
		frames += 1
	await _settled()
	return frames


# --- catchup ---------------------------------------------------------------

func _catchup(name: String, prefix: String) -> void:
	Engine.max_fps = 60
	var n: int = await _make_length(0.13)
	print("    %s%s: one autosave made in %d frames at 60 a second" % [prefix, name, n])
	_check("%s, %sits autosave was made" % [name, prefix], n > 0)
	if n <= 0:
		return
	var ks: Array = []
	for k: int in [1, n / 4, n / 2, (3 * n) / 4, n - 2, n - 1, n]:
		if k >= 0 and not ks.has(k):
			ks.append(k)
	var acts: Array = ["delete+undo", "paint+back", "rename", "restep"]
	if not prefix.is_empty():
		acts.append("home+out")
	var share: float = 0.2
	for act: String in acts:
		for k: int in ks:
			share += 0.031
			await _act_at(name, prefix, k, act, share)
	Engine.max_fps = 0


## A sub-model's path, or "".
func _a_unit() -> String:
	for brick: BrickWorld.Brick in _standing:
		if _world.get_brick(brick.id) == brick and not Assemblies.path_of(brick).is_empty() \
				and not _out_ids.has(brick.id):
			return Assemblies.path_of(brick)
	return ""


var _renames: int = 0


func _act_at(name: String, prefix: String, k: int, act: String, share: float) -> void:
	await _settled()
	_forget_home()
	_paint(_part(share))
	var into: int = await _into_making()
	var what: String = "%s, %s%s %d frames into the making" % [name, prefix, act, k]
	if into < 0:
		_check("%s: the autosave began" % what, false)
		return
	await _frames(k)
	var making: bool = bool(_store.get("_autosaving"))
	var target: BrickWorld.Brick = _part(share + 0.5)
	var did: bool = true
	match act:
		"delete+undo":
			did = _builder.remove_brick_id(target.id)
			_edited()
			await _frames(3)
			did = did and _builder.undo()
			_edited()
		"paint+back":
			var was: int = target.color_code
			did = _builder.paint_brick(target.id, 14 if was != 14 else 2)
			_edited()
			await _frames(3)
			# Painted back by hand, not undone: the history moves on, the
			# brick's fields are as they were copied, its stamp moved twice.
			did = did and _builder.paint_brick(target.id, was)
			_edited()
		"rename":
			var path: String = _a_unit()
			if path.is_empty():
				print("    %s: no sub-model to rename, skipped" % what)
				return
			_renames += 1
			var called: String = _assemblies().rename(path, "Sr8 %d" % _renames)
			did = called.begins_with("Sr8")
			_edited()
		"restep":
			_builder.record(AuthorSteps.move(_world, [target.id], 1, "", _store.scenery), "moved")
			_edited()
		"home+out":
			var section: String = str(_world.broken_out.keys()[0]) if not _world.broken_out.is_empty() else ""
			var back: Dictionary = _sections().put_back(section)
			_edited()
			await _frames(3)
			_sections().break_out_parts(_out_ids)
			_edited()
			did = not section.is_empty() and not _world.broken_out.is_empty()
			print("    %s: put back (%s), out again" % [what, str(back.get("words", ""))])
	var act_frame: int = _frame
	var calm: bool = await _settled()
	var final: String = FileAccess.get_md5(ModelStore.autosave())
	var model: String = _one_go()
	var after: Array = []
	for write: Array in _writes:
		if int(write[0]) > act_frame and str(write[2]) != final:
			after.append(str(write[2]).left(8))
	what += " (%s)" % ("still making" if making else "made")
	_check("%s: done" % what, did)
	_check("%s: settles" % what, calm)
	_check("%s: the autosave is the model as it is (%s)" % [what, final.left(8)], final == model)
	_check("%s: no other file written after it %s" % [what, str(after)], after.is_empty())


# --- steady ----------------------------------------------------------------

func _steady(name: String, prefix: String, every: float) -> void:
	Engine.max_fps = _fps
	await _settled()
	_writes.clear()
	_long.clear()
	var began: int = Time.get_ticks_msec()
	var next_at: int = began
	var share: float = 0.07
	var edits: Array = []
	var seen_writes: int = 0
	var unsaved_from: int = 0
	var worst_age: int = 0
	var one_go: int = 0
	var one_go_held: int = 0
	var one_go_ms: Array = []
	var last_ms: float = float(_store.get("last_write_ms"))
	var acted_at: int = -10
	var lift_at: int = 0
	var drop_at: int = 0
	var held: int = 0
	var lifts: int = 0
	var lifted_before: int = 0
	var held_before: int = 0
	_recording = true
	_frame_began = 0
	while Time.get_ticks_msec() - began < int(_for_s * 1000.0):
		var now: int = Time.get_ticks_msec()
		if now >= next_at:
			if held != 0:
				_builder.put_hand_back()
				held = 0
			share += 0.0137
			_paint(_part(share))
			acted_at = _frame
			edits.append(now)
			if unsaved_from == 0:
				unsaved_from = now
			next_at += int(every * 1000.0)
			lift_at = now + 1000
			drop_at = now + 2500
		elif held == 0 and lift_at > 0 and now >= lift_at and now < drop_at:
			var part: BrickWorld.Brick = _part(share + 0.33)
			if _builder.lift_brick(part.id):
				held = part.id
				lifts += 1
			lift_at = 0
		elif held != 0 and now >= drop_at:
			_builder.put_hand_back()
			held = 0
		var holding: bool = held != 0
		var did: String = "paint" if acted_at == _frame else ""
		if did.is_empty() and lifts > lifted_before:
			did = "lift"
		elif did.is_empty() and held_before != 0 and held == 0:
			did = "put back"
		lifted_before = lifts
		held_before = held
		var making_before: bool = _store.get("_autosaving") == true
		var long_before: int = _long.size()
		await process_frame
		_watch()
		var ms_now: float = float(_store.get("last_write_ms"))
		var went_one_go: bool = _new and ms_now != last_ms
		if went_one_go:
			last_ms = ms_now
			one_go += 1
			one_go_ms.append(snappedf(ms_now, 1.0))
			if holding:
				one_go_held += 1
		if _long.size() > long_before:
			var cause: String = "one-go write" if went_one_go else did
			if cause.is_empty():
				cause = "paced write" if _writes.size() > seen_writes else ("making" if making_before else "other")
			_long.back().append(cause)
		if _writes.size() > seen_writes:
			seen_writes = _writes.size()
			unsaved_from = 0 if acted_at < _frame - 1 else int(edits.back())
		if unsaved_from > 0:
			worst_age = maxi(worst_age, Time.get_ticks_msec() - unsaved_from)
	_recording = false
	if held != 0:
		_builder.put_hand_back()
	var over_500: int = 0
	var over_1000: int = 0
	var held_500: int = 0
	var longest: float = 0.0
	for entry: Array in _long:
		var ms: float = entry[0]
		longest = maxf(longest, ms)
		if ms > 500.0:
			over_500 += 1
			if bool(entry[1]):
				held_500 += 1
		if ms > 1000.0:
			over_1000 += 1
	print("    %s%s at %d a second, a paint every %.1f s for %.0f s: %d paints, %d autosaves written, oldest paint not in it at its worst %.1f s"
		% [prefix, name, _fps, every, _for_s, edits.size(), _writes.size(), worst_age / 1000.0])
	print("      frames over %d ms %d, over 500 ms %d (%d with a part in hand), over 1 s %d, longest %.0f ms; %d parts held"
		% [int(_long_ms), _long.size(), over_500, held_500, over_1000, longest, lifts])
	if _new:
		print("      written in one go (the 12 s bound): %d, %d with a part in hand; their writes %s ms"
			% [one_go, one_go_held, str(one_go_ms)])
	print("      frames over 500 ms by what they held: %s" % _by_cause(500.0))
	print("      frames over 250 ms by what they held: %s" % _by_cause(250.0))
	if _long_ms < 250.0:
		print("      frames over %d ms by what they held, the clock's ms/the main thread's CPU ms: %s"
			% [int(_long_ms), _by_cause(_long_ms, true)])
	await _settled()
	_check("%s, %ssteady every %.1f s: the autosave is the model once it settles" % [name, prefix, every],
		FileAccess.get_md5(ModelStore.autosave()) == _one_go())
	Engine.max_fps = 0


## The long frames over `over` ms by their cause: { cause: [count, ms...] }.
func _by_cause(over: float, with_ran: bool = false) -> String:
	var by: Dictionary = {}
	for entry: Array in _long:
		if float(entry[0]) <= over:
			continue
		var cause: String = str(entry[3]) if entry.size() > 3 else "?"
		if not by.has(cause):
			by[cause] = []
		if with_ran:
			by[cause].append("%d/%d" % [roundi(float(entry[0])), roundi(float(_ran_of.get(entry[2], -1.0)))])
		else:
			by[cause].append(roundi(float(entry[0])))
	var parts: Array = []
	for cause: String in by:
		parts.append("%s %d %s" % [cause, by[cause].size(), str(by[cause])])
	return "; ".join(parts) if not parts.is_empty() else "none"


# --- calm ------------------------------------------------------------------

## One paint, then nothing until its autosave is written: the frames that
## autosave costs, on either tree, five times over.
func _calm(name: String, prefix: String) -> void:
	Engine.max_fps = _fps
	var longest: Array = []
	var over: Array = []
	for n: int in 5:
		await _settled()
		_writes.clear()
		_long.clear()
		_paint(_part(0.11 + 0.07 * n))
		_recording = true
		_frame_began = 0
		var began: int = Time.get_ticks_msec()
		while _writes.is_empty() and Time.get_ticks_msec() - began < 30000:
			await process_frame
			_watch()
		_recording = false
		var most: float = 0.0
		var count: int = 0
		for entry: Array in _long:
			most = maxf(most, float(entry[0]))
			if float(entry[0]) > 500.0:
				count += 1
		longest.append(roundi(most))
		over.append(count)
	print("    %s%s at %d a second, one paint then calm, five times: longest frame %s ms, frames over 500 ms %s"
		% [prefix, name, _fps, str(longest), str(over)])
	Engine.max_fps = 0


# --- pieces ----------------------------------------------------------------

## The text writer's pieces that no pace splits (ModelStore._text_into), each
## timed five times on the model as it stands: which is the frame of over a
## second that every autosave of Orthanc holds (calm), and every remake.
func _pieces(name: String, prefix: String) -> void:
	await _settled()
	var model: BrickWorld = _world if _world.broken_out.is_empty() else _world.copy_at_home()
	var scenery: Dictionary = _store.scenery
	var took: Dictionary = {"any": [], "numbers_for_file": [], "_in_file_order": [], "to_text whole": []}
	for n: int in 5:
		var t: int = Time.get_ticks_usec()
		var authored: bool = AuthorSteps.any(model, scenery)
		took["any"].append(roundi((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		var numbers: Dictionary = AuthorSteps.numbers_for_file(model, _world.library, scenery, false) \
			if authored else {"bricks": {}}
		took["numbers_for_file"].append(roundi((Time.get_ticks_usec() - t) / 1000.0))
		var placements: Array = []
		for brick: BrickWorld.Brick in model.bricks():
			var placement := LdrModel.Placement.new(brick.part_id, brick.color_code,
				brick.transform, int((numbers["bricks"] as Dictionary).get(brick.id, 0)))
			placement.unit = Assemblies.path_of(brick)
			placements.append(placement)
		t = Time.get_ticks_usec()
		ModelStore._in_file_order(placements)
		took["_in_file_order"].append(roundi((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		_store.to_text(_store.title)
		took["to_text whole"].append(roundi((Time.get_ticks_usec() - t) / 1000.0))
		await _frames(2)
	print("    %s%s: authored %s; one-go pieces (ms, five times): %s"
		% [prefix, name, str(AuthorSteps.any(model, scenery)), str(took)])
	if model != _world:
		model.free()


# --- cost ------------------------------------------------------------------

func _cost(name: String) -> void:
	await _settled()
	var whole: Array = []
	var one: Array = []
	var all: Array = []
	for _n: int in 9:
		var began: int = Time.get_ticks_usec()
		var copy: BrickWorld = _world.copy_at_home()
		whole.append((Time.get_ticks_usec() - began) / 1000.0)
		if _world.has_method("catch_up"):  # callcheck: dynamic, savecopy2's tree only
			var part: BrickWorld.Brick = _part(_rng.randf())
			_builder.paint_brick(part.id, 4 if part.color_code != 4 else 1)
			began = Time.get_ticks_usec()
			_world.call("catch_up", copy, true)  # callcheck: dynamic, savecopy2's tree only
			one.append((Time.get_ticks_usec() - began) / 1000.0)
			_builder.undo()
			# Every part hidden and shown again, as the steps bar walks the
			# model: nothing in it changed, every stamp moved.
			for brick: BrickWorld.Brick in _world.bricks():
				brick.hidden = not brick.hidden
			for brick: BrickWorld.Brick in _world.bricks():
				brick.hidden = not brick.hidden
			began = Time.get_ticks_usec()
			_world.call("catch_up", copy, true)  # callcheck: dynamic, savecopy2's tree only
			all.append((Time.get_ticks_usec() - began) / 1000.0)
		WorkerTasks.let_go([copy])
		await _frames(3)
	print("    %s%s: copy home in one go (pre261's autosave frame) %s ms" % [
		"out, " if not _world.broken_out.is_empty() else "", name, _ms_of(whole)])
	if not one.is_empty():
		print("      catch-up after one paint %s ms; after every part hidden and shown %s ms" % [
			_ms_of(one), _ms_of(all)])
	_edited()
	await _settled()


func _ms_of(values: Array) -> String:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return "median %.1f, max %.1f (%s)" % [sorted[sorted.size() / 2], sorted.back(),
		", ".join(values.map(func(v: float) -> String: return "%.1f" % v))]


# --- stress ----------------------------------------------------------------

func _stress(name: String, prefix: String) -> void:
	Engine.max_fps = 60
	await _settled()
	var began: int = Time.get_ticks_msec()
	var counts: Dictionary = {}
	var next_at: int = 0
	var share: float = 0.4
	var errors_before: int = BrickWorld.round_the_hand
	while Time.get_ticks_msec() - began < 60000:
		await process_frame
		_watch()
		if _frame < next_at:
			continue
		next_at = _frame + _rng.randi_range(1, 40)
		var roll: int = _rng.randi_range(0, 9)
		var act: String = ""
		if roll <= 2:
			share += 0.017
			_paint(_part(share))
			act = "paint"
		elif roll == 3:
			_builder.undo()
			_edited()
			act = "undo"
		elif roll == 4:
			_builder.redo()
			_edited()
			act = "redo"
		elif roll == 5 and not prefix.is_empty():
			if _world.broken_out.is_empty():
				_sections().break_out_parts(_out_ids)
			else:
				_sections().put_back(str(_world.broken_out.keys()[0]))
			_edited()
			act = "section"
		elif roll == 6:
			_store.write_now()
			act = "write_now"
		elif roll == 7:
			# Left to run over frames beside the autosave (a set-aside's text).
			_store.call("_model_text", true)
			act = "set-aside text"
		elif roll == 8:
			_store.call("text_for_rules")
			act = "text_for_rules"
		else:
			share += 0.017
			var part: BrickWorld.Brick = _part(share)
			_builder.remove_brick_id(part.id)
			_edited()
			act = "delete"
		counts[act] = int(counts.get(act, 0)) + 1
	if not prefix.is_empty() and _world.broken_out.is_empty():
		_sections().break_out_parts(_out_ids)
		_edited()
	var calm: bool = await _settled()
	await _frames(60)
	print("    %s%s: 60 s of %s" % [prefix, name, str(counts)])
	_check("%s, %sstress: still running, settles" % [name, prefix], calm)
	_check("%s, %sstress: the autosave is the model once it settles" % [name, prefix],
		FileAccess.get_md5(ModelStore.autosave()) == _one_go())
	_check("%s, %sstress: nothing went round the hand" % [name, prefix],
		BrickWorld.round_the_hand == errors_before)
	Engine.max_fps = 0


# --- switch ----------------------------------------------------------------

func _switch(name: String, prefix: String) -> void:
	Engine.max_fps = 60
	var n: int = await _make_length(0.29)
	var other: String = "10176-1"
	for k: int in [1, n / 2, n - 1]:
		await _settled()
		_paint(_part(0.31 + k * 0.01))
		if await _into_making() < 0:
			_check("%s, %sswitch %d frames in: the autosave began" % [name, prefix, k], false)
			continue
		await _frames(maxi(k, 0))
		var making: bool = bool(_store.get("_autosaving"))
		var before: String = _one_go()
		var act_frame: int = _frame
		var opened: bool = await _open(other)
		var final: String = FileAccess.get_md5(ModelStore.autosave())
		var model: String = _one_go()
		var stale: Array = []
		for write: Array in _writes:
			if int(write[0]) > act_frame and str(write[2]) == before:
				stale.append(str(write[2]).left(8))
		var what: String = "%s, %s%s opened %d frames into the making (%s)" % [name, prefix, other, k,
			"still making" if making else "made"]
		_check("%s: opened" % what, opened)
		_check("%s: the autosave is the model opened" % what, final == model)
		_check("%s: no file of the model before written after %s" % [what, str(stale)], stale.is_empty())
		# Back to the set for the next.
		await _open(name)
		if not prefix.is_empty():
			_break_out()
			await _settled()
	Engine.max_fps = 0
