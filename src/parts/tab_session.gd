## Which tab this is — or, on the desktop, which window — and where its own
## working state is kept.
##
## Everything under user:// is shared: by every tab of the site in a
## browser (it is the site's IndexedDB), and by every window of the app on
## a computer (it is one folder). The person's saved models and settings
## are shared on purpose. The model on the baseplate is not: two tabs each
## restored the one autosave and wrote it in turn, so both reopened the
## same model, under the name of whichever wrote last, and the connector's
## address was one per browser, so a second tab switching it on took it
## from the first (2026-10-13).
##
## So each tab has a short id of its own, and its working model and its
## Claude connector live under user://sessions/<id>/. On the web the page
## chooses it before the engine starts (src/boot/shell.html): kept in
## sessionStorage, which a reload keeps and no other tab has, and held with
## a Web Lock while the page is open. On the desktop a window holds one by
## a lock folder with its process id in it ([method _hold]). A tab or
## window with none of its own takes the most recently used one nobody
## holds — so closing the browser, or the app, and coming back opens what
## was there, as it always did — and otherwise starts a new one.
##
## File, New tab (New window on the desktop) opens one on a new model
## ([method open_another]): it takes a new id at once, never one another
## left, and begins on an empty baseplate. There was no way to start a
## second model from the app: a person had to open the site again
## themselves, and that tab came up on an older model nobody held.
##
## The id is also what Claude is shown: every tab with the connector on is
## a target of its own, called by this id and its model's name (api/mcp.js).
class_name TabSession
extends RefCounted

const ROOT := "user://sessions/"
## What an id looks like: lowercase letters and digits that cannot be
## misread for one another (no i, l, o, 0 or 1).
const SHAPE := "^[a-z2-9]{4,12}$"
const LETTERS := "abcdefghjkmnpqrstuvwxyz23456789"
## Where the working model and the connector were kept before each tab
## had its own: taken by the first tab to open, once.
const LEGACY_AUTOSAVE := "user://autosave.ldr"
const LEGACY_CONNECTOR := "user://claude_connector.json"
## A window's hold is good while it has said so within this long (it says
## so every minute, Main): a window that crashed lets its session go after
## three minutes, and at once where the system can say its process has gone.
const HELD_FOR_S := 180
## What a window opened by New window is started with: a session of its
## own, not one another window left. The web's is ?new in the address.
const NEW_WINDOW := "--new-session"
## What a window started again by Restart, or by an update, is started with:
## the session it had, so it opens the model it was showing (Updater).
const SAME_SESSION := "--session="
## The model files the app opens when the system hands it one: those File,
## Open from a file reads (ModelFilePicker), which the packages register
## with each system (tools/release.py).
const MODEL_FILES := ["ldr", "mpd", "io", "lxf", "lxfml"]

static var _id: String = ""
## A run driven from the command line (a design, a render, a benchmark) is
## nobody's window: it holds no session and moves nothing. Main sets this
## before anything asks.
static var driven: bool = false
## A shared model's viewer (Main, as it sets [member driven]): no folder of
## its own is made.
static var viewing: bool = false
## The mark in a desktop session's folder while its window starts: made as
## the window takes the session ([method _hold]), taken away once its start
## is on the screen ([method started], Main._mark_shown). A hold left by a
## window that has gone, with this beside it, is a window that stopped
## while it was starting.
const STARTING := "starting"
## A session this window did not take back, though it was the newest free
## one, because the window before stopped while starting it: begun again on
## it, it would most likely stop again (a model that crashes the app as it
## opens). This window began on a new model instead, the desktop's Start
## without reopening your last model (the web's stop screen,
## src/boot/shell.html safeStart); Main says so and offers it again. "" when
## none was passed over (desktopback, 12-13).
static var passed_over: String = ""


## This tab's id, chosen the first time anything asks.
static func id() -> String:
	if _id.is_empty():
		_claim()
	return _id


## Be [param given] rather than choose: for a probe playing several tabs
## in one process, each with its own working state.
static func use(given: String) -> void:
	_id = given


## This tab or window was opened by New tab or New window: it begins on an
## empty baseplate (Main), not on the sample a first visit is shown, in a
## session of its own. Not a start given a file or a link: that takes back
## the session the person left, as a plain start does, and opens the file in
## a tab beside its work (Main._open_given). It took a new session, and the
## unsaved work left in the last one was never offered again: every later
## start took the newest, the file's (desktopwalk2 L1, 12-15).
static func opened_new() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("window.brickworksTabNew === true", true))
	return OS.get_cmdline_user_args().has(NEW_WINDOW)


## A safe start's (the stop screen's Start without reopening your last
## model, src/boot/shell.html safeStart): the session the stop left, kept as it
## was, and this tab's again at its next start until this one holds work of
## the person's ([method keep_here]); "" for any other start, and on the
## desktop, which has no such screen.
static func left_behind() -> String:
	if not OS.has_feature("web"):
		return ""
	var said: Variant = JavaScriptBridge.eval("window.brickworksTabLeft || ''", true)
	return str(said) if said != null and shaped(str(said)) else ""


## A safe start holds work of the person's now: its session is this tab's from
## here on, and a tab with none of its own takes the newest again, not the
## session the stop left.
static func keep_here() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.brickworksTabKeep && window.brickworksTabKeep()", true)


## The session the stop left opened again: the page started again on it, as
## a plain start of this tab.
static func go_back() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.brickworksTabBack && window.brickworksTabBack()", true)


## The tabs [param session] left, by their titles in their order, as its
## tabs.json says them (Main._tabs_now); its one model's for a session from
## before tabs.json, or none.
static func tabs_left(session: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not shaped(session):
		return out
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT + session + "/tabs.json")) \
		if FileAccess.file_exists(ROOT + session + "/tabs.json") else null
	if said is Dictionary and (said as Dictionary).get("tabs") is Array:
		for entry: Variant in (said as Dictionary)["tabs"]:
			if entry is Dictionary:
				out.append(str((entry as Dictionary).get("title", "Untitled")))
	elif FileAccess.file_exists(ROOT + session + "/autosave.ldr"):
		out.append("")
	return out


## The model the system asked this window to open, or "": a model
## double-clicked, or dropped on the app's icon. It comes as a bare path on
## the command line: the file associations the Windows installer and the
## Linux packages make run the app with it, and on macOS Godot adds the file
## Finder opened the same way. A window that is up takes it from a second
## start (DeskHandoff); with none up, the start takes back the last session
## and opens it in a tab beside the work it holds ([method opened_new]).
##
## A file:// address is taken as its path: the Linux entry runs the app with
## %u since it opens brickworks: links too (AppLink), and a file manager may
## hand a file over as its address then.
static func given_file() -> String:
	if OS.has_feature("web"):
		return handed_file()
	for argument: String in OS.get_cmdline_args():
		var path: String = file_of(argument)
		if not path.begins_with("-") and path.get_extension().to_lower() in MODEL_FILES \
				and FileAccess.file_exists(path):
			return path
	return ""


## In a browser, the model a page of the site handed the studio, or "": a
## file dropped on /open-io, /open-lxf, /open-ldraw, /linux,
## /instructions-maker or /parts-list (web/open-file.js), which keeps it in
## the site's own IndexedDB and opens /app?handed=<id>. The page's loader writes it into the engine's files
## before the engine starts, at HANDED/<id>/<its name> (src/boot/shell.html
## handedInTime), so it opens as a file double-clicked on the desktop does:
## in a tab of its own beside the work left here (Main._open_given). An id
## not of its shape, or one whose file never came, is no file.
static func handed_file() -> String:
	return handed_of(MODEL_FILES, OS.get_cmdline_user_args(), HANDED)


## In a browser, what a page of the site handed the studio for one of its
## tools (searchpages, 2026-12-17): {"for", "path"}, or {} for none. The
## page's address says which (?handed=<id>&for=<tool>, --for=): a picture
## dropped on /mosaic-maker for the mosaic's panel, a 3D model on
## /3d-to-bricks for Brickify's, a model on /instructions-maker or
## /parts-list opened as any handed model is (handed_file) and shown with its
## booklet or its parts list (Main._open_handed). A file not of the tool's
## kinds is none.
static func handed_tool() -> Dictionary:
	return handed_tool_of(OS.get_cmdline_user_args(), HANDED)


## [method handed_tool] as [param arguments] ask it of the files under
## [param root] (a probe's folder in place of HANDED).
static func handed_tool_of(arguments: PackedStringArray, root: String) -> Dictionary:
	var wanted: String = ""
	for argument: String in arguments:
		if argument.begins_with(HANDED_FOR):
			wanted = argument.trim_prefix(HANDED_FOR)
	if not HANDED_TOOLS.has(wanted):
		return {}
	var path: String = handed_of(HANDED_TOOLS[wanted], arguments, root)
	return {} if path.is_empty() else {"for": wanted, "path": path}


## The file [param arguments]' --handed= id names under [param root] of one
## of [param kinds], or "" ([method handed_file]).
static func handed_of(kinds: Array, arguments: PackedStringArray, root: String) -> String:
	for argument: String in arguments:
		if not argument.begins_with(HANDED_ARGUMENT):
			continue
		var id: String = argument.trim_prefix(HANDED_ARGUMENT)
		if RegEx.create_from_string(HANDED_SHAPE).search(id) == null \
				or not DirAccess.dir_exists_absolute(root + id):
			return ""
		for name: String in DirAccess.get_files_at(root + id):
			if name.get_extension().to_lower() in kinds:
				return root + id + "/" + name
		return ""
	return ""


## Where the page's loader writes a handed file ([method handed_file]), the
## argument its address gives (?handed=<id>), and an id's shape.
const HANDED := "/handed/"
const HANDED_ARGUMENT := "--handed="
const HANDED_SHAPE := "^[A-Za-z0-9]{8,40}$"
## The tool a handed file is for (?for=, [method handed_tool]) and the kinds
## each takes: the pictures PickImage reads, the 3D models MeshFile reads
## (MeshFile.KINDS), the model files the studio opens.
const HANDED_FOR := "--for="
const HANDED_TOOLS := {
	"mosaic": ["png", "jpg", "jpeg", "webp", "bmp"],
	"brickify": ["obj", "stl", "gltf", "glb", "ply", "3mf", "vox", "fbx"],
	"steps": MODEL_FILES,
	"parts": MODEL_FILES,
}


## [param argument] as a path: a file:// address's own (file:///home/a/b%20c.ldr
## is /home/a/b c.ldr, file://localhost/... too), any other as it is.
static func file_of(argument: String) -> String:
	if not argument.begins_with("file://"):
		return argument
	var rest: String = argument.substr(7)
	if rest.begins_with("localhost/"):
		rest = rest.substr(9)
	return rest.get_slice("?", 0).get_slice("#", 0).uri_decode() if rest.begins_with("/") else argument


## File, New tab: the app again in a tab of its own, on a new model, this
## one left as it is. Opened in the click itself, since a browser lets a
## page open a tab only in answer to one (Shell.IN_THE_PRESS); noopener,
## so the two pages do not share one thread. On the desktop, New window:
## the app started again ([method window_arguments]).
##
## [param then] is what the new one opens once it is up, as its address
## says it in a browser and its command line on the desktop: {"library":
## an id} a model of the library (Main._maybe_open_library), {"copy": a
## link's id} a gallery model copied (Main._maybe_copy). LibraryDialog.
##
## [param own_session] false: the app on the session the person left, as a
## plain start takes it, not a new one. The desktop viewer's Open in
## Brickworks with no studio window up, which holds no session itself: its
## copy began a new session, and the work left in the last was never offered
## again (deskreopen, desktopwalk2 L1's sibling).
static func open_another(then: Dictionary = {}, own_session: bool = true) -> void:
	if OS.has_feature("web"):
		var query: String = "?new=1"
		for key: String in then:
			query += "&%s=%s" % [key.uri_encode(), str(then[key]).uri_encode()]
		JavaScriptBridge.eval("""
			(() => {
				const there = new URL(location.href);
				there.search = %s;
				there.hash = "";
				window.open(there.href, "_blank", "noopener");
			})();
		""" % JSON.stringify(query), true)
		return
	var arguments: PackedStringArray = window_arguments()
	if not own_session:
		arguments.remove_at(arguments.find(NEW_WINDOW))
	for key: String in then:
		arguments.append("--%s=%s" % [key, then[key]])
	var pid: int = OS.create_instance(arguments)
	started_pid = maxi(pid, 0)
	if pid <= 0:
		push_warning("could not start another window")


## The process the last [method open_another] started on the desktop, 0 when
## it could not start one: the viewer's Open in Brickworks closes only once
## the app is on its way, and a probe stops the copy it started.
static var started_pid: int = 0


## How New window starts the app again: as this one draws, from the same
## project when it runs from source, and with a session of its own. Not this
## run's own switches (a model to open, a port, a script): the new window is
## the app as it opens for anyone, on a new model.
static func window_arguments() -> PackedStringArray:
	var arguments := PackedStringArray()
	if not OS.has_feature("template"):
		arguments.append_array(["--path", ProjectSettings.globalize_path("res://")])
	if DisplayServer.get_name() == "headless":
		arguments.append("--headless")
	else:
		arguments.append_array([
			"--rendering-driver", RenderingServer.get_current_rendering_driver_name(),
			"--rendering-method", RenderingServer.get_current_rendering_method()])
	arguments.append_array(["--", NEW_WINDOW])
	return arguments


## Where else a model is saved from, in words: another tab in a browser,
## another window on the desktop.
static func elsewhere() -> String:
	return "another tab" if OS.has_feature("web") else "another window"


## A file of this tab's own.
static func path(file: String) -> String:
	return ROOT + id() + "/" + file


## Where this tab's working model is kept (ModelStore).
static func autosave() -> String:
	return path("autosave.ldr")


static func shaped(text: String) -> bool:
	return RegEx.create_from_string(SHAPE).search(text) != null


static func fresh_id() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(5)
	var made: String = ""
	for byte: int in bytes:
		made += LETTERS[byte % LETTERS.length()]
	return made


static func _claim() -> void:
	var takes_legacy: bool = false
	if OS.has_feature("web"):
		var given: Variant = JavaScriptBridge.eval("window.brickworksTab || ''", true)
		_id = str(given) if given != null and shaped(str(given)) else fresh_id()
		takes_legacy = bool(JavaScriptBridge.eval("window.brickworksTabLegacy === true", true))
	elif driven or OS.get_cmdline_args().has("--script"):
		# A probe, or a run driven from the command line, is nobody's
		# window: it holds nothing, and it leaves the working state from
		# before alone — a design run had otherwise taken the session the
		# person's next window would have opened.
		_id = "probe"
	else:
		var again: String = _again()
		_id = again if not again.is_empty() and _hold(again) else _claim_here(not opened_new())
		takes_legacy = not opened_new()
	# Not for a shared model's viewer a link opened: it writes nothing there,
	# and an empty "probe" folder was left in the person's home (desktopwalk2
	# L3). A probe's and a design run's files go there still.
	if not viewing:
		DirAccess.make_dir_recursive_absolute(ROOT + _id)
	if takes_legacy:
		_move(LEGACY_AUTOSAVE, autosave())
		_move(LEGACY_CONNECTOR, path("claude_connector.json"))


## The session a restarted window was given back (--session=), or "".
static func _again() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SAME_SESSION) and shaped(argument.substr(SAME_SESSION.length())):
			return argument.substr(SAME_SESSION.length())
	return ""


## The old file into this tab's folder, unless this tab has one already.
## A rename, so a second window starting at the same moment finds it gone.
static func _move(from: String, to: String) -> void:
	if not FileAccess.file_exists(from) or FileAccess.file_exists(to):
		return
	DirAccess.rename_absolute(from, to)


## A window's session: the newest nobody holds, or a new one. Only a new
## one when not [param reclaim] (New window).
static func _claim_here(reclaim: bool = true) -> String:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var free: Array = []
	for name: String in DirAccess.get_directories_at(ROOT) if reclaim else PackedStringArray():
		if shaped(name) and not _held(name):
			free.append([_latest(name), name])
	free.sort()
	free.reverse()
	for pair: Array in free:
		var name: String = str(pair[1])
		if stopped_starting(name):
			passed_over = name
			break
		if _hold(name):
			return name
	for tries: int in 50:
		var made: String = fresh_id()
		if not DirAccess.dir_exists_absolute(ROOT + made) and _hold(made):
			return made
	return fresh_id()


## Whether the window that held [param name] stopped while it was starting:
## its hold left behind by a window that has gone (a clean close takes it
## away, [method release]), with the [constant STARTING] mark still there.
static func stopped_starting(name: String) -> bool:
	return DirAccess.dir_exists_absolute(ROOT + name + "/held") and not _held(name) \
		and FileAccess.file_exists(ROOT + name + "/" + STARTING)


## What the bell says of [member passed_over], given its tabs' titles
## ([method tabs_left]): the first model's name when it has one.
static func passed_over_words(titles: PackedStringArray) -> String:
	if titles.is_empty() or titles[0].is_empty():
		return String(TranslationServer.translate(
			"Brickworks closed while opening your last model, so it began on a new one. Yours is kept."))
	Language.keep_name(titles[0])
	return String(TranslationServer.translate(
		"Brickworks closed while opening “%s” last time, so it began on a new model. Yours is kept.")) \
		% titles[0]


## This window's start is on the screen: its [constant STARTING] mark goes,
## so a stop from here on does not hold its session back from the next.
static func started() -> void:
	if OS.has_feature("web") or _id.is_empty() or _id == "probe":
		return
	DirAccess.remove_absolute(ROOT + _id + "/" + STARTING)


## When anything in a session was last written.
static func _latest(name: String) -> int:
	var newest: int = 0
	for file: String in DirAccess.get_files_at(ROOT + name):
		newest = maxi(newest, FileAccess.get_modified_time(ROOT + name + "/" + file))
	return newest


static func _held(name: String) -> bool:
	var pid_file: String = ROOT + name + "/held/pid"
	if not FileAccess.file_exists(pid_file):
		# A hold with no id in it is not one this app makes; an empty folder
		# is gone over by the rename in _hold.
		return false
	var pid: int = FileAccess.get_file_as_string(pid_file).strip_edges().to_int()
	if pid <= 0 or pid == OS.get_process_id():
		return false
	# Not OS.is_process_running: it knows only processes this one started,
	# and called every other window's hold gone, so two windows took one.
	if DirAccess.dir_exists_absolute("/proc/self") and not DirAccess.dir_exists_absolute("/proc/%d" % pid):
		return false
	return Time.get_unix_time_from_system() - FileAccess.get_modified_time(pid_file) < HELD_FOR_S


## Take [param name] for this window. The hold is a folder with this
## process's id already in it, renamed into place: a rename onto a folder
## that holds something fails, so two windows cannot both succeed, and no
## other window ever sees a hold without its id. (A hold made empty first
## and its id written after was read as left over by a window that had
## gone, in that moment, and two windows starting together both took it.)
static func _hold(name: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ROOT + name)
	var lock: String = ROOT + name + "/held"
	var mine: String = ROOT + name + "/held-%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(mine)
	var file: FileAccess = FileAccess.open(mine + "/pid", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(str(OS.get_process_id()))
	file.close()
	var took: bool = DirAccess.rename_absolute(mine, lock) == OK
	if not took and not _held(name):
		# Left by a window that has gone.
		DirAccess.remove_absolute(lock + "/pid")
		DirAccess.remove_absolute(lock)
		took = DirAccess.rename_absolute(mine, lock) == OK
	if not took:
		DirAccess.remove_absolute(mine + "/pid")
		DirAccess.remove_absolute(mine)
		return false
	_id = name
	var mark: FileAccess = FileAccess.open(ROOT + name + "/" + STARTING, FileAccess.WRITE)
	if mark != null:
		mark.store_string(str(OS.get_process_id()))
		mark.close()
	return true


## Say this window still holds its session. Called now and then while it
## runs (Main); nothing on the web, where the page's lock does it.
static func still_here() -> void:
	if OS.has_feature("web") or _id.is_empty() or _id == "probe":
		return
	if not DirAccess.dir_exists_absolute(ROOT + _id + "/held"):
		return
	var file: FileAccess = FileAccess.open(ROOT + _id + "/held/pid", FileAccess.WRITE)
	if file != null:
		file.store_string(str(OS.get_process_id()))
		file.close()


## Let it go as the window closes, so the next one to open takes it at once.
static func release() -> void:
	if OS.has_feature("web") or _id.is_empty() or _id == "probe":
		return
	DirAccess.remove_absolute(ROOT + _id + "/held/pid")
	DirAccess.remove_absolute(ROOT + _id + "/held")
	DirAccess.remove_absolute(ROOT + _id + "/" + STARTING)


## Files another tab stored since this one last asked, copied into this
## tab's user:// by the page: [{path (user://…), gone}]. Always empty on the
## desktop, where every window reads the one folder.
static func changed_elsewhere() -> Array:
	if not OS.has_feature("web"):
		return []
	var said: Variant = JavaScriptBridge.eval(
		"window.brickworksTakeChanges ? window.brickworksTakeChanges() : '[]'", true)
	var parsed: Variant = JSON.parse_string(str(said)) if said != null else null
	var found: Array = []
	if not parsed is Array:
		return found
	var root: String = ProjectSettings.globalize_path("user://")
	if not root.ends_with("/"):
		root += "/"
	for change: Variant in parsed as Array:
		if not change is Dictionary:
			continue
		var at: String = str((change as Dictionary).get("path", ""))
		if not at.begins_with(root):
			continue
		found.append({"path": "user://" + at.substr(root.length()),
			"gone": bool((change as Dictionary).get("gone", false))})
	return found


## A write that is not a save (a setting, the parts bin's shelf), so the
## page does not copy another tab's over it before this one is stored.
static func writing(path: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.brickworksWriting && window.brickworksWriting(%s)"
		% JSON.stringify(ProjectSettings.globalize_path(path)), true)
