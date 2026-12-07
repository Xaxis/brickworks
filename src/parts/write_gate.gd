## The one writer of a person's model files (docmodel.md, section 3.1): every
## save of a model into the person's models, and the file on their computer a
## model was saved to, is written here and nowhere else.
##
## Each save path used to ask "is this still the file I know?" on its own, and
## before its text was made: a save landing while Orthanc's text was made (a
## second, in one frame) was written over by save_model and the small Save
## (saverev F2), by the paced Save frames later (twinrev F3). Here the file is
## read and hashed in the frame the bytes are stored, compared with what the
## caller expects it to hold, and written only on a match.
##
## It writes in place, as every build before it did: crash-safe saving
## (atomicsave) stays parked behind this one function until it is reopened.
class_name WriteGate
extends RefCounted

enum { WRITTEN, CHANGED_ELSEWHERE, TAKEN, NEWER_BUILD, IO_FAILED }

## [method write]'s [param expect] for a file the person chose to replace, or
## chose in a save dialog that asked them: written whatever it holds.
const ANY := "*"
## And for a file that must not be there: a new one.
const NONE := ""


## [param bytes] written to [param path] if the file holds [param expect] now,
## by its bytes: a SHA-256 ([FileBinding]), [constant NONE] for no file there,
## [constant ANY] for whatever is. [param gone_ok]: a file expected but no
## longer there is written again (the model's own file deleted elsewhere).
## One of WRITTEN, CHANGED_ELSEWHERE (another write landed since it was
## known), TAKEN (a file is there that was not expected), NEWER_BUILD or
## IO_FAILED. Nothing here awaits: the compare and the write are one frame.
static func write(path: String, bytes: PackedByteArray, expect: String, gone_ok: bool = true) -> int:
	if not NewerBuild.may_write(path):
		return NEWER_BUILD
	if expect != ANY:
		var there: bool = FileAccess.file_exists(path)
		if expect == NONE:
			if there:
				return TAKEN
		elif not there:
			if not gone_ok:
				return CHANGED_ELSEWHERE
		elif FileBinding.sha_now(path) != expect:
			return CHANGED_ELSEWHERE
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("could not write %s (%d)" % [path, FileAccess.get_open_error()])
		return IO_FAILED
	file.store_buffer(bytes)
	file.close()
	return WRITTEN
