## One window of the desktop app takes what a second start was given
## (desktopwalk 5, 2026-12-15).
##
## With Brickworks open, a model double-clicked, opened from the file manager
## or a brickworks: link started another whole copy of the app: 25 to 30 s on
## its splash each, a window laid exactly over the last, while a file dropped
## on the window opened in a tab in 2 s. Every desktop editor hands a second
## open to the window already up.
##
## So a desktop start given a file or a link, before it holds a session or
## marks itself running (Main._ready, right after --about), looks for a
## studio window of the app that is up ([method _windows_up]): a session held
## by a live process (TabSession) whose window takes opens, the one in front
## last first. It writes what it was given into that window's inbox
## (sessions/ID/inbox/, written beside and renamed into place whole) and waits
## up to [constant WAIT_MS] for the window to take it (the file gone), then
## ends. A window that does not take it in time (stopped, or hung) has it
## taken back, and this start opens it itself, as before.
##
## A studio window takes what is handed to it on a thread of its own, ten
## times a second ([method _take_loop]), and its main loop opens it at its
## next frame ([method taken]): a file in a tab of its own as a drop does
## (ModelBar.open_dropped), a link as the start would have opened it
## (Main._take_handed), and the window comes to the front. Taken by the main
## loop, between frames, a hand-off waited on the frame: on a machine with no
## GPU (Ubuntu's runner, Mesa's software Vulkan) the first frame of a model
## just opened held the main loop 24 s while the driver compiled its
## pipelines, the launcher's 5 s and then the second start's own ran out, and
## a second window opened (deblaunch, real systems 0.20.1). A window whose
## main loop has not run for [constant ALIVE_MS] is hung, and takes nothing.
## The viewer's Open in Brickworks hands its copy over the same way
## ([method hand]) rather than start the app again. New window is a window
## of its own still.
##
## A viewer (the window a brickworks:// link or --view opens, a shared model
## to look at) takes no hand-off: it cannot open a file, so one it took it
## would have to hold while a studio started, and two reviews of that design
## found files lost in the holding (a second file a moment after the first,
## a viewer closed while it waited, a request taken as it stopped:
## deskpolish, 12-17). A model opened with only a viewer up starts the
## studio as it would with nothing up, on the session the person left, the
## file in a tab beside that work; and that studio, once it listens, asks
## each viewer up to give way ([method viewers_leave]), as the viewer's own
## Open in Brickworks leaves for the studio. A double-click had started a
## whole studio stacked over the viewer, and both stayed (desktopwalk2 L3).
class_name DeskHandoff
extends RefCounted

## Where viewers say they are up: user://viewers/<process id>/, never a
## session (a plain start takes the newest session nobody holds, and an
## empty one of a viewer's would have hidden the person's work), holding
## held/pid, said again every minute ([method still_here]), and [constant
## LEAVE] once a studio asks it to go.
const VIEWERS := "user://viewers/"
const LEAVE := "leave"
## This window's viewer folder, "" when it is no viewer.
static var _viewer: String = ""

## A window's inbox, in its session's folder (TabSession.path).
const INBOX := "inbox/"
## Touched each time the window comes to the front: the window a hand-off
## goes to first.
const FRONT := "front"
## How long a start waits for a window to take what it handed over, ms.
const WAIT_MS := 5000
## How often a window's thread looks in its inbox, ms.
const LOOK_MS := 100
## A window takes hand-offs while its main loop has run within this long,
## ms: a frame the driver holds up (24 s above) still takes them, and they
## open once it ends; a window stuck longer than this is hung, takes
## nothing, and a start opens its file itself.
const ALIVE_MS := 60000

## Whether this window takes hand-offs ([method listen]). Main loop only.
static var _listening: bool = false
## The thread that takes them ([method _take_loop]).
static var _taker: Thread = null
## What the thread shares with the main loop, under [member _lock]: the
## inbox it looks in, what it took that the main loop has not yet, when the
## main loop last asked ([method taken]), how long a main loop not seen is
## still alive, and whether it is to stop.
static var _lock := Mutex.new()
static var _inbox: String = ""
static var _took: Array = []
static var _seen: int = 0
static var _alive_ms: int = ALIVE_MS
static var _stopping: bool = false


## What this start was given to open, as a hand-off says it: {"file": path}
## or {"link": text}; {} for nothing to hand over: no file and no link, a New
## window, a restart, a run driven from the command line ([param driven]) or
## a probe's, a headless one, and the web.
static func given(driven: bool) -> Dictionary:
	if OS.has_feature("web") or driven or DisplayServer.get_name() == "headless" \
			or OS.get_cmdline_args().has("--script"):
		return {}
	var mine: PackedStringArray = OS.get_cmdline_user_args()
	if mine.has(TabSession.NEW_WINDOW) or Array(mine).any(func(argument: String) -> bool:
			return argument.begins_with(TabSession.SAME_SESSION)):
		return {}
	var file: String = TabSession.given_file()
	if not file.is_empty():
		return {"file": ProjectSettings.globalize_path(file)}
	var link: String = AppLink.given()
	if not link.is_empty():
		return {"link": link}
	return {}


## [param what] ([method given]) handed to a studio window that is up; true
## once one took it, and this start ends. False when no window is up, or none
## took it within [constant WAIT_MS]: then it is this start's to open.
## Waited for in the call, no frame drawn: a start then quits in its first
## _ready as --about does. Waited for over frames, a release export drew the
## empty studio meanwhile and its quit after a hand-off ended in a SIGSEGV,
## exit 139, at every one of three walks' second starts (deskfiles).
## [param _tree] is kept for callers.
static func hand(_tree: SceneTree, what: Dictionary) -> bool:
	if what.is_empty():
		return false
	for name: String in _windows_up():
		var inbox: String = TabSession.ROOT + name + "/" + INBOX
		var stem: String = "%d-%s" % [OS.get_process_id(), TabSession.fresh_id()]
		var writing: String = inbox + stem + ".part"
		var ready: String = inbox + stem + ".json"
		var file: FileAccess = FileAccess.open(writing, FileAccess.WRITE)
		if file == null:
			continue
		var said: Dictionary = what.duplicate()
		said["from"] = OS.get_process_id()
		file.store_string(JSON.stringify(said))
		file.close()
		if DirAccess.rename_absolute(writing, ready) != OK:
			DirAccess.remove_absolute(writing)
			continue
		var since: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - since < WAIT_MS:
			if not FileAccess.file_exists(ready):
				print("handed to the window already open (%s): %s" % [name, JSON.stringify(what)])
				return true
			OS.delay_msec(50)
		# Not taken: taken back, unless the window takes it this moment (its
		# rename and this one cannot both succeed).
		var back: String = inbox + stem + ".back"
		if DirAccess.rename_absolute(ready, back) != OK:
			print("handed to the window already open (%s): %s" % [name, JSON.stringify(what)])
			return true
		DirAccess.remove_absolute(back)
		push_warning("the window already open (%s) did not take %s in %d ms: opened here"
			% [name, JSON.stringify(what), WAIT_MS])
		return false
	return false


## The studio windows up, by session, the one in front last first: a hold of
## a live process (TabSession._held) whose process listens ([method listen]:
## its id in the inbox's [constant LISTENER]), never this process's own. A
## viewer, or a window that took a session a studio left, listens to nothing.
static func _windows_up() -> PackedStringArray:
	var found: Array = []
	if not DirAccess.dir_exists_absolute(TabSession.ROOT):
		return PackedStringArray()
	for name: String in DirAccess.get_directories_at(TabSession.ROOT):
		if not TabSession.shaped(name) or not TabSession._held(name):
			continue
		var folder: String = TabSession.ROOT + name + "/"
		var holder: String = FileAccess.get_file_as_string(folder + "held/pid").strip_edges()
		var listener: String = folder + INBOX + LISTENER
		if holder.is_empty() or not FileAccess.file_exists(listener) \
				or FileAccess.get_file_as_string(listener).strip_edges() != holder:
			continue
		var front: String = TabSession.ROOT + name + "/" + FRONT
		found.append([FileAccess.get_modified_time(front) if FileAccess.file_exists(front) else 0, name])
	found.sort()
	found.reverse()
	var out := PackedStringArray()
	for pair: Array in found:
		out.append(str(pair[1]))
	return out


## This window takes hand-offs from here on: a studio window on the desktop
## whose session is its own (Main, once the studio is up). Its inbox made,
## its thread looking in it ([method _take_loop]), and it is the window in
## front ([method in_front]).
static func listen() -> void:
	if OS.has_feature("web") or TabSession.id() == "probe":
		return
	DirAccess.make_dir_recursive_absolute(TabSession.path(INBOX))
	var file: FileAccess = FileAccess.open(TabSession.path(INBOX + LISTENER), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(str(OS.get_process_id()))
	file.close()
	_listening = true
	_lock.lock()
	_inbox = TabSession.path(INBOX)
	_seen = Time.get_ticks_msec()
	_stopping = false
	_lock.unlock()
	if _taker == null:
		_taker = Thread.new()
		_taker.start(_take_loop)
	in_front()


## The window closing: its thread stops, and nothing more is taken (Main).
## A viewer's folder goes with it.
static func stop() -> void:
	if not _viewer.is_empty():
		_remove_folder(_viewer)
		_viewer = ""
		_remove_root()
	_listening = false
	if _taker == null:
		return
	_lock.lock()
	_stopping = true
	_lock.unlock()
	_taker.wait_to_finish()
	_taker = null


## This window is a viewer on the desktop (Main, as a viewer starts): its
## folder under [constant VIEWERS], so a studio that opens a model the
## person double-clicked can ask it to give way ([method viewers_leave]).
## The folders of viewers gone are cleared first.
static func mark_viewer() -> void:
	if OS.has_feature("web"):
		return
	_clear_viewers()
	var folder: String = VIEWERS + str(OS.get_process_id()) + "/"
	DirAccess.make_dir_recursive_absolute(folder + "held")
	if _write(folder + "held/pid", str(OS.get_process_id())):
		_viewer = folder


## Whether this window takes hand-offs ([method listen]).
static func listening() -> bool:
	return _listening


## Whether a studio has asked this viewer to give way: Main closes it.
static func asked_to_leave() -> bool:
	return not _viewer.is_empty() and FileAccess.file_exists(_viewer + LEAVE)


## A studio window given a model file, listening now: each viewer up gives
## way to it, as its Open in Brickworks would have (desktopwalk2 L3). Not a
## studio started from the menu: the person may look at both. The number
## asked.
static func viewers_leave() -> int:
	var asked: int = 0
	if OS.has_feature("web") or not DirAccess.dir_exists_absolute(VIEWERS):
		return asked
	_clear_viewers()
	for name: String in DirAccess.get_directories_at(VIEWERS):
		if name.is_valid_int() and name.to_int() != OS.get_process_id() and not _gone(name) \
				and _write(VIEWERS + name + "/" + LEAVE, str(OS.get_process_id())):
			asked += 1
	return asked


## A viewer says it is still up, every minute (Main, as a studio's hold is
## said): where the system cannot say a process has gone, a hold older than
## TabSession.HELD_FOR_S is a viewer gone.
static func still_here() -> void:
	if not _viewer.is_empty():
		_write(_viewer + "held/pid", str(OS.get_process_id()))


## The folders of viewers that have gone (killed, so they could not clear
## their own), as another viewer starts. By the process its name is: a
## viewer starting at the same moment, its hold not yet written, is a live
## process, and kept.
static func _clear_viewers() -> void:
	if not DirAccess.dir_exists_absolute(VIEWERS):
		return
	for name: String in DirAccess.get_directories_at(VIEWERS):
		if name.is_valid_int() and name.to_int() != OS.get_process_id() and _gone(name):
			_remove_folder(VIEWERS + name + "/")


## Whether the viewer [param name] (its process id) has gone: no process of
## that id where the system says (/proc), else a hold not said for
## TabSession.HELD_FOR_S.
static func _gone(name: String) -> bool:
	if DirAccess.dir_exists_absolute("/proc/self"):
		return not DirAccess.dir_exists_absolute("/proc/" + name)
	var pid_file: String = VIEWERS + name + "/held/pid"
	return FileAccess.file_exists(pid_file) \
		and Time.get_unix_time_from_system() - FileAccess.get_modified_time(pid_file) >= TabSession.HELD_FOR_S


static func _write(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


## [param folder] and what is in it, as a viewer lays it out.
static func _remove_folder(folder: String) -> void:
	for inner: String in DirAccess.get_directories_at(folder):
		_remove_folder(folder + inner + "/")
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder.trim_suffix("/"))


## user://viewers/ itself, once no viewer's folder is in it.
static func _remove_root() -> void:
	if DirAccess.dir_exists_absolute(VIEWERS) and DirAccess.get_directories_at(VIEWERS).is_empty() \
			and DirAccess.get_files_at(VIEWERS).is_empty():
		DirAccess.remove_absolute(VIEWERS.trim_suffix("/"))


## How long a main loop not seen is still alive, ms ([constant ALIVE_MS]):
## a probe's hung window, in seconds rather than a minute.
static func alive_for(ms: int) -> void:
	_lock.lock()
	_alive_ms = ms
	_lock.unlock()


## The file in a listening window's inbox that holds its process's id.
const LISTENER := "listener"


## This window came to the front: the next hand-off comes here first.
static func in_front() -> void:
	if not _listening:
		return
	var file: FileAccess = FileAccess.open(TabSession.path(FRONT), FileAccess.WRITE)
	if file != null:
		file.store_string(str(Time.get_unix_time_from_system()))
		file.close()


## What starts handed this window since the main loop last asked, as the
## thread took them: [{"file"} or {"link"}]. Asked each frame (Main), which
## is how the thread knows the main loop runs.
static func taken() -> Array:
	if not _listening:
		return []
	_lock.lock()
	_seen = Time.get_ticks_msec()
	var out: Array = _took
	_took = []
	_lock.unlock()
	return out


## The window's thread: its inbox looked in every [constant LOOK_MS] while
## the main loop runs ([constant ALIVE_MS]), whatever a frame is doing, until
## [method stop].
static func _take_loop() -> void:
	while true:
		_lock.lock()
		var stopping: bool = _stopping
		var inbox: String = _inbox
		var alive: bool = Time.get_ticks_msec() - _seen < _alive_ms
		_lock.unlock()
		if stopping:
			return
		if alive:
			var took: Array = _take_from(inbox)
			if not took.is_empty():
				_lock.lock()
				_took.append_array(took)
				_lock.unlock()
		OS.delay_msec(LOOK_MS)


## Each request in [param inbox] taken (its file renamed, which the start
## waits on) as it is read, and said in the window's log as it is taken: the
## release's smoke times a hand-off by that line.
static func _take_from(inbox: String) -> Array:
	var out: Array = []
	for file: String in DirAccess.get_files_at(inbox):
		if file.get_extension() != "json":
			continue
		var mine: String = inbox + file.get_basename() + ".taken"
		if DirAccess.rename_absolute(inbox + file, mine) != OK:
			continue
		var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(mine))
		DirAccess.remove_absolute(mine)
		if said is Dictionary:
			var what: Dictionary = of_argument(str(said["arg"])) if said.has("arg") else said
			if not what.is_empty():
				# Handed by a package's launcher, before any engine started
				# (said in the window's log; the release's smoke reads it).
				if said.has("arg"):
					what["by"] = "launcher"
				printerr("taken from another start%s: %s" % [" (its launcher)" if said.has("arg") else "",
					str(what.get("file", what.get("link", "")))])
				out.append(what)
	return out


## A package's launcher hands over the argument it was given as it is
## (tools/release.py HAND_OFF_SH, before the engine starts): [param given]
## read as the app reads its command line, {"file"} for a model file there
## (TabSession.given_file, a file:// address too), {"link"} for a brickworks
## link (AppLink), {} for anything else.
static func of_argument(given: String) -> Dictionary:
	var path: String = TabSession.file_of(given)
	if not path.begins_with("-") and path.get_extension().to_lower() in TabSession.MODEL_FILES \
			and FileAccess.file_exists(path):
		return {"file": path}
	if AppLink.is_link(given):
		return {"link": given}
	return {}
