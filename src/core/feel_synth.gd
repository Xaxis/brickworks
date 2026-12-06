## The sounds of building, made here from nothing: no recording, no file to
## fetch, no licence. Each is a few short layers summed (FeelAudio plays them):
##
## - a mode: a damped sine, the ring of a shell of ABS struck, its pitch,
##   loudness and how fast it dies; a few of them at once are a part's body;
## - a burst: white noise through a low and a high pass, the tick of plastic
##   meeting plastic in its first millisecond;
## - a band: noise through a band pass that can sweep, the rasp of a pin or
##   an axle sliding home, the air of a part lifted, the brush of an undo.
##
## A snap is a short burst over a part's body, and a second, quieter one a
## few milliseconds later as the studs go fully home: a real 2 x 4 seated on
## another is two clicks that close together. A plate is higher and quicker
## than a brick, a tile one smooth click, a Technic pin a rasp and a crisp
## snick, an axle a longer rasp and a dull stop, a hinge a dry double click,
## a rubber tyre a soft thud. Trans and chrome plastic rings brighter: modes
## added high. Each sound is made twice, its modes detuned and its noise
## seeded apart, and played a little off its pitch each time (FeelAudio), so
## two snaps never sound alike.
##
## A [FeelSynth.Job] makes one sound in slices, any number of samples at a
## time, so the bank is made in the idle of a few dozen frames and never in
## one long one, on a phone's browser as on the desktop.
class_name FeelSynth
extends RefCounted

## Samples a second: room for the brightest mode (7.9 kHz) twice over.
const RATE := 32000

## How a part seats, by what it is (FeelAudio.seat_kind).
const SEATS: Array[String] = ["brick", "plate", "tile", "pin", "axle", "hinge", "tyre"]

## Made twice each, for the variation between two of them.
const VARIANTS := 2

## Each sound's own loudness against the others', dB, as FeelAudio plays it:
## the snap the loudest, the ticks and the lift under it, the chimes soft.
const GAIN_DB: Dictionary = {"seat": 0.0, "lift": -8.0, "refuse": -4.0, "tick": -10.0,
	"undo": -7.0, "redo": -7.0, "save": -6.0, "done": -8.0}

## What each peaks at once made, before its gain and the volume: room left
## for four at once.
const PEAK := 0.5


## Every sound's name, the snaps first (the first a person hears), each
## variant its own: "seat_brick_0", "seat_brick_bright_1", "lift_0".
static func names() -> PackedStringArray:
	var out := PackedStringArray()
	for bright: bool in [false, true]:
		for kind: String in SEATS:
			if bright and kind == "tyre":
				continue
			for n: int in VARIANTS:
				out.append("seat_%s%s_%d" % [kind, "_bright" if bright else "", n])
	for other: String in ["lift", "refuse", "tick", "undo", "redo", "save", "done"]:
		for n: int in (VARIANTS if other in ["lift", "tick"] else 1):
			out.append("%s_%d" % [other, n])
	return out


## The group a sound is played at the gain of ([constant GAIN_DB]).
static func group_of(name: String) -> String:
	return name.get_slice("_", 0)


## One sound being made, a slice at a time: its layers summed, then brought
## to [constant PEAK] with its last 3 ms faded (so its end is no click of its
## own) and written as 16-bit samples, each a slice at a time too.
class Job extends RefCounted:
	var name: String
	var out := PackedFloat32Array()
	## The same as 16-bit samples, as AudioStreamWAV and the browser take
	## them, once all of it is made.
	var pcm := PackedByteArray()
	var layers: Array = []
	var at: int = 0
	var rng := RandomNumberGenerator.new()
	var _peak: float = 0.0
	var _written: int = 0

	## Up to [param count] samples more of the work; true once it is done.
	func run(count: int) -> bool:
		if at < out.size():
			var end: int = mini(at + count, out.size())
			for layer: Dictionary in layers:
				match str(layer["kind"]):
					"mode":
						FeelSynth._mode(out, layer, at, end)
					"burst":
						FeelSynth._burst(out, layer, at, end, rng)
					"band":
						FeelSynth._band(out, layer, at, end, rng)
			for n: int in range(at, end):
				_peak = maxf(_peak, absf(out[n]))
			at = end
			return false
		if pcm.size() != out.size() * 2:
			pcm.resize(out.size() * 2)
		var gain: float = PEAK / _peak if _peak > 0.0 else 1.0
		var fade: int = mini(out.size(), int(0.003 * RATE))
		var last: int = mini(_written + count, out.size())
		for n: int in range(_written, last):
			var tail: int = out.size() - 1 - n
			var value: float = out[n] * gain * (float(tail) / float(fade) if tail < fade else 1.0)
			out[n] = value
			pcm.encode_s16(n * 2, clampi(roundi(value * 32767.0), -32768, 32767))
		_written = last
		return _written >= out.size()

	## The rest of it, now.
	func run_all() -> void:
		while not run(out.size()):
			pass


## The job that makes [param name] (one of [method names]).
static func job(name: String) -> Job:
	var made := Job.new()
	made.name = name
	var variant: int = int(name.get_slice("_", name.get_slice_count("_") - 1))
	var base: String = name.trim_suffix("_%d" % variant)
	made.rng.seed = hash(name) & 0x7fffffff
	var detune := RandomNumberGenerator.new()
	detune.seed = (hash(base) + 7919 * variant) & 0x7fffffff
	var seconds: float = _recipe(base, made.layers, detune if variant > 0 else null)
	made.out.resize(int(ceilf(seconds * RATE)))
	made.out.fill(0.0)
	return made


## The whole of [param name], made now: for a check, and for a sound wanted
## before the bank came to it.
static func make(name: String) -> PackedFloat32Array:
	var made: Job = job(name)
	made.run_all()
	return made.out


## 16-bit samples of [param samples], as AudioStreamWAV and the browser take
## them.
static func pcm16(samples: PackedFloat32Array) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for n: int in samples.size():
		data.encode_s16(n * 2, clampi(roundi(samples[n] * 32767.0), -32768, 32767))
	return data


## The loudest sample's size, and the root mean square, of [param samples].
static func level(samples: PackedFloat32Array) -> Vector2:
	var peak: float = 0.0
	var sum: float = 0.0
	for value: float in samples:
		peak = maxf(peak, absf(value))
		sum += value * value
	return Vector2(peak, sqrt(sum / maxf(1.0, float(samples.size()))))


# -- the recipes -------------------------------------------------------------------


## [param base]'s layers into [param layers]; its length in seconds.
## [param detune]: the second variant's ear, each mode a little off.
static func _recipe(base: String, layers: Array, detune: RandomNumberGenerator) -> float:
	if base.begins_with("seat_"):
		var kind: String = base.trim_prefix("seat_").trim_suffix("_bright")
		var seconds: float = _seat(kind, layers, detune)
		if base.ends_with("_bright") and kind != "tyre":
			# Trans and chrome: harder and glassier, rung high, a little longer.
			var at: float = _click_at(kind)
			_modes(layers, at, [[5900.0, 0.32, 0.004], [7800.0, 0.22, 0.003],
				[4400.0, 0.10, 0.022]], detune)
			layers.append(_burst_layer(at, 0.22, 0.0006, 5000.0, 0.0))
			seconds = maxf(seconds, at + 0.07)
		return seconds
	match base:
		"lift":
			# Studs letting go: a soft, dull tick, and the air of a part
			# coming up off them.
			layers.append(_burst_layer(0.0, 0.32, 0.004, 300.0, 1800.0))
			_modes(layers, 0.0005, [[1300.0, 0.45, 0.005], [2300.0, 0.18, 0.003]], detune)
			layers.append(_band_layer(0.002, 0.05, 0.14, 600.0, 1900.0, 1.4, "swell", 0.0))
			return 0.07
		"refuse":
			# Two dull knocks, the second lower: the spot is taken.
			_knock(layers, 0.0, 210.0, 1.0, detune)
			_knock(layers, 0.075, 165.0, 0.8, detune)
			return 0.22
		"tick":
			# One notch of a ratchet: tiny, dry, high.
			_modes(layers, 0.0, [[3300.0, 1.0, 0.0016], [5600.0, 0.4, 0.001]], detune)
			layers.append(_burst_layer(0.0, 0.4, 0.0004, 4000.0, 0.0))
			return 0.014
		"undo":
			layers.append(_band_layer(0.0, 0.12, 0.6, 2200.0, 700.0, 2.5, "swell", 0.0))
			_glide(layers, 980.0, 620.0, 0.12, 0.12)
			return 0.13
		"redo":
			layers.append(_band_layer(0.0, 0.12, 0.6, 700.0, 2200.0, 2.5, "swell", 0.0))
			_glide(layers, 620.0, 980.0, 0.12, 0.12)
			return 0.13
		"save":
			# A fifth, soft, a bell's partials over each note.
			_bell(layers, 0.0, 784.0, 1.0, 0.36)
			_bell(layers, 0.07, 1175.0, 0.8, 0.36)
			return 0.5
		"done":
			_bell(layers, 0.0, 1046.5, 0.85, 0.24)
			return 0.34
	push_error("no sound is called %s" % base)
	return 0.01


## A part seated, by [param kind]: its layers; its length.
static func _seat(kind: String, layers: Array, detune: RandomNumberGenerator) -> float:
	match kind:
		"brick":
			layers.append(_burst_layer(0.0, 0.5, 0.0012, 2500.0, 0.0))
			_modes(layers, 0.0, [[1850.0, 1.0, 0.009], [3350.0, 0.55, 0.005], [960.0, 0.35, 0.014],
				[5200.0, 0.25, 0.0025]], detune)
			# The studs fully home.
			var home: float = 0.0065 + (detune.randf_range(-0.0008, 0.0008) if detune != null else 0.0)
			layers.append(_burst_layer(home, 0.28, 0.0009, 2800.0, 0.0))
			_modes(layers, home, [[2050.0, 0.5, 0.006], [3600.0, 0.3, 0.004]], detune)
			return 0.075
		"plate":
			layers.append(_burst_layer(0.0, 0.5, 0.001, 3000.0, 0.0))
			_modes(layers, 0.0, [[2450.0, 1.0, 0.006], [4300.0, 0.5, 0.0035], [1350.0, 0.3, 0.009],
				[6400.0, 0.22, 0.002]], detune)
			var home: float = 0.004 + (detune.randf_range(-0.0006, 0.0006) if detune != null else 0.0)
			layers.append(_burst_layer(home, 0.22, 0.0007, 3200.0, 0.0))
			_modes(layers, home, [[2700.0, 0.4, 0.004]], detune)
			return 0.055
		"tile":
			layers.append(_burst_layer(0.0, 0.35, 0.0015, 1800.0, 9000.0))
			_modes(layers, 0.0, [[2150.0, 0.9, 0.005], [1150.0, 0.4, 0.008], [3800.0, 0.3, 0.003]],
				detune)
			return 0.05
		"pin":
			# Pushed in against its ridges, then home with a snick.
			layers.append(_band_layer(0.0, 0.014, 0.35, 4200.0, 4600.0, 1.2, "rise", 0.0))
			var at: float = _click_at("pin")
			layers.append(_burst_layer(at, 0.6, 0.0008, 3500.0, 0.0))
			_modes(layers, at, [[3700.0, 1.0, 0.004], [2050.0, 0.6, 0.007], [6100.0, 0.3, 0.002]],
				detune)
			return 0.065
		"axle":
			# Slid along its cross, ridged, to a dull stop.
			layers.append(_band_layer(0.0, 0.024, 0.32, 2300.0, 2000.0, 0.9, "rise", 380.0))
			var at: float = _click_at("axle")
			layers.append(_burst_layer(at, 0.3, 0.0012, 1500.0, 0.0))
			_modes(layers, at, [[1650.0, 0.8, 0.007], [880.0, 0.5, 0.011]], detune)
			return 0.08
		"hinge":
			for n: int in 2:
				var at: float = 0.009 * n
				var amp: float = 1.0 if n == 0 else 0.75
				layers.append(_burst_layer(at, 0.5 * amp, 0.0008, 3000.0, 0.0))
				_modes(layers, at, [[2900.0, amp, 0.0025], [5100.0, 0.5 * amp, 0.0016],
					[1600.0, 0.3 * amp, 0.005]], detune)
			return 0.045
		"tyre":
			# Rubber: no click at all, a soft, low thud.
			layers.append(_burst_layer(0.0, 0.4, 0.006, 0.0, 700.0, 0.0015))
			_modes(layers, 0.0, [[190.0, 1.0, 0.028], [330.0, 0.55, 0.018], [520.0, 0.25, 0.01]],
				detune, 0.0015)
			return 0.12
	return _seat("brick", layers, detune)


## Where [param kind]'s click lands after what leads to it.
static func _click_at(kind: String) -> float:
	return {"pin": 0.014, "axle": 0.024}.get(kind, 0.0)


static func _knock(layers: Array, at: float, f: float, amp: float, detune: RandomNumberGenerator) -> void:
	_modes(layers, at, [[f, amp, 0.022], [f * 1.52, 0.4 * amp, 0.014], [f * 2.7, 0.12 * amp, 0.006]],
		detune, 0.0012)
	layers.append(_burst_layer(at, 0.3 * amp, 0.003, 0.0, 900.0, 0.0008))


## A bell's note at [param f]: its partials, the higher dying the sooner.
static func _bell(layers: Array, at: float, f: float, amp: float, ring: float) -> void:
	for partial: Array in [[1.0, 1.0, 1.0], [2.0, 0.22, 0.55], [2.76, 0.1, 0.33], [5.4, 0.04, 0.16]]:
		layers.append({"kind": "mode", "at": at, "f": f * float(partial[0]), "amp": amp * float(partial[1]),
			"decay": ring * float(partial[2]), "attack": 0.002, "to": 0.0, "glide": 0.0})


## A soft tone gliding from [param f0] to [param f1] over [param seconds].
static func _glide(layers: Array, f0: float, f1: float, seconds: float, amp: float) -> void:
	layers.append({"kind": "mode", "at": 0.0, "f": f0, "amp": amp, "decay": seconds * 0.45,
		"attack": 0.012, "to": f1, "glide": seconds})


static func _modes(layers: Array, at: float, modes: Array, detune: RandomNumberGenerator,
		attack: float = 0.00012) -> void:
	for mode: Array in modes:
		var f: float = float(mode[0])
		var amp: float = float(mode[1])
		var decay: float = float(mode[2])
		if detune != null:
			f *= detune.randf_range(0.975, 1.025)
			amp *= detune.randf_range(0.9, 1.1)
			decay *= detune.randf_range(0.9, 1.1)
		layers.append({"kind": "mode", "at": at, "f": f, "amp": amp, "decay": decay,
			"attack": attack, "to": 0.0, "glide": 0.0})


static func _burst_layer(at: float, amp: float, decay: float, high_pass: float, low_pass: float,
		attack: float = 0.0) -> Dictionary:
	return {"kind": "burst", "at": at, "amp": amp, "decay": decay, "attack": attack,
		"hp": high_pass, "lp": low_pass, "lp_y": 0.0, "hp_x": 0.0, "hp_y": 0.0}


## Band-passed noise from [param at] for [param seconds], its middle going
## from [param f0] to [param f1]; "swell" rises and falls, "rise" grows to
## its end and stops (the rasp before a click); [param ripple], Hz, ridges.
static func _band_layer(at: float, seconds: float, amp: float, f0: float, f1: float, q: float,
		shape: String, ripple: float) -> Dictionary:
	return {"kind": "band", "at": at, "length": seconds, "amp": amp, "f0": f0, "f1": f1, "q": q,
		"shape": shape, "ripple": ripple, "x1": 0.0, "x2": 0.0, "y1": 0.0, "y2": 0.0,
		"b0": 0.0, "b2": 0.0, "a1": 0.0, "a2": 0.0}


# -- the layers, a slice at a time ------------------------------------------------


static func _mode(out: PackedFloat32Array, layer: Dictionary, from: int, end: int) -> void:
	var start: int = int(float(layer["at"]) * RATE)
	var decay: float = float(layer["decay"])
	# Gone below a ten-thousandth: nothing more to add.
	var last: int = mini(end, start + int(9.3 * decay * RATE) + 1)
	var first: int = maxi(from, start)
	if first >= last:
		return
	var f: float = float(layer["f"])
	var amp: float = float(layer["amp"])
	var attack: float = float(layer["attack"])
	var glide: float = float(layer["glide"])
	var slope: float = (float(layer["to"]) - f) / glide if glide > 0.0 else 0.0
	var per: float = 1.0 / RATE
	for n: int in range(first, last):
		var t: float = float(n - start) * per
		var phase: float = f * t + 0.5 * slope * minf(t, glide) * minf(t, glide) \
			+ (slope * glide * (t - glide) if glide > 0.0 and t > glide else 0.0)
		var env: float = exp(-t / decay)
		if t < attack:
			env *= 0.5 - 0.5 * cos(PI * t / attack)
		out[n] += amp * env * sin(TAU * phase)


static func _burst(out: PackedFloat32Array, layer: Dictionary, from: int, end: int,
		rng: RandomNumberGenerator) -> void:
	var start: int = int(float(layer["at"]) * RATE)
	var decay: float = float(layer["decay"])
	var last: int = mini(end, start + int(9.3 * decay * RATE) + 1)
	var first: int = maxi(from, start)
	if first >= last:
		return
	var amp: float = float(layer["amp"])
	var attack: float = float(layer["attack"])
	var high: float = float(layer["hp"])
	var low: float = float(layer["lp"])
	# One-pole filters: the low pass's share of each new sample, and the
	# high pass's hold of the last.
	var low_k: float = 1.0 - exp(-TAU * low / RATE) if low > 0.0 else 1.0
	var high_k: float = exp(-TAU * high / RATE) if high > 0.0 else 0.0
	var lp_y: float = layer["lp_y"]
	var hp_x: float = layer["hp_x"]
	var hp_y: float = layer["hp_y"]
	var per: float = 1.0 / RATE
	for n: int in range(first, last):
		var t: float = float(n - start) * per
		var x: float = rng.randf_range(-1.0, 1.0)
		lp_y += low_k * (x - lp_y)
		var y: float = lp_y
		if high > 0.0:
			hp_y = high_k * (hp_y + y - hp_x)
			hp_x = y
			y = hp_y
		var env: float = exp(-t / decay)
		if t < attack:
			env *= 0.5 - 0.5 * cos(PI * t / attack)
		out[n] += amp * env * y
	layer["lp_y"] = lp_y
	layer["hp_x"] = hp_x
	layer["hp_y"] = hp_y


static func _band(out: PackedFloat32Array, layer: Dictionary, from: int, end: int,
		rng: RandomNumberGenerator) -> void:
	var start: int = int(float(layer["at"]) * RATE)
	var length: float = float(layer["length"])
	var count: int = int(length * RATE)
	var last: int = mini(end, start + count)
	var first: int = maxi(from, start)
	if first >= last:
		return
	var amp: float = float(layer["amp"])
	var f0: float = float(layer["f0"])
	var f1: float = float(layer["f1"])
	var q: float = float(layer["q"])
	var rise: bool = str(layer["shape"]) == "rise"
	var ripple: float = float(layer["ripple"])
	var x1: float = layer["x1"]
	var x2: float = layer["x2"]
	var y1: float = layer["y1"]
	var y2: float = layer["y2"]
	var b0: float = layer["b0"]
	var b2: float = layer["b2"]
	var a1: float = layer["a1"]
	var a2: float = layer["a2"]
	for n: int in range(first, last):
		var share: float = float(n - start) / float(count)
		# The band's middle, worked out again every 16 samples as it sweeps.
		if (n - start) % 16 == 0 or n == first:
			var middle: float = f0 * pow(f1 / f0, share)
			var w: float = TAU * middle / RATE
			var alpha: float = sin(w) / (2.0 * q)
			var a0: float = 1.0 + alpha
			b0 = alpha / a0
			b2 = -alpha / a0
			a1 = -2.0 * cos(w) / a0
			a2 = (1.0 - alpha) / a0
		var x: float = rng.randf_range(-1.0, 1.0)
		var y: float = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var env: float = share * share if rise else sin(PI * share)
		if ripple > 0.0:
			env *= 0.65 + 0.35 * sin(TAU * ripple * float(n - start) / RATE)
		out[n] += amp * env * y * 3.0
	layer["x1"] = x1
	layer["x2"] = x2
	layer["y1"] = y1
	layer["y2"] = y2
	layer["b0"] = b0
	layer["b2"] = b2
	layer["a1"] = a1
	layer["a2"] = a2


