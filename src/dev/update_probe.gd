## Does a tab running an older build than the live one say so, keep to its
## own session, and reload with nothing lost?
##
##   godot --headless --path . --script src/dev/update_probe.gd
##
## The app's half of "Brickworks has been updated" (NewerBuild): the page
## asks the site which build is live and holds back every write outside the
## tab's own session from then on (src/boot/shell.html), which a browser
## proves (tools/web/reload_flow.mjs). Here the page's word is played
## (NewerBuild.pretend) on the real scene: the banner shows above the model
## with Reload; a save to the models every tab shares is refused, saying
## why, while the working model still goes to the tab's own session;
## Reload writes the working model at once, before it would have settled,
## and only then reloads; and Claude, over the connector, is told once.
##
## Before 2026-10-13 there was no banner, nothing to tell the app a newer
## build was live, and Save went to the shared models as ever.
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = main.get("_playback")
	if playback != null:
		playback.stop()
	var store: ModelStore = main.get("_store")
	var offer: Variant = main.get("_update_offer")
	store.open("res://models/house.ldr")
	store.title = "Update Probe House"
	store.adopt()
	await _frames(70)
	_check("no banner while this build is the live one",
		offer != null and not (offer as UpdateOffer).showing())

	NewerBuild.pretend("probe-newer")
	# Main looks once a second (_watch_other_tabs), and ninety headless frames
	# were less than that at a light load: waited by the clock.
	await create_timer(2.5).timeout
	await _frames(10)
	_check("a newer build live: \"Brickworks has been updated\", with Reload, above the model",
		offer != null and (offer as UpdateOffer).showing()
			and (offer as UpdateOffer).controls_by_name().has("update_reload"))

	# This tab's build gone from the site, a late file of it answering 404
	# (the page's brickworksGone, oldtabs): said plainly, as the question
	# with Reload, over the toast; Reload below keeps the model the same.
	NewerBuild.pretend_gone("index.fonts.bin")
	await create_timer(2.5).timeout
	await _frames(10)
	var asked: BwDialog = BwDialog.newest()
	_check("its build gone: the question, saying why, with Reload: \"%s\""
			% ((offer as UpdateOffer)._detail() if offer != null else ""),
		offer != null and (offer as UpdateOffer).found_gone() and asked != null
			and (offer as UpdateOffer)._detail().contains("only in the new one")
			and (offer as UpdateOffer).controls_by_name().get("update_reload") == asked.primary_button())
	NewerBuild.pretend_gone("")

	var shared: String = ModelStore.saved_path("Update Probe House")
	DirAccess.remove_absolute(shared)
	var saved: bool = store.save_as("Update Probe House")
	_check("Save to the shared models is refused, saying why: %s" % store.refused,
		not saved and store.refused == NewerBuild.REFUSAL and not FileAccess.file_exists(shared))

	# A probe keeps no working model unless it turns that on (Main).
	store.keeps = true
	var own: String = ModelStore.autosave()
	DirAccess.remove_absolute(own)
	store.touch()
	var written: String = store.write_now()
	_check("the working model goes to this tab's own session at once: %s" % written,
		written == own and own.begins_with(TabSession.ROOT + TabSession.id() + "/")
			and FileAccess.get_file_as_string(own).begins_with("0 Update Probe House"))

	# Reload: the working model written first, then the page reloaded. Not
	# changed since it was last written, as a model a link opened is not:
	# what is on screen is written all the same.
	DirAccess.remove_absolute(own)
	var reloaded: Array = [false]
	var had_file: Array = [false]
	(offer as UpdateOffer).reload_page = func() -> void:
		had_file[0] = FileAccess.file_exists(own)
		reloaded[0] = true
	(offer as UpdateOffer).reload()
	await _frames(20)
	_check("Reload writes the working model before it would have settled, then reloads",
		reloaded[0] and had_file[0])

	# The model still not in the browser's storage past the wait (full, or
	# slow): said, and no reload until the person asks again (phonefeel2).
	var held := UpdateOffer.new()
	held.store = store
	main.add_child(held)
	held.wait_s = 0.5
	var held_stored: Array = [false]
	held.stored_now = func(_path: String) -> bool: return held_stored[0]
	var held_reloads: Array = [0]
	held.reload_page = func() -> void: held_reloads[0] += 1
	held.offer("probe-newer")
	store.touch()
	held.reload()
	await create_timer(1.5).timeout
	await _frames(5)
	var held_button: Button = held.controls_by_name().get("update_reload")
	_check("past the wait with the model not stored: no reload, and it says so: \"%s\", \"%s\""
			% [held.words(), held_button.text if held_button != null else "(no button)"],
		held_reloads[0] == 0 and held.words() == "Not in this browser's storage yet"
			and held_button != null and held_button.text == "Reload anyway" and not held_button.disabled)
	# The write landing later: the strip follows it, both ways (pfrev2 L1).
	held_stored[0] = true
	await create_timer(0.6).timeout
	await _frames(3)
	_check("...the model stored later: the offer and Reload again: \"%s\", \"%s\""
			% [held.words(), held_button.text],
		held_reloads[0] == 0 and held.words() == "Brickworks has been updated"
			and held_button.text == "Reload" and not held_button.disabled)
	held_stored[0] = false
	await create_timer(0.6).timeout
	await _frames(3)
	_check("...and not stored again: said again: \"%s\", \"%s\"" % [held.words(), held_button.text],
		held.words() == "Not in this browser's storage yet" and held_button.text == "Reload anyway")
	held.reload()
	await _frames(5)
	_check("...and Reload anyway, pressed, reloads", held_reloads[0] == 1)
	held.queue_free()

	# Reload pressed once the strip is back to Reload, its latest changes
	# not stored yet: it waits for them, as the first press did, and does
	# not reload at once as "anyway" did (pfrev2 L1).
	var late := UpdateOffer.new()
	late.store = store
	main.add_child(late)
	late.wait_s = 0.5
	var late_stored: Array = [false]
	late.stored_now = func(_path: String) -> bool: return late_stored[0]
	var late_reloads: Array = [0]
	late.reload_page = func() -> void: late_reloads[0] += 1
	late.offer("probe-newer")
	store.touch()
	late.reload()
	await create_timer(1.5).timeout
	late_stored[0] = true
	await create_timer(0.6).timeout
	await _frames(3)
	store.touch()
	late_stored[0] = false
	late.reload()
	await create_timer(0.4).timeout
	var waited_words: String = late.words()
	var reloads_waiting: int = late_reloads[0]
	late_stored[0] = true
	await create_timer(0.6).timeout
	await _frames(3)
	_check("Reload pressed after the strip came back waits for the store (\"%s\", %d reloads), then reloads (%d)"
			% [waited_words, reloads_waiting, late_reloads[0]],
		reloads_waiting == 0 and waited_words == "Keeping this tab's model first…" and late_reloads[0] == 1)
	late.queue_free()

	# Claude, over the connector, told once.
	var socket := CommandSocket.new()
	socket.assistant = main.get("_assistant")
	socket.app = main
	main.add_child(socket)
	var first: Dictionary = await socket.answer_rpc({"jsonrpc": "2.0", "id": 1, "method": "tools/call",
		"params": {"name": "search_parts", "arguments": {"query": "2 x 4"}}})
	var second: Dictionary = await socket.answer_rpc({"jsonrpc": "2.0", "id": 2, "method": "tools/call",
		"params": {"name": "search_parts", "arguments": {"query": "2 x 2"}}})
	_check("Claude's next call is told the tab runs an older build, and to ask for Reload",
		_text(first).contains("Brickworks has been updated since this tab opened"))
	_check("...once", not _text(second).contains("has been updated"))

	NewerBuild.pretend("")
	_done()


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _text(answer: Dictionary) -> String:
	var said: String = ""
	for block: Variant in ((answer.get("result", {}) as Dictionary).get("content", []) as Array):
		said += str((block as Dictionary).get("text", "")) + "\n"
	return said


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok    %s" % what)
		return
	_failures += 1
	print("  FAIL  %s" % what)


func _done() -> void:
	print("")
	if _failures == 0:
		print("a tab on an older build says so, keeps to its own session, and reloads with nothing lost")
	else:
		print("%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)
