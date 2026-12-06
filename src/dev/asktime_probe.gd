## How long Ask the builders takes from its press to the question asked, on
## a model that must be published first (sharefull, 2026-12-05, docs/APP_UX13.md
## unit 3: on a phone the ask sat on "Asking…" for over a minute under
## "Working out its steps for the link, and testing it").
##
##   godot --headless --path . --script src/dev/asktime_probe.gd -- --model=models/station.ldr
##
## No network: FakeShared answers the publish and the ask a frame after each
## is sent, so what is timed is the app's own work between the press and the
## question going: its pictures, its file, and (before sharefull) the link's
## steps worked out and tested. Run on two checkouts at the same moment to
## compare them. Prints one line, "asktime: <model> <parts> parts, asked in
## N ms (published first: yes), steps carried: yes|no", and PASS when it was
## asked within 10 s, FAIL otherwise (the bar on a phone's browser; a desktop
## is several times quicker).
extends SceneTree

const LINK := "Pr0beTime01"
const TOKEN := "probe.asktime.token"
const BAR_MS := 10000

var _failures: int = 0
var _main: Node


class FakeShared extends SharedModels:
	var published: Array[Dictionary] = []
	var asked: Array[Dictionary] = []

	func fetch(_id: String, _version: int = 0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 404, "body": {"error": "not here"}}

	func mine(_token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"shared": [], "credit": {"name": "Probe Builder", "handle": "probe-builder"}}}

	func publish(_token: String, body: Dictionary) -> Dictionary:
		published.append({"model": str(body.get("model", "")), "tested": body.has("tested")})
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"id": LINK, "url": "http://127.0.0.1:9/m/" + LINK, "parts": 1,
			"listed": false, "version": 1, "updated": false, "wip": false, "finished": false, "said": ""}}

	func talk_ask(token: String, body: Dictionary) -> Dictionary:
		asked.append(body.merged({"token": token}))
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 201, "body": {"thread": {"id": 5, "title": body.get("title")}, "post": {"id": 6},
			"path": "/talk/t/5", "url": "http://127.0.0.1:9/talk/t/5", "every": 20}}

	func talk_asks(_token: String, _model: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"asks": [], "open": true, "every": 20}}


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var model_path: String = "models/station.ldr"
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with("--model="):
			model_path = given.substr("--model=".length())
	await process_frame
	Engine.max_fps = 0
	var fake := FakeShared.new()
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	root.add_child(_main)
	for _n: int in 240:
		await process_frame
	var account: Account = _main.get("_account")
	var store: ModelStore = _main.get("_store")
	var bar: ModelBar = _main.get("_bar")
	await account.deployment.wait()
	account.email = "delivered+asktime-app@resend.dev"
	account._access = TOKEN
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.over_13 = true
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	var text: String = FileAccess.get_file_as_string("res://" + model_path)
	var opened: Dictionary = store.open_text(text, model_path.get_file().get_basename())
	bar.opened.emit(int(opened["placed"]))
	for _n: int in 1800:
		await process_frame
		if store.awaited.is_empty():
			break
	for _n: int in 60:
		await process_frame
	var playback: Node = _main.get("_playback")
	if playback != null and playback.has_method("stop"):
		playback.call("stop")
	var parts: int = (_main.get("_world") as BrickWorld).bricks().size()
	var panel: Node = _main.get("_share_panel")
	panel.call("open")
	for _n: int in 30:
		await process_frame
	var since: int = Time.get_ticks_msec()
	panel.call("ask_builders")
	var worst: int = 0
	var last: int = since
	while Time.get_ticks_msec() - since < 600000 and str(panel.get("ask_state")) == "asking":
		await process_frame
		var now: int = Time.get_ticks_msec()
		worst = maxi(worst, now - last)
		last = now
	var ms: int = Time.get_ticks_msec() - since
	var state: String = str(panel.get("ask_state"))
	var carried: bool = not fake.published.is_empty() \
		and str(fake.published[0]["model"]).contains(SharedPages.HEAD)
	print("asktime: %s %d parts, asked in %d ms, its worst frame %d ms (published first: %s), steps carried: %s, tested sent: %s, state %s"
		% [model_path, parts, ms, worst, "yes" if not fake.published.is_empty() else "no", "yes" if carried else "no",
			"yes" if not fake.published.is_empty() and bool(fake.published[0]["tested"]) else "no", state])
	_check(state == "asked" and fake.asked.size() == 1 and ms <= BAR_MS,
		"asked within %d s of the press: %.2f s" % [BAR_MS / 1000, ms / 1000.0])
	_main.queue_free()
	for _n: int in 10:
		await process_frame
	print("")
	print("%d FAILED" % _failures if _failures else "asktime: every check passed")
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
