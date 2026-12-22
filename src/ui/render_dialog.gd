## File, Render…: a picture of the model worth keeping, a turntable, an
## animation of one of its motions (docs/MOTIONS.md, "Render"), or the model
## built up step by step (BuildRender).
##
## Studio's Eyesight asks for a quality, a size and a background and then
## shows nothing until it has finished; Mecabricks sends the model to a
## workshop. Here the picture on the left is the render, drawn quickly
## every time a choice changes — the framing, the backdrop, the light, the
## lens — so what comes out is what was looked at, and pressing Render
## only makes it better. The choices are a photographer's: how good, how
## big, on what, lit how, from where and through what lens.
##
## A render runs in pieces a frame at a time (StudioRender), so the app and
## a browser tab answer throughout; the bar says how far it has got, Cancel
## or Escape stops it, and when it is done it stands in the picture to be
## looked at, and Save (Download in a browser) keeps it: downloaded, or on
## the desktop written to Downloads (uxaudit5 #2: it downloaded the moment it
## was done). A session's render (render_for) is written at once.
##
## One workspace: what to make is the tabs at its head (Picture, Turntable,
## Animation, Building), and the choices beside the picture are only those
## that change what that kind and the look make. The head's last tab, Queue,
## holds the queue of pictures drawn one after another (RenderQueue, a card
## over the model until uxaudit5) and the views saved with the model.
##
## Animation plays one of the model's motions, or all of them in order,
## through Grab (MotionRender, the path the Motions panel's Render
## animation and render_motion take too) and keeps every frame, at the
## quality, size, light and lens chosen for a picture: the camera as the
## picture is ("As I see it") or fitted to what the parts sweep through
## the whole motion ("Framed on what moves").
##
## Building is the timeline's steps, each step's parts coming down into
## place, the camera turning slowly round, over 10 to 60 seconds: Studio's
## building animation. Return renders what the choices last touched were
## for, the button drawn strong: a picture until a turntable's frames, a
## motion or a building's length is chosen, so Render, a length and Return
## is a building video.
##
## Kept as: a turntable, an animation and a building are an animated WebP,
## or a GIF (AnimatedGif), for the chats, forums and mail that take a GIF
## and not a WebP: 256 colours, made to fit 8 MB (video2, APP_UX6 gap 12).
class_name RenderDialog
extends PanelContainer

signal closed()
## heroshot: a Hero picture of the model was drawn ([method hero], or
## [method hero_picture] for Share's card): the model has a picture worth
## posting, which Share uses until the model changes.
signal hero_drawn(picture: Image)

var world: BrickWorld
var library: PartLibrary
var scenery: Dictionary = {}
var eye: Camera3D
var look: Environment
var rig_lights: Array[DirectionalLight3D] = []
## The model's name, for the file's.
var named: Callable = func() -> String: return "Model"
## Where desktop files go; Downloads when empty. A probe points it elsewhere.
var folder: String = ""
## The model's motions, played through Grab (main's), for Animation.
var player: MotionPlayer

var settings := RenderSettings.new()
var renderer: StudioRender

## A workspace, the picture big (uxaudit5 #2): as much of a desk's window as
## it may have, the window's own model behind it put away while it is up.
const WIDE := 1240.0
const TALL := 780.0
const PREVIEW := Vector2i(600, 400)

const SIZES: Array = [["720p", Vector2i(1280, 720)], ["1080p", Vector2i(1920, 1080)],
	["4K", Vector2i(3840, 2160)], ["Square", Vector2i(1080, 1080)], ["Custom", Vector2i.ZERO]]
## Name, and which of RenderSettings.BACKDROPS: "Colour" takes the
## picker's, "None" is transparent.
const BACKGROUNDS: Array = [["White", "white"], ["Gradient", "gradient"], ["Grey", "grey"],
	["Dark", "dark"], ["Colour", ""], ["None", ""]]
const COLOUR := Color(0.24, 0.42, 0.72)
const STOPS: Array = [["Off", 0.0], ["f/16", 16.0], ["f/8", 8.0], ["f/4", 4.0], ["f/2", 2.0]]
const FRAMES: Array = [24, 36, 48, 72]
## Animation's camera: [words, framed on what moves].
const CAMERAS: Array = [["As I see it", false], ["Framed on what moves", true]]
const SAMPLES: Array = [16, 32, 64, 128]

var _preview: TextureRect
var _shown: Image
## The draft is being drawn ([method _draft]). Its pieces are the draft's
## even while Render, pressed meanwhile, waits for it with [member _working]
## already the picture's ([method _start]): [method _on_piece] leaves them.
var _drafting: bool = false
var _progress: ProgressBar
## The work's words and its bar together (BwProgress): _status and _progress.
var _meter: BwProgress
var _status: Label
var _quality: Array[Button] = []
var _quality_note: Label
var _looks: Array[Button] = []
var _look_note: Label
## The plastic, new or played with (photoreal26, RenderSettings.plastic).
var _plastics: Array[Button] = []
var _plastic_note: Label
var _sizes: Array[Button] = []
var _custom: HBoxContainer
var _width: SpinBox
var _height: SpinBox
var _backgrounds: Array[Button] = []
var _picker: ColorPickerButton
var _light: OptionButton
var _turn: HSlider
var _contact: CheckBox
## What the model stands on (photoreal7, RenderSettings.stage), and the
## background the person had before choosing one: [colour, gradient,
## transparent], given back with the seamless backdrop.
var _stage: OptionButton
var _before_stage: Array = []
var _view: OptionButton
var _focal: HSlider
var _focal_words: Label
var _stop: OptionButton
var _focus: HSlider
var _lens_note: Label
var _samples: OptionButton
## A preset: these choices kept by a name, for any model (RenderSettings.presets).
## heroshot: the Hero's press, its backdrops and its words.
var _hero_button: Button
var _hero_backdrops: Array[Button] = []
var _hero_note: Label
var _hero_backdrop: String = "light"
const HERO_TIP := "One press to a picture worth posting: every choice below set for it, and drawn"
const HERO_BACKDROP_TIPS: Array[String] = [
	"White paper, as a product photograph is taken on",
	"A dark sweep with a pool of light under the model",
	"Nothing behind the model, its shadow kept: to put it on a page of your own",
]
const HERO_WORDS := ("Best in the Product look from three quarters, lit soft by a key, a fill and "
	+ "a rim, standing on a floor that mirrors it, at %s.")
var _preset: OptionButton
var _preset_save: Button
var _preset_remove: Button
## Save…'s name question while it is up, and its field (for a probe).
var _preset_ask: NameQuestion
var _preset_name: LineEdit:
	get:
		return _preset_ask.field.text_box() if _preset_ask != null and _preset_ask.field != null else null
## The preset chosen, as it put these choices: changed since, it is chosen no more.
var _preset_put: Dictionary = {}
## The choices, which scroll: a browser test scrolls one into view as a person does.
var _choices: ScrollContainer
var _frames: Array[Button] = []
var _frames_note: Label
var _motion: OptionButton
var _cameras: Array[Button] = []
var _animation_note: Label
var _lengths: Array[Button] = []
var _building_note: Label
## video2: what a turntable, an animation and a building are kept as.
var _kept_as: Array[Button] = []
var _kept_note: Label
## What it makes, the foot's choice (Picture, Turntable, Animation, Building),
## and its one Render, which makes the kind chosen.
var _picture_button: Button
var _turntable_button: Button
var _animation_button: Button
var _building_button: Button
var _go: Button
## The foot: the choice of what to make at the left, the answers at the right.
var _foot: BoxContainer
var _kinds: HBoxContainer
## The head's last tab: the queue (RenderQueue) and the model's saved views,
## in [member _queue_box] where the choices are.
var _queue_button: Button
var _queue_box: VBoxContainer
## The saved views' rows in it, and what it says with none.
var _views_rows: VBoxContainer
## Each saved view's row's two buttons, by the view's name ([Look from it,
## Queue]), held as they are made: a phone's sheet lets a row too wide for it
## flow (TouchSizing moves its children into a flow inside it), and a row read
## by position then gave no words and no buttons (reds6, as Settings did).
var _view_buttons: Dictionary = {}
var _views_note: Label
## Whether the Queue tab is the one chosen.
var _queue_shown: bool = false
## Save: what was drawn, kept once it has been looked at.
var _save_button: Button
## The choices by section ("quality", "plastic", "turntable"…), each shown
## only where it changes what the kind and the look make ([method _fit_sections]).
var _sections: Dictionary = {}
const QUEUE_TIP := "Pictures drawn one after another while you go on building, and the views saved with the model"
const SAVE_TIP := "Keep what was drawn: downloaded in a browser, written to Downloads on the desktop"
const KINDS: Array[String] = ["picture", "turntable", "animation", "building"]
const KIND_WORDS: Array[String] = ["Render picture", "Render turntable", "Render animation",
	"Render building"]
const KIND_TIPS: Array[String] = ["Draw it at the size and quality chosen, and keep it",
	"Turn the model round once and keep every frame as an animation",
	"Play the motion chosen under Animation and keep every frame",
	"The model built up step by step, as the timeline builds it, kept as a video"]
var _cancel_button: Button
var _finish_button: Button
var _again_button: Button

var _background: int = 0
## Animation's camera: fitted to what the parts sweep (RenderSettings.on_what_moves).
var _on_what_moves: bool = false
## Building's length, in seconds.
var _build_seconds: int = 20
## video2: a turntable, an animation and a building kept as a GIF, not a WebP.
var _as_gif: bool = false
## What Return renders: the kind whose choices were touched last.
var _default: String = "picture"
## The steps being worked out for a building, until they are: Cancel stops it.
var _planning: Working.Job = null
## The model being rendered (BrickWorld.generation), taken as it began: what
## is drawn after another was opened is not kept under its name.
var _of: int = -1
## How many of a building's frames the panel plays back when it is done, at
## most, and how fast: its 480 frames at the panel's size would be gigabytes.
const LOOP_MOST := 48
const LOOP_FPS := 12
var _loop_fps: int = 24
var _preview_due: int = -1
var _working: String = ""
var _last: Dictionary = {}
var _loop: Array[ImageTexture] = []
var _loop_at: float = 0.0
var _told_page: String = ""
var _fraction: float = 0.0
var _words: String = ""


func _ready() -> void:
	visible = false
	settings.view = "current"
	_build()
	# Hidden however it is hidden (Escape, the dialog's x, close()), it
	# stops what it drew for (BwPanel holds it: uxaudit).
	visibility_changed.connect(func() -> void:
		if not visible:
			_put_away())
	get_tree().root.window_input.connect(func(_event: InputEvent) -> void:
		_touched_ms = Time.get_ticks_msec())
	get_viewport().size_changed.connect(_on_window_resized)
	# heroshot: an .hdr dropped on the window while Render is open lights the
	# model (a browser hands the file over as the desktop does).
	get_window().files_dropped.connect(func(paths: PackedStringArray) -> void:
		if not _is_open:
			return
		for path: String in paths:
			if path.get_extension().to_lower() == "hdr":
				_own_file().read(path)
				return)


## When anything last reached the window, and when it last drew a frame: the
## renderer is made ready ahead of time once both are WARM_IDLE_MS ago (see
## [method _warm_when_idle]).
var _touched_ms: int = 0
var _drawn_ms: int = 0
var _drawn_frames: int = -1
var _warm_asked: bool = false
const WARM_IDLE_MS := 3000
## Whether that is done at all: as the app runs, but not in a probe that did
## not ask for it, as IdleDraw leaves a probe be. A probe that counts the
## frames drawn standing still would count its few frames, once.
static var warms_when_idle: bool = not OS.get_cmdline_args().has("--script")


## The renderer made ready the first time nobody has touched the window for a
## few seconds and nothing on it has changed (StudioRender.warm_up): the
## set's viewports, and its two shaders of its own, the sweep's and the
## contact shadow's, drawn once. In a browser their first draw built six
## programs and five in a frame each of Render's first open. Nothing on the
## screen moves while it goes on, anyone who starts using the window
## meanwhile has it wait for them, and it is never done while nobody can see
## the window.
func _warm_when_idle() -> void:
	if _warm_asked or not warms_when_idle:
		return
	var now: int = Time.get_ticks_msec()
	if Engine.get_frames_drawn() != _drawn_frames:
		_drawn_frames = Engine.get_frames_drawn()
		_drawn_ms = now
	if now - _drawn_ms < WARM_IDLE_MS or now - _touched_ms < WARM_IDLE_MS:
		return
	if not StudioRender.possible() or world == null or _nobody_looking():
		return
	_warm_asked = true
	_make_renderer()
	renderer.warm_up(func() -> bool: return Time.get_ticks_msec() - _touched_ms >= WARM_IDLE_MS)


## Whether nobody can see the window, as Main decides it (Main._watch_view):
## its 3D drawing is left off when the panel closes then.
static func _nobody_looking() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("document.hidden", true))
	return DisplayServer.get_name() != "headless" \
		and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED


func open() -> void:
	_make_renderer()
	# The lens the window has, so the view looked at comes out as it is.
	if eye != null and settings.view == "current" and _last.is_empty():
		settings.focal_mm = roundf(RenderSettings.focal_for(eye.fov, settings.size))
		_focal.set_value_no_signal(settings.focal_mm)
	_list_motions()
	# The model's own views, as it keeps them now: another model open, or a
	# view saved again, since the camera was chosen (SavedViews).
	var gone: String = _use_saved_view(settings.saved_view) \
		if not settings.saved_view.is_empty() else ""
	_list_views()
	_list_presets(_chosen_preset())
	# lights (APP_UX5 #7): the model's lights as it keeps them now.
	_list_lamps(0)
	# Opened on the kind it makes, its choices in place: the Queue tab is
	# chosen again only by its own command (Main.open_render_queue).
	if _queue_shown:
		_make_default(_default)
	_describe()
	_lay_out_for_room()
	HudFront.show_panel(self)
	_is_open = true
	# The window's own model is behind the dialog's dim: not drawing it while the
	# panel is up gives the render the whole graphics card. In a browser
	# drawing in software a frame of the window is seconds, and every
	# picture read back waited for it.
	get_viewport().disable_3d = true
	_loop.clear()
	# The studio's own view of the model at once, never an empty card, and
	# while the renderer sets the model up for the draft (seconds on a big
	# one) that is what it says, until the draft lands (_draft).
	_show_studio_view()
	var setting_up: bool = shows_studio_view() and not renderer.staged_for(world)
	_status.text = gone if not gone.is_empty() else "Setting up the model" if setting_up \
		else "Choose how it should look; the picture is a quick draft of it."
	_progress.value = 0.0
	_ask_preview(0)


func _make_renderer() -> void:
	if renderer == null:
		renderer = StudioRender.new()
		add_child(renderer)
		renderer.progress.connect(_on_progress)
		renderer.piece_done.connect(_on_piece)
		renderer.frame_landed.connect(_on_frame)
	renderer.library = library
	renderer.scenery = scenery
	renderer.eye = eye
	renderer.look = look
	renderer.rig_lights = rig_lights


## Render as Picture or Turntable would, with [param chosen] and without
## the panel: what a session over MCP asks for (AppTools). What was
## written, or why nothing was; [method last_picture] is a picture's image.
## [param job] is the bar along the foot of the window (Working) that says
## how far it has got, in place of the panel's, and whose Cancel stops it:
## the session's job (ToolJobs) reads the same one.
func render_for(kind: String, chosen: RenderSettings, job: Working.Job = null,
		as_gif: Variant = null) -> String:
	if is_rendering():
		return "a render is already being drawn"
	_make_renderer()
	_job = job
	if job != null:
		job.cancel_wanted.connect(_cancel)
	# video2: a session's format for this render only, the person's choice
	# left as it is.
	_gif_asked = as_gif
	# A session asked for a file: written at once, never held for Save.
	_for_session = true
	var lines: PackedStringArray = await _start(kind, chosen)
	_for_session = false
	_gif_asked = null
	if job != null:
		job.cancel_wanted.disconnect(_cancel)
	_job = null
	return " · ".join(lines) if not lines.is_empty() else _status.text


## The Working job a render from outside reports to, while it lasts.
var _job: Working.Job = null
## A session's render (render_for) is under way: its file is given at once.
var _for_session: bool = false
## video2: a render from outside kept as a GIF (true) or a WebP (false), or
## as the dialog has it (null).
var _gif_asked: Variant = null


func last_picture() -> Image:
	return _last.get("image") as Image if _last.get("kind", "") == "picture" else null


func close() -> void:
	visible = false


## Whether it was opened and not yet put away: hidden is put away once.
var _is_open: bool = false


## Put away, by close(), Escape or its dialog's x: a render under way
## stops and the window draws its model again.
func _put_away() -> void:
	if not _is_open:
		return
	_is_open = false
	if renderer != null and renderer.is_busy():
		renderer.cancel()
	get_viewport().disable_3d = _nobody_looking()
	_loop.clear()
	_drop_studio_view()
	closed.emit()


func is_rendering() -> bool:
	return _working in ["picture", "turntable", "animation", "building", "hero"]


## Where the render being drawn goes, while it is.
var _output: RenderOutput = null


## The app closing mid-render: a picture already drawn and being encoded is
## written now, the frames of a turntable already drawn are kept, and what
## was not finished is said, in the app's log, rather than lost without a
## word: the render's coroutines go with the scene tree and never come back
## to write anything.
func _exit_tree() -> void:
	if not is_rendering():
		return
	var lines: PackedStringArray = _output.close_now() if _output != null else PackedStringArray()
	if lines.is_empty():
		lines.append("the %s was not finished, so nothing was written" % _working)
	for line: String in lines:
		print("render, as the app closed: %s" % line)


## Escape cancels a render, or closes; every other key stops here while it
## is open, so the model's shortcuts do nothing to a model nobody can see.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key: InputEventKey = event
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		if is_rendering():
			_cancel()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif key.pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER] and _owns_return():
		get_viewport().set_input_as_handled()
		if not key.echo and not is_rendering():
			_press_primary()


## Return is the primary's while Render's own dialog is the one up and none
## of its fields is being typed in. Heard before the controls: the keyboard
## is often still with a field behind the dialog (the parts search, or what
## had it before a question over Render), which took Return as its own; and
## the dialog takes every key left in its shortcut pass. So Return never
## rendered (buildvideo_probe, uxfixH). A size typed into Custom's fields, or
## a question over Render (Save…'s name), keeps its Return.
func _owns_return() -> bool:
	var held: BwPanel = BwPanel.of(self)
	var newest: BwDialog = BwDialog.newest()
	if held != null and newest != null and newest != held.dialog:
		return false
	var focused: Control = get_viewport().gui_get_focus_owner()
	return not ((focused is LineEdit or focused is TextEdit) and is_ancestor_of(focused))


## What Return presses: the primary the view shows, Add this view for the
## queue, Save once a render is drawn and held, else Render.
func _press_primary() -> void:
	if _queue_shown and _queue_add != null:
		_queue_add.pressed.emit()
	elif _output_held != null:
		save_drawn()
	else:
		_start(_default)


func _process(delta: float) -> void:
	if not visible:
		_warm_when_idle()
		# Told it is shut first: nothing told the page while it was hidden,
		# so window.brickworksRender said open after Escape for as long as
		# the app slept (as Simulate's did).
		_tell_page()
		# Hidden and warmed (or never to be), asleep (Wake).
		if _warm_asked or not warms_when_idle:
			Wake.rest(self)
		return
	# Main turns the window's drawing back on when the tab comes back into
	# view, which it does not know is behind the panel.
	if not get_viewport().disable_3d:
		get_viewport().disable_3d = true
	# The model's lights changed from elsewhere (light_model, Build together,
	# an undo): shown again, and drawn.
	if _lamp != null and world != null and not is_same(world.scene_lights, _listed):
		_relist_lamps()
		_ask_preview()
	if _preview_due >= 0 and Time.get_ticks_msec() >= _preview_due and _working.is_empty():
		_preview_due = -1
		_draft()
	if not _loop.is_empty() and _working.is_empty():
		_loop_at += delta
		var frame: int = int(_loop_at * float(_loop_fps)) % _loop.size()
		_preview.texture = _loop[frame]
	_tell_page()


# -- building ------------------------------------------------------------------


func _build() -> void:
	# A dialog's body (BwPanel, Main._make_render): its title, "Render", and
	# its x are the dialog's, as every panel over the model has them. It drew
	# a face, a title at 15, a Close and a veil of its own (uxaudit).
	mouse_filter = Control.MOUSE_FILTER_STOP

	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)

	# What to make, at the workspace's head as its tabs (uxaudit5 #2): it
	# stood in the foot beside Render, under a column of every kind's
	# choices. The choices under it are the kind's own. The queue of
	# pictures drawn one after another and the model's saved views are a
	# view of their own beside the kinds, its count on it, in the choices'
	# place when chosen, never a card over the model.
	# A BoxContainer, turned upright in a sheet (_lay_out_for_room): Queue
	# under the kinds there. Beside them on a phone it stood two rows tall
	# by the kinds' two lines (uxaudit10 #9).
	var head := BoxContainer.new()
	head.name = "Head"
	head.theme_type_variation = &"ButtonRow"
	_head = head
	column.add_child(head)
	var kinds := HBoxContainer.new()
	kinds.name = "Kinds"
	kinds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(kinds)
	var made: Array[Button] = _segments(kinds, ["Picture", "Turntable", "Animation", "Building"], 0,
		func(n: int) -> void: _make_default(KINDS[n]))
	(kinds.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kinds = kinds
	_picture_button = made[0]
	_turntable_button = made[1]
	_animation_button = made[2]
	_building_button = made[3]
	for n: int in KINDS.size():
		made[n].tooltip_text = KIND_TIPS[n]
	_queue_button = BwSegmented.row_of(head, ["Queue"], -1)[0]
	_queue_button.name = "QueueView"
	_queue_button.pressed.connect(show_queue)
	_queue_button.tooltip_text = QUEUE_TIP

	# A BoxContainer, not an HBoxContainer: an HBoxContainer's orientation
	# is fixed, and _lay_out_for_room turns this one upright in a sheet.
	var body := BoxContainer.new()
	# Its room the theme's (lookrules): 16 between the picture and the choices,
	# 8 between rows, the 4-unit grid; each was a number of its own (18, 6).
	body.theme_type_variation = &"DialogColumn"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_body = body

	# The picture, and what is happening to it.
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.theme_type_variation = &"ButtonStack"
	body.add_child(left)
	# The picture's ground in the theme's Well: its own near-black box stood
	# as two black bands round the picture in the light theme.
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"Well"
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(frame)
	# A checkerboard under the picture, so a transparent one shows as such.
	var checks := TextureRect.new()
	checks.texture = _checkerboard()
	checks.stretch_mode = TextureRect.STRETCH_TILE
	checks.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	checks.modulate = Color(1, 1, 1, 0.0)
	frame.add_child(checks)
	checks.set_meta("checks", true)
	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(PREVIEW)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_preview)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.modulate = Color(1, 1, 1, 0.75)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 34)
	# Its words and the thin bar under them, at the dialog's foot (BwProgress,
	# docs/APP_DESIGN_SYSTEM.md "Loading"): "Path tracing · 40%".
	_meter = BwProgress.make("", _status)
	left.add_child(_meter)
	_progress = _meter.bar
	_progress.step = 0.001
	# One Render, which makes the kind chosen at the head, and once it is
	# drawn, Save: the picture is looked at before it is kept (uxaudit5 #2),
	# in the dialog's foot (BwDialog.foot). The kind follows what was set
	# last (a turntable's frames, a motion), as Return did; Render says
	# what it makes.
	_foot = BwDialog.foot([])
	var acts: Control = _foot.get_node(^"Answers") as Control
	# A path-traced picture gets cleaner while it is watched (photoreal28): it
	# can be stopped where it is and kept.
	_again_button = _button(acts, "Download again", _again, "")
	_again_button.visible = false
	_finish_button = _button(acts, "Finish now", _finish,
		"Keep the picture being drawn as clean as it is now")
	_finish_button.visible = false
	_cancel_button = _button(acts, "Cancel", _cancel, "Stop rendering (Escape)")
	_cancel_button.visible = false
	_go = _button(acts, "Render picture", func() -> void: _start(_default), KIND_TIPS[0], true)
	_save_button = _button(acts, "Save", save_drawn, SAVE_TIP)
	_save_button.visible = false

	# The choices, the kind's own.
	var scroll := ScrollContainer.new()
	_choices = scroll
	scroll.custom_minimum_size = Vector2(360, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var choices := VBoxContainer.new()
	choices.theme_type_variation = &"ButtonStack"
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(choices)
	# The queue and the saved views, in the choices' place while Queue is
	# the tab chosen.
	_queue_box = VBoxContainer.new()
	_queue_box.name = "QueueBox"
	_queue_box.theme_type_variation = &"ButtonStack"
	_queue_box.custom_minimum_size = Vector2(360, 0)
	_queue_box.visible = false
	body.add_child(_queue_box)

	# heroshot: the Hero, a picture worth posting in one press, first in the
	# column. Its backdrop beside it, Light the one chosen; the press sets
	# every choice below for it (RenderSettings.use_hero), shows them, and
	# draws the picture.
	var right: VBoxContainer = _section(choices, "hero")
	_heading(right, "Hero picture")
	# The press a row of its own, its backdrops a row under it: beside it the
	# three stood stacked, and the press stretched three rows tall.
	_hero_button = _button(right, "Hero", func() -> void: hero(), HERO_TIP)
	_hero_button.name = "HeroButton"
	_hero_button.theme_type_variation = &"SecondaryButton"
	var hero_names: Array = RenderSettings.HERO_BACKDROPS.values()
	_hero_backdrops = _segments(right, hero_names, 0, func(n: int) -> void:
		_pick_hero(str(RenderSettings.HERO_BACKDROPS.keys()[n])))
	for n: int in _hero_backdrops.size():
		_hero_backdrops[n].tooltip_text = HERO_BACKDROP_TIPS[n]
	_hero_note = _note(right)
	_hero_note.text = HERO_WORDS % ("1080p" if OS.has_feature("web") else "4K")

	# savedviews: these choices kept by a name and chosen again in two
	# actions, the list and the name, on any model (RenderSettings.presets).
	right = _section(choices, "preset")
	_heading(right, "Preset")
	var preset_row := HBoxContainer.new()
	preset_row.theme_type_variation = &"ButtonRow"
	right.add_child(preset_row)
	_preset = OptionButton.new()
	_preset.add_theme_font_size_override("font_size", 12)
	_preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preset.tooltip_text = "Choices kept by a name, for any model: choose one to use them all again"
	_preset.item_selected.connect(_choose_preset)
	preset_row.add_child(_preset)
	_preset_save = _button(preset_row, "Save…", _ask_preset_name,
		"Keep these choices by a name, to choose again on any model")
	_preset_remove = _button(preset_row, "Remove", _remove_preset, "Forget the preset chosen")

	right = _section(choices, "quality")
	_heading(right, "Quality")
	_quality = _segments(right, ["Quick", "Good", "Best"], settings.quality,
		func(n: int) -> void:
			settings.quality = n
			_describe()
			_ask_preview())
	_quality_note = _note(right)
	# Two lines whatever it says, so the rows under it stay put as the
	# grade changes: a browser check clicked where "24" had just been.
	_quality_note.custom_minimum_size.y = 30

	right = _section(choices, "look")
	_heading(right, "Look")
	# Two to a line: the looks rendered (As in the window, Product) over the
	# looks drawn in lines (Line art, Comic; LineArt.drawn_in_lines). Four in
	# one row did not fit the column in French ("Comme dans la fenêtre").
	_looks = _segments(right, RenderSettings.LOOKS.values(),
		RenderSettings.LOOKS.keys().find(settings.look), func(n: int) -> void:
			settings.look = str(RenderSettings.LOOKS.keys()[n])
			_describe()
			_ask_preview(), 2)
	_look_note = _note(right)
	_look_note.custom_minimum_size.y = 30

	# photoreal26: the plastic straight from the box, or a set played with for
	# years, at Best in the Product look (RenderSettings.plastic).
	right = _section(choices, "plastic")
	_heading(right, "Plastic")
	_plastics =_segments(right, RenderSettings.PLASTICS.values(),
		RenderSettings.PLASTICS.keys().find(settings.plastic), func(n: int) -> void:
			settings.plastic = str(RenderSettings.PLASTICS.keys()[n])
			_describe()
			_ask_preview())
	_say_plastics()
	_plastic_note = _note(right)
	_plastic_note.custom_minimum_size.y = 30

	right = _section(choices, "size")
	_heading(right, "Size")
	var size_names: Array = []
	for choice: Array in SIZES:
		size_names.append(choice[0])
	_sizes = _segments(right, size_names, 1, _pick_size)
	_custom = HBoxContainer.new()
	_custom.theme_type_variation = &"ButtonRow"
	right.add_child(_custom)
	_width = _spin(_custom, 1920)
	var by := Label.new()
	by.text = "×"
	_custom.add_child(by)
	_height = _spin(_custom, 1080)
	_custom.visible = false

	right = _section(choices, "background")
	_heading(right, "Background")
	var background_names: Array = []
	for choice: Array in BACKGROUNDS:
		background_names.append(choice[0])
	_backgrounds = _segments(right, background_names, 0, _pick_background)
	_say_white()
	_picker = ColorPickerButton.new()
	_picker.color = COLOUR
	_picker.edit_alpha = false
	_picker.custom_minimum_size = Vector2(0, BwTokens.CONTROL_SMALL)
	_picker.tooltip_text = "The backdrop's colour"
	_picker.visible = false
	_picker.color_changed.connect(func(colour: Color) -> void:
		settings.backdrop = colour
		_ask_preview())
	right.add_child(_picker)
	_contact = CheckBox.new()
	_contact.text = "Contact shadow under the model"
	_contact.button_pressed = settings.contact_shadow
	_contact.add_theme_font_size_override("font_size", 12)
	_contact.toggled.connect(func(on: bool) -> void:
		settings.contact_shadow = on
		_ask_preview())
	right.add_child(_contact)
	# photoreal7: what the model stands on, staged as a photograph is, at Best
	# in the Product look; the backdrop's colour becomes the surface's own.
	_stage = OptionButton.new()
	_stage.add_theme_font_size_override("font_size", 12)
	# In English, each said as the choice draws it, in a language chosen
	# after too (said here, German stayed in French: langsweep2).
	_stage.tooltip_text = "Best, Product look: what the model stands on, lit by a light standing near it as in a photograph"
	_stage.add_item("Seamless backdrop")
	_stage.set_item_metadata(0, "")
	for key: String in StudioRender.STAGES:
		_stage.add_item(str(StudioRender.STAGES[key][0]))
		_stage.set_item_metadata(_stage.item_count - 1, key)
	_stage.item_selected.connect(_pick_stage)
	right.add_child(_stage)

	# "Lighting": "Light" is the theme's (View › Theme, Settings › Look), and
	# one English word had one translation, a lamp's.
	right = _section(choices, "lighting")
	_heading(right, "Lighting")
	_light = OptionButton.new()
	_light.add_theme_font_size_override("font_size", 12)
	_light.add_item("Three lights, as in the window")
	_light.set_item_metadata(0, "studio")
	for key: String in StudioRender.HDRIS:
		_light.add_item(str(StudioRender.HDRIS[key][0]) + " (photographed)")
		_light.set_item_metadata(_light.item_count - 1, key)
	# lights (APP_UX5 #7): the studio put out, the model's own lights and its
	# glowing plastics all there is.
	_light.add_item("Dark: only the model's own lights")
	_light.set_item_metadata(_light.item_count - 1, "dark")
	# heroshot: a place of the person's own, their .hdr read on this device;
	# chosen again once read, under its file's name.
	_light.add_item("Your own .hdr…")
	_light.set_item_metadata(_light.item_count - 1, OWN_PICK)
	_light.set_item_tooltip(_light.item_count - 1, OWN_TIP)
	_light.item_selected.connect(func(index: int) -> void:
		var chosen: String = str(_light.get_item_metadata(index))
		if chosen == OWN_PICK:
			_ask_own_light()
			return
		settings.lighting = chosen
		_show_lamp()
		_ask_preview())
	right.add_child(_light)
	_turn = _slider(right, "Light from", -180.0, 180.0, 0.0, 5.0, func(value: float) -> void:
		settings.light_turn = value
		_ask_preview())
	# lights (APP_UX5 #7): the lights kept with the model.
	_build_lamps(right)

	right = _section(choices, "camera")
	_heading(right, "Camera")
	_view = OptionButton.new()
	_view.add_theme_font_size_override("font_size", 12)
	_list_views()
	# A view saved with the model (SavedViews) is drawn from exactly there.
	_view.item_selected.connect(func(index: int) -> void:
		var chosen: Variant = _view.get_item_metadata(index)
		if chosen is Dictionary:
			var gone: String = _use_saved_view(str(chosen["saved"]))
			if not gone.is_empty():
				_status.text = gone
				_list_views()
		else:
			settings.forget_eye()
			settings.view = str(chosen)
		_ask_preview())
	right.add_child(_view)
	_focal = _slider(right, "Lens", 18.0, 200.0, settings.focal_mm, 1.0, func(value: float) -> void:
		settings.focal_mm = value
		_describe()
		_ask_preview())
	_focal_words = _note(right)

	right = _section(choices, "lens")
	_heading(right, "Depth of field")
	var lens_row := HBoxContainer.new()
	lens_row.theme_type_variation = &"ButtonRow"
	right.add_child(lens_row)
	_stop = OptionButton.new()
	_stop.add_theme_font_size_override("font_size", 12)
	for choice: Array in STOPS:
		_stop.add_item(str(choice[0]))
	_stop.item_selected.connect(func(index: int) -> void:
		settings.f_stop = float(STOPS[index][1])
		_describe())
	lens_row.add_child(_stop)
	_focus = _slider(right, "Focus, near to far", 0.0, 1.0, settings.focus, 0.01,
		func(value: float) -> void:
			settings.focus = value
			_describe())
	_lens_note = _note(right)

	right = _section(choices, "samples")
	_heading(right, "Best's frames")
	_samples = OptionButton.new()
	_samples.add_theme_font_size_override("font_size", 12)
	_samples.add_item("As this device does best (%d)" % _platform_samples())
	_samples.set_item_metadata(0, 0)
	for count: int in SAMPLES:
		_samples.add_item("%d frames" % count)
		_samples.set_item_metadata(_samples.item_count - 1, count)
	_samples.item_selected.connect(func(index: int) -> void:
		settings.samples = int(_samples.get_item_metadata(index))
		_describe())
	right.add_child(_samples)

	right = _section(choices, "turntable")
	_heading(right, "Turntable")
	var frame_names: Array = []
	for count: int in FRAMES:
		frame_names.append("%d" % count)
	_frames = _segments(right, frame_names, 1, func(n: int) -> void:
		settings.frames = int(FRAMES[n])
		_make_default("turntable")
		_describe())
	_frames_note = _note(right)

	right = _section(choices, "animation")
	_heading(right, "Animation")
	_motion = OptionButton.new()
	_motion.add_theme_font_size_override("font_size", 12)
	_motion.item_selected.connect(func(_index: int) -> void:
		_make_default("animation")
		_describe())
	right.add_child(_motion)
	var camera_names: Array = []
	for choice: Array in CAMERAS:
		camera_names.append(choice[0])
	_cameras = _segments(right, camera_names, 0, func(n: int) -> void:
		_on_what_moves = bool(CAMERAS[n][1])
		_make_default("animation")
		_describe())
	_animation_note = _note(right)

	right = _section(choices, "building")
	_heading(right, "Building")
	var length_names: Array = []
	for seconds: int in BuildRender.LENGTHS:
		length_names.append("%d s" % seconds)
	_lengths = _segments(right, length_names, BuildRender.LENGTHS.find(_build_seconds),
		func(n: int) -> void:
			_build_seconds = BuildRender.LENGTHS[n]
			_make_default("building")
			_describe())
	_building_note = _note(right)
	# video2: a moving render's file.
	right = _section(choices, "kept")
	_heading(right, "Kept as")
	_kept_as = _segments(right, ["WebP", "GIF"], 0, func(n: int) -> void:
		_as_gif = n == 1
		_describe())
	_kept_note = _note(right)
	# The kind's own choices first, at the column's head under its tab: a
	# turntable's frames stood under Lighting and Camera, a scroll away.
	for key: String in ["kept", "building", "animation", "turntable"]:
		choices.move_child(_sections[key] as Control, 0)
	_list_presets()


static func _platform_samples() -> int:
	return RenderSettings.best_samples()


func _heading(into: Control, words: String) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", 12)
	label.modulate = Color(1, 1, 1, 0.55)
	into.add_child(label)


func _note(into: Control) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 11)
	label.modulate = Color(1, 1, 1, 0.62)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(330, 0)
	into.add_child(label)
	_notes.append(label)
	return label


## The picture beside the choices, or over them.
var _body: BoxContainer
## The kinds with Queue beside them, or over it in a sheet.
var _head: BoxContainer
## The choices' notes, 330 wide beside the picture.
var _notes: Array[Label] = []


## The choices' column beside the picture, and the least the picture is
## wide beside it: with less room the picture stands over the choices.
const CHOICES_WIDE := 360.0
const PREVIEW_LEAST := 420.0


## Laid out for the room it opens in, by the test its BwPanel makes a dialog
## or a sheet by (in points): at a desk the picture beside the choices; in
## a phone's sheet the picture over them and the choices as wide as the
## sheet. Side by side in a sheet, the choices' 360 ran off a 390-point
## phone (uxaudit). In a dialog too narrow for the picture beside them (a
## tablet held upright, 768 across) the picture is over them as well: its
## 600 beside the choices' 360 held the dialog 1,016 wide there, its tabs
## and choices cut off on both sides (dialogs_768, stale3 12-21). A
## function of the window alone, so laying it out never moves it again.
func _lay_out_for_room() -> void:
	var across: float = get_viewport().get_visible_rect().size.x / BwTheme.surface_scale_now()
	var narrow: bool = BwTheme.narrow(across)
	# The picture's room beside the choices: the dialog as wide as it may be
	# (BwDialog: its width, or the window less 16 a side), less its face's
	# margins and a scroll bar.
	var face: StyleBox = BwTheme.surface_theme().get_stylebox(&"panel", &"Dialog")
	var inside: float = minf(WIDE, across - 32.0) - face.get_margin(SIDE_LEFT) \
		- face.get_margin(SIDE_RIGHT) - 12.0
	var beside: float = inside - CHOICES_WIDE - float(_body.get_theme_constant(&"separation"))
	var over: bool = narrow or beside < PREVIEW_LEAST
	_body.vertical = over
	_head.vertical = narrow
	# The foot upright on a phone: its answers one over another.
	if _foot != null:
		_foot.vertical = narrow
	# The picture as wide as the sheet, a third of it tall: its 600 x 400
	# held the sheet 600 wide. Over the choices in a dialog, taller.
	if narrow:
		_preview.custom_minimum_size = Vector2(0, 200)
	elif over:
		_preview.custom_minimum_size = Vector2(0, 280)
	else:
		_preview.custom_minimum_size = Vector2(minf(PREVIEW.x, beside), PREVIEW.y)
	_choices.custom_minimum_size.x = 0.0 if over else CHOICES_WIDE
	_queue_box.custom_minimum_size.x = 0.0 if over else CHOICES_WIDE
	_choices.size_flags_vertical = Control.SIZE_EXPAND_FILL if over else Control.SIZE_FILL
	for label: Label in _notes:
		label.custom_minimum_size.x = 0.0 if over else 330.0


## The window resized while it is up (a tablet turned): laid out again.
func _on_window_resized() -> void:
	if _is_open:
		_lay_out_for_room()


func _button(into: Control, words: String, action: Callable, tip: String,
		strong: bool = false) -> Button:
	var button := Button.new()
	button.text = words
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_strong(button, strong)
	button.pressed.connect(action)
	into.add_child(button)
	return button


## [param button] drawn as the one Return presses (the system's primary,
## the one yellow of a dialog), or as the others. It was a blue drawn here.
static func _strong(button: Button, strong: bool) -> void:
	button.theme_type_variation = &"PrimaryButton" if strong else &""


## Render (and Return) makes [param kind] from now on: its choice marked in
## the foot, and Render saying what it makes.
func _make_default(kind: String) -> void:
	_default = kind
	var at: int = maxi(KINDS.find(kind), 0)
	BwSegmented.press_only([_picture_button, _turntable_button, _animation_button,
		_building_button][at])
	_go.text = KIND_WORDS[at]
	_go.tooltip_text = KIND_TIPS[at]
	_go.disabled = is_rendering() or (kind == "animation" and _animation_button.disabled)
	_queue_shown = false
	_queue_button.set_pressed_no_signal(false)
	_fit_sections()


## The head's Queue: the queue's list and its acts, and the views saved with
## the model, where the choices were; the foot's primary is the queue's Add
## this view while it is the view. Render still makes the kind last chosen,
## and the queue draws pictures with these choices.
func show_queue() -> void:
	_queue_shown = true
	BwSegmented.press_only(_queue_button)
	# No kind is the view now: none of them marked.
	for kind: Button in [_picture_button, _turntable_button, _animation_button, _building_button]:
		kind.set_pressed_no_signal(false)
	var queue: Node = _queue()
	if queue != null:
		# Add this view, the queue's one act, in the foot as the primary:
		# moved before its column is, so it enters the tree once (the column
		# carried it in, then it moved again: three entries in a frame, which
		# the layout watch reads as a loop).
		var add: Button = queue.call("add_button") as Button
		if add.get_parent() != _go.get_parent():
			add.get_parent().remove_child(add)
			_go.get_parent().add_child(add)
			_go.get_parent().move_child(add, _go.get_index())
			_strong(add, true)
		_queue_add = add
		var column: Control = queue.call("panel_column") as Control
		if column.get_parent() != _queue_box:
			if column.get_parent() != null:
				column.get_parent().remove_child(column)
			_queue_box.add_child(column)
			_queue_box.move_child(column, 0)
		if not queue.is_connected(&"changed", _count_queue):
			queue.connect(&"changed", _count_queue)
	if _views_rows == null:
		_build_views()
	_list_saved_views()
	if queue != null:
		queue.call("refresh")
	_fit_sections()


## The app's queue (RenderQueue.of), made the first time it is asked for;
## null where the dialog stands alone (a check's bare scene).
func _queue() -> Node:
	return (load("res://src/ui/render_queue.gd") as GDScript).call("of", queue_app) \
		if queue_app != null else null


## The app whose queue the Queue tab shows (Main, set as it makes Render).
var queue_app: Node = null


## The views saved with the model, under the queue: each drawn by the queue
## or looked from in the choices, and where a view is saved when there is
## none ("Save a view first" said nothing of where).
func _build_views() -> void:
	_heading(_queue_box, "Views saved with the model")
	_views_rows = VBoxContainer.new()
	_views_rows.name = "SavedViews"
	_views_rows.theme_type_variation = &"ButtonStack"
	_queue_box.add_child(_views_rows)
	_views_note = _note(_queue_box)


func _list_saved_views() -> void:
	for child: Node in _views_rows.get_children():
		child.queue_free()
	var views: Array = world.saved_views if world != null else []
	_views_note.text = ("None yet. View › Viewpoint › Save this view… keeps the window's view "
		+ "with the model, to draw from again." if views.is_empty()
		else "Queue draws a picture from it; Look from it turns the camera to it.")
	_view_buttons.clear()
	for name: String in SavedViews.names(views):
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ButtonRow"
		_views_rows.add_child(row)
		var words := Label.new()
		words.text = "“%s”" % name
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.clip_text = true
		row.add_child(words)
		var look: Button = _button(row, "Look from it", func() -> void:
			var gone: String = _use_saved_view(name)
			_status.text = gone
			_make_default(_default)
			_list_views()
			_ask_preview(),
			"Draw from this view in Render's choices")
		var queued: Button = _button(row, "Queue", func() -> void:
			var queue: Node = _queue()
			if queue != null and queue.call("add", null, name) == null:
				_status.text = str(queue.get("last_refusal")),
			"Queue a picture from this view, with Render's choices")
		_view_buttons[name] = [look, queued]


## Each section of the choices shown only where it changes what is made: the
## kind's own (a turntable's frames, a motion, a building's length, what a
## moving render is kept as) and the look's (Line art and Comic are drawn in
## lines at any quality, through a sharp lens, in no plastic; Plastic is the
## Product look's); Best's own frames and lens only at Best. Line art kept
## Quality and Plastic live though they changed nothing (uxaudit5 #2).
func _fit_sections() -> void:
	if _sections.is_empty():
		return
	var lines: bool = LineArt.drawn_in_lines(settings.look)
	var best: bool = settings.quality == RenderSettings.Quality.BEST
	var shown: Dictionary = {
		"hero": _default == "picture", "preset": true, "quality": not lines, "look": true,
		"plastic": not lines and settings.look == "product",
		"size": true, "background": true, "lighting": true, "camera": true,
		"lens": not lines and best, "samples": not lines and best,
		"turntable": _default == "turntable", "animation": _default == "animation",
		"building": _default == "building", "kept": _default != "picture",
	}
	for key: String in _sections:
		(_sections[key] as Control).visible = bool(shown.get(key, true))
	_choices.visible = not _queue_shown
	_queue_box.visible = _queue_shown
	# The foot's primary follows the view: Render (or Save, once drawn) for a
	# kind, Add this view for the queue.
	_go.visible = not _queue_shown
	_save_button.visible = _output_held != null and not _queue_shown
	if _queue_add != null:
		_queue_add.visible = _queue_shown
	_count_queue()


## Add this view, in the foot while the Queue is the view (show_queue).
var _queue_add: Button = null


## The Queue's head control with how many are still to be drawn on it,
## "Queue · 2": what it holds is seen from any kind.
func _count_queue() -> void:
	if _queue_button == null or not is_inside_tree():
		return
	var queue: Node = get_tree().get_first_node_in_group("render_queue")
	if queue != null and queue.has_signal(&"changed") and not queue.is_connected(&"changed", _count_queue):
		queue.connect(&"changed", _count_queue)
	var left: int = int(queue.call("unfinished")) if queue != null and queue.has_method("unfinished") else 0
	_queue_button.text = "Queue · %d" % left if left > 0 else "Queue"


## A section of the choices, under [param into], known by [param key].
func _section(into: Control, key: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = key.capitalize().replace(" ", "")
	section.theme_type_variation = &"ButtonStack"
	into.add_child(section)
	_sections[key] = section
	return section


## Save: what was drawn and held while it was looked at, handed over now.
func save_drawn() -> void:
	if _output_held == null:
		return
	var lines: PackedStringArray = _output_held.release()
	var output: RenderOutput = _output_held
	_output_held = null
	if not output.paths.is_empty() and _last.get("output") == output:
		_last["name"] = output.paths[-1].get_file()
	_status.text = " · ".join(lines) + "."
	_save_button.visible = false
	_strong(_go, true)
	_again_button.visible = not lines.is_empty() and Download.handed(lines[0])
	_again_button.text = "Download again" if OS.has_feature("web") else "Show in folder"


## What the last render drew, held until Save is pressed (RenderOutput.holding).
var _output_held: RenderOutput = null


## Its foot, for the dialog that holds it to keep under the body (BwPanel).
func dialog_foot() -> Control:
	return _foot


## "White" as a backdrop, in its own words: not LDraw's colour of that
## name, which every language keeps as it is (Language).
func _say_white() -> void:
	var white: Button = _backgrounds[0]
	white.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	white.text = tr("White", "backdrop")


## The plastic's choices in their own words: "New" as plastic is, not as a
## file is (French "Neuf", not "Nouveau").
func _say_plastics() -> void:
	var keys: Array = RenderSettings.PLASTICS.keys()
	for n: int in _plastics.size():
		_plastics[n].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_plastics[n].text = tr(str(RenderSettings.PLASTICS[keys[n]]), "plastic")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _backgrounds.is_empty():
		_say_white()
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _plastics.is_empty():
		_say_plastics()
	# lights (APP_UX5 #7): Which's rows are words made through tr().
	if what == NOTIFICATION_TRANSLATION_CHANGED and _lamp != null:
		_list_lamps(_lamp.selected)


## One of [param names], the system's segmented choice (BwSegmented.row_of),
## at most [param most] to a line where it is more than 0.
func _segments(into: Control, names: Array, chosen: int, picked: Callable,
		most: int = 0) -> Array[Button]:
	var out: Array[Button] = BwSegmented.row_of(into, names, chosen, most)
	for n: int in out.size():
		out[n].pressed.connect(func() -> void: picked.call(n))
	return out


func _slider(into: Control, words: String, low: float, high: float, value: float,
		step: float, moved: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	into.add_child(row)
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", 12)
	label.custom_minimum_size = Vector2(118, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.accessibility_name = words
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	# The whole track, not only the part left of the handle: on this dark
	# panel the rest was invisible, and a slider at its middle read as one
	# at its end.
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.16)
	track.set_corner_radius_all(2)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	slider.add_theme_stylebox_override("slider", track)
	slider.value_changed.connect(moved)
	row.add_child(slider)
	return slider


func _spin(into: Control, value: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = 64
	spin.max_value = 8192
	spin.step = 1
	spin.value = value
	spin.custom_minimum_size = Vector2(96, 0)
	spin.value_changed.connect(func(_v: float) -> void:
		settings.size = Vector2i(int(_width.value), int(_height.value))
		_describe()
		_ask_preview())
	into.add_child(spin)
	return spin


static func _checkerboard() -> ImageTexture:
	var image := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y: int in 16:
		for x: int in 16:
			var light: bool = (x < 8) == (y < 8)
			image.set_pixel(x, y, Color(0.42, 0.42, 0.44) if light else Color(0.3, 0.3, 0.32))
	return ImageTexture.create_from_image(image)


# -- choices -------------------------------------------------------------------


func _pick_size(n: int) -> void:
	var wanted: Vector2i = SIZES[n][1]
	_custom.visible = wanted == Vector2i.ZERO
	if wanted == Vector2i.ZERO:
		wanted = Vector2i(int(_width.value), int(_height.value))
	else:
		_width.set_value_no_signal(wanted.x)
		_height.set_value_no_signal(wanted.y)
	settings.size = wanted
	_describe()
	_ask_preview()


func _pick_background(n: int) -> void:
	_background = n
	_picker.visible = BACKGROUNDS[n][0] == "Colour"
	if not settings.use_backdrop(str(BACKGROUNDS[n][1])):
		settings.backdrop = _picker.color if _picker.visible else Color(1, 1, 1)
		settings.backdrop_gradient = false
	settings.transparent = BACKGROUNDS[n][0] == "None"
	for child: Node in _preview.get_parent().get_children():
		if child.has_meta("checks"):
			(child as CanvasItem).modulate = Color(1, 1, 1, 1.0 if settings.transparent else 0.0)
	_ask_preview()


## What the model stands on (photoreal7): a stage puts its own colour on the
## backdrop, as a colour of its own the person may change; the seamless
## backdrop again gives back the background the person had before it.
func _pick_stage(index: int) -> void:
	var asked: String = str(_stage.get_item_metadata(index))
	if settings.stage.is_empty() and not asked.is_empty():
		_before_stage = [settings.backdrop, settings.backdrop_gradient, settings.transparent]
	settings.use_stage(asked)
	if asked.is_empty() and _before_stage.size() == 3:
		settings.backdrop = _before_stage[0]
		settings.backdrop_gradient = _before_stage[1]
		settings.transparent = _before_stage[2]
		_before_stage = []
	_show_choices()
	_ask_preview()


## The model's motions to choose from, the one chosen kept when it is still
## there; "All, in order" when there are two or more.
func _list_motions() -> void:
	var was: String = chosen_motion()
	_motion.clear()
	var motions: Motions = player.motions() if player != null and world != null else null
	var names: Array = []
	for motion: Motions.Motion in motions.list if motions != null else []:
		names.append(motion.name)
	if names.size() > 1:
		names.append(MotionRender.ALL)
	for name: String in names:
		_motion.add_item(name)
		_motion.set_item_metadata(_motion.item_count - 1, name)
		if name == was:
			_motion.select(_motion.item_count - 1)
	if names.is_empty():
		_motion.add_item("No motions yet: Build, Motions… makes them")
		_motion.set_item_metadata(0, "")
	_motion.disabled = names.is_empty() or is_rendering()
	_animation_button.disabled = names.is_empty() or is_rendering()
	_go.disabled = is_rendering() or (_default == "animation" and names.is_empty())


## The motion Animation draws, by name: MotionRender.ALL for every one in
## order, "" for none.
func chosen_motion() -> String:
	if _motion == null or _motion.selected < 0:
		return ""
	return str(_motion.get_item_metadata(_motion.selected))


## What the choices come to, in words: what each grade does here, what the
## lens is, what the turntable and the animation are.
func _describe() -> void:
	_preset_kept()
	_fit_sections()
	var full: bool = StudioRender.full_renderer()
	match settings.quality:
		RenderSettings.Quality.QUICK:
			_quality_note.text = "The window's own look, at the size you ask for. A moment."
		RenderSettings.Quality.GOOD:
			if full:
				_quality_note.text = ("Light bounced off the backdrop and between the parts, "
					+ "shading in every corner, and a soft shadow that widens with distance.")
			elif GraphicsMode.simpler():
				_quality_note.text = ("Soft shadows and smooth edges, from 8 frames averaged. "
					+ "Light bouncing between the parts needs the full graphics mode.")
			else:
				# What this browser draws, and nothing promised: it named "the
				# desktop app, coming soon" while its downloads were paused
				# (uxaudit5 #2).
				_quality_note.text = "Soft shadows and smooth edges, from 8 frames averaged."
		_:
			_quality_note.text = settings.best_words()
	_look_note.text = ("Glossy plastic with rounded edges, clear parts that bend the light, "
		+ "and a studio's key, fill and rim, as a set's own pictures are."
		if settings.look == "product" else "The plastic and the light as the window draws them.")
	if settings.plastic == "played":
		_plastic_note.text = ("A set played with for years: whites a little yellowed, dust on the tops, "
			+ "each part seated its own way. Drawn so at Best, in the Product look.")
		# Path traced or not (photoreal27): where nothing traces rays, Best's
		# frames draw the same wear (StudioRender._raster_wear).
	else:
		_plastic_note.text = "Straight from the box."
	var fov: float = settings.fov_degrees()
	var kind: String = "wide" if settings.focal_mm < 35.0 else (
		"normal" if settings.focal_mm < 70.0 else "long, flattening")
	_focal_words.text = "%d mm on a full-frame camera: %s, %.0f° tall." % [
		roundi(settings.focal_mm), kind, fov]
	if settings.f_stop <= 0.0:
		_lens_note.text = "Everything sharp."
	elif settings.quality != RenderSettings.Quality.BEST:
		_lens_note.text = "Blur comes with Best, which looks through every part of the lens."
	else:
		_lens_note.text = "At f/%d, sharp %d%% of the way back, and softer either side." % [
			roundi(settings.f_stop), roundi(settings.focus * 100.0)]
	# lineart (APP_UX7 #22): the line looks' words, and what of the grade
	# and the lens they keep.
	_say_line_look()
	var seconds: float = float(settings.frames) / float(settings.fps)
	var kept: String = "a GIF" if _as_gif else "an animated WebP"
	_kept_note.text = ("A GIF plays anywhere a picture goes, chats, forums and mail included: "
		+ "256 colours, at most 640 pixels across, made to fit in 8 MB." if _as_gif
		else "An animated WebP keeps every colour and is small; every browser plays it.")
	_frames_note.text = "%d frames, %.1f s at %d a second, as %s%s." % [
		settings.frames, seconds, settings.fps, kept,
		"" if OS.has_feature("web") else ", the frames, and an MP4 where ffmpeg is installed"]
	var parts: int = world.brick_count() - scenery.size() if world != null else 0
	_building_note.text = ("%s parts as the timeline builds them, step by step, over %d s at %d a "
		+ "second, the camera turning %d° round, as %s%s.") % [Working.comma(parts),
		_build_seconds, settings.fps, roundi(_build_seconds * BuildRender.TURNING), kept,
		"" if OS.has_feature("web") else ", the frames, and an MP4 where ffmpeg is installed"]
	var order: Array = _order_of(chosen_motion())
	if order.is_empty():
		_animation_note.text = "A motion is a named movement of the model's joints: Build, Motions… keeps them."
		return
	var length: float = 0.0
	for motion: Motions.Motion in order:
		length += motion.length()
	_animation_note.text = "%s: %.1f s at %d a second, %s, as %s%s." % [
		chosen_motion(), length, settings.fps,
		"framed on what its parts sweep through" if _on_what_moves else "the camera as the picture is",
		kept, "" if OS.has_feature("web") else ", the frames, and an MP4 where ffmpeg is installed"]


# -- lineart (APP_UX7 #22): the Line art and Comic looks' words --------------


## What a line look (LineArt) is, in the Look row's note; and, since the
## lines and the dots are the picture, that it is drawn in one frame at any
## grade, and sharp through any lens.
func _say_line_look() -> void:
	if not LineArt.drawn_in_lines(settings.look):
		return
	_look_note.text = ("Black lines on white, as you would ink it, the shade in halftone dots: "
		+ "to colour over or print." if settings.look == "lineart" else
		"Bold lines over each part's own colour, flat, with halftone dots where the light leaves it.")
	_quality_note.text = "Drawn in one frame at any quality: the lines and the dots are the picture."
	if settings.f_stop > 0.0:
		_lens_note.text = "Line art and Comic are drawn sharp all through."


## The motions [param name] plays, in order.
func _order_of(name: String) -> Array:
	if player == null or world == null or name.is_empty():
		return []
	var motions: Motions = player.motions()
	if name == MotionRender.ALL:
		return motions.in_order()
	return [motions.named(name)] if motions.named(name) != null else []


# -- the camera from a saved view, and presets (savedviews, APP_UX5 #8) ------------


## The Camera's rows: Render's own views, then the model's saved ones by name
## (SavedViews), the one these settings name chosen.
func _list_views() -> void:
	_view.clear()
	for key: String in StudioRender.VIEWS:
		_view.add_item(str(StudioRender.VIEWS[key][0]))
		_view.set_item_metadata(_view.item_count - 1, key)
	var views: Array = world.saved_views if world != null else []
	if not views.is_empty():
		_view.add_separator("Saved with the model")
	for name: String in SavedViews.names(views):
		_view.add_item("“%s”" % name)
		_view.set_item_metadata(_view.item_count - 1, {"saved": name})
	var wanted: Variant = {"saved": settings.saved_view} if not settings.saved_view.is_empty() \
		else settings.view
	for n: int in _view.item_count:
		# Render's own views are words, the model's a {"saved": name}: two
		# kinds, which == will not compare.
		var meta: Variant = _view.get_item_metadata(n)
		if not _view.is_item_separator(n) and typeof(meta) == typeof(wanted) and meta == wanted:
			_view.select(n)


## Draw from the view saved with the model as [param name], as the window
## looks from it now. Why not, in words, when the model keeps none of that
## name: the camera is then Render's three-quarter view again.
func _use_saved_view(name: String) -> String:
	var views: Array = world.saved_views if world != null else []
	var at: int = SavedViews.index_of(views, name)
	if at >= 0:
		settings.keep_view(views[at], eye)
		return ""
	settings.forget_eye()
	settings.view = "hero"
	return "This model keeps no view called “%s”, so the camera is Three-quarter, like the box." % name


## A picture from the view saved with the model as [param name] (SavedViews),
## as the window draws it, at [param size], kept nowhere: view_model's view=
## (Assistant). Why not, in words, when there is none to draw.
func picture_of_view(name: String, size: Vector2i) -> Variant:
	var views: Array = world.saved_views if world != null else []
	var at: int = SavedViews.index_of(views, name)
	if at < 0:
		return SavedViews.not_kept(views, name)
	if world.brick_count() - scenery.size() <= 0:
		return "There is nothing on the baseplate to look at yet."
	if not StudioRender.possible():
		return ("Looking from a saved view needs something to draw with, and this app is "
			+ "running without a window. Start it in one (godot --path . -- --mcp).")
	if is_rendering():
		return "Render is drawing; ask again once it has finished."
	_make_renderer()
	while renderer.is_busy():
		await get_tree().process_frame
	var chosen := RenderSettings.new()
	chosen.quality = RenderSettings.Quality.QUICK
	chosen.size = size
	# The window's own lens, so the picture is the window's from there.
	chosen.focal_mm = RenderSettings.focal_for(eye.fov, size) if eye != null else 50.0
	chosen.keep_view(views[at], eye)
	return await renderer.render(world, chosen)


## The Preset's rows: none chosen, then each kept, [param chosen] chosen.
func _list_presets(chosen: String = "") -> void:
	_preset.clear()
	_preset.add_item("Your own choices")
	_preset.set_item_metadata(0, "")
	var kept: Dictionary = RenderSettings.presets()
	for name: String in kept:
		Language.keep_name(name)
		_preset.add_item(name)
		_preset.set_item_metadata(_preset.item_count - 1, name)
		if name == chosen:
			_preset.select(_preset.item_count - 1)
	if chosen.is_empty() or not kept.has(chosen):
		_preset.select(0)
		_preset_put = {}
	_preset_remove.disabled = _preset.selected <= 0


func _chosen_preset() -> String:
	return str(_preset.get_item_metadata(_preset.selected)) if _preset.selected >= 0 else ""


## Every choice the preset [param index] keeps, put on these settings and
## shown: the second of the two actions that choose one again.
func _choose_preset(index: int) -> void:
	var name: String = str(_preset.get_item_metadata(index))
	_preset_remove.disabled = name.is_empty()
	if name.is_empty():
		_preset_put = {}
		return
	var kept: Dictionary = RenderSettings.presets()
	if not kept.has(name):
		_list_presets()
		return
	settings.use_preset(kept[name])
	var gone: String = _use_saved_view(settings.saved_view) \
		if not settings.saved_view.is_empty() else ""
	_show_choices()
	_preset_put = settings.preset()
	_describe()
	_ask_preview(0)
	_status.text = "The preset “%s”.%s" % [name, "" if gone.is_empty() else " " + gone]


## A choice changed by hand since the preset was chosen: none is chosen now.
func _preset_kept() -> void:
	if _preset == null or _preset_put.is_empty() or settings.preset() == _preset_put:
		return
	_preset_put = {}
	_preset.select(0)
	_preset_remove.disabled = true


## Save…: the app's one name question (NameQuestion), the chosen preset's
## name first, which it keeps (its choices updated). Another preset's name is
## said taken as it is typed, the next free one offered, and replacing that
## preset is its own answer, Replace it, in the danger role: before, Save
## wrote over a preset of the name typed without a word.
func _ask_preset_name() -> void:
	if _preset_ask != null:
		return
	var chosen: String = _chosen_preset()
	var asking := NameQuestion.new()
	asking.names = PackedStringArray(RenderSettings.presets().keys())
	asking.own = chosen
	asking.taken_words = "A preset is called “%s” already."
	asking.refuse = func(name: String) -> String:
		return (tr("A name is %d letters at most.") % SavedViews.LONGEST) \
			if name.length() > SavedViews.LONGEST else ""
	asking.replace_words = "Replace it"
	# Only the preset of exactly that name: one differing in its letters'
	# case alone is kept apart (RenderSettings keeps each by its name).
	asking.can_replace = func(holder: String, typed: String) -> bool:
		return SavedViews.clean_name(typed) == holder
	_preset_ask = asking
	var named: String = await asking.ask(self, "Save the preset", "What should these choices be called?",
		chosen if not chosen.is_empty() else tr("Preset %d") % (RenderSettings.presets().size() + 1), "Save")
	if _preset_ask == asking:
		_preset_ask = null
	if not named.is_empty():
		save_preset(named)


## These choices kept as the preset [param name], over one of that name, and
## chosen. What was said.
func save_preset(name: String) -> String:
	var called: String = SavedViews.clean_name(name)
	var wrong: String = RenderSettings.save_preset(called, settings)
	if not wrong.is_empty():
		_status.text = wrong.left(1).to_upper() + wrong.substr(1) + "."
		return _status.text
	_list_presets(called)
	_preset_put = settings.preset()
	_status.text = "Kept these choices as the preset “%s”, for any model." % called
	return _status.text


func _remove_preset() -> void:
	var name: String = _chosen_preset()
	if name.is_empty():
		return
	RenderSettings.forget_preset(name)
	_list_presets()
	_status.text = "Forgot the preset “%s”." % name


# -- the Hero (heroshot) -----------------------------------------------------------

## The Hero, Render's one press: every choice set for it on [param backdrop]
## (one of RenderSettings.HERO_BACKDROPS, or the one chosen beside the
## button), shown as the choices below, and the picture drawn. Render's
## lines, as [method _start] gives them.
func hero(backdrop: String = "") -> PackedStringArray:
	if RenderSettings.HERO_BACKDROPS.has(backdrop):
		_hero_backdrop = backdrop
	settings.use_hero(_hero_backdrop)
	_show_hero()
	_show_choices()
	_describe()
	_make_default("picture")
	return await _start("picture")


## A Hero backdrop chosen beside the button: every choice set for the Hero
## on it and the draft drawn; the picture is the press's.
func _pick_hero(backdrop: String) -> void:
	_hero_backdrop = backdrop
	settings.use_hero(backdrop)
	_show_hero()
	_show_choices()
	_describe()
	_ask_preview(0)


func _show_hero() -> void:
	var at: int = RenderSettings.HERO_BACKDROPS.keys().find(_hero_backdrop)
	for n: int in _hero_backdrops.size():
		_hero_backdrops[n].set_pressed_no_signal(n == at)


## Lighting's Your own .hdr…: the picker, and what it reads.
const OWN_PICK := "own_pick"
const OWN_TIP := ("A panorama of your own (a Radiance .hdr, up to 32 MB and 4096 pixels across) "
	+ "to light the model by: read here, and never sent anywhere or kept with the model. "
	+ "Or drop one on Render.")
var _hdr: HdrFile = null


func _own_file() -> HdrFile:
	if _hdr == null:
		_hdr = HdrFile.new()
		add_child(_hdr)
		_hdr.picked.connect(own_light)
		_hdr.failed.connect(func(why: String) -> void:
			# Each begins with the file's own name, as it is written, or a capital.
			_status.text = why + "."
			_show_lighting())
	return _hdr


func _ask_own_light() -> void:
	# The list shows the lighting in use until the file is read.
	_show_lighting()
	_own_file().ask()


## [param place], a person's own panorama read on this device, called
## [param called], the light the model is lit by: listed under its name,
## chosen, and the draft drawn.
func own_light(place: StudioPanorama, called: String) -> void:
	StudioRender.own_light = place
	StudioRender.own_name = called
	var at: int = -1
	for n: int in _light.item_count:
		if str(_light.get_item_metadata(n)) == StudioRender.OWN:
			at = n
	var words: String = tr("%s (yours)") % called.get_basename()
	if at < 0:
		_light.add_item(words)
		at = _light.item_count - 1
		_light.set_item_metadata(at, StudioRender.OWN)
	else:
		_light.set_item_text(at, words)
	_light.set_item_tooltip(at, called)
	settings.lighting = StudioRender.OWN
	_show_lighting()
	_show_lamp()
	_status.text = "Lit by %s, read on this device." % called
	_ask_preview(0)


## The Lighting list on the lighting in use.
func _show_lighting() -> void:
	for n: int in _light.item_count:
		if str(_light.get_item_metadata(n)) == settings.lighting:
			_light.select(n)


## A Hero picture of the model open at [param size], drawn without the
## panel and kept nowhere: Share's card when the model has none
## (SharePanel's Use a Hero picture). null when it could not be drawn: a
## render already under way, nothing built, or another model opened.
func hero_picture(size: Vector2i, backdrop: String = "light") -> Image:
	if world == null or is_rendering() or world.brick_count() - scenery.size() <= 0:
		return null
	_make_renderer()
	if renderer.is_busy():
		renderer.cancel()
		while renderer.is_busy():
			await get_tree().process_frame
	var chosen := RenderSettings.new()
	chosen.use_hero(backdrop)
	chosen.size = size
	var of: int = world.generation()
	_working = "hero"
	var image: Image = await renderer.render(world, chosen)
	_working = ""
	if image == null or world.generation() != of:
		return null
	hero_drawn.emit(image)
	return image


## Every control as these settings have it, as a preset leaves them.
func _show_choices() -> void:
	for n: int in _quality.size():
		_quality[n].set_pressed_no_signal(n == settings.quality)
	var look_at: int = RenderSettings.LOOKS.keys().find(settings.look)
	for n: int in _looks.size():
		_looks[n].set_pressed_no_signal(n == look_at)
	var plastic_at: int = RenderSettings.PLASTICS.keys().find(settings.plastic)
	for n: int in _plastics.size():
		_plastics[n].set_pressed_no_signal(n == plastic_at)
	var size_at: int = SIZES.size() - 1
	for n: int in SIZES.size() - 1:
		if SIZES[n][1] == settings.size:
			size_at = n
	for n: int in _sizes.size():
		_sizes[n].set_pressed_no_signal(n == size_at)
	_custom.visible = size_at == SIZES.size() - 1
	_width.set_value_no_signal(settings.size.x)
	_height.set_value_no_signal(settings.size.y)
	# The backdrop: one of those named, a colour of its own, or none.
	var background: int = 4
	if settings.transparent:
		background = 5
	else:
		for n: int in 4:
			var named: Array = RenderSettings.BACKDROPS[str(BACKGROUNDS[n][1])]
			if settings.backdrop.is_equal_approx(named[0]) \
					and settings.backdrop_gradient == bool(named[1]):
				background = n
				break
	_background = background
	for n: int in _backgrounds.size():
		_backgrounds[n].set_pressed_no_signal(n == background)
	_picker.visible = background == 4
	if background == 4:
		_picker.color = settings.backdrop
	for child: Node in _preview.get_parent().get_children():
		if child.has_meta("checks"):
			(child as CanvasItem).modulate = Color(1, 1, 1, 1.0 if settings.transparent else 0.0)
	_contact.set_pressed_no_signal(settings.contact_shadow)
	for n: int in _stage.item_count:
		if str(_stage.get_item_metadata(n)) == settings.stage:
			_stage.select(n)
	for n: int in _light.item_count:
		if str(_light.get_item_metadata(n)) == settings.lighting:
			_light.select(n)
	_turn.set_value_no_signal(settings.light_turn)
	_show_lamp()
	_list_views()
	_focal.set_value_no_signal(settings.focal_mm)
	var stop_at: int = 0
	for n: int in STOPS.size():
		if absf(float(STOPS[n][1]) - settings.f_stop) \
				< absf(float(STOPS[stop_at][1]) - settings.f_stop):
			stop_at = n
	_stop.select(stop_at)
	_focus.set_value_no_signal(settings.focus)
	var samples_at: int = -1
	for n: int in _samples.item_count:
		if int(_samples.get_item_metadata(n)) == settings.samples:
			samples_at = n
	if samples_at < 0:
		_samples.add_item("%d frames" % settings.samples)
		samples_at = _samples.item_count - 1
		_samples.set_item_metadata(samples_at, settings.samples)
	_samples.select(samples_at)
	var frames_at: int = FRAMES.find(settings.frames)
	for n: int in _frames.size():
		_frames[n].set_pressed_no_signal(n == frames_at)


# -- drawing ---------------------------------------------------------------------


## Draw the draft again, in a moment: choices come in runs (a slider
## dragged), and only the last is worth drawing.
func _ask_preview(after_ms: int = 220) -> void:
	_preset_kept()
	_loop.clear()
	_preview_due = Time.get_ticks_msec() + after_ms


func _draft() -> void:
	if world == null or renderer == null or not visible:
		return
	if world.brick_count() - scenery.size() <= 0:
		_status.text = "There is nothing on the baseplate to render yet."
		return
	_working = "draft"
	var draft: RenderSettings = _draft_settings()
	_drafting = true
	var image: Image = await renderer.render(world, draft)
	_drafting = false
	# Render pressed meanwhile waits for this draft (_start) and is working
	# now: the draft is shown, and the rest is the render's.
	var rendering: bool = is_rendering()
	if not rendering:
		_working = ""
	if image != null and visible:
		_show(image)
		if not rendering and (_status.text.begins_with("Setting up") or _status.text.is_empty()):
			_status.text = "A quick draft. Render draws it properly."
	if not rendering:
		_progress.value = 0.0


## The draft's settings: the render's, Quick, at the preview's size in the
## picture's shape.
func _draft_settings() -> RenderSettings:
	var draft: RenderSettings = settings.copy()
	draft.quality = RenderSettings.Quality.QUICK
	var aspect: float = float(settings.size.x) / float(maxi(settings.size.y, 1))
	var wide: int = PREVIEW.x
	var tall: int = roundi(float(wide) / aspect)
	if tall > PREVIEW.y:
		tall = PREVIEW.y
		wide = roundi(float(tall) * aspect)
	draft.size = Vector2i(maxi(wide, 16), maxi(tall, 16))
	return draft


func _show(image: Image) -> void:
	_shown = image
	_preview.texture = ImageTexture.create_from_image(image)
	_drop_studio_view()


## The studio's own view of the model, shown in the preview the moment Render
## opens, until the draft takes its place (reds17). The draft waits on the
## renderer setting the model up on its own stage, a slice a frame: seconds on
## the corner shop or Orthanc, and all that while the preview was an empty
## card. A viewport of its own on the window's world (as HandFreeze's), drawn
## once from where the draft will look (StudioRender.aim), so the draft lands
## on the same framing: nothing is read back, nothing set up.
var _studio_view: SubViewport = null
var _studio_lens: Camera3D = null


func _show_studio_view() -> void:
	if world == null or renderer == null or eye == null or not eye.is_inside_tree():
		return
	var box: AABB = _model_box()
	if box.size == Vector3.ZERO:
		return
	var draft: RenderSettings = _draft_settings()
	var shot: StudioRender.Shot = renderer.aim(draft, box)
	if _studio_view == null:
		_studio_view = SubViewport.new()
		_studio_view.name = "StudioView"
		_studio_view.world_3d = eye.get_world_3d()
		_studio_view.gui_disable_input = true
		_studio_view.audio_listener_enable_3d = false
		_studio_lens = Camera3D.new()
		_studio_view.add_child(_studio_lens)
		add_child(_studio_view)
		_studio_lens.current = true
	_studio_view.size = draft.size
	_studio_view.msaa_3d = get_viewport().msaa_3d
	_studio_lens.global_transform = Transform3D(shot.basis, shot.origin)
	_studio_lens.fov = shot.fov
	_studio_lens.near = shot.near
	_studio_lens.far = shot.far
	_studio_lens.environment = eye.environment
	_studio_lens.attributes = eye.attributes
	_studio_lens.cull_mask = eye.cull_mask
	# Drawn before the window's frame that shows it, then kept as drawn.
	_studio_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_preview.texture = _studio_view.get_texture()


## The box round what the render stages (StudioRender._stage_model): every
## part but the scenery and the hidden.
func _model_box() -> AABB:
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id) or brick.hidden:
			continue
		var info: PartLibrary.PartInfo = world.library.parts.get(brick.part_id)
		if info == null:
			continue
		var part: AABB = brick.transform * info.bounds
		box = part if first else box.merge(part)
		first = false
	return box


## Whether the preview shows the studio's own view (a check reads it).
func shows_studio_view() -> bool:
	return _studio_view != null and _preview.texture == _studio_view.get_texture()


func _drop_studio_view() -> void:
	if _studio_view == null:
		return
	if shows_studio_view():
		_preview.texture = null
	_studio_view.queue_free()
	_studio_view = null
	_studio_lens = null


## Said when another model was opened while one was rendered: nothing of it
## is kept under the first one's name.
const NOT_RENDERED := "Not rendered: another model was opened."


## While a render of the model [param of] (BrickWorld.generation) is drawn
## ([param watching] true), another opened over it stops it, each frame it is
## still drawing: the renderer cancelled, a building render's steps no longer
## laid out. A turntable of 10030-1 went on through the frames of the model
## opened over it, under 10030-1's name.
func _stop_if_another(of: int, watching: Array[bool]) -> void:
	while watching[0] and is_inside_tree():
		if world.generation() != of:
			renderer.cancel()
			if _planning != null:
				_planning.cancel()
		await get_tree().process_frame


func _start(kind: String, given: RenderSettings = null) -> PackedStringArray:
	if world == null or is_rendering():
		return PackedStringArray()
	if world.brick_count() - scenery.size() <= 0:
		_status.text = "There is nothing on the baseplate to render yet."
		return PackedStringArray()
	if kind == "animation":
		_list_motions()
	if kind == "animation" and _order_of(chosen_motion()).is_empty():
		_status.text = "Keep a motion first: Build, Motions… makes them."
		return PackedStringArray()
	_cancel_asked = false
	if renderer.is_busy() and _working == "draft":
		# The draft being drawn is let finish and shown, not thrown away: the
		# model it is setting up is the render's too (StudioRender._stage_model),
		# and cancelled half set up, the corner shop's render set it up again
		# from nothing, the panel black for the whole of it (uxaudit7 #4).
		# Working from the press: Cancel stops the draft and the render with it.
		_working = kind
		_preview_due = -1
		_set_working(true)
		while renderer.is_busy():
			await get_tree().process_frame
		if _cancel_asked:
			_working = ""
			_set_working(false)
			_status.text = "Cancelled."
			return PackedStringArray()
	elif renderer.is_busy():
		renderer.cancel()
		while renderer.is_busy():
			await get_tree().process_frame
	# Cancelled from outside while the draft stopped: the renderer, not yet
	# busy with this, would not have heard it.
	if _job != null and _job.cancelled:
		if _working == kind:
			_working = ""
			_set_working(false)
		return PackedStringArray()
	_working = kind
	_preview_due = -1
	_loop.clear()
	_loop_fps = settings.fps
	frames_shown = 0
	_set_working(true)
	var started: int = Time.get_ticks_msec()
	var chosen: RenderSettings = given if given != null else settings.copy()
	var output := RenderOutput.new()
	output.folder = folder
	output.gif = bool(_gif_asked) if _gif_asked != null else _as_gif
	# Drawn from the panel, it is looked at before Save keeps it.
	output.holding = not _for_session
	_output = output
	# What the last one drew and was not saved goes: Render again replaces it.
	_output_held = null
	_save_button.visible = false
	_strong(_go, true)
	_again_button.visible = false
	var model: String = str(named.call())
	# The model named (BrickWorld.generation): another opened while it is
	# drawn stops it, and nothing of it is kept under this one's name. An edit
	# is drawn as it comes, the same model.
	var of: int = world.generation()
	_of = of
	var watching: Array[bool] = [true]
	_stop_if_another(of, watching)
	var lines := PackedStringArray()
	if kind == "animation":
		lines = await _animate(chosen, output, model)
	elif kind == "building":
		if given == null:
			chosen.frames = _build_seconds * chosen.fps
		lines = await _building(chosen, output, model)
	elif kind == "picture":
		# The draft stays up until the first frame lands (_on_frame), and is
		# back if none is kept: a cancelled render's last frame is the card's,
		# drawn over by the next draft.
		var before: Texture2D = _preview.texture
		_shown = null
		renderer.shows_frames = not _for_session
		var image: Image = await renderer.render(world, chosen)
		renderer.shows_frames = false
		if image != null and world.generation() != of:
			image = null
		if image == null and _preview.texture is AtlasTexture:
			_preview.texture = before
		if image != null:
			_show_scaled(image)
			# heroshot: the model now has its Hero, which Share's card uses.
			if not chosen.hero_backdrop().is_empty():
				hero_drawn.emit(image)
			if not output.holding:
				_status.text = "Saving…"
			lines.append(await output.keep_picture(image, model))
			# The name it took: the next free one when one was there (mcpreach).
			var took: String = RenderOutput.file_name(model, "_render", "png")
			if not output.paths.is_empty():
				took = output.paths[-1].get_file()
			_last = {"kind": "picture", "width": image.get_width(),
				"height": image.get_height(), "bytes": output.last_bytes,
				"name": took, "output": output, "image": image}
			# Best that was to be path traced in a browser and could not be
			# (photoreal28): the result says it was frames averaged, and why.
			if chosen.quality == RenderSettings.Quality.BEST and chosen.traced \
					and not chosen.transparent and not renderer.traced_last() \
					and OS.has_feature("web") and not PathTracer.why_not().is_empty():
				lines.append(PathTracer.why_not())
				_describe()
			elif renderer.kept_frames:
				# Stopped while the traced picture was still grainier than the
				# frames' (photoreal29): those were kept, and it says so.
				lines.append("Kept the frames averaged: the path-traced picture was still grainier.")
	else:
		output.begin_turntable(model, chosen)
		var looped: Array[ImageTexture] = []
		if _job != null:
			_job.count(0, chosen.frames)
		var done: int = await renderer.turntable(world, chosen,
			func(n: int, image: Image) -> void:
				# A frame drawn after another model was opened is not this one's.
				if world.generation() != of:
					return
				_show_scaled(image)
				looped.append(_preview.texture as ImageTexture)
				if _job != null:
					_job.count(n + 1)
				await output.add_frame(n, image))
		await output.settle()
		if done == chosen.frames and world.generation() == of:
			_putting_together(output)
			lines.append_array(await output.finish_turntable(_making_gif))
			_loop = looped
			_loop_at = 0.0
			_last = {"kind": "turntable", "frames": done, "bytes": output.last_bytes,
				"width": chosen.size.x, "height": chosen.size.y,
				"name": output.base_name() + (".gif" if output.gif else ".webp"),
				"output": output}
	watching[0] = false
	var seconds: float = float(Time.get_ticks_msec() - started) / 1000.0
	_working = ""
	_output = null
	_set_working(false)
	if lines.is_empty() and world.generation() != of:
		_status.text = NOT_RENDERED
		_progress.value = 0.0
		return lines
	if lines.is_empty():
		_status.text = "Cancelled." if not (_status.text.begins_with("Could not")
			or _status.text.begins_with("Nothing to draw")) else _status.text
		_progress.value = 0.0
		return lines
	_progress.value = 1.0
	if output.holding and not output.held.is_empty():
		# Looked at first: Save keeps it, the one primary now; Render again
		# draws it anew with whatever was changed.
		_output_held = output
		var others := PackedStringArray()
		for line: String in lines:
			if not line.begins_with(RenderOutput.READY % ""):
				others.append(line)
		var more: String = " · ".join(others)
		_status.text = "%s. %s.%s" % ["Drawn in %d s" % roundi(seconds),
			"Save keeps it as %s" % output.held_name(),
			"" if more.is_empty() else " " + more + ("" if more.ends_with(".") else ".")]
		_save_button.text = "Download" if OS.has_feature("web") else "Save"
		_save_button.visible = true
		_strong(_save_button, true)
		_strong(_go, false)
		_tell_page()
		return lines
	_status.text = "%s — %.0f s." % [" · ".join(lines), seconds]
	_again_button.visible = true
	_again_button.text = "Download again" if OS.has_feature("web") else "Show in folder"
	return lines


## Animation: the chosen motion, or all in order, played through Grab and
## drawn a frame at a time as [param chosen] says, kept by [param output]
## (MotionRender, as the Motions panel and render_motion draw one). The
## lines to show; none when cancelled or there was nothing to play.
func _animate(chosen: RenderSettings, output: RenderOutput, model: String) -> PackedStringArray:
	var name: String = chosen_motion()
	var order: Array = _order_of(name)
	var drawn: MotionRender = MotionRender.frames_of(player, order, false, chosen.fps)
	if drawn.poses.is_empty():
		_status.text = "Nothing to draw: %s" % "; ".join(drawn.lines)
		return PackedStringArray()
	chosen.frames = drawn.poses.size()
	chosen.on_what_moves = _on_what_moves
	output.begin_animation(model, "all in order" if name == MotionRender.ALL else name, chosen)
	var looped: Array[ImageTexture] = []
	if _job != null:
		_job.count(0, chosen.frames)
	var done: int = await MotionRender.draw(renderer, world, chosen, drawn.poses,
		func(_n: int) -> float: return 0.0, output,
		func(n: int, image: Image) -> void:
			_show_scaled(image)
			looped.append(_preview.texture as ImageTexture)
			if _job != null:
				_job.count(n + 1), drawn.cameras)
	if done < chosen.frames or world.generation() != _of:
		return PackedStringArray()
	_putting_together(output)
	var lines: PackedStringArray = await output.finish_turntable(_making_gif)
	_loop = looped
	_loop_at = 0.0
	_last = {"kind": "animation", "frames": done, "bytes": output.last_bytes,
		"width": chosen.size.x, "height": chosen.size.y, "motion": name,
		"name": output.base_name() + (".gif" if output.gif else ".webp"), "output": output}
	return lines


## Building: the timeline's steps worked out (BuildRender), then drawn a
## frame at a time as [param chosen] says, its frames' count the length,
## kept by [param output]. The lines to show; none when cancelled.
func _building(chosen: RenderSettings, output: RenderOutput, model: String) -> PackedStringArray:
	_status.text = "Laying out the steps…"
	var planning: Working.Job = _job if _job != null else Working.Job.new()
	_planning = planning
	planning.can_cancel = true
	planning.say(_status.text)
	var built: BuildRender = await BuildRender.planned(world, library, scenery, planning)
	_planning = null
	if built == null:
		return PackedStringArray()
	built.lay_out(float(chosen.frames) / float(maxi(chosen.fps, 1)), chosen.fps,
		BuildRender.height_of(world, library, built.order))
	chosen.frames = built.frames
	# The contact shadow is the finished model's: under a model half built
	# it is the shadow of what is not there yet.
	chosen.contact_shadow = false
	output.begin_turntable(model, chosen, "_building")
	var looped: Array[ImageTexture] = []
	var every: int = ceili(float(built.frames) / float(LOOP_MOST))
	if _job != null:
		_job.say("Rendering the building")
		_job.count(0, built.frames)
	var done: int = await built.draw(renderer, world, chosen, output,
		func(n: int, image: Image) -> void:
			_show_scaled(image)
			if n % every == 0 or n == built.frames - 1:
				var small: Image = image.duplicate() as Image
				small.resize(PREVIEW.x, maxi(roundi(float(PREVIEW.x) * image.get_height() / image.get_width()), 1),
					Image.INTERPOLATE_BILINEAR)
				looped.append(ImageTexture.create_from_image(small))
			if _job != null:
				_job.count(n + 1))
	if done < built.frames or world.generation() != _of:
		return PackedStringArray()
	_putting_together(output)
	var lines: PackedStringArray = [built.said(chosen.fps)]
	lines.append_array(await output.finish_turntable(_making_gif))
	_loop = looped
	_loop_at = 0.0
	_loop_fps = LOOP_FPS
	_last = {"kind": "building", "frames": done, "bytes": output.last_bytes,
		"width": chosen.size.x, "height": chosen.size.y, "parts": built.order.size(),
		"steps": built.steps, "name": output.base_name() + (".gif" if output.gif else ".webp"),
		"output": output,
		"build": built}
	return lines


## The frames drawn, said so while they are put together (as a GIF, a
## frame at a time: [method _making_gif]).
func _putting_together(output: RenderOutput) -> void:
	_status.text = "Making the GIF…" if output.gif else "Putting the frames together…"
	if _job != null:
		_job.say(_status.text)
		_job.count(0, 0)


## How the GIF is coming on, "frame N of M", said as a render's progress is.
func _making_gif(words: String) -> void:
	_status.text = "Making the GIF: %s…" % words
	if _job != null:
		_job.say(_status.text)


## A picture far bigger than the panel, shrunk to it: an 8-megapixel
## texture for a 600-pixel panel is memory and an upload for nothing.
func _show_scaled(image: Image) -> void:
	var copy: Image = image
	if image.get_width() > PREVIEW.x * 2:
		copy = image.duplicate() as Image
		var scale: float = float(PREVIEW.x * 2) / float(image.get_width())
		copy.resize(PREVIEW.x * 2, maxi(roundi(float(image.get_height()) * scale), 1),
			Image.INTERPOLATE_BILINEAR)
	_show(copy)


func _set_working(on: bool) -> void:
	_picture_button.disabled = on
	_turntable_button.disabled = on
	_building_button.disabled = on
	_cancel_button.visible = on
	_finish_button.visible = on and _working == "picture" and settings.traced_here()
	_finish_button.disabled = false
	_again_button.visible = false if on else _again_button.visible
	for button: Button in _quality + _sizes + _backgrounds + _frames + _cameras + _lengths + _kept_as \
			+ _hero_backdrops + [_hero_button]:
		button.disabled = on
	_list_motions()


## Cancel was pressed: a render waiting on the draft before it starts
## ([method _start]) does not start.
var _cancel_asked: bool = false


func _cancel() -> void:
	_cancel_asked = true
	if _planning != null:
		_planning.cancelled = true
		_status.text = "Cancelling…"
	if renderer != null and renderer.is_busy():
		renderer.cancel()
		_status.text = "Cancelling…"


## The path-traced picture kept as clean as it is now.
func _finish() -> void:
	if renderer != null and renderer.can_finish():
		renderer.finish_now()
		_finish_button.disabled = true


func _again() -> void:
	if _last.is_empty():
		return
	var output: RenderOutput = _last.get("output")
	if OS.has_feature("web"):
		if _last["kind"] == "picture":
			_status.text = await output.keep_picture(_last["image"], str(named.call()))
		else:
			_status.text = "The %s was downloaded as %s." % [_last["kind"], _last["name"]]
		return
	if output != null and not output.paths.is_empty():
		Outside.show_in_folder(output.paths[output.paths.size() - 1])


func _on_progress(fraction: float, words: String) -> void:
	if not is_rendering():
		if words.begins_with("Setting up"):
			_status.text = words
		return
	_fraction = fraction
	_words = words
	_progress.value = fraction
	# A picture from outside is counted on the bar in per cent; a turntable
	# in frames, as each is kept (_start).
	if _job != null and _working == "picture":
		_job.percent = true
		_job.count(roundi(fraction * 100.0), 100)
	_meter.share(fraction, words)


## A frame of the picture drawn: the picture as it stands shown at once, on
## the card (StudioRender.frame_landed), so what is being made is in sight
## from its first frame rather than a black or grey box until its last
## (uxaudit7 #4). The finished picture takes its place (_show_scaled).
func _on_frame(shown: Texture2D, n: int, _of: int) -> void:
	if _working != "picture" or not visible:
		return
	_preview.texture = shown
	frames_shown = n


## How many frames of the picture being drawn have been shown as they landed
## ([method _on_frame]), for a check.
var frames_shown: int = 0


## A finished piece of a picture drawn in pieces, shown as it comes, on a
## card of the pieces' own. Not a piece of the draft: Render pressed while the
## draft was drawn took the draft's one piece for the picture's and blitted it
## into the last picture shown, an RGB image (StudioRender keeps an opaque
## picture in RGB8), so a browser logged "format != p_src->format" at Good and
## Best (reds13); had the formats agreed, a small draft would have shown in
## its corner.
func _on_piece(piece: Image, at: Vector2i) -> void:
	if _working != "picture" or _drafting or (piece.get_width() >= settings.size.x
			and piece.get_height() >= settings.size.y):
		return
	var scale: float = float(PREVIEW.x * 2) / float(maxi(settings.size.x, 1))
	if _shown == null or _shown.get_width() != PREVIEW.x * 2 \
			or _shown.get_format() != Image.FORMAT_RGBA8:
		_shown = Image.create(PREVIEW.x * 2, maxi(roundi(float(settings.size.y) * scale), 1),
			false, Image.FORMAT_RGBA8)
	var small: Image = piece.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	small.resize(maxi(roundi(float(piece.get_width()) * scale), 1),
		maxi(roundi(float(piece.get_height()) * scale), 1), Image.INTERPOLATE_BILINEAR)
	_shown.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()),
		Vector2i(roundi(float(at.x) * scale), roundi(float(at.y) * scale)))
	_preview.texture = ImageTexture.create_from_image(_shown)


# -- for a browser test ------------------------------------------------------------


## Where each control is, for a browser test to press it as a person does.
## Whether the renderer has been made ready ahead of time
## (StudioRender.warm_up, see [method _warm_when_idle]), for the page
## (tools/web/render_open_check.mjs): Render pressed before it, its first
## open draws the sweep and the contact shadow alone in its own frames.
func renderer_ready() -> bool:
	return renderer != null and renderer.warmed_up


func controls_by_name() -> Dictionary:
	var named_controls: Dictionary = {}
	for n: int in _quality.size():
		named_controls["render_" + _quality[n].text.to_lower()] = _quality[n]
	for n: int in _sizes.size():
		named_controls["render_size_" + _sizes[n].text.to_lower()] = _sizes[n]
	# Custom's own width and height (photoreal28: a browser check draws Best
	# small, where a software renderer traces it).
	named_controls["render_width"] = _width.get_line_edit()
	named_controls["render_height"] = _height.get_line_edit()
	for n: int in _backgrounds.size():
		named_controls["render_bg_" + str(BACKGROUNDS[n][0]).to_lower()] = _backgrounds[n]
	for n: int in _looks.size():
		named_controls["render_look_" + str(RenderSettings.LOOKS.keys()[n])] = _looks[n]
	for n: int in _plastics.size():
		named_controls["render_plastic_" + str(RenderSettings.PLASTICS.keys()[n])] = _plastics[n]
	for n: int in _frames.size():
		named_controls["render_frames_" + _frames[n].text] = _frames[n]
	for n: int in _lengths.size():
		named_controls["render_length_%d" % BuildRender.LENGTHS[n]] = _lengths[n]
	# What to make, chosen in the foot, and the one Render that makes it
	# (uxfixE): a check chooses render_kind_turntable, then presses render_go.
	for n: int in KINDS.size():
		named_controls["render_kind_" + KINDS[n]] = [_picture_button, _turntable_button,
			_animation_button, _building_button][n]
	named_controls["render_go"] = _go
	# Save, once a render is drawn and looked at (uxaudit5 #2); the head's
	# Queue tab, and the saved views' rows in it.
	named_controls["render_save"] = _save_button
	named_controls["render_queue_tab"] = _queue_button
	if _views_rows != null and _queue_shown:
		for name: String in _view_buttons:
			var buttons: Array = _view_buttons[name]
			if is_instance_valid(buttons[0]) and is_instance_valid(buttons[1]):
				named_controls["render_view_look_" + name] = buttons[0]
				named_controls["render_view_queue_" + name] = buttons[1]
	# video2.
	named_controls["render_kept_webp"] = _kept_as[0]
	named_controls["render_kept_gif"] = _kept_as[1]
	named_controls["render_camera_seen"] = _cameras[0]
	named_controls["render_camera_moves"] = _cameras[1]
	named_controls["render_motion"] = _motion
	named_controls["render_cancel"] = _cancel_button
	named_controls["render_finish"] = _finish_button
	named_controls["render_again"] = _again_button
	# Its close is its dialog's x (BwPanel), by the name a check pressed it by.
	var held: BwPanel = BwPanel.of(self)
	if held != null:
		named_controls["render_close"] = held.dialog.close_button()
	named_controls["render_light"] = _light
	named_controls["render_stage"] = _stage
	named_controls["render_view"] = _view
	named_controls["render_preset"] = _preset
	# heroshot: the Hero's press and its backdrops.
	named_controls["render_hero"] = _hero_button
	for n: int in _hero_backdrops.size():
		named_controls["render_hero_" + str(RenderSettings.HERO_BACKDROPS.keys()[n])] = _hero_backdrops[n]
	named_controls["render_preset_save"] = _preset_save
	named_controls["render_preset_remove"] = _preset_remove
	named_controls["render_choices"] = _choices
	# Where the picture is shown as it draws, for a check that reads it off
	# the page as a person sees it (uxaudit9 #4).
	named_controls["render_preview"] = _preview
	# lights (APP_UX5 #7).
	named_controls["render_lamp"] = _lamp
	named_controls["render_lamp_colour"] = _lamp_colour
	named_controls["render_lamp_remove"] = _lamp_remove
	named_controls["render_lamp_strength"] = _lamp_strength
	named_controls["render_lamp_cone"] = _lamp_cone
	named_controls["render_lamp_size"] = _lamp_size
	named_controls["render_lamp_shadows"] = _lamp_shadows
	named_controls["render_lamp_from_eye"] = _lamp_from_eye
	named_controls["render_lamp_over"] = _lamp_over
	for n: int in SceneLights.KINDS.size():
		named_controls["render_lamp_add_" + SceneLights.KINDS[n]] = _lamp_adds[n]
	return named_controls


## What the render is doing, for a browser test to wait on:
## window.brickworksRender. Web builds only, when it changes.
func _tell_page() -> void:
	if not OS.has_feature("web"):
		return
	var state: Dictionary = {"open": visible, "working": _working,
		"fraction": snappedf(_fraction, 0.01), "words": _words,
		"status": _status.text, "held": _output_held != null}
	if renderer != null:
		state["worst_frame_ms"] = roundi(renderer.worst_frame_ms)
		state["worst_step"] = renderer.worst_step
		# Path traced or not, and its samples so far (photoreal28).
		state["traced"] = renderer.traced_last()
		state["samples"] = renderer.samples_traced() if renderer.is_busy() else renderer.last_samples
		state["finish"] = _finish_button.visible and not _finish_button.disabled
		# Never worse (photoreal29): the frames' picture kept, and the traced
		# picture's grain as last measured.
		state["kept_frames"] = renderer.kept_frames
		state["noise"] = renderer.last_noise
		# Frames averaged lifted to the backdrop's colour, and how light it
		# came out before (uxaudit8 #6: the Hero's paper finished grey).
		state["lift"] = snappedf(renderer.last_lift, 0.001)
		state["backdrop_seen"] = snappedf(renderer.last_backdrop_seen, 0.001)
		# And the lift its frames were shown at as they landed (uxaudit9 #4).
		state["shown_lift"] = snappedf(renderer.last_shown_lift, 0.001)
		state["frames_shown"] = frames_shown
	# What the preview shows: the studio's own view while the model is set up,
	# a picture drawn (the draft or a render's), or nothing (reds17).
	state["preview"] = "view" if shows_studio_view() \
		else "" if _preview.texture == null else "drawn"
	for key: String in ["kind", "width", "height", "bytes", "name", "frames", "motion", "parts", "steps"]:
		if _last.has(key):
			state[key] = _last[key]
	var said: String = JSON.stringify(state)
	if said == _told_page:
		return
	_told_page = said
	JavaScriptBridge.eval("window.brickworksRender = %s" % said, true)


# -- the model's own lights (lights, APP_UX5 #7) ---------------------------------

## What Render's Lights in the model changes the model through, main's: a
## change to be kept (ModelStore.touch, which the autosave and the title's
## dot hear), whether the model may be changed now (not one shared to look
## at), and the box a new light is set over: the selection's, or what is
## built when nothing is selected.
var lights_changed: Callable = func() -> void: pass
var may_change: Callable = func() -> bool: return true
var chosen_box: Callable = func() -> AABB: return AABB()
var _lamp: OptionButton
var _lamp_colour: ColorPickerButton
var _lamp_remove: Button
var _lamp_rows: VBoxContainer
var _lamp_strength: HSlider
var _lamp_cone: HSlider
var _lamp_size: HSlider
var _lamp_shadows: CheckBox
var _lamp_from_eye: Button
var _lamp_over: Button
var _lamp_adds: Array[Button] = []
var _lamp_note: Label
## The model's lights as Which last listed them: the very array, so a change
## made to them elsewhere is seen (is_same) before a change here lands on
## whichever light now has the number shown.
var _listed: Array = []
## Each Add button's own tip, said again once it may add (above, why not).
var _lamp_tips: PackedStringArray = []


## Lights in the model: which light, its colour and Remove; its strength,
## a spot's cone and a bulb's or a panel's size; its shadows, and where it
## is: from where the window looks, or hung over the selection; and Add, a
## light of each kind set over the selection as a photographer first sets
## one (SceneLights.made). Every change is the model's, kept with it.
func _build_lamps(into: Control) -> void:
	_heading(into, "Lights in the model")
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	into.add_child(row)
	_lamp = OptionButton.new()
	_lamp.add_theme_font_size_override("font_size", 12)
	_lamp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lamp.tooltip_text = "Which of the model's lights to change"
	# Its rows are numbered words made here, each through tr().
	_lamp.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_lamp.item_selected.connect(func(_index: int) -> void: _show_lamp())
	row.add_child(_lamp)
	_lamp_colour = ColorPickerButton.new()
	_lamp_colour.edit_alpha = false
	_lamp_colour.custom_minimum_size = Vector2(36, BwTokens.CONTROL_SMALL)
	_lamp_colour.tooltip_text = "The light's colour"
	_lamp_colour.color_changed.connect(func(colour: Color) -> void:
		_change_lamp({"colour": "#" + colour.to_html(false)}))
	row.add_child(_lamp_colour)
	_lamp_remove = _button(row, "Remove", _remove_lamp, "Take this light out of the model")
	_lamp_rows = VBoxContainer.new()
	_lamp_rows.theme_type_variation = &"ButtonStack"
	into.add_child(_lamp_rows)
	_lamp_strength = _slider(_lamp_rows, "Strength", 0.05, SceneLights.STRONGEST, 1.0, 0.01,
		func(value: float) -> void: _change_lamp({"strength": snappedf(value, 0.01)}))
	# Each step along it the same share brighter, from a glimmer to fifty
	# times the window's key.
	_lamp_strength.exp_edit = true
	_lamp_cone = _slider(_lamp_rows, "Cone", SceneLights.NARROWEST, SceneLights.WIDEST, 40.0, 1.0,
		func(value: float) -> void: _change_lamp({"cone": value}))
	_lamp_size = _slider(_lamp_rows, "Size", 1.0, 2000.0, 4.0, 1.0,
		func(value: float) -> void: _change_lamp({"size": value}))
	_lamp_size.exp_edit = true
	var placing := HBoxContainer.new()
	placing.theme_type_variation = &"ButtonRow"
	_lamp_rows.add_child(placing)
	_lamp_shadows = CheckBox.new()
	_lamp_shadows.text = "Shadows"
	_lamp_shadows.add_theme_font_size_override("font_size", 12)
	_lamp_shadows.tooltip_text = "Whether what this light lights casts a shadow"
	_lamp_shadows.toggled.connect(func(on: bool) -> void: _change_lamp({"shadows": on}))
	placing.add_child(_lamp_shadows)
	_lamp_from_eye = _button(placing, "From where I look", _lamp_to_eye,
		"Put the light where the window's camera is, shining the way it looks")
	_lamp_over = _button(placing, "Over the selection", _lamp_to_selection,
		"Hang the light over the selected parts, or over the model, shining down on them")
	var adding := HBoxContainer.new()
	adding.theme_type_variation = &"FieldColumn"
	into.add_child(adding)
	var add_words := Label.new()
	add_words.text = "Add"
	add_words.add_theme_font_size_override("font_size", 12)
	adding.add_child(add_words)
	var tips: Dictionary = {
		"point": "A bulb over the selection, lighting every way",
		"spot": "A spot over the selection, its cone just taking it in",
		"directional": "A sun from the way the window looks, the same light everywhere",
		"area": "A panel of light over the selection, its shadows soft",
	}
	for kind: String in SceneLights.KINDS:
		var add: Button = _button(adding, SceneLights.kind_words(kind),
			func() -> void: _add_lamp(kind), str(tips[kind]))
		add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lamp_adds.append(add)
		_lamp_tips.append(str(tips[kind]))
	_lamp_note = _note(into)


## The model's lights in Which, numbered, [param chosen] chosen, and the
## rest of Lights in the model shown for it.
func _list_lamps(chosen: int) -> void:
	if _lamp == null:
		return
	var lights: Array = world.scene_lights if world != null else []
	_listed = lights
	_lamp.clear()
	for n: int in lights.size():
		_lamp.add_item("%d. %s" % [n + 1, tr(SceneLights.kind_words(str(lights[n]["kind"])))])
	if lights.is_empty():
		_lamp.add_item(tr("No lights yet"))
		_lamp.set_item_disabled(0, true)
	_lamp.select(clampi(chosen, 0, maxi(lights.size() - 1, 0)))
	_show_lamp()


## Which light Lights in the model is changing, from 0, or -1 for none: -1
## too when the model's lights changed elsewhere since they were listed,
## listed again then, so a change lands only on the light shown. Up to
## 2026-11-07 a light taken out over MCP left Which on its number, and the
## next drag changed the light after it (lreview).
func _lamp_at() -> int:
	var lights: Array = world.scene_lights if world != null else []
	if _lamp == null or lights.is_empty():
		return -1
	if not is_same(lights, _listed):
		_relist_lamps()
		return -1
	return clampi(_lamp.selected, 0, lights.size() - 1)


## Which listed again from the model's lights, the light shown before still
## chosen where it is still one of them, else the first.
func _relist_lamps() -> void:
	var shown: int = clampi(_lamp.selected, 0, maxi(_listed.size() - 1, 0))
	var chosen: int = 0
	if shown < _listed.size():
		var lights: Array = world.scene_lights
		for n: int in lights.size():
			if SceneLights.same([lights[n]], [_listed[shown]]):
				chosen = n
				break
	_list_lamps(chosen)


## The chosen light's colour, strength, cone and size shown, each only for
## a kind that has it; nothing to change while the model is one shared to
## look at, and nothing past the most a model keeps to add.
func _show_lamp() -> void:
	if _lamp == null:
		return
	var lights: Array = world.scene_lights if world != null else []
	var at: int = _lamp_at()
	var allowed: bool = bool(may_change.call())
	var light: Dictionary = lights[at] if at >= 0 else {}
	var kind: String = str(light.get("kind", ""))
	_lamp.disabled = at < 0
	_lamp_colour.visible = at >= 0
	_lamp_remove.visible = at >= 0
	_lamp_rows.visible = at >= 0
	_lamp_cone.get_parent().visible = kind == "spot"
	_lamp_size.get_parent().visible = kind in ["point", "spot", "area"]
	for control: BaseButton in [_lamp_remove, _lamp_shadows, _lamp_from_eye, _lamp_over]:
		control.disabled = not allowed
	_lamp_colour.disabled = not allowed
	for slider: HSlider in [_lamp_strength, _lamp_cone, _lamp_size]:
		slider.editable = allowed
	for n: int in _lamp_adds.size():
		var add: Button = _lamp_adds[n]
		var why: String = SceneLights.joins(lights, {"kind": SceneLights.KINDS[n]})
		add.disabled = not allowed or not why.is_empty()
		add.tooltip_text = _lamp_tips[n] if why.is_empty() else "Not now: " + why
	if at >= 0:
		_lamp_colour.color = SceneLights.colour_of(light)
		_lamp_strength.set_value_no_signal(float(light.get("strength", 1.0)))
		_lamp_cone.set_value_no_signal(float(light.get("cone", 40.0)))
		_lamp_size.set_value_no_signal(maxf(float(light.get("size", 4.0)), 1.0))
		_lamp_shadows.set_pressed_no_signal(bool(light.get("shadows", true)))
	if not allowed:
		_lamp_note.text = "This model is shared to look at: its lights are drawn, not changed."
	elif lights.is_empty():
		_lamp_note.text = ("Lights the model keeps, drawn in every quality: Add sets one over "
			+ "the selection, or over the model when nothing is selected.")
	elif lights.size() >= SceneLights.MOST:
		_lamp_note.text = "A model keeps at most %d lights." % SceneLights.MOST
	elif not SceneLights.joins(lights, {"kind": "directional"}).is_empty():
		_lamp_note.text = "A model keeps at most %d suns." % SceneLights.SUNS
	elif settings.lighting == "dark":
		_lamp_note.text = "In the Dark light these are all there is, with the plastics that glow."
	else:
		_lamp_note.text = ("Over the studio's light. Dark, in Light, puts the studio out and "
			+ "lights the plastics that glow.")


## [param fields] changed in the chosen light, each checked as a file's
## line is (SceneLights.typed), and kept with the model.
func _change_lamp(fields: Dictionary) -> void:
	var at: int = _lamp_at()
	if at < 0 or not bool(may_change.call()):
		return
	var lights: Array = world.scene_lights.duplicate()
	var light: Dictionary = (lights[at] as Dictionary).duplicate()
	light.merge(fields, true)
	var checked: Dictionary = SceneLights.typed(light)
	if checked.is_empty() or SceneLights.same([checked], [lights[at]]):
		return
	lights[at] = checked
	_keep_lamps(lights, at)


## [param lights] as the model's, [param chosen] chosen: a new array each
## time, as the saved views are, since the autosave may be reading the one
## before.
func _keep_lamps(lights: Array, chosen: int) -> void:
	world.scene_lights = lights
	lights_changed.call()
	_list_lamps(chosen)
	_ask_preview()


func _add_lamp(kind: String) -> void:
	if world == null or not bool(may_change.call()):
		return
	var why: String = SceneLights.joins(world.scene_lights, {"kind": kind})
	if not why.is_empty():
		_status.text = "Not added: %s." % why
		return
	var box: AABB = chosen_box.call()
	if box.size.length() <= 0.0:
		box = world.model_bounds()
	var way: Vector3 = box.get_center() - eye.global_position if eye != null \
		else Vector3(-0.5, -0.6, -0.6)
	var light: Dictionary = SceneLights.made(kind, box, way)
	if light.is_empty():
		return
	var lights: Array = world.scene_lights.duplicate()
	lights.append(light)
	_keep_lamps(lights, lights.size() - 1)
	_status.text = "Added a light: the model keeps it, and every render draws it."


func _remove_lamp() -> void:
	var at: int = _lamp_at()
	if at < 0 or not bool(may_change.call()):
		return
	var lights: Array = world.scene_lights.duplicate()
	lights.remove_at(at)
	_keep_lamps(lights, at - 1 if at > 0 else 0)


func _lamp_to_eye() -> void:
	var at: int = _lamp_at()
	if at < 0 or eye == null or not bool(may_change.call()):
		return
	var lights: Array = world.scene_lights.duplicate()
	lights[at] = SceneLights.from_eye(lights[at], eye.global_transform)
	_keep_lamps(lights, at)


func _lamp_to_selection() -> void:
	var at: int = _lamp_at()
	if at < 0 or not bool(may_change.call()):
		return
	var box: AABB = chosen_box.call()
	if box.size.length() <= 0.0:
		box = world.model_bounds()
	var lights: Array = world.scene_lights.duplicate()
	lights[at] = SceneLights.over(lights[at], box)
	_keep_lamps(lights, at)
