## Where a render goes: a download in a browser; on the desktop, a file in
## Downloads, and for a turntable or an animation its frames in a folder, an
## animated WebP beside them (or a GIF, [member gif]) and, where ffmpeg is
## installed, an MP4.
##
## Encoding is done on a worker where there are workers: a 4K PNG is a
## second or two of a browser's one thread otherwise, and the page would
## stop answering at the very end of a render that took care not to.
class_name RenderOutput
extends RefCounted

## Where desktop files go; Downloads when empty. A probe points it at its own.
var folder: String = ""
## A turntable, an animation or a building kept as a GIF (AnimatedGif)
## rather than an animated WebP: 256 colours, made to fit 8 MB, for the
## chats, forums and mail that take a GIF and not a WebP (video2).
var gif: bool = false
## What the GIF came to, once made: AnimatedGif.from_webp's answer less its bytes.
var gif_made: Dictionary = {}
## What was written or downloaded, for the person and for a check.
var said: PackedStringArray = PackedStringArray()
var paths: PackedStringArray = PackedStringArray()
var last_bytes: int = 0
## Render's own panel holds what it made until the person has looked at it
## and pressed Save (uxaudit5 #2: a picture downloaded the moment it was
## done). While on, [method give] keeps each file here and says it is
## ready; [method release] hands them over. A session's render is given at
## once, as it asked for a file.
var holding: bool = false
## What [method give] kept while [member holding]: [bytes, name, mime] each.
var held: Array = []

var _webp: AnimatedWebP
var _frames_dir: String = ""
var _frame_size: Vector2i = Vector2i.ZERO
var _base: String = ""
var _settings: RenderSettings


## Where files go on the desktop.
func where() -> String:
	return folder if not folder.is_empty() else Download.downloads()


## A file name from a model's name, by the one rule for a file's name
## (SubmodelFile.titled), which no title can make a path outside the folder.
static func file_name(model: String, suffix: String, extension: String) -> String:
	return SubmodelFile.titled(model, "%s.%s" % [suffix, extension])


## Keep a picture as a PNG, encoded on a worker, under the next name
## nothing has where it goes (Download.unused): a session's picture in the
## dark replaced the one before it of the same name without a word
## (APP_UX8's MCP walk, x4; mcpreach). Returns the line to show.
func keep_picture(image: Image, model: String) -> String:
	var bytes: Array = [PackedByteArray()]
	var name: String = Download.unused(where().path_join(file_name(model, "_render", "png"))).get_file() \
		if not OS.has_feature("web") else file_name(model, "_render", "png")
	var work := func() -> void: bytes[0] = image.save_png_to_buffer()
	if OS.has_feature("nothreads"):
		work.call()
		return give(bytes[0], name, "image/png")
	var task: int = WorkerTasks.add(work, false, "encode a render")
	_keeping = [task, bytes, name]
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	_keeping = []
	return give(bytes[0], name, "image/png")


## A picture being encoded: [task, [bytes], file name], or empty.
var _keeping: Array = []
## ffmpeg making the MP4, while it is: its process and the file.
var _mp4_pid: int = 0
var _mp4_out: String = ""


## Whether a picture or a turntable is still being written.
func writing() -> bool:
	return not _keeping.is_empty() or not _pending.is_empty() or _mp4_pid > 0 or _making_gif


## The GIF being made from the frames (finish_turntable), while it is.
var _making_gif: bool = false


## As the app closes, with a render still being written: what is done is
## written now, here, and what cannot be is said. Its coroutines go with the
## scene tree and never come back to write what their workers made, and a
## picture encoded as the window closed was lost without a word. Returns
## the lines to say.
func close_now() -> PackedStringArray:
	var lines := PackedStringArray()
	if not _keeping.is_empty():
		WorkerTasks.collect(int(_keeping[0]))
		lines.append(give((_keeping[1] as Array)[0], str(_keeping[2]), "image/png"))
		_keeping = []
	if _webp != null:
		for waiting: Array in _pending:
			WorkerTasks.collect(int(waiting[0]))
			_keep_frame(int(waiting[2]), waiting[1])
		_pending.clear()
		if _making_gif:
			# Its frames' workers are let go of as the app closes
			# (WorkerTasks): the frames it is made of are kept whole instead.
			_making_gif = false
			lines.append("The GIF was not finished: " + give(_webp.bytes(), _base + ".webp", "image/webp"))
		elif _mp4_pid > 0 and OS.is_process_running(_mp4_pid):
			lines.append("FFmpeg is still making %s and finishes it on its own" % _mp4_out)
		elif _mp4_pid == 0 and _webp.frame_count() > 0:
			lines.append("The turntable was not finished: %d frames kept%s, no WebP or MP4"
				% [_webp.frame_count(), " in %s" % _frames_dir if not _frames_dir.is_empty() else ""])
	return lines


## What a file held for Save says.
const READY := "Ready to save as %s"


## Hand over what was held for Save ([member holding]): the lines to say.
func release() -> PackedStringArray:
	holding = false
	var lines := PackedStringArray()
	for one: Array in held:
		lines.append(give(one[0], str(one[1]), str(one[2])))
	held.clear()
	return lines


## The name the first file held is to be saved as, "" when none is.
func held_name() -> String:
	return str((held[0] as Array)[1]) if not held.is_empty() else ""


## Hand bytes to the person: downloaded in a browser, written on the desktop.
func give(bytes: PackedByteArray, name: String, mime: String) -> String:
	last_bytes = bytes.size()
	if holding:
		held.append([bytes, name, mime])
		return READY % name
	var line: String
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, name, mime)
		line = Download.DOWNLOADED % name
		paths.append(name)
	else:
		var path: String = where().path_join(name)
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			line = Download.NOT_WRITTEN % path
		else:
			file.store_buffer(bytes)
			file.close()
			line = Download.wrote_line(path)
			paths.append(path)
	said.append(line)
	return line


## Begin a turntable for [param model] — or, with another suffix, any run
## of frames kept the same way (Simulate's "_mechanism") — under the next
## name whose WebP, GIF, MP4 and frames' folder are all free there
## (Download.free_stem): the last one of its name is kept (mcpreach).
func begin_turntable(model: String, settings: RenderSettings,
		suffix: String = "_turntable") -> void:
	var base: String = file_name(model, suffix, "x").get_basename()
	if not OS.has_feature("web"):
		base = Download.free_stem(where().path_join(base),
			PackedStringArray(["", ".webp", ".gif", ".mp4"])).get_file()
	_begin(base, settings)


## Begin an animation of [param model]'s motion [param motion], kept the
## same way and named as a person says it: "1484-1 Open the doors.webp",
## numbered "1484-1 Open the doors 2" when one of that name is already
## where it goes (a browser numbers its downloads itself).
func begin_animation(model: String, motion: String, settings: RenderSettings) -> void:
	_begin(animation_name(model, motion), settings)


## The name an animation of [param motion] is kept under, without its
## extension: the model's name (its last part only, so no title can put a
## file outside the folder) and the motion's, as they are written.
func animation_name(model: String, motion: String) -> String:
	var own: String = model.replace("\\", "/").get_file().strip_edges()
	var base: String = ("%s %s" % [own if not own.is_empty() else "Model",
		motion.strip_edges()]).validate_filename()
	if OS.has_feature("web"):
		return base
	var named: String = base
	var n: int = 2
	while FileAccess.file_exists(where().path_join(named + ".webp")) \
			or FileAccess.file_exists(where().path_join(named + ".gif")) \
			or FileAccess.file_exists(where().path_join(named + ".mp4")):
		named = "%s %d" % [base, n]
		n += 1
	return named


## The name the frames being kept go under, without an extension.
func base_name() -> String:
	return _base


func _begin(base: String, settings: RenderSettings) -> void:
	_settings = settings
	_base = base
	_webp = AnimatedWebP.new(settings.fps)
	_webp.with_alpha(settings.transparent)
	_frame_size = Vector2i.ZERO
	_frames_dir = ""
	if not OS.has_feature("web"):
		_frames_dir = where().path_join(_base)
		DirAccess.make_dir_recursive_absolute(_frames_dir)
		# The last run's frames, written over by this one's: the MP4 is made
		# of every frame_N in the folder, and 24 frames after 48 made an MP4
		# of 48 with the last run's second half.
		for old: String in DirAccess.get_files_at(_frames_dir):
			if old.begins_with("frame_") and old.ends_with(".png"):
				DirAccess.remove_absolute(_frames_dir.path_join(old))


## One frame of it: into the WebP, and on the desktop a PNG in the folder.
## Encoded on a worker while the next frame is drawn: waited for, a 720p
## WebP encode in a browser was most of each frame's time, and a turntable
## of 36 took minutes. At most a few wait, so a long one holds few frames.
func add_frame(n: int, image: Image) -> void:
	_frame_size = Vector2i(image.get_width(), image.get_height())
	var encoded: Array = [PackedByteArray(), PackedByteArray()]
	var desktop: bool = not _frames_dir.is_empty()
	var work := func() -> void:
		encoded[0] = image.save_webp_to_buffer(true, 0.9)
		if desktop:
			encoded[1] = image.save_png_to_buffer()
	if OS.has_feature("nothreads"):
		work.call()
		_keep_frame(n, encoded)
		return
	_pending.append([WorkerTasks.add(work, false, "encode a turntable frame"),
		encoded, n])
	await _drain(MOST_PENDING)


const MOST_PENDING := 3
## [task, encoded, frame number], oldest first.
var _pending: Array = []


func _drain(keep: int) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while _pending.size() > keep:
		var oldest: Array = _pending[0]
		while not WorkerThreadPool.is_task_completed(int(oldest[0])):
			await tree.process_frame
		WorkerTasks.collect(int(oldest[0]))
		_pending.pop_front()
		_keep_frame(int(oldest[2]), oldest[1])


func _keep_frame(n: int, encoded: Array) -> void:
	_webp.add_encoded(encoded[0], _frame_size)
	if not _frames_dir.is_empty():
		var path: String = _frames_dir.path_join("frame_%04d.png" % (n + 1))
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(encoded[1])
			file.close()


## Wait for every frame still being encoded; a cancelled turntable must
## not leave work behind.
func settle() -> void:
	await _drain(0)


func frames_added() -> int:
	return _webp.frame_count() if _webp != null else 0


## The WebP or the GIF, and on the desktop the MP4 if ffmpeg is here.
## Returns the lines to show. [param told] hears how the GIF is coming on.
func finish_turntable(told: Callable = Callable()) -> PackedStringArray:
	await _drain(0)
	var lines := PackedStringArray()
	if _webp == null or _webp.frame_count() == 0:
		return lines
	if gif:
		var made: String = await _gif(told)
		if made.is_empty():
			return lines
		lines.append(made)
	else:
		lines.append(give(_webp.bytes(), _base + ".webp", "image/webp"))
	if not _frames_dir.is_empty():
		lines.append("Frames in %s" % _frames_dir)
		var made: String = await _mp4()
		if not made.is_empty():
			lines.append(made)
	return lines


## The GIF of the frames kept (AnimatedGif), given as a file is: the line
## to show, saying how big and how many frames a second it came to; the WebP
## when its frames would not read back. Empty when the app closed under it
## (close_now kept the WebP instead).
func _gif(told: Callable) -> String:
	_making_gif = true
	var rate: int = _settings.fps if _settings != null else 24
	var made: Dictionary = await AnimatedGif.from_webp(_webp.bytes(), _webp.frame_count(), rate,
		_settings != null and _settings.transparent, told)
	if not _making_gif:
		return ""
	_making_gif = false
	if made.is_empty():
		# Never nothing for a render drawn: the WebP it was to be made of.
		return "No GIF: its frames would not read back · " + give(_webp.bytes(), _base + ".webp",
			"image/webp")
	var bytes: PackedByteArray = made["bytes"]
	made.erase("bytes")
	made["bytes_size"] = bytes.size()
	gif_made = made
	var line: String = give(bytes, _base + ".gif", "image/gif")
	var size: Vector2i = made["size"]
	return "%s; a GIF of %d x %d, %d frames at %s a second, %s MB" % [line, size.x, size.y,
		int(made["frames"]), Motions.num(float(made["fps"]), 1),
		Motions.num(float(bytes.size()) / 1e6, 1)]


## ffmpeg, if it is installed: on the PATH, or where Homebrew and the
## usual packages put it (an app started from the Dock has no shell PATH).
static func ffmpeg() -> String:
	if OS.has_feature("web"):
		return ""
	for candidate: String in ["ffmpeg", "/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg",
			"/usr/bin/ffmpeg"]:
		var output: Array = []
		if OS.execute(candidate, ["-hide_banner", "-version"], output, true) == 0:
			return candidate
	return ""


func _mp4() -> String:
	var tool: String = ffmpeg()
	if tool.is_empty():
		return "No MP4: FFmpeg is not installed"
	var out: String = where().path_join(_base + ".mp4")
	var colour: Color = _settings.backdrop if _settings != null else Color.WHITE
	var size: Vector2i = _frame_size
	var rate: int = _settings.fps if _settings != null else 24
	# An MP4 has no alpha: a transparent turntable goes on its backdrop
	# colour, and both sides even, which H.264's colour format needs.
	var arguments: PackedStringArray = ["-y", "-hide_banner", "-loglevel", "error",
		"-framerate", str(rate),
		"-i", _frames_dir.path_join("frame_%04d.png"),
		# At the frames' own rate: the overlay goes at its backdrop's, and a
		# colour is 25 a second unless told, so 12 a second came out as 25
		# with every frame shown twice or three times, unevenly.
		"-f", "lavfi", "-i", "color=c=0x%s:s=%dx%d:r=%d" % [colour.to_html(false), size.x, size.y, rate],
		"-filter_complex",
		"[1][0]overlay=shortest=1,pad=ceil(iw/2)*2:ceil(ih/2)*2,format=yuv420p",
		"-c:v", "libx264", "-crf", "18", "-movflags", "+faststart", out]
	var pid: int = OS.create_process(tool, arguments)
	if pid <= 0:
		return "No MP4: FFmpeg would not start"
	_mp4_pid = pid
	_mp4_out = out
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while OS.is_process_running(pid):
		await tree.process_frame
	_mp4_pid = 0
	var written: FileAccess = FileAccess.open(out, FileAccess.READ)
	var length: int = written.get_length() if written != null else 0
	if written != null:
		written.close()
	if length == 0:
		return "No MP4: FFmpeg did not write one"
	paths.append(out)
	return Download.WROTE % out
