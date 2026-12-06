## Pictures of the app's design system (src/dev/ui_gallery.tscn) in light
## and dark at 1280 x 800, 1920 x 1080 and 390 x 844, a sheet of them all,
## and a dialog's opening timed (themecore).
##
##   tools/probe.sh ui_gallery_probe -- --pictures=DIR
##   ~/.claude/claude-core/bin/gpu env MESA_VK_WSI_DEBUG=sw xvfb-run -a \
##     --server-args="-screen 0 1280x800x24" godot --path . --resolution 1280x800 \
##     --script src/dev/ui_gallery_probe.gd -- --pictures=DIR
##   ... -- --only=pictures,timing
##   ... -- --cold      the first dialog asked with nothing made ready
##                      (BwTheme.warm not called first): its frame is said
##
## pictures: each size and theme drawn in a SubViewport of its own (the
##   phone's at twice its points, as a phone shows it): the states page
##   the height of all it holds, the studio's frame with a dialog (a sheet
##   at 390) and a toast over it, and with a popover from a tool and a
##   toast. Then sheet.png, all of them side by side, and index.html.
## timing: in the window itself, a dialog asked over the studio's frame,
##   motion on: the next frame drawn shows it (one frame after the call), it
##   is settled within BwTokens.MOTION.open plus a frame, and no frame of
##   its opening or its closing takes more than 33 ms (or, on a box so
##   loaded that a frame with nothing in it takes longer, than the longest
##   of 60 such frames, measured first and said); after BwTheme.warm (not
##   with --cold), the first ask and a later one, each said.
extends SceneTree

const SIZES: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(390, 844)]
const GALLERY := "res://src/dev/ui_gallery.tscn"

var _failures: int = 0
var _pictures: String = ""
var _only: PackedStringArray = []
var _made: Array[Dictionary] = []
## The longest a frame of ours may take: 33 ms, or the longest idle frame
## of the box when it is loaded past that (_timing).
var _long: float = 33.0


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=")
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",", false)
		elif not argument.begins_with("--"):
			# A folder alone: the suite's @out (tools/suite/windowed.txt).
			_pictures = argument
	if _pictures.is_empty():
		_pictures = OS.get_user_data_dir().path_join("ui_gallery")
	DirAccess.make_dir_recursive_absolute(_pictures)
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _wanted(part: String) -> bool:
	return _only.is_empty() or _only.has(part)


func _frames(count: int) -> void:
	for _i: int in count:
		await process_frame


func _wait_ms(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await process_frame


func _run() -> void:
	await _frames(2)
	print("  %s, %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	if _wanted("timing"):
		await _timing()
	if _wanted("pictures"):
		for size: Vector2i in SIZES:
			for is_dark: bool in [false, true]:
				await _picture(size, is_dark, "states")
				await _picture(size, is_dark, "dialog")
				if size.x >= 600:
					await _picture(size, is_dark, "popover")
		_sheet()
	print("ui_gallery: %s" % ("all checks passed" if _failures == 0 else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


## One picture: [param kind] "states" (the page, as tall as it is), "dialog"
## or "popover" (the studio's frame with it over), at [param size] in one
## theme.
func _picture(size: Vector2i, is_dark: bool, kind: String) -> void:
	var scale: int = 2 if size.x < 600 else 1
	var view := SubViewport.new()
	view.size = size * scale
	view.size_2d_override = size
	view.size_2d_override_stretch = true
	view.transparent_bg = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var gallery: Control = (load(GALLERY) as PackedScene).instantiate() as Control
	gallery.set("dark", is_dark)
	gallery.set("page", "states" if kind == "states" else "overlay")
	gallery.set("switchable", false)
	view.add_child(gallery)
	await _frames(4)
	var tall: int = size.y
	if kind == "states":
		var scroll: ScrollContainer = gallery.get("_scroll")
		tall = maxi(size.y, int(scroll.get_child(0).get_combined_minimum_size().y) + 8)
		tall = mini(tall, 6000)
		view.size = Vector2i(size.x, tall) * scale
		view.size_2d_override = Vector2i(size.x, tall)
		await _frames(4)
	else:
		gallery.call("open_overlays", kind)
		await _wait_ms(700)
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	var name: String = "%s_%dx%d_%s.png" % [kind, size.x, size.y, "dark" if is_dark else "light"]
	var path: String = _pictures.path_join(name)
	var saved: int = image.save_png(path)
	var blank: bool = _blank(image)
	_check("%s: %d x %d, saved (%s), not blank" % [name, image.get_width(), image.get_height(), error_string(saved)],
		saved == OK and not blank)
	_made.append({"name": name, "size": size, "dark": is_dark, "kind": kind, "image": image})
	for dialog: BwDialog in BwDialog.open_now():
		dialog.close(BwDialog.Result.DISMISSED)
	BwPopover.close_any()
	for toast: BwToast in BwToast.shown():
		toast.go()
	await _wait_ms(250)
	view.queue_free()
	await _frames(2)


## Whether a picture is all one colour (nothing was drawn).
func _blank(image: Image) -> bool:
	var first: Color = image.get_pixel(0, 0)
	var step: int = maxi(image.get_width() / 40, 1)
	for y: int in range(0, image.get_height(), maxi(image.get_height() / 40, 1)):
		for x: int in range(0, image.get_width(), step):
			if not image.get_pixel(x, y).is_equal_approx(first):
				return false
	return true


## All of them on one sheet: light left, dark right, a row a size and kind,
## each scaled to the column's width; and index.html with each at full size.
func _sheet() -> void:
	const COLUMN := 960
	const GAP := 24
	var rows: Array = []
	for item: Dictionary in _made:
		if item["dark"]:
			continue
		var twin: Dictionary = {}
		for other: Dictionary in _made:
			if other["dark"] and other["kind"] == item["kind"] and other["size"] == item["size"]:
				twin = other
		rows.append([item, twin])
	var heights: Array[int] = []
	var total: int = GAP
	for row: Array in rows:
		var tall: int = 0
		for item: Dictionary in row:
			if item.is_empty():
				continue
			var image: Image = item["image"]
			var wide: int = mini(COLUMN, image.get_width())
			tall = maxi(tall, int(image.get_height() * float(wide) / image.get_width()))
		heights.append(tall)
		total += tall + GAP
	var sheet := Image.create(COLUMN * 2 + GAP * 3, total, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.5, 0.52, 0.55))
	var y: int = GAP
	for index: int in rows.size():
		var row: Array = rows[index]
		for side: int in 2:
			var item: Dictionary = row[side]
			if item.is_empty():
				continue
			var image: Image = (item["image"] as Image).duplicate()
			image.convert(Image.FORMAT_RGBA8)
			var wide: int = mini(COLUMN, image.get_width())
			image.resize(wide, int(image.get_height() * float(wide) / image.get_width()), Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(GAP + side * (COLUMN + GAP), y))
		y += heights[index] + GAP
	var path: String = _pictures.path_join("sheet.png")
	_check("sheet.png: %d pictures, %d x %d (%s)" % [_made.size(), sheet.get_width(), sheet.get_height(),
		error_string(sheet.save_png(path))], FileAccess.file_exists(path))
	var html := PackedStringArray(["<!doctype html><meta charset=utf-8><title>Brickworks design system</title>",
		"<style>body{font:15px system-ui;background:#888;margin:24px}h2{font-size:15px;margin:24px 0 8px}"
		+ ".row{display:flex;gap:24px;align-items:flex-start}img{max-width:48vw;height:auto;display:block}</style>",
		"<h1>Brickworks design system: the gallery</h1><p>Light left, dark right. sheet.png has them all on one page.</p>"])
	for row: Array in rows:
		var item: Dictionary = row[0]
		html.append("<h2>%s, %d x %d</h2><div class=row>" % [item["kind"], item["size"].x, item["size"].y])
		for side: Dictionary in row:
			if not side.is_empty():
				html.append("<a href=\"%s\"><img src=\"%s\" alt=\"%s\"></a>" % [side["name"], side["name"], side["name"]])
		html.append("</div>")
	var file := FileAccess.open(_pictures.path_join("index.html"), FileAccess.WRITE)
	file.store_string("\n".join(html))
	file.close()


## A dialog asked over the studio's frame in the window, motion on, timed
## frame by frame, twice: the first ask and a later one.
func _timing() -> void:
	BwTheme.reduce_override = 0
	var gallery: Control = (load(GALLERY) as PackedScene).instantiate() as Control
	gallery.set("dark", true)
	gallery.set("page", "overlay")
	gallery.set("switchable", false)
	root.add_child(gallery)
	await _wait_ms(500)
	# The box's own frames first, with nothing happening: at a load of 60
	# on 24 cores a frame with nothing in it took 40-60 ms, so a frame of
	# ours is judged against 33 ms or against the longest idle one, the
	# larger, and both are said.
	var idle: Array[float] = []
	var idle_last: int = Time.get_ticks_usec()
	for _i: int in 60:
		await RenderingServer.frame_post_draw
		idle.append((Time.get_ticks_usec() - idle_last) / 1000.0)
		idle_last = Time.get_ticks_usec()
	idle.sort()
	_long = maxf(33.0, idle.back())
	print("  idle frames: median %.1f ms, longest %.1f ms; a frame of ours may take %.1f ms" % [
		idle[idle.size() / 2], idle.back(), _long])
	if not OS.get_cmdline_user_args().has("--cold"):
		# As the app will: made ready once it is up, a step a frame.
		var warm_deltas: Array[float] = []
		var warm_began: int = Time.get_ticks_usec()
		var warm_last: int = warm_began
		var before: int = root.get_child_count()
		BwTheme.warm(root)
		while root.get_child_count() > before and Time.get_ticks_usec() - warm_began < 10_000_000:
			await RenderingServer.frame_post_draw
			warm_deltas.append((Time.get_ticks_usec() - warm_last) / 1000.0)
			warm_last = Time.get_ticks_usec()
		var slowest: Dictionary = BwTheme.Warmer.slowest
		_check("warming the type and the scenes: %d frames over %.1f s, none over %.0f ms: the longest %.1f ms (its own slowest step %.1f ms, %s)" % [
			warm_deltas.size(), (Time.get_ticks_usec() - warm_began) / 1_000_000.0, _long, warm_deltas.max(),
			float(slowest["ms"]), slowest["what"]], root.get_child_count() == before and warm_deltas.max() <= _long)
	for which: String in ["first", "later"]:
		await RenderingServer.frame_post_draw
		var frame_began: int = Time.get_ticks_usec()
		await process_frame
		var asked_at: int = Engine.get_frames_drawn()
		var started: int = Time.get_ticks_usec()
		var dialog: BwDialog = BwDialog.create(gallery, "Publish Riverside Mill?",
			"It goes on your page for everyone to see.", "Publish", "Not now")
		dialog.ask()
		var call_us: int = Time.get_ticks_usec() - started
		var frame: Control = dialog.get_node("%Frame")
		await RenderingServer.frame_post_draw
		var first_drawn: int = Engine.get_frames_drawn() - asked_at
		var first_alpha: float = frame.modulate.a
		# The frame the call was made in counts, from the frame before it.
		var deltas: Array[float] = [(Time.get_ticks_usec() - frame_began) / 1000.0]
		var last: int = Time.get_ticks_usec()
		var settled_ms: float = -1.0
		while Time.get_ticks_usec() - started < 1_000_000:
			await RenderingServer.frame_post_draw
			var now: int = Time.get_ticks_usec()
			deltas.append((now - last) / 1000.0)
			last = now
			if settled_ms < 0.0 and is_equal_approx(frame.modulate.a, 1.0) and is_zero_approx(frame.position.y):
				settled_ms = (now - started) / 1000.0
				break
		var worst_open: float = deltas.max() if not deltas.is_empty() else 0.0
		var budget: float = BwTokens.MOTION["open"] * 1000.0 + 34.0
		_check("%s ask: the call takes %.1f ms and the next frame drawn shows it (%d frame, opacity %.2f)" % [which,
			call_us / 1000.0, first_drawn, first_alpha], first_drawn <= 1 and first_alpha > 0.0)
		_check("%s ask: settled in %.0f ms (open is %d ms; at most %.0f with a frame's grace), %d frames, the longest %.1f ms" % [
			which, settled_ms, int(BwTokens.MOTION["open"] * 1000.0), budget, deltas.size(), worst_open],
			settled_ms > 0.0 and settled_ms <= budget and worst_open <= _long)
		var closing: int = Time.get_ticks_usec()
		dialog.close(BwDialog.Result.DISMISSED)
		var close_deltas: Array[float] = []
		last = closing
		while is_instance_valid(dialog) and Time.get_ticks_usec() - closing < 1_000_000:
			await RenderingServer.frame_post_draw
			var now: int = Time.get_ticks_usec()
			close_deltas.append((now - last) / 1000.0)
			last = now
		var close_ms: float = (Time.get_ticks_usec() - closing) / 1000.0
		var worst_close: float = close_deltas.max() if not close_deltas.is_empty() else 0.0
		_check("%s ask: closed and gone in %.0f ms (close is %d ms), the longest frame %.1f ms" % [which, close_ms,
			int(BwTokens.MOTION["close"] * 1000.0), worst_close], close_ms <= 200.0 + 34.0 and worst_close <= _long)
		await _wait_ms(300)
	gallery.queue_free()
	BwTheme.reduce_override = -1
	await _frames(2)
