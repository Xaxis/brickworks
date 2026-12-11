## A kept panel (BwPanel, BwDialog.panel) stands in the window, not under its
## host, and goes when its host is freed (reds18). The challenge's rules, held
## over Main's window, read Main's freed world four times a second after a
## check freed Main: a script error in the challenge pictures' runs since
## shots438. Share, Render, Settings and the rest had the same lifetime.
##
##   godot --headless --path . --script src/dev/panel_host_probe.gd
##
##   1. Held: the panel's dialog is the window's child, not its host's.
##   2. Its host moved in the tree: the panel stays, and still opens.
##   3. Its host freed (queue_free, as a check frees Main): the dialog and the
##      body it holds are gone by the next frame, and the body's timer, which
##      reads the host, never ticks after.
##   4. A node over its host freed: the same.
## Exits non-zero when a check fails.
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var holder := Node.new()
	root.add_child(holder)
	var host := Control.new()
	host.name = "Host"
	holder.add_child(host)
	var body := Label.new()
	body.text = "held"
	var held: BwPanel = BwPanel.hold(host, "Probe panel", body, 320.0)
	await _frames(2)
	var dialog: BwDialog = held.dialog
	_check("1. held: its dialog is the window's child, not its host's (%s)" % dialog.get_parent(),
		dialog.get_parent() == root and not host.is_ancestor_of(dialog))

	holder.remove_child(host)
	root.add_child(host)
	await _frames(2)
	_check("2. its host moved: the panel and its body stay", is_instance_valid(dialog) and is_instance_valid(body))
	body.visible = true
	await _frames(3)
	_check("...and it still opens", held.is_open())

	# The body reads its host each tick, as the challenge's line read Main's world.
	var ticks: Array = [0, 0]
	var timer := Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(func() -> void:
		ticks[0] += 1
		if not is_instance_valid(host):
			ticks[1] += 1)
	body.add_child(timer)
	timer.start()
	await create_timer(0.2).timeout
	_check("its body's timer ticks while the host is there (%d)" % ticks[0], ticks[0] > 0)
	var dialog_id: int = dialog.get_instance_id()
	var body_id: int = body.get_instance_id()
	host.queue_free()
	await _frames(1)
	_check("3. its host freed: the dialog and its body are gone the frame after",
		instance_from_id(dialog_id) == null and instance_from_id(body_id) == null)
	await create_timer(0.2).timeout
	_check("...and nothing of it ticked with the host gone (%d)" % ticks[1], ticks[1] == 0)

	var over := Node.new()
	root.add_child(over)
	var inner := Control.new()
	over.add_child(inner)
	var second := Label.new()
	var held2: BwPanel = BwPanel.hold(inner, "Probe panel 2", second, 320.0)
	await _frames(2)
	var second_dialog: int = held2.dialog.get_instance_id()
	over.queue_free()
	await _frames(1)
	_check("4. a node over its host freed: its panel goes too", instance_from_id(second_dialog) == null
		and not is_instance_valid(second))
	holder.queue_free()
	await _frames(1)
	print("")
	print("panel host probe: %s" % ("every check passed" if _failures == 0 else "%d check(s) FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
