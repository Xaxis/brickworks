## The file a document is, known by its bytes (docmodel.md, section 3.1): the
## one file Save writes over unasked, and what that file held when this
## window last read or wrote it.
##
## "The same file" was judged by the second it was written and its size, and
## two saves of a one-character edit in one second (a colour 4 -> 1) are that
## (twinrev F2). Here the bytes decide: [member known_sha] is the SHA-256 of
## what was read or written, and [WriteGate] compares the file with it in the
## frame it writes. Size and time only let the once-a-second look skip a read
## ([method changed_cheap]); they never say "the same".
class_name FileBinding
extends RefCounted

## Where it is: user://models/<name>.ldr for a saved model.
var path: String = ""
## The name the model has as this file: set by an open, a Save, a Save as or a
## rename of the file, and nothing else. Save under that name writes this
## file, whatever the file's own name (stall.ldr of "Market Stall"); a name
## typed in the field since is a Save as (ModelStore.save_target). Carried,
## never taken from the title, by Keep mine, a restore (the journal beside the
## autosave says it, "bound_as") and a session's save of the file: taken so, a
## typed "Barn" became the bound name at Keep mine or a restart, and Save wrote
## the Castle another window had saved (bindrev F2). "" when nothing said it:
## only the name whose file this is addresses it then (ModelStore.saved_path).
var name: String = ""
## The SHA-256 (hex) of the bytes last read or written here; "" for no file
## there then.
var known_sha: String = ""
## Their MD5 (hex): what the record beside the autosave names them by
## (ModelStore.OWN_FILE, "known"), as every build before this one wrote it.
## "" where only the SHA-256 is known (a file that changed under an offer).
var known_md5: String = ""
## For the cheap look alone ([method changed_cheap]).
var known_size: int = -1
## The file's last write (s) as read or written; 0 for no file.
var known_mtime: int = 0
## When (unix s) the disk was last seen to hold [member known_sha]: a write in
## that second or after can keep the time and the size and still be another
## file (git's racy-clean rule), so the look reads the bytes until then.
var known_at: int = 0
## Bound without knowing what the work was made against: a restore found the
## file changed since, or nothing said. Save asks before it goes over it.
var unread: bool = false

## Files this size or smaller are read and hashed by every look: a copy that
## kept its time and size is still told apart (gaterev race, the poll).
const ALWAYS_READ := 131072
## What no file's SHA-256 is: what a file bound unread is expected to hold
## ([method expect]), so a write over one there is refused.
const UNREAD := "unread"


static func sha_of(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


static func md5_of(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


## The SHA-256 of the file at [param at] as it is now, "" for none.
static func sha_now(at: String) -> String:
	return sha_of(FileAccess.get_file_as_bytes(at)) if FileAccess.file_exists(at) else ""


## [param at] known as holding [param bytes], its last write [param mtime]
## (0: no file there). [param sha] and [param md5] when hashed already (on the
## worker that made the text).
static func of_bytes(at: String, bytes: PackedByteArray, mtime: int, sha: String = "",
		md5: String = "") -> FileBinding:
	var made := FileBinding.new()
	made.path = at
	made._know(bytes.size(), sha if not sha.is_empty() or mtime <= 0 else sha_of(bytes),
		md5 if not md5.is_empty() or mtime <= 0 else md5_of(bytes), mtime)
	return made


## [param at] as it is on disk now.
static func read(at: String) -> FileBinding:
	var mtime: int = FileAccess.get_modified_time(at) if FileAccess.file_exists(at) else 0
	return of_bytes(at, FileAccess.get_file_as_bytes(at) if mtime > 0 else PackedByteArray(), mtime)


## [param at], bound without knowing what it held ([member unread]).
static func unread_at(at: String) -> FileBinding:
	var made := FileBinding.new()
	made.path = at
	made.unread = true
	return made


## What the file must hold for a write over it ([WriteGate]): the bytes last
## read or written here, by their SHA-256; none there ([constant WriteGate.NONE],
## "") when there was no file then; bound unread, no bytes at all
## ([constant UNREAD]). Never [constant WriteGate.ANY]: a binding that knows
## nothing of the file refuses a file it finds there.
func expect() -> String:
	return UNREAD if unread else known_sha


## [param bytes] written to the file through the gate ([WriteGate]), only while
## it holds what this binding knew ([method expect]); known as written then. One
## of WriteGate's results.
func write(bytes: PackedByteArray) -> int:
	var result: int = WriteGate.write(path, bytes, expect())
	if result == WriteGate.WRITTEN:
		wrote(bytes.size(), sha_of(bytes), md5_of(bytes))
	return result


## What it is as plain values, for an undo step or a moment to keep and compare
## by value ([method of_said]): the file, its name and the bytes known there.
## Not when it was last seen so ([member known_at]): the first look after reads
## the bytes.
func said() -> Dictionary:
	return {"path": path, "name": name, "sha": known_sha, "md5": known_md5, "size": known_size,
		"mtime": known_mtime, "unread": unread}


## A binding of what [method said] said, null for none.
static func of_said(said_was: Variant) -> FileBinding:
	if not said_was is Dictionary or str((said_was as Dictionary).get("path", "")).is_empty():
		return null
	var was: Dictionary = said_was
	var made := FileBinding.new()
	made.path = str(was["path"])
	made.name = str(was.get("name", ""))
	made.known_sha = str(was.get("sha", ""))
	made.known_md5 = str(was.get("md5", ""))
	made.known_size = int(was.get("size", -1))
	made.known_mtime = int(was.get("mtime", 0))
	made.unread = bool(was.get("unread", false))
	return made


## [param at] known only by the SHA-256 [param sha] of what it held when the
## person chose (an offer's Keep mine over bytes since changed again): the
## next Save compares the file with those.
static func of_sha(at: String, sha: String) -> FileBinding:
	var made := FileBinding.new()
	made.path = at
	made.known_sha = sha
	made.known_mtime = FileAccess.get_modified_time(at) if FileAccess.file_exists(at) else 0
	made.known_at = int(Time.get_unix_time_from_system())
	return made


func copy() -> FileBinding:
	var made := FileBinding.new()
	made.path = path
	made.name = name
	made.known_sha = known_sha
	made.known_md5 = known_md5
	made.known_size = known_size
	made.known_mtime = known_mtime
	made.known_at = known_at
	made.unread = unread
	return made


## Known now as holding a write of [param size] bytes hashed [param sha] and
## [param md5], its last write [param mtime].
func _know(size: int, sha: String, md5: String, mtime: int) -> void:
	unread = false
	known_size = size if mtime > 0 else -1
	known_sha = sha if mtime > 0 else ""
	known_md5 = md5 if mtime > 0 else ""
	known_mtime = mtime
	known_at = int(Time.get_unix_time_from_system())


## Just written by this window: [param size] bytes, [param sha], [param md5].
func wrote(size: int, sha: String, md5: String) -> void:
	_know(size, sha, md5, FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0)


## Whether the file holds what this window knew it to: its bytes, read now.
## A file gone is not changed (Save makes it again), as before.
func holds_known() -> bool:
	if not FileAccess.file_exists(path):
		return true
	if unread:
		return false
	return sha_now(path) == known_sha


## The once-a-second look (Main's poll): whether the file changed since this
## window knew it. Size or time moved, a small file, or a write in the second
## it was last seen: by its bytes. Otherwise unchanged without a read. Seen
## the same, it is known so, and later looks skip it.
func changed_cheap() -> bool:
	if not FileAccess.file_exists(path):
		return false
	if unread:
		return true
	var mtime: int = FileAccess.get_modified_time(path)
	var size: int = _size_of(path)
	if mtime == known_mtime and size == known_size and size > ALWAYS_READ and mtime < known_at:
		return false
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if sha_of(bytes) != known_sha:
		return true
	known_mtime = mtime
	known_size = bytes.size()
	known_at = int(Time.get_unix_time_from_system())
	return false


static func _size_of(at: String) -> int:
	var file: FileAccess = FileAccess.open(at, FileAccess.READ)
	if file == null:
		return -1
	var length: int = file.get_length()
	file.close()
	return length


## Whether [param a] and [param b] name one file. The same string; or, on a
## disk that folds case (macOS, Windows), names that differ only in case,
## when both are found and the folder lists one of them only: the folder's
## own answer, as rename_saved asks it. Taken by the string, the model of
## Castle.ldr saved as "castle" there was refused as another model's file
## (gaterev G5).
static func same_path(a: String, b: String) -> bool:
	if a == b:
		return true
	if a.is_empty() or b.is_empty() or a.to_lower() != b.to_lower() \
			or a.get_base_dir() != b.get_base_dir():
		return false
	return folds(FileAccess.file_exists(a), FileAccess.file_exists(b),
		DirAccess.get_files_at(a.get_base_dir()), a.get_file(), b.get_file())


## [method same_path]'s rule on what the disk answered: both names found
## ([param a_found], [param b_found]), and the folder's list [param listed]
## holds no more than one of [param a_name] and [param b_name]. On a disk that
## keeps case apart, a name not in the list is not found, so two found names
## are both listed and two files.
static func folds(a_found: bool, b_found: bool, listed: PackedStringArray, a_name: String,
		b_name: String) -> bool:
	return a_found and b_found and not (listed.has(a_name) and listed.has(b_name))
