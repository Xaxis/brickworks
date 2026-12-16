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
## A studio window looks in its inbox a few times a second ([method taken]):
## a file opens in a tab of its own as a drop does (ModelBar.open_dropped), a
## link as the start would have opened it (Main._take_handed), and the window
## comes to the front. The viewer's Open in Brickworks hands its copy over the
## same way ([method hand]) rather than start the app again. New window is a
## window of its own still.
class_name DeskHandoff
extends RefCounted

## A window's inbox, in its session's folder (TabSession.path).
const INBOX := "inbox/"
## Touched each time the window comes to the front: the window a hand-off
## goes to first.
const FRONT := "front"
## How long a start waits for a window to take what it handed over, ms.
const WAIT_MS := 5000
## How often a window looks in its inbox, ms.
const LOOK_MS := 250

## When this window last looked in its inbox, in ticks.
static var _looked: int = 0
## Whether this window takes hand-offs ([method listen]).
static var _listening: bool = false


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
## and it is the window in front ([method in_front]).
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
	in_front()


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


## What starts handed this window since it last looked, each taken (its file
## renamed, which the start waits on) as it is read: [{"file"} or {"link"}].
## At most every [constant LOOK_MS].
static func taken() -> Array:
	var out: Array = []
	if not _listening:
		return out
	var now: int = Time.get_ticks_msec()
	if now - _looked < LOOK_MS:
		return out
	_looked = now
	var inbox: String = TabSession.path(INBOX)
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
