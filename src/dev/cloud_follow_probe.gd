## Open tabs of a saved model renamed or deleted on another computer or in
## another browser (deskwalk026 F1 and F2, 0.20.6's walk on two computers of
## one account). Up to 0.20.6 the account's word reached only the tab shown:
## a delete left every other tab of it as it was, no dot, nothing in the bell,
## and a habitual Ctrl+S brought House back to every computer; a rename left a
## tab not shown bound to the gone name, and the tab shown bound unread, so
## its next Save asked about a file nobody had changed.
##
## The app as a person has it (main.tscn, its document tabs, its own
## CloudModels), the account stood in by cloud_tabs_probe's Server: Main's
## CloudModels is given that probe's Tab script, whose requests the stand-in
## answers, so the look is the app's own, start to end. cloud_tabs_probe and
## desktop_cloud_probe drive CloudModels alone, with no tabs to follow.
##
##   godot --headless --path . --script src/dev/cloud_follow_probe.gd [-- --doctabs-cases=deleted,renamed]
##   tools/probe.sh cloud_follow_probe
##
##   deleted  "Gone House" open in a tab not shown and kept by KeepByName,
##            "Gone Shed" in the tab shown, both deleted elsewhere: each tab
##            has the dot, KeepByName forgets House, the bell has a line for
##            each, and the next look brings neither back; then Save of the
##            Shed, the person's choice, says it made it again, and the
##            account has it again; House stays deleted.
##   renamed  "Old Tower" (not shown) and "Old Shed" (shown) renamed "New
##            Tower" and "New Shed" elsewhere: both follow, titles and Save's
##            file, no dot, and the Shed's Save goes over "New Shed" with no
##            question and no copy. "Old Mill" (not shown), whose file was
##            fetched over by a newer version after the tab read it, renamed
##            "New Mill": it follows, has the dot and a line in the bell, and
##            its Save asks instead of writing; no "Old …" row comes back and
##            no "… 2" copy is made.
##
## No network. One ok or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/doctabs_probe.gd"

const TabsProbe := preload("res://src/dev/cloud_tabs_probe.gd")
const ACCOUNT := "cloudfollow-probe"
const C_TEXT := """0 Tabs C
0 Name: tabs_c.ldr
0 Author: cloud_follow_probe
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
1 15 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat
"""

var _cloud: Node
var _server: RefCounted


func _initialize() -> void:
	_cases = PackedStringArray(["named", "deleted", "renamed"])
	super._initialize()


## The account's name wins over its file's first line (deskwalk026: on a
## fresh computer "Harbour boat", its file headed "0 Boat", opened as Boat,
## and its Continue said "Boat is open already").
func _case_named() -> void:
	await _stand_in()
	_kept("Harbour boat", ModelStore.retitled(B_TEXT, "Boat"), 1)
	_kept("Red kart", ModelStore.retitled(A_TEXT, "Kart"), 1)
	_kept("Robins tower", ModelStore.retitled(C_TEXT, "Robin's tower"), 1)
	# The start's own open of the model saved last (Main._open_theirs).
	_cloud.set("newest", "Harbour boat")
	_main.set("_theirs_opened", false)
	var bare: bool = bool(_main.call("car_untouched")) or bool(_main.call("_still_bare"))
	await _main.call("_open_theirs")
	await _settled()
	var store: ModelStore = _main.get("_store")
	_check("the start opens the account's “Harbour boat” (its file headed 0 Boat) called so: “%s”, the field “%s” (start's plate bare %s)"
		% [store.title, _bar._name.text, bare],
		store.is_own_file(MODELS + "Harbour boat.ldr") and store.title == "Harbour boat"
		and _bar._name.text == "Harbour boat" and not store.has_unsaved_work())
	_check("...its Save writes Harbour boat.ldr, never a “Boat” beside it",
		store.save_target(store.title) == MODELS + "Harbour boat.ldr")
	# File › Open's card, as a person picks it (ModelBar._on_pick).
	for pair: Array in [["Red kart", "Red kart"], ["Robins tower", "Robin's tower"]]:
		var entries: Array[ModelStore.Entry] = store.list_saved()
		var at: int = -1
		for n: int in entries.size():
			if entries[n].path == MODELS + str(pair[0]) + ".ldr":
				at = n
		_bar.set("_entries", entries)
		await _bar.call("_on_pick", at)
		await _settled()
		store = _main.get("_store")
		_check("File › Open's “%s” opens called “%s”: “%s”" % [pair[0], pair[1], store.title],
			at >= 0 and store.is_own_file(MODELS + str(pair[0]) + ".ldr") and store.title == str(pair[1])
			and not store.has_unsaved_work())


## Main's CloudModels as the stand-in's tab: its connections to Main kept
## (set_script keeps an object's signal connections), its requests answered
## by a fresh account stand-in, its records under an account of the probe's.
func _stand_in() -> void:
	_main.set("_start_decided", true)
	var account: Account = _main.get("_account")
	account.user_id = ACCOUNT
	_cloud = _main.get("_cloud")
	var listened: int = _cloud.get_signal_connection_list("deleted_elsewhere").size()
	if _cloud.get_script() != TabsProbe.Tab:
		_cloud.set_script(TabsProbe.Tab)
	_cloud.set("account", account)
	_cloud.set("store", _main.get("_store"))
	_server = TabsProbe.Server.new()
	_cloud.set("server", _server)
	_check("Main's CloudModels answered by the stand-in, Main still listening (%d before, %d after)"
		% [listened, _cloud.get_signal_connection_list("deleted_elsewhere").size()],
		listened > 0 and _cloud.get_signal_connection_list("deleted_elsewhere").size() == listened)
	await _settled()


## [param text] saved here as the model called [param name], the account's
## version [param version] of it as far as this computer knows.
func _kept(name: String, text: String, version: int) -> void:
	_write(MODELS + name + ".ldr", text)
	_cloud.call("_keep_record", name, {"v": version, "sum": text.sha256_text()})


## The account keeps [param text] as [param name], version [param version].
func _row(name: String, text: String, version: int) -> void:
	var rows: Dictionary = _server.get("rows")
	rows[name] = {"version": version, "sum": text.sha256_text(), "text": text, "at": version}


## A tab of the saved model at [param path] as a start brings one back and
## leaves it until it is shown (DocView.pending, Main.restore_tabs): opened,
## then given its own tabs.json entry to read again when shown. Another tab
## is shown after it.
func _waiting(path: String) -> DocView:
	var doc: ModelDocument = await _open(path)
	var view: DocView = _docs.view_of(doc)
	# Its journal written first, as a stop leaves it: a start brings back only
	# a tab whose journal is kept (Main._journal_ours) and binds it from there
	# (cloudrev's harness note: taken 30 frames after the open, it had none).
	doc.store.write_now()
	for _n: int in 300:
		if FileAccess.file_exists(doc.store.journal):
			break
		await process_frame
	await _frames(10)
	var entry: Dictionary = (_main.call("_tabs_now")["tabs"] as Array)[_docs.views.find(view)]
	print("    %s waits to be shown: journal %s (%s), said %s" % [path.get_file(), str(entry.get("journal", "")),
		"kept" if FileAccess.file_exists(str(entry.get("journal", "-"))) else "none", str(entry.get("said", {}))])
	view.pending = entry.duplicate(true)
	view.pending.erase("camera")
	return view


## One look at the account, the app's own (CloudModels._sync_once).
func _look() -> void:
	await _cloud.call("_sync_once")
	await _settled()


func _rows() -> Dictionary:
	return _server.get("rows")


## The bell's lines that name [param name].
func _bell_naming(name: String) -> Array:
	return Notices.items().filter(func(item: Dictionary) -> bool: return str(item["words"]).contains("“%s”" % name))


func _status() -> String:
	return (_bar.get("_status") as Label).text


func _case_deleted() -> void:
	await _stand_in()
	var house: String = ModelStore.retitled(B_TEXT, "Gone House")
	var shed: String = ModelStore.retitled(A_TEXT, "Gone Shed")
	_kept("Gone House", house, 1)
	_kept("Gone Shed", shed, 1)
	var ends: Dictionary = _server.get("ends")
	ends["Gone House"] = 1
	ends["Gone Shed"] = 1
	var barn: String = ModelStore.retitled(C_TEXT, "Gone Barn")
	_kept("Gone Barn", barn, 1)
	ends["Gone Barn"] = 1
	var hidden_doc: ModelDocument = await _open(MODELS + "Gone House.ldr")
	var hidden: DocView = _docs.view_of(hidden_doc)
	var barn_view: DocView = await _waiting(MODELS + "Gone Barn.ldr")
	var shown_doc: ModelDocument = await _open(MODELS + "Gone Shed.ldr")
	var shown: ModelStore = shown_doc.store
	_check("“Gone House” open in a tab not shown, “Gone Shed” shown, neither changed (%s)" % ", ".join(_titles()),
		_docs.active() != hidden and hidden_doc.store.is_own_file(MODELS + "Gone House.ldr")
		and shown.is_own_file(MODELS + "Gone Shed.ldr") and not hidden_doc.store.has_unsaved_work()
		and not shown.has_unsaved_work() and not hidden.dirty)
	var keep: Node = _main.get("_keep_by_name")
	if keep != null:
		keep.set("kept_name", "Gone House")
		keep.set("kept_model", hidden_doc.store.model_now())
	await _look()
	_check("the account's word taken: both files gone here",
		not FileAccess.file_exists(MODELS + "Gone House.ldr") and not FileAccess.file_exists(MODELS + "Gone Shed.ldr"))
	var state: Dictionary = _main.call("tabs_state")
	var at: int = _docs.views.find(hidden)
	_check("...the tab not shown has the dot, not saved anywhere (dirty %s)" % [state.get("dirty")],
		hidden_doc.store.has_unsaved_work() and hidden.dirty and at >= 0
		and bool((state.get("dirty", []) as Array)[at]))
	_check("...the tab shown has the dot too (unsaved %s)" % shown.has_unsaved_work(),
		shown.has_unsaved_work() and _bar.tabs.is_unsaved_shown())
	_check("...and the tab brought back at a start, not shown yet: its dot now (dirty %s, pending %s)"
		% [barn_view.dirty, str(barn_view.pending.keys())], barn_view.dirty)
	_main.call("show_tab", barn_view)
	await _settled()
	_check("...shown, its work read: not saved anywhere, the dot (unsaved %s, “%s”)"
		% [barn_view.doc.store.has_unsaved_work(), barn_view.doc.store.title],
		barn_view.pending.is_empty() and barn_view.doc.store.has_unsaved_work() and _bar.tabs.is_unsaved_shown())
	_main.call("show_tab", _docs.view_of(shown_doc))
	await _settled()
	if keep != null:
		_check("...KeepByName no longer keeps House by its name (kept_model %d)" % int(keep.get("kept_model")),
			int(keep.get("kept_model")) == -1)
	var told_house: Array = _bell_naming("Gone House")
	var told_shed: Array = _bell_naming("Gone Shed")
	_check("...the bell says so for each: %s / %s" % [
		str(told_house[0]["words"]) if not told_house.is_empty() else "nothing",
		str(told_shed[0]["words"]) if not told_shed.is_empty() else "nothing"],
		not told_house.is_empty() and not told_shed.is_empty()
		and str(told_house[0]["words"]).contains("Save makes it again"))
	await _look()
	_check("the next look brings neither back unasked (%s)" % ", ".join(_rows().keys()),
		not _rows().has("Gone House") and not _rows().has("Gone Shed")
		and not FileAccess.file_exists(MODELS + "Gone House.ldr"))
	# The person's Save of the tab shown: their choice, said as making it again.
	var saved: bool = shown.save_as("Gone Shed")
	await _frames(6)
	_check("Save of the Shed, the person's choice, says it made it again: “%s”" % _status(),
		saved and _status().begins_with("Made “Gone Shed” again"))
	await _look()
	_check("...the account has the Shed again, House still deleted (%s)" % ", ".join(_rows().keys()),
		_rows().has("Gone Shed") and not _rows().has("Gone House") and not _rows().has("Gone Shed 2"))


func _case_renamed() -> void:
	await _stand_in()
	var tower: String = ModelStore.retitled(B_TEXT, "Old Tower")
	_kept("Old Tower", tower, 1)
	_row("New Tower", ModelStore.retitled(tower, "New Tower"), 1)
	var mill_read: String = ModelStore.retitled(A_TEXT, "Old Mill")
	_kept("Old Mill", mill_read, 1)
	var shed: String = ModelStore.retitled(C_TEXT, "Old Shed")
	_kept("Old Shed", shed, 1)
	_row("New Shed", ModelStore.retitled(shed, "New Shed"), 1)
	var barn: String = ModelStore.retitled(C_TEXT + "1 2 0 -72 0 1 0 0 0 1 0 0 0 1 3003.dat\n", "Old Barn")
	_kept("Old Barn", barn, 1)
	_row("New Barn", ModelStore.retitled(barn, "New Barn"), 1)
	var barn_view: DocView = await _waiting(MODELS + "Old Barn.ldr")
	var mill_doc: ModelDocument = await _open(MODELS + "Old Mill.ldr")
	var tower_doc: ModelDocument = await _open(MODELS + "Old Tower.ldr")
	# The mill's file fetched over by a newer version after its tab read it,
	# as a look does while the tab is not shown.
	var mill_now: String = ModelStore.retitled(A_TEXT + "1 1 0 -72 0 1 0 0 0 1 0 0 0 1 3001.dat\n", "Old Mill")
	_kept("Old Mill", mill_now, 2)
	_row("New Mill", ModelStore.retitled(mill_now, "New Mill"), 2)
	var shed_doc: ModelDocument = await _open(MODELS + "Old Shed.ldr")
	var ends: Dictionary = _server.get("ends")
	ends["Old Tower"] = 1
	ends["Old Mill"] = 2
	ends["Old Shed"] = 1
	ends["Old Barn"] = 1
	var tower_view: DocView = _docs.view_of(tower_doc)
	var mill_view: DocView = _docs.view_of(mill_doc)
	_check("three tabs, “Old Shed” shown (%s)" % ", ".join(_titles()),
		_docs.active().doc == shed_doc and tower_doc.store.is_own_file(MODELS + "Old Tower.ldr")
		and mill_doc.store.is_own_file(MODELS + "Old Mill.ldr"))
	await _look()
	var tower_store: ModelStore = tower_doc.store
	_check("renamed elsewhere: the tab not shown follows, “%s”, its Save into %s, no dot"
		% [tower_store.title, tower_store.save_target(tower_store.title).get_file()],
		tower_store.title == "New Tower" and tower_store.save_target(tower_store.title) == MODELS + "New Tower.ldr"
		and tower_store.binding.holds_known() and not tower_store.has_unsaved_work() and not tower_view.dirty)
	var shed_store: ModelStore = shed_doc.store
	_check("...and the tab shown, “%s” (the field “%s”), its file known as it is (Save asks nothing)"
		% [shed_store.title, _bar._name.text],
		shed_store.title == "New Shed" and _bar._name.text == "New Shed"
		and shed_store.save_target("New Shed") == MODELS + "New Shed.ldr" and shed_store.binding.holds_known()
		and not shed_store.has_unsaved_work())
	var mill_store: ModelStore = mill_doc.store
	var told: Array = _bell_naming("Old Mill")
	_check("the mill, an older version in its tab, follows as “%s” with the dot and a line in the bell: %s"
		% [mill_store.title, str(told[0]["words"]) if not told.is_empty() else "nothing"],
		mill_store.title == "New Mill" and mill_store.has_unsaved_work() and mill_view.dirty and not told.is_empty())
	_check("the tab brought back at a start, not shown yet, is called “New Barn” on the strip (%s)"
		% ", ".join(_titles()), _titles().has("New Barn") and not _titles().has("Old Barn"))
	_main.call("show_tab", barn_view)
	await _settled()
	var barn_store: ModelStore = barn_view.doc.store
	_check("...shown, its work read: “%s”, its Save into %s, no dot (unsaved %s)" % [barn_store.title,
		barn_store.save_target(barn_store.title).get_file(), barn_store.has_unsaved_work()],
		barn_view.pending.is_empty() and barn_store.title == "New Barn"
		and barn_store.save_target("New Barn") == MODELS + "New Barn.ldr" and not barn_store.has_unsaved_work())
	_main.call("show_tab", _docs.view_of(shed_doc))
	await _settled()
	var mill_saved: bool = mill_store.save_as("New Mill")
	_check("...its Save asks before it goes over the newer one, writing nothing (%s)" % mill_store.refused,
		not mill_saved and not mill_store.refused.is_empty()
		and FileAccess.get_file_as_string(MODELS + "New Mill.ldr").sha256_text()
			== ModelStore.retitled(mill_now, "New Mill").sha256_text())
	# A part more in the Shed, so its Save is a new version of "New Shed".
	await _touch_first()
	var shed_saved: bool = shed_store.save_as("New Shed")
	await _frames(4)
	await _look()
	var olds: Array = _rows().keys().filter(func(name: String) -> bool:
		return name.begins_with("Old ") or name.ends_with(" 2"))
	_check("the Shed's Save goes over “New Shed” (v%d), and no old name or copy is made (%s)"
		% [int((_rows().get("New Shed", {}) as Dictionary).get("version", 0)), ", ".join(_rows().keys())],
		shed_saved and int((_rows().get("New Shed", {}) as Dictionary).get("version", 0)) == 2 and olds.is_empty()
		and not FileAccess.file_exists(MODELS + "Old Tower.ldr") and not FileAccess.file_exists(MODELS + "Old Shed.ldr"))
