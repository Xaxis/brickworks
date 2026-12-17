## desktopwalk2 L4 (12-15): the AppImage's and the .tar.xz's offer to add
## themselves to the apps menu could be missed for good, and the AppImage's
## entry stayed at its download path when the file moved.
##
##   godot --headless --path . --script src/dev/apps_menu_probe.gd
##
## The run is made an AppImage or .tar.xz that can add itself
## (DesktopEntry.share_for_probe, the person's ~/.local/share this run's own).
##
##   1. The start posts the offer in the bell and does NOT count it answered:
##      0.20.0 wrote desktop_entry_offered as it posted, a dot on the bell
##      behind Welcome, and nothing offered it again. Unanswered, the next
##      start offers it again.
##   2. Not now answers it: offered no more.
##   3. Settings › General has Add to apps menu, which adds it whenever the
##      person likes, and says so under it.
##   4. An entry naming an AppImage that has gone (moved from Downloads to
##      ~/Applications) is rewritten to the AppImage run now (DesktopEntry
##      .follow); so is one naming another AppImage, and a .tar.xz's that ran
##      its program before it carried the launcher. Never one naming another
##      copy still there that is no AppImage, nor a .deb's, nor one already
##      this copy's.
extends SceneTree

const WATCHDOG := 600.0

var _failures: int = 0
var _checks: int = 0
var _main: Node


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


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _listed(id: String) -> bool:
	return Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == id)


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("apps_menu probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	var data: String = OS.get_user_data_dir()
	var share: String = data.path_join("package/share")
	_put(share.path_join("applications/dev.brickworks.app.desktop"), "[Desktop Entry]\nType=Application\n"
		+ "Name=Brickworks\nExec=brickworks %u\nTryExec=brickworks\nIcon=dev.brickworks.app\n"
		+ "MimeType=application/x-ldraw;x-scheme-handler/brickworks;\n")
	_put(share.path_join(DesktopEntry.THUMBNAILER), PACKAGED_THUMBNAILER)
	DesktopEntry.share_for_probe = share
	DesktopEntry.data_home_for_probe = data.path_join("home_share")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DesktopEntry.OFFERED))

	print("\n1. the start offers it, and it is not answered yet")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	_check("the bell offers Add Brickworks to your apps menu", _listed("apps_menu"))
	var acts: Array = []
	for item: Dictionary in Notices.items():
		if str(item["id"]) == "apps_menu":
			acts = item["acts"]
	_check("...with Add it and Not now: %s" % ", ".join(acts), acts == ["Add it", "Not now"])
	_check("...and posting it is no answer: not marked offered",
		not FileAccess.file_exists(DesktopEntry.OFFERED) and DesktopEntry.offer_wanted())
	Notices.drop("apps_menu")
	_main.call("_offer_menu")
	_check("unanswered, the next start offers it again", _listed("apps_menu"))

	print("\n2. Not now answers it")
	_check("Not now pressed", Notices.act("apps_menu", 1))
	_check("...marked offered, offered no more",
		FileAccess.file_exists(DesktopEntry.OFFERED) and not DesktopEntry.offer_wanted())
	_main.call("_offer_menu")
	_check("...and the next start's bell does not offer it", not _listed("apps_menu"))

	print("\n3. Settings › General's Add to apps menu")
	var controls: Node = _main.get("_controls")
	var button: Button = controls.get("apps_menu") if controls != null else null
	_check("Settings › General has Add to apps menu", button != null
		and button.get_parent() == controls.get("_section_pages")["general"])
	if button != null:
		var said: Label = controls.get("_apps_menu_said")
		print("    under it: %s" % said.text)
		_check("...saying what it does while it is not in the menu",
			said.text.contains("open in Brickworks") and not DesktopEntry.installed())
		button.pressed.emit()
		print("    under it: %s" % said.text)
		_check("...pressed, Brickworks is in the menu, and it says so",
			DesktopEntry.installed() and said.text == "Brickworks is in your apps menu")
	_thumbnailer_checks(DesktopEntry.command())
	DesktopEntry.remove()
	_check("--remove-desktop takes the thumbnailer away with the entry",
		not FileAccess.file_exists(_thumbnailer()) and DesktopEntry.installed_entry().is_empty())
	var dirs: String = OS.get_environment("XDG_DATA_DIRS")
	_put(data.path_join("system_share").path_join(DesktopEntry.THUMBNAILER), PACKAGED_THUMBNAILER)
	OS.set_environment("XDG_DATA_DIRS", data.path_join("system_share") + ":/usr/share")
	DesktopEntry.install()
	_check("with the .deb's thumbnailer in the system's folders, Add to apps menu adds none to stand in front of it",
		DesktopEntry.installed() and not FileAccess.file_exists(_thumbnailer()))
	DesktopEntry.remove()
	OS.set_environment("XDG_DATA_DIRS", dirs)

	print("\n4. the entry follows the copy")
	_follow_checks(data)

	DesktopEntry.share_for_probe = ""
	DesktopEntry.data_home_for_probe = ""
	print("\napps_menu probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## The package's thumbnailer entry, as tools/release.py thumbnailer_entry
## writes it into each package's share/thumbnailers/.
const PACKAGED_THUMBNAILER := "[Thumbnailer Entry]\nTryExec=brickworks-thumbnailer\n" \
	+ "Exec=brickworks-thumbnailer %i %o %s\nMimeType=application/x-ldraw;application/x-multi-part-ldraw;" \
	+ "application/x-bricklink-studio;\n"


func _thumbnailer() -> String:
	return DesktopEntry.data_home().path_join(DesktopEntry.THUMBNAILER)


## The person's thumbnailer entry names [param program]'s --thumbnail.
func _thumbnailer_names(program: String) -> bool:
	var text: String = FileAccess.get_file_as_string(_thumbnailer()) if FileAccess.file_exists(_thumbnailer()) else ""
	return text.contains("\nExec=%s --thumbnail %%i %%o %%s\n" % DesktopEntry.exec_quoted(program)) \
		and text.contains("\nTryExec=%s\n" % program) \
		and text.contains("MimeType=application/x-ldraw;application/x-multi-part-ldraw;application/x-bricklink-studio;")


## desktopwalk2 L4's last line: the AppImage's Add to apps menu gave a file
## browser no thumbnailer, so no model showed its picture.
func _thumbnailer_checks(program: String) -> void:
	print("    %s: %s" % [_thumbnailer(), FileAccess.get_file_as_string(_thumbnailer()).replace("\n", " | ")])
	_check("...with a thumbnailer in the person's thumbnailers/ that runs this copy's --thumbnail, for the drawn types",
		_thumbnailer_names(program))


## An entry in the person's menu, as an older start or install left it.
func _entry_naming(path: String) -> void:
	_put(DesktopEntry.data_home().path_join("applications/dev.brickworks.app.desktop"),
		DesktopEntry.entry_for("[Desktop Entry]\nType=Application\nName=Brickworks\nExec=brickworks %u\n"
			+ "Icon=dev.brickworks.app\n", path))


func _follow_checks(data: String) -> void:
	for path: String in ["/home/ada/My apps/Brickworks.AppImage", "/a/$b\"c%d`e\\f.AppImage"]:
		_check("an entry's Exec read back: %s" % path,
			DesktopEntry.exec_named(DesktopEntry.entry_for("Exec=x %u\n", path)) == path)
	# An AppImage, mounted: its share beside usr/bin.
	var mount: String = data.path_join("mount_x/usr")
	var exe: String = mount.path_join("bin/brickworks.x86_64")
	_put(exe, "a program")
	_put(mount.path_join("share/applications/dev.brickworks.app.desktop"), "[Desktop Entry]\nExec=brickworks %u\n")
	_put(mount.path_join("share").path_join(DesktopEntry.THUMBNAILER), PACKAGED_THUMBNAILER)
	var moved_to: String = data.path_join("Applications/Brickworks-0.20.1-linux-x86_64.AppImage")
	_put(moved_to, "the image")
	_entry_naming("/home/ada/Downloads/Brickworks-0.20.0-linux-x86_64.AppImage")
	_put(_thumbnailer(), DesktopEntry.thumbnailer_for(PACKAGED_THUMBNAILER,
		"/home/ada/Downloads/Brickworks-0.20.0-linux-x86_64.AppImage"))
	_check("an entry naming the AppImage where it was downloaded, gone since: rewritten",
		DesktopEntry.follow(exe, moved_to) and DesktopEntry.installed(exe, moved_to)
		and DesktopEntry.exec_named(DesktopEntry.installed_entry()) == moved_to)
	_check("...its file types and the rest kept",
		DesktopEntry.installed_entry().contains("Icon=dev.brickworks.app"))
	_check("...and its thumbnailer re-pointed with it", _thumbnailer_names(moved_to))
	_check("...and the next start leaves it be", not DesktopEntry.follow(exe, moved_to))
	DirAccess.remove_absolute(_thumbnailer())
	_check("an entry already this copy's with no thumbnailer (added by 0.20.4, updated in place): it gets one",
		DesktopEntry.follow(exe, moved_to) and _thumbnailer_names(moved_to))
	_check("...once", not DesktopEntry.follow(exe, moved_to))
	var older: String = data.path_join("Downloads/Brickworks-0.19.0-linux-x86_64.AppImage")
	_put(older, "another image")
	_entry_naming(older)
	_check("an entry naming another AppImage still there: the one run now",
		DesktopEntry.follow(exe, moved_to) and DesktopEntry.installed(exe, moved_to))
	# A .tar.xz unpacked, its launcher beside the program.
	var unpacked: String = data.path_join("Brickworks-0.20.1-linux-x86_64")
	var program: String = unpacked.path_join("brickworks.x86_64")
	_put(program, "a program")
	_put(unpacked.path_join("share/applications/dev.brickworks.app.desktop"), "[Desktop Entry]\nExec=brickworks %u\n")
	_put(unpacked.path_join(DesktopEntry.LAUNCHER), "#!/bin/sh\n")
	_entry_naming(moved_to)
	_check("an entry naming an AppImage still there, from a .tar.xz: left be",
		not DesktopEntry.follow(program, "") and DesktopEntry.exec_named(DesktopEntry.installed_entry()) == moved_to)
	_entry_naming(program)
	_check("a .tar.xz's entry that ran its program: now its launcher",
		DesktopEntry.follow(program, "") and DesktopEntry.exec_named(DesktopEntry.installed_entry())
			== unpacked.path_join(DesktopEntry.LAUNCHER))
	_entry_naming("/home/ada/gone/Brickworks.AppImage")
	_check("a .deb's run never rewrites the person's entry",
		not DesktopEntry.follow("/usr/lib/brickworks/brickworks.x86_64", "")
		and DesktopEntry.exec_named(DesktopEntry.installed_entry()) == "/home/ada/gone/Brickworks.AppImage")
	DirAccess.remove_absolute(DesktopEntry.data_home().path_join("applications/dev.brickworks.app.desktop"))
	_check("no entry: nothing written", not DesktopEntry.follow(exe, moved_to) and DesktopEntry.installed_entry().is_empty())
