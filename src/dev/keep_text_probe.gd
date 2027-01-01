## A step edit never costs a file its own text (keeptext), but where live's
## write did: since keeptext5 a save of someone else's file is a patch of
## it, or, where a patch cannot say the edit, what live writes, and the
## checks below of what only a patch keeps say "live" there and do not
## fail (an unedited save and an undone one are the file all the same).
##
##   godot --headless --path . --script src/dev/keep_text_probe.gd
##
## A model opened from someone else's file keeps the file (SourceFile), so
## a save writes back what nobody changed byte for byte: the author's name,
## the licence, the history, comments, LDCad's meta. Where SourceFile.write
## could not say a change in the file as it was, the model was written
## whole, and all of that went but the header and the parts. The first step
## edit of a model with no steps of its own gave it steps it could only say
## whole, and since stepskeep its copies built in its steps
## (AuthorSteps.IN_PARENT) could only be said whole too.
##
## Here real files with text of their own, each opened, given one step edit
## by the timeline's Shift-] and the same over MCP (edit_steps next), and
## saved as Save saves it:
## - 6780-1 from the LDraw model repository: its author, licence, history
##   and comments, stepped by its author;
## - 7140-1 as its author stepped it, four copies of its rear engines;
## - 10016-1, which has no steps of its own, two copies of its wheels;
## - 7755-1, no steps of its own, and four lines its notes say are mended;
## - 6650-1, LDCad's rope with its path, skin and generated lines;
## - 31037-1's helicopter, no steps of its own, an LDCad rope and two lights;
## - the castle (models/castle.ldr), the app's own, its copies built in its
##   steps after the edit, and a comment of its own: the app writes its own
##   files whole on every save, so of it every line of its own text, its
##   description, is kept, anywhere;
## - the castle as someone else's file with no steps of its own: its first
##   step edit builds its ten sub-models in the castle's steps.
## Each saved file has every line of the file the edit did not touch, byte
## for byte, in its section, and opens again to the same parts, steps and
## tree. Undone, the save is the file again; redone, the edit's; the
## autosave keeps it; the file saved and opened again saves to itself; and
## the reopened file given another step edit keeps its text too.
##
## And the edits a person makes to a model's sub-models (keeptext2), each on
## each file, in the order a person meets them: a sub-model renamed by its
## dialog, a copy duplicated and put down, a copy made unique, a part added
## (in the second copy of a sub-model placed more than once, where there is
## one, else in its smallest sub-model), a
## copy taken off, a part taken out of one copy (the others follow), and a
## sub-assembly made of parts; and a part of a copy placed mirrored moved
## (until keeptext4 written whole). Each saved, undone and opened again: the
## lines of the file's own text lost, but those the edit itself changes (a
## sub-model's title, the line placing a copy taken off or made unique, a
## part taken out) and those it moves (the parts of a sub-assembly made,
## into its section). Until keeptext2 each wrote the file whole. Also a file
## of its own (src/dev/fixtures/keep_text_notes.mpd) with a comment between
## every part, LDCad's and MLCad's meta, two copies of a wing and a fin
## placed mirrored.
##
## And after every edit, save, reopen and undo, the model the saved file
## opens as has every part of the model before the edit, in place and in
## colour, the parts the app cannot show among them (not in the library, a
## hose's skin), plus the edit's own change and nothing else: counted
## lines could not see a part whose line stayed in the file placed by
## nothing (keeptext3). A line that says what the next is (LDCad's and
## MLCad's groups, MLCad's hidden part, BFC INVERTNEXT) is still right above
## the line it said it of; a file in CRLF is in CRLF still; its header and
## the lines before its first FILE line are where they were. Each of the
## review's findings is a file here (src/dev/fixtures/kt_*): one with a
## part no library has, a header line again in its body, a sub-model of one
## part with notes, tabs, lines before the first FILE line, CRLF, and every
## kind of line that says what the next is (kt_runs.mpd).
##
## And the lines the app keeps of its own (its floor, hidden colours,
## cut-away, motions, pins, the link it is shared at, the sets in its bin, a
## picture to trace, the set it is), each written into the CRLF file by its writer, then all of them,
## opened, saved and opened again: every line in CRLF and each read again
## (SourceFile.lines_put; each writer had put its line in with "\n" alone).
##
## And every pair of another program's lines (LPub's, LSynth's, LeoCAD's,
## MLCad's, TEXMAP's: kt4review's analyze.py) opens and closes in every save
## here as it did in the file, with no END before its BEGIN; and over
## kt4review's 26 files of the LDraw model repository, each saved unedited
## is the file byte for byte, and a part between a pair's lines given a step
## edit and then taken off is written with its pairs whole, as a patch or
## as live writes it, never refused (keeptext4: a delete took a GROUP's
## BEGIN and left its END, a step edit put LSynth's END before its BEGIN,
## and a save its read-back refused lost the work; keeptext5).
##
##   KEEP_TEXT_ONLY=7140,6650   those files;  KEEP_TEXT_EDITS=rename,copy   those edits
##   KEEP_TEXT_ONLY=pairs       only the 26 files' pass
##   KEEP_TEXT_STEPS=0     no step edits, only the edits above
##
## The two castles with no steps of their own ([constant STEPLESS]) run in
## keep_text_castle_probe, which is this probe with them alone: each edit of
## theirs works out the castle's whole plan, and with them the probe took
## 637 s calm, which the nightly's 1,200 s cut at its load (nightreds).
## KEEP_TEXT_ONLY names any model, either probe.
extends SceneTree

const MODELS: Array = [
	["6780-1 (author, licence, history, comments)", "res://vendor/omr/files/6780-1.mpd"],
	["7140-1 as its author stepped it", "res://vendor/omr/files/7140-1.mpd"],
	["10016-1, no steps of its own", "res://vendor/omr/files/10016-1.mpd"],
	["7755-1, no steps of its own, a correction noted", "res://vendor/omr/files/7755-1.mpd"],
	["6650-1, LDCad's rope", "res://vendor/omr/files/6650-1.mpd"],
	["31037-1's helicopter, no steps, LDCad's rope", "res://vendor/omr/files/31037-1_Helicopter.mpd"],
	["the castle", "res://models/castle.ldr"],
	["the castle as another's file with no steps", "res://models/castle.ldr", "another's"],
	["notes between every part (a file of the probe's own)", "res://src/dev/fixtures/keep_text_notes.mpd"],
	# The review's (ktreview), each a file that lost a part or a line once.
	["the castle with a part no library has, no steps", "res://src/dev/fixtures/kt_castle_unshown.ldr"],
	["a cabin with a part no library has", "res://src/dev/fixtures/kt_unshown.mpd"],
	["a header line again in the body", "res://src/dev/fixtures/kt_hdrdup.mpd"],
	["a one-part mirrored sub-model with notes", "res://src/dev/fixtures/kt_onepart.mpd"],
	["tabs between the fields", "res://src/dev/fixtures/kt_tabs.mpd"],
	["lines before the first FILE", "res://src/dev/fixtures/kt_lead.mpd"],
	["CRLF line endings", "res://src/dev/fixtures/kt_crlf.mpd"],
	["lines that say what the next is, no steps", "res://src/dev/fixtures/kt_runs.mpd"],
	["names in another case, Unicode", "res://src/dev/fixtures/kt_names.mpd"],
	["no NOFILE, no last line break", "res://src/dev/fixtures/kt_nonl.mpd"],
	# kt3review's (keeptext4), each a file a save lost lines of once.
	["the castle as another's file", "res://models/castle.ldr", "foreign"],
	["the castle with a copy placed mirrored", "res://models/castle.ldr", "mirror"],
	["a sub-model titled by its Author line", "res://src/dev/fixtures/kt3r_title_author.mpd"],
	["a sub-model nothing places, a picture", "res://src/dev/fixtures/kt3r_whole.mpd"],
	["an empty step with a ROTSTEP", "res://src/dev/fixtures/kt3r_emptystep.ldr"],
	["an empty step with a note", "res://src/dev/fixtures/kt3r_emptystep2.ldr"],
	["LeoCAD's and Studio's lines", "res://src/dev/fixtures/kt3r_leocad.ldr"],
	["a sub-model with notes and old numbers", "res://src/dev/fixtures/kt3r_ungroup.mpd"],
	["the only copy holding an unshown part", "res://src/dev/fixtures/kt3r_unshown_copy.mpd"],
	["two sections of one name", "res://src/dev/fixtures/kt3r_dupfile.mpd"],
	["a part after NOFILE", "res://src/dev/fixtures/kt3r_afternofile.mpd"],
]

## The models of [constant MODELS] keep_text_castle_probe runs, and this
## one does not ([member _stepless_only]).
const STEPLESS: Array = ["the castle as another's file with no steps",
	"the castle with a part no library has, no steps"]

## The edits to a model's sub-models, in the order a person meets them.
const EDITS: Array = ["rename", "copy", "make unique", "add a part", "take off a copy",
	"take a part out of one copy", "make a sub-assembly", "move a part of a mirrored copy",
	"move a copy", "ungroup", "delete a part", "take off the only copy"]

const CRLF_FILE := "res://src/dev/fixtures/kt_crlf.mpd"
## The lines the app keeps of its own in a model's text, each by its writer.
const META_KINDS: Array = ["floor", "hidden colours", "cut-away", "motions", "pins",
	"shared link", "sets in its bin", "picture to trace", "set"]
const HIDDEN := {"mode": "sections", "groups": [{"label": "Base", "colour": 4, "also": [],
	"sections": ["notes.ldr"]}]}
const CUT := {"shape": "box", "from": [-80, -100, -40], "to": [0, 10, 40], "ghosts": false}
const MOTION := ['0 !BRICKWORKS MOTION "Turn the brick" AFTER "" SECONDS 2',
	'0 !BRICKWORKS MOTION_TRACK "Turn the brick" 1 TURN AT 0 JOINT PART 3004 14 0 -48 0',
	'0 !BRICKWORKS MOTION_KEY "Turn the brick" 1 0 0 EASE',
	'0 !BRICKWORKS MOTION_KEY "Turn the brick" 1 2 90 EASE',
	'0 !BRICKWORKS MOTION_CAMERA "Turn the brick" 0 AT 0 -24 0 TURN -35 TILT 26 AWAY 640 FOV 30 LINEAR',
	'0 !BRICKWORKS MOTION_CAMERA "Turn the brick" 2 AT 0 -24 0 TURN 325 TILT 26 AWAY 640 FOV 30 LINEAR']
const SHARE := "kt3CrLfAbc"
## Another program's lines that open and close, by the line that opens and
## the line that closes: kt4review's analyze.py PAIRS, as written there.
const PAIRS: Array = [
	["^0 !LEOCAD GROUP BEGIN", "^0 !LEOCAD GROUP END"],
	["^0 !LPUB PLI BEGIN", "^0 !LPUB PLI END"],
	["^0 !LPUB MULTI_STEP BEGIN", "^0 !LPUB MULTI_STEP END"],
	["^0 !LPUB CALLOUT BEGIN", "^0 !LPUB CALLOUT END"],
	["^0 MLCAD SKIP_BEGIN", "^0 MLCAD SKIP_END"],
	["^0 !TEXMAP START", "^0 !TEXMAP END"],
	["^0 BUFEXCHG \\w+ STORE", "^0 BUFEXCHG \\w+ RETRIEVE"],
	["^0 SYNTH BEGIN", "^0 SYNTH END"],
	["^0 SYNTH SYNTHESIZED BEGIN", "^0 SYNTH SYNTHESIZED END"],
	["^0 !LPUB PART BEGIN", "^0 !LPUB PART END"],
]
## kt4review's 26 files of the LDraw model repository (its sweep1), LPub's,
## LSynth's, MLCad's and LeoCAD's pairs among them: each saved unedited, and
## given a step edit and a delete of a part between a pair's two lines.
const OMR_FILES: Array = ["1775-1", "21113-1", "30572-1", "31040-1_Dune-Buggy", "358-1",
	"4309-1", "4348-1_Space-Ship", "5540-1_Plane", "6054-1", "6450-1", "6480-1", "6511-1",
	"6521-1", "6631-1", "6747-1_Chopper", "6799-1_Carriage", "6923-1", "6973-1", "7140-1",
	"8028-1", "8062-1_Smale-Vehicle", "8121-1", "8156-1", "8257-1", "8281-1", "8644-1"]

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _library: PartLibrary
var _shell: Shell
var _socket: CommandSocket
var _rpc_id: int = 0
var _saves: int = 0
## Whether this run takes the castles with no steps alone
## (keep_text_castle_probe), or every model but them and the passes after.
var _stepless_only: bool = false
## While [method _do] picks what to edit, the model's plan, worked out once
## ([method _plan]), and whether it is kept.
var _one_plan: bool = false
var _plan_kept: Array = []
## What each file lost, for the summary: name -> [lines lost in its section,
## lines lost from the whole file, whole?].
var _summary: Array = []
## How many copies the file placed whole the step edit built in their
## parent's steps: the lines placing them are the edit's.
var _built_in: int = 0
## Each edit's lines lost, for the summary: [file, edit, lost saved, lost
## saved again, lost undone, "whole"/"into the file"].
var _edit_summary: Array = []
## Each file's row of the table: what it is called, and each edit's ok,
## FAIL or -- (not made: the file has nothing it applies to).
var _row: String = ""
var _matrix: Dictionary = {}
var _rows: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	if not ok and _live_flow:
		print("  live  %s" % what)
		return false
	return _hard(what, ok)


## A check that holds whichever way the save was written: an unedited save
## and an undone one are the file, byte for byte.
func _hard(what: String, ok: bool) -> bool:
	if not ok and _own_flow:
		print("  live  %s" % what)
		return false
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


## keeptext5: a save of someone else's file is a patch of it or what live
## writes (ModelStore.last_whole says which, and why). Once a save of the
## flow is live's, a check of what only a patch keeps says "live" and does
## not fail: live's write is live's, never worse than live.
var _live_flow: bool = false
## The flow's file is the app's own (0 Author: Brickworks): live writes it
## whole on every save, its own header too (keeptext kept that header and
## was taken out, never live), so no check of its text fails.
var _own_flow: bool = false


## Whether the save just made was written as live writes it, said once.
func _is_live() -> bool:
	var whole: String = str(_store.get("last_whole"))
	if whole.is_empty() or _store.call("_live_source") == null:
		return _live_flow
	print("  (written as live writes it: %s)" % whole)
	return true


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_library = _main.get("_library")
	_shell = _main.get("_shell")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	var only: String = OS.get_environment("KEEP_TEXT_ONLY")
	var steps: bool = OS.get_environment("KEEP_TEXT_STEPS") != "0"
	var edits: Array = EDITS if OS.get_environment("KEEP_TEXT_EDITS").is_empty() \
		else Array(OS.get_environment("KEEP_TEXT_EDITS").split(","))
	for model: Array in MODELS:
		var wanted: bool = only.is_empty() and STEPLESS.has(model[0]) == _stepless_only
		for word: String in only.split(",", false):
			wanted = wanted or str(model[1]).contains(word) or str(model[0]).contains(word)
		if wanted:
			var made: String = str(model[2]) if model.size() > 2 else ""
			if steps:
				await _model(str(model[0]), str(model[1]), made)
			await _edits(str(model[0]), str(model[1]), made, edits)
	var rest: bool = only.is_empty() and not _stepless_only
	if rest or only.contains("crlf") or only.contains("metas"):
		await _metas_crlf()
	if rest or only.contains("pairs"):
		await _omr_pairs()
	if rest or only.contains("stepops"):
		await _step_ops()
	if not OS.get_environment("KEEP_TEXT_OPEN").is_empty():
		await _saved_elsewhere(OS.get_environment("KEEP_TEXT_OPEN"))
	print("\nlines lost by one step edit and a save:")
	for row: Array in _summary:
		print("  %-48s %4d in its section, %4d from the file, saved %s" % row)
	print("\nlines of the file's own text lost by each edit: saved (in its section, "
		+ "anywhere), saved again once opened, undone")
	for row: Array in _edit_summary:
		print("  %-36s %-28s %4d %4d %4d %4d  %s" % row)
	print("\neach file and edit: saved, opened again, undone and saved again, every untouched "
		+ "line in order and the file never written whole (ok), or not (FAIL); -- not made")
	var columns: Array = ["step edit"] + edits
	print("  %-44s %s" % ["", " ".join(columns.map(func(edit: String) -> String:
		return _abbreviation(edit)))])
	for row: String in _rows:
		var marks: Dictionary = _matrix[row]
		print("  %-44s %s" % [row.left(44), " ".join(columns.map(func(edit: String) -> String:
			return str(marks.get(edit, "")).rpad(_abbreviation(edit).length())))])
	if _failures == 0:
		print("keep_text probe: all checks passed")
	else:
		print("keep_text probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _model(name: String, path: String, made: String = "") -> void:
	print("\n%s" % name)
	var failed: int = _failures
	await _step_edit(name, path, made)
	_mark(name, "step edit", "ok" if _failures == failed else "FAIL")


func _step_edit(name: String, path: String, made: String = "") -> void:
	var text: String = _made(FileAccess.get_file_as_string(path), made)
	var anothers: bool = made == "another's"
	_live_flow = false
	_own_flow = _app_own(text)
	if not _check("%s read (%d lines)" % [path, text.split("\n").size()], not text.is_empty()):
		return
	await _open(text, name)
	# Every part the file opens as, the parts the app cannot show among them:
	# a step edit changes none of them.
	var parts: Array = _parts_of(text)
	var part: int = _chosen()
	if not _check("opened, %d parts (%d of the file's %d the app cannot show); #%d (%s in %s) "
			% [_world.brick_count(), _unshown_count(parts), parts.size(), part,
				_world.get_brick(part).part_id if part > 0 else "-", _path_of(part)]
			+ "to go to the next step", part > 0):
		return
	var depth: int = _builder.history_depth()
	var touched: Array = _lines_of_parts(text, [part])
	var stepped: bool = _has_steps(text)
	var by_menu: String = _shell.change_steps("next", [part], _step_holding(part))
	await _frames(4)
	var whole: bool = _store.call("_source_text", name) == null
	var foreign: bool = _store.get("_source") != null
	var edited: Dictionary = _state()
	var parented: int = _world.unit_steps.values().filter(func(step: int) -> bool:
		return step == AuthorSteps.IN_PARENT).size()
	_saves += 1
	var file_name: String = "keep text %d" % _saves
	_check("Shift-] on #%d (\"%s\"): %d copies built in the steps of the one placing them; "
		% [part, by_menu.get_slice("\n", 0).left(100), parented] + "saved as \"%s\"" % file_name,
		_builder.history_depth() > depth and _store.save_as(file_name)
		and (not anothers or parented >= 9))
	var saved: String = FileAccess.get_file_as_string(ModelStore.saved_path(file_name))
	_live_flow = _is_live()
	# The lines placing the copies the edit built in their parent's steps
	# are the edit's: those copies are their parts there now.
	_built_in = 0 if _app_own(text) else parented
	var lost: Array = _text_lost(text, saved)
	var anywhere: Array = _text_lost(text, saved, false)
	_summary.append([name, lost.size(), anywhere.size(), "whole" if whole
		else "into the file"])
	_check("...saved %s: %d lines of the file lost or changed in their section, %d from the file "
		% ["whole" if whole else "into the file it was opened from", lost.size(), anywhere.size()]
		+ "(and %d placing copies now built in their parent's steps)%s"
		% [_lost(text, saved).size() - lost.size(), _first(lost)], lost.is_empty())
	_same_parts("...saved", parts, saved)
	_shape_kept("...saved", text, saved)
	if foreign:
		_check("...written into the file, never whole", not whole)
		# A first step edit of a file with no steps gives every part its
		# step: the lines go in their order.
		if stepped:
			_in_order("...", text, saved, [], touched)
	await _reopened("...opened again", saved, name, edited)
	await _open(text, name)
	part = _chosen()

	# Undone, redone, and the same over MCP.
	var depth_now: int = _builder.history_depth()
	var said: String = await _say("edit_steps", {"op": "next", "bricks": [part]})
	await _frames(4)
	var by_mcp: String = _store.to_text(name, true)
	_check("edit_steps next on #%d (\"%s\"): saved, %d lines lost" % [part,
		said.get_slice("\n", 0).left(100), _text_lost(text, by_mcp).size()],
		_builder.history_depth() > depth_now and _text_lost(text, by_mcp).is_empty())
	_check("...the same file as by Shift-]", _same_file(by_mcp, saved))
	_same_parts("...by MCP", parts, by_mcp)
	# The autosave, as the app writes it a few seconds after the edit.
	await _store._autosave_paced()
	var autosaved: String = FileAccess.get_file_as_string(ModelStore.autosave()) \
		if FileAccess.file_exists(ModelStore.autosave()) else ""
	_check("...autosaved: %d lines lost%s" % [_text_lost(text, autosaved).size(),
		_first(_text_lost(text, autosaved))], not autosaved.is_empty()
		and _text_lost(text, autosaved).is_empty())
	_same_parts("...autosaved", parts, autosaved)
	await _back_to(depth_now)
	var undone: String = _store.to_text(name, true)
	var back: Array = _lost(text, undone)
	var extra: Array = _lost(undone, text)
	_hard("...undone: %d lines lost, %d not the file's%s" % [back.size(), extra.size(),
		_first(back + extra)], back.is_empty() and extra.is_empty())
	_same_parts("...undone", parts, undone)
	_builder.redo()
	await _frames(4)
	var redone: String = _store.to_text(name, true)
	_check("...redone: the edit's file again", _same_file(redone, by_mcp))

	# The saved file, opened again: it saves to itself, and keeps its text
	# through another step edit.
	await _open(saved, name)
	var again: String = _store.to_text(name, true)
	_check("...the saved file opened again saves to itself: %d lines lost, %d new" % [
		_lost(saved, again).size(), _lost(again, saved).size()],
		_lost(saved, again).is_empty() and _lost(again, saved).is_empty())
	_same_parts("...saved again", parts, again)
	var next: int = _chosen()
	if next > 0:
		var said_again: String = _shell.change_steps("next", [next], _step_holding(next))
		await _frames(4)
		var second: String = _store.to_text(name, true)
		var second_lost: Array = _text_lost(text, second)
		_check("...and given another step edit (\"%s\"): %d lines of the first file lost%s" % [
			said_again.get_slice("\n", 0).left(80), second_lost.size(), _first(second_lost)],
			second_lost.is_empty())
		_same_parts("...after another step edit", parts, second)
		_shape_kept("...after another step edit", text, second)
		var state: Dictionary = _state()
		await _reopened("...that opened again", second, name, state)


## [param text] made as [param made] says: "another's", the app's own file
## as someone else's with no steps of its own; "foreign", as someone else's,
## stepped; "mirror", that with a sub-model of its own placed mirrored
## (kt3review's castle_mirror).
static func _made(text: String, made: String) -> String:
	match made:
		"another's":
			return _as_anothers(text)
		"foreign", "mirror":
			text = text.replace("0 Author: Brickworks", "0 Author: A. Builder [abuilder]")
			if made == "mirror":
				text = text.replace("1 16 0 -8 0 1 0 0 0 1 0 0 0 1 gatehouse.ldr\n",
					"1 16 0 -8 0 1 0 0 0 1 0 0 0 1 gatehouse.ldr\n"
					+ "1 16 0 -400 0 -1 0 0 0 1 0 0 0 1 mirror_fin.ldr\n")
				text = text.trim_suffix("\n") + "\n0 NOFILE\n0 FILE mirror_fin.ldr\n0 Mirror Fin\n" \
					+ "0 Name: mirror_fin.ldr\n0 Author: A. Builder [abuilder]\n" \
					+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3710.dat\n" \
					+ "1 4 -20 -8 0 1 0 0 0 1 0 0 0 1 3023.dat\n0 NOFILE\n"
	return text


## [param text], the app's own file, as someone else's with no steps of its
## own: its first step edit builds its copies in the model's steps.
static func _as_anothers(text: String) -> String:
	var kept := PackedStringArray()
	for line: String in text.split("\n"):
		var words: String = line.strip_edges().to_upper()
		if words == "0 STEP" or words.begins_with("0 ROTSTEP"):
			continue
		kept.append("0 Author: A. Builder [abuilder]" if line.strip_edges() == "0 Author: Brickworks"
			else line)
	return "\n".join(kept)


## [param saved] opened again: the same parts, steps and tree as [param was].
## [param loose]: a part or copy put in no step (pasted) may come back in
## the step a save put it in.
func _reopened(what: String, saved: String, name: String, was: Dictionary,
		loose: bool = false) -> void:
	await _open(saved, name)
	var now: Dictionary = _state()
	var parts: Array = _unlike(was["parts"], now["parts"], loose)
	var units: Array = _unlike_dict(was["units"], now["units"], loose)
	_check("%s: %d of %d parts not where they were, in another step or copy%s" % [what,
		parts.size(), (was["parts"] as Array).size(), (": " + ", ".join(parts.slice(0, 3)))
		if not parts.is_empty() else ""], parts.is_empty())
	_check("...the same tree, %d sub-models, each copy in its step%s" % [
		(now["tree"] as Array).size(), (": " + ", ".join(units.slice(0, 3)))
		if not units.is_empty() else ""], now["tree"] == was["tree"] and units.is_empty())


# -- the edits to its sub-models --------------------------------------------------


## [param edits] of [constant EDITS], each on the file at [param path] opened
## afresh.
func _edits(name: String, path: String, made: String, edits: Array) -> void:
	var text: String = _made(FileAccess.get_file_as_string(path), made)
	_built_in = 0
	print("\n%s, its sub-models edited" % name)
	for edit: String in EDITS:
		if edits.has(edit):
			var failed: int = _failures
			var made_it: bool = await _edit(name, text, edit)
			_mark(name, edit, "--" if not made_it else ("ok" if _failures == failed else "FAIL"))


## [param text] opened, given [param edit] as a person gives it, saved; the
## lines of the file's own text lost, but those the edit changes; undone,
## the file again; opened again, the same model, and saved again, itself.
func _edit(name: String, text: String, edit: String) -> bool:
	_live_flow = false
	_own_flow = _app_own(text)
	await _open(text, name)
	var depth: int = _builder.history_depth()
	var parts: Array = _parts_of(text)
	var was: Dictionary = _world_parts()
	var done: Dictionary = await _do(edit, text)
	await _frames(6)
	_shell.assemblies.leave_to("")
	if done.has("skip"):
		print("  --    %s: %s" % [edit, done["skip"]])
		return false
	# The model as the edit leaves it: the file's parts, but those the edit
	# took or moved, and those it put down.
	var expected: Array = _after_edit(parts, was, _world_parts(), done)
	var said: String = str(done["said"])
	if not _check("%s: %s" % [edit, said.get_slice("\n", 0).left(110)],
			_builder.history_depth() > depth and bool(done.get("ok", true))):
		_edit_summary.append([_short(name), edit, -1, -1, -1, -1, "not made"])
		return true
	var whole: bool = _store.call("_source_text", name) == null
	var why: String = "" if not whole else "a file with text of its own" \
		if _store.get("_source") != null else "the app's own file"
	var edited: Dictionary = _state()
	_saves += 1
	var file_name: String = "keep edit %d" % _saves
	var saved_ok: bool = _store.save_as(file_name)
	var saved: String = FileAccess.get_file_as_string(ModelStore.saved_path(file_name))
	_live_flow = _is_live()
	# A model with steps put into a file of none gives the file the steps
	# it was shown (Builder._bring_steps, AuthorSteps.adopt_plan), as its
	# first step edit would: its parts' lines go into their steps, and the
	# lines placing the copies built in their parent's steps are the edit's,
	# as for a step edit ([method _step_edit]).
	var adopted: bool = not _has_steps(text) and _has_steps(saved)
	_built_in = 0 if not adopted else _world.unit_steps.values().filter(
		func(step: int) -> bool: return step == AuthorSteps.IN_PARENT).size()
	var allowed: Array = _with_runs(text, done.get("lines", []))
	var moving: Array = done.get("moving", [])
	var lost: Array = _edit_lost(text, saved, allowed, moving)
	# Written whole (the app's own file only, since keeptext4), the file
	# keeps its comments, notes and meta lines: counted alone.
	var carried: bool = whole and _store.get("_source") != null
	var notes: Array = _edit_lost(text, saved, allowed, moving, false).filter(_is_note)
	_check("...saved %s: %d lines of the file's own text lost (%d the edit's)%s%s" % [
		"whole (%s)" % why if whole else "into the file", lost.size(),
		allowed.size() + moving.size(),
		", %d of its comments, notes and meta" % notes.size() if carried else "",
		_first(notes if carried else lost)],
		saved_ok and (notes.is_empty() if carried else lost.is_empty()))
	_same_parts("...saved", expected, saved)
	_shape_kept("...saved", text, saved)
	if _store.get("_source") != null:
		_check("...written into the file, never whole", not whole)
		if not adopted:
			_in_order("...", text, saved, moving, allowed)
	await _back_to(depth)
	var undone: String = _store.to_text(name, true)
	var back: Array = _lost(text, undone)
	var extra: Array = _lost(undone, text)
	_hard("...undone: %d lines lost, %d not the file's%s" % [back.size(), extra.size(),
		_first(back + extra)], back.is_empty() and extra.is_empty())
	_same_parts("...undone", parts, undone)
	await _reopened("...opened again", saved, name, edited, true)
	var again: String = _store.to_text(name, true)
	# The only copy taken off leaves a file that opens as no part, kept as no
	# one's file: its save is a new model's, as live writes one (kt4review
	# LOW #5).
	if _world_parts().is_empty() and _store.call("_live_source") == null:
		print("  (opened again as no part: written as live writes an empty model)")
		_live_flow = true
	else:
		_live_flow = _is_live()
	_same_parts("...saved again", expected, again)
	_shape_kept("...saved again", text, again)
	var lost_again: Array = _edit_lost(text, again, allowed, moving)
	var notes_again: Array = _edit_lost(text, again, allowed, moving, false).filter(_is_note)
	var drift: int = _lost(saved, again).size() + _lost(again, saved).size()
	_check("...and saved again: %d lines of the file's own text lost, %d of the saved file's "
		% [lost_again.size(), drift] + "changed%s" % _first(
			(notes_again if carried else lost_again) + _lost(saved, again)),
		(notes_again.is_empty() if carried else lost_again.is_empty()) and drift == 0)
	_edit_summary.append([_short(name), edit, lost.size(),
		_edit_lost(text, saved, allowed, moving, false).size(), lost_again.size(),
		back.size() + extra.size(), "into the file" if not whole else "whole: " + why
			+ (", %d comments, notes, meta" % notes.size() if carried else "")])
	return true


## [method _lost] but for the lines the edit itself changes ([param allowed],
## "section: line" as [method _lost] says them) and those it moves to another
## section ([param moving], each a line's text), which must be in the file
## still, somewhere.
func _edit_lost(was: String, now: String, allowed: Array, moving: Array,
		by_section: bool = true) -> Array:
	var out: Array = _text_lost(was, now, by_section)
	for entry: String in allowed:
		out.erase(entry)
	var anywhere: Array = _lost(was, now, false)
	for line: String in moving:
		for entry: String in out:
			if entry.ends_with(": " + line):
				out.erase(entry)
				break
		for entry: String in anywhere:
			if entry.ends_with(": " + line):
				out.append("moved and gone: " + line)
				anywhere.erase(entry)
				break
	return out


## [param entries] ("section: line", as [method _lost] says them), the lines
## an edit takes out or moves, and the lines right above each in
## [param text] that may say what it is ([method _run_above]): they go
## where it goes.
static func _with_runs(text: String, entries: Array) -> Array:
	var out: Array = entries.duplicate()
	var wanted: Dictionary = {}
	for entry: Variant in entries:
		wanted[str(entry)] = int(wanted.get(str(entry), 0)) + 1
	var lines: PackedStringArray = text.split("\n")
	var section: String = ""
	var files: int = 0
	for n: int in lines.size():
		var line: String = lines[n].trim_suffix("\r")
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			section = "" if files == 0 else _file_name_of(line)
			files += 1
		var entry: String = "%s: %s" % [section, line.strip_edges()]
		if int(wanted.get(entry, 0)) <= 0:
			continue
		wanted[entry] = int(wanted[entry]) - 1
		for k: int in _run_above(lines, n):
			out.append("%s: %s" % [section, lines[k].strip_edges()])
	return out


## Whether [param entry] ("section: line", as [method _lost] says it) is a
## comment, a note or a meta line of the file's own: not a part's or a
## sub-model's line, not its FILE, NOFILE or Name line, not empty.
static func _is_note(entry: String) -> bool:
	var line: String = entry.substr(entry.find(": ") + 2).strip_edges()
	var words: PackedStringArray = LdrModel._fields(line)
	if words.is_empty() or words[0] != "0":
		return false
	return words.size() < 2 or not words[1].to_upper() in ["FILE", "NOFILE", "NAME:"]


static func _short(name: String) -> String:
	return name.get_slice(" (", 0).get_slice(",", 0).get_slice(" with ", 0).left(36)


func _mark(name: String, edit: String, mark: String) -> void:
	if not _matrix.has(name):
		_matrix[name] = {}
		_rows.append(name)
	(_matrix[name] as Dictionary)[edit] = mark


## A column's heading in the table: the edit's first letters.
static func _abbreviation(edit: String) -> String:
	var out: String = ""
	for word: String in edit.split(" "):
		if word.length() > 1 or out.is_empty():
			out += word.left(1)
	return out.to_upper().rpad(4)


static func _has_steps(text: String) -> bool:
	for line: String in text.split("\n"):
		if LdrModel._fields(line.strip_edges()) == PackedStringArray(["0", "STEP"]) \
				or line.strip_edges().to_upper().begins_with("0 ROTSTEP"):
			return true
	return false


## Whether every line of [param was] but [param touched] (their text) and
## [param said] (each "section: line", as [method _said_line] says it, so
## a line one section has and another too is the one in its own), the
## lines right above each that say what it is, and its STEP lines (an
## edit's to take out with a step it empties) is in [param now] in its
## order, byte for byte.
func _in_order(what: String, was: String, now: String, touched: Array,
		said: Array = []) -> bool:
	var lines: PackedStringArray = was.split("\n")
	var named: PackedStringArray = _said_all(was)
	var skip: Dictionary = {}
	var wanted: Dictionary = {}
	for line: Variant in touched:
		var key: String = str(line).strip_edges()
		wanted[key] = int(wanted.get(key, 0)) + 1
	var wanted_in: Dictionary = {}
	for line: Variant in said:
		wanted_in[str(line)] = int(wanted_in.get(str(line), 0)) + 1
	for n: int in lines.size():
		var key: String = lines[n].strip_edges()
		if int(wanted_in.get(named[n], 0)) > 0:
			wanted_in[named[n]] = int(wanted_in[named[n]]) - 1
		elif int(wanted.get(key, 0)) > 0:
			wanted[key] = int(wanted[key]) - 1
		else:
			continue
		skip[n] = true
		for k: int in _run_above(lines, n):
			skip[k] = true
	var have: PackedStringArray = now.split("\n")
	var at: int = 0
	var out: Array = []
	for n: int in lines.size():
		var line: String = lines[n].trim_suffix("\r")
		if skip.has(n) or line.begins_with("0 !BRICKWORKS") \
				or LdrModel._fields(line.strip_edges()) == PackedStringArray(["0", "STEP"]) \
				or (n == lines.size() - 1 and line.is_empty()):
			continue
		var found: int = -1
		for k: int in range(at, have.size()):
			if have[k].trim_suffix("\r") == line:
				found = k
				break
		if found >= 0:
			at = found + 1
		else:
			out.append("%d: %s" % [n, line.strip_edges()])
	return _check("%s every line the edit did not touch still in the file, in order: %d not%s"
		% [what, out.size(), _first(out)], out.is_empty())


## The lines right above line [param n] of [param lines] that say what it
## is, by where they are: type 0, unbroken by an empty line, a part, a STEP
## line or a section's header.
static func _run_above(lines: PackedStringArray, n: int) -> Array:
	var out: Array = []
	var k: int = n - 1
	while k >= 0:
		var words: PackedStringArray = LdrModel._fields(lines[k].strip_edges())
		if words.size() < 2 or words[0] != "0" or words[1].to_upper() in ["STEP", "ROTSTEP",
				"FILE", "NOFILE", "NAME:", "AUTHOR:", "!LICENSE", "!LDRAW_ORG", "!HISTORY"] \
				or (words[1].to_upper() == "BFC" and words.size() > 2
					and words[2].to_upper() in ["CERTIFY", "NOCERTIFY"]):
			break
		out.append(k)
		k -= 1
	return out


## [param edit] given the model as a person gives it: {"said": what the app
## said, "lines": the lines of [param text] it changes ("section: line"),
## "moving": those it puts in another section}, or {"skip": why} when the
## model has nothing it applies to. Its pickers share one plan
## ([member _plan_kept]): every edit is chosen before it is made.
func _do(edit: String, text: String) -> Dictionary:
	_one_plan = true
	var done: Dictionary = await _do_edit(edit, text)
	_one_plan = false
	_plan_kept = []
	return done


func _do_edit(edit: String, text: String) -> Dictionary:
	var assemblies: Assemblies = _shell.assemblies
	var verbs: EditVerbs = _main.get("_verbs")
	var twice: Array = _placed_twice()
	match edit:
		"rename":
			var path: String = twice[1] if not twice.is_empty() else _smallest()
			if path.is_empty():
				return {"skip": "no sub-model"}
			var kind: String = Assemblies.definition(Assemblies.leaf(path))
			_select_assembly(path)
			_shell.run("rename_assembly")
			await _frames(2)
			var renamed: String = await _name_it("Renamed " + kind)
			return {"said": "%s: %s" % [path, renamed], "lines": _title_of(text, kind)}
		"copy":
			var path: String = _smallest()
			if path.is_empty():
				return {"skip": "no sub-model"}
			_select_assembly(path)
			verbs.duplicate_selection(false)
			var put: int = await _put_down()
			# Another copy of it, beside it in the one it is in.
			var copy: String = _path_of(put)
			return {"said": "%s duplicated and put down (#%d, %s)" % [path, put, copy],
				"copied": [path, copy], "ok": put > 0 and copy != path
					and Assemblies.parent_of(copy) == Assemblies.parent_of(path)
					and Assemblies.definition(Assemblies.leaf(copy)) \
						== Assemblies.definition(Assemblies.leaf(path))}
		"make unique":
			if twice.is_empty():
				return {"skip": "no sub-model placed more than once"}
			var path: String = twice[1]
			var placing: Array = _placing(text, path)
			_select_assembly(path)
			await _command("make_unique")
			await _frames(2)
			return {"said": "made %s unique" % path, "lines": placing}
		"add a part":
			# Its second copy: a part moved or duplicated in one went into
			# the first, or into a new copy of the outermost, until
			# Carry.placements gave each its copy (keeptext2).
			var into: String = twice[1] if not twice.is_empty() else _smallest()
			var part: int = _part_in(into)
			if part <= 0:
				return {"skip": "no part in %s" % (into if not into.is_empty() else "the model")}
			if not into.is_empty():
				assemblies.enter(into)
			_select_only([part])
			verbs.duplicate_selection(false)
			var put: int = await _put_down(true)
			return {"said": "a %s added in %s (#%d, in %s)" % [_world.get_brick(part).part_id,
				into if not into.is_empty() else "the model", put, _path_of(put)],
				"ok": put > 0 and _path_of(put) == into}
		"take off a copy":
			if twice.is_empty():
				return {"skip": "no sub-model placed more than once"}
			var path: String = twice[1]
			var placing: Array = _placing(text, path)
			_select_assembly(path)
			await _command("delete")
			await _frames(2)
			return {"said": "took %s off" % path, "lines": placing, "taken": path}
		"take a part out of one copy":
			if twice.is_empty():
				return {"skip": "no sub-model placed more than once"}
			var path: String = twice[0]
			var part: int = _part_in(path)
			if part <= 0:
				return {"skip": "no part of its own in %s" % path}
			var line: Array = _lines_of_parts(text, [part])
			assemblies.enter(path)
			_select_only([part])
			await _command("delete")
			await _frames(2)
			return {"said": "took a %s out of %s" % [line[0] if not line.is_empty() else "?", path],
				"lines": line.map(func(entry: String) -> String: return entry), "removed": true}
		"make a sub-assembly":
			var level: String = ""
			var parts: Array = _parts_at("", 3)
			if parts.size() < 3:
				level = _biggest_once()
				parts = _parts_at(level, 3)
			if parts.size() < 2:
				return {"skip": "no parts to make one of"}
			# Each with the lines saying what it is, which go with it.
			var moving: Array = []
			for entry: String in _with_runs(text, _lines_of_parts(text, parts)):
				moving.append(entry.substr(entry.find(": ") + 2))
			if not level.is_empty():
				assemblies.enter(level)
			_select_only(parts)
			_shell.run("make_submodel")
			await _frames(2)
			var made: String = await _name_it("Made Here")
			return {"said": "%d parts of %s: %s" % [parts.size(),
				level if not level.is_empty() else "the model", made], "moving": moving}
		"move a part of a mirrored copy":
			# Its line written again in the copy's mirrored frame; until
			# keeptext4 the file was written whole.
			var path: String = _mirrored_copy()
			if path.is_empty():
				return {"skip": "no copy placed mirrored"}
			var part: int = _part_in(path)
			if part <= 0:
				return {"skip": "no part of its own in %s" % path}
			var line: Array = _lines_of_parts(text, [part])
			assemblies.enter(path)
			_select_only([part])
			var moved: int = 0
			for by: Vector3i in [Vector3i(0, 0, 4), Vector3i(0, 0, -4), Vector3i(4, 0, 0),
					Vector3i(-4, 0, 0), Vector3i(0, 8, 0), Vector3i(0, -8, 0)]:
				moved = _builder.move_selection(by)
				if moved > 0:
					break
			await _frames(2)
			return {"said": "moved a %s in %s" % [_world.get_brick(part).part_id, path],
				"ok": moved > 0, "lines": line}
		"move a copy":
			# One copy of several moved whole (kt3review #1): only the line
			# placing it changes.
			if twice.is_empty():
				return {"skip": "no sub-model placed more than once"}
			var path: String = twice[1]
			var placing: Array = _placing(text, path)
			_select_assembly(path)
			var moved: int = 0
			# Clear of what is beside it: a train's wheels are under its car.
			for by: Vector3i in [Vector3i(0, 0, 10), Vector3i(10, 0, 0), Vector3i(0, 0, -10),
					Vector3i(-10, 0, 0), Vector3i(0, 12, 0), Vector3i(0, 0, 60), Vector3i(60, 0, 0),
					Vector3i(0, 60, 0), Vector3i(0, -60, 0)]:
				moved = _builder.move_selection(by)
				if moved > 0:
					break
			await _frames(2)
			return {"said": "moved %s, %d parts" % [path, moved], "ok": moved > 0,
				"lines": placing}
		"ungroup":
			# A copy taken apart, its parts its parent's (kt3review #2): its
			# parts' lines go with them, under their numbers; its sub-model
			# stays in the file, placed by its other copies or by nothing.
			var path: String = _smallest()
			if path.is_empty():
				return {"skip": "no sub-model"}
			var placing: Array = _placing(text, path)
			var lines: Array = _lines_of_parts(text, Array(_shell.assemblies.ids_under(path)))
			_select_assembly(path)
			await _command("leave_submodel")
			await _frames(2)
			return {"said": "ungrouped %s" % path, "lines": placing,
				"moving": lines.map(func(entry: String) -> String:
					return entry.substr(entry.find(": ") + 2)),
				"ok": not _shell.assemblies.paths().has(path)}
		"delete a part":
			# A part of the model's own taken off, the lines about it with
			# it (LeoCAD's, Studio's: kt3review #3).
			var part: int = _part_in("")
			if part <= 0:
				return {"skip": "no part of the model's own"}
			var line: Array = _lines_of_parts(text, [part])
			_select_only([part])
			await _command("delete")
			await _frames(2)
			return {"said": "took a %s off" % (line[0] if not line.is_empty() else "?"),
				"lines": line, "removed": true}
		"take off the only copy":
			# A sub-model placed once taken off (kt3review #8): its line
			# goes, and the sub-model with it, its parts the app cannot
			# show among them (SourceFile._gone_sections).
			var path: String = _placed_once()
			if path.is_empty():
				return {"skip": "no sub-model placed once"}
			var placing: Array = _placing(text, path) + _gone_with(text, path)
			_select_assembly(path)
			await _command("delete")
			await _frames(2)
			return {"said": "took %s off" % path, "lines": placing, "taken": path}
	return {"skip": "no such edit"}


# -- the app's own lines in a file in CRLF -------------------------------------------


## The lines the app keeps of its own in a model's text ([constant META_KINDS])
## written into a file in CRLF, each by its writer: each line in CRLF as the
## file's are, and read again. Each writer put its line in with "\n" alone; a
## save made the file CRLF again after the floor, hidden colours, cut-away,
## motions and pins (SourceFile.ended), but not after the link it is shared
## at, the sets in its bin and the picture to trace (ModelStore._write). Then
## the file with all of them opened, saved, opened again and saved again: in
## CRLF, every line, and each of them kept.
func _metas_crlf() -> void:
	print("\nthe app's own lines written into a file in CRLF")
	var text: String = FileAccess.get_file_as_string(CRLF_FILE)
	await _open(text, "CRLF metas")
	var part: int = _chosen()
	var pins := PinnedComments.new()
	pins.add(part, "the author's favourite", "probe", "", _world, _store.lift())
	var pin_lines: PackedStringArray = pins.lines(_world, _store.lift())
	var all: String = text
	_live_flow = false
	_own_flow = _app_own(text)
	var source: SourceFile = _store.call("_live_source")
	for kind: String in META_KINDS:
		var one: String = source.app_lines_placed(_meta_written(kind, text, pin_lines))
		_check("%s written into it by itself: %d lines ending otherwise than the file's, read "
			% [kind, _endings_wrong(text, one)] + "again: %s" % _meta_read(kind, one),
			one != text and _endings_wrong(text, one) == 0 and _meta_read(kind, one))
		all = source.app_lines_placed(_meta_written(kind, all, pin_lines))
	var none: Array = META_KINDS.filter(func(kind: String) -> bool:
		return not _meta_read(kind, all))
	_check("all of them, one after another: %d lines ending otherwise, %d not read again%s"
		% [_endings_wrong(text, all), none.size(), _first(none)],
		_endings_wrong(text, all) == 0 and none.is_empty())
	var parts: Array = _parts_of(text)
	_same_parts("...with all of them", parts, all)
	_shape_kept("...with all of them", text, all)
	# As the app keeps them: opened, saved as Save saves it, opened again.
	await _open(all, "CRLF metas")
	_saves += 1
	var file_name: String = "keep metas %d" % _saves
	var saved_ok: bool = _store.save_as(file_name)
	var saved: String = FileAccess.get_file_as_string(ModelStore.saved_path(file_name))
	_live_flow = _is_live()
	none = META_KINDS.filter(func(kind: String) -> bool: return not _meta_read(kind, saved))
	_check("opened and saved: %d lines ending otherwise than the file's, %d of them not kept%s"
		% [_endings_wrong(text, saved), none.size(), _first(none)],
		saved_ok and _endings_wrong(text, saved) == 0 and none.is_empty())
	_same_parts("...saved", parts, saved)
	_shape_kept("...saved", text, saved)
	await _open(saved, "CRLF metas")
	_saves += 1
	var again_name: String = "keep metas %d" % _saves
	saved_ok = _store.save_as(again_name)
	var again: String = FileAccess.get_file_as_string(ModelStore.saved_path(again_name))
	none = META_KINDS.filter(func(kind: String) -> bool: return not _meta_read(kind, again))
	_check("...opened again and saved again: %d lines ending otherwise, %d not kept, %d lines "
		% [_endings_wrong(text, again), none.size(), _lost(saved, again).size()
			+ _lost(again, saved).size()] + "changed%s" % _first(none + _lost(saved, again)),
		saved_ok and _endings_wrong(text, again) == 0 and none.is_empty()
		and _lost(saved, again).is_empty() and _lost(again, saved).is_empty())
	_same_parts("...saved again", parts, again)


## kt4review's 26 files (OMR_FILES), each saved unedited: the file byte
## for byte, the app's floor aside. Then a part between two lines of a pair
## (PAIRS: LPub's, LSynth's, LeoCAD's), or any where the file has none,
## given a step edit and then taken off: each written with every pair
## opened and closed as in the file, every line about the next above it,
## the same parts (the one taken off aside), a patch or live's write, never
## refused (SourceFile.gate). A delete that took a GROUP's BEGIN and
## left its END, and a step edit that put LSynth's END before its BEGIN,
## were written over a person's file (kt4review #1, #2, #3).
func _omr_pairs() -> void:
	print("\nkt4review's files of the LDraw model repository: unedited, a step edit, a delete")
	for file: String in OMR_FILES:
		var path: String = "res://vendor/omr/files/%s.mpd" % file
		var text: String = FileAccess.get_file_as_string(path)
		if not _check("%s read (%d lines)" % [file, text.split("\n").size()], not text.is_empty()):
			continue
		_live_flow = false
		_own_flow = _app_own(text)
		await _open(text, file)
		# Saved under the file's own title, as kt4review's probe saves:
		# another is said in a line of the app's under the FILE line.
		var source: Variant = _store.get("_source")
		var own: String = str((source as Object).get("own_title")) if source != null else file
		var unedited: String = _store.to_text(own, true)
		var plain: String = _unfloored(unedited)
		_hard("...saved unedited: the file byte for byte, the floor aside%s"
			% _first(_first_change(_unfloored(text), plain)), plain == _unfloored(text))
		var parts: Array = _parts_of(text)
		var inside: Array = _inside_pair(text)
		var part: int = int(inside[0]) if not inside.is_empty() else _chosen()
		if not _check("...#%d (%s) to edit, %s" % [part,
				_world.get_brick(part).part_id if part > 0 else "-",
				"between %s and its END" % inside[1] if not inside.is_empty()
				else "the file has no pair"], part > 0):
			continue
		var depth: int = _builder.history_depth()
		var said: String = _shell.change_steps("next", [part], _step_holding(part))
		await _frames(4)
		var stepped: String = _store.to_text(own, true)
		_live_flow = _is_live()
		_check("...a step edit (\"%s\"): written" % said.get_slice("\n", 0).left(80),
			not stepped.is_empty())
		_shape_kept("...the step edit", text, stepped)
		_same_parts("...the step edit", parts, stepped)
		await _back_to(depth)
		var part_id: String = _world.get_brick(part).part_id
		var count: int = _world.brick_count()
		_select_only([part])
		await _command("delete")
		await _frames(2)
		_live_flow = false
		var deleted: String = _store.to_text(own, true)
		_live_flow = _is_live()
		var taken: int = count - _world.brick_count()
		_check("...#%d taken off (%d parts, its copies following): written"
			% [part, taken], taken > 0 and not deleted.is_empty())
		_shape_kept("...taken off", text, deleted)
		var got: Array = _parts_of(deleted)
		var missing: Array = _unmatched(parts, got)
		var extra: Array = _unmatched(got, parts)
		_check("...opens as %d parts of %d: %d missing, all %s, %d more%s" % [got.size(),
			parts.size(), missing.size(), part_id, extra.size(), _first(extra.map(
				func(entry: Array) -> String: return "a %s more" % _named(entry)))],
			missing.size() == taken and extra.is_empty() and missing.all(
				func(entry: Array) -> bool: return str(entry[0]) == part_id))
		await _back_to(depth)


## Where [param now] first differs from [param was], line by line: the
## line's number and both texts; [] when they are the same.
static func _first_change(was: String, now: String) -> Array:
	var a: PackedStringArray = was.split("\n")
	var b: PackedStringArray = now.split("\n")
	for n: int in maxi(a.size(), b.size()):
		var one: String = a[n] if n < a.size() else "<none>"
		var two: String = b[n] if n < b.size() else "<none>"
		if one != two:
			return ["line %d: %s => %s" % [n + 1, one.c_escape(), two.c_escape()]]
	return []


static func _unfloored(text: String) -> String:
	return "\n".join(Array(text.split("\n")).filter(func(line: String) -> bool:
		return not line.begins_with("0 !BRICKWORKS FLOOR")))


## A part of the model's text placed between a pair's two lines in one
## section (PAIRS), the innermost first met: [its id, the opening line];
## [] where there is none on the baseplate.
func _inside_pair(text: String) -> Array:
	var lines: PackedStringArray = text.split("\n")
	var by_line: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or brick.origin.is_empty():
			continue
		var line: int = brick.origin.get_slice("/", brick.origin.get_slice_count("/") - 1).to_int()
		if not by_line.has(line):
			by_line[line] = brick.id
	var matchers: Array = []
	for pair: Array in PAIRS:
		matchers.append([RegEx.create_from_string("(?i)" + str(pair[0])),
			RegEx.create_from_string("(?i)" + str(pair[1]))])
	var open: Array = []           ## the opening lines open, innermost last
	for n: int in lines.size():
		var line: String = lines[n].strip_edges()
		if line.to_upper().begins_with("0 FILE "):
			open.clear()
		for k: int in matchers.size():
			if (matchers[k][0] as RegEx).search(line) != null:
				open.append(line)
			elif (matchers[k][1] as RegEx).search(line) != null and not open.is_empty():
				open.pop_back()
		if not open.is_empty() and line.begins_with("1 ") and by_line.has(n):
			return [int(by_line[n]), str(open.back()).left(40)]
	return []


## [param text] with the app's own line of [param kind] written in by its
## writer, as a save writes it.
func _meta_written(kind: String, text: String, pin_lines: PackedStringArray) -> String:
	match kind:
		"floor":
			return ModelFloor.make(ModelFloor.BASEPLATE, 16, 16, 2).written_into(text)
		"hidden colours":
			return HiddenColours.written_into(text, HIDDEN)
		"cut-away":
			return CutShape.written_into(text, CUT)
		"motions":
			return Motions.written_into(text, PackedStringArray(MOTION))
		"pins":
			return PinnedComments.written_into(text, pin_lines)
		"shared link":
			return ModelStore.with_share(text, SHARE)
		"sets in its bin":
			return SetBin.written_into(text, PackedStringArray(["6780-1"]))
		"picture to trace":
			return ReferenceImage.written_into(text, {"on": "floor", "at": [0, 0, 0],
				"width": 200, "picture": _picture()})
		"set":
			return ModelStore.with_set(text, "6780-1")
	return text


## Whether [param text] says what [method _meta_written] wrote of [param kind],
## read as the app reads it when it opens the file.
func _meta_read(kind: String, text: String) -> bool:
	match kind:
		"floor":
			var ground: ModelFloor = ModelFloor.read(text)
			return ground != null and ground.kind == ModelFloor.BASEPLATE and ground.across == 16
		"hidden colours":
			return HiddenColours.read(text).get("groups", []).size() == 1
		"cut-away":
			return not CutShape.read(text).is_empty()
		"motions":
			var motions: Motions = Motions.read(text)
			return motions.list.size() == 1 and motions.unread.is_empty() and motions.list[0].camera != null \
				and motions.list[0].camera.keys.size() == 2
		"pins":
			var pins: PinnedComments = PinnedComments.read(text)
			return pins.list.size() == 1 and pins.list[0].text == "the author's favourite"
		"shared link":
			return ModelStore.share_in(text) == SHARE
		"sets in its bin":
			return SetBin.read(text) == PackedStringArray(["6780-1"])
		"picture to trace":
			return ReferenceImage.read(text).get("picture", "") == _picture()
		"set":
			return ModelStore.set_in(text) == "6780-1"
	return false


## A picture to trace, as the app keeps one: a WebP in base64.
func _picture() -> String:
	var image: Image = Image.create(4, 4, false, Image.FORMAT_RGB8)
	image.fill(Color(0.8, 0.2, 0.2))
	return Marshalls.raw_to_base64(image.save_webp_to_buffer())


## The first copy the file places by a reference that mirrors it, or "".
func _mirrored_copy() -> String:
	var source: SourceFile = _store.get("_source")
	if source == null:
		return ""
	var units: Array = source.unit_frames.keys()
	units.sort()
	for unit: String in units:
		if (source.unit_frames[unit] as Transform3D).basis.determinant() < 0.0:
			return unit
	return ""


## The copies of the first sub-model, by name, the model places more than
## once (its first two), or [] for none.
func _placed_twice() -> Array:
	var by_kind: Dictionary = {}
	for path: String in _shell.assemblies.paths():
		var kind: String = Assemblies.definition(Assemblies.leaf(path))
		if not by_kind.has(kind):
			by_kind[kind] = []
		(by_kind[kind] as Array).append(path)
	var kinds: Array = by_kind.keys()
	kinds.sort()
	var plan: Array = _plan()
	for kind: String in kinds:
		var paths: Array = by_kind[kind]
		if paths.size() >= 2 and _parts_at(paths[0], 1, plan).size() > 0:
			paths.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
			return paths.slice(0, 2)
	return []


## The model's own copy, the one placed once with the most parts, of the
## model's own sub-models (not inside another), or "".
func _placed_once() -> String:
	var best: String = ""
	var most: int = 0
	for path: String in _shell.assemblies.paths():
		if path.contains("/") or not _shell.assemblies.copies_of(path).is_empty():
			continue
		var count: int = _shell.assemblies.ids_under(path).size()
		if count > most:
			most = count
			best = path
	return best


## The sub-model copy with the fewest parts, of those with a part of their own.
func _smallest() -> String:
	var best: String = ""
	var fewest: int = 1 << 30
	var plan: Array = _plan()
	for path: String in _shell.assemblies.paths():
		var count: int = _shell.assemblies.ids_under(path).size()
		if count > 0 and count < fewest and _parts_at(path, 1, plan).size() > 0 \
				and not _flexible(path, plan):
			fewest = count
			best = path
	return best


## Whether the copy at [param path] is a flexible part's (LDCad's rope):
## its parts drawn from its sub-model, no line of their own to edit or
## take out of it (SourceFile keeps such a copy placed by its line).
func _flexible(path: String, plan: Array = []) -> bool:
	var source: Variant = _store.get("_source")
	if source == null:
		return false
	var lines: PackedStringArray = (source as Object).get("lines")
	for brick_id: int in _parts_at(path, 1 << 20, plan):
		# Read by name: the same probe runs on a build before origins (red).
		var got: Variant = _world.get_brick(brick_id).get("origin")
		if got == null:
			return false
		var origin: String = str(got)
		var line: int = origin.get_slice("/", origin.get_slice_count("/") - 1).to_int()
		if origin.is_empty() or (line < lines.size() and lines[line].strip_edges().begins_with("1")):
			return false
	return true


## The sub-model copy with the most parts of its own that the model places
## once, of the model's own (not a figure's).
func _biggest_once() -> String:
	var best: String = ""
	var most: int = 0
	var plan: Array = _plan()
	for path: String in _shell.assemblies.paths():
		if not _shell.assemblies.copies_of(path).is_empty():
			continue
		var count: int = _parts_at(path, 100000, plan).size()
		if count > most:
			most = count
			best = path
	return best


## The model's steps as the timeline shows them, worked out for a model
## with none. Asked once a sub-model path, the pickers took 24 s an edit
## on the castle with no steps (0.6 s with its steps), the edits 8 of the
## probe's 18 minutes, which the nightly's 1,200 s cut off (nightred1230).
## Asked once a pick then, and each pick still worked it out again: 2 to 4
## times an edit, about 5 s each on the castle with no steps at load 40,
## 91 s of its edits' 155 (nightreds). Worked out once an edit now, inside
## [method _do], where the model is as it was until the edit is made.
func _plan() -> Array:
	if _one_plan and not _plan_kept.is_empty():
		return _plan_kept
	var plan: Array = Instructions.plan(_world, _library, _store.scenery, {}, true)
	if _one_plan:
		_plan_kept = plan
	return plan


## Up to [param most] parts of the copy at [param level] (the model's own
## for "") of its own, in a middle step of [param plan] (the model's now,
## [method _plan], when none is given), one after another.
func _parts_at(level: String, most: int, plan: Array = []) -> Array:
	var own: Array = []
	for step: Instructions.Step in plan if not plan.is_empty() else _plan():
		for brick_id: int in step.brick_ids:
			if _path_of(brick_id) == level:
				own.append(brick_id)
	if own.size() <= most:
		return own
	var from: int = (own.size() - most) / 2
	return own.slice(from, from + most)


func _part_in(level: String) -> int:
	var parts: Array = _parts_at(level, 1)
	return int(parts[0]) if not parts.is_empty() else -1


## What is in hand put down clear of the model, as a move typed in puts it
## (Carry.show_moved): beside it for a copy of a sub-model ([param up]
## false), above it for a part. The first part put down, or 0.
func _put_down(up: bool = false) -> int:
	var carry: Carry = _builder.carrying
	var low := Vector3(INF, INF, INF)
	var high := -low
	for brick: BrickWorld.Brick in _world.bricks():
		low = low.min(brick.transform.origin)
		high = high.max(brick.transform.origin)
	var room: float = 4.0 * BrickLattice.STUD
	carry.stand_where_lifted(_builder.lattice, _builder)
	carry.pin()
	for k: int in 6:
		var by: Vector3 = Vector3(0.0, high.y - low.y + room * (k + 1), 0.0) if up \
			else Vector3(high.x - low.x + room * (k + 1), 0.0, 0.0)
		if carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
			var put: int = _builder.place()
			await _frames(4)
			_builder.cancel_carry()
			return put
	_builder.cancel_carry()
	return 0


func _select_assembly(path: String) -> void:
	_shell.assemblies.leave_to(Assemblies.parent_of(path))
	_select_only(Array(_shell.assemblies.ids_under(path)))


func _select_only(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: int in ids:
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())


## The naming dialog the command opened, [param name] typed in it and OK
## pressed. What the status bar then says. A command the app has seen take
## 150 ms or more is said first (Working.attend: its busy line drawn, up to
## three frames, then the command run), so its dialog comes up frames after
## the press: waited for, as a person waits, 240 frames at most, as
## unit_steps does since 11-09. Two frames were taken for enough, and at
## load 100 (rel-m372) the run's second rename and one make of 26 found
## none after them.
func _name_it(name: String) -> String:
	var verbs: EditVerbs = _main.get("_verbs")
	var dialog: BwDialog = verbs.get("_naming")
	for waited: int in 240:
		dialog = verbs.get("_naming")
		if dialog != null and dialog.visible:
			if waited > 0:
				print("  ....the naming dialog up %d frames after the press and the two taken" % waited)
			break
		await process_frame
	var field: LineEdit = verbs.get("_name_field")
	if field == null or dialog == null or not dialog.visible:
		return "no naming dialog"
	field.text = name
	dialog.primary_button().pressed.emit()
	return "named %s" % name


## The title line of the sub-model [param kind] in [param text], as
## [method _lost] says a line: what a rename changes.
static func _title_of(text: String, kind: String) -> Array:
	var section: String = ""
	var titled: bool = true
	var files: int = 0
	for raw: String in text.split("\n"):
		var line: String = raw.strip_edges()
		var words: PackedStringArray = LdrModel._fields(line)
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			section = "" if files == 0 else _file_name_of(line)
			files += 1
			titled = false
			continue
		if titled or words.size() < 2 or words[0] != "0":
			if words.size() >= 15 and words[0] == "1":
				titled = true
			continue
		var keyword: String = words[1].to_upper()
		if keyword.begins_with("!") or keyword in ["BFC", "NAME:", "AUTHOR:", "STEP"] \
				or words[1].begins_with("//"):
			continue
		titled = true
		if " ".join(words.slice(1)) == kind:
			return ["%s: %s" % [section, line]]
	return []


## The line placing the copy at [param path], as [method _lost] says it:
## what taking the copy off or making it unique changes.
func _placing(text: String, path: String) -> Array:
	var source: SourceFile = _store.get("_source")
	if source == null or not source.unit_lines.has(path):
		return []
	return [_said_line(text, int(source.unit_lines[path]))]


## The lines of the sub-models only the copy at [param path] places, its
## own and those only they place, as [method _said_line] says them: taken
## off, they go with it. A flexible part's stays, its part's own.
func _gone_with(text: String, path: String) -> Array:
	var source: SourceFile = _store.get("_source")
	if source == null or not source.unit_lines.has(path):
		return []
	var taken: int = int(source.unit_lines[path])
	var lines: PackedStringArray = text.split("\n")
	var section_at: Array = []        # line -> its section's key
	var spans: Dictionary = {}        # key -> [lines]
	var key: String = ""
	var first: bool = true
	for n: int in lines.size():
		var words: PackedStringArray = LdrModel._fields(lines[n].strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			key = "" if first else LdrModel._key(_file_name_of(lines[n]))
			first = false
		section_at.append(key)
		if not spans.has(key):
			spans[key] = []
		(spans[key] as Array).append(n)
	var placings: Dictionary = {}     # key -> [lines placing it]
	for n: int in lines.size():
		var words: PackedStringArray = LdrModel._fields(lines[n].strip_edges())
		if words.size() >= 15 and words[0] == "1":
			var named: String = LdrModel._key(" ".join(words.slice(14)))
			if not placings.has(named):
				placings[named] = []
			(placings[named] as Array).append(n)
	var gone: Dictionary = {}
	var more: bool = true
	while more:
		more = false
		for named: String in placings:
			if gone.has(named) or named.is_empty() or not spans.has(named) or source.flexible.has(named):
				continue
			var all: bool = true
			for n: int in placings[named]:
				all = all and (n == taken or gone.has(section_at[n]))
			if all:
				gone[named] = true
				more = true
	var out: Array = []
	for named: String in gone:
		for n: int in spans[named]:
			out.append(_said_line(text, n))
	return out


## The lines of [param text] the parts [param ids] were read from, as
## [method _lost] says them: by each part's origin (BrickWorld.Brick), or,
## before keeptext4 kept one, by the nearest line of its part in its copy
## (SourceFile.by_line).
func _lines_of_parts(text: String, ids: Array) -> Array:
	var out: Array = []
	var olds: Array = []
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var origin: Variant = brick.get("origin") if brick != null else null
		if origin == null:
			olds.append(brick_id)
		elif not str(origin).is_empty():
			var said: String = str(origin)
			out.append(_said_line(text, said.get_slice("/", said.get_slice_count("/") - 1).to_int()))
	var source: Variant = _store.get("_source")
	if olds.is_empty() or source == null or (source as Object).get("by_line") == null:
		return out
	var by_line: Dictionary = (source as Object).get("by_line")
	var lift: Vector3 = _store.lift()
	var used: Dictionary = {}
	for brick_id: int in olds:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var at: Vector3 = brick.transform.origin - lift
		# The nearest line of its part in its copy: a part opened on the
		# lattice stands a little off where its line says.
		var best: int = -1
		var nearest: float = INF
		for line: int in by_line:
			if used.has(line):
				continue
			for item: Variant in by_line[line]:
				var read: Object = item
				var place: Transform3D = read.get("at")
				if str(read.get("unit")) == Assemblies.path_of(brick) \
						and str(read.get("part_id")) == brick.part_id \
						and int(read.get("colour")) == brick.color_code \
						and place.origin.distance_to(at) < nearest:
					nearest = place.origin.distance_to(at)
					best = line
		if best >= 0:
			used[best] = true
			out.append(_said_line(text, best))
	return out


## The name a FILE line [param line] gives its section, as [method _lost]
## says it: in lower case, its spaces as they are, a tab after FILE read as
## LdrModel reads it.
static func _file_name_of(line: String) -> String:
	var said: String = line.strip_edges()
	if said.substr(0, 7).to_upper() == "0 FILE ":
		return said.substr(7).to_lower()
	return " ".join(LdrModel._fields(said).slice(2)).to_lower()


## Line [param n] of [param text] as [method _lost] says it.
## Each line of [param text] as [method _said_line] says it, in one pass.
static func _said_all(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var files: int = 0
	var section: String = ""
	for line: String in text.split("\n"):
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			files += 1
			section = _file_name_of(line) if files > 1 else ""
		out.append("%s: %s" % [section, line.strip_edges()])
	return out


static func _said_line(text: String, n: int) -> String:
	var lines: PackedStringArray = text.split("\n")
	var section: String = ""
	for k: int in range(n, -1, -1):
		var words: PackedStringArray = LdrModel._fields(lines[k].strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			section = _file_name_of(lines[k])
			# The model's own section, the first, as [method _lines_of] says it.
			for j: int in k:
				var before: PackedStringArray = LdrModel._fields(lines[j].strip_edges())
				if before.size() >= 2 and before[0] == "0" and before[1].to_upper() == "FILE":
					return "%s: %s" % [section, lines[n].strip_edges()]
			section = ""
			break
	return "%s: %s" % [section, lines[n].strip_edges()]


# -- the file ------------------------------------------------------------------


## The lines of [param was] that [param now] has not got, byte for byte, in
## the same FILE section ([param by_section]) or anywhere in it: each
## "section: line". A STEP line is the edit's to put in or take out. Of the
## app's own file, written whole on every save, its own text: every line
## that is not a part, a step or a line the app writes itself, anywhere.
static func _lost(was: String, now: String, by_section: bool = true) -> Array:
	if _app_own(was):
		by_section = false
	var have: Dictionary = {}
	for entry: Array in _lines_of(now):
		var key: String = (str(entry[0]) + "\n" if by_section else "") + str(entry[1])
		have[key] = int(have.get(key, 0)) + 1
	var out: Array = []
	for entry: Array in (_own_text(was) if _app_own(was) else _lines_of(was)):
		var key: String = (str(entry[0]) + "\n" if by_section else "") + str(entry[1])
		if int(have.get(key, 0)) > 0:
			have[key] = int(have[key]) - 1
		else:
			out.append("%s: %s" % [entry[0], str(entry[1]).strip_edges()])
	return out


## [section, line] for each line of [param text] but its STEP lines, the
## lines the app writes again on every save, and the file's last empty one.
## The model's own section, the first, is "": a file of no FILE lines is
## given one when a sub-model goes into it (a model put in).
static func _lines_of(text: String) -> Array:
	var out: Array = []
	var section: String = ""
	var files: int = 0
	var lines: PackedStringArray = text.split("\n")
	for n: int in lines.size():
		# Its ending is [method _endings_wrong]'s: a CRLF file's last line,
		# with none, has one when a line is put after it.
		var line: String = lines[n].trim_suffix("\r")
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			section = "" if files == 0 else _file_name_of(line)
			files += 1
		if words.size() == 2 and words[0] == "0" and words[1].to_upper() == "STEP":
			continue
		if line.begins_with("0 !BRICKWORKS "):
			continue
		if n == lines.size() - 1 and line.strip_edges().is_empty():
			continue
		out.append([section, line])
	return out


## [method _lost], but for as many lines placing a sub-model of the file as
## the edit built copies in their parent's steps ([member _built_in]).
func _text_lost(was: String, now: String, by_section: bool = true) -> Array:
	var out: Array = []
	var placing: int = 0
	var sections: Dictionary = {}
	for line: String in was.split("\n"):
		if line.strip_edges().to_upper().begins_with("0 FILE "):
			sections[line.strip_edges().substr(7).strip_edges().to_lower()] = true
	for entry: String in _lost(was, now, by_section):
		var words: PackedStringArray = LdrModel._fields(entry.substr(entry.find(": ") + 2))
		if placing < _built_in and words.size() >= 15 and words[0] == "1" \
				and sections.has(" ".join(words.slice(14)).to_lower()):
			placing += 1
			continue
		out.append(entry)
	return out


## Whether [param text] is a file the app wrote, which it writes whole.
static func _app_own(text: String) -> bool:
	return text.left(2000).contains("\n0 Author: Brickworks")


## The lines of the app's own file that are its own text: [section, line]
## for each that is not a part, a step, a FILE line, a section's title, its
## Name: or author, an empty line or one the app writes itself.
static func _own_text(text: String) -> Array:
	var out: Array = []
	var titled: bool = true
	for entry: Array in _lines_of(text):
		var line: String = str(entry[1]).strip_edges()
		var words: PackedStringArray = LdrModel._fields(line)
		if words.size() < 2 or words[0] != "0":
			continue
		var keyword: String = words[1].to_upper()
		if keyword == "FILE":
			titled = false
			continue
		if keyword in ["NOFILE", "STEP", "ROTSTEP", "NAME:"] or line == "0 Author: Brickworks":
			continue
		if not titled:
			titled = true
			continue
		out.append(["", entry[1]])
	return out


## Whether [param a] and [param b] are one file but for the lines the app
## writes on every save; of the app's own, one text of its own.
static func _same_file(a: String, b: String) -> bool:
	if _app_own(a):
		return _lost(a, b).is_empty() and _lost(b, a).is_empty()
	var lines_a: Array = _lines_of(a).map(func(entry: Array) -> String: return str(entry[1]))
	var lines_b: Array = _lines_of(b).map(func(entry: Array) -> String: return str(entry[1]))
	return lines_a == lines_b


static func _first(lines: Array) -> String:
	if lines.is_empty():
		return ""
	return ": " + " | ".join(lines.slice(0, 4).map(func(line: String) -> String:
		return line.left(90))) + (" ..." if lines.size() > 4 else "")


# -- every part, and the lines that say what the next is ---------------------------


## Every part the model [param text] opens as, as ModelStore opens it: a
## Studio number as LDraw's, a mirrored copy's part in its other hand, a
## retired number as the part it became, where its stub puts it, a part
## drawn in one colour as the part it is in that colour. [part, colour,
## place in the file's coordinates, whether the app shows it, its copy] each,
## the parts the app cannot show among them (not in the library: their line
## is all the model has of them).
func _parts_of(text: String) -> Array:
	var out: Array = []
	var model: LdrModel = LdrModel.parse(text, "model")
	if model == null:
		return out
	for item: Variant in _drawn(model):
		var placement: LdrModel.Placement = item
		placement.part_id = ModelStore.studio_part(placement.part_id, _library)
		if placement.mirrored:
			Assemblies.unmirror(placement, _library)
		var real: String = _library.resolve(placement.part_id)
		if real != placement.part_id:
			placement.transform = placement.transform * _library.moved_by(placement.part_id)
			placement.part_id = real
		var colour: int = _library.current_colour(placement.part_id)
		if colour >= 0:
			placement.part_id = _library.current(placement.part_id)
			placement.color_code = colour
		out.append([placement.part_id, placement.color_code, placement.transform,
			_library.parts.has(placement.part_id), placement.unit])
	return out


## [param model]'s parts, a flexible part's skin the file carries as a part
## of its own as the pieces it draws: written whole, a rope goes as its skin
## (CustomParts), a part whose section holds the pieces the rope's did, and
## a reader draws those pieces. Counted as one part, 31037-1's rope was 50
## pieces lost and a part more.
func _drawn(model: LdrModel) -> Array:
	var out: Array = []
	for item: Variant in model.flatten(_library.parts):
		var placement: LdrModel.Placement = item
		var skin: String = str(model.embedded_parts.get(LdrModel._key(placement.part_id) + ".dat", ""))
		if not CustomParts.is_skin_text(skin):
			out.append(placement)
			continue
		var pieces: LdrModel = LdrModel.parse(skin, "skin")
		for one: Variant in pieces.flatten(_library.parts) if pieces != null else []:
			var piece: LdrModel.Placement = one
			piece.transform = placement.transform * piece.transform
			if piece.color_code == 16:
				piece.color_code = placement.color_code
			piece.unit = placement.unit
			out.append(piece)
	return out


static func _unshown_count(parts: Array) -> int:
	return parts.filter(func(entry: Array) -> bool: return not bool(entry[3])).size()


## The parts on the baseplate as [method _parts_of] has them, by id: in the
## file's coordinates, the lift the model was stood on the ground by taken
## off.
func _world_parts() -> Dictionary:
	var out: Dictionary = {}
	var lift: Vector3 = _store.lift()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		out[brick.id] = [brick.part_id, brick.color_code,
			Transform3D(brick.transform.basis, brick.transform.origin - lift),
			_library.parts.has(brick.part_id), Assemblies.path_of(brick)]
	return out


## The parts of [param a] that [param b] has not got: the same part in the
## same colour, within a twentieth of an LDU and turned alike, each of
## [param b] once.
static func _unmatched(a: Array, b: Array) -> Array:
	var open: Dictionary = {}       ## part|colour -> [index into b]
	for k: int in b.size():
		var key: String = "%s|%d" % [b[k][0], b[k][1]]
		if not open.has(key):
			open[key] = []
		(open[key] as Array).append(k)
	var used: Dictionary = {}
	var out: Array = []
	for entry: Array in a:
		var at: Transform3D = entry[2]
		var found: int = -1
		var nearest: float = 0.05
		for k: int in open.get("%s|%d" % [entry[0], entry[1]], []):
			if used.has(k):
				continue
			var other: Transform3D = b[k][2]
			var d: float = at.origin.distance_to(other.origin)
			if d > nearest:
				continue
			var alike: bool = true
			for axis: int in 3:
				if (at.basis[axis] - other.basis[axis]).length() > 0.002:
					alike = false
			if alike:
				nearest = d
				found = k
		if found < 0:
			out.append(entry)
		else:
			used[found] = true
	return out


## The parts the file opens as after the edit [param done] did: those of
## [param parts] but the ones it took or moved, and the ones it put down, as
## the baseplate before ([param was]) and after it ([param now]) says. The
## parts the app cannot show among them: each is on the baseplate, drawn as
## nothing (PartLibrary.add_stand_in).
func _after_edit(parts: Array, was: Dictionary, now: Dictionary, _done: Dictionary) -> Array:
	var taken: Array = []
	var put: Array = []
	for id: int in was:
		if not now.has(id) or not _unmatched([was[id]], [now[id]]).is_empty():
			taken.append(was[id])
	for id: int in now:
		# A flexible part's skin is the file's own pieces ([method _parts_of]),
		# which a copy's carry below.
		if CustomParts.is_skin_text(_library.custom_source(str(now[id][0]))):
			continue
		if not was.has(id) or not _unmatched([now[id]], [was[id]]).is_empty():
			put.append(now[id])
	# A part the app cannot show goes with its copy: it is no brick to
	# take, and a copy taken off takes the sub-model no line places any
	# more, and it, out of the file (keeptext5, as live's write does).
	var gone: Array = []
	for id: int in was:
		var path: String = str(was[id][4])
		if path.is_empty() or gone.has(path):
			continue
		var kept: bool = false
		for other: int in now:
			var there: String = str(now[other][4])
			if there == path or there.begins_with(path + "/"):
				kept = true
				break
		if not kept:
			gone.append(path)
	for entry: Array in parts:
		if bool(entry[3]):
			continue
		for path: String in gone:
			if str(entry[4]) == path or str(entry[4]).begins_with(path + "/"):
				taken.append(entry)
				break
	return _unmatched(parts, taken) + put


## Whether the model [param text] opens as is [param expected]: every part,
## shown or not, in place and in colour, and no other.
func _same_parts(what: String, expected: Array, text: String) -> bool:
	var got: Array = _parts_of(text)
	var missing: Array = _unmatched(expected, got)
	var extra: Array = _unmatched(got, expected)
	var named: Array = (missing.map(func(entry: Array) -> String: return "no %s" % _named(entry))
		+ extra.map(func(entry: Array) -> String: return "a %s more" % _named(entry)))
	return _check("%s: opens as %d parts (%d the app cannot show) of %d, %d missing or moved "
		% [what, got.size(), _unshown_count(got), expected.size(), missing.size()]
		+ "(%d of them unshown), %d more%s" % [_unshown_count(missing), extra.size(),
			_first(named)], missing.is_empty() and extra.is_empty())


static func _named(entry: Array) -> String:
	var at: Vector3 = (entry[2] as Transform3D).origin
	return "%s %d at %.1f %.1f %.1f in %s%s" % [entry[0], entry[1], at.x, at.y, at.z,
		entry[4] if not str(entry[4]).is_empty() else "the model",
		"" if bool(entry[3]) else " (unshown)"]


## Whether [param now], the file [param was] saved, kept what is not a line
## of its own to count: each line that says what the next is right above
## the line it said it of, the file's line endings, its header in its
## header and the lines before its first FILE line before it.
func _shape_kept(what: String, was: String, now: String) -> bool:
	var runs: Array = _runs_wrong(was, now)
	var ends: int = _endings_wrong(was, now)
	var header: Array = _header_wrong(was, now)
	var pairs: Array = _pairs_wrong(was, now)
	return _check("%s: %d lines that say what the next is parted from it or given another, "
		% [what, runs.size()] + "%d lines ending otherwise than the file's, " % ends
		+ "%d header lines out of their place, %d pairs opened or closed otherwise%s"
		% [header.size(), pairs.size(), _first(runs + header + pairs)],
		runs.is_empty() and ends == 0 and header.is_empty() and pairs.is_empty())


## Whether [param line] says what the line after it is: LDCad's group of
## the next part, MLCad's group, BFC's INVERTNEXT, a texture on the next
## part (TEXMAP NEXT, Studio's PE_TEX_PATH and PE_TEX_INFO), LeoCAD's
## PIECE. Not MLCad's HIDE: that line is a hidden part's own.
static func _binds(line: String) -> bool:
	var words: PackedStringArray = LdrModel._fields(line.strip_edges())
	if words.size() < 2 or words[0] != "0":
		return false
	if words[1].to_upper() in ["PE_TEX_PATH", "PE_TEX_INFO"]:
		return true
	if words.size() < 3:
		return false
	return (words[1] + " " + words[2]).to_upper() in ["!LDCAD GROUP_NXT", "MLCAD BTG",
		"BFC INVERTNEXT", "!TEXMAP NEXT", "!LEOCAD PIECE"]


## How [param now]'s pairs of another program's lines (PAIRS) are not as
## [param was]'s, as kt4review's analyze.py reads them: a kind opened and
## closed a different number of times more than the other (where [param now]
## has that kind at all), and an END with none open or a BEGIN left open
## (before a FILE line, or at the end) the file did not have.
static func _pairs_wrong(was: String, now: String) -> Array:
	var out: Array = []
	var before: Dictionary = _pairs_read(was)
	var after: Dictionary = _pairs_read(now)
	for pair: Array in PAIRS:
		var had: Vector2i = before["count"][pair[0]]
		var has: Vector2i = after["count"][pair[0]]
		if had.x - had.y != has.x - has.y and (has.x > 0 or has.y > 0):
			out.append("%s: the file's %d/%d, %d/%d" % [str(pair[0]).trim_prefix("^"),
				had.x, had.y, has.x, has.y])
	for fault: String in after["faults"]:
		if not (before["faults"] as Array).has(fault):
			out.append(fault)
	return out


## [param text]'s pairs (PAIRS): each opening line's count of openings and
## closings, and the faults of their order.
static func _pairs_read(text: String) -> Dictionary:
	var count: Dictionary = {}
	var faults: Array = []
	var lines: PackedStringArray = text.split("\n")
	for pair: Array in PAIRS:
		var opens := RegEx.create_from_string("(?i)" + str(pair[0]))
		var closes := RegEx.create_from_string("(?i)" + str(pair[1]))
		var file := RegEx.create_from_string("(?i)^0 FILE ")
		var seen := Vector2i.ZERO
		var depth: int = 0
		for raw: String in lines:
			var line: String = raw.strip_edges()
			if file.search(line) != null:
				if depth > 0:
					faults.append("%s left open before a FILE line" % str(pair[0]).trim_prefix("^"))
				depth = 0
			if opens.search(line) != null:
				seen.x += 1
				depth += 1
			elif closes.search(line) != null:
				seen.y += 1
				depth -= 1
				if depth < 0:
					faults.append("%s with none open" % str(pair[1]).trim_prefix("^"))
					depth = 0
		if depth > 0:
			faults.append("%s left open" % str(pair[0]).trim_prefix("^"))
		count[pair[0]] = seen
	return {"count": count, "faults": faults}


## Each run of lines of [param text] that say what the next is, and what the
## line after them places: [the run, the part's number or "a sub-model",
## "" for a line that places nothing].
func _runs_of(text: String) -> Array:
	var lines: PackedStringArray = text.split("\n")
	var sections: Dictionary = {}
	for raw: String in lines:
		var words: PackedStringArray = LdrModel._fields(raw.strip_edges())
		if words.size() >= 3 and words[0] == "0" and words[1].to_upper() == "FILE":
			sections[LdrModel._key(" ".join(words.slice(2)))] = true
	var out: Array = []
	var run := PackedStringArray()
	for raw: String in lines:
		if _binds(raw):
			run.append(" ".join(LdrModel._fields(raw.strip_edges())))
			continue
		if run.is_empty():
			continue
		var words: PackedStringArray = LdrModel._fields(raw.strip_edges())
		var placed: String = ""
		if words.size() >= 15 and words[0] == "1":
			var key: String = LdrModel._key(" ".join(words.slice(14)))
			# By its number now: a part the app wrote again is written by it
			# (4073 as 6141).
			placed = "a sub-model" if sections.has(key) \
				else _library.resolve(key.trim_suffix(".dat"))
		out.append([" | ".join(run), placed])
		run = PackedStringArray()
	if not run.is_empty():
		out.append([" | ".join(run), ""])
	return out


func _runs_wrong(was: String, now: String) -> Array:
	var had: Dictionary = {}
	for pair: Array in _runs_of(was):
		had["%s -> %s" % pair] = true
	var out: Array = []
	for pair: Array in _runs_of(now):
		if str(pair[1]).is_empty():
			out.append("\"%s\" before no part" % pair[0])
		elif not had.has("%s -> %s" % pair):
			out.append("\"%s\" before a %s" % pair)
	return out


## How many lines of [param now] end otherwise than [param was]'s all do: in
## "\r\n", or in "\n" alone. None for a file of both.
static func _endings_wrong(was: String, now: String) -> int:
	var lines: PackedStringArray = was.split("\n")
	var crlf: int = 0
	for n: int in lines.size() - 1:
		if lines[n].ends_with("\r"):
			crlf += 1
	if crlf != 0 and crlf != lines.size() - 1:
		return 0
	var wrong: int = 0
	var saved: PackedStringArray = now.split("\n")
	for n: int in saved.size() - 1:
		if saved[n].ends_with("\r") != (crlf > 0):
			wrong += 1
	return wrong


## The lines of [param was]'s header (its author, licence, history, BFC
## line and the like) not in [param now]'s before the first part of its
## model, and the lines before its first FILE line not before [param now]'s.
static func _header_wrong(was: String, now: String) -> Array:
	var out: Array = []
	var lead_was: Array = _lead_of(was)
	var lead_now: Array = _lead_of(now)
	for line: String in lead_was:
		if not lead_now.has(line):
			out.append("before the first FILE: " + line)
	var head: Array = _head_of(now)
	for line: String in _head_of(was):
		if not head.has(line):
			out.append("header: " + line)
	return out


## The lines of [param text] before its first FILE line, when it has one.
static func _lead_of(text: String) -> Array:
	var out: Array = []
	for raw: String in text.split("\n"):
		var words: PackedStringArray = LdrModel._fields(raw.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() == "FILE":
			return out
		if not words.is_empty() and words[0] != "0":
			return []
		if not words.is_empty():
			out.append(" ".join(words))
	return []


## The header lines of [param text]'s model (its author, licence, history,
## BFC certification, LDraw's own), before its first part or step.
static func _head_of(text: String) -> Array:
	var out: Array = []
	var files: int = 0
	for raw: String in text.split("\n"):
		var words: PackedStringArray = LdrModel._fields(raw.strip_edges())
		if words.is_empty():
			continue
		if words[0] != "0":
			break
		if words.size() < 2:
			continue
		var keyword: String = words[1].to_upper()
		if keyword == "FILE":
			files += 1
			if files > 1:
				break
			continue
		if keyword in ["STEP", "ROTSTEP", "NOFILE"]:
			break
		if keyword in ["AUTHOR:", "!LICENSE", "!HISTORY", "!LDRAW_ORG", "!CATEGORY",
				"!KEYWORDS", "!CMDLINE", "!HELP"] or keyword == "BFC" and words.size() > 2 \
				and words[2].to_upper() in ["CERTIFY", "NOCERTIFY"]:
			out.append(" ".join(words))
	return out


# -- the model -----------------------------------------------------------------


## Every part, its colour, copy, place (in the file's coordinates) and step,
## and every copy's step and the tree: what a file opened again must give
## back. A step as its place among the steps it is in: a file's empty step
## numbers the steps after it one on, and a step edit numbers them again.
func _state() -> Dictionary:
	var lift: Vector3 = _store.lift()
	var tree: Dictionary = {}
	var spaces: Dictionary = {}
	var bricks: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		bricks.append(brick)
		var path: String = Assemblies.path_of(brick)
		var at: String = ""
		for segment: String in Assemblies.segments(path):
			at = Assemblies.join(at, segment)
			tree[at] = true
		_step_in(spaces, _home(path), brick.step)
	for unit: String in tree:
		var step: int = int(_world.unit_steps.get(unit, -1))
		if step != AuthorSteps.IN_PARENT:
			_step_in(spaces, _home(Assemblies.parent_of(unit)), step)
	var ranks: Dictionary = {}
	for home: String in spaces:
		var steps: Array = (spaces[home] as Dictionary).keys()
		steps.sort()
		var rank: Dictionary = {}
		var next: int = 0
		for step: int in steps:
			rank[step] = step if step < 0 else next
			next += 0 if step < 0 else 1
		ranks[home] = rank
	var canon: Dictionary = _numbered(tree)
	var parts: Array = []
	for item: Variant in bricks:
		var brick: BrickWorld.Brick = item
		var t := Transform3D(brick.transform.basis, brick.transform.origin - lift)
		var place := PackedStringArray()
		for v: Vector3 in [t.origin / 10.0, t.basis.x, t.basis.y, t.basis.z]:
			for n: float in [v.x, v.y, v.z]:
				place.append("%.3f" % (snappedf(n, 0.001) + 0.0))
		var path: String = Assemblies.path_of(brick)
		parts.append("%s %d %s step %d at %s" % [brick.part_id, brick.color_code,
			canon.get(path, path), int(ranks[_home(path)][brick.step]), " ".join(place)])
	parts.sort()
	var paths: Array = canon.values()
	paths.sort()
	var units: Dictionary = {}
	for unit: String in _world.unit_steps:
		if tree.has(unit):
			var step: int = int(_world.unit_steps[unit])
			units[canon[unit]] = step if step == AuthorSteps.IN_PARENT \
				else int((ranks[_home(Assemblies.parent_of(unit))] as Dictionary).get(step, step))
	return {"parts": parts, "tree": paths, "units": units}


## Each copy's path with its copies numbered in their order, 1 up: a copy
## taken off numbers the next one less when the file opens again, as any
## reader numbers them, so a copy is told by its place among its like.
static func _numbered(tree: Dictionary) -> Dictionary:
	var paths: Array = tree.keys()
	paths.sort_custom(func(a: String, b: String) -> bool:
		return Assemblies.segments(a).size() < Assemblies.segments(b).size())
	var siblings: Dictionary = {}
	for path: String in paths:
		var key: String = Assemblies.parent_of(path) + "|" + Assemblies.definition(Assemblies.leaf(path))
		if not siblings.has(key):
			siblings[key] = []
		(siblings[key] as Array).append(Assemblies.copy_of(Assemblies.leaf(path)))
	for key: String in siblings:
		(siblings[key] as Array).sort()
	var out: Dictionary = {}
	for path: String in paths:
		var parent: String = Assemblies.parent_of(path)
		var name: String = Assemblies.definition(Assemblies.leaf(path))
		var rank: int = (siblings[parent + "|" + name] as Array).find(Assemblies.copy_of(Assemblies.leaf(path)))
		out[path] = Assemblies.join(str(out.get(parent, "")), "%s#%d" % [name, rank + 1])
	return out


static func _step_in(spaces: Dictionary, home: String, step: int) -> void:
	if not spaces.has(home):
		spaces[home] = {}
	(spaces[home] as Dictionary)[step] = true


## The copy whose steps [param path]'s parts are in: itself, or the nearest
## round it built in steps of its own.
func _home(path: String) -> String:
	while not path.is_empty() \
			and int(_world.unit_steps.get(path, -1)) == AuthorSteps.IN_PARENT:
		path = Assemblies.parent_of(path)
	return path


static func _unlike(a: Array, b: Array, loose: bool = false) -> Array:
	var have: Dictionary = {}
	for line: String in b:
		have[line] = int(have.get(line, 0)) + 1
	var out: Array = []
	for line: String in a:
		if int(have.get(line, 0)) > 0:
			have[line] = int(have[line]) - 1
		else:
			out.append(line)
	if loose and not out.is_empty():
		# A part in no step, in any step.
		var stepless: RegEx = RegEx.create_from_string(" step -?\\d+ ")
		var left: Dictionary = {}
		for line: String in have:
			for _n: int in int(have[line]):
				var key: String = stepless.sub(line, " step ? ")
				left[key] = int(left.get(key, 0)) + 1
		var still: Array = []
		for line: String in out:
			var key: String = stepless.sub(line, " step ? ")
			if line.contains(" step -1 ") and int(left.get(key, 0)) > 0:
				left[key] = int(left[key]) - 1
			else:
				still.append(line)
		out = still
	if out.is_empty() and a.size() != b.size():
		out.append("%d parts, %d before" % [b.size(), a.size()])
	return out


static func _unlike_dict(a: Dictionary, b: Dictionary, loose: bool = false) -> Array:
	var out: Array = []
	for key: Variant in a:
		if loose and int(a[key]) == -1 and not b.has(key):
			continue
		if not b.has(key) or int(b[key]) != int(a[key]):
			out.append("%s %s -> %s" % [str(key), str(a[key]), str(b.get(key, "none"))])
	for key: Variant in b:
		if loose:
			continue
		if not a.has(key):
			out.append("%s new %s" % [str(key), str(b[key])])
	return out


## A part to move to the next step: in a sub-model the model has two copies
## of or more, when it has one, else the model's own; in a middle step of
## the plan, with others in its step.
func _chosen() -> int:
	var copies: Dictionary = {}     ## definition -> how many copies
	for path: String in _shell.assemblies.paths():
		var named: String = Assemblies.definition(Assemblies.leaf(path))
		copies[named] = int(copies.get(named, 0)) + 1
	var steps: Array[Instructions.Step] = Instructions.plan(_world, _library, _store.scenery,
		{}, true)
	var best: int = -1
	var plain: int = -1
	for index: int in range(steps.size() / 3, steps.size() - 1):
		var step: Instructions.Step = steps[index]
		if step.brick_ids.size() < 2:
			continue
		for brick_id: int in step.brick_ids:
			var path: String = _path_of(brick_id)
			if path.is_empty():
				if plain < 0:
					plain = brick_id
				continue
			if best < 0 and int(copies.get(Assemblies.definition(Assemblies.leaf(path)), 0)) >= 2:
				best = brick_id
		if best > 0:
			return best
	if plain > 0:
		return plain
	for index: int in range(steps.size() / 3, steps.size() - 1):
		if steps[index].brick_ids.size() >= 2:
			return steps[index].brick_ids[0]
	# A file of a few parts (kt3review's): the first part of its first step.
	for step: Instructions.Step in steps:
		if not step.brick_ids.is_empty():
			return step.brick_ids[0]
	return -1


func _path_of(brick_id: int) -> String:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	return Assemblies.path_of(brick) if brick != null else ""


func _step_holding(brick_id: int) -> Instructions.Step:
	for step: Instructions.Step in Instructions.plan(_world, _library, _store.scenery, {}, true):
		if step.brick_ids.has(brick_id):
			return step
	return null


# -- the app -------------------------------------------------------------------


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, name)
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)


func _back_to(depth: int) -> void:
	while _builder.history_depth() > depth:
		_builder.undo()
	await _frames(4)


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc_id += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc_id,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		text += str(block.get("text", ""))
	var lines: PackedStringArray = text.split("\n")
	while lines.size() > 1 and (lines[0].begins_with("Tab ") or lines[0].begins_with("Careful")):
		lines.remove_at(0)
	return "\n".join(lines)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


## Command [param name] run as its menu runs it, and waited for: one the
## app expects to be slow, from how long it took before, says so first and
## runs a frame or more later (Working.attend). keep_text's delete of 8062-1
## ran after the probe looked, once the deletes on its bigger models had
## taught it that, and the part was counted not taken off.
func _command(name: String) -> void:
	_shell.run(name)
	for _n: int in 600:
		if not Working.is_busy():
			break
		await process_frame


# -- the step edits, each its own change (stepops) ---------------------------------
#
# APP_UX8 #18: a step put in, taken out, split, merged, or a part moved to
# another step, written as its own change: the STEP lines that moved and the
# parts' lines that moved, every other line of the file byte for byte, in
# its order. Up to stepops a step put in was written as every line after it
# moved (kt5review #8): a diff of the person's file, in git or another
# LDraw tool, showed the rest of the model changed.

## Thirty files: [name, path, how it is made (_made), the sub-model whose
## steps are edited, or "" for the first placed twice with four steps or
## more, else the model's own]. The LDraw model repository's are CRLF.
const STEP_OPS_FILES: Array = [
	["7140-1 (four rear engines)", "res://vendor/omr/files/7140-1.mpd", "", ""],
	["6780-1 (author, history, notes)", "res://vendor/omr/files/6780-1.mpd", "", ""],
	["5540-1's plane (LPub's lines)", "res://vendor/omr/files/5540-1_Plane.mpd", "", ""],
	["20019-1 (12 ROTSTEPs)", "res://vendor/omr/files/20019-1.mpd", "", ""],
	["30051-1 (ROTSTEPs, placed thrice)", "res://vendor/omr/files/30051-1.mpd", "", ""],
	["358-1 (ROTSTEPs)", "res://vendor/omr/files/358-1.mpd", "", ""],
	["8028-1 (ROTSTEPs, placed twice)", "res://vendor/omr/files/8028-1.mpd", "", ""],
	["8121-1", "res://vendor/omr/files/8121-1.mpd", "", ""],
	["6054-1 (placed twice)", "res://vendor/omr/files/6054-1.mpd", "", ""],
	["6480-1 (placed twice)", "res://vendor/omr/files/6480-1.mpd", "", ""],
	["1775-1", "res://vendor/omr/files/1775-1.mpd", "", ""],
	["6747-1's chopper", "res://vendor/omr/files/6747-1_Chopper.mpd", "", ""],
	["8062-1's vehicle (placed twice)", "res://vendor/omr/files/8062-1_Smale-Vehicle.mpd", "", ""],
	["8281-1 (placed twice)", "res://vendor/omr/files/8281-1.mpd", "", ""],
	["10183-1's caboose", "res://vendor/omr/files/10183-1_Caboose.mpd", "", ""],
	["10183-1's tram", "res://vendor/omr/files/10183-1_Tram-2.mpd", "", ""],
	["1489-1", "res://vendor/omr/files/1489-1.mpd", "", ""],
	["8135-1 (a tab, ROTSTEPs)", "res://vendor/omr/files/8135-1.mpd", "", ""],
	["31040-1's dune buggy", "res://vendor/omr/files/31040-1_Dune-Buggy.mpd", "", ""],
	["4348-1's space ship", "res://vendor/omr/files/4348-1_Space-Ship.mpd", "", ""],
	["notes between every part", "res://src/dev/fixtures/keep_text_notes.mpd", "", "-"],
	["CRLF line endings", "res://src/dev/fixtures/kt_crlf.mpd", "", "-"],
	["tabs between the fields", "res://src/dev/fixtures/kt_tabs.mpd", "", "-"],
	["no NOFILE, no last line break", "res://src/dev/fixtures/kt_nonl.mpd", "", "-"],
	["a one-part mirrored sub-model", "res://src/dev/fixtures/kt_onepart.mpd", "", "-"],
	["an empty step with a ROTSTEP", "res://src/dev/fixtures/kt3r_emptystep.ldr", "", ""],
	["LeoCAD's and Studio's lines", "res://src/dev/fixtures/kt3r_leocad.ldr", "", ""],
	["a step of only held parts", "res://src/dev/fixtures/cf3_held_step.ldr", "foreign", ""],
	["LPub's lines between steps, two STEPs", "res://src/dev/fixtures/stepops_lpub.ldr", "", ""],
	["a wing placed twice, a fin mirrored, tabs", "res://src/dev/fixtures/stepops_wings.mpd", "", ""],
]
const STEP_OPS: Array = ["insert", "remove", "split", "merge", "move"]
## Each file's row: its name, then each edit's mark.
var _ops_rows: Array = []
## [edits written as a patch, diff lines, lines moved].
var _ops_total: Array = [0, 0, 0]


func _step_ops() -> void:
	print("\nstep edits, each written as its own change (stepops):")
	_ops_total = [0, 0, 0]
	for entry: Array in STEP_OPS_FILES:
		var name: String = str(entry[0])
		if not _ops_wanted(name):
			continue
		var text: String = _made(FileAccess.get_file_as_string(str(entry[1])), str(entry[2]))
		print("\n%s (%s)" % [name, str(entry[1]).get_file()])
		if not _check("read, %d lines" % text.split("\n").size(), not text.is_empty()):
			continue
		var row: Array = [name]
		for op: String in STEP_OPS:
			row.append(await _step_op(name, text, op, str(entry[3])))
		_ops_rows.append(row)
	print("\nstep edits: lines the save changed / lines the edit moved (a STEP line put in or "
		+ "taken out 1, a part's line moved 2), each patched into the file (B: as live writes it)")
	print("  %-44s %s" % ["", " ".join(STEP_OPS.map(func(op: String) -> String: return op.rpad(9)))])
	for row: Array in _ops_rows:
		print("  %-44s %s" % [str(row[0]).left(44), " ".join(row.slice(1).map(
			func(mark: String) -> String: return mark.rpad(9)))])
	print("  %d edits written into the file, %d lines changed for %d moved" % _ops_total)
	await _step_attacks()


## Edits the thirty do not make by themselves: [name, path, how it is made,
## the sub-model's steps edited, heard in a Build together room].
const STEP_ATTACKS: Array = [
	["the fin, placed once mirrored", "res://src/dev/fixtures/stepops_wings.mpd", "", "fin.ldr", false],
	["the wing placed twice, in a room", "res://src/dev/fixtures/stepops_wings.mpd", "", "wing.ldr", true],
	["the plane's own steps, in a room", "res://src/dev/fixtures/stepops_wings.mpd", "", "-", true],
	["LPub's lines, in a room", "res://src/dev/fixtures/stepops_lpub.ldr", "", "", true],
	["8028-1 (placed twice), in a room", "res://vendor/omr/files/8028-1.mpd", "", "", true],
	["tabs, in a room", "res://src/dev/fixtures/kt_tabs.mpd", "", "-", true],
	# Live's save of kt3r_emptystep merged: its first step unturned, the
	# next turned by the ROTSTEP between them, so a merge of the two carries
	# the turn above the first's parts.
	["a turned step after an unturned one", "res://src/dev/fixtures/stepops_turned.ldr", "", "-",
		false],
]
## A step emptied by taking off its parts, then a step edit by it.
const STEP_EMPTIED: Array = [
	["LPub's lines", "res://src/dev/fixtures/stepops_lpub.ldr"],
	["CRLF line endings", "res://src/dev/fixtures/kt_crlf.mpd"],
	["6780-1", "res://vendor/omr/files/6780-1.mpd"],
]


func _step_attacks() -> void:
	print("\nstep edits the thirty do not make (stepops):")
	var rows: Array = []
	for entry: Array in STEP_ATTACKS:
		if not _ops_wanted(str(entry[0])):
			continue
		var text: String = _made(FileAccess.get_file_as_string(str(entry[1])), str(entry[2]))
		print("\n%s (%s)" % [entry[0], str(entry[1]).get_file()])
		var row: Array = [entry[0]]
		for op: String in STEP_OPS:
			row.append(await _step_op(str(entry[0]), text, op, str(entry[3]), bool(entry[4])))
		rows.append(row)
	for entry: Array in STEP_EMPTIED:
		if not _ops_wanted("%s, a step emptied" % entry[0]):
			continue
		var text: String = FileAccess.get_file_as_string(str(entry[1]))
		print("\n%s, a step emptied (%s)" % [entry[0], str(entry[1]).get_file()])
		var row: Array = ["%s, a step emptied" % entry[0]]
		for op: String in ["merge", "remove"]:
			row.append(await _emptied_op(str(entry[0]), text, op))
		rows.append(row)
	for entry: Array in STEP_EMPTIED:
		if not _ops_wanted("%s, a step put in, a part taken off" % entry[0]):
			continue
		var text: String = FileAccess.get_file_as_string(str(entry[1]))
		print("\n%s, a step put in, a part taken off (%s)" % [entry[0], str(entry[1]).get_file()])
		rows.append(["%s, a step put in, a part taken off" % entry[0],
			await _insert_then_delete(str(entry[0]), text)])
	print("\nstep edits the thirty do not make: lines changed / lines moved")
	for row: Array in rows:
		print("  %-44s %s" % [str(row[0]).left(44), " ".join(row.slice(1).map(
			func(mark: String) -> String: return mark.rpad(9)))])


## Whether step [param step] of [param section] has nothing in it but parts
## of its own: no copy of a sub-model, nothing the model holds unseen.
func _only_parts(section: String, step: int) -> bool:
	for item: Dictionary in AuthorSteps.items_of(_world, section, _store.scenery):
		if int(item["step"]) == step and not item.has("brick"):
			return false
	return true


## STEP_OPS_ONLY=a,b: only the rows whose name has one of them in it.
static func _ops_wanted(name: String) -> bool:
	var only: String = OS.get_environment("STEP_OPS_ONLY")
	if only.is_empty():
		return true
	for word: String in only.split(",", false):
		if name.contains(word):
			return true
	return false


## A step of the model's own emptied by taking off its parts (its STEP line
## stays, a step with nothing in it), then [param op] on the step before
## it: the edit writes its own STEP line and the emptied step's, nothing
## else. Undone, the file with the parts off; undone again, as opened.
func _emptied_op(name: String, text: String, op: String) -> String:
	await _open(text, name)
	_live_flow = false
	_own_flow = false
	var depth: int = _builder.history_depth()
	var unedited: String = _store.saved_text()
	var steps: Array = _ops_steps("")
	# A step of parts alone (no copy of a sub-model in it) with a step on
	# either side, from the middle out.
	var at: int = -1
	for d: int in steps.size():
		for k: int in [steps.size() / 2 - 1 - d, steps.size() / 2 - 1 + d]:
			if at < 0 and k >= 0 and k + 2 < steps.size() and not (steps[k + 1][1] as Array).is_empty() \
					and _only_parts("", int(steps[k + 1][0])):
				at = k
	if at < 0:
		print("  --  %d steps, none fit" % steps.size())
		return "--"
	var s0: Array = steps[at]
	_builder.clear_selection()
	for brick_id: int in steps[at + 1][1]:
		_builder.select_brick(brick_id, true)
	var taken: int = _builder.remove_selection()
	await _frames(4)
	var emptied: String = _store.saved_text()
	var deep: int = _builder.history_depth()
	_check("%d parts of step %d taken off: %d lines changed" % [taken, int(steps[at + 1][0]),
		_diff_size(unedited.split("\n"), emptied.split("\n"))], taken > 0 and _store.get("last_whole") == "")
	var said: String = _shell.change_steps("merge" if op == "merge" else "delete", [], _ops_step("", s0))
	await _frames(4)
	var edited: String = _store.saved_text()
	var whole: String = str(_store.get("last_whole"))
	var changed: int = _diff_size(_own_lines(emptied), _own_lines(edited))
	var moved: int = 1 + _empty_steps(emptied) + _turn_moves(text.split("\n"),
		s0[1] if op == "remove" else steps[mini(at + 2, steps.size() - 1)][1])
	var rest: Array = _rest_unlike(emptied, edited, PackedStringArray())
	var ok: bool = _check("%s step %d (\"%s\"): %s, %d lines changed for %d moved%s" % [op, int(s0[0]),
		said.get_slice("\n", 0).left(70), "patched" if whole.is_empty() else "as live writes it (%s)" % whole,
		changed, moved, ("; not byte for byte: " + " | ".join(rest)) if not rest.is_empty() else ""],
		whole.is_empty() and rest.is_empty() and changed <= moved)
	if not ok or OS.get_environment("STEP_OPS_SHOW") == "1":
		print("        " + "\n        ".join(_lines_unlike(emptied, edited)))
	await _back_to(deep)
	ok = _hard("...undone: the parts off, as before the step edit", _store.saved_text() == emptied) and ok
	await _back_to(depth)
	ok = _hard("...undone again: the file as it was opened", _store.saved_text() == unedited) and ok
	_builder.redo()
	_builder.redo()
	await _frames(4)
	ok = _check("...redone twice: the step edit's file again", _store.saved_text() == edited) and ok
	var mark: String = "%d/%d" % [changed, moved]
	return mark if ok else "FAIL " + mark


## A step put in after a step, holding the middle part of the next of three
## parts or more; then that step's last part taken off (streview). The file's
## step now went two ways, one part each: the half with its first part stays
## its step, so the lines above that part (LPub's INSERT PAGE) stay with it,
## and the take-off changes its own line alone. Undone twice, as opened.
func _insert_then_delete(name: String, text: String) -> String:
	await _open(text, name)
	_live_flow = false
	_own_flow = false
	var depth: int = _builder.history_depth()
	var unedited: String = _store.saved_text()
	var steps: Array = _ops_steps("")
	var at: int = -1
	for d: int in steps.size():
		for k: int in [steps.size() / 2 - 1 - d, steps.size() / 2 - 1 + d]:
			if at < 0 and k >= 0 and k + 1 < steps.size() and (steps[k + 1][1] as Array).size() >= 3 \
					and _only_parts("", int(steps[k + 1][0])):
				at = k
	if at < 0:
		print("  --  %d steps, none fit" % steps.size())
		return "--"
	var b1: Array = steps[at + 1][1]
	# Its first part's line, as the file has it (Placement.line counts from 0).
	var read: PackedStringArray = text.split("\n")
	var first: String = read[_line_of(int(b1[0]))] if _line_of(int(b1[0])) < read.size() else ""
	if not first.begins_with("1 "):
		first = ""
	var said: String = _shell.change_steps("new", [b1[b1.size() / 2]], _ops_step("", steps[at]))
	await _frames(4)
	var inserted: String = _store.saved_text()
	var deep: int = _builder.history_depth()
	_select_only([b1[b1.size() - 1]])
	var taken: int = _builder.remove_selection()
	await _frames(4)
	var edited: String = _store.saved_text()
	var whole: String = str(_store.get("last_whole"))
	var changed: int = _diff_size(_own_lines(inserted), _own_lines(edited))
	var above: Callable = func(saved: String) -> String:
		var lines: PackedStringArray = _own_lines(saved)
		var n: int = lines.find(first)
		return lines[n - 1] if n > 0 else "(none)"
	var done: String = "a step put in after step %d (\"%s\"), then %d part of the next taken off" % [
		int(steps[at][0]), said.get_slice("\n", 0).left(60), taken]
	var seen: String = "%s, %d lines changed for 1; above its first part (%s) \"%s\", was \"%s\"" % [
		"patched" if whole.is_empty() else "as live writes it (%s)" % whole, changed, first.left(30),
		str(above.call(edited)).left(40), str(above.call(unedited)).left(40)]
	var ok: bool = _check(done + ": " + seen,
		taken == 1 and whole.is_empty() and changed <= 1 and not first.is_empty()
		and above.call(edited) == above.call(unedited))
	if not ok or OS.get_environment("STEP_OPS_SHOW") == "1":
		print("        " + "\n        ".join(_lines_unlike(inserted, edited)))
	await _back_to(deep)
	ok = _hard("...undone: the step put in, as before the take-off", _store.saved_text() == inserted) and ok
	await _back_to(depth)
	ok = _hard("...undone again: the file as it was opened", _store.saved_text() == unedited) and ok
	_builder.redo()
	_builder.redo()
	await _frames(4)
	ok = _check("...redone twice: the take-off's file again", _store.saved_text() == edited) and ok
	var mark: String = "%d/1" % changed
	return mark if ok else "FAIL " + mark


## [param op] on [param text] opened afresh, in the steps of the sub-model
## [param want] ("" the first placed twice with four steps or more, else the
## model's; "-" the model's): saved, undone, redone and opened again. Its
## mark: "changed/moved", "B ..." where live's write wrote it, FAIL, or
## "--" where the file has no steps for it.
func _step_op(name: String, text: String, op: String, want: String, room: bool = false) -> String:
	await _open(text, name)
	_live_flow = false
	_own_flow = false
	var depth: int = _builder.history_depth()
	var unedited: String = _store.saved_text()
	if unedited != text and op == STEP_OPS[0]:
		print("  note: saved unedited, %d lines unlike the file: %s" % [_diff_size(text.split("\n"),
			unedited.split("\n")), " | ".join(_lines_unlike(text, unedited))])
	var section: String = _ops_section(want, op)
	var steps: Array = _ops_steps(section)
	var at: int = _ops_pick(steps, op)
	if at < 0:
		print("  --  %s: %d steps of %s, none fit" % [op, steps.size(), "the model" if section.is_empty() else section])
		return "--"
	var s0: Array = steps[at]
	var s1: Array = steps[mini(at + 1, steps.size() - 1)]
	var s2: Array = steps[mini(at + 2, steps.size() - 1)]
	var bricks0: Array = s0[1]
	var bricks1: Array = s1[1]
	var ids: Array = []
	var on: Instructions.Step = null
	var verb: String = op
	match op:
		"insert":
			ids = [bricks1[bricks1.size() / 2]]
			on = _ops_step(section, s0)
			verb = "new"
		"split":
			ids = bricks0.slice(bricks0.size() / 2)
			on = _ops_step(section, s0)
			verb = "new"
		"remove":
			on = _ops_step(section, s1)
			verb = "delete"
		"merge":
			on = _ops_step(section, s0)
		"move":
			ids = [bricks0[bricks0.size() / 2]]
			on = _ops_step(section, s2)
			verb = "to"
	var source: SourceFile = _store.call("_live_source")
	var moved_lines: int = 0
	var chosen := PackedStringArray()      ## the selection's lines, those bound to them too
	var file_lines: PackedStringArray = text.split("\n")
	# A step taken out, or merged, past a step of only what the model holds
	# and does not show: its parts' lines go above that step.
	var carried: Array = ids
	if op in ["remove", "merge"] and int(s1[0]) - int(s0[0]) > 1:
		carried = bricks1
	for brick_id: int in carried:
		var origin: String = str(_world.get_brick(brick_id).origin)
		var line: int = origin.get_slice("/", origin.get_slice_count("/") - 1).to_int()
		var from: int = source._bound_from[line] if source != null and line < source._bound_from.size() else line
		for k: int in range(from, line + 1):
			chosen.append(file_lines[k])
			moved_lines += 1
	var empty: int = _empty_steps(text)
	var said: String = _shell.change_steps(verb, ids, on)
	await _frames(4)
	var edited: String = _store.saved_text()
	if edited == unedited:
		_check("%s: the app made no edit (\"%s\")" % [op, said.get_slice("\n", 0).left(90)], false)
		await _back_to(depth)
		return "FAIL none"
	var whole: String = str(_store.get("last_whole"))
	var state: Dictionary = _state()
	# KEEP_TEXT_SAVED=DIR: each file as this build saved it, for another
	# build to open (_saved_elsewhere).
	var out_dir: String = OS.get_environment("KEEP_TEXT_SAVED")
	if not out_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(out_dir)
		var file := FileAccess.open(out_dir.path_join("%02d_%s.mpd" % [_ops_rows.size(), op]),
			FileAccess.WRITE)
		file.store_string(edited)
		file.close()
	# The file's own lines: the app's (a name a save gives someone else's
	# file, "0 !BRICKWORKS TITLE") are said apart.
	var changed: int = _diff_size(_own_lines(text), _own_lines(edited))
	var app_lines: int = _diff_size(text.split("\n"), edited.split("\n")) - changed
	# A step taken out, or merged into the one before, that a ROTSTEP turned:
	# the turn goes up to the STEP line starting the step they are in now.
	var turned: int = _turn_moves(file_lines, bricks1) if op in ["remove", "merge"] else 0
	var moved: int = 2 * moved_lines + 1 + empty + turned
	var rest: Array = _rest_unlike(text, edited, chosen)
	var where: String = "in %s's steps %d to %d" % ["the model" if section.is_empty() else section,
		int(s0[0]), int(s2[0])]
	var mark: String = "%d/%d" % [changed, moved]
	var ok: bool = _check("%s %s (\"%s\"): %s, %d lines changed for %d moved (and %d of the app's)%s" % [
		op, where, said.get_slice("\n", 0).left(70),
		"patched" if whole.is_empty() else "as live writes it (%s)" % whole, changed, moved, app_lines,
		("; not byte for byte: " + " | ".join(rest.slice(0, 3))) if not rest.is_empty() else ""],
		whole.is_empty() and rest.is_empty() and changed <= moved)
	if not ok or OS.get_environment("STEP_OPS_SHOW") == "1":
		print("        " + "\n        ".join(_lines_unlike(text, edited)))
	if whole.is_empty():
		_ops_total[0] += 1
		_ops_total[1] += changed
		_ops_total[2] += moved
	else:
		mark = "B " + mark
	await _back_to(depth)
	var undone: String = _store.saved_text()
	ok = _hard("...undone: the file as it was opened, byte for byte (%d lines changed)"
		% _diff_size(unedited.split("\n"), undone.split("\n")), undone == unedited) and ok
	_builder.redo()
	await _frames(4)
	var redone: String = _store.saved_text()
	ok = _check("...redone: the edit's file again (%d lines changed)"
		% _diff_size(edited.split("\n"), redone.split("\n")), redone == edited) and ok
	if room:
		ok = await _heard_in_room(depth, edited) and ok
	await _reopened("...opened again", edited, name, state)
	return mark if ok else "FAIL " + mark


## The edit undone and heard back as a Build together room hears another
## side's (Together._put): each part's step set, the copies' steps and the
## steps' looks given, past the builder's history. The save is the edit's.
func _heard_in_room(depth: int, edited: String) -> bool:
	var steps: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		steps[brick.id] = brick.step
	var units: Dictionary = _world.unit_steps.duplicate(true)
	var looks: Dictionary = _world.step_looks.duplicate(true)
	await _back_to(depth)
	for brick: BrickWorld.Brick in _world.bricks():
		if steps.has(brick.id):
			brick.step = int(steps[brick.id])
	_world.unit_steps = units
	_world.step_looks = looks
	await _frames(2)
	var heard: String = _store.saved_text()
	return _check("...heard in a Build together room (each part's step set as Together._put sets "
		+ "it): the edit's file (%d lines changed)" % _diff_size(edited.split("\n"), heard.split("\n")),
		heard == edited)


## Saved by another build and back (stepops): each file of [param dir] (as
## KEEP_TEXT_SAVED wrote them, an edit's save) opened here and saved
## unedited, byte for byte, then two of its steps merged and the merge
## undone: the merge one STEP line, the undo the file again.
func _saved_elsewhere(dir: String) -> void:
	print("\nfiles another build saved after a step edit, opened here (stepops):")
	var names: Array = Array(DirAccess.get_files_at(dir))
	names.sort()
	var same: int = 0
	var merged: int = 0
	for file_name: String in names:
		var text: String = FileAccess.get_file_as_string(dir.path_join(file_name))
		await _open(text, file_name)
		var unedited: String = _store.saved_text()
		# Its own lines: the app's TITLE line says the name it was opened
		# under, here the file's, and is the app's (as _step_op counts).
		var own: int = _diff_size(_own_lines(text), _own_lines(unedited))
		var all: int = _diff_size(text.split("\n"), unedited.split("\n"))
		var kept: bool = _hard("%s (%d lines) saved unedited: its own lines byte for byte "
			% [file_name, text.split("\n").size()] + "(%d lines changed, and %d of the app's)"
			% [own, maxi(all - own, 0)], _own_lines(unedited) == _own_lines(text))
		same += 1 if kept else 0
		if OS.get_environment("KEEP_TEXT_OPEN_ONLY_SAVE") == "1":
			continue
		var mark: String = await _step_op(file_name, text, "merge", "")
		merged += 1 if not mark.begins_with("FAIL") else 0
	print("  %d of %d saved byte for byte, %d of %d merged as their own change" % [same, names.size(),
		merged, names.size()])


## The section whose steps [param op] edits: [param want] by name, the
## model's for "-", else the first copy of a sub-model placed twice or more
## with steps of its own that fit ([method _ops_pick]), else the model's,
## else the sub-model with the most steps that fit.
func _ops_section(want: String, op: String) -> String:
	if want == "-":
		return ""
	var paths: Array = AuthorSteps.paths_in(_world, _store.scenery).keys()
	paths.sort()
	var copies: Dictionary = {}
	for path: String in paths:
		var kind: String = Assemblies.definition(Assemblies.leaf(path))
		copies[kind] = int(copies.get(kind, 0)) + 1
	for path: String in paths:
		var kind: String = Assemblies.definition(Assemblies.leaf(path))
		if AuthorSteps.in_parent(_world, path) or AuthorSteps.home(_world, path) != path:
			continue
		if not want.is_empty() and kind.to_lower() != want.to_lower():
			continue
		if (want.is_empty() and int(copies[kind]) < 2) or _ops_pick(_ops_steps(path), op) < 0:
			continue
		return path
	if not want.is_empty() or _ops_pick(_ops_steps(""), op) >= 0:
		return ""
	var best: String = ""
	var most: int = 0
	for path: String in paths:
		if AuthorSteps.in_parent(_world, path) or AuthorSteps.home(_world, path) != path:
			continue
		var steps: Array = _ops_steps(path)
		if _ops_pick(steps, op) >= 0 and steps.size() > most:
			most = steps.size()
			best = path
	return best


## The steps of [param section] a person sees, in order: [step, its parts'
## ids in their lines' order].
func _ops_steps(section: String) -> Array:
	var by_step: Dictionary = {}
	for item: Dictionary in AuthorSteps.items_of(_world, section, _store.scenery):
		if item.has("unseen"):
			continue
		var step: int = int(item["step"])
		if not by_step.has(step):
			by_step[step] = []
		if item.has("brick"):
			(by_step[step] as Array).append(int(item["brick"]))
	var out: Array = []
	var order: Array = by_step.keys()
	order.sort()
	for step: int in order:
		var bricks: Array = by_step[step]
		bricks.sort_custom(func(a: int, b: int) -> bool: return _line_of(a) < _line_of(b))
		out.append([step, bricks])
	return out


func _line_of(brick_id: int) -> int:
	var origin: String = str(_world.get_brick(brick_id).origin)
	return origin.get_slice("/", origin.get_slice_count("/") - 1).to_int() if not origin.is_empty() else 1 << 30


## The step of [param steps] [param op] starts at, from the middle out, or
## -1 for none: a step put in after it holds a part of the next, of two
## parts or more; it split, of two parts or more; the next taken out into
## it, or merged into it; a part of it, of two or more, moved two steps on.
static func _ops_pick(steps: Array, op: String) -> int:
	var middle: int = steps.size() / 2 - 1
	for d: int in steps.size():
		for k: int in [middle - d, middle + d]:
			if k < 0 or k + 1 >= steps.size():
				continue
			var here: int = (steps[k][1] as Array).size()
			var next: int = (steps[k + 1][1] as Array).size()
			match op:
				"insert":
					if next >= 2:
						return k
				"split":
					if here >= 2:
						return k
				"remove", "merge":
					return k
				"move":
					if here >= 2 and k + 2 < steps.size():
						return k
	return -1


static func _ops_step(section: String, step: Array) -> Instructions.Step:
	var at := Instructions.Step.new()
	at.authored_in = section
	at.authored_step = int(step[0])
	at.number = int(step[0]) + 1
	at.brick_ids = PackedInt64Array(step[1] as Array)
	return at


## How many steps of [param text] have no part in them before its last part
## of their section: the steps an edit numbers again (AuthorSteps._tidy).
static func _empty_steps(text: String) -> int:
	var out: int = 0
	var empty_run: int = 0
	var any: bool = false
	for line: String in text.split("\n"):
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() in ["FILE", "NOFILE"]:
			empty_run = 0
			any = false
		elif words.size() >= 2 and words[0] == "0" and words[1].to_upper() in ["STEP", "ROTSTEP"]:
			if not any:
				empty_run += 1
			any = false
		elif words.size() >= 15 and words[0] == "1":
			out += empty_run
			empty_run = 0
			any = true
	return out


## The lines of [param was] that [param now] has not in their order, each
## section's alike: every line but the STEP lines and the app's own, as
## many out of place as [param chosen] has (the parts the edit moved, and
## the lines bound to them: where a step's two parts went two ways, either
## is the one moved); [] when no more.
static func _rest_unlike(was: String, now: String, chosen: PackedStringArray) -> Array:
	if _diff_size(PackedStringArray(_rest_of(was, PackedStringArray())),
			PackedStringArray(_rest_of(now, PackedStringArray()))) <= 2 * chosen.size():
		return []
	var a: Array = _rest_of(was, chosen)
	var b: Array = _rest_of(now, chosen)
	var out: Array = []
	for n: int in maxi(a.size(), b.size()):
		var x: String = str(a[n]) if n < a.size() else "(none)"
		var y: String = str(b[n]) if n < b.size() else "(none)"
		if x != y:
			out.append("%s, now %s" % [x.strip_edges().left(50), y.strip_edges().left(50)])
			break
	return out


static func _rest_of(text: String, chosen: PackedStringArray) -> Array:
	var skip: Dictionary = {}
	for line: String in chosen:
		skip[line.trim_suffix("\r")] = true
	var out: Array = []
	var lines: PackedStringArray = text.split("\n")
	for n: int in lines.size():
		var line: String = lines[n]
		var bare: String = line.trim_suffix("\r")
		var words: PackedStringArray = LdrModel._fields(bare.strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() in ["STEP", "ROTSTEP"]:
			continue
		if bare.begins_with("0 !BRICKWORKS") or skip.has(bare):
			continue
		# A last line with no end: as the line it is, ended or not.
		out.append(bare if n == lines.size() - 1 or n == lines.size() - 2 else line)
	return out


## What a save changed, to read in the log: each line of [param was] the
## save has not got ("-", with its number) and each it has that [param was]
## has not ("+"), as many times as each is short, up to 12.
static func _lines_unlike(was: String, now: String) -> Array:
	var a: PackedStringArray = was.split("\n")
	var b: PackedStringArray = now.split("\n")
	var count: Dictionary = {}
	for line: String in a:
		count[line] = int(count.get(line, 0)) + 1
	for line: String in b:
		count[line] = int(count.get(line, 0)) - 1
	var out: Array = []
	for n: int in a.size():
		if int(count.get(a[n], 0)) > 0 and out.size() < 12:
			count[a[n]] = int(count[a[n]]) - 1
			out.append("- %d: %s" % [n + 1, a[n].c_escape().left(90)])
	for n: int in b.size():
		if int(count.get(b[n], 0)) < 0 and out.size() < 12:
			count[b[n]] = int(count[b[n]]) + 1
			out.append("+ %d: %s" % [n + 1, b[n].c_escape().left(90)])
	if out.is_empty():
		out.append("(the same lines, in another order)")
	return out


## 2 where the step of [param bricks] starts with a ROTSTEP that turns
## (the lines of [param lines]): taken out or merged into the step before,
## its turn goes up to that step's STEP line, a line out and one changed;
## else 0.
func _turn_moves(lines: PackedStringArray, bricks: Array) -> int:
	var first: int = 1 << 30
	for brick_id: int in bricks:
		first = mini(first, _line_of(brick_id))
	for n: int in range(mini(first, lines.size()) - 1, -1, -1):
		var words: PackedStringArray = LdrModel._fields(lines[n].strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() in ["STEP", "ROTSTEP", "FILE"]:
			return 2 if words[1].to_upper() == "ROTSTEP" and words.size() > 2 \
				and words[2].to_upper() != "END" else 0
	return 0


## [param text]'s lines but the app's own ("0 !BRICKWORKS").
static func _own_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in text.split("\n"):
		if not line.begins_with("0 !BRICKWORKS"):
			out.append(line)
	return out


## How many lines a diff of [param a] and [param b] gives: those taken out
## and those put in (Myers), after their common start and end.
static func _diff_size(a: PackedStringArray, b: PackedStringArray) -> int:
	var start: int = 0
	while start < a.size() and start < b.size() and a[start] == b[start]:
		start += 1
	var end_a: int = a.size()
	var end_b: int = b.size()
	while end_a > start and end_b > start and a[end_a - 1] == b[end_b - 1]:
		end_a -= 1
		end_b -= 1
	var n: int = end_a - start
	var m: int = end_b - start
	if n == 0 or m == 0:
		return n + m
	var most: int = mini(n + m, 4000)
	var offset: int = most + 1
	var v := PackedInt32Array()
	v.resize(2 * most + 3)
	v.fill(0)
	for d: int in most + 1:
		for k: int in range(-d, d + 1, 2):
			var x: int
			if k == -d or (k != d and v[offset + k - 1] < v[offset + k + 1]):
				x = v[offset + k + 1]
			else:
				x = v[offset + k - 1] + 1
			var y: int = x - k
			while x < n and y < m and a[start + x] == b[start + y]:
				x += 1
				y += 1
			v[offset + k] = x
			if x >= n and y >= m:
				return d
	return most
