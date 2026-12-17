## The studio's sign-in when the code's mail does not go (mailcause,
## 2026-12-17): the real SignInForm and the real Account, asking the real
## api/otp.js (tools/web/mail_fail_stand_in.mjs, started here on a spare
## port, BRICKWORKS_API at it), with Supabase stood in and Resend failing.
##
##   godot --path . --resolution 1440x900 --script src/dev/mail_fail_probe.gd -- --pictures=DIR
##   tools/probe.sh mail_fail_probe
##
## In a window, laid out at 1440x900 and then 390x844 (each a view of that
## size: Xvfb lets no window resize itself), in English, German, French and
## Spanish: Email me a code, with Resend never reached (node's own refused
## connection), is told the code's mail did not go, in the language in use,
## as a problem, and the form stays on the address, never the code's boxes.
## Then Resend takes it, and the same press moves on to the boxes. Nothing
## leaves the machine and no mail is sent. Pictures in --pictures (default
## shots/mail_fail/). It exits 1 on any FAIL.
extends SceneTree

const ENGLISH := "We could not send the email just now. Try again in a minute."
const ADDRESS := "delivered+mailcause@resend.dev"
const SIZES: Array[Vector2i] = [Vector2i(1440, 900), Vector2i(390, 844)]
const LANGUAGES: Array[String] = ["en", "de", "fr", "es"]

var _failures: int = 0
var _pictures: String = "res://shots/mail_fail/"
var _stand_in: int = 0
var _url: String = ""
var _view: SubViewport
var _card: PanelContainer
var _account: Account
var _form: SignInForm


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=").trim_suffix("/") + "/"
	_run()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not await _start_stand_in():
		_ok(false, "the stand-in api/otp.js answers")
		_finish()
		return
	OS.set_environment("BRICKWORKS_API", _url)
	print("the stand-in: %s (Deployment.api_base %s)" % [_url, Deployment.api_base()])

	# The deployment as the screen has it (code_boxes_probe): orangecheck offered under the address.
	var deployment := Deployment.new()
	deployment.orangecheck_for_everyone = true
	deployment.orangecheck_native = {"project": "pk_test_mail_fail", "auth": "https://ochk.io",
		"audience": "https://brickworks.diy"}
	_account = Account.new()
	_account.keeps = false
	_account.deployment = deployment
	root.add_child(_account)

	for size: Vector2i in SIZES:
		_lay_out(size)
		await _frames(4)
		for code: String in LANGUAGES:
			await _one(size, code)
	_finish()


## A view [param size] big, its backdrop and the sign-in screen's own card
## (SignInGate, as code_boxes_probe draws it), in place of the last.
func _lay_out(size: Vector2i) -> void:
	if _view != null:
		_view.get_parent().queue_free()
		_form = null
	var holder := SubViewportContainer.new()
	root.add_child(holder)
	_view = SubViewport.new()
	_view.size = size
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(_view)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.09, 0.1, 0.12)
	backdrop.size = Vector2(size)
	_view.add_child(backdrop)
	_card = PanelContainer.new()
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.10, 0.11, 0.13, 0.98)
	backing.border_color = Color(1, 1, 1, 0.14)
	backing.set_border_width_all(1)
	backing.set_corner_radius_all(8)
	backing.set_content_margin_all(22)
	_card.add_theme_stylebox_override("panel", backing)
	backdrop.add_child(_card)


## One language at one size: a fresh form, the code asked for with Resend failing.
func _one(size: Vector2i, code: String) -> void:
	Language.apply(code)
	await _resend("unreached")
	if _form != null:
		_form.queue_free()
		await _frames(2)
	var width: float = minf(420.0, size.x - 32.0)
	_card.custom_minimum_size = Vector2(width, 0)
	_card.size = Vector2(width, 0)
	_card.position = Vector2((size.x - width) / 2.0, 60.0)
	_form = SignInForm.new()
	_form.setup(_account)
	_card.add_child(_form)
	await _frames(6)
	var tag: String = "%dx%d %s" % [size.x, size.y, code]
	print("\n%s" % tag)
	var named: Dictionary = _form.controls_by_name()
	(named["signin_email"] as LineEdit).text = ADDRESS
	(named["signin_send"] as Button).pressed.emit()
	var note: Label = _form.get("_note")
	await _until(func() -> bool: return note.visible and not note.text.is_empty() and not bool(_form.get("_busy")), 20.0)
	var shown: String = TranslationServer.translate(note.text)
	var wanted: String = ENGLISH if code == "en" else Language.says(ENGLISH)
	_ok(note.text == ENGLISH and shown == wanted and (code == "en" or shown != ENGLISH),
		"%s: told the code's mail did not go, in %s (%s)" % [tag, code, shown])
	var red: Color = note.get_theme_color("font_color")
	_ok(red.r > 0.9 and red.g < 0.7, "%s: said as a problem (%s)" % [tag, red])
	var row: Control = _form.controls_by_name().get("signin_code_row")
	_ok(int(_form.get("_step")) == SignInForm.Step.ADDRESS and (row == null or not row.is_visible_in_tree())
		and (named["signin_email"] as LineEdit).is_visible_in_tree(),
		"%s: kept on the address, never moved to the code's boxes" % tag)
	_ok(note.get_global_rect().end.x <= size.x + 0.5 and _card.get_global_rect().end.x <= size.x + 0.5,
		"%s: the words fit the window (%d of %d)" % [tag, roundi(note.get_global_rect().end.x), size.x])
	await _save("%dx%d_%s_not_sent.png" % [size.x, size.y, code])
	if code != "en":
		return
	# Resend takes it now: the same press moves on to the code's boxes.
	await _resend("ok")
	(named["signin_send"] as Button).pressed.emit()
	await _until(func() -> bool: return int(_form.get("_step")) == SignInForm.Step.CODE and not bool(_form.get("_busy")), 20.0)
	_ok(int(_form.get("_step")) == SignInForm.Step.CODE, "%s: asked again once Resend takes it, it moves on to the code" % tag)
	await _save("%dx%d_%s_sent.png" % [size.x, size.y, code])


## The stand-in started on a spare port; its address read from the file it writes.
func _start_stand_in() -> bool:
	var file: String = OS.get_cache_dir().path_join("mail_fail_%d.url" % OS.get_process_id())
	DirAccess.remove_absolute(file)
	_stand_in = OS.create_process("node", PackedStringArray([ProjectSettings.globalize_path("res://tools/web/mail_fail_stand_in.mjs"),
		"--port=0", "--for=600", "--url-file=" + file]))
	if _stand_in <= 0:
		return false
	var waited: float = 0.0
	while waited < 20.0 and not FileAccess.file_exists(file):
		await create_timer(0.2).timeout
		waited += 0.2
	_url = FileAccess.get_file_as_string(file).strip_edges() if FileAccess.file_exists(file) else ""
	DirAccess.remove_absolute(file)
	return _url.begins_with("http://127.0.0.1:")


## How the stand-in's Resend answers from now.
func _resend(how: String) -> void:
	var asked: Array = await PageFetch.ask(_account, "%s/stand-in/resend?as=%s" % [_url, how], PackedStringArray(),
		HTTPClient.METHOD_GET, "", 5.0)
	if int(asked[1]) != 200:
		_ok(false, "the stand-in's Resend set to %s (%s)" % [how, asked[1]])


func _until(test: Callable, seconds: float) -> void:
	var waited: float = 0.0
	while waited < seconds and not test.call():
		await create_timer(0.1).timeout
		waited += 0.1
	await _frames(3)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _save(name: String) -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	var image: Image = _view.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_pictures + name))
	print("  wrote %s%s" % [_pictures, name])


func _ok(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	if _stand_in > 0:
		OS.kill(_stand_in)
	print("\n%s" % ("0 FAIL" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
