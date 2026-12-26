## The Model tab lists someone else's file's sub-models, each once
## (APP_UX15 F6, modeltree).
##
##   godot --headless --path . --script src/dev/modeltree_probe.gd
##
## Round fifteen walked an LDraw expert opening their .mpd: the Model tab was
## a tally of copies sorted by title ("a wheels", "a wheels (copy 2)", "m
## cab", "Z Chassis"), the sub-model nothing places was nowhere, no part row
## said its number, and 5540 said "Model 358" where the inspector said "252
## parts". On the app as a person has it (main.tscn, the Model tab shown):
## - expert_order.mpd (CRLF, odd names, made for round fifteen): its rows the
##   file's sections in its order, by their FILE names, "Z Chassis.ldr ×2",
##   "m cab.ldr", "a wheels.ldr ×2", "spare parts.ldr (not placed)", and no
##   row "(copy"; a sub-model placed twice has its two copies under it, each
##   said by where it is placed ("in Tow Truck.ldr, line 9", "in m cab.ldr,
##   line 42"); the loose plates' row "3024 Plate 1×1"; its row pressed
##   selects every copy's parts, a copy's row that copy's, and a double click
##   edits inside its first copy; no line over the tree (parts and lines are
##   one count); outside the tab a copy is named as the tab names it: the
##   status line "Z Chassis.ldr in m cab.ldr selected", "Editing Z Chassis.ldr
##   in Tow Truck.ldr", the path over the model Tow Truck › m cab.ldr ›
##   Z Chassis.ldr, the row's menu "Export “Z Chassis.ldr” as its own file…";
## - "spare parts.ldr" pressed opens it alone in a tab of its own, its one
##   3001 and nothing more; moved there, the file it exports is the file
##   with that one line changed, every other byte as it was, CRLF kept, and
##   the tab it came from exports the file as it was;
## - 5540-1_Plane.mpd: "252 parts · 358 LDraw lines" over the tree, its root
##   row 252, the hoses one part each;
## - 10179-1.mpd: no row "(copy", one row a sub-model, its tree worked out in
##   a time said;
## - the castle (the app's own file): the tree of copies as before, a part
##   row with its number.
extends SceneTree

var _main: Node
var _shell: Shell
var _store: ModelStore
var _bar: ModelBar
var _outliner: Outliner
var _tree: Tree
var _failures: int = 0

const PLANE := "res://vendor/omr/files/5540-1_Plane.mpd"
const FALCON := "res://vendor/omr/files/10179-1.mpd"
const CASTLE := "res://models/castle.ldr"

## expert_order.mpd as round fifteen made it (bench/results/uxplan15-
## 2026-12-25/files), its lines ended CRLF.
const ORDER: Array[String] = [
	"0 FILE Tow Truck.ldr",
	"0 Tow Truck",
	"0 Name: Tow Truck.ldr",
	"0 Author: Test Builder [tester]",
	"0 !LDRAW_ORG Unofficial_Model",
	"0 !LICENSE Licensed under CC BY 4.0 : see CAreadme.txt",
	"0 !THEME Town",
	"",
	"1\t16\t0 0 0\t1 0 0 0 1 0 0 0 1\tZ Chassis.ldr",
	"0 STEP",
	"1 16 0 -32 0 1 0 0 0 1 0 0 0 1 m cab.LDR   ",
	"0 STEP",
	"0 // an empty step follows",
	"0 STEP",
	"0 !LPUB BUILD_MOD BEGIN \"Lights\"",
	"1 46 0 -56 -30 1 0 0 0 1 0 0 0 1 3024.dat",
	"0 !LPUB BUILD_MOD END_MOD",
	"1 47 0 -56 -30 1 0 0 0 1 0 0 0 1 3024.dat",
	"0 !LPUB BUILD_MOD END",
	"0 STEP",
	"1 16 0 -8 60 1 0 0 0 1 0 0 0 1 a wheels.ldr",
	"1 16 0 -8 -60 1 0 0 0 1 0 0 0 1 A Wheels.ldr",
	"0 STEP",
	"",
	"0 FILE Z Chassis.ldr",
	"0 Z Chassis",
	"0 Name: Z Chassis.ldr",
	"0 Author: Test Builder [tester]",
	"0 !LDRAW_ORG Unofficial_Model",
	"1 72 0 0 0 1 0 0 0 1 0 0 0 1 3034.dat",
	"1 72 0 0 40 1 0 0 0 1 0 0 0 1 3034.dat",
	"0 STEP",
	"1 0 0 -8 0 1 0 0 0 1 0 0 0 1 3795.dat",
	"0 STEP",
	"",
	"0 FILE m cab.ldr",
	"0 m cab",
	"0 Name: m cab.ldr",
	"0 Author: Test Builder [tester]",
	"0 !LDRAW_ORG Unofficial_Model",
	"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
	"1 4 0 -24 0 1 0 0 0 1 0 0 0 1 z chassis.ldr",
	"1 47 0 -48 0 1 0 0 0 1 0 0 0 1 3069b.dat",
	"0 STEP",
	"",
	"0 FILE a wheels.ldr",
	"0 a wheels",
	"0 Name: a wheels.ldr",
	"0 Author: Test Builder [tester]",
	"0 !LDRAW_ORG Unofficial_Model",
	"1 16 -30 0 0 0 0 1 0 1 0 -1 0 0 4600.dat",
	"1 0 -45 0 0 0 0 -1 0 1 0 1 0 0 4624.dat",
	"1 0 45 0 0 0 0 1 0 1 0 -1 0 0 4624.dat",
	"0 STEP",
	"",
	"0 FILE spare parts.ldr",
	"0 spare parts (never placed)",
	"0 Name: spare parts.ldr",
	"0 Author: Test Builder [tester]",
	"0 !LDRAW_ORG Unofficial_Model",
	"1 14 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
	"0 STEP",
	"",
]


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	root.size = Vector2i(1400, 900)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	Download.folder = OS.get_user_data_dir().path_join("downloads")
	DirAccess.make_dir_recursive_absolute(Download.folder)
	var order: String = "\r\n".join(ORDER)
	await _order(order)
	await _alone(order)
	await _plane()
	await _falcon()
	await _castle()
	print("\nmodeltree: %d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


# -- expert_order.mpd ----------------------------------------------------------


func _order(order: String) -> void:
	print("expert_order.mpd")
	await _open_text(order, "Tow Truck")
	await _show_tree()
	var top: TreeItem = _tree.get_root()
	if not _check("the tree is drawn", top != null):
		return
	_check("its root row is the model's file, \"Tow Truck.ldr\" (got \"%s\")" % _said(top),
		_said(top) == "Tow Truck.ldr")
	var names: Array[String] = []
	for row: TreeItem in top.get_children():
		if not str(row.get_metadata(0)).begins_with(Outliner.KIND):
			names.append(_said(row))
	var wanted: Array[String] = ["Z Chassis.ldr ×2", "m cab.ldr", "a wheels.ldr ×2",
		"spare parts.ldr (not placed)"]
	_check("its sub-models in the file's order by their FILE names: %s (got %s)" % [wanted, names],
		names == wanted)
	_check("no row says \"(copy\"", not _every_said(top).any(func(words: String) -> bool:
		return words.contains("(copy")))
	var chassis: TreeItem = _row_said(top, "Z Chassis.ldr ×2")
	var uses: Array[String] = []
	if chassis != null:
		for row: TreeItem in chassis.get_children():
			uses.append(_said(row))
	_check("Z Chassis's two copies under it, by where each is placed (got %s)" % [uses],
		uses == ["in Tow Truck.ldr, line 9", "in m cab.ldr, line 42"])
	_check("its copies' row starts folded", chassis != null and chassis.collapsed)
	var wheels: TreeItem = _row_said(top, "a wheels.ldr ×2")
	var wheel_uses: Array[String] = []
	if wheels != null:
		for row: TreeItem in wheels.get_children():
			wheel_uses.append(_said(row))
	_check("a wheels's two copies, lines 21 and 22 (got %s)" % [wheel_uses],
		wheel_uses == ["in Tow Truck.ldr, line 21", "in Tow Truck.ldr, line 22"])
	var plates: TreeItem = _row_said(top, "3024 Plate 1×1")
	_check("the loose plates' row says their number, \"3024 Plate 1×1\" (got %s)"
		% [_every_said(top).filter(func(words: String) -> bool: return words.contains("Plate"))],
		plates != null and plates.get_text(Outliner.COUNT) == "×2")
	var note: Label = _outliner.get("_lines_note") as Label
	_check("no line over the tree where parts and lines are one count (%s)"
		% (note.text if note != null else "no such line"), note != null and not note.visible)
	# Pressed: every copy of Z Chassis selected; a copy's row, that copy's.
	# Rows are found again before each use, never held over a frame: the tree
	# is drawn again (its rows freed) whenever the selection changes.
	if chassis != null:
		await _press("Z Chassis.ldr ×2")
		var builder: Builder = _main.get("_builder")
		_check("Z Chassis.ldr pressed selects both copies' 6 parts (got %d)" % builder.selection.size(),
			builder.selection.size() == 6)
		await _settle()
		chassis = _row_said(_tree.get_root(), "Z Chassis.ldr ×2")
		_check("its row stays chosen", chassis != null and _tree.get_selected() == chassis)
		if chassis == null:
			return
		chassis.collapsed = false
		await _press("in m cab.ldr, line 42")
		_check("its second copy's row selects that copy's 3 parts (got %d)" % builder.selection.size(),
			builder.selection.size() == 3)
		# Named outside the tab as the tab names it, never "(copy 2)".
		await _frames(6)
		var said: String = _shell.status.message.text
		_check("the status line names that copy \"Z Chassis.ldr in m cab.ldr\" (\"%s\")" % said,
			said.begins_with("Z Chassis.ldr in m cab.ldr selected") and not said.contains("(copy"))
		await _settle()
		chassis = _row_said(_tree.get_root(), "Z Chassis.ldr ×2")
		var first_path: String = str(chassis.get_child(0).get_metadata(0))
		var second_path: String = str(chassis.get_child(1).get_metadata(0))
		await _press("Z Chassis.ldr ×2", true)
		var assemblies: Assemblies = _shell.assemblies
		_check("a double click on Z Chassis.ldr edits inside its first copy (%s, got %s)"
			% [first_path, assemblies.entered], assemblies.entered == first_path)
		said = _shell.status.message.text
		_check("...said \"Editing Z Chassis.ldr in Tow Truck.ldr\" (\"%s\")" % said,
			said.begins_with("Editing Z Chassis.ldr in Tow Truck.ldr") and not said.contains("(copy"))
		# The path over the model, inside the copy in m cab: each step by its file.
		assemblies.enter(second_path)
		await _frames(8)
		var words: PackedStringArray = _shell.banner.path_words()
		_check("inside the copy in m cab, the path over the model reads Tow Truck › m cab.ldr › Z Chassis.ldr (%s)"
			% " › ".join(words), words.size() == 3 and words[1] == "m cab.ldr" and words[2] == "Z Chassis.ldr")
		assemblies.enter("")
		await _frames(6)
		# Two copies in one sub-model: which of them all, and the inspector's
		# head says the same.
		var wheel_row: TreeItem = _row_said(_tree.get_root(), "a wheels.ldr ×2")
		if wheel_row != null:
			wheel_row.collapsed = false
		await _press("in Tow Truck.ldr, line 22")
		await _frames(6)
		said = _shell.status.message.text
		_check("a copy beside another of its sub-model: \"a wheels.ldr, 2 of 2 selected\" (\"%s\")" % said,
			said.begins_with("a wheels.ldr, 2 of 2 selected"))
		# The inspector's head for that selection, as it draws one (folded at
		# this size, it is drawn when opened).
		var chosen_path: String = str(_tree.get_selected().get_metadata(0)) if _tree.get_selected() != null else ""
		if _shell.inspector != null and not chosen_path.is_empty():
			_shell.inspector.call("_show_assembly", chosen_path, 3)
		var head: Label = _shell.inspector.get("_title") as Label if _shell.inspector != null else null
		_check("...and the inspector's head says \"a wheels.ldr, 2 of 2\" (\"%s\")"
			% (head.text if head != null else "no head"), head != null and head.text == "a wheels.ldr, 2 of 2")
		_check("...and a session's name for it is the same (Assemblies.label: \"%s\")"
			% Assemblies.label(str(_tree.get_selected().get_metadata(0)) if _tree.get_selected() != null else ""),
			_tree.get_selected() != null and Assemblies.label(str(_tree.get_selected().get_metadata(0)))
			== "a wheels.ldr, 2 of 2")
		# The row's menu: its sub-model's file by name.
		_outliner.open_row_menu(second_path, Vector2(80, 200))
		await _frames(4)
		var item: String = _outliner.row_menu.get_item_text(0) if _outliner.row_menu != null else ""
		_check("the copy's row menu reads \"Export “Z Chassis.ldr” as its own file…\" (\"%s\")" % item,
			item == "Export “Z Chassis.ldr” as its own file…")
		if _outliner.row_menu != null:
			_outliner.row_menu.hide()
		await _frames(4)


## "spare parts.ldr" pressed: alone in a tab of its own, its 3001; an edit
## there exported into its own section, the rest of the file as it was.
func _alone(order: String) -> void:
	print("spare parts.ldr, opened alone")
	var docs: DocumentManager = _main.get("_docs")
	var before_tabs: int = docs.views.size()
	var parent_store: ModelStore = _main.get("_store")
	var parent_text: String = await parent_store.text_for_file("Tow Truck", "Exporting", parent_store.model_now())
	_check("the file opened and exported unedited is the file, byte for byte", parent_text == order)
	await _settle()
	var top: TreeItem = _tree.get_root()
	var spare: TreeItem = _row_said(top, "spare parts.ldr (not placed)") if top != null else null
	if not _check("its row is there to press", spare != null):
		return
	await _press("spare parts.ldr (not placed)")
	for _n: int in 600:
		await process_frame
		var shown: ModelStore = _main.get("_store")
		if docs.views.size() > before_tabs and shown != parent_store and not shown.laying \
				and _main.get("_world").brick_count() > 0:
			break
	await _frames(30)
	_check("it opened in a tab of its own (tabs %d -> %d)" % [before_tabs, docs.views.size()],
		docs.views.size() == before_tabs + 1)
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	var bricks: Array = world.bricks()
	_check("alone: its one 3001 in yellow and nothing more (got %s)" % [bricks.map(
		func(b: BrickWorld.Brick) -> String: return "%s/%d" % [b.part_id, b.color_code])],
		bricks.size() == 1 and (bricks[0] as BrickWorld.Brick).part_id == "3001"
		and (bricks[0] as BrickWorld.Brick).color_code == 14)
	await _show_tree()
	_check("its tab's root row is \"spare parts.ldr\" (got \"%s\")" % _said(_tree.get_root()),
		_tree.get_root() != null and _said(_tree.get_root()) == "spare parts.ldr")
	var unedited: String = await store.text_for_file(store.title, "Exporting", store.model_now())
	_check("exported unedited, it is the whole file, byte for byte", unedited == order)
	var bar: ModelBar = _main.get("_bar")
	_check("Export names it a file of sub-models (%s)" % bar.ldraw_extension(), bar.ldraw_extension() == ".mpd")
	if bricks.size() != 1:
		return
	# Moved two studs along X, as a typed move does.
	var builder: Builder = _main.get("_builder")
	var brick: BrickWorld.Brick = bricks[0]
	builder.selection.clear()
	builder.selection[brick.id] = true
	builder.selection_changed.emit(1)
	await _frames(2)
	_check("moved two studs along X", builder.move_selection_by(Vector3(40.0, 0.0, 0.0)) > 0)
	await _frames(10)
	var edited: String = await store.text_for_file(store.title, "Exporting", store.model_now())
	var was: PackedStringArray = order.split("\r\n")
	var now: PackedStringArray = edited.split("\r\n")
	var changed: Array[String] = []
	for n: int in mini(was.size(), now.size()):
		if was[n] != now[n]:
			changed.append("%d: %s -> %s" % [n + 1, was[n], now[n]])
	_check("its export is the file with one line changed, every line ended CRLF (%d lines, was %d; %s)"
		% [now.size(), was.size(), changed], now.size() == was.size() and changed.size() == 1
		and not edited.replace("\r\n", "").contains("\n"))
	_check("the line changed is spare parts.ldr's 3001, line 61", changed.size() == 1
		and changed[0].begins_with("61: 1 14 ") and changed[0].ends_with("3001.dat"))
	# A reload: the tab's own autosave and its journal, opened again as the
	# next start opens them (ModelStore.restore_journal).
	# A script's run keeps nothing unless asked (its own data folder here).
	store.keeps = true
	store.write_soon()
	var kept_path: String = store.write_now()
	var kept: String = FileAccess.get_file_as_string(kept_path) if not kept_path.is_empty() else ""
	_check("the tab's autosave is written (%d bytes)" % kept.length(), not kept.is_empty())
	if not kept.is_empty():
		var journal: Dictionary = store.journal_said(store.title)
		await store.restore_journal(kept, journal)
		for _n: int in 600:
			if not store.laying:
				break
			await process_frame
		await _frames(20)
		var restored: Array = world.bricks()
		_check("after a reload the tab is still spare parts.ldr alone: its one 3001, moved (%s)" % [restored.map(
			func(b: BrickWorld.Brick) -> String: return "%s/%d x %.0f" % [b.part_id, b.color_code, b.transform.origin.x])],
			restored.size() == 1 and (restored[0] as BrickWorld.Brick).part_id == "3001")
		var reloaded: String = await store.text_for_file(store.title, "Exporting", store.model_now())
		var now2: PackedStringArray = reloaded.split("\r\n")
		var changed2: Array[String] = []
		for n: int in mini(was.size(), now2.size()):
			if was[n] != now2[n]:
				changed2.append("%d: %s -> %s" % [n + 1, was[n], now2[n]])
		_check("after a reload its export is still the file with that one line changed, CRLF kept (%d lines; %s)"
			% [now2.size(), changed2], now2.size() == was.size() and changed2 == changed
			and not reloaded.replace("\r\n", "").contains("\n"))
	# The tab it came from: the file as it was.
	var back: String = await parent_store.text_for_file("Tow Truck", "Exporting", parent_store.model_now())
	_check("the tab it came from still exports the file as it was", back == order)


# -- 5540, 10179, the castle -----------------------------------------------------


func _plane() -> void:
	print("5540-1_Plane.mpd")
	await _open_text(FileAccess.get_file_as_string(PLANE), "5540")
	await _show_tree()
	var note: Label = _outliner.get("_lines_note") as Label
	if not _check("there is a line over the tree for the counts", note != null):
		return
	_check("over the tree: \"252 parts · 358 LDraw lines\" (got \"%s\", shown %s)" % [note.text, note.visible],
		note.visible and note.text == "252 parts · 358 LDraw lines")
	_check("which says why: \"%s\"" % note.tooltip_text,
		note.tooltip_text.contains("106 of the lines place no part a builder counts"))
	var top: TreeItem = _tree.get_root()
	_check("its root row counts 252 parts, as the inspector does (got %s)"
		% (top.get_text(Outliner.COUNT) if top != null else "none"),
		top != null and top.get_text(Outliner.COUNT) == "252")
	var hose: TreeItem = null
	for row: TreeItem in top.get_children() if top != null else []:
		if _said(row).contains("flexhose"):
			hose = row
	# Its two 752 ends; the 53 segments between them are lines, no part.
	_check("its hose sub-model a row, \"…flexhose_8.5l_1.ldr ×2\", its 2 ends its parts (got %s, %s)"
		% [_said(hose) if hose != null else "none", hose.get_text(Outliner.COUNT) if hose != null else ""],
		hose != null and _said(hose).ends_with("flexhose_8.5l_1.ldr ×2") and hose.get_text(Outliner.COUNT) == "2")
	_check("no row says \"(copy\"", top != null and not _every_said(top).any(func(words: String) -> bool:
		return words.contains("(copy")))


func _falcon() -> void:
	print("10179-1.mpd")
	await _open_text(FileAccess.get_file_as_string(FALCON), "10179")
	await _show_tree()
	var top: TreeItem = _tree.get_root()
	_check("the tree is drawn", top != null)
	if top == null:
		return
	_check("no row says \"(copy\"", not _every_said(top).any(func(words: String) -> bool:
		return words.contains("(copy")))
	var names: Dictionary = {}
	var rows: int = 0
	for row: TreeItem in top.get_children():
		if str(row.get_metadata(0)).begins_with(Outliner.KIND):
			continue
		rows += 1
		names[str(row.get_meta(&"file", _said(row)))] = true
	_check("one row a sub-model: %d rows, %d names" % [rows, names.size()], rows == names.size() and rows > 10)
	# Drawn again as a selection draws it, the counts and the file's sections
	# kept from the open; each part's least of three, as the box is shared.
	var store: ModelStore = _main.get("_store")
	var times: Dictionary = {}
	for _n: int in 3:
		for what: String in ["drawn again", "tree", "sections unplaced", "file rows", "parts counted"]:
			var started: int = Time.get_ticks_usec()
			match what:
				"drawn again":
					_outliner.call("_refresh", true)
				"tree":
					_shell.assemblies.tree()
				"sections unplaced":
					store.unplaced_sections()
				"file rows":
					FileModels.rows(_shell.assemblies.tree(), store.opened_source(), [], _shell.world.section_files)
				"parts counted":
					_outliner.call("_pieces_by_path")
			var took: float = (Time.get_ticks_usec() - started) / 1000.0
			times[what] = minf(float(times.get(what, took)), took)
	print("    the tree drawn again for a selection: %s ms (least of 3; file rows include a tree)"
		% ", ".join(times.keys().map(func(k: String) -> String: return "%s %.1f" % [k, times[k]])))


func _castle() -> void:
	print("the castle (the app's own file)")
	await _open_text(FileAccess.get_file_as_string(CASTLE), "Castle")
	await _show_tree()
	var top: TreeItem = _tree.get_root()
	_check("the app's own model keeps its tree of copies, its root \"Model\" (got \"%s\")"
		% (_said(top) if top != null else "none"), top != null and _said(top) == "Model")
	var numbered: bool = false
	for words: String in _every_said(top) if top != null else []:
		if words.begins_with("3"):
			numbered = true
	_check("a part row says its number first", numbered)


# -- helpers -----------------------------------------------------------------------


## A row as it reads whole: its name, and what follows it ("×2", "(not
## placed)"), however narrow the column.
func _said(row: TreeItem) -> String:
	if row == null:
		return ""
	var lead: String = str(row.get_meta(&"lead", ""))
	var tail: String = str(row.get_meta(&"tail", ""))
	if row.has_meta(&"file"):
		return lead + str(row.get_meta(&"file")) + tail
	if row.has_meta(&"full"):
		return lead + str(row.get_meta(&"full")) + tail
	return row.get_text(0)


func _every_said(top: TreeItem) -> Array[String]:
	var out: Array[String] = []
	var stack: Array = [top]
	while not stack.is_empty():
		var row: TreeItem = stack.pop_back()
		out.append(_said(row))
		stack.append_array(row.get_children())
	return out


func _row_said(top: TreeItem, words: String) -> TreeItem:
	var stack: Array = [top]
	while not stack.is_empty():
		var row: TreeItem = stack.pop_back()
		if _said(row) == words:
			return row
		stack.append_array(row.get_children())
	return null


func _show_tree() -> void:
	_shell = _main.get("_shell")
	if not _shell.outliner.is_open():
		_shell.outliner.set_open(true)
	var frame: Node = _main.get("_frame") as Node
	var left: Control = frame.get("left") as Control if frame != null else null
	if left != null and left.is_visible_in_tree() and str(left.call("chosen")) != "Model":
		left.call("choose", "Model")
	await _frames(20)
	_outliner = _shell.outliner
	_tree = _outliner.get("_tree")
	_outliner.call("_refresh", true)
	await _frames(10)


## The tree drawn for what has changed, now: its rows as they will stay.
func _settle() -> void:
	await _frames(2)
	_outliner.call("_refresh", false)


## A press at the middle of the row that reads [param words], as a person's
## click: the row found again just before, as the tree may have been drawn
## again meanwhile.
func _press(words: String, double: bool = false) -> void:
	await _settle()
	var row: TreeItem = _row_said(_tree.get_root(), words)
	if row == null:
		_check("a row reads \"%s\" to press" % words, false)
		return
	_tree.scroll_to_item(row)
	await _settle()
	row = _row_said(_tree.get_root(), words)
	if row == null:
		_check("a row reads \"%s\" to press" % words, false)
		return
	var rect: Rect2 = _tree.get_item_area_rect(row)
	var at: Vector2 = _tree.get_global_transform_with_canvas() * rect.get_center()
	_move(at)
	await _frames(2)
	_button(at, true)
	await _frames(2)
	_button(at, false)
	await _frames(8)
	# A double click: its second press, as the engine marks it.
	if double:
		_button(at, true, true)
		await _frames(2)
		_button(at, false)
		await _frames(8)


func _open_text(text: String, name: String) -> void:
	_bar = _main.get("_bar")
	_store = _main.get("_store")
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	_store = _main.get("_store")
	for _n: int in 3000:
		if not _store.laying:
			break
		await process_frame
	await _frames(20)


func _button(at: Vector2, down: bool, double: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.double_click = double
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	if down:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(event)


func _move(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
