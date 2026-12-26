## assistant_look: the assistant's panel as a person meets it, in a window
## (assistantui, 12-25: the owner, "the 'assistant' panel is just ugly ui/ux
## and needs to be fully improved").
##
##   godot --path . --resolution 1280x800 --script src/dev/assistant_look_probe.gd -- [--shots=DIR]
##   PROBE_SIZE=390x844 tools/probe.sh assistant_look_probe -- --phone --shots=DIR
##
## The real app, signed in to an account nobody answers, the assistant's
## column open. Every state the panel has: signed out, no key (the two ways
## in), the empty conversation with its starting prompts, a conversation run
## through the real design loop against a stand-in for Anthropic's API on
## this machine (its words, its folded tool steps, a wall built on the
## baseplate, a long answer), an error said in plain words, a stopped run, a
## request about a selection, closed and opened again, and Simple. Each in
## dark and light, pictured to DIR when --shots is given. Nothing leaves the
## machine and no key is spent: the key is made up and kept for the run.
extends SceneTree

var _failures: int = 0
var _passes: int = 0
var _main: Node
var _chat: Node
var _shots: String = ""
var _phone: bool = false
var _api: _Api
var _ended: Array = []
var _tag: String = ""

const PROBE_KEY := "sk-ant-api03-probe-assistant-look-not-a-real-key-000000"


## A stand-in for the Messages API (design_undo_probe's): each POST answered
## with the next reply written here, "Done." once they run out; a reply of
## {"status": N} is that error. [member open_to] holds back the replies
## after it, so a picture can be taken while the loop waits.
class _Api extends Node:
	var replies: Array = []
	var asked: int = 0
	var open_to: int = 1 << 30
	var port: int = 0
	var _server := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for wanted: int in range(8931, 8990):
			if _server.listen(wanted, "127.0.0.1") == OK:
				port = wanted
				return

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_peers.append([_server.take_connection(), PackedByteArray(), 0])
		for held: Array in _peers.duplicate():
			var peer: StreamPeerTCP = held[0]
			peer.poll()
			if peer.get_available_bytes() > 0:
				held[1] = (held[1] as PackedByteArray) \
					+ (peer.get_data(peer.get_available_bytes())[1] as PackedByteArray)
			var got: PackedByteArray = held[1]
			var text: String = got.get_string_from_utf8()
			var cut: int = text.find("\r\n\r\n")
			if cut < 0:
				continue
			var length: RegExMatch = RegEx.create_from_string("(?i)content-length: *(\\d+)") \
				.search(text.left(cut))
			if length != null and got.size() < cut + 4 + int(length.get_string(1)):
				continue
			if int(held[2]) == 0:
				asked += 1
				held[2] = asked
			if int(held[2]) > open_to:
				continue
			var reply: Dictionary = replies.pop_front() if not replies.is_empty() \
				else {"content": [{"type": "text", "text": "Done."}], "stop_reason": "end_turn"}
			var status: int = int(reply.get("status", 200))
			if status != 200:
				reply = {"type": "error", "error": {"type": "authentication_error" if status == 401
					else "api_error", "message": "invalid x-api-key" if status == 401 else "probe"}}
			var bytes: PackedByteArray = JSON.stringify(reply).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 %d %s\r\nContent-Type: application/json\r\n" % [status,
				"OK" if status == 200 else "Error"] + "Content-Length: %d\r\nConnection: close\r\n\r\n"
				% bytes.size()).to_utf8_buffer())
			peer.put_data(bytes)
			peer.disconnect_from_host()
			_peers.erase(held)

	func _exit_tree() -> void:
		_server.stop()


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	else:
		_passes += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	if DisplayServer.get_name() == "headless":
		_check("a window (headless has no panel heights)", false)
		quit(1)
		return
	if _phone:
		Phone._on = 1
		Phone._wide = false
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_session.json"
	Account._clear()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	_main.set("gate_for_probe", true)
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var size: Vector2i = root.size
	_tag = "%dx%d" % [size.x, size.y]
	print("in a %s window%s" % [_tag, ", laid out for a finger" if _phone else ""])
	ThemeChoice.choose("dark")

	# Signed out: what the column holds before anyone is let in.
	await _open_assistant()
	await _frames(40)
	await _both("01_signed_out")

	await _let_in()
	_chat = _main.get("_chat")
	_check("the panel is made", _chat != null)
	if _chat == null:
		await _finish()
		return
	await _open_assistant()
	await _frames(20)

	# No key: the two ways in.
	OwnKey._this_visit = ""
	_chat.call("_show_for_key", false)
	await _frames(20)
	await _both("02_no_key")

	# A key for this run only: the empty conversation.
	OwnKey._this_visit = PROBE_KEY
	_chat.call("new_chat")
	_chat.call("_show_for_key", true)
	await _frames(20)
	await _both("03_empty")
	_heights_check("empty")
	var brief: TextEdit = (_chat.call("controls_by_name") as Dictionary).get("brief")
	await _empty_checks(brief)
	brief.grab_focus()
	brief.text = "a small black wall with a window,\nabout 30 pieces"
	await _frames(10)
	await _both("04_typing")
	await _key_checks(brief)
	brief.text = ""
	brief.release_focus()

	# A real conversation through the loop, answered here.
	var assistant: Assistant = _main.get("_assistant")
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	world.clear()
	(_main.get("_builder") as Builder).lattice.clear()
	(_main.get("_builder") as Builder).forget_history()
	store.scenery.clear()
	assistant.forget_built()
	assistant.forget_conversation()
	_main.set("_sample_untouched", false)
	_api = _Api.new()
	root.add_child(_api)
	assistant.endpoint = "http://127.0.0.1:%d/v1/messages" % _api.port
	assistant.stream_replies = false
	assistant.finished.connect(func(ok: bool, summary: String) -> void: _ended.append([ok, summary]))

	var wall: Array = []
	for course: int in 4:
		for n: int in 3:
			wall.append({"part": "3010", "color": 0,
				"x": 4 * n + (2 if course % 2 else 0), "y": 3 * course, "z": 0, "rot": 0})
	_api.replies = [
		_reply([_text("I'll start with a quick look at the parts: 1 x 4 bricks in black, laid in a running bond, four courses high."),
			_tool("search_parts", {"query": "brick 1 x 4"})]),
		_reply([_tool("submit_design", {"subject": "a small black wall", "name": "A black wall",
			"description": "a black wall of 1 x 4 bricks in a running bond", "bricks": wall})]),
		_reply([_text(LONG_ANSWER)]),
	]
	var before: int = _api.asked
	_api.open_to = before + 2
	_ask("a small black wall, about a dozen bricks")
	await _until(func() -> bool: return _api.asked >= before + 3, 1800)
	await _frames(30)
	await _both("05_running")
	await _running_checks()
	_api.open_to = 1 << 30
	await _until(func() -> bool: return not bool(_chat.call("working")), 3600)
	await _stop_playback()
	await _frames(30)
	_check("the run ended well: %s" % [_ended.back() if not _ended.is_empty() else "never"],
		not _ended.is_empty() and bool(_ended.back()[0]))
	_check("the wall stands (%d parts)" % world.brick_count(), world.brick_count() >= wall.size())
	await _both("06_done")
	_bubble_check()
	_once_check()
	_heights_check("done")
	_scroll_to(0.0)
	await _frames(10)
	await _both("07_long_top")
	await _follow_checks()

	# An error, said in plain words.
	_api.replies = [{"status": 500}, {"status": 500}, {"status": 500}, {"status": 500}]
	_ask("add a door")
	await _until(func() -> bool: return not bool(_chat.call("working")), 3600)
	await _frames(30)
	await _both("08_error")
	await _error_checks()

	# A stopped answer: Stop pressed while it thinks.
	_api.replies = [_reply([_text("Thinking about where a door would go."),
		_tool("search_parts", {"query": "door 1 x 4 x 6"})])]
	before = _api.asked
	_api.open_to = before + 1
	_ask("put a door in the middle")
	await _until(func() -> bool: return _api.asked >= before + 2, 1800)
	await _frames(20)
	await _both("09_before_stop")
	_check("Stop pressed", bool(_chat.call("stop_run")))
	_api.open_to = 1 << 30
	await _until(func() -> bool: return not bool(_chat.call("working")), 3600)
	await _frames(30)
	await _both("10_stopped")

	# About a selection.
	var builder: Builder = _main.get("_builder")
	var some: Array = []
	for b: BrickWorld.Brick in world.bricks():
		if not store.scenery.has(b.id) and some.size() < 3:
			some.append(b.id)
	builder.selection = {}
	for id: int in some:
		builder.selection[id] = true
	_chat.call("ask_about", some)
	await _frames(20)
	await _both("11_selection")
	_chat.call("stop_asking_about")

	# A refused key: said, and the way back in.
	_api.replies = [{"status": 401}]
	_ask("make it taller")
	await _until(func() -> bool: return not bool(_chat.call("working")), 3600)
	await _frames(30)
	await _both("12_key_refused")
	OwnKey._this_visit = PROBE_KEY
	_chat.call("_show_for_key", true)

	# Closed and opened again.
	_main.call("set_assistant", false)
	await _frames(30)
	await _open_assistant()
	await _frames(40)
	await _both("13_reopened")

	# Simple.
	if bool(_main.call("use_controls", &"simple")):
		await _frames(60)
		await _open_assistant()
		await _frames(40)
		await _both("14_simple")
		_main.call("use_controls", &"full")
		await _frames(30)
	else:
		print("  (Simple would not open here)")
	OwnKey._this_visit = ""
	await _finish()


## The empty conversation: what it does, three openers, and a press fills the
## box without sending anything.
func _empty_checks(brief: TextEdit) -> void:
	var openers: Array = []
	for button: Button in (_chat.get("_suggestions") as Control).find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			openers.append(button)
	_check("the empty conversation offers three openers (%d)" % openers.size(), openers.size() == 3)
	_check("...under what it does", _words_shown(_chat.get("_suggestions") as Control).contains("What shall we build?"))
	if openers.is_empty():
		return
	var asked: int = _api.asked if _api != null else 0
	await _click(openers[0])
	await _frames(6)
	_check("an opener pressed fills the box (\"%s\") and sends nothing" % brief.text,
		brief.text == (openers[0] as Button).text and not bool(_chat.call("working"))
			and (_api == null or _api.asked == asked) and brief.has_focus())
	brief.text = ""


## The keys: Shift+Enter breaks the line, Escape leaves the box, Enter sends.
func _key_checks(brief: TextEdit) -> void:
	brief.grab_focus()
	brief.set_caret_line(brief.get_line_count() - 1)
	brief.set_caret_column(brief.get_line(brief.get_line_count() - 1).length())
	var lines: int = brief.get_line_count()
	await _key(KEY_ENTER, true)
	_check("Shift+Enter breaks the line (%d lines to %d) and sends nothing" % [lines, brief.get_line_count()],
		brief.get_line_count() == lines + 1 and not bool(_chat.call("working")))
	_check("typed in, the field round the box is the one ring (%s; FocusGuard draws none: %s)" % [
		(_chat.get("_field") as Control).theme_type_variation, FocusGuard.draws_own_ring(brief)],
		(_chat.get("_field") as Control).theme_type_variation == &"ComposerFocus"
			and FocusGuard.draws_own_ring(brief))
	await _key(KEY_ESCAPE, false)
	_check("Escape leaves the box (focus: %s)" % root.gui_get_focus_owner(), not brief.has_focus())
	var field: Control = _chat.get("_field")
	_check("...and its field loses its ring (%s)" % field.theme_type_variation,
		field.theme_type_variation == &"Composer")


func _key(code: Key, shift: bool) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		root.push_input(event)
		await _frames(2)


## A run as it works: a status line, its step, its earlier steps folded into
## one line that opens, and Stop in the send's place.
func _running_checks() -> void:
	var fold: Button = _chat.get("_run_fold")
	var past: Control = _chat.get("_run_past")
	var halt: Button = _chat.get("_halt")
	var send: Button = _chat.get("_send")
	_check("while it works, Stop stands in the send's place", halt.is_visible_in_tree() and not send.visible)
	if fold == null or past == null:
		_check("a fold for the run's steps", false)
		return
	_check("its earlier steps folded into one line: \"%s\", the steps hidden" % fold.text,
		fold.is_visible_in_tree() and not past.visible and fold.text.contains("earlier"))
	await _click(fold)
	await _frames(4)
	_check("pressed, the fold opens them (%d)" % past.get_child_count(), past.is_visible_in_tree())
	await _click(fold)
	await _frames(4)
	_check("...and again folds them", not past.visible)
	# Each count in its own form: "1 shapes, 1 colours" was on this line.
	var lines := PackedStringArray([(_chat.get("_run_now") as Label).text])
	for line: Node in past.get_children():
		lines.append((line as Label).text)
	var wrong := RegEx.create_from_string("\\b1 (parts|shapes|colours|bricks|sketches|steps)\\b")
	var found := PackedStringArray()
	for line: String in lines:
		if wrong.search(line) != null:
			found.append(line)
	_check("the run's lines say one of a thing in the singular (%d lines%s)" % [lines.size(),
		"" if found.is_empty() else ": " + " | ".join(found)], found.is_empty() and lines.size() > 1)


## Every button and field the panel shows is one of the design system's
## heights (BwTokens.HEIGHTS: 24, 28, 32, 40, 44, 48), as lookrules_probe
## holds every other surface to; links are words, not buttons.
func _heights_check(state: String) -> void:
	var odd := PackedStringArray()
	var seen: int = 0
	for control: Control in _chat.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree() or control is LinkButton:
			continue
		if not (control is BaseButton or control is LineEdit):
			continue
		seen += 1
		var tall: int = roundi(control.size.y)
		if not tall in BwTokens.HEIGHTS.values():
			odd.append("%s %s %d" % [control.get_class(), str(control.get("text")).left(20), tall])
	_check("%s: every button and field the panel shows (%d) is one of the heights%s" % [state, seen,
		"" if odd.is_empty() else ": " + ", ".join(odd)], odd.is_empty() and seen > 0)


## The assistant's words said once: the loop's passes after a design each ask
## again, and the stand-in answers each "Done.", as a pass with nothing to add
## may; the panel showed it twice in a row (the lead, after2's 06_done).
func _once_check() -> void:
	var said: Array = []
	for child: Node in (_chat.get("_log") as Node).get_children():
		if child is Label and (child as Label).theme_type_variation == &"ChatText":
			said.append((child as Label).text)
	var twice: int = 0
	for n: int in range(1, said.size()):
		if said[n] == said[n - 1]:
			twice += 1
	_check("the assistant's words never said twice in a row (%d lines, %d repeats)" % [said.size(), twice],
		twice == 0 and said.size() >= 2)


## The person's bubble at the right, narrower than the column.
func _bubble_check() -> void:
	var log: Control = _chat.get("_log")
	var bubble: Control = null
	for row: Node in log.get_children():
		if row.get_child_count() > 0 and row.get_child(0).has_meta(&"chat_you"):
			bubble = row.get_child(0)
			break
	if bubble == null:
		_check("the person's words in a bubble", false)
		return
	var box: Rect2 = bubble.get_global_rect()
	var column: Rect2 = log.get_global_rect()
	_check("the person's words in a bubble at the right (%s in %s)" % [_r(box), _r(column)],
		absf(box.end.x - column.end.x) <= 2.0 and box.size.x <= column.size.x * 0.9)


## A line only this probe says, to see the view hold while the reader is up.
const FOLLOW_LINE := "A line said while the reader is up the conversation."


## Scrolled up, new words do not pull the reader down; Latest says they came.
func _follow_checks() -> void:
	var scroll: ScrollContainer = _chat.get("_scroll")
	var jump: Button = _chat.get("_jump")
	await _frames(4)
	var at: int = scroll.scroll_vertical
	_chat.call("note", FOLLOW_LINE)
	await _frames(12)
	_check("scrolled up, a new line keeps the view where it was (%d, %d) and Latest shows" % [at, scroll.scroll_vertical],
		absi(scroll.scroll_vertical - at) <= 2 and jump.is_visible_in_tree())
	_check("...Latest over the conversation's foot, inside it (%s in %s)" % [_r(jump.get_global_rect()),
		_r(scroll.get_global_rect())], scroll.get_global_rect().grow(1.0).encloses(jump.get_global_rect()))
	await _click(jump)
	await _frames(12)
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	_check("Latest pressed goes to the newest words (%d of %d)" % [bar.value, bar.max_value - bar.page],
		bar.value >= bar.max_value - bar.page - 2.0 and not jump.visible)
	# The probe's own line, taken out again: the pictures after this are of
	# what the app says, not of the check (the lead read it in 08_error).
	for child: Node in (_chat.get("_log") as Node).get_children():
		if child is Label and (child as Label).text == FOLLOW_LINE:
			child.queue_free()
	await _frames(4)


## A run that did not finish: one card in the bad colour's ground, its words,
## and Try again, which asks the same again.
func _error_checks() -> void:
	var log: Control = _chat.get("_log")
	var card: Control = null
	for child: Node in log.get_children():
		if child is PanelContainer and (child as PanelContainer).theme_type_variation == &"ChatAlert":
			card = child
	_check("a run that did not finish is one card in the bad colour's ground", card != null)
	if card == null:
		return
	var again: Button = card.find_child("try_again", true, false)
	_check("...with Try again", again != null and again.is_visible_in_tree())
	if again == null:
		return
	_api.replies = [_reply([_text("Here it is again: the door can go in the second course.")])]
	var asked: int = _api.asked
	var said: int = _bubbles().size()
	await _click(again)
	await _until(func() -> bool: return not bool(_chat.call("working")), 3600)
	await _frames(20)
	var bubbles: PackedStringArray = _bubbles()
	_check("Try again asks the same again: \"%s\" said once more, %d requests" % [
		bubbles[bubbles.size() - 1] if not bubbles.is_empty() else "", _api.asked - asked],
		_api.asked > asked and bubbles.size() == said + 1 and bubbles[bubbles.size() - 1] == "add a door")


## The person's words, oldest first.
func _bubbles() -> PackedStringArray:
	var out := PackedStringArray()
	for row: Node in (_chat.get("_log") as Node).get_children():
		if row.get_child_count() > 0 and row.get_child(0).has_meta(&"chat_you"):
			out.append((row.get_child(0).get_meta(&"chat_you") as Label).text)
	return out


func _words_shown(holder: Control) -> String:
	var words := PackedStringArray()
	for label: Label in holder.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			words.append(label.text)
	return " | ".join(words)


## A click where [param control] is drawn, as the mouse sends one: in the
## window's pixels (the content scale may differ), through Input, so the
## button is hovered when it is pressed (chat_follow_probe's).
func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center() \
		* (Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await _frames(3)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		click.pressed = pressed
		click.position = at
		click.global_position = at
		Input.parse_input_event(click)
		await _frames(2)


static func _r(rect: Rect2) -> String:
	return "%d,%d %dx%d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


const LONG_ANSWER := ("It stands: twelve 1 x 4 bricks in black, four courses in a running bond, so every joint is "
	+ "covered by the brick above it and the wall holds together when you lift it.\n\n"
	+ "A few things you could ask for next:\n"
	+ "- a window: a 1 x 2 x 2 window frame in the second course, the bricks either side shortened to 1 x 2\n"
	+ "- a coping: a row of 1 x 4 tiles along the top, for a finished edge\n"
	+ "- a base: a 6 x 16 plate under it, so it can stand in a scene\n\n"
	+ "Or carry on by hand: it is one step in the history, so Undo takes the whole wall back.")


func _ask(words: String) -> void:
	var controls: Dictionary = _chat.call("controls_by_name")
	var input: TextEdit = controls.get("brief")
	input.text = words
	var sketch: Variant = controls.get("sketch_first")
	if sketch is CheckBox:
		(sketch as CheckBox).button_pressed = false
	_chat.call("_on_send")


func _open_assistant() -> void:
	_main.call("set_assistant", true)
	var dock: Variant = _main.get("_chat_dock")
	if dock != null:
		dock.call("set_open", true)
	# Until its column has slid in, whole inside the window: on a loaded box
	# the slide outlasted a count of frames, and every click after missed it.
	var panel: Control = _main.get("_chat_made")
	if panel != null:
		await _until(func() -> bool: return panel.is_visible_in_tree() \
			and root.get_visible_rect().grow(1.0).encloses(panel.get_global_rect()), 1200)


func _until(done: Callable, frames: int) -> void:
	for _n: int in frames:
		if done.call():
			return
		await process_frame


func _stop_playback() -> void:
	var playback: Variant = _main.get("_playback")
	for _n: int in 10:
		await process_frame
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()


func _scroll_to(at: float) -> void:
	var scroll: ScrollContainer = _chat.get("_scroll")
	if scroll != null:
		scroll.scroll_vertical = int(at)


## A picture in dark, then in light, then back to dark.
func _both(called: String) -> void:
	for theme: String in ["dark", "light"]:
		ThemeChoice.choose(theme)
		await _frames(12)
		await _picture("%s_%s" % [called, theme])
	ThemeChoice.choose("dark")
	await _frames(6)


func _picture(called: String) -> void:
	if _shots.is_empty():
		_check("%s drawn" % called, true)
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_shots)
	var shot: String = _shots.path_join("%s_%s.png" % [_tag, called])
	var image: Image = root.get_texture().get_image()
	_check("%s pictured (%s)" % [called, shot], image != null and image.save_png(shot) == OK)


func _let_in() -> void:
	var account: Account = _main.get("_account")
	if account == null:
		return
	if account.deployment != null and not account.deployment.finished:
		await account.deployment.wait()
	for _n: int in 600:
		if account.state != Account.State.CHECKING and not account.renewing:
			break
		await process_frame
	account.email = "you@example.com"
	account._access = "assistant.look.signed.in"
	account._expires_at = Time.get_unix_time_from_system() + 36000.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await _frames(10)


static func _reply(content: Array) -> Dictionary:
	var tools: bool = content.any(func(c: Dictionary) -> bool: return c["type"] == "tool_use")
	return {"content": content, "stop_reason": "tool_use" if tools else "end_turn",
		"usage": {"input_tokens": 1200, "output_tokens": 300}}


static var _ids: int = 0


static func _tool(tool: String, input: Dictionary) -> Dictionary:
	_ids += 1
	return {"type": "tool_use", "id": "toolu_look_%d" % _ids, "name": tool, "input": input}


static func _text(words: String) -> Dictionary:
	return {"type": "text", "text": words}


func _finish() -> void:
	print("")
	print("assistant_look: %s" % ("%d of %d checks pass" % [_passes, _passes] if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)
