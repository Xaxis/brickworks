## Names people give builds (keepA, uxaudit15 #8): File › Open, Rename or
## delete refused "Robin's tower" ("A name is letters, numbers, spaces, - and
## _, at most 60."), and a model renamed or deleted there kept its old name,
## and no dot, on another tab that had it open ("My build ●" after "My build"
## was renamed "Robin tower" and then deleted, acct_05 and acct_07).
##
##   godot --headless --path . --script src/dev/name_marks_probe.gd -- --doctabs-cases=names,follow
##   tools/probe.sh name_marks_probe
##
##   names   "Robin's tower", "Dad’s house", "Bricks & more" and "Tower (big),
##           v2!" are each its own file's name (ModelStore._safe_name); what a
##           file name may not hold goes, a dot at the end too. A model saved
##           by rel-m503's rule ("Robin's tower" as Robins tower.ldr, the
##           store's own Save written to the file that rule names) keeps
##           opening under its old file: saved_path finds it, File › Open
##           lists it by its name, its Save writes that file; a model called
##           "Bobs den" is not taken for "Bob's den". Rename takes the names,
##           the old file included, and refuses a "/".
##   follow  "My build" open in a tab not shown, renamed "Robin's tower" from
##           the tab shown: that tab is called so, saves into the new file and
##           has no dot; deleted, its tab has the dot (not saved anywhere), and
##           the tab shown's own file deleted puts the dot on the shown tab.
##
## No network. One ok or FAIL line per check; it exits 1 on any FAIL.
extends "res://src/dev/doctabs_probe.gd"


func _initialize() -> void:
	_cases = PackedStringArray(["names", "follow"])
	super._initialize()


func _store() -> ModelStore:
	return _main.get("_store")


func _case_names() -> void:
	for name: String in ["Robin's tower", "Dad’s house", "Bricks & more", "Tower (big), v2!"]:
		_check("“%s” is its own file's name (_safe_name keeps it whole)" % name, ModelStore._safe_name(name) == name)
	var refused: String = ModelStore._safe_name("Bad: a/b\\c*?\"<>|.")
	_check("what a file name may not hold goes, a dot too: “%s”" % refused, refused == "Bad abc")
	_check("no name ends in a dot or a space: “%s”, “%s”" % [ModelStore._safe_name("Robin's tower. "),
		ModelStore._safe_name("x.")], ModelStore._safe_name("Robin's tower. ") == "Robin's tower"
		and ModelStore._safe_name("x.") == "x")
	_check("rel-m503's rule named “Robin's tower” Robins tower.ldr (_safe_name_unmarked)",
		ModelStore._safe_name_unmarked("Robin's tower") == "Robins tower")

	# A model saved by rel-m503's rule: the text the store's Save writes for
	# "Robin's tower" (its own writer), in the file that rule names.
	var old: String = MODELS + "Robins tower.ldr"
	await _open(MODELS + "tabs_a.ldr")
	var store: ModelStore = _store()
	_write(old, str(store.call("_saving", "Robin's tower", false)))
	var said: String = ModelStore.title_in(FileAccess.get_file_as_string(old), "")
	_check("a model saved by rel-m503's rule: “%s” in Robins tower.ldr" % said, FileAccess.file_exists(old)
		and said == "Robin's tower" and not FileAccess.file_exists(MODELS + "Robin's tower.ldr"))
	_check("...it keeps opening under its old file: saved_path(“Robin's tower”) is %s"
		% ModelStore.saved_path("Robin's tower").get_file(), ModelStore.saved_path("Robin's tower") == old)
	var listed: ModelStore.Entry = null
	for entry: ModelStore.Entry in store.list_saved():
		if entry.path == old:
			listed = entry
	_check("...File › Open lists it as “%s”" % (listed.name if listed != null else "(not listed)"),
		listed != null and listed.name == "Robin's tower")
	await _open(old)
	store = _store()
	_check("...opened, it is “%s”, bound to its old file, and its Save writes that file (%s)"
		% [store.title, store.save_target(store.title).get_file()],
		store.title == "Robin's tower" and store.is_own_file(old) and store.save_target(store.title) == old)
	_write(MODELS + "Bobs den.ldr", ModelStore.retitled(A_TEXT, "Bobs den"))
	_check("...a model called “Bobs den” is not taken for “Bob's den”: %s"
		% ModelStore.saved_path("Bob's den").get_file(), ModelStore.saved_path("Bob's den") == MODELS + "Bob's den.ldr")

	# Rename takes the names, the old file too.
	var why: String = store.rename_saved("Robin's tower", "Robin's big tower")
	await _settled()
	var big: String = MODELS + "Robin's big tower.ldr"
	_check("Rename “Robin's tower” (its old file) “Robin's big tower”: %s" % (why if not why.is_empty() else "renamed"),
		why.is_empty() and FileAccess.file_exists(big) and not FileAccess.file_exists(old))
	_check("...the model shown is called so and saves into the new file (%s)" % store.own_file().get_file(),
		store.title == "Robin's big tower" and store.is_own_file(big))
	var refusal: String = store.rename_saved("Robin's big tower", "Robin/tower")
	_check("...a “/” is refused, in words: %s" % refusal, refusal == ModelStore.NAME_RULE and FileAccess.file_exists(big))
	for pair: Array in [["Bobs den", "Dad’s house"], ["Dad’s house", "Bricks & more"]]:
		var told: String = store.rename_saved(str(pair[0]), str(pair[1]))
		_check("Rename “%s” “%s”: %s" % [pair[0], pair[1], told if not told.is_empty() else "renamed"],
			told.is_empty() and FileAccess.file_exists(MODELS + str(pair[1]) + ".ldr"))
	_check("...and File › Open lists “Bricks & more” by its name",
		store.list_saved().any(func(entry: ModelStore.Entry) -> bool: return entry.name == "Bricks & more"))


func _case_follow() -> void:
	var mine: String = MODELS + "My build.ldr"
	_write(mine, ModelStore.retitled(B_TEXT, "My build"))
	var hidden_doc: ModelDocument = await _open(mine)
	var hidden: DocView = _docs.view_of(hidden_doc)
	await _open(MODELS + "tabs_b.ldr")
	var shown: ModelStore = _store()
	_check("“My build” open in a tab not shown (%s)" % ", ".join(_titles()),
		_docs.active() != hidden and hidden_doc.store.title == "My build" and hidden_doc.store.is_own_file(mine))
	var why: String = shown.rename_saved("My build", "Robin's tower")
	await _settled()
	var renamed: String = MODELS + "Robin's tower.ldr"
	_check("renamed “Robin's tower” from the tab shown: %s" % (why if not why.is_empty() else "renamed"),
		why.is_empty() and FileAccess.file_exists(renamed) and not FileAccess.file_exists(mine))
	_check("...the other tab is called so (%s)" % ", ".join(_titles()),
		hidden_doc.store.title == "Robin's tower" and _titles().has("Robin's tower") and not _titles().has("My build"))
	_check("...its Save writes the new file (%s), with no dot (unsaved %s)"
		% [hidden_doc.store.save_target(hidden_doc.store.title).get_file(), hidden_doc.store.has_unsaved_work()],
		hidden_doc.store.is_own_file(renamed) and hidden_doc.store.save_target(hidden_doc.store.title) == renamed
		and not hidden_doc.store.has_unsaved_work() and not hidden.dirty)
	var kept: String = shown.delete_saved("Robin's tower")
	await _settled()
	var state: Dictionary = _main.call("tabs_state")
	var at: int = _docs.views.find(hidden)
	_check("deleted from the tab shown: the other tab has the dot, not saved anywhere (dirty %s)" % [state.get("dirty")],
		not kept.is_empty() and not FileAccess.file_exists(renamed) and hidden_doc.store.has_unsaved_work()
		and hidden.dirty and bool((state.get("dirty", []) as Array)[at]))
	var own: String = shown.own_file()
	var gone: String = shown.delete_saved(own.get_file().get_basename())
	await _settled()
	_check("the tab shown's own file (%s) deleted: its dot shown" % own.get_file(),
		not gone.is_empty() and shown.has_unsaved_work() and _bar.tabs.is_unsaved_shown())
