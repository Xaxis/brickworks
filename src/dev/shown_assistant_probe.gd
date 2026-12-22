## With the assistant shown, its panel and Claude's connector are made as the
## window starts, whether or not a frame is ever drawn.
##
##   godot --headless --path . --script src/dev/shown_assistant_probe.gd
##
## The panel waits for the window's first frame drawn (Later: its code held
## the window back for everybody). Headless no frame is drawn, and
## RenderingServer.frame_post_draw never fires, so the relay bench's tab
## (tools/bench/realset.py --via relay: --assistant=on --signed-in) never made
## its connector: every design of d8surf-smoke ended "the tab never switched
## its connector on" (2026-11-01). Nothing here asks for either. With its
## column open from the start, as --assistant=on and a last visit leave it:
## one connector, the panel's (oauthfix, 12-22: the column opened as the
## window was built made the panel early, bound to no assistant, and a
## second connector over its own).
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# As --assistant=on leaves it (main._assistant_from_address), in this
	# run's own data folder: on, and its column open.
	ShellPrefs.put("assistant", "on")
	ShellPrefs.put("assistant_open", true)
	ShellPrefs.put("narrow_side", "assistant")
	var main: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var frames: int = 0
	for _n: int in 600:
		await process_frame
		frames += 1
		if bool(main.get("_built")) and main.get("_connector_made") != null:
			break
	_check("the window built, %s, %d frames in" % [DisplayServer.get_name(), frames],
		bool(main.get("_built")))
	_check("the assistant's panel made with nothing asking for it",
		main.get("_chat_made") != null)
	var connector: Node = main.get("_connector_made")
	_check("and Claude's connector with it, in the tree",
		connector != null and connector.is_inside_tree())
	# One, and the panel's the one the page and Account read (oauthfix): the
	# column opened as the window was built made the panel, and a connector
	# for it, before the window made its own over it. The panel said
	# "Connected" from the first while the page read the second, off with no
	# connections (oauth_flow's second device, 8b_second_device.png).
	var made: int = 0
	for child: Node in main.get_children():
		if child.get_script() != null and child.get_script().get_global_name() == &"ClaudeConnector":
			made += 1
	var chat: Node = main.get("_chat_made")
	_check("one connector (%d made), the one the panel, Account and the page read" % made,
		made == 1 and chat != null and chat.get("_connector") == connector
			and (main.get("_account_panel") as AccountPanel).connector == connector)
	print("")
	print("shown assistant: its panel and connector made as the window starts"
		if _failures == 0 else "shown assistant: %d FAILED" % _failures)
	main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
