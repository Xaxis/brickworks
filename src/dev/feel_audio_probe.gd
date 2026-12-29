## Building heard and felt (FeelAudio, Settings, Sound and touch): every
## event makes its sound, each setting and the mute hold, the voices stay at
## four, nothing costs a frame, and a phone buzzes where a desktop does not.
##
##   godot --headless --path . --script src/dev/feel_audio_probe.gd -- --sounds=DIR
##   tools/probe.sh feel_audio_probe --sounds=DIR
##
## The owner, 12-06: "an appealing audio tactile addition as a feature too
## where pertinent... (configurable feature obviously)". Here, on the app
## itself (main.tscn), with the engine's own mixer heard through an
## AudioEffectCapture on the master bus (headless, the dummy driver mixes as
## a real one does, a chunk at a time):
## - the bank: every sound made, none silent, its making never more than a
##   few milliseconds of any frame;
## - each event done as the person does it (a brick put down by its ghost,
##   lifted, a spot refused, the part in hand turned, Undo, Redo, Save, Next
##   step): its sound handed to a voice in the frame of the act, and the
##   mixer's output not silence after it;
## - two snaps of one brick never alike (variant or pitch);
## - each kind turned off, then the whole of it (the mute), then the volume
##   at nothing: no sound, and the act still done;
## - 100 snaps in a row, one a frame: never more than four voices, no frame
##   more than 16 ms in it;
## - a phone's buzz (Phone.on): a tap on a seat, two on a refusal, a tick on a
##   step; none on the desktop, none with Touch off;
## - the model's bytes after the same acts with the sounds on and with them
##   off: the same.
## A recording of the sounds in turn goes to DIR/sounds.wav (snaps of each
## kind, trans and chrome, lift, refusal, ticks, undo, redo, save, a step
## done), else user://feel_audio.
extends SceneTree

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _builder: Builder
var _world: BrickWorld
var _feel: FeelAudio
var _capture: AudioEffectCapture
var _record: AudioEffectRecord
var _out: String = "user://feel_audio"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sounds="):
			_out = arg.trim_prefix("--sounds=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	FeelAudio.heard_by_a_check = true
	# A phone's buzz, unchosen, follows the motion rule (BwTheme.reduce_motion),
	# which keeps still where nothing is drawn: held on, as a phone's would be.
	BwTheme.reduce_override = 0
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 4.0
	AudioServer.add_bus_effect(0, _capture)
	_record = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _record)
	print("audio: %s at %d Hz" % [AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name")
		else "?", AudioServer.get_mix_rate()])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_builder = _main.get("_builder")
	_world = _main.get("_world")
	_feel = _main.get("_feel_audio")
	(_main.get("_store") as ModelStore).keeps = true
	_world.clear()
	_builder.lattice.clear()
	_builder.forget_history()
	(_main.get("_store") as ModelStore).scenery.clear()
	await _frames(4)
	if not _ok(_feel != null and _feel.is_inside_tree(), "the app has its FeelAudio"):
		_finish()
		return
	# Heard before FeelAudio hears it: connected first, so first called.
	FeelEvents.hub().fired.disconnect(_feel._on_event)
	FeelEvents.hub().fired.connect(_on_said)
	FeelEvents.hub().fired.connect(_feel._on_event)
	await _bank()
	await _events()
	await _alike()
	await _settings()
	await _hundred()
	await _touch()
	await _bytes()
	await _recording()
	_finish()


# -- the bank ----------------------------------------------------------------------


func _bank() -> void:
	print("\nthe bank, made in the idle of frames")
	var began: int = Time.get_ticks_msec()
	var frames: int = 0
	while not _feel.ready_to_play() and Time.get_ticks_msec() - began < 20000:
		await process_frame
		frames += 1
	var names: PackedStringArray = FeelSynth.names()
	_ok(_feel.ready_to_play() and _feel.bank.size() == names.size(),
		"all %d sounds made, in %d frames, %d ms" % [_feel.bank.size(), frames,
			Time.get_ticks_msec() - began])
	_ok(_feel.longest_make_us < 4000,
		"...no frame gave the bank more than 4 ms: the longest %.2f ms" % (_feel.longest_make_us / 1000.0))
	var silent: Array = []
	for name: String in names:
		var level: Vector2 = FeelSynth.level(_feel.bank.get(name, PackedFloat32Array()))
		if level.x < 0.45 or level.y < 0.01:
			silent.append("%s %.2f/%.3f" % [name, level.x, level.y])
	_ok(silent.is_empty(), "...none silent: every one peaks at %.1f and has a body%s" % [FeelSynth.PEAK,
		"" if silent.is_empty() else ": " + ", ".join(silent)])
	var same: Array = []
	for name: String in names:
		if name.ends_with("_1"):
			var first: PackedFloat32Array = _feel.bank[name.trim_suffix("_1") + "_0"]
			if first == _feel.bank[name]:
				same.append(name)
	_ok(same.is_empty(), "...each sound's two variants differ%s" % (
		"" if same.is_empty() else ": " + ", ".join(same)))
	var lengths: PackedStringArray = []
	for name: String in ["seat_brick_0", "seat_plate_0", "seat_tyre_0", "tick_0", "save_0"]:
		lengths.append("%s %d ms" % [name, roundi(1000.0 * (_feel.bank[name] as PackedFloat32Array).size()
			/ FeelSynth.RATE)])
	print("    " + ", ".join(lengths))


# -- each event, done as the person does it ----------------------------------------


func _events() -> void:
	print("\neach event, done as the person does it: its sound in the act's frame, and heard")
	var verbs: EditVerbs = _main.get("_verbs")
	_builder.held_part = "3001"
	_builder.held_color = 4
	var put: int = await _expect("seat", "seat_brick", func() -> Variant:
		_builder.update_preview(Vector3(40.0, 400.0, 40.0), Vector3.DOWN)
		return _builder.place())
	_ok(put != 0, "...the 2 x 4 brick is down (%d)" % put)
	await _expect("lift", "lift", func() -> Variant: return _builder.lift_brick(put))
	_builder.put_hand_back()
	await _frames(2)
	_builder.held_part = "3001"
	# A click where the part in hand has nowhere to go: refused.
	var refused: int = await _expect("refuse", "refuse", func() -> Variant:
		_builder.hide_preview()
		return _builder.place())
	_ok(refused == 0 and bool(_builder.refusal.get("refused", false)),
		"...and the place was refused: %s" % str(_builder.refusal.get("why", "")))
	_builder.held_part = "3001"
	_builder.update_preview(Vector3(120.0, 400.0, 40.0), Vector3.DOWN)
	await _expect("step", "tick", func() -> Variant:
		_builder.rotate_held(1)
		return true)
	_builder.update_preview(Vector3(120.0, 400.0, 40.0), Vector3.DOWN)
	_builder.place()
	await _frames(6)
	var depth: int = _builder.history_depth()
	await _expect("undo", "undo", func() -> Variant:
		await verbs.press("undo")
		return true, true)
	_ok(_builder.history_depth() == depth - 1, "...and the undo was done (%d to %d steps)" % [
		depth, _builder.history_depth()])
	await _expect("redo", "redo", func() -> Variant:
		await verbs.press("redo")
		return true, true)
	_ok(_builder.history_depth() == depth, "...and the redo was done (%d steps)" % _builder.history_depth())
	var bar: ModelBar = _main.get("_bar")
	bar.set("on_disk", "")
	(bar.get("_name") as LineEdit).text = "Feel probe"
	var saved: Array = [false]
	await _expect("save", "save", func() -> Variant:
		saved[0] = await bar._on_save()
		return true, true)
	_ok(bool(saved[0]), "...and the model was saved")
	var shell: Shell = _main.get("_shell")
	await _expect("done", "done", func() -> Variant:
		shell.edit_steps("close")
		return true)


## Do [param act] and check that [param event] was said, and played [param
## group]'s sound in the event's own frame, within a millisecond, on a voice;
## and that the mixer's output after it is not silence. Its answer.
func _expect(event: String, group: String, act: Callable, waits: bool = false) -> Variant:
	await _quiet()
	var before: int = _feel.played.size()
	var said_before: int = _said.size()
	var answer: Variant
	if waits:
		answer = await act.call()
	else:
		answer = act.call()
	var said: Array = []
	for n: int in range(said_before, _said.size()):
		if str(_said[n][0]) == event:
			said = _said[n]
			break
	var got: Array = _feel.played[before] if _feel.played.size() > before else []
	var named: String = str(got[0]) if not got.is_empty() else "nothing"
	var in_frame: bool = not got.is_empty() and not said.is_empty() and int(got[3]) == int(said[1])
	var late_us: int = int(got[4]) - int(said[2]) if in_frame else -1
	var voice: bool = _feel.voices_playing() >= 1
	_ok(not said.is_empty(), "%s: said by the act" % event)
	_ok(named.begins_with(group + "_") and in_frame and late_us >= 0 and late_us < 1000 and voice,
		"...%s played in the event's frame, %d µs after it, on a voice (%d playing)" % [named, late_us,
			_feel.voices_playing()])
	var heard: float = await _heard(0.35)
	_ok(heard > 0.02, "...the mixer's output after it peaks at %.3f, not silence" % heard)
	return answer


## Every event said, [event, frame, µs], heard as FeelAudio hears them.
var _said: Array = []


func _on_said(event: StringName, _detail: Dictionary) -> void:
	_said.append([str(event), Engine.get_process_frames(), Time.get_ticks_usec()])


## The loudest sample the master bus mixed over the next [param seconds].
func _heard(seconds: float) -> float:
	var peak: float = 0.0
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		var frames: PackedVector2Array = _capture.get_buffer(_capture.get_frames_available())
		for frame: Vector2 in frames:
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	return peak


## Until no voice plays and the capture is empty.
func _quiet() -> void:
	for _n: int in 120:
		if _feel.voices_playing() == 0:
			break
		await process_frame
	await _frames(2)
	_capture.clear_buffer()


# -- two snaps never alike ---------------------------------------------------------


func _alike() -> void:
	print("\ntwo snaps of one brick never alike")
	var before: int = _feel.played.size()
	for _n: int in 20:
		FeelEvents.fire(FeelEvents.SEAT, {"brick": 0, "part": "3001", "colour": 4})
		await process_frame
	var twins: int = 0
	for n: int in range(before + 1, _feel.played.size()):
		var a: Array = _feel.played[n - 1]
		var b: Array = _feel.played[n]
		if a[0] == b[0] and is_equal_approx(float(a[1]), float(b[1])):
			twins += 1
	_ok(_feel.played.size() - before == 20 and twins == 0,
		"20 snaps in a row, %d played, none the same sound at the same pitch as the one before (%d)" % [
			_feel.played.size() - before, twins])
	var kinds: Dictionary = {}
	for part: Array in [["3001", "brick"], ["3020", "plate"], ["3069b", "tile"], ["2780", "pin"],
			["3705", "axle"], ["3937", "hinge"], ["3641", "tyre"]]:
		kinds[part[0]] = _feel.seat_kind(str(part[0]))
	print("    by the part: %s" % [kinds])
	_ok(kinds.values() == ["brick", "plate", "tile", "pin", "axle", "hinge", "tyre"],
		"...each part seats with its own kind: brick, plate, tile, pin, axle, hinge, tyre")
	_ok(_feel.is_bright(47) and _feel.is_bright(383) and not _feel.is_bright(4),
		"...trans clear and chrome silver ring bright, red does not")
	_ok(_feel.size_pitch("3024") > _feel.size_pitch("3001") and _feel.size_pitch("3001") > _feel.size_pitch("3811"),
		"...a 1 x 1 plate higher than a 2 x 4 brick, a 32 x 32 baseplate lower (%.2f, %.2f, %.2f)" % [
			_feel.size_pitch("3024"), _feel.size_pitch("3001"), _feel.size_pitch("3811")])


# -- the settings ------------------------------------------------------------------


const EVENT_OF: Dictionary = {"snap": &"seat", "lift": &"lift", "refuse": &"refuse", "steps": &"step",
	"undo": &"undo", "save": &"save"}


func _settings() -> void:
	print("\neach kind turned off, then the mute, then the volume at nothing")
	for kind: String in FeelAudio.KINDS:
		await _quiet()
		FeelAudio.set_wants(kind, false)
		var before: int = _feel.played.size()
		_fire(EVENT_OF[kind])
		var off_played: int = _feel.played.size() - before
		await process_frame
		await process_frame
		FeelAudio.set_wants(kind, true)
		_fire(EVENT_OF[kind])
		var on_played: int = _feel.played.size() - before - off_played
		_ok(off_played == 0 and on_played == 1, "%s off: nothing played; on again: played (%d, %d)" % [
			kind, off_played, on_played])
	# The redo is the undo's kind, and the step done the save's.
	FeelAudio.set_wants("undo", false)
	FeelAudio.set_wants("save", false)
	var quiet_before: int = _feel.played.size()
	await process_frame
	_fire(&"redo")
	_fire(&"done")
	_ok(_feel.played.size() == quiet_before, "...redo goes with undo, a step done with save")
	FeelAudio.set_wants("undo", true)
	FeelAudio.set_wants("save", true)
	await _quiet()
	FeelAudio.set_on(false)
	var before_mute: int = _feel.played.size()
	for event: StringName in FeelEvents.ALL:
		_fire(event)
		await process_frame
	var muted: int = _feel.played.size() - before_mute
	var heard: float = await _heard(0.3)
	_ok(muted == 0 and heard < 0.001, "the mute: all %d events, nothing played, the mixer silent (%.4f)" % [
		FeelEvents.ALL.size(), heard])
	FeelAudio.set_on(true)
	FeelAudio.set_volume(0.0)
	var before_volume: int = _feel.played.size()
	_fire(&"seat")
	_ok(_feel.played.size() == before_volume, "the volume at nothing: nothing played")
	FeelAudio.set_volume(0.3)
	await process_frame
	_fire(&"seat")
	_ok(_feel.played.size() == before_volume + 1, "...back at 30%: played again")
	# The command and the status line's speaker are the one setting.
	var shell: Shell = _main.get("_shell")
	shell.run("sound")
	await _frames(2)
	var bar_said: bool = FeelAudio.on()
	var status: StatusBar = shell.status
	var speaker_off: bool = status != null and status.mute.tooltip_text.begins_with("Sound is off")
	shell.run("sound")
	await _frames(2)
	_ok(not bar_said and FeelAudio.on() and (status == null or speaker_off),
		"Tools, Sound mutes and unmutes it, the status line's speaker crossed meanwhile%s" % (
			"" if status != null else " (no status line found)"))
	_ok(shell.command("sound") != null and shell.command("sound").checked() == 1
		and shell.command("sound_settings") != null,
		"...Sound (ticked) and Sound and touch… are in the command registry")


## [param event] fired as its act fires it, a frame apart from the last.
func _fire(event: StringName) -> void:
	FeelEvents.fire(event, {"brick": 0, "part": "3001", "colour": 4} if event == &"seat" else {})


# -- 100 snaps ---------------------------------------------------------------------


func _hundred() -> void:
	print("\n100 snaps in a row, one a frame")
	await _quiet()
	var before: int = _feel.played.size()
	_feel.most_voices = 0
	_feel.longest_play_us = 0
	var most_now: int = 0
	var longest_frame: float = 0.0
	for _n: int in 100:
		var began: int = Time.get_ticks_usec()
		FeelEvents.fire(FeelEvents.SEAT, {"brick": 0, "part": "3001", "colour": 4})
		longest_frame = maxf(longest_frame, (Time.get_ticks_usec() - began) / 1000.0)
		most_now = maxi(most_now, _feel.voices_playing())
		await process_frame
	var count: int = _feel.played.size() - before
	_ok(count == 100, "all 100 played (%d)" % count)
	_ok(most_now <= FeelAudio.VOICES and _feel.most_voices <= FeelAudio.VOICES,
		"...never more than %d voices at once (%d)" % [FeelAudio.VOICES, maxi(most_now, _feel.most_voices)])
	_ok(longest_frame < 16.0 and _feel.longest_play_us < 16000,
		"...no frame gave the sound more than 16 ms: the longest %.3f ms" % longest_frame)
	# A burst in one frame: one sound, not a hundred.
	await _quiet()
	var burst: int = _feel.played.size()
	for _n: int in 100:
		FeelEvents.fire(FeelEvents.SEAT, {"brick": 0, "part": "3001", "colour": 4})
	_ok(_feel.played.size() - burst == 1, "...100 in one frame (a paste) is one snap (%d)" % (
		_feel.played.size() - burst))


# -- a phone's buzz ----------------------------------------------------------------


func _touch() -> void:
	print("\na phone's buzz, and none on the desktop")
	await _frames(2)
	_feel.buzzed.clear()
	for event: StringName in [&"seat", &"refuse", &"step"]:
		_fire(event)
		await _frames(3)
	_ok(_feel.buzzed.is_empty(), "the desktop: no buzz (%s)" % [_feel.buzzed])
	var was: int = Phone._on
	Phone._on = 1
	for event: StringName in [&"seat", &"refuse", &"step", &"undo", &"save"]:
		_fire(event)
		await _frames(3)
	_ok(_feel.buzzed == ["tap", "double", "tick"],
		"a phone: a tap on a seat, two on a refusal, a tick on a step, nothing on undo or save (%s)" % [
			_feel.buzzed])
	_feel.buzzed.clear()
	FeelAudio.set_touch(false)
	_fire(&"seat")
	await _frames(3)
	_ok(_feel.buzzed.is_empty(), "...Touch off: no buzz")
	FeelAudio.set_touch(true)
	_feel.buzzed.clear()
	FeelAudio.set_on(false)
	_fire(&"seat")
	await _frames(3)
	_ok(_feel.buzzed == ["tap"], "...sound off, touch on: the buzz still (%s)" % [_feel.buzzed])
	FeelAudio.set_on(true)
	ShellPrefs.put("haptics", "")
	Phone._on = was


# -- the model's bytes -------------------------------------------------------------


func _bytes() -> void:
	print("\nthe model's bytes, sound on and sound off")
	var heard_sum: String = await _build_and_hash()
	FeelAudio.set_on(false)
	FeelAudio.set_touch(false)
	var quiet_sum: String = await _build_and_hash()
	FeelAudio.set_on(true)
	ShellPrefs.put("haptics", "")
	_ok(not heard_sum.is_empty() and heard_sum == quiet_sum,
		"the same placements, a lift, a turn, an undo and a redo: one model, by sha256 (%s)" % heard_sum.left(16))


func _build_and_hash() -> String:
	var verbs: EditVerbs = _main.get("_verbs")
	_world.clear()
	_builder.lattice.clear()
	_builder.forget_history()
	# The part in hand as a first click has it: the last run's turn kept.
	_builder.held_rotation = 0
	_builder.held_face = "up"
	await _frames(2)
	var parts: Array = [["3001", 4, 0.0], ["3020", 1, 80.0], ["3069b", 47, 160.0], ["3001", 383, 240.0]]
	for part: Array in parts:
		_builder.held_part = str(part[0])
		_builder.held_color = int(part[1])
		_builder.update_preview(Vector3(float(part[2]), 400.0, 40.0), Vector3.DOWN)
		_builder.place()
		await process_frame
	_builder.held_part = "3001"
	_builder.update_preview(Vector3(0.0, 400.0, 120.0), Vector3.DOWN)
	_builder.rotate_held(1)
	_builder.update_preview(Vector3(0.0, 400.0, 120.0), Vector3.DOWN)
	_builder.place()
	await verbs.press("undo")
	await verbs.press("redo")
	await _frames(4)
	var text: String = (_main.get("_store") as ModelStore).call("_model_text", false)
	_texts.append(text)
	var file := FileAccess.open(ProjectSettings.globalize_path(_out.path_join("model_%d.ldr" % _texts.size())),
		FileAccess.WRITE)
	if file != null:
		file.store_string(text)
	return text.sha256_text() if _world.brick_count() == 5 else ""


var _texts: Array[String] = []


# -- the recording -----------------------------------------------------------------


func _recording() -> void:
	print("\na recording of the sounds in turn")
	await _quiet()
	_record.set_recording_active(true)
	var plan: Array = [
		["seat", {"part": "3001", "colour": 4}], ["seat", {"part": "3001", "colour": 1}],
		["seat", {"part": "3020", "colour": 14}], ["seat", {"part": "3024", "colour": 15}],
		["seat", {"part": "3069b", "colour": 72}], ["seat", {"part": "2780", "colour": 0}],
		["seat", {"part": "3705", "colour": 0}], ["seat", {"part": "3937", "colour": 71}],
		["seat", {"part": "3641", "colour": 0}], ["seat", {"part": "3001", "colour": 47}],
		["seat", {"part": "3020", "colour": 383}], ["seat", {"part": "3811", "colour": 2}],
		["lift", {"part": "3001"}], ["lift", {"part": "3024"}], ["refuse", {}],
		["step", {}], ["step", {}], ["step", {}], ["step", {}], ["undo", {}], ["redo", {}],
		["done", {}], ["save", {}],
	]
	var gaps: Dictionary = {"step": 0.09, "save": 0.9, "done": 0.7}
	for item: Array in plan:
		FeelEvents.fire(StringName(str(item[0])), item[1])
		await create_timer(float(gaps.get(item[0], 0.42))).timeout
	await create_timer(0.3).timeout
	_record.set_recording_active(false)
	var made: AudioStreamWAV = _record.get_recording()
	var path: String = ProjectSettings.globalize_path(_out.path_join("sounds.wav"))
	var wrote: int = made.save_to_wav(path) if made != null else ERR_CANT_CREATE
	var seconds: float = float(made.data.size()) / 4.0 / AudioServer.get_mix_rate() if made != null else 0.0
	_ok(wrote == OK and seconds > 8.0, "%s: %.1f s of the sounds in turn" % [path, seconds])


# -- the rest ----------------------------------------------------------------------


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _ok(passed: bool, line: String) -> bool:
	_checks += 1
	if not passed:
		_failures += 1
	print("  %s  %s" % ["ok  " if passed else "FAIL", line])
	return passed


func _finish() -> void:
	FeelAudio.heard_by_a_check = false
	print("\nfeel_audio_probe: %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
