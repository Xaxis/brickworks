## Simple's line says click to a mouse and tap to a finger (SimpleLayer.fingers).
##
##   godot --headless --path . --script src/dev/simple_click_probe.gd
##
## desktopwalk (12-15) built in Simple with a mouse on Linux and the line said
## "Tap the model to put one there"; "Tap where the copy goes" and "Tap it to
## put it down" too. Only one line asked Phone.on(), and its mouse words still
## said Tap. Here, on a desktop's layout (no phone, a screen that takes no
## touch, as headless has none), through the states a person meets: nothing
## chosen, a part selected, a part held from the tray, a copy in hand. Each
## line says Click or nothing of tapping, never Tap; then with a phone's
## layout the same states say Tap.
extends SceneTree

var _failures: int = 0
var _main: Node
var _layer: SimpleLayer


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	for _n: int in 30:
		await process_frame
	(_main.get("_store") as ModelStore).keeps = false
	var playback: Node = _main.get("_playback")
	if playback != null and playback.has_method("stop"):
		playback.call("stop")
	_main.call("use_controls", &"simple")
	_layer = _main.get("_simple")
	for _n: int in 30:
		await process_frame
	_check("a desktop's layout, no touch screen: the words are a mouse's",
		not Phone.on() and not DisplayServer.is_touchscreen_available() and not SimpleLayer.fingers())
	var mouse: Dictionary = await _lines()
	for state: String in mouse:
		_check("with a mouse, %s: %s" % [state, mouse[state]],
			not str(mouse[state]).to_lower().contains("tap") and not str(mouse[state]).is_empty())
	_check("...a part held says to click the model", mouse.get("held") == "Click the model to put one there")
	_check("...a part selected says to click a colour",
		mouse.get("selected") == "Drag it to move it · click a colour to paint it")

	Phone._on = 1
	var finger: Dictionary = await _lines()
	_check("with a phone's layout, a part held says to tap where it goes: %s" % finger.get("held"),
		finger.get("held") == "Tap where it goes")
	_check("...a part selected says to tap a colour: %s" % finger.get("selected"),
		finger.get("selected") == "Drag it to move it · tap a colour to paint it")
	Phone._on = 0

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(0 if _failures == 0 else 1)


## The line's words in each state a person meets, by name.
func _lines() -> Dictionary:
	var said: Dictionary = {}
	var doc: Variant = DocumentManager.active_doc(_main)
	var builder: Builder = doc.builder
	var world: BrickWorld = doc.world
	builder.empty_hand()
	# Out of placing, as a person is before a tray pick: the last round's
	# part stays held (EditVerbs' place mode) otherwise.
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	_layer.set("_tray_hand", "")
	builder.clear_selection()
	_layer.set("_chosen", "")
	_layer.set("_said_until", 0)
	await process_frame
	said["nothing chosen"] = _layer.hint()
	var standing: Array = world.bricks()
	_check("the model has parts to select (%d)" % standing.size(), not standing.is_empty())
	if not standing.is_empty():
		_layer.call("_pick", [int(standing[0].get("id"))])
		await process_frame
		said["selected"] = _layer.hint()
		builder.clear_selection()
	_layer.call("_take", "3001")
	await process_frame
	said["held"] = _layer.hint()
	builder.empty_hand()
	await process_frame
	return said
