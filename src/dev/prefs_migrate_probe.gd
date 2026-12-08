## prefs_migrate: a settings file written whole before tabfix (12-07) is read
## as the person set it, not as the defaults of its day.
##
##   godot --headless --path . --script src/dev/prefs_migrate_probe.gd
##
## ShellPrefs.put wrote every default with whatever it saved, so a default
## live changed since stayed at its old value in every returning browser, read
## back as chosen: doc_tabs=false left the tab strip's + and × doing New in
## place. For each key in ShellPrefs.FORMER_DEFAULTS:
##   - a file with no version holding the old default: today's default;
##   - a file of ShellPrefs.VERSION holding the old default: kept, a choice.
## Then: a file with no version holding doc_tabs=false leaves tabs on; put
## writes the version and only what differs from the defaults; a file with no
## version keeps a value that was never a default (the person's).
## Its own data folder (probe.sh), so no one's settings are touched.
extends SceneTree

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


## shell.cfg as [param values] say, in [param version] (0: none, as written whole).
func _write(values: Dictionary, version: int) -> void:
	var file := ConfigFile.new()
	if version > 0:
		file.set_value("meta", "version", version)
	for key: String in values:
		file.set_value("shell", key, values[key])
	file.save(ShellPrefs.WHERE)


## The settings read again from the file, as a start reads them.
func _reread() -> void:
	ShellPrefs._loaded = false
	ShellPrefs._values = {}


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	_check("this run keeps its settings in its own data folder (%s)" % ProjectSettings.globalize_path("user://"),
		ShellPrefs.keeps())
	for key: String in ShellPrefs.FORMER_DEFAULTS:
		var now: Variant = ShellPrefs.DEFAULTS[key]
		for old: Variant in ShellPrefs.FORMER_DEFAULTS[key]:
			# Written whole: every default of its day, this one's old value among them.
			var whole: Dictionary = ShellPrefs.DEFAULTS.duplicate()
			whole[key] = old
			_write(whole, 0)
			_reread()
			var read: Variant = ShellPrefs.value(key)
			_check("%s: a file written whole with its old default %s reads today's, %s (read %s)" % [key,
				str(old), str(now), str(read)], ShellPrefs._same(read, now))
			_write({key: old}, ShellPrefs.VERSION)
			_reread()
			read = ShellPrefs.value(key)
			_check("%s: a file of version %d with %s keeps it, the person's choice (read %s)" % [key,
				ShellPrefs.VERSION, str(old), str(read)], ShellPrefs._same(read, old))
	# A value that was never any default, in a file written whole: the person's.
	var mine: Dictionary = ShellPrefs.DEFAULTS.duplicate()
	mine["tree_height"] = 300.0
	mine["narrow_side"] = ""
	_write(mine, 0)
	_reread()
	_check("a file written whole keeps what was never a default (tree_height %s, narrow_side \"%s\")"
		% [str(ShellPrefs.value("tree_height")), str(ShellPrefs.value("narrow_side"))],
		ShellPrefs._same(ShellPrefs.value("tree_height"), 300.0) and str(ShellPrefs.value("narrow_side")) == "")
	# doc_tabs=false, as rel-m396 and rel-m397 wrote it: tabs on all the same.
	var tabs_off: Dictionary = ShellPrefs.DEFAULTS.duplicate()
	tabs_off["doc_tabs"] = false
	_write(tabs_off, 0)
	_reread()
	ShellPrefs.value("key_strip")
	_check("doc_tabs=false in a file written whole leaves document tabs on", DocumentManager.tabs_on())
	# put: the version and only what differs from the defaults.
	_write({}, 0)
	_reread()
	ShellPrefs.put("key_strip", true)
	ShellPrefs.put("tree_height", 250.0)
	ShellPrefs.put("tree_height", float(ShellPrefs.DEFAULTS["tree_height"]))
	var file := ConfigFile.new()
	var loaded: int = file.load(ShellPrefs.WHERE)
	var keys: PackedStringArray = file.get_section_keys("shell") if file.has_section("shell") else PackedStringArray()
	_check("put writes version %s and only what differs from the defaults (%s)" % [
		str(file.get_value("meta", "version", "none")), ", ".join(keys)],
		loaded == OK and int(file.get_value("meta", "version", 0)) == ShellPrefs.VERSION
		and keys == PackedStringArray(["key_strip"]) and bool(file.get_value("shell", "key_strip", false)))
	_reread()
	_check("...and read again, key_strip on as the person put it, tree_height the default",
		bool(ShellPrefs.value("key_strip"))
		and ShellPrefs._same(ShellPrefs.value("tree_height"), ShellPrefs.DEFAULTS["tree_height"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ShellPrefs.WHERE))
	print("prefs_migrate: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
