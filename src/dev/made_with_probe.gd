## Does the app know who laid a model's parts, to say it as it publishes?
##
##   godot --headless --path . --script src/dev/made_with_probe.gd
##
## docs/SOCIAL.md D7 and U16 (2026-10-24): a card says Hand-built or With the
## assistant, and the gallery filters by it. It was read from the tags
## (ai-designed, brickify), so a hand-built model tagged ai-designed was
## marked as the assistant's and an untagged design of Claude's as
## hand-built. Now the app says it (ModelStore.made_with, sent by SharePanel
## as made_with): "hand" for a model begun empty here with every part laid by
## a person, "assistant" once Claude laid any, "brickify" once Brickify did
## and Claude never, and nothing for a model from a file that does not say.
##
## Here, in the app as it opens: the baseplate cleared is hand-built, and
## stays so as the person lays a part; a session's call that lays a part (as
## the connector makes it, CommandSocket.answer_rpc) makes it the
## assistant's; the panel's designer laying parts does too, though it runs
## as the person (Assistant.MAKER); Brickify's parts make it Brickify's,
## unless Claude's were laid; a part only moved or painted is still whoever
## laid it. Each part says who laid it (BrickWorld.Brick.maker, undokeep3):
## the model says the strongest of what it was opened as, its parts standing
## and the parts a step still in the history took off, so an undo takes it
## back and a part taken off still counts while its step can put it back.
## It goes with the model's text (0 !BRICKWORKS MADE) through a save and an
## open, and a text without it says nothing; named as a design stands, it
## keeps what it was; cleared, it is hand-built again.
##
## And Share's one box (2026-11-23): none for a hand-built model, Say it was
## made with the assistant (or with Brickify) unticked for the others, sent
## as made_with_shown as it is left.
##
## On base (rel-m164, 87d93fad) there is no made_with: every check fails.
extends SceneTree

var _failures: int = 0
var _main: Node
var _store: ModelStore
var _world: BrickWorld
var _builder: Builder
var _socket: CommandSocket
var _sent: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_store = _main.get("_store")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	if not "made_with" in _store:
		_ok(false, "the store says who laid its parts (ModelStore.made_with): it has no such thing")
		_finish()
		return

	print("\nlaid by hand")
	_main.call("clear_model")
	await process_frame
	_ok(_store.made_with == "hand", "the baseplate cleared, the model is hand-built (%s)" % _store.made_with)
	_builder.held_part = "3001"
	_builder.held_color = 4
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	var theirs: int = _builder.place()
	_ok(theirs != 0 and _store.made_with == "hand",
		"the person lays a part: still hand-built (%s)" % _store.made_with)

	print("\na session lays a part")
	var said: String = await _call("edit_model", {"add": [{"part": "3001", "color": 1,
		"x": 12, "y": 0, "z": 8, "rot": 0}]})
	var parts: int = _world.brick_count() - _store.scenery.size()
	_ok(parts == 2 and _store.made_with == "assistant",
		"Claude's edit_model lays one: made with the assistant (%s, %d parts; %s)"
		% [_store.made_with, parts, said.left(80)])

	# Who laid each part, on the part (BrickWorld.Brick.maker, undokeep3): the
	# model says what its parts say, standing or held by a step.
	print("\nwho laid each part")
	var claudes: int = _laid_by("assistant")
	_ok(claudes != 0 and _world.get_brick(theirs).maker == "",
		"the session's part says Claude laid it, the person's says nobody did (%d)" % claudes)
	_builder.remove_brick_id(claudes)
	_ok(_store.made_with == "assistant",
		"the person takes Claude's part off: still the assistant's while the step holds it (%s)"
		% _store.made_with)
	_builder.undo()
	_ok(_laid_by("assistant") != 0 and _store.made_with == "assistant",
		"undone, the part is back as Claude's (%s)" % _store.made_with)
	_builder.redo()
	_builder.forget_history()
	_ok(_store.made_with == "assistant" and _laid_by("assistant") == 0,
		"taken off and the history forgotten: still the assistant's, as it was laid (%s)" % _store.made_with)
	var text_now: String = _store.saved_text()
	_main.call("clear_model")
	_builder.held_part = "3001"
	_builder.held_color = 4
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	var own: int = _builder.place()
	Builder.by(Builder.begin("probe-made-with-call"), func() -> void:
		_world.recolor_brick(own, 2)
		_world.move_brick(own, _world.get_brick(own).transform.translated(Vector3(40.0, 0.0, 0.0))))
	_ok(_store.made_with == "hand" and _world.get_brick(own).maker == "",
		"a session paints and moves the person's part: still hand-built (%s)" % _store.made_with)
	_store.open_text(text_now, "Made With Probe")
	await process_frame
	_ok(_store.made_with == "assistant", "the model saved before is opened again: the assistant's (%s)"
		% _store.made_with)

	print("\nkept with the model")
	var text: String = ModelStore.with_share(_store.to_text("Made With Probe"), "", "", 0, {},
		_store.made_with)
	_ok(text.contains("\n0 !BRICKWORKS MADE assistant\n") and ModelStore.made_in(text) == "assistant",
		"its text says so on a line of its own")
	_ok(not _store.to_text("Made With Probe").contains("!BRICKWORKS MADE"),
		"...never in what is published or exported (to_text)")
	_main.call("clear_model")
	_ok(_store.made_with == "hand", "cleared again: hand-built (%s)" % _store.made_with)
	var opened: Dictionary = _store.open_text(text, "Made With Probe")
	await process_frame
	_ok(str(opened.get("error", "")).is_empty() and _store.made_with == "assistant",
		"opened from that text: made with the assistant again (%s)" % _store.made_with)
	_store.open_text(_store.to_text("Made With Probe"), "Made With Probe")
	await process_frame
	_ok(_store.made_with == "", "opened from a text that does not say: nobody can vouch for it (\"%s\")"
		% _store.made_with)
	_ok(ModelStore.made_in("0 FILE x.ldr\n0 !BRICKWORKS MADE robots\n") == "",
		"a line saying something else is not believed")
	var again: String = ModelStore.with_share(ModelStore.with_share(text, "", "", 0, {}, "assistant"),
		"", "", 0, {}, "assistant")
	_ok(again.count("!BRICKWORKS MADE") == 1,
		"...and someone else's file written back gets the line once, not twice (%d)"
		% again.count("!BRICKWORKS MADE"))

	print("\nBrickify and the assistant")
	_main.call("clear_model")
	var brickified: int = _lay_as("brickify", 0.0)
	_ok(brickified != 0 and _world.get_brick(brickified).maker == "brickify"
		and _store.made_with == "brickify", "Brickify lays a part: made with Brickify (%s)" % _store.made_with)
	_lay_as("assistant", 40.0)
	_lay_as("brickify", 80.0)
	_ok(_store.made_with == "assistant", "Claude lays one too: the assistant's, and Brickify after "
		+ "does not take it back (%s)" % _store.made_with)
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	_builder.place()
	_ok(_store.made_with == "assistant", "a hand never takes it back either (%s)" % _store.made_with)
	_builder.undo()
	_builder.undo()
	_builder.undo()
	_ok(_store.made_with == "brickify", "the hand's, Brickify's and Claude's parts undone: Brickify's again "
		+ "(%s)" % _store.made_with)
	_builder.undo()
	_ok(_store.made_with == "hand", "and Brickify's first undone: hand-built, as it was begun (%s)"
		% _store.made_with)
	_store.open_text(_store.to_text("Made With Probe"), "Made With Probe")
	await process_frame
	_lay_as("brickify", 0.0)
	_ok(_store.made_with == "brickify", "a model nobody could vouch for, Brickify lays parts in: at least "
		+ "Brickify's (%s)" % _store.made_with)

	print("\nthe panel's designer")
	_main.call("clear_model")
	var assistant: Assistant = _main.get("_assistant")
	assistant.built.emit(12)
	_ok(_store.made_with == "hand", "\"built\" alone, no part laid: still hand-built (%s)" % _store.made_with)
	# The person's own code under a ledger of theirs (the panel's run is the
	# person's, Builder.acting "", and so is their Replace): their parts are
	# theirs, never Claude's, while it is open (ukrev2 F3).
	var persons: Dictionary = ClaudeStep.mark(_builder, _world, assistant.scenery, "", "")
	Builder.by(Builder.begin(""), func() -> int:
		return _world.add_brick("3001", 4, Transform3D(Basis(), Vector3(200, 0, 0))))
	_ok(_store.made_with == "hand" and _laid_by("assistant") == 0,
		"the person's part laid while their own ledger is open: still hand-built (%s)" % _store.made_with)
	ClaudeStep.drop(_world, persons)
	# At work, its parts laid and in no step yet: each says who laid it, so a
	# save or Share meanwhile is honest.
	var run_by: String = "probe-made-with-run"
	var mark: Dictionary = ClaudeStep.mark(_builder, _world, assistant.scenery, "", run_by)
	Builder.by(Builder.begin(run_by), func() -> int:
		return _world.add_brick("3001", 4, Transform3D(Basis(), Vector3(0, 0, 0))))
	_ok(_store.made_with == "assistant" and _store.saved_text().contains(ModelStore.MADE_META
		+ "assistant"), "a design at work, its part in no step yet: made with the assistant at once, its "
		+ "file says so (%s)" % _store.made_with)
	var kept: bool = Builder.by(Builder.begin(run_by), func() -> bool:
		return ClaudeStep.record(_builder, _world, assistant.scenery, mark))
	_ok(kept and _store.made_with == "assistant", "kept as its step: made with the assistant (%s, kept %s)"
		% [_store.made_with, kept])
	_builder.undo()
	_ok(_store.made_with == "hand" and _store.saved_text().contains(ModelStore.MADE_META + "hand"),
		"its step undone: hand-built again, and its file says so (%s)" % _store.made_with)
	_builder.redo()
	_ok(_store.made_with == "assistant", "and redone: made with the assistant again (%s)" % _store.made_with)
	# The panel runs as the person (Builder.acting ""): its own parts say
	# Claude laid them all the same (Assistant.MAKER).
	_main.call("clear_model")
	_builder.update_preview(Vector3(-200.0, 400.0, -200.0), Vector3.DOWN)
	_builder.place()
	_ok(_store.made_with == "hand", "the person lays a part: hand-built (%s)" % _store.made_with)
	assistant.sketch_brick({"part": "3001", "color": 1, "x": 0, "y": 0, "z": 0})
	_ok(_laid_by("assistant") != 0 and _store.made_with == "assistant",
		"the panel's designer draws one: made with the assistant (%s)" % _store.made_with)
	assistant.clear_sketch()
	_ok(_store.made_with == "hand", "its sketch taken away, in no step: hand-built again (%s)" % _store.made_with)
	assistant.sketch_brick({"part": "3001", "color": 1, "x": 0, "y": 0, "z": 0})
	# Named as the design stands (Main._on_titled), over parts already laid.
	_store.begin("A Probe Tower")
	_ok(_store.made_with == "assistant", "named as it stands, its parts are still Claude's (%s)"
		% _store.made_with)
	assistant.clear_sketch()
	_main.call("clear_model")
	_ok(_store.made_with == "hand", "and begun empty again, hand-built (%s)" % _store.made_with)

	# Read from the history each time (ModelStore._made_taken): its cost
	# where nobody's but the person's parts are in it, so every step is
	# walked to the end, a big Brickify-sized step among them.
	print("\nwhat reading it costs")
	var many: Array = []
	for n: int in 3000:
		many.append({"part": "3001", "color": 4, "at": Transform3D(Basis(),
			Vector3(float(n % 50) * 20.0, -float(n / 50) * 24.0, 600.0))})
	_builder.record(Builder.laid_as("", _builder.swap_bricks.bind(PackedInt64Array(), many)),
		"3000 by hand")
	for n: int in 300:
		_builder.record(Builder.laid_as("", _builder.swap_bricks.bind(PackedInt64Array(), [{"part": "3001",
			"color": 4, "at": Transform3D(Basis(), Vector3(float(n % 30) * 20.0, 0.0, -600.0 - float(n / 30) * 40.0))}])),
			"one by hand")
	var took: Array = Builder.laid_as("", _builder.swap_bricks.bind(_world_ids(2000), []))
	_builder.record(took, "2000 taken off by hand")
	var said_now: String = ""
	var began: int = Time.get_ticks_usec()
	for _n: int in 100:
		said_now = _store.made_with
	var each: float = float(Time.get_ticks_usec() - began) / 100.0
	print("    MEASURE made_with read: %.1f us each, %d steps in the history, %d parts standing" % [
		each, _builder.history_depth(), _world.brick_count() - _store.scenery.size()])
	_ok(said_now == "hand", "a history of only the person's steps walked to its end: hand-built (%s)" % said_now)
	_main.call("clear_model")

	# How it was made is its owner's to say (the owner, 2026-11-23;
	# supabase/made_with_shown.sql): Share offers one box, unticked, for a
	# model made with the assistant or Brickify, and sends what it says.
	print("
saying how it was made, in Share")
	var panel: SharePanel = _main.get("_share_panel") as SharePanel
	panel.visible = false
	panel.open()
	await process_frame
	_ok(not panel.controls_by_name().has("share_say_made") and not panel.made_fields().has("made_with_shown"),
		"a hand-built model: no box, and nothing sent of it (%s)" % panel.made_fields())
	panel.visible = false
	_lay_as("assistant", 0.0)
	panel.open()
	# Under More options in Full's Share too (sharefull, APP_UX13 unit 3).
	panel.show_more()
	await process_frame
	var box: CheckBox = panel.controls_by_name().get("share_say_made") as CheckBox
	var fields: Dictionary = panel.made_fields()
	_ok(box != null and box.text == "Say it was made with the assistant" and not box.button_pressed
		and fields.get("made_with_shown") == false and fields.get("made_with") == "assistant",
		"made with the assistant: Say it was made with the assistant, unticked, sent as not shown (%s)" % fields)
	if box != null:
		box.button_pressed = true
	_ok(panel.made_fields().get("made_with_shown") == true, "...ticked, sent as shown (%s)" % panel.made_fields())
	panel.visible = false
	_main.call("clear_model")
	_lay_as("brickify", 0.0)
	panel.open()
	panel.show_more()
	await process_frame
	box = panel.controls_by_name().get("share_say_made") as CheckBox
	_ok(box != null and box.text == "Say it was made with Brickify" and not box.button_pressed,
		"Brickify's: Say it was made with Brickify, unticked again on a model with no link")
	panel.visible = false
	_finish()


## The first part standing that [param maker] laid (BrickWorld.Brick.maker),
## else 0.
func _laid_by(maker: String) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.maker == maker and not _store.scenery.has(brick.id):
			return brick.id
	return 0


## The first [param count] parts standing, scenery left out.
func _world_ids(count: int) -> PackedInt64Array:
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in _world.bricks():
		if ids.size() >= count:
			break
		if not _store.scenery.has(brick.id):
			ids.append(brick.id)
	return ids


## A part laid as [param maker] lays one (Builder.laid_as, as Brickify's
## dialog and Best of two do), kept as one step; its number, else 0.
func _lay_as(maker: String, x: float) -> int:
	var steps: Array = Builder.laid_as(maker, _builder.swap_bricks.bind(PackedInt64Array(), [{
		"part": "3001", "color": 4, "at": Transform3D(Basis(), Vector3(x, 0.0, 120.0))}]))
	if steps.is_empty():
		return 0
	_builder.record(steps, "laid as %s" % maker)
	return int((steps[0] as Dictionary).get("brick", 0))


func _call(tool: String, input: Dictionary) -> String:
	_sent += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _sent,
		"method": "tools/call", "params": {"name": tool, "arguments": input}})
	var out := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		out.append(str((block as Dictionary).get("text", "")))
	return " ".join(out)


func _ok(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "the app knows who laid a model's parts")
	_main.queue_free()
	await process_frame
	quit(1 if _failures else 0)
