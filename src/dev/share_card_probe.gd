## The picture a shared link unfurls with, framed to fill it (uxfixZ,
## uxaudit10's de1024_34: the 208-part house small in a white field).
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1440x900 --script src/dev/share_card_probe.gd
##   tools/probe.sh share_card_probe -- --pictures=DIR [--no-hero]
##
## Four models opened as a person opens them (a house, the car, a tall tower,
## a flat mosaic of 1 x 1 plates made here), each seen from the view the
## studio frames it in, and Share's pictures made for each as a publish makes
## them (SharePanel._pictures):
##   the link's picture (the og:image, /m/X.png) is the card's size, 1200 x
##     630, and opaque;
##   the model in it fills it: its own pixels (those unlike the ground)
##     span at least 80% of the card the way the model's shape lets it fill
##     (its height for a tall model, its width for a wide one), with room
##     kept round it on every side (2.5% at least) and its middle within 4%
##     of the card's;
##   on the studio's warm ground (its corner warmer than it is blue), with a
##     soft shadow under the model (the ground just under its foot darker
##     than the same row's edge);
##   Share's own picture of it (The model as the link shows it) is the link's
##     picture, at the card's shape.
## And, unless --no-hero, the same once the model has a Hero (Render's,
## drawn here at the card's shape as Use a Hero picture draws it): the
## link's picture is the Hero cut to the model, filling it the same way,
## on the Hero's own sweep.
## --pictures=DIR (not --out, the app's export): each card as the link
## carries it (card_<model>.png, hero_<model>.png) and Share showing it.
extends SceneTree

const MODELS: Array = [["house", "res://models/house.ldr"], ["car", "res://models/car.ldr"],
	["tower", "res://models/tower.ldr"], ["mosaic", ""]]
## The share of the card the model's own pixels span the way its shape lets
## it fill, at least; the room kept round it, at least; how far its middle
## may be from the card's.
const FILLS := 0.8
const ROOM := 0.025
const CENTRED := 0.04

var _main: Node
var _failures: int = 0
var _out: String = ""
var _hero: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("%s.png" % name)
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	_hero = not OS.get_cmdline_user_args().has("--no-hero")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	if DisplayServer.get_name() == "headless":
		print("share_card: SKIPPED, a picture needs a window (run it on the GPU)")
		quit(3)
		return
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	(_main.get("_store") as ModelStore).keeps = false
	var traced: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	for model: Array in MODELS:
		await _one(str(model[0]), str(model[1]) if not str(model[1]).is_empty() else _mosaic(), traced)
	await _signed_in(_mosaic())
	print("\nshare_card: %d failures" % _failures)
	print("share_card: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


## A flat mosaic, 24 x 24 plates 1 x 1 in rings of colour, written where the
## app can open it.
func _mosaic() -> String:
	var path: String = OS.get_user_data_dir().path_join("mosaic.ldr")
	var colours: Array[int] = [4, 14, 1, 2, 15, 0, 25, 71]
	var lines := PackedStringArray(["0 Mosaic", "0 Name: mosaic.ldr", "0 Author: share_card_probe"])
	for row: int in 24:
		for column: int in 24:
			var ring: int = maxi(absi(row * 2 - 23), absi(column * 2 - 23)) / 3
			lines.append("1 %d %d 0 %d 1 0 0 0 1 0 0 0 1 3024.dat" % [colours[ring % colours.size()],
				column * 20, row * 20])
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	return path


func _one(name: String, path: String, traced: bool) -> void:
	print("\n  %s" % name)
	var placed: int = int(_main.call("_open", path))
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	var world: BrickWorld = _main.get("_world") as BrickWorld
	for _n: int in 600:
		await process_frame
		if world.brick_count() >= placed and placed > 0:
			break
	await create_timer(1.5).timeout
	var panel: SharePanel = _main.get("_share_panel") as SharePanel
	_main.call("_share_wanted")
	await _frames(40)
	await create_timer(1.0).timeout
	# Signed out, the panel that makes a link with no account (uxfixW).
	_check("%s: Share is the signed-out panel, Share it making the link (guest %s)" % [name, panel.call("guest")],
		bool(panel.call("guest")))
	var pictures: Dictionary = await panel.call("_pictures")
	_judge(name, "card", pictures, false, panel)
	await _shot("share_%s" % name)
	_close(panel)
	await _frames(6)
	if not _hero or not traced:
		return
	var hero: Image = await _main.call("draw_hero", Vector2i(roundi(SharePanel.CARD.x * 1.6),
		roundi(SharePanel.CARD.y * 1.6))) as Image
	if not _check("%s: a Hero drawn at the card's shape (%s)" % [name, hero.get_size() if hero != null else "none"],
			hero != null and _main.call("hero_of_model") == hero):
		return
	_main.call("_share_wanted")
	await _frames(30)
	var with_hero: Dictionary = await panel.call("_pictures")
	_check("%s: the publish's picture is the Hero's" % name, bool(with_hero.get("hero", false)))
	_judge(name, "hero", with_hero, true, panel)
	await _shot("share_hero_%s" % name)
	_close(panel)
	await _frames(6)


## Signed in, the account's panel shows the same picture as the link's; and a
## quick publish's card (an ask's, a stranger's first link: one take, no second
## drawing) is cut round the model with its ground clear, the wide mosaic whole.
func _signed_in(path: String) -> void:
	print("\n  signed in, the mosaic")
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+sharecard@resend.dev"
	account._access = "probe"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _frames(10)
	var placed: int = int(_main.call("_open", path))
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	await create_timer(1.5).timeout
	var panel: SharePanel = _main.get("_share_panel") as SharePanel
	_main.call("_share_wanted")
	await _frames(40)
	await create_timer(1.0).timeout
	_check("signed in, Share is the account's panel (guest %s)" % panel.call("guest"), not bool(panel.call("guest")))
	var pictures: Dictionary = await panel.call("_pictures")
	_judge("mosaic", "signed_in", pictures, false, panel)
	await _shot("share_signed_in_mosaic")
	panel.set("_quick_pictures", true)
	var quick: Dictionary = await panel.call("_pictures")
	panel.set("_quick_pictures", false)
	var thumb := Image.new()
	var read: int = thumb.load_webp_from_buffer(quick.get("thumb", PackedByteArray()))
	var drawn: Rect2i = thumb.get_used_rect() if read == OK else Rect2i()
	_check("a quick publish's card: no cut-out sent, its card %s, its ground clear" % [thumb.get_size() if read == OK
		else "none"], (quick.get("cutout", PackedByteArray()) as PackedByteArray).is_empty() and read == OK
		and thumb.detect_alpha() != Image.ALPHA_NONE and thumb.get_pixel(1, 1).a < 0.1)
	_check("...the wide mosaic whole in it, cut round it (%s of %s)" % [drawn, thumb.get_size()], read == OK
		and drawn.position.x >= 2 and drawn.end.x <= thumb.get_width() - 2
		and maxf(float(drawn.size.x) / thumb.get_width(), float(drawn.size.y) / thumb.get_height()) >= FILLS)
	if read == OK and not _out.is_empty():
		thumb.save_png(_out.path_join("quick_thumb_mosaic.png"))
	_close(panel)
	await _frames(6)


## Share put away by its dialog, as its x does.
func _close(panel: SharePanel) -> void:
	var held: BwPanel = BwPanel.of(panel)
	var dialog: BwDialog = held.dialog if held != null else null
	if dialog != null:
		dialog.close(BwDialog.Result.DISMISSED)
	else:
		panel.visible = false


## The link's picture as [param pictures] carries it, judged and kept.
func _judge(name: String, kind: String, pictures: Dictionary, hero: bool, panel: SharePanel) -> void:
	var card := Image.new()
	var read: int = card.load_png_from_buffer(pictures.get("png", PackedByteArray()))
	# 1200 x 630, or 800 x 420 where that came out over what a publish sends
	# (SharePanel._png_under: a Hero's grain, cut close, can).
	if not _check("%s %s: the link's picture is the card's size, 1200 x 630 or 800 x 420 past the cap (%s)" % [
			name, kind, card.get_size() if read == OK else "none"], read == OK
			and (card.get_size() == SharePanel.CARD or card.get_size() == Vector2i(800, 420))):
		return
	if not _out.is_empty():
		card.save_png(_out.path_join("%s_%s.png" % [kind, name]))
	card.convert(Image.FORMAT_RGBA8)
	_check("%s %s: ...opaque" % [name, kind], card.get_pixel(1, 1).a > 0.99
		and card.get_pixel(card.get_width() - 2, card.get_height() - 2).a > 0.99)
	var box: Rect2i = model_box(card)
	var size := Vector2(card.get_size())
	var across: float = box.size.x / size.x
	var up: float = box.size.y / size.y
	# The way its shape lets it fill: whichever of its spans is nearer the card's.
	var fills: float = maxf(across, up)
	_check("%s %s: the model fills the card (%.0f%% across, %.0f%% up; %.0f%% at least the way its shape fills)"
		% [name, kind, across * 100.0, up * 100.0, FILLS * 100.0], fills >= FILLS)
	var room: float = minf(minf(box.position.x / size.x, box.position.y / size.y),
		minf((size.x - box.end.x) / size.x, (size.y - box.end.y) / size.y))
	_check("%s %s: ...with room round it on every side (%.1f%%, %.1f%% at least)" % [name, kind, room * 100.0,
		ROOM * 100.0], room >= ROOM)
	var middle: Vector2 = (Vector2(box.get_center()) - size * 0.5) / size
	_check("%s %s: ...in the middle (%.1f%%, %.1f%%)" % [name, kind, middle.x * 100.0, middle.y * 100.0],
		absf(middle.x) <= CENTRED and absf(middle.y) <= CENTRED)
	if not hero:
		var corner: Color = card.get_pixel(4, 4)
		_check("%s %s: on the studio's warm ground (its corner %s)" % [name, kind, corner.to_html(false)],
			corner.r > corner.b + 0.02)
		# Just under its lowest pixels: the darkest of that row across the model.
		var foot: int = mini(box.end.y + 4, card.get_height() - 1)
		var under: float = 1.0
		for x: int in range(box.position.x, box.end.x, 2):
			under = minf(under, card.get_pixel(x, foot).get_luminance())
		var edge: Color = card.get_pixel(4, foot)
		_check("%s %s: ...with a soft shadow under it (%.3f under its foot, %.3f at the row's edge)"
			% [name, kind, under, edge.get_luminance()], under < edge.get_luminance() - 0.02)
	var shown: Texture2D = (panel.get("_shot") as TextureRect).texture
	_check("%s %s: Share's own picture is the link's, at the card's shape (%s)" % [name, kind,
		shown.get_size() if shown != null else "none"], shown != null
		and absf(float(shown.get_width()) / shown.get_height() - size.x / size.y) < 0.02)


## The box round [param card]'s pixels that are not its ground: each unlike
## its own row's edge by more than a soft shadow is (the ground is lighter at
## the top, alike across), every second pixel.
static func model_box(card: Image) -> Rect2i:
	var low := Vector2i(card.get_width(), card.get_height())
	var high := Vector2i(-1, -1)
	for y: int in range(0, card.get_height(), 2):
		var left: Color = card.get_pixel(1, y)
		var right: Color = card.get_pixel(card.get_width() - 2, y)
		for x: int in range(0, card.get_width(), 2):
			var seen: Color = card.get_pixel(x, y)
			var ground: Color = left.lerp(right, float(x) / card.get_width())
			if maxf(maxf(absf(seen.r - ground.r), absf(seen.g - ground.g)), absf(seen.b - ground.b)) > 0.16:
				low = Vector2i(mini(low.x, x), mini(low.y, y))
				high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	if high.x < 0:
		return Rect2i()
	return Rect2i(low, high - low + Vector2i.ONE)
