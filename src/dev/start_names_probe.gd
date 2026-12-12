## Welcome back's named controls (StudioStart.controls_by_name, which the web
## build tells the page twice a second) never hold a row or a tile it has
## let go (pinfix, 2026-12-07).
##
##   godot --headless --path . --script src/dev/start_names_probe.gd
##
## Since loadingux a list is emptied for its skeletons as its ask begins and
## filled again when the answer comes, and each row's and tile's name stayed
## on the freed control the whole round trip. controls_by_name cast each one
## before asking whether it was still there: a debug build says "Trying to
## cast a freed object", a release build casts it without asking and calls
## into the memory it had. rel-m402's 1280 page trapped so ("RuntimeError:
## null function") behind Welcome back, and a pin pressed there opened
## nothing.
##
## (a) Filled, then asked again from nothing (what came back and the week's
##     build), the gallery searched, and Continue emptied while their models
##     come: through each round trip no name holds a freed control, none is
##     listed, and each is named again once its answer is in.
## (b) 400 such acts in a seeded random order, the answers late by up to
##     half a second and some failing, the page told after each: no error,
##     no freed control named, and a pin pressed after it opens its model.
##
## The setup is studio_start_probe's (its fakes and models), headless.
extends "res://src/dev/studio_start_probe.gd"


## Answers a few frames late, as the network gives them, and some failing.
class LateShared extends FakeShared:
	var late_most: int = 4
	var failing: float = 0.0

	func studio_start(_token: String, _lang: String = "en", _links: PackedStringArray = PackedStringArray()) -> Dictionary:
		asked_start += 1
		await _late()
		if randf() < failing:
			return {"code": 500, "body": {}}
		return {"code": 200, "body": start.duplicate(true)}

	func gallery(_words: String, _token: String = "") -> Dictionary:
		gallery_asked += 1
		await _late()
		if randf() < failing:
			return {"code": 500, "body": {}}
		return {"code": 200, "body": gallery_answer.duplicate(true)}

	func _late() -> void:
		for _n: int in randi_range(late_most / 2, late_most):
			await (Engine.get_main_loop() as SceneTree).process_frame


class LatePictures extends ModelLibrary:
	func fetch(_url: String, _most: int, _job: Working.Job = null, _headers := PackedStringArray()) -> Dictionary:
		for _n: int in randi_range(0, 30):
			await (Engine.get_main_loop() as SceneTree).process_frame
		if randf() < 0.3:
			return {"code": 404, "bytes": PackedByteArray()}
		return {"code": 200, "bytes": FileAccess.get_file_as_bytes("res://tests/fixtures/photos/3001.jpg")}


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	seed(4021)
	await process_frame
	_save_models()
	var base: FakeShared = _fake()
	var fake := LateShared.new()
	fake.start = base.start
	fake.gallery_answer = base.gallery_answer
	fake.comment_answer = base.comment_answer
	fake.model_text = base.model_text
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("start_for_probe", true)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	await account.deployment.wait()
	account.email = "delivered+startnames-app@resend.dev"
	account.user_id = "00000000-0000-4000-8000-0000005ad1a2"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var start: Control = null
	for _n: int in 600:
		await process_frame
		start = _main.get("_studio_start")
		if start != null and start.visible and str(start.get("asked")) == "ok" \
				and (start.get("found") as Array).size() > 0:
			break
	if start == null or not start.visible:
		_check(false, "the first screen opened")
		_finish()
		return
	start.set("pictures", LatePictures.new())
	await _a_while(10)
	var errors_before: int = _errors.count()

	print("\n(a) each list asked again: no name held over its round trip")
	fake.late_most = 20
	await _round_trip(start, "what came back and the week's build, asked again from nothing", "start_came_",
		func() -> void:
			start.set("answer", {})
			start.call("_ask"),
		func() -> bool: return str(start.get("asked")) == "ok")
	await _round_trip(start, "the gallery searched", "start_found_",
		func() -> void: start.call("_find", "tug"),
		func() -> bool: return not bool(start.get("_finding")))
	var store: ModelStore = _main.get("_store")
	await _round_trip(start, "Continue emptied while their models come", "start_continue_",
		func() -> void:
			start.set("_bringing", true)
			start.call("set_models", []),
		func() -> bool: return true,
		func() -> void: start.call("set_models", store.list_saved()))

	print("\n(b) 400 acts in any order, the answers late and some failing")
	fake.late_most = 30
	fake.failing = 0.2
	var freed_seen: int = 0
	for _turn: int in 400:
		store = _main.get("_store")
		match randi_range(0, 9):
			0: start.call("set_models", store.list_saved())
			1: start.call("set_models", [])
			2:
				start.set("answer", {})
				start.call("_ask")
			3: start.call("_ask")
			4: start.call("_find", "")
			5: start.call("_find", "tug")
			6: start.call("_fill_continue")
			7:
				start.call("close")
				start.call("open", store.list_saved(), randf() < 0.5)
			8: start.call("set_listed", [{"name": "Coming Thing", "parts": 4, "saved_at": "2026-12-07T10:00:00"}])
			9: start.call("_fill_found", randf() < 0.5)
		_main.call("_start_state")
		start.call("controls_by_name")
		await _a_while(randi_range(0, 6))
		freed_seen += _freed_named(start).size()
	fake.failing = 0.0
	start.call("close")
	start.call("open", store.list_saved(), false)
	for _n: int in 120:
		await process_frame
	var said: PackedStringArray = _errors.since(errors_before)
	for line: String in said.slice(0, 12):
		print("     error: %s" % line)
	_check(said.is_empty() and freed_seen == 0,
		"(b) 400 acts: no error (%d) and no freed control named after any (%d)" % [said.size(), freed_seen])
	var item: Dictionary = (fake.start["came"] as Array)[0]
	var before: int = _errors.count()
	await _main.call("_open_came", item)
	await _a_while(30)
	store = _main.get("_store")
	_check(store.share_id == ID and _errors.since(before).is_empty(),
		"(b) a pin pressed after them opens its model (%s), with no error" % store.share_id)
	_finish()


## [param act] begun, and until [param done] says its answer is in (at
## most 300 frames), after every frame: no name held on a freed control,
## and none of [param prefix] listed while its list waits; then [param after]
## and its names listed again.
func _round_trip(start: Control, what: String, prefix: String, act: Callable, done: Callable,
		after: Callable = Callable()) -> void:
	act.call()
	var freed: Dictionary = {}
	var listed_freed: int = 0
	for _n: int in 300:
		await process_frame
		for key: String in _freed_named(start):
			freed[key] = true
		var listed: Dictionary = start.call("controls_by_name")
		for key: String in listed:
			listed_freed += 0 if is_instance_valid(listed[key]) else 1
		if done.call() and _n > 4:
			break
	if after.is_valid():
		after.call()
	for _n: int in 40:
		await process_frame
	var named_again: bool = (start.call("controls_by_name") as Dictionary).keys().any(
		func(key: String) -> bool: return key.begins_with(prefix))
	_check(freed.is_empty() and listed_freed == 0 and named_again,
		"(a) %s: no name held a freed control (%s), and %s* named again once it came (%s)"
		% [what, ", ".join(PackedStringArray(freed.keys())), prefix, named_again])


## The keys of StudioStart's names whose control is freed: read without
## casting, as controls_by_name must.
func _freed_named(start: Control) -> Array:
	var named: Dictionary = start.get("_named")
	return named.keys().filter(func(key: String) -> bool: return not is_instance_valid(named[key]))
