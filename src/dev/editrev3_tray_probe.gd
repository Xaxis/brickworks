## editrev3 (tray): Simple's tray's bytes, docedit3 against nextgen. The
## fixture car (swapfind_car.mpd, someone else's file with sub-models placed
## twice) opened from the models folder, saved; then three bricks dropped from
## Simple's tray as a finger lets go (SimpleLayer._take, _drop_from_tray),
## saved again; each save's SHA-256 printed beside the world's signature.
## Runs as it is on both trees, so the SHA lines compare.
##
##   godot --path . --resolution 1400x900 --script src/dev/editrev3_tray_probe.gd
extends SceneTree

const MODELS := "user://models/"
const WATCHDOG := 900.0

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _store: ModelStore
var _bar: ModelBar
var _socket: Variant


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("editrev3 tray probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_store = _main.get("_store")
	_store.keeps = false
	_bar = _main.get("_bar")
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	print("TREE %s" % ["docedit3" if "document" in _world else "nextgen"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	var file: FileAccess = FileAccess.open(MODELS + "editrev3_tray.ldr", FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes("res://src/dev/fixtures/swapfind_car.mpd"))
	file.close()
	_main.call("clear_model")
	await _frames(4)
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": 1, "method": "tools/call",
		"params": {"name": "open_model", "arguments": {"name": "editrev3_tray", "discard_changes": true}}})
	await _settled()
	print("  opened: %s" % str(answer).left(120))
	await _family("tray_open")
	_check("Simple chosen", bool(_main.call("use_controls", &"simple")))
	await _frames(20)
	var simple: Node = _main.get("_simple")
	var camera: Camera3D = _main.get("_camera")
	var size: Vector2 = root.get_visible_rect().size
	var lift: float = float(simple.call("p", float(simple.get("lift_points"))))
	var put: int = 0
	var tried: int = 0
	# Aims across the lower part of the window, nearest the viewer, until
	# three bricks are down: each drop as a finger lets one go.
	for row: float in [0.78, 0.72, 0.66, 0.6]:
		for across: float in [0.3, 0.42, 0.58, 0.7]:
			if put >= 3:
				break
			tried += 1
			var aim := Vector2(size.x * across, size.y * row)
			var before: int = _world.brick_count()
			simple.call("_take", "3004")
			await _frames(3)
			simple.call("_drop_from_tray", aim, aim + Vector2(0.0, lift))
			await _frames(8)
			if _world.brick_count() > before:
				put += 1
	print("  tray: %d put in %d drops (camera %s)" % [put, tried, camera.global_position.snapped(Vector3.ONE)])
	_check("three bricks put down from the tray", put == 3)
	_main.call("use_controls", &"full")
	await _frames(10)
	await _family("tray_put")
	print("editrev3 tray probe: %s" % ("all checks pass" if _failures == 0 else "%d FAILED" % _failures))
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _settled() -> void:
	for _n: int in 1800:
		if not _store.laying and _store.awaited.is_empty():
			break
		await process_frame
	await _frames(6)


static func _sha(bytes: PackedByteArray) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish().hex_encode()


func _sig() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var o: Vector3 = brick.transform.origin.snapped(Vector3.ONE * 0.01)
		var b: Basis = brick.transform.basis
		lines.append("%s|%d|%s|%s|%s|%s|%s|%s" % [brick.part_id, brick.color_code, o,
			b.x.snapped(Vector3.ONE * 0.001), b.y.snapped(Vector3.ONE * 0.001), b.z.snapped(Vector3.ONE * 0.001),
			Assemblies.path_of(brick), str(brick.step)])
	lines.sort()
	return _sha("\n".join(lines).to_utf8_buffer()).left(16)


func _family(name: String) -> void:
	var answer: Array = []
	_saved_into(answer)
	for _n: int in 3000:
		if not answer.is_empty():
			break
		await process_frame
	await _frames(4)
	var path: String = str(_store.get("_known_path"))
	print("SHA %s %s parts=%d sig=%s saved=%s file=%s" % [name, _sha(FileAccess.get_file_as_bytes(path)),
		_world.brick_count(), _sig(), str(answer), path.get_file()])


func _saved_into(answer: Array) -> void:
	answer.append(await _bar._on_save())
