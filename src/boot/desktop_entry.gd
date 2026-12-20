## The app in a Linux desktop's menu, for a copy no package put there: the
## AppImage (the download page's main button) and the unpacked .tar.xz.
##
## desktopwalk (12-15) ran 0.20.0's AppImage four times in a clean home: no
## menu entry, no file types, no brickworks: link handler, while the
## release's notes promised that a link opens in the installed app. The
## .tar.xz carried a brickworks.desktop whose Exec named a program on no
## PATH and an icon nobody installed, so it could not launch.
##
## Each package carries the entry, its icons and the MIME types under
## share/ (tools/release.py desktop_files): the AppImage inside itself, the
## .tar.xz beside the program. [method install] copies them into the
## person's own ~/.local/share, the entry's Exec rewritten to this copy (the
## AppImage file itself, whose mount is gone once it quits, or the launcher
## beside the program where it was unpacked, [method command]), with a
## thumbnailer entry that runs this copy's --thumbnail, so a file browser shows
## each model's picture as the .deb's does ([method thumbnailer_for]; not in
## GNOME's Files, whose sandbox holds only /usr), and brings the desktop's
## databases up to date.
## The app offers it in the bell from a person's first start until they
## answer ([method offer_wanted], [method offered]), and Settings › General's
## Add to apps menu does it whenever they like; `--install-desktop` does it
## from a terminal and `--remove-desktop` takes it away again. Moved, the
## AppImage takes its entry with it at its next start ([method follow]). The
## .deb's entry is dpkg's.
##
## [method answers_links]: whether a brickworks: link reaches the app at
## all, which Outside.marked asks before it marks a browser ?app=desktop
## (that browser's studio links then go to the app, web/desktop-links.js):
## a browser marked where nothing answered said "Opening in the desktop
## app..." and opened nothing.
class_name DesktopEntry
extends RefCounted

## The package's name for the app: the entry, the icon and the MIME types
## (tools/release.py APP_ID).
const APP_ID := "dev.brickworks.app"
const LINK_TYPE := "x-scheme-handler/brickworks"
const FLAG := "--install-desktop"
const REMOVE_FLAG := "--remove-desktop"
## Kept in the app's data once the bell has offered it: offered once.
const OFFERED := "user://desktop_entry_offered"

## What [method answers_links] found this run: -1 not asked yet.
static var _answers: int = -1
## A probe's own home for the files ("" for the person's).
static var data_home_for_probe: String = ""
## A probe's package share folder, as if this run were an AppImage or a
## .tar.xz that can add itself ([method can_add]); "" for none.
static var share_for_probe: String = ""


## "appimage", "tar.xz", "deb", or "" (another system, the web, a build run
## from source).
static func kind(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> String:
	if OS.has_feature("web") or not OS.get_name() in ["Linux", "FreeBSD"]:
		return ""
	if not image.is_empty():
		return "appimage"
	if exe.get_base_dir().ends_with("/usr/lib/brickworks"):
		return "deb"
	return "tar.xz"


## Where this copy's package keeps share/applications, icons/ and mime/: in
## the AppImage, usr/share beside usr/bin; in the .tar.xz, share/ beside the
## program. "" when there is none.
static func package_share(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> String:
	if not share_for_probe.is_empty() and exe == OS.get_executable_path():
		return share_for_probe
	var how: String = kind(exe, image)
	var share: String = ""
	if how == "appimage":
		share = exe.get_base_dir().get_base_dir().path_join("share")
	elif how == "tar.xz":
		share = exe.get_base_dir().path_join("share")
	return share if not share.is_empty() and FileAccess.file_exists(_entry_in(share)) else ""


static func _entry_in(share: String) -> String:
	return share.path_join("applications").path_join(APP_ID + ".desktop")


## The person's own share folder: $XDG_DATA_HOME, else ~/.local/share.
static func data_home() -> String:
	if not data_home_for_probe.is_empty():
		return data_home_for_probe
	var home: String = OS.get_environment("XDG_DATA_HOME")
	return home if not home.is_empty() else OS.get_environment("HOME").path_join(".local/share")


## The .tar.xz's launcher, beside the program (tools/release.py TAR_LAUNCHER):
## the hand-off to a window that is up, then the program.
const LAUNCHER := "brickworks"


## What the entry starts: the AppImage file (whose AppRun hands a second open
## over), the .tar.xz's launcher beside this program, or this program. The
## .tar.xz's entry ran the program itself, so a second open from the menu
## reached the window up only through the app's own hand-off, a whole engine
## start (13.5 s on desktopwalk2's box) where the AppImage's took 0.2 s.
static func command(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> String:
	if not image.is_empty():
		return image
	var beside: String = exe.get_base_dir().path_join(LAUNCHER)
	if kind(exe, image) == "tar.xz" and FileAccess.file_exists(beside):
		return beside
	return exe


## [param path] as one argument of an entry's Exec: in double quotes, with
## ", `, $ and \ escaped, then every \ doubled again as a string value's,
## and % doubled as the field codes' own (the Desktop Entry spec, Exec key).
## A folder with a space in it ("My apps") is one argument.
static func exec_quoted(path: String) -> String:
	var quoted: String = ""
	for character: String in path:
		quoted += ("\\" + character) if character in ["\"", "`", "$", "\\"] else character
	return "\"" + quoted.replace("\\", "\\\\").replace("%", "%%") + "\""


## The package's entry made this copy's: its Exec this copy, given a file
## or a link (%u), and no TryExec (it named the .deb's program).
static func entry_for(packaged: String, path: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for line: String in packaged.split("\n"):
		if line.begins_with("Exec="):
			line = "Exec=%s %%u" % exec_quoted(path)
		elif line.begins_with("TryExec="):
			continue
		lines.append(line)
	return "\n".join(lines)


## The entry in the person's menu, or "".
static func installed_entry() -> String:
	var path: String = _entry_in(data_home())
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Whether the person's menu has this copy (its Exec names it).
static func installed(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> bool:
	return installed_entry().contains("Exec=%s %%u" % exec_quoted(command(exe, image)))


## The program an entry's Exec names, as [method exec_quoted] wrote it (its
## quotes, escapes and doubled % undone); "" for none.
static func exec_named(entry: String) -> String:
	for line: String in entry.split("\n"):
		if not line.begins_with("Exec="):
			continue
		var value: String = line.substr(5).replace("%%", "%").replace("\\\\", "\\")
		if not value.begins_with("\""):
			return value.get_slice(" ", 0)
		var out: String = ""
		var at: int = 1
		while at < value.length():
			var character: String = value[at]
			if character == "\\" and at + 1 < value.length():
				out += value[at + 1]
				at += 2
				continue
			if character == "\"":
				return out
			out += character
			at += 1
		return ""
	return ""


## The person's entry made this copy's again, quietly, at a start, when the
## one it names has gone or is this copy's own in an older shape: an AppImage
## moved from Downloads to ~/Applications, the usual tidy-up, left the menu,
## the model files and every link at a file no longer there (desktopwalk2
## L4); another AppImage run is the person's Brickworks now; a .tar.xz's entry
## that ran the program before the .tar.xz carried its launcher. Only for a
## copy that adds itself (the AppImage, the .tar.xz), never a .deb's. True
## when it was rewritten.
static func follow(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> bool:
	if package_share(exe, image).is_empty():
		return false
	var entry: String = installed_entry()
	if entry.is_empty():
		return false
	if installed(exe, image):
		return follow_thumbnailer(exe, image)
	var named: String = exec_named(entry)
	var mine: String = command(exe, image)
	if named.is_empty() or named == mine:
		return false
	var gone: bool = not FileAccess.file_exists(named)
	var another_image: bool = not image.is_empty() and named.ends_with(".AppImage")
	var older_shape: bool = named == exe
	if not (gone or another_image or older_shape):
		return false
	var file: FileAccess = FileAccess.open(_entry_in(data_home()), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(entry_for(entry, mine))
	file.close()
	_add_thumbnailer(package_share(exe, image), data_home(), mine)
	print("%s: the menu's entry follows this copy: %s (was %s)" % [FLAG, mine, named])
	return true


## The model files' thumbnailer, under a data folder: how a file browser
## finds what draws a picture of each model.
const THUMBNAILER := "thumbnailers/" + APP_ID + ".thumbnailer"


## The package's thumbnailer entry (tools/release.py desktop_files) made
## this copy's: TryExec and Exec [param path], the AppImage file or the
## .tar.xz's launcher, whose --thumbnail draws the model headless from a
## data folder of its own (tools/release.py THUMBNAIL_SH). Quoted as an
## entry's Exec is: the factories read it as a key file's string and part
## it as a shell does.
static func thumbnailer_for(packaged: String, path: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for line: String in packaged.split("\n"):
		if line.begins_with("TryExec="):
			line = "TryExec=" + path.replace("\\", "\\\\")
		elif line.begins_with("Exec="):
			line = "Exec=%s --thumbnail %%i %%o %%s" % exec_quoted(path)
		lines.append(line)
	return "\n".join(lines)


## The copy's thumbnailer in the person's thumbnailers/, beside its menu
## entry: the AppImage registered none, so a file browser showed no model's
## picture to its people where the .deb's showed every one (desktopwalk2
## L4). Not where a thumbnailer of the app's is in the system's folders (the
## .deb's): the person's own is read first, and would stand in front of it.
## True when written.
static func _add_thumbnailer(share: String, home: String, path: String) -> bool:
	var packaged: String = share.path_join(THUMBNAILER)
	if share.is_empty() or not FileAccess.file_exists(packaged) or system_thumbnailer():
		return false
	var target: String = home.path_join(THUMBNAILER)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(thumbnailer_for(FileAccess.get_file_as_string(packaged), path))
	file.close()
	return true


## Whether the system's data folders ($XDG_DATA_DIRS) hold a thumbnailer of
## the app's: the .deb installed.
static func system_thumbnailer() -> bool:
	var folders: String = OS.get_environment("XDG_DATA_DIRS")
	for folder: String in (folders if not folders.is_empty() else "/usr/local/share:/usr/share").split(":", false):
		if FileAccess.file_exists(folder.path_join(THUMBNAILER)):
			return true
	return false


## The person's menu has this copy, its thumbnailer not (added by a copy
## before it carried one, 0.20.4 and older, and updated in place since):
## added now, quietly, at a start. True when written.
static func follow_thumbnailer(exe: String = OS.get_executable_path(), image: String = OS.get_environment("APPIMAGE")) -> bool:
	var share: String = package_share(exe, image)
	if share.is_empty() or not installed(exe, image):
		return false
	var mine: String = command(exe, image)
	var target: String = data_home().path_join(THUMBNAILER)
	if FileAccess.file_exists(target) and FileAccess.get_file_as_string(target).contains(
			"Exec=%s --thumbnail" % exec_quoted(mine)):
		return false
	return _add_thumbnailer(share, data_home(), mine)


## This copy put in the person's menu, with its file types and the
## brickworks: links: "" when done, else why not, in a person's words.
## [param from]: a package's share folder in place of this copy's (a probe's).
static func install(from: String = "") -> String:
	var share: String = from if not from.is_empty() else package_share()
	if share.is_empty():
		return "Only the AppImage and the .tar.xz add themselves to the menu; the .deb is in it already"
	var home: String = data_home()
	var written: Array[String] = []
	var entry: String = _entry_in(home)
	DirAccess.make_dir_recursive_absolute(entry.get_base_dir())
	var file: FileAccess = FileAccess.open(entry, FileAccess.WRITE)
	if file == null:
		return "Couldn't write %s" % entry
	file.store_string(entry_for(FileAccess.get_file_as_string(_entry_in(share)), command()))
	file.close()
	written.append(entry)
	for relative: String in _carried_in(share):
		var target: String = home.path_join(relative)
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if DirAccess.copy_absolute(share.path_join(relative), target) == OK:
			written.append(target)
	if _add_thumbnailer(share, home, command()):
		written.append(home.path_join(THUMBNAILER))
	_databases(home)
	_answers = -1
	print("%s: added Brickworks to the menu, %d files in %s" % [FLAG, written.size(), home])
	return ""


## The entry and what came with it taken out of the person's menu.
static func remove() -> String:
	var home: String = data_home()
	var paths: PackedStringArray = PackedStringArray([_entry_in(home), home.path_join(THUMBNAILER)])
	for relative: String in _carried_in(home):
		paths.append(home.path_join(relative))
	var gone: int = 0
	for path: String in paths:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) == OK:
			gone += 1
	_databases(home)
	_answers = -1
	print("%s: took %d files out of %s" % [REMOVE_FLAG, gone, home])
	return ""


## The icons and MIME types of the app's under [param share], each as its
## path under it.
static func _carried_in(share: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var mime: String = "mime/packages/%s.xml" % APP_ID
	if FileAccess.file_exists(share.path_join(mime)):
		found.append(mime)
	var theme: String = share.path_join("icons/hicolor")
	if DirAccess.dir_exists_absolute(theme):
		for size: String in DirAccess.get_directories_at(theme):
			for extension: String in ["png", "svg"]:
				var icon: String = "icons/hicolor/%s/apps/%s.%s" % [size, APP_ID, extension]
				if FileAccess.file_exists(share.path_join(icon)):
					found.append(icon)
	return found


## The desktop told: the MIME database (the model files' types), the
## entries' cache (which app opens a type, and the links), each where the
## system has the tool.
static func _databases(home: String) -> void:
	for pair: Array in [["update-mime-database", home.path_join("mime")],
			["update-desktop-database", home.path_join("applications")]]:
		if DirAccess.dir_exists_absolute(str(pair[1])) and not _found(str(pair[0])).is_empty():
			OS.execute(_found(str(pair[0])), [str(pair[1])])


## [param program] on PATH, or "".
static func _found(program: String) -> String:
	for folder: String in OS.get_environment("PATH").split(":", false):
		if FileAccess.file_exists(folder.path_join(program)):
			return folder.path_join(program)
	return ""


## Whether a brickworks: link reaches the app: on Linux, the desktop names
## the app's entry as the handler of the links (the .deb's, or the one
## [method install] added); on a Mac, a package's app, whose Info.plist
## names the links (Launch Services reads it as the app first starts); on
## Windows, the installer's key for them opens this very program (the zip
## writes none). Asked once a run.
static func answers_links() -> bool:
	if _answers < 0:
		if OS.has_feature("macos"):
			_answers = 1 if OS.has_feature("template") else 0
		elif OS.has_feature("windows"):
			_answers = 1 if OS.has_feature("template") and windows_handler(_windows_query()) else 0
		else:
			_answers = 1 if handler(_query_handler()) else 0
	return _answers == 1


## Whether reg.exe's answer [param said] for the links' key opens this very
## program (Brickworks.exe where the installer put it).
static func windows_handler(said: String, program: String = OS.get_executable_path()) -> bool:
	return said.replace("/", "\\").to_lower().contains(
		"\"%s\" \"%%1\"" % program.replace("/", "\\").to_lower())


static func _windows_query() -> String:
	var output: Array = []
	OS.execute("reg", ["query", "HKCU\\Software\\Classes\\brickworks\\shell\\open\\command", "/ve"], output)
	return str(output[0]) if not output.is_empty() else ""


## Whether xdg-mime's answer [param said] names the app's entry.
static func handler(said: String) -> bool:
	return said.strip_edges() == APP_ID + ".desktop"


static func _query_handler() -> String:
	if OS.has_feature("web") or not OS.get_name() in ["Linux", "FreeBSD"]:
		return ""
	var program: String = _found("xdg-mime")
	if program.is_empty():
		return ""
	var output: Array = []
	OS.execute(program, ["query", "default", LINK_TYPE], output)
	return str(output[0]) if not output.is_empty() else ""


## Whether to offer it in the bell at this start: a person's AppImage or
## .tar.xz run (never a check's), whose package carries the entry, not in
## the menu yet, and not answered before.
static func offer_wanted() -> bool:
	return can_add() and not installed() and not FileAccess.file_exists(OFFERED)


## Whether this copy can add itself to the menu, as the bell and Settings ›
## General offer it: a person's AppImage or .tar.xz run (never a check's)
## whose package carries the entry.
static func can_add() -> bool:
	return (OS.has_feature("template") and not Outside.held() or not share_for_probe.is_empty()) \
		and not package_share().is_empty()


## The offer answered (Add it, or Not now in the bell; Settings' Add to apps
## menu): the bell asks no more. Written as the person answers, never as the
## bell is posted: 0.20.0 wrote it the second the first window came up, a dot
## on the bell behind Welcome, and somebody who never opened the bell that
## run was never offered it again (desktopwalk2 L4).
static func offered() -> void:
	var file: FileAccess = FileAccess.open(OFFERED, FileAccess.WRITE)
	if file != null:
		file.store_string(Time.get_datetime_string_from_system(true) + "\n")
		file.close()


## `--install-desktop` or `--remove-desktop` from a terminal (BrickworksLoop):
## done, said, and the exit 0, or why not and 1.
static func run(arguments: PackedStringArray) -> int:
	var why: String = remove() if arguments.has(REMOVE_FLAG) else install()
	if not why.is_empty():
		printerr("Brickworks: " + why)
		return 1
	return 0


static func asked(arguments: PackedStringArray) -> bool:
	return arguments.has(FLAG) or arguments.has(REMOVE_FLAG)
