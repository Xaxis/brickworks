## Build together's chat ends on its newest line, each time one is said
## (layoutwait).
##
##   godot --headless --path . --script src/dev/together_chat_probe.gd
##
## The chat is four lines tall and shows the last eight, and went to its end
## in a call deferred from the line's arrival: that call ran before the
## layout had made room for the line, so the chat stopped a line short of
## the newest. Here, in a session with no server, nine lines said one after
## another, a long one among them that wraps, and after each the chat must
## be at its end, the newest line in view.
extends SceneTree


var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var together := Together.new()
	together.store = ModelStore.new()
	together.store.title = "A small red house"
	together.live = true
	together.link = "https://brickworks.diy/together/probe"
	together.people = [{"who": "00000000", "name": "You", "me": true, "here": true, "owner": true},
		{"who": "11111111", "name": "Sam", "here": true}]
	var dialog := TogetherDialog.new()
	dialog.together = together
	root.add_child(dialog)
	dialog.open()
	await _frames(10)
	var scroll: ScrollContainer = dialog._chat_scroll
	var bar: ScrollBar = scroll.get_v_scroll_bar()
	for n: int in 9:
		var words: String = "line %d" % (n + 1)
		if n == 6:
			words += ", a long one that wraps across the chat's width and takes two lines or three"
		together.messages.append({"who": "11111111", "name": "Sam", "text": words, "mine": false})
		together.changed.emit()
		await _frames(8)
		var scrolls: bool = bar.max_value > bar.page + 1.0
		_check(not scrolls or bar.value >= bar.max_value - bar.page - 1.0,
			"%d said: the chat at its end, the newest in view (%d of %d)"
				% [n + 1, bar.value, bar.max_value - bar.page])
	# Enter sends and the field keeps the keys, so the next line is typed on
	# (reds7: let go, the owner's next lines were the studio's keys and opened
	# the Minifigure dialog over the model). The comment boxes alike; a field
	# with nothing more to type still lets go (FocusGuard's rule).
	var guard := FocusGuard.new()
	root.add_child(guard)
	var comments := StepComments.new()
	root.add_child(comments)
	# Its panel as a tap on the step's count shows it, with the box to write in.
	comments._panel.visible = true
	comments._write.visible = true
	var plain := LineEdit.new()
	root.add_child(plain)
	await _frames(2)
	for case: Array in [["the chat", dialog._chat_field, true], ["a step's comments", comments._box, true],
			["a field with nothing more to type", plain, false]]:
		var field: LineEdit = case[1]
		field.grab_focus()
		await _frames(2)
		field.text = "Walls first"
		field.text_submitted.emit(field.text)
		await _frames(4)
		_check(field.has_focus() == bool(case[2]), "%s after Enter: %s" % [case[0],
			"keeps the keys" if field.has_focus() else "lets go"])
	plain.queue_free()
	comments.queue_free()
	guard.queue_free()
	dialog.queue_free()
	together.free()
	print("\n%s" % ("all checks passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
