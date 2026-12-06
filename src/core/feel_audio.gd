## Building you can hear and feel: a part snapping on, a part lifted, a spot
## refused, a hinge's notches, an undo, a save. The owner, 12-06: "an
## appealing audio tactile addition as a feature too where pertinent...
## (configurable feature obviously)". It should feel like snapping real
## bricks, never like a toy or a game: short, quiet, made of what plastic
## sounds like, and only where a hand acts. Nothing on hover, menus or typing.
##
## It answers [FeelEvents]: each event plays its sound from a bank made at
## start ([FeelSynth]), shaped by the part (pitch by its size, a brighter
## attack for trans and chrome, a thud for rubber, a little off its pitch
## each time), and on a phone a buzz: a light tap as a part seats, two as one
## is refused, a tick per step of a turn.
##
## Settings, Sound and touch ([SoundSettings]) and the status line's mute
## set it, kept on this device (ShellPrefs): sound on or off and its volume,
## each kind on or off, touch on or off. Out of the box: sound on, quiet;
## touch on for a phone, unless motion is to be kept down (Settings, Reduce
## motion, or the browser's own). The system's volume and silent switch still
## have their say: in a browser the page asks for the "ambient" kind of sound
## (navigator.audioSession), which a phone's silent switch mutes and which
## never stops the person's music.
##
## The bank is made a few samples at a time in idle frames, the snaps first;
## a sound wanted before its turn is made then. Played, a sound is handed to
## a voice at once (never made on the audio thread), at most [constant
## VOICES] at once: a fifth takes the oldest's. On the desktop the voices are
## the engine's players. In a browser the engine has no audio driver (no
## AudioContext before anyone clicks, and no mixing thread on a phone's
## battery: project.godot), so the page plays them (window.bwFeel): the bank
## handed over once, an AudioContext made at the person's first press, as a
## browser asks.
##
## A check (--script) hears nothing unless it asks ([member heard_by_a_check]):
## two hundred windowed probes put parts down on the box's speakers otherwise.
class_name FeelAudio
extends Node

## At most this many sounds at once.
const VOICES := 4
## The kinds of sound, as Settings names them, and the events each is.
const KINDS: Array[String] = ["snap", "lift", "refuse", "steps", "undo", "save"]
const KIND_OF: Dictionary = {&"seat": "snap", &"lift": "lift", &"refuse": "refuse", &"step": "steps",
	&"undo": "undo", &"redo": "undo", &"save": "save", &"done": "save"}
## Ticks closer than this are one: a ring dragged fast past 1° stops.
const TICK_MS := 30
## How long the bank may take of a frame, µs.
const BUDGET_US := 1500
## Samples made between looks at the clock.
const SLICE := 384
## A tap, a tick and two taps, ms (the gap in a pattern is still).
const BUZZ: Dictionary = {"tap": [12], "tick": [6], "double": [14, 70, 14]}

## Set by a check that wants it played (feel_audio_probe).
static var heard_by_a_check: bool = false

## The part library, to know what a part seated is.
var library: PartLibrary

## The bank: a sound's name -> its samples (PackedFloat32Array).
var bank: Dictionary = {}
## The desktop's streams of them.
var _streams: Dictionary = {}
var _todo: PackedStringArray = PackedStringArray()
var _job: FeelSynth.Job = null
var _voices: Array[AudioStreamPlayer] = []
var _started_us: PackedInt64Array = PackedInt64Array()
## The page's player, in a browser.
var _page: JavaScriptObject = null
## Sounds handed to the page.
var _on_page: Dictionary = {}
## The event each kind last played in, by frame: one sound of a kind a frame.
var _played_in: Dictionary = {}
var _last_tick_ms: int = -1000
var _last_variant: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _frames_waited: int = 0

## For the checks: what was played (name, pitch, dB, frame, µs) and buzzed
## (pattern), the most voices at once, the longest any frame spent here
## (µs) in the bank's making and in playing.
var played: Array = []
var buzzed: Array = []
var most_voices: int = 0
var longest_make_us: int = 0
var longest_play_us: int = 0


## The app's own, for Settings to play a sample on.
static var _live: WeakRef = null


## [param event]'s sound played as the app would play it, for Settings,
## Sound and touch to be heard as it is set: a 2 x 4 brick for a snap.
static func sample(event: StringName) -> void:
	var live: FeelAudio = _live.get_ref() as FeelAudio if _live != null else null
	if live != null:
		live._on_event(event, {"part": "3001", "colour": 4} if event == &"seat" else {})


func _ready() -> void:
	_rng.randomize()
	_live = weakref(self)
	FeelEvents.hub().fired.connect(_on_event)
	if not heard():
		set_process(false)
		return
	_todo = FeelSynth.names()
	if OS.has_feature("web"):
		_start_page()
	else:
		for n: int in VOICES:
			var voice := AudioStreamPlayer.new()
			voice.name = "Voice%d" % n
			add_child(voice)
			_voices.append(voice)
			_started_us.append(0)


## Whether sound is made in this run at all: never under a check that did
## not ask, nor in a shared model's viewer's frozen layout.
static func heard() -> bool:
	return heard_by_a_check or not OS.get_cmdline_args().has("--script")


# -- what the person chose ---------------------------------------------------------


## Settings, Sound and touch, Sound: on out of the box.
static func on() -> bool:
	return bool(ShellPrefs.value("sound"))


static func set_on(want: bool) -> void:
	ShellPrefs.put("sound", want)
	FeelEvents.hub().changed.emit()


## Its volume, 0 to 1.
static func volume() -> float:
	return clampf(float(ShellPrefs.value("sound_volume")), 0.0, 1.0)


static func set_volume(to: float) -> void:
	ShellPrefs.put("sound_volume", clampf(to, 0.0, 1.0))
	FeelEvents.hub().changed.emit()


## Whether [param kind] (one of [constant KINDS]) sounds.
static func wants(kind: String) -> bool:
	return not (ShellPrefs.value("sounds_off") as Array).has(kind)


static func set_wants(kind: String, want: bool) -> void:
	var off: Array = (ShellPrefs.value("sounds_off") as Array).duplicate()
	off.erase(kind)
	if not want:
		off.append(kind)
	ShellPrefs.put("sounds_off", off)
	FeelEvents.hub().changed.emit()


## Settings, Sound and touch, Touch: on a device that can buzz, whether it
## does. Chosen, as chosen; else on, unless motion is to be kept down.
static func touch() -> bool:
	var chosen: String = str(ShellPrefs.value("haptics"))
	if not chosen.is_empty():
		return chosen == "on"
	return not ShellPrefs.reduce_motion() and not _browser_reduces_motion()


static func set_touch(want: bool) -> void:
	ShellPrefs.put("haptics", "on" if want else "off")
	FeelEvents.hub().changed.emit()


## Whether this device is held in the hand, a phone or a tablet: the only
## ones a buzz is asked of. A desktop's browser and a desktop are not.
static func handheld() -> bool:
	return Phone.on() or OS.has_feature("mobile")


static func _browser_reduces_motion() -> bool:
	if not OS.has_feature("web"):
		return false
	if _reduces < 0:
		_reduces = 1 if bool(JavaScriptBridge.eval(
			"matchMedia('(prefers-reduced-motion: reduce)').matches", true)) else 0
	return _reduces == 1


## The browser's prefers-reduced-motion, read once: -1 until it is.
static var _reduces: int = -1


# -- the events --------------------------------------------------------------------


func _on_event(event: StringName, detail: Dictionary) -> void:
	if not KIND_OF.has(event):
		return
	var began: int = Time.get_ticks_usec()
	var kind: String = KIND_OF[event]
	# One of a kind a frame (a paste's twenty parts are one snap), and ticks
	# no closer than the ear tells apart.
	var frame: int = Engine.get_process_frames()
	if int(_played_in.get(event, -1)) == frame:
		return
	var now: int = Time.get_ticks_msec()
	if event == &"step" and now - _last_tick_ms < TICK_MS:
		return
	var buzzed_now: bool = _buzz_for(event)
	var sounds: bool = heard() and on() and wants(kind) and volume() > 0.0
	if sounds:
		var sound: Array = _sound_for(event, detail)
		_play(str(sound[0]), float(sound[1]), float(sound[2]))
	if sounds or buzzed_now:
		_played_in[event] = frame
		if event == &"step":
			_last_tick_ms = now
	longest_play_us = maxi(longest_play_us, Time.get_ticks_usec() - began)


## The sound for [param event]: [its group's name, pitch, dB over its gain].
func _sound_for(event: StringName, detail: Dictionary) -> Array:
	var pitch: float = _rng.randf_range(0.975, 1.025)
	var louder: float = _rng.randf_range(-1.0, 1.0)
	match event:
		&"seat":
			var part: String = str(detail.get("part", ""))
			var colour: int = int(detail.get("colour", -1))
			var kind: String = seat_kind(part, colour)
			var bright: bool = kind != "tyre" and is_bright(colour)
			pitch *= size_pitch(part)
			return ["seat_%s%s" % [kind, "_bright" if bright else ""], pitch, louder]
		&"lift":
			return ["lift", pitch * size_pitch(str(detail.get("part", ""))), louder]
		&"step":
			return ["tick", pitch, louder]
		&"save", &"done":
			# A chime keeps its notes: barely off them.
			return [str(event), _rng.randf_range(0.995, 1.005), louder * 0.5]
	return [str(event), pitch, louder * 0.5]


## How a part seats, by what it is: one of [constant FeelSynth.SEATS].
func seat_kind(part: String, colour: int = -1) -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	var name: String = info.name.to_lower() if info != null else ""
	var category: String = info.category.to_lower() if info != null else ""
	var rubber: bool = colour >= 0 and library != null and library.color(colour) != null \
		and library.color(colour).drawn_as == PartLibrary.BrickColor.Finish.RUBBER
	if rubber or name.begins_with("tyre") or name.begins_with("tire") or category == "tyre":
		return "tyre"
	for pin: String in ["technic pin", "technic axle pin", "technic friction pin"]:
		if name.begins_with(pin):
			return "pin"
	for axle: String in ["technic axle", "axle", "technic bush"]:
		if name.begins_with(axle):
			return "axle"
	if name.begins_with("hinge") or category == "hinge":
		return "hinge"
	if name.begins_with("tile") or category == "tile":
		return "tile"
	if name.begins_with("plate") or name.begins_with("wedge plate") or category == "plate":
		return "plate"
	return "brick"


## Whether [param colour] rings bright: trans, chrome or metal.
func is_bright(colour: int) -> bool:
	if colour < 0 or library == null:
		return false
	var found: PartLibrary.BrickColor = library.color(colour)
	if found == null:
		return false
	return found.is_transparent() or found.drawn_as == PartLibrary.BrickColor.Finish.CHROME \
		or found.drawn_as == PartLibrary.BrickColor.Finish.METAL


## A part's pitch by its size: a 1 x 1 plate higher, a big plate lower.
func size_pitch(part: String) -> float:
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	if info == null or info.size == Vector3.ZERO:
		return 1.0
	var across: float = pow(maxf(1.0, info.size.x) * maxf(1.0, info.size.y) * maxf(1.0, info.size.z),
		1.0 / 3.0)
	return clampf(pow(35.0 / across, 0.25), 0.72, 1.3)


# -- playing ----------------------------------------------------------------------


## Play [param group] ("seat_brick", "tick") at [param pitch], [param louder]
## dB over its gain and the volume: one of its variants, not the last one.
func _play(group: String, pitch: float, louder: float) -> void:
	var variants: int = FeelSynth.VARIANTS if group.begins_with("seat_") or group in ["lift", "tick"] \
		else 1
	var variant: int = 0
	if variants > 1:
		variant = (int(_last_variant.get(group, 0)) + 1 + _rng.randi_range(0, variants - 2)) % variants
	_last_variant[group] = variant
	var name: String = "%s_%d" % [group, variant]
	if not bank.has(name):
		_make_now(name)
	var db: float = linear_to_db(volume()) + float(FeelSynth.GAIN_DB.get(FeelSynth.group_of(name), 0.0)) \
		+ louder
	played.append([name, pitch, db, Engine.get_process_frames(), Time.get_ticks_usec()])
	if played.size() > 400:
		played = played.slice(-200)
	if _page != null:
		_to_page(name)
		_page.call("play", name, pitch, db_to_linear(db))
		return
	if _voices.is_empty():
		return
	# A free voice, or the one that began longest ago.
	var pick: int = 0
	for n: int in _voices.size():
		if not _voices[n].playing:
			pick = n
			break
		if _started_us[n] < _started_us[pick]:
			pick = n
	var voice: AudioStreamPlayer = _voices[pick]
	voice.stream = _streams[name]
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()
	_started_us[pick] = Time.get_ticks_usec()
	most_voices = maxi(most_voices, voices_playing())


## How many voices sound now.
func voices_playing() -> int:
	var count: int = 0
	for voice: AudioStreamPlayer in _voices:
		if voice.playing:
			count += 1
	return count


## The voices, for a check.
func voices() -> Array[AudioStreamPlayer]:
	return _voices


# -- the touch ---------------------------------------------------------------------


## The buzz for [param event] on a device held in the hand, if any; whether
## one was asked for.
func _buzz_for(event: StringName) -> bool:
	var pattern: String = {&"seat": "tap", &"refuse": "double", &"step": "tick"}.get(event, "")
	if pattern.is_empty() or not heard() or not handheld() or not touch():
		return false
	buzzed.append(pattern)
	var times: Array = BUZZ[pattern]
	if OS.has_feature("web"):
		JavaScriptBridge.eval("navigator.vibrate && navigator.vibrate(%s)" % JSON.stringify(times))
		return true
	Input.vibrate_handheld(int(times[0]), 0.5)
	if times.size() >= 3:
		get_tree().create_timer((float(times[0]) + float(times[1])) / 1000.0).timeout.connect(
			Input.vibrate_handheld.bind(int(times[2]), 0.5))
	return true


# -- the bank ----------------------------------------------------------------------


## The bank made in the idle of frames once the window has settled: a
## slice at a time, never more than [constant BUDGET_US] of a frame.
func _process(_delta: float) -> void:
	_frames_waited += 1
	if _frames_waited < 30:
		return
	var until: int = Time.get_ticks_usec() + BUDGET_US
	var began: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() < until:
		if _job == null:
			while not _todo.is_empty() and bank.has(_todo[0]):
				_todo.remove_at(0)
			if _todo.is_empty():
				set_process(false)
				break
			_job = FeelSynth.job(_todo[0])
			_todo.remove_at(0)
		if _job.run(SLICE):
			_keep(_job)
			_job = null
	longest_make_us = maxi(longest_make_us, Time.get_ticks_usec() - began)


## Whether the whole bank is made.
func ready_to_play() -> bool:
	return _todo.is_empty() and _job == null


## [param name] made whole now: wanted before the bank came to it.
func _make_now(name: String) -> void:
	var made: FeelSynth.Job = _job if _job != null and _job.name == name else FeelSynth.job(name)
	made.run_all()
	_keep(made)
	if made == _job:
		_job = null


func _keep(made: FeelSynth.Job) -> void:
	bank[made.name] = made.out
	_pcm[made.name] = made.pcm
	if _page != null:
		_to_page(made.name)
		return
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = FeelSynth.RATE
	stream.stereo = false
	stream.data = made.pcm
	_streams[made.name] = stream


## Each sound's 16-bit samples, as made.
var _pcm: Dictionary = {}


# -- the page's player, in a browser ----------------------------------------------


## The page's player: an AudioContext made at the first press (before it a
## browser refuses one, and says so in the console), the "ambient" kind of
## sound, and at most [constant VOICES] at once.
const PAGE_PLAYER := """
(function () {
  if (window.bwFeel) return;
  const feel = {ctx: null, wanted: {}, made: {}, voices: [], plays: 0, presses: 0};
  const start = function () {
    feel.presses += 1;
    if (feel.ctx) { if (feel.ctx.state === 'suspended') feel.ctx.resume(); return; }
    const Context = window.AudioContext || window.webkitAudioContext;
    if (!Context) return;
    try { if (navigator.audioSession) navigator.audioSession.type = 'ambient'; } catch (e) {}
    try { feel.ctx = new Context({latencyHint: 'interactive'}); } catch (e) { return; }
    for (const name in feel.wanted) feel.make(name);
  };
  for (const kind of ['pointerdown', 'pointerup', 'touchend', 'keydown', 'mousedown'])
    window.addEventListener(kind, start, {capture: true, passive: true});
  feel.add = function (name, base64, rate) {
    feel.wanted[name] = [base64, rate];
    if (feel.ctx) feel.make(name);
  };
  feel.make = function (name) {
    const kept = feel.wanted[name];
    const bytes = Uint8Array.from(atob(kept[0]), (c) => c.charCodeAt());
    const samples = new Int16Array(bytes.buffer);
    const buffer = feel.ctx.createBuffer(1, samples.length, kept[1]);
    const mono = 0;
    const out = buffer.getChannelData(mono);
    for (let n = 0; n < samples.length; n++) out[n] = samples[n] / 32768;
    feel.made[name] = buffer;
    delete feel.wanted[name];
  };
  feel.play = function (name, rate, gain) {
    const ctx = feel.ctx;
    if (!ctx || ctx.state !== 'running' || !feel.made[name]) return 0;
    const now = ctx.currentTime;
    feel.voices = feel.voices.filter((v) => v.end > now);
    while (feel.voices.length >= %d) {
      const oldest = feel.voices.shift();
      try { oldest.source.stop(); } catch (e) {}
    }
    const source = ctx.createBufferSource();
    source.buffer = feel.made[name];
    source.playbackRate.value = rate;
    const level = ctx.createGain();
    level.gain.value = gain;
    source.connect(level).connect(ctx.destination);
    source.start();
    feel.voices.push({source: source, end: now + source.buffer.duration / rate});
    feel.plays += 1;
    feel.most = Math.max(feel.most || 0, feel.voices.length);
    return 1;
  };
  window.bwFeel = feel;
})();
"""


func _start_page() -> void:
	JavaScriptBridge.eval(PAGE_PLAYER % VOICES, true)
	_page = JavaScriptBridge.get_interface("bwFeel")


## [param name] handed to the page, once.
func _to_page(name: String) -> void:
	if _page == null or _on_page.has(name) or not bank.has(name):
		return
	_on_page[name] = true
	_page.call("add", name, Marshalls.raw_to_base64(_pcm[name]), FeelSynth.RATE)
