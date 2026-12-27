## The app's features that its first screen does not need, reached by name
## and loaded the first time something asks for one.
##
## Loading a script compiles every script it names, and theirs, before it
## runs a line (GDScriptCache::finish_compiling). main.gd named 147 classes
## and nearly all of the app's 310 scripts named each other in one cycle,
## so a first visit to the web app compiled all of them, 19.8 MB of tokens,
## before it drew anything: 3.6 s of a warm start's 8.2 on the box, and
## most of a cold start's "scripts" (webstart, 2026-10-30). The assistant
## alone was a quarter of it.
##
## So the first screen's code (main.gd and what it names) never names a
## class in [constant PATHS]: it asks for one here, by that class's name,
## and gets the script, made the first time. A class here may name any
## other, and the core's classes freely; it is only the core naming one of
## these that would bring the compile back, and tests/test_later.py fails
## when it does.
##
## Typed code keeps its types where the core can give one: a variable that
## holds a dialog is a Window, a panel a Control, a helper a RefCounted.
## What a feature does beyond its base is called by name, so a call
## that is misspelled is found when it runs, not when it compiles: the
## probes that drive each feature are what keep those honest.
class_name Later
extends RefCounted

## Each class reached here, by its class_name, and its script.
const PATHS: Dictionary[StringName, String] = {
	# The assistant and what designs with it.
	&"Assistant": "res://src/ai/assistant.gd",
	&"BestOfTwo": "res://src/ai/best_of_two.gd",
	&"DesignerLoop": "res://src/ai/designer_loop.gd",
	&"ModelShot": "res://src/ai/model_shot.gd",
	&"SelectionScope": "res://src/ai/selection_scope.gd",
	&"Sketches": "res://src/ai/sketches.gd",
	&"Style": "res://src/ai/style.gd",
	&"Techniques": "res://src/ai/techniques.gd",
	# Its panel, Claude connected to the tab, and the MCP tools both answer.
	&"ChatPanel": "res://src/ui/chat_panel.gd",
	&"ClaudeConnector": "res://src/net/claude_connector.gd",
	&"CommandSocket": "res://src/net/command_socket.gd",
	&"ViewerTools": "res://src/net/viewer_tools.gd",
	# The panels and dialogs over the model and in its columns.
	&"BrickifyDialog": "res://src/ui/brickify_dialog.gd",
	&"ControlsDialog": "res://src/ui/controls_dialog.gd",
	&"ElementDialog": "res://src/ui/element_dialog.gd",
	&"HiddenColoursPanel": "res://src/ui/hidden_colours_panel.gd",
	&"InventoryPanel": "res://src/ui/inventory_panel.gd",
	&"MinifigDialog": "res://src/ui/minifig_dialog.gd",
	&"MosaicDialog": "res://src/ui/mosaic_dialog.gd",
	&"PageEditor": "res://src/ui/page_editor.gd",
	&"PageSetupDialog": "res://src/ui/page_setup_dialog.gd",
	&"PhoneShell": "res://src/ui/phone_shell.gd",
	# The parts browser, made when the studio mounts it (Main.parts_dock).
	&"PartsDock": "res://src/ui/parts_dock.gd",
	&"HistoryTimeline": "res://src/ui/history_timeline.gd",
	# Simple's controls over the model, made the first time the studio
	# goes into Simple (Main.use_controls).
	&"SimpleLayer": "res://src/ui/simple_layer.gd",
	&"PinsPanel": "res://src/ui/pins_panel.gd",
	&"PosePanel": "res://src/ui/pose_panel.gd",
	&"PrintStudio": "res://src/prints/print_studio.gd",
	&"RenderDialog": "res://src/ui/render_dialog.gd",
	&"SavedModelsDialog": "res://src/ui/saved_models_dialog.gd",
	&"OpenDialog": "res://src/ui/open_dialog.gd",
	&"SharePanel": "res://src/ui/share_panel.gd",
	&"ShareView": "res://src/ui/share_view.gd",
	# partpins: comments on a part of a shared model, made when an answer
	# says there are some (Main._part_pins_now): where each is, the dots,
	# the viewer's menu on a part, the studio's notice and list.
	&"PartPins": "res://src/ui/part_pins.gd",
	&"PartPinsPanel": "res://src/ui/part_pins_panel.gd",
	# The studio's first screen for somebody signed in (studiostart).
	&"StudioStart": "res://src/ui/studio_start.gd",
	# A first visit's welcome: three doors, building first (firstbuild4).
	&"FirstWelcome": "res://src/ui/first_welcome.gd",
	# Its × or a blank plate: a brick in hand and one card (funnel).
	&"FirstPart": "res://src/ui/first_part.gd",
	# A person's unnamed build kept by a name at a pause (loop1).
	&"KeepByName": "res://src/ui/keep_by_name.gd",
	# Its one ask to keep that build with an account, once it is real work
	# (guestask).
	&"KeepAsk": "res://src/ui/keep_ask.gd",
	&"PinPlace": "res://src/net/pin_place.gd",
	# The month's challenge in the studio: its line over the model and its
	# rules ticked on it.
	&"ChallengeLine": "res://src/ui/challenge_line.gd",
	&"ChallengeRules": "res://src/net/challenge_rules.gd",
	&"SimulatePanel": "res://src/ui/simulate_panel.gd",
	&"TogetherDialog": "res://src/ui/together_dialog.gd",
	# What they make: Brick Art, figures, motions played, the booklet.
	&"BookletMaker": "res://src/render/booklet_maker.gd",
	&"BookletHtml": "res://src/render/booklet_html.gd",
	&"BookletOut": "res://src/net/booklet_out.gd",
	&"BookletPdf": "res://src/render/booklet_pdf.gd",
	&"BookletPng": "res://src/render/booklet_png.gd",
	&"BookletRead": "res://src/render/booklet_read.gd",
	&"FigureTool": "res://src/minifig/figure_tool.gd",
	&"HeldSteps": "res://src/assembly/held_steps.gd",
	&"MosaicArt": "res://src/assembly/mosaic_art.gd",
	&"MotionPlayer": "res://src/assembly/motion_player.gd",
	&"Tested": "res://src/assembly/tested.gd",
	# The leaves, each its own menu or tool: sections, the Move and Rotate
	# tools' handles, Split and Merge, the library and the collection, Build
	# together, the desktop's updater and Export (leaves, 2026-11-05).
	&"Sections": "res://src/assembly/sections.gd",
	&"SectionsUi": "res://src/ui/sections_ui.gd",
	&"Handles": "res://src/ui/handles.gd",
	&"SplitMerge": "res://src/assembly/split_merge.gd",
	&"LibraryDialog": "res://src/ui/library_dialog.gd",
	&"GalleryTool": "res://src/net/gallery_tool.gd",
	&"CollectionDialog": "res://src/ui/collection_dialog.gd",
	&"Together": "res://src/net/together.gd",
	# A build party: several phones build one shared model (buildparty).
	&"BuildParty": "res://src/net/build_party.gd",
	&"Updater": "res://src/net/updater.gd",
	&"Updates": "res://src/net/updates.gd",
	&"UpdateNotice": "res://src/ui/update_notice.gd",
	&"UpdateDialog": "res://src/ui/update_dialog.gd",
	&"Exports": "res://src/ui/exports.gd",
	&"MeshExport": "res://src/parts/mesh_export.gd",
	# Making parts: Make, a print or a sticker, a model with parts of its
	# own, a Studio file read.
	&"PartForge": "res://src/parts/part_forge.gd",
	&"PartEditor": "res://src/parts/part_editor.gd",
	&"ElementMaker": "res://src/parts/element_maker.gd",
	# A part of one's own from an STL or OBJ, and its panel.
	&"MeshPart": "res://src/parts/mesh_part.gd",
	&"MeshPartDialog": "res://src/ui/mesh_part_dialog.gd",
	&"StudioDecor": "res://src/parts/studio_decor.gd",
	&"Stickers": "res://src/prints/stickers.gd",
	&"SvgText": "res://src/prints/svg_text.gd",
	&"PictureFile": "res://src/prints/picture_file.gd",
	&"Rays": "res://src/prints/rays.gd",
	&"PrintPaint": "res://src/prints/print_paint.gd",
	&"PrintEditor": "res://src/prints/print_editor.gd",
	# The dialogs, each its menu: Versions…, Compare with…, Pattern…, Send
	# feedback…, Find a command, About's credits, and Build it in a shared
	# model's viewer. And the tools first chosen from a menu or a key: the
	# ruler, Connect, Select connected or by colour, Mirror, and "5x" after
	# a copy (leaves2, 2026-11-05).
	&"VersionsDialog": "res://src/ui/versions_dialog.gd",
	# Missing and moved parts, after a person's open (movedparts).
	&"MovedPartsDialog": "res://src/ui/moved_parts_dialog.gd",
	&"CompareView": "res://src/ui/compare_view.gd",
	# setcheck (APP_UX10 #4): the model checked against its set's own steps,
	# Compare's third mode and a session's compare_with_set.
	&"SetCheck": "res://src/parts/set_check.gd",
	&"PatternDialog": "res://src/ui/pattern_dialog.gd",
	&"FeedbackDialog": "res://src/ui/feedback_dialog.gd",
	&"CommandPalette": "res://src/ui/command_palette.gd",
	&"Credits": "res://src/ui/credits.gd",
	&"BuildMode": "res://src/ui/build_mode.gd",
	&"Measure": "res://src/ui/measure.gd",
	&"ConnectTool": "res://src/ui/connect_tool.gd",
	&"SelectBy": "res://src/assembly/select_by.gd",
	&"Mirror": "res://src/assembly/mirror.gd",
	&"Pattern": "res://src/assembly/pattern.gd",
	# Bring in a 3D model: Brickify and what reads its steps and stock, which
	# name the assistant, compiled on a worker as a model is shown or laid
	# (BrickifyDialog), not as the panel opens.
	&"Brickify": "res://src/assembly/brickify.gd",
	&"BrickifySteps": "res://src/assembly/brickify_steps.gd",
	&"BrickifyStock": "res://src/assembly/brickify_stock.gd",
	# seeing2: View, Stud directions, made on its first use (Shell.stud_map)
	# or a session's view_board studs (SeeTools).
	&"StudMap": "res://src/ui/stud_map.gd",
	# jointmarks: View, Connection points, made the first time a part is in
	# hand or under the pointer (Shell._process), or a session's view_model
	# marks (Assistant).
	&"JointMarks": "res://src/ui/joint_marks.gd",
	# strengthen: View, Stress's fix for a weak joint, made the first time
	# one is looked for (StressPanel.fixer_now), in the window or over MCP.
	&"Strengthen": "res://src/assembly/strengthen.gd",
	# fixit: Fix it's line, made the first time a fix is offered
	# (Main._fix_offer_now): from Check stability, or in Simple a weighing.
	&"FixOffer": "res://src/ui/fix_offer.gd",
	# loadtest: View, Stress's Lift, the model lifted by a part, made the
	# first time it is lifted (StressView.lift_paced), in the window or over MCP.
	&"LiftTest": "res://src/assembly/lift_test.gd",
	# swoosh: View, Stress's Swing, the model swung like a toy by a part, made
	# the first time it is swung (StressView.swing_paced), in the window or over MCP.
	&"SwingTest": "res://src/assembly/swing_test.gd",
	# donenote: a long job says when it is done, made with the first job
	# or Render's dialog (Main._done_note).
	&"DoneNote": "res://src/ui/done_note.gd",
	# webstart9: what the first screen named only for a rarer moment: two
	# parts that meet as the sets meet them (Builder.room_for), a booklet's
	# pages said in words (BookletLooks.layout_said), a closed loop dragged
	# (Grab) and Meet (Inspector). Three days of edits to the model's core grew
	# the first screen 14%, 5.67 MB of source to 6.49, and its compile with it.
	&"ExactCheck": "res://src/ai/exact_check.gd",
	&"Booklet": "res://src/assembly/booklet.gd",
	&"Linkage": "res://src/assembly/linkage.gd",
	&"HingeAlign": "res://src/assembly/hinge_align.gd",
	# swapfind (APP_UX8 #9): Edit, Find and replace…, its bar and what it
	# finds and changes, made the first time it opens or a session's
	# replace_parts asks.
	&"FindReplace": "res://src/assembly/find_replace.gd",
	&"FindReplaceBar": "res://src/ui/find_replace_bar.gd",
	# finishpass (APP_UX10 #9): Edit › Finish the surfaces…, its bar, made
	# the first time it opens.
	&"FinishBar": "res://src/ui/finish_bar.gd",
	# rareswap (APP_UX9 #12): the parts list's rare lots and their swaps, made
	# the first time the list or a session's replace_parts rare= asks.
	&"RareSwap": "res://src/collection/rare_swap.gd",
	# ownswap (APP_UX10 #2): a model rebuilt from the parts the person owns,
	# made the first time the parts list or replace_parts mine= asks.
	&"OwnSwap": "res://src/collection/own_swap.gd",
	# hubprogram (APP_UX9 #11): the program for the model's motors, played in
	# Simulate; the first screen reads and writes only its line (ProgramLine)
	# and has it read the words of a program an open found (unread_words).
	&"HubProgram": "res://src/assembly/hub_program.gd",
	# wires (APP_UX11): motors run by their cables, read the first time a
	# cable is laid (Flex.anchors_in) or Simulate or a session asks; it names
	# Simulation and so Linkage, which the first screen compiled none of.
	&"Wiring": "res://src/assembly/wiring.gd",
	# webstart12: the figure rules' tables, 25k tokens of literals compiled
	# at every start for a figure nobody had made (Minifig.table).
	&"MinifigData": "res://src/minifig/minifig_data.gd",
	# radialmenu: the radial menu's rings, which name its ring (ui/, in the
	# web's data pack with the rest of the design system): made after the
	# start (Main._make_radial).
	&"RadialRings": "res://src/ui/radial_rings.gd",
}

## How long each one took to load, in ms, by name, from the first ask:
## what a probe reads to see that the start loaded none of them. On the web
## the page is told too, when and how long (window.brickworksLoaded:
## name -> [ms on the page's clock, ms]), which tools/web/load_check.mjs
## says beside the start and the first pick.
static var took: Dictionary[StringName, int] = {}
## A worker may be the first to ask for one.
static var _lock: Mutex = Mutex.new()


## The page told there is a Later, with nothing loaded yet.
static func _static_init() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.brickworksLoaded = window.brickworksLoaded || {}", true)


## The script of [param name], loaded and compiled the first time.
static func script(name: StringName) -> GDScript:
	var path: String = PATHS[name]
	if ResourceLoader.has_cached(path):
		return load(path)
	# On the web most of these come after the start (WebPacks.CODE): asked
	# for sooner, the page brings them now.
	WebPacks.code_for(path)
	var started: int = Time.get_ticks_msec()
	var loaded: GDScript = load(path)
	_note(name, started)
	return loaded


## [method script], compiled on a worker while [param job]'s bar is up and
## the frames go on (ResourceLoader's threaded load), for a first use whose
## compile would hold a frame too long: in a browser BookletMaker held one
## for 161 to 342 ms of its own work, and HeldSteps with the four scripts it
## names 343 (the car's booklet on previews at load 6 to 26, bookletbar,
## 2026-11-02). Where it cannot be, compiled here. With no job, a frame at a
## time.
##
## [param job] is a Working.Job or null, untyped: Later names nothing of the
## app, as StudioIo names Later and a file browser's picture of a model
## (ModelThumbnail) compiles all that StudioIo names. Typed, every picture
## compiled Working, Builder and through them the studio: 142 scripts it
## never runs at 0.20.7, 228 by 0.0.1227, whose .deb drew its thumbnails in
## 1.38 times 0.20.7's time (thumbfast, 2026-12-27; test_thumbnail_compile).
static func script_in_background(name: StringName, job: Variant) -> GDScript:
	var path: String = PATHS[name]
	if ResourceLoader.has_cached(path):
		return load(path)
	# On the web, one of the code after the start waited for a frame at a time
	# while the app goes on, never with the page held (WebPacks.code_soon): a
	# warm-up asked at a first act held a stranger's page until all of that
	# code had come (speed5). Then written in on this thread: the worker that
	# compiles it cannot ask.
	await WebPacks.code_soon(path)
	if ResourceLoader.has_cached(path):
		return load(path)
	WebPacks.code_for(path)
	var started: int = Time.get_ticks_msec()
	# Named in a starting window's log (WindowLog.step): a compile on a
	# worker beside the start's own.
	WindowLog.step("%s compiled on a worker" % name)
	if ResourceLoader.load_threaded_request(path, "GDScript") == OK:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if job != null:
				await job.next()
			else:
				await (Engine.get_main_loop() as SceneTree).process_frame
		var loaded: GDScript = ResourceLoader.load_threaded_get(path) as GDScript
		if loaded != null:
			_note(name, started)
			return loaded
	return script(name)


## [param name] loaded since [param started]: kept in [member took], and
## told to the page the first time.
static func _note(name: StringName, started: int) -> void:
	_lock.lock()
	var first: bool = not took.has(name)
	if first:
		took[name] = Time.get_ticks_msec() - started
	_lock.unlock()
	if first and OS.has_feature("web") and OS.get_thread_caller_id() == OS.get_main_thread_id():
		JavaScriptBridge.eval("(window.brickworksLoaded = window.brickworksLoaded || {})[%s] = [performance.now() - %d, %d]"
			% [JSON.stringify(String(name)), took[name], took[name]], true)


## [param names] compiled a frame each, those not loaded yet, in the order
## given (what the later ones name first): a first use whose scripts held
## one frame too long, split. Awaited, it ends once the last is in.
static func warm(names: Array[StringName]) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	for name: StringName in names:
		if loaded(name):
			continue
		script(name)
		await tree.process_frame


## A new [param name], made with no arguments.
static func make(name: StringName) -> Object:
	return script(name).new()


## Whether [param name] has been loaded: what has nothing to say to a
## feature nobody has opened asks this first, so as not to load it.
static func loaded(name: StringName) -> bool:
	return ResourceLoader.has_cached(PATHS[name])


## [code]thing is name[/code], for a class the core cannot name: false
## for null, and without loading a class nothing has made one of.
static func is_a(thing: Object, name: StringName) -> bool:
	return thing != null and loaded(name) and is_instance_of(thing, script(name))

