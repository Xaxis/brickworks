## A model's own named movements: "Open the doors", "Steer left and right",
## "Lift the boom" (docs/MOTIONS.md). Each moves the model's real joints as
## Grab reads them, and lives in the model's file as LDraw meta lines,
## which other programs read past:
##
##   0 !BRICKWORKS MOTION "Open the doors" AFTER "" SECONDS 2
##   0 !BRICKWORKS MOTION_TRACK "Open the doors" 1 TURN AT 0 JOINT PART 3821 4 -50 -24 -100
##   0 !BRICKWORKS MOTION_KEY "Open the doors" 1 0 0 EASE
##   0 !BRICKWORKS MOTION_KEY "Open the doors" 1 2 90 EASE
##   0 !BRICKWORKS MOTION_TRACK "Open the doors" 2 TURN AT 0 JOINT ASSEMBLY "Door Right"
##   0 !BRICKWORKS MOTION_DRIVER "Turn the crank" TURNS 3 SECONDS 4 AT 0 JOINT PART 4185 71 0 -40 60
##   0 !BRICKWORKS MOTION "Show it all" SEQUENCE "Open the doors" "Turn the crank"
##   0 !BRICKWORKS MOTION "Drive and turn left" AFTER "" SECONDS 7
##   0 !BRICKWORKS MOTION_PATH "Drive and turn left" SECONDS 7 EASE STRAIGHT 32 LEFT 90 RADIUS 24
##   0 !BRICKWORKS MOTION_WHEEL "Drive and turn left" AT 0 JOINT PART 3482 71 70 0 -70
##   0 !BRICKWORKS MOTION_STEER "Drive and turn left" AT 0 JOINT PART 3829c01 0 0 -24 -60
##   0 !BRICKWORKS MOTION "Fly round" AFTER "" SECONDS 8
##   0 !BRICKWORKS MOTION_CAMERA "Fly round" 0 AT 0 -40 0 TURN -35 TILT 26 AWAY 640 FOV 30 EASE
##   0 !BRICKWORKS MOTION_CAMERA "Fly round" 8 AT 0 -40 0 TURN 325 TILT 26 AWAY 640 FOV 30 LINEAR
##
## A camera key (camerakeys, docs/APP_UX10.md gap 12) is where the camera is
## at a time: the point it looks at (AT, LDraw's coordinates, LDU), the way
## it looks from, as the window's camera has it (CadCamera.aim, SavedViews):
## TURN degrees round the upright from the model's front (LDraw's -z side;
## 90 is its +x side), TILT degrees above level (-89 to 89), AWAY LDU from
## what it looks at, FOV its lens top to bottom (degrees), and how it gets
## there, as a joint's key. Between keys each number goes as a joint's place
## does (Track.place_at), so it never swings past a key, the up stays up and
## the camera never flips through a pole; a TURN of 360 more is a full turn
## round, so a turntable is two keys. The camera moves nothing of the model.
##
## A path moves the whole model (unit drive, docs/APP_UX6.md #12): along its
## legs, each a straight (studs; less than 0 backwards) or a turn left or right
## (degrees, on a radius in studs, measured at the middle of its back axle),
## from where it stands, over its seconds, eased at its start and its end or
## not. Its wheels, each a joint, turn as they roll, each once round for every
## round of its own tyre it goes along the ground; its steering, a joint, is
## turned into each corner. What it moves is kept where it ends, as a track's.
##
## A track is one joint and its keys: a time, a place (degrees turned, or
## studs slid, from where the model was built) and how it gets there (EASE,
## LINEAR or HOLD). A driver turns its joint so many times over so long,
## from wherever it stands, and what it drives through gears, racks and
## linkages goes with it as Grab couples it. A sequence is a motion made of
## motions, by name: each played from where the one before left the model,
## and backwards in reverse order.
##
## A joint is found again by its ref: a sub-assembly by name, else the part
## the motion takes hold of, by its number, colour and place (LDraw's
## coordinates, LDU, in the whole model). AT is where the joint stood from
## where it was built when the file was written, so a model saved with its
## doors open still opens them to 90°, not 90° further. Pure: the player
## (MotionPlayer) finds, measures and moves the joints.
class_name Motions
extends RefCounted

const META := "0 !BRICKWORKS MOTION"
const HOWS: Array[String] = ["EASE", "LINEAR", "HOLD"]
## The longest a motion may run, seconds.
const MOST_SECONDS := 120.0
## The most of a link's ?motion= read, characters: a long name, and more.
const MOST_LINK_WORDS := 120
## A path's legs: a straight, or a turn either way.
const LEGS: Array[String] = ["STRAIGHT", "LEFT", "RIGHT"]
## The most legs a path has, and the longest a leg (studs) and the widest a
## turn (degrees, studs round): a file of the wrong shape is not read.
const MOST_LEGS := 32
const MOST_LEG_STUDS := 1000.0
const MOST_TURN_DEG := 360.0
## A turn's least radius, studs: a car's turning circle, not a spin.
const LEAST_RADIUS := 1.0
const MOST_RADIUS := 1000.0
## A path's shortest, seconds: what its line is read back as at the least.
const LEAST_PATH_SECONDS := 0.1
## How near a part must be to a joint's place to be its part, LDU: a file's
## numbers are rounded, and a part read and written again is never further
## off than this.
const PLACE_SLACK := 4.0


class Joint extends RefCounted:
	## "assembly" or "part".
	var by: String = "part"
	var assembly: String = ""
	var part: String = ""
	var colour: int = 0
	## LDraw's coordinates in the model, LDU.
	var place := Vector3.ZERO
	## "turn" or "slide".
	var mode: String = "turn"
	## Where it stood from where it was built, degrees or studs, when
	## [member base_rel] was measured (or, read from a file, when it was
	## written).
	var at: float = 0.0
	# Not written: what the player found and measures from.
	## The part it takes hold of, as found; 0 before.
	var lead: int = 0
	## Where that part stood when [member at] was true.
	var lead_base := Transform3D.IDENTITY
	var has_lead_base: bool = false
	## The joint's two sides, a part of each, and its line in the second's
	## frame; [member base_rel] is the first against the second when [member
	## at] was true. measured is false until they are found.
	var ours: int = 0
	var theirs: int = 0
	var line := Vector3.ZERO
	var base_rel := Transform3D.IDENTITY
	var measured: bool = false

	func ref_words() -> String:
		if by == "assembly":
			return "ASSEMBLY %s" % Motions.quoted(assembly)
		return "PART %s %d %s %s %s" % [part, colour, Motions.num(place.x, 2), Motions.num(place.y, 2),
			Motions.num(place.z, 2)]

	func same_ref(other: Joint) -> bool:
		return other != null and ref_words() == other.ref_words() and mode == other.mode

	func copy() -> Joint:
		var out := Joint.new()
		for field: String in ["by", "assembly", "part", "colour", "place", "mode", "at", "lead",
				"lead_base", "has_lead_base", "ours", "theirs", "line", "base_rel", "measured"]:
			out.set(field, get(field))
		return out


class Track extends RefCounted:
	var joint: Joint
	## [[seconds, place, how], ...] in time order.
	var keys: Array = []

	func add_key(t: float, place: float, how: String = "EASE") -> void:
		for n: int in keys.size():
			if absf(float(keys[n][0]) - t) < 0.001:
				keys[n] = [t, place, how]
				return
		keys.append([t, place, how])
		keys.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))

	func length() -> float:
		return float(keys.back()[0]) if not keys.is_empty() else 0.0

	## Where it stands at [param t] seconds: its first key's place before
	## it, its last's after; between, the way the later key says: EASE the
	## monotone cubic through the eased keys (PoseAnimation's, which never
	## swings past a key), LINEAR a straight line, HOLD where the earlier key
	## left it until the later one's moment.
	func place_at(t: float) -> float:
		if keys.is_empty():
			return 0.0
		if t <= float(keys[0][0]) or keys.size() == 1:
			return float(keys[0][1])
		if t >= float(keys.back()[0]):
			return float(keys.back()[1])
		var k: int = 0
		while k < keys.size() - 2 and t > float(keys[k + 1][0]):
			k += 1
		var a: Array = keys[k]
		var b: Array = keys[k + 1]
		match str(b[2]):
			"HOLD":
				return float(a[1])
			"LINEAR":
				var span: float = float(b[0]) - float(a[0])
				return lerpf(float(a[1]), float(b[1]), (t - float(a[0])) / span) if span > 0.0 \
					else float(b[1])
		return Motions.eased_through(keys, func(key: Array) -> Dictionary: return {"x": float(key[1])}) \
			.angle_at("x", t)


## The camera's keys in a motion (camerakeys): each [[seconds, at (LDraw's
## coordinates), turn, tilt, away, fov, how], ...] in time order, as its line
## writes them (the header's MOTION_CAMERA).
class CameraTrack extends RefCounted:
	var keys: Array = []

	## A key at [param key]'s time, in place of one there.
	func add_key(key: Array) -> void:
		for n: int in keys.size():
			if absf(float(keys[n][0]) - float(key[0])) < 0.001:
				keys[n] = key.duplicate()
				return
		keys.append(key.duplicate())
		keys.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))

	func length() -> float:
		return float(keys.back()[0]) if not keys.is_empty() else 0.0

	func copy() -> CameraTrack:
		var out := CameraTrack.new()
		out.keys = keys.duplicate(true)
		return out

	## Where the camera is at each of [param times] (seconds): [at, turn,
	## tilt, away, fov], each number between its keys as a joint's place
	## goes (Track.place_at): its first key's before it, its last's after.
	func views_at(times: Array) -> Array:
		var out: Array = []
		if keys.is_empty():
			return out
		var eased: PoseAnimation = Motions.eased_through(keys, CameraTrack._channels)
		for t_value: Variant in times:
			var t: float = float(t_value)
			if t <= float(keys[0][0]) or keys.size() == 1:
				out.append(CameraTrack._view_of(keys[0]))
				continue
			if t >= float(keys.back()[0]):
				out.append(CameraTrack._view_of(keys.back()))
				continue
			var k: int = 0
			while k < keys.size() - 2 and t > float(keys[k + 1][0]):
				k += 1
			var a: Array = keys[k]
			var b: Array = keys[k + 1]
			match str(b[6]):
				"HOLD":
					out.append(CameraTrack._view_of(a))
				"LINEAR":
					var span: float = float(b[0]) - float(a[0])
					var share: float = (t - float(a[0])) / span if span > 0.0 else 1.0
					out.append([(a[1] as Vector3).lerp(b[1], share), lerpf(float(a[2]), float(b[2]), share),
						lerpf(float(a[3]), float(b[3]), share), lerpf(float(a[4]), float(b[4]), share),
						lerpf(float(a[5]), float(b[5]), share)])
				_:
					out.append([Vector3(eased.angle_at("x", t), eased.angle_at("y", t), eased.angle_at("z", t)),
						eased.angle_at("turn", t), eased.angle_at("tilt", t), eased.angle_at("away", t),
						eased.angle_at("fov", t)])
		return out

	static func _channels(key: Array) -> Dictionary:
		var at: Vector3 = key[1]
		return {"x": at.x, "y": at.y, "z": at.z, "turn": float(key[2]), "tilt": float(key[3]),
			"away": float(key[4]), "fov": float(key[5])}

	static func _view_of(key: Array) -> Array:
		return [key[1], float(key[2]), float(key[3]), float(key[4]), float(key[5])]


## The monotone cubic through every one of [param keys] ([[seconds, ...],
## ...] in time order, none two at one time), each key's numbers as
## [param channels] gives them. Put in as they are: PoseAnimation.add_key
## takes a key under 10 ms from another as the same key, so of keys at 1.000
## and 1.005 s the first was lost and the camera played 179.7° at its 90°
## (camreview L1).
static func eased_through(keys: Array, channels: Callable) -> PoseAnimation:
	var eased := PoseAnimation.new()
	for key: Array in keys:
		eased.keys.append({"t": float(key[0]), "angles": channels.call(key)})
	return eased


## The least time between two keys of one track or the camera's, seconds:
## a frame of the window's. Keys nearer than that are not made (a session's
## are refused, a press keys the one there, a move onto one is refused):
## nothing tells them apart as they play (camreview L1).
const LEAST_KEY_GAP := 1.0 / 60.0


## [param keys]' time within [constant LEAST_KEY_GAP] of [param t], not
## one of [param skip] (their times); -1.0 when none is.
static func key_near(keys: Array, t: float, skip: Array = []) -> float:
	for key: Array in keys:
		var at: float = float(key[0])
		if absf(at - t) < LEAST_KEY_GAP and not skip.any(func(one: Variant) -> bool:
				return absf(float(one) - at) < 0.001):
			return at
	return -1.0


## The camera's numbers the file keeps: a tilt short of the poles, a lens
## and a distance a camera has, and a turn of at most a hundred rounds.
const MOST_TILT := 89.0
const LEAST_FOV := 5.0
const MOST_FOV := 120.0
const LEAST_AWAY := 8.0
const MOST_AWAY := 40000.0
const MOST_TURN := 36000.0
## How far from the file's origin the point a camera looks at may be, LDU.
const MOST_AT := 1000000.0
## A turntable made where a motion has no length yet, seconds.
const TURNTABLE_SECONDS := 8.0


## A camera key read at the edge, each number snapped to what its line
## writes: [t, at, turn, tilt, away, fov, how], or why not.
static func camera_key_of(t: float, at: Vector3, turn: float, tilt: float, away: float, fov: float,
		how: String = "EASE") -> Variant:
	how = how.strip_edges().to_upper()
	if not how in HOWS:
		return "a key goes eased, linear or held, not %s" % how.to_lower()
	for value: float in [t, at.x, at.y, at.z, turn, tilt, away, fov]:
		if not is_finite(value):
			return "a camera key's numbers are numbers, not %s" % given(value)
	var seconds: float = snappedf(t, 0.001)
	if seconds < 0.0 or seconds > MOST_SECONDS:
		return "a key is at 0 to %d seconds, not %s" % [int(MOST_SECONDS), given(t)]
	var place := Vector3(snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01))
	if absf(place.x) > MOST_AT or absf(place.y) > MOST_AT or absf(place.z) > MOST_AT:
		return "the camera looks at a point within %d LDU of the file's origin, not %s" % [int(MOST_AT),
			str(at)]
	var round_turn: float = snappedf(turn, 0.01)
	if absf(round_turn) > MOST_TURN:
		return "a camera turns at most %d degrees round, not %s" % [int(MOST_TURN), given(turn)]
	var up: float = snappedf(tilt, 0.01)
	if absf(up) > MOST_TILT:
		return "a camera tilts -%d to %d degrees, not %s" % [int(MOST_TILT), int(MOST_TILT), given(tilt)]
	var off: float = snappedf(away, 0.01)
	if off < LEAST_AWAY or off > MOST_AWAY:
		return "a camera stands %d to %d LDU away, not %s" % [int(LEAST_AWAY), int(MOST_AWAY), given(away)]
	var lens: float = snappedf(fov, 0.01)
	if lens < LEAST_FOV or lens > MOST_FOV:
		return "a camera's lens is %d to %d degrees, not %s" % [int(LEAST_FOV), int(MOST_FOV), given(fov)]
	return [seconds, place, round_turn, up, off, lens, how]


## The shortest turntable: a full turn in less is a blur.
const LEAST_TURNTABLE := 0.5

## A turntable's two keys: round [param at] (LDraw's coordinates) from
## [param turn], [param tilt] and [param away] as the camera stands, through
## [param fov], a full turn over [param seconds] at one speed, so its first
## frame and its last are the same view.
static func turntable_keys(at: Vector3, turn: float, tilt: float, away: float, fov: float,
		seconds: float) -> Variant:
	if not is_finite(seconds) or seconds < LEAST_TURNTABLE:
		return "a turntable takes at least %s seconds, not %s" % [num(LEAST_TURNTABLE, 1), given(seconds)]
	var first: Variant = camera_key_of(0.0, at, turn, clampf(tilt, -MOST_TILT, MOST_TILT),
		clampf(away, LEAST_AWAY, MOST_AWAY), clampf(fov, LEAST_FOV, MOST_FOV), "LINEAR")
	if first is String:
		return first
	var last: Variant = camera_key_of(seconds, at, float(first[2]) + 360.0, float(first[3]), float(first[4]),
		float(first[5]), "LINEAR")
	if last is String:
		return last
	return [first, last]


## Where the whole model goes: its legs in order, over [member seconds],
## [member how] it starts and stops, the wheels that turn as it rolls and the
## steering turned into its corners.
class Path extends RefCounted:
	## [[kind, amount, radius]]: "STRAIGHT" studs (less than 0, backwards),
	## or "LEFT"/"RIGHT" degrees on a radius of studs.
	var legs: Array = []
	var seconds: float = 0.0
	## EASE: it gathers speed and slows to a stop; LINEAR: the same speed
	## all the way.
	var how: String = "EASE"
	## Each wheel's joint (an axle and what turns with it), the front first.
	var wheels: Array = []
	## The steering's joint, or null.
	var steer: Joint = null

	## How far its middle goes, studs.
	func studs() -> float:
		var out: float = 0.0
		for leg: Array in legs:
			out += absf(float(leg[1])) if str(leg[0]) == "STRAIGHT" \
				else deg_to_rad(absf(float(leg[1]))) * float(leg[2])
		return out

	func copy() -> Path:
		var out := Path.new()
		out.legs = legs.duplicate(true)
		out.seconds = seconds
		out.how = how
		out.wheels = wheels.duplicate()
		out.steer = steer
		return out

	## Its legs as the file writes them: "STRAIGHT 32 LEFT 90 RADIUS 24".
	func leg_words() -> String:
		var words := PackedStringArray()
		for leg: Array in legs:
			if str(leg[0]) == "STRAIGHT":
				words.append("STRAIGHT %s" % Motions.num(float(leg[1]), 2))
			else:
				words.append("%s %s RADIUS %s" % [leg[0], Motions.num(float(leg[1]), 2),
					Motions.num(float(leg[2]), 2)])
		return " ".join(words)

	## Its legs said: "32 studs straight, then 90° left on a 24-stud radius".
	func said() -> String:
		var words := PackedStringArray()
		for leg: Array in legs:
			if str(leg[0]) == "STRAIGHT":
				var studs: float = float(leg[1])
				words.append(("%s studs straight" if studs >= 0.0 else "%s studs backwards")
					% Motions.num(absf(studs), 1))
			else:
				words.append(("%s° left on a %s-stud radius" if str(leg[0]) == "LEFT"
					else "%s° right on a %s-stud radius") % [Motions.num(float(leg[1]), 1),
					Motions.num(float(leg[2]), 1)])
		# Each a pattern of the languages' own, ", then " between.
		var out: String = words[words.size() - 1] if not words.is_empty() else ""
		for n: int in range(words.size() - 2, -1, -1):
			out = "%s, then %s" % [words[n], out]
		return out


## A path's leg read at the edge: [kind, amount, radius], or why not. Each
## number snapped to the hundredth the file writes it to before it is
## judged, so what is kept is what was checked: a straight of 0.004 studs
## was kept as 0 and a radius of 0.996 refused as "not 1" (drivereview F3,
## F7).
static func leg_of(kind: String, amount: float, radius: float = 0.0) -> Variant:
	kind = kind.strip_edges().to_upper()
	if not kind in LEGS:
		return "a leg is straight, left or right, not %s" % kind.to_lower()
	var snapped: float = snappedf(amount, 0.01) if is_finite(amount) else INF
	if kind == "STRAIGHT":
		if snapped == 0.0 or absf(snapped) > MOST_LEG_STUDS:
			return "a straight goes 0.01 to %d studs (less than 0 backwards), not %s" % [
				int(MOST_LEG_STUDS), given(amount)]
		return [kind, snapped, 0.0]
	if snapped <= 0.0 or snapped > MOST_TURN_DEG:
		return "a turn goes 0.01 to %d degrees, not %s" % [int(MOST_TURN_DEG), given(amount)]
	var across: float = snappedf(radius, 0.01) if is_finite(radius) else INF
	if across < LEAST_RADIUS or across > MOST_RADIUS:
		return "a turn's radius is %s to %d studs, not %s" % [num(LEAST_RADIUS, 1), int(MOST_RADIUS),
			given(radius)]
	return [kind, snapped, across]


## A path's seconds read at the edge, snapped to the thousandth the file
## writes them to: the seconds, or why not. One that snaps to nothing is
## refused, not written as 0 and read back as some other length.
static func path_seconds_of(seconds: float) -> Variant:
	var snapped: float = snappedf(seconds, 0.001) if is_finite(seconds) else INF
	if snapped < LEAST_PATH_SECONDS or snapped > MOST_SECONDS:
		return "a path takes %s to %d seconds, not %s" % [num(LEAST_PATH_SECONDS, 1), int(MOST_SECONDS),
			given(seconds)]
	return snapped


## A number as it was given, for words that say why it was refused: as
## many places as it has, up to six, and a huge one in powers of ten.
static func given(value: float) -> String:
	if not is_finite(value) or absf(value) >= 1e15:
		return String.num_scientific(value)
	return num(value, 6)


class Motion extends RefCounted:
	var name: String = ""
	## The motion this one follows, "" for none. Kept for the files that
	## have it: a sequence names an order now (docs/MOTIONS.md, unit 5).
	var after: String = ""
	## A sequence: the motions it plays, by name, in order; empty for a
	## motion of its own tracks or driver. A name the model has no motion
	## of is kept, and said when played.
	var sequence := PackedStringArray()
	## How long it runs, at least, seconds: its keys may end sooner.
	var seconds: float = 0.0
	var tracks: Array = []
	## A driver: its joint turned [member turns] times over [member
	## driver_seconds]; null for none.
	var driver: Joint = null
	var turns: float = 0.0
	var driver_seconds: float = 0.0
	## Where the whole model goes, or null (unit drive).
	var path: Path = null
	## The camera's keys, or null (camerakeys): it moves nothing of the model.
	var camera: CameraTrack = null

	func length() -> float:
		var most: float = seconds
		for track: Track in tracks:
			most = maxf(most, track.length())
		if driver != null:
			most = maxf(most, driver_seconds)
		if path != null:
			most = maxf(most, path.seconds)
		if camera != null:
			most = maxf(most, camera.length())
		return maxf(most, 0.0)

	func is_sequence() -> bool:
		return not sequence.is_empty()

	## Whether it has anything of its own to play: a joint's keys, a driver,
	## a path or the camera's keys.
	func has_own() -> bool:
		return not tracks.is_empty() or driver != null or path != null \
			or (camera != null and not camera.keys.is_empty())

	## Every joint it moves.
	func joints() -> Array:
		var out: Array = []
		for track: Track in tracks:
			if not out.has(track.joint):
				out.append(track.joint)
		if driver != null and not out.has(driver):
			out.append(driver)
		if path != null:
			for joint: Joint in path.wheels + ([path.steer] if path.steer != null else []):
				if not out.has(joint):
					out.append(joint)
		return out


## A joint locked (jointlock, docs/APP_UX10.md item 2): the two parts either
## side of it, each found again by its number, colour and place as a
## motion's part is ([method part_at]), written
##
##   0 !BRICKWORKS LOCK PART 3938 71 0 -24 0 ON PART 3937 71 0 -24 0
##
## Locked, neither turns nor slides against the other: a drag of either part,
## R, a handle, Simulate's driver, move_part and pose_model each refuse,
## saying which joint and how to unlock it ([method lock_words]). A lock is
## of those two parts and no others: a copy of them is not locked (a builder
## copies an arm to pose it otherwise), and a part taken off takes its lock
## with it until an undo brings the part back.
class Lock extends RefCounted:
	## The part that turns or slides on the joint, and the one it is on.
	var a: Joint
	var b: Joint

	func ref_words() -> String:
		return "%s ON %s" % [a.ref_words(), b.ref_words()]

	func copy() -> Lock:
		var out := Lock.new()
		out.a = a.copy()
		out.b = b.copy()
		return out


const LOCK_META := "0 !BRICKWORKS LOCK"
## Where the window's lock is, and an answer's, said in every refusal.
const UNLOCK_WORDS := ("unlock it with the lock on its row in Build › Motions… (New motion "
	+ "lists every joint), or pose_model {\"joint\": …, \"lock\": false}")

var list: Array = []
## The joints locked, each a [Lock], in the order they were locked.
var locks: Array = []
## Lock lines the open could not read, said ([method lock_unread_words]);
## each stays in the file where it was (MetaIndex: not taken).
var locks_unread_why := PackedStringArray()
## Lock lines read whose parts the model has not got (ModelStore's open),
## said with those ([method lock_unread_words]) and written as the file had
## them (ModelStore._lock_lines).
var locks_unfound := PackedStringArray()
## Every joint any motion moves, each once: tracks of two motions on one
## joint share it, so its AT is one.
var joints: Array = []
## Where every part stood when the file was read, brick id -> Transform3D:
## a joint read from a file is measured from it once its sides are found.
## Shared by copies; empty for motions made in this session.
var snapshot: Dictionary = {}
## Where the paths kept since the model was read have moved it whole, in
## the file's coordinates (LdrModel.to_transform's, the model not lifted):
## a kept drive is one rigid move of the whole model (drivereview F2), so a
## file of someone else's is written with its model's own lines moved and
## every sub-model's lines as they were ([method moved_into]).
var moved := Transform3D.IDENTITY


func is_empty() -> bool:
	return list.is_empty()


## Whether there is anything to write: a motion, or a line read and kept.
func has_lines() -> bool:
	return not list.is_empty() or not unread.is_empty()


# -- joints locked ---------------------------------------------------------------


## The lock lines, each lock's parts as its joints now say them, or where
## [param placed] (Joint -> its place, LDraw's coordinates) has them:
## building together's words (Together._motion_words), placed as a motion's
## joints are ([method lines]).
func lock_lines(placed: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	for lock: Lock in locks:
		out.append("%s %s ON %s" % [LOCK_META, _ref_written(lock.a, placed), _ref_written(lock.b, placed)])
	return out


## Each lock's two parts found where its refs say ([method part_at]), for a
## ref whose part is not here by its number: the words another person's
## side sent (Together._put_motions), read with no part found yet. A lock
## not found holds nothing until its parts come.
func find_lock_parts(world: BrickWorld, lift: Vector3) -> void:
	for lock: Lock in locks:
		for joint: Joint in [lock.a, lock.b]:
			if world.get_brick(joint.lead) == null:
				var found: int = part_at(joint, world, lift)
				if found != 0:
					joint.lead = found


## What a lock line says after its word ("PART 3938 71 0 -24 0 ON PART ..."),
## as the two refs it names: [a's ref words, b's], each with its numbers as a
## line writes them; null for a line this does not read. A line read and
## said again the same is the file's line (ModelStore._family).
static func lock_parsed(said: String) -> Variant:
	var lock: Lock = _read_lock(tokens(said))
	return null if lock == null else [lock.a.ref_words(), lock.b.ref_words()]


static func _read_lock(words: PackedStringArray) -> Lock:
	var on: int = words.find("ON")
	if on != 6 or words.size() != 13:
		return null
	var a: Joint = _read_ref(words.slice(0, 6))
	var b: Joint = _read_ref(words.slice(7))
	if a == null or b == null or a.by != "part" or b.by != "part":
		return null
	var lock := Lock.new()
	lock.a = a
	lock.b = b
	return lock


## The lock lines a model's own lines have, read into [member locks]; one
## this cannot read is left where the file has it and said
## ([member locks_unread_why]), and so is a second lock of the same two parts.
func _read_locks(metas: MetaIndex) -> void:
	for line: MetaIndex.Line in metas.own(["LOCK"]):
		var lock: Lock = _read_lock(tokens(line.said))
		if lock == null:
			locks_unread_why.append(line.raw.strip_edges())
			continue
		if locks.any(func(one: Lock) -> bool: return one.ref_words() == lock.ref_words()):
			line.beaten = true
			continue
		locks.append(lock)
		line.taken = true


## The lock lines the open could not read, said where an open says what it
## left out: "1 lock line not read, kept in the file as it is: ..."; "" for none.
func lock_unread_words() -> String:
	var said := PackedStringArray()
	if not locks_unread_why.is_empty():
		said.append("%s: %s" % ["1 lock line not read, kept in the file as it is" if locks_unread_why.size() == 1
			else "%d lock lines not read, kept in the file as they are" % locks_unread_why.size(),
			"; ".join(locks_unread_why)])
	if not locks_unfound.is_empty():
		said.append("%s: %s" % ["1 lock of parts the model has not got, kept in the file as it is"
			if locks_unfound.size() == 1 else "%d locks of parts the model has not got, kept in the file as they are"
			% locks_unfound.size(), "; ".join(locks_unfound)])
	return "; ".join(said)


## A lock's part as it is now: its id, followed through an undo that put it
## back as another (Builder._live); 0 when it is gone. Changes nothing: a
## drag asks it on a worker (GrabDrag).
static func lock_part(joint: Joint, world: BrickWorld, builder: Builder) -> int:
	var id: int = joint.lead
	if id != 0 and world.get_brick(id) == null and builder != null:
		id = builder._live(id)
	var brick: BrickWorld.Brick = world.get_brick(id) if id != 0 else null
	return id if brick != null and brick.part_id == joint.part else 0


## The lock of the joint between [param one] and [param other] (brick ids,
## either way round), or null.
func lock_between(one: int, other: int, world: BrickWorld, builder: Builder) -> Lock:
	for lock: Lock in locks:
		var a: int = lock_part(lock.a, world, builder)
		var b: int = lock_part(lock.b, world, builder)
		if a != 0 and b != 0 and ((a == one and b == other) or (a == other and b == one)):
			return lock
	return null


## The first lock [param placed] (brick id -> where it goes) would turn or
## slide: one of its parts moved against the other. Null for none. What a
## move of any kind asks before it moves anything.
func lock_broken(placed: Dictionary, world: BrickWorld, builder: Builder) -> Lock:
	if locks.is_empty() or placed.is_empty():
		return null
	for lock: Lock in locks:
		var a: int = lock_part(lock.a, world, builder)
		var b: int = lock_part(lock.b, world, builder)
		if a == 0 or b == 0 or not (placed.has(a) or placed.has(b)):
			continue
		var now_a: Transform3D = world.get_brick(a).transform
		var now_b: Transform3D = world.get_brick(b).transform
		var was: Transform3D = now_b.affine_inverse() * now_a
		var then: Transform3D = (placed.get(b, now_b) as Transform3D).affine_inverse() \
			* (placed.get(a, now_a) as Transform3D)
		if not _rigid(was, then):
			return lock
	return null


## The first lock [param moving] (brick id -> true, all moved alike) moves
## one side of and not the other: what a drag on a joint asks at its press
## (Grab), before it works out anything else. Null for none.
func lock_split(moving: Dictionary, world: BrickWorld, builder: Builder) -> Lock:
	for lock: Lock in locks:
		var a: int = lock_part(lock.a, world, builder)
		var b: int = lock_part(lock.b, world, builder)
		if a != 0 and b != 0 and moving.has(a) != moving.has(b):
			return lock
	return null


static func _rigid(one: Transform3D, other: Transform3D) -> bool:
	return one.origin.distance_to(other.origin) < 0.05 \
		and one.basis.x.distance_to(other.basis.x) < 0.001 \
		and one.basis.y.distance_to(other.basis.y) < 0.001 \
		and one.basis.z.distance_to(other.basis.z) < 0.001


## [param lock]'s joint in words: its sub-assembly's name when its part is
## in one ("Leg Left's joint"), else its two parts ("the joint of #12 Hinge
## Plate 1 x 2 Top on #11 Hinge Plate 1 x 2 Base").
static func lock_name(lock: Lock, world: BrickWorld, library: PartLibrary, builder: Builder = null) -> String:
	var a: int = lock_part(lock.a, world, builder)
	var b: int = lock_part(lock.b, world, builder)
	var named := func(id: int, ref: Joint) -> String:
		var brick: BrickWorld.Brick = world.get_brick(id) if id != 0 else null
		var info: PartLibrary.PartInfo = library.parts.get(ref.part) if library != null else null
		var what: String = PartWords.english(info.name) if info != null else ref.part
		return "#%d %s" % [id, what] if brick != null else "the %s" % what
	var path: String = Assemblies.path_of(world.get_brick(a)) if a != 0 else ""
	var other: String = Assemblies.path_of(world.get_brick(b)) if b != 0 else ""
	if not path.is_empty() and path != other and not other.begins_with(path + "/"):
		return "%s's joint" % Assemblies.label(path)
	return "the joint of %s on %s" % [named.call(a, lock.a), named.call(b, lock.b)]


## What a move a lock holds says: which joint, and how to unlock it.
static func lock_words(lock: Lock, world: BrickWorld, library: PartLibrary, builder: Builder = null) -> String:
	var name: String = lock_name(lock, world, library, builder)
	return "%s is locked, so it keeps its angle and its slide: %s" % [
		name.left(1).to_upper() + name.substr(1), UNLOCK_WORDS]


## A lock of the joint between [param one] (the part that moves on it) and
## [param other], as their refs say them now ([param lift]: how far the
## model stands above the file's coordinates).
static func lock_of(one: int, other: int, world: BrickWorld, lift: Vector3) -> Lock:
	var lock := Lock.new()
	lock.a = _part_ref(one, world, lift)
	lock.b = _part_ref(other, world, lift)
	return lock


static func _part_ref(id: int, world: BrickWorld, lift: Vector3) -> Joint:
	var brick: BrickWorld.Brick = world.get_brick(id)
	var joint := Joint.new()
	joint.by = "part"
	joint.lead = id
	joint.part = brick.part_id
	joint.colour = brick.color_code
	joint.place = (stands(brick, world).origin - lift) * LdrModel.FLIP
	return joint


## Where [param brick] stands as the model is built: with a section broken
## out (BrickWorld.broken_out), where it was pulled from (BrickWorld.home_of),
## as a save writes its line. Every joint's and lock's ref is a place as
## built, written and looked for there: written where a break out had put
## it, a reopened lock held nothing and a motion's joint found no part
## (jlreview H2).
static func stands(brick: BrickWorld.Brick, world: BrickWorld) -> Transform3D:
	return brick.transform if world.broken_out.is_empty() else world.home_of(brick)


## The part of [param world] [param joint]'s ref names, by its number and
## colour, the nearest within PLACE_SLACK of its place (LDraw's
## coordinates, the model [param lift] above them as it stands); 0 for none.
## Looked for once the model is built from its file, before anything moves
## (ModelStore): found later by where the file had it, a part a drive or a
## hand had moved was not found, and its joint was written as it had been
## read, where its part no longer was (drivereview F1).
static func part_at(joint: Joint, world: BrickWorld, lift: Vector3) -> int:
	if joint.by != "part" or world == null:
		return 0
	var want: Vector3 = joint.place * LdrModel.FLIP + lift
	# Not found since the file was read (a part the web fetched later): where
	# the drives kept since have moved the whole model (drvcheck D).
	if joint.lead == 0 and world.motions != null:
		want = world.motions.moved_place(joint) * LdrModel.FLIP + lift
	var best: int = 0
	var nearest: float = PLACE_SLACK
	for brick: BrickWorld.Brick in world.bricks():
		if brick.part_id != joint.part or brick.color_code != joint.colour:
			continue
		var off: float = stands(brick, world).origin.distance_to(want)
		if off < nearest:
			nearest = off
			best = brick.id
	return best


## A whole model's move as a file writes it: turned square snapped square,
## its place to a thousandth of an LDU, so every part of the model moves
## alike and no line is written with a float's noise (-0.00000004).
static func tidied(at: Transform3D) -> Transform3D:
	var basis: Basis = at.basis.orthonormalized()
	var square: Basis = BrickLattice.snap_basis(basis)
	if square.is_equal_approx(basis):
		basis = square
	return Transform3D(basis, Vector3(snappedf(at.origin.x, 0.001), snappedf(at.origin.y, 0.001),
		snappedf(at.origin.z, 0.001)))


## [param text], an LDraw file, with its whole model moved by [param whole]
## (the file's coordinates): each line of its main model that places a part
## or a sub-model, and no other. A sub-model placed twice, or mirrored,
## stays as its author wrote it, and so does every other line.
static func moved_into(text: String, whole: Transform3D) -> String:
	if whole.is_equal_approx(Transform3D.IDENTITY):
		return text
	# In doubles, on the line's own numbers: by way of a Transform3D (floats)
	# an author's 0.988 came back as 0.98799998. A turn by a quarter is a
	# signed shuffle of the line's numbers, so they come back as written.
	var w: PackedFloat64Array = LdrModel.from_transform(whole)
	var lines: PackedStringArray = text.split("\n")
	var in_main: bool = false
	for n: int in lines.size():
		var words: PackedStringArray = LdrModel._fields(lines[n].strip_edges())
		if words.size() >= 2 and words[0] == "0" and words[1].to_upper() in ["FILE", "NOFILE", "!DATA"]:
			# The main model is the first FILE's section, or a file of none.
			if in_main or words[1].to_upper() != "FILE":
				break
			in_main = true
			continue
		if words.size() < 15 or words[0] != "1":
			continue
		var numbers := PackedFloat64Array()
		for k: int in range(2, 14):
			if not words[k].is_valid_float():
				break
			numbers.append(words[k].to_float())
		if numbers.size() != 12:
			continue
		lines[n] = "1 %s %s %s%s" % [words[1], LdrModel.numbers_text(_composed(w, numbers)),
			LdrModel.reference_of(lines[n]), "\r" if lines[n].ends_with("\r") else ""]
	return "\n".join(lines)


## [param line], one of a motion's (MOTION_TRACK, MOTION_DRIVER, MOTION_WHEEL,
## MOTION_STEER), with the place its joint's part stands at carried by
## [param through] (LDraw's coordinates to LDraw's): a sub-model's own motions
## written in another frame of it (Assemblies.rebased), so each joint is where
## its part is written. Every other word as the line has it; a joint by an
## assembly's name, and any other line, as it is.
static func through_line(line: String, through: Transform3D) -> String:
	var cr: String = "\r" if line.ends_with("\r") else ""
	var text: String = line.trim_suffix("\r")
	if text.strip_edges().begins_with(META + "_CAMERA "):
		return _camera_through(line, through)
	var at: int = text.rfind(" JOINT PART ")
	if at < 0:
		return line
	var words: PackedStringArray = text.substr(at + 12).strip_edges().split(" ", false)
	if words.size() != 5 or not words[1].is_valid_int() or not words[2].is_valid_float() \
			or not words[3].is_valid_float() or not words[4].is_valid_float():
		return line
	var place: Vector3 = through * Vector3(words[2].to_float(), words[3].to_float(), words[4].to_float())
	return "%s JOINT PART %s %s %s %s %s%s" % [text.substr(0, at), words[0], words[1], num(place.x, 2),
		num(place.y, 2), num(place.z, 2), cr]


## [param lines], a sub-model's motions, given to a model whose motion lines
## are [param have]: as they are where no name of theirs is one [param have]
## has, else each such motion named apart ("Open the door 2", as [method
## free_name] names one), every AFTER and SEQUENCE of theirs naming it so, and
## written as the app writes motions.
static func apart_from(lines: PackedStringArray, have: PackedStringArray) -> PackedStringArray:
	var taken: Motions = read("\n".join(have))
	var given: Motions = read("\n".join(lines))
	var renamed: Dictionary = {}    ## lower-case name -> its new name
	for motion: Motion in given.list:
		if taken.named(motion.name) == null:
			continue
		var n: int = 2
		var name: String = "%s %d" % [motion.name, n]
		while taken.named(name) != null or given.named(name) != null:
			n += 1
			name = "%s %d" % [motion.name, n]
		renamed[motion.name.to_lower()] = name
	if renamed.is_empty():
		return lines
	for motion: Motion in given.list:
		motion.name = str(renamed.get(motion.name.to_lower(), motion.name))
		motion.after = str(renamed.get(motion.after.to_lower(), motion.after))
		var sequence := PackedStringArray()
		for one: String in motion.sequence:
			sequence.append(str(renamed.get(one.to_lower(), one)))
		motion.sequence = sequence
	return given.lines()


## A type-1 line's twelve numbers (x y z, then the rotation by rows) moved by
## another's: its rotation turned by w's, its place turned and then moved.
static func _composed(w: PackedFloat64Array, v: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(12)
	for row: int in 3:
		out[row] = w[row] + w[3 + row * 3] * v[0] + w[4 + row * 3] * v[1] + w[5 + row * 3] * v[2]
		for column: int in 3:
			out[3 + row * 3 + column] = (w[3 + row * 3] * v[3 + column] + w[4 + row * 3] * v[6 + column]
				+ w[5 + row * 3] * v[9 + column])
	return out


func named(name: String) -> Motion:
	for motion: Motion in list:
		if motion.name.to_lower() == name.strip_edges().to_lower():
			return motion
	return null


## The motion a link asks for (?motion=): by its name in any case, by the
## name as a link writes it ("open-the-gates", [method slug]), or by words
## found in one motion's name alone ("boom" for "Lift the boom"); null for
## none, or for words in more than one.
func for_link(asked: String) -> Motion:
	var exact: Motion = named(asked)
	if exact != null:
		return exact
	var wanted: String = slug(asked)
	if wanted.is_empty():
		return null
	for motion: Motion in list:
		if slug(motion.name) == wanted:
			return motion
	var words: PackedStringArray = wanted.split("-")
	var found: Array = list.filter(func(motion: Motion) -> bool:
		var has: PackedStringArray = slug(motion.name).split("-")
		return Array(words).all(func(word: String) -> bool: return has.has(word)))
	return found[0] if found.size() == 1 else null


## A motion's name as a link writes it: small letters and digits, in any
## script, a hyphen between words ("Open the gates" is "open-the-gates").
static func slug(name: String) -> String:
	return RegEx.create_from_string("[^\\p{L}\\p{N}]+").sub(name.to_lower(), "-", true).strip_edges() \
		.trim_prefix("-").trim_suffix("-")


## What a link's ?motion= says, checked at the edge: words on one line, cut
## short; "" for none or for anything else.
static func link_words(text: String) -> String:
	var words: String = text.strip_edges().left(MOST_LINK_WORDS)
	return "" if RegEx.create_from_string("[\\x00-\\x1f\\x7f]").search(words) != null else words


## The joint already kept that is [param joint]'s, or [param joint] itself,
## now kept.
func joint_for(joint: Joint) -> Joint:
	var kept: Joint = find_joint(joint)
	if kept != null:
		return kept
	joints.append(joint)
	return joint


## The joint kept that is [param joint]'s (the same ref, or the same part
## found), or null.
func find_joint(joint: Joint) -> Joint:
	for kept: Joint in joints:
		if kept == joint or kept.same_ref(joint) \
				or (kept.lead != 0 and kept.lead == joint.lead and kept.mode == joint.mode):
			return kept
	return null


## [param motion] in place of the one of its name, or added; its joints the
## ones kept where they are the same.
func put(motion: Motion) -> void:
	for track: Track in motion.tracks:
		track.joint = joint_for(track.joint)
	if motion.driver != null:
		motion.driver = joint_for(motion.driver)
	if motion.path != null:
		motion.path.wheels = motion.path.wheels.map(func(one: Joint) -> Joint: return joint_for(one))
		if motion.path.steer != null:
			motion.path.steer = joint_for(motion.path.steer)
	var replaced: bool = false
	for n: int in list.size():
		if (list[n] as Motion).name.to_lower() == motion.name.to_lower():
			list[n] = motion
			replaced = true
			break
	if not replaced:
		list.append(motion)
	_tidy_joints()
	_settle_unread()


func remove(name: String) -> bool:
	for n: int in list.size():
		if (list[n] as Motion).name.to_lower() == name.strip_edges().to_lower():
			list.remove_at(n)
			_tidy_joints()
			_settle_unread()
			return true
	return false


## A joint no motion moves any longer is not kept.
func _tidy_joints() -> void:
	var used: Array = []
	for motion: Motion in list:
		for joint: Joint in motion.joints():
			if not used.has(joint):
				used.append(joint)
	joints = joints.filter(func(one: Joint) -> bool: return used.has(one))


## A copy for the history: its own motions, tracks and joints, the joints
## shared between its tracks as they are here.
func copy() -> Motions:
	var out := Motions.new()
	out.snapshot = snapshot
	out.unread = unread.duplicate()
	out.unread_why = unread_why.duplicate()
	out.moved = moved
	for lock: Lock in locks:
		out.locks.append(lock.copy())
	out.locks_unread_why = locks_unread_why.duplicate()
	out.locks_unfound = locks_unfound.duplicate()
	var map: Dictionary = {}
	for joint: Joint in joints:
		map[joint] = joint.copy()
		out.joints.append(map[joint])
	for motion: Motion in list:
		var made := Motion.new()
		made.name = motion.name
		made.after = motion.after
		made.seconds = motion.seconds
		made.turns = motion.turns
		made.driver_seconds = motion.driver_seconds
		made.sequence = motion.sequence.duplicate()
		if motion.driver != null:
			made.driver = map.get(motion.driver, motion.driver.copy())
		if motion.path != null:
			made.path = motion.path.copy()
			made.path.wheels = motion.path.wheels.map(func(one: Joint) -> Joint: return map.get(one, one.copy()))
			if motion.path.steer != null:
				made.path.steer = map.get(motion.path.steer, motion.path.steer.copy())
		for track: Track in motion.tracks:
			var kept := Track.new()
			kept.joint = map.get(track.joint, track.joint.copy())
			kept.keys = track.keys.duplicate(true)
			made.tracks.append(kept)
		if motion.camera != null:
			made.camera = motion.camera.copy()
		out.list.append(made)
	return out


## The motions in order of play: each after the one it follows, the rest
## as listed. [param from] (a name) gives the chain it is in, from its
## first: every motion linked to it by AFTER (a file's; a sequence is
## never in a chain).
func sequence(from: String) -> Array:
	var start: Motion = named(from)
	if start == null:
		return []
	if start.is_sequence():
		return [start]
	var seen: Dictionary = {start: true}
	while not start.after.is_empty() and _chained(named(start.after)) and not seen.has(named(start.after)):
		start = named(start.after)
		seen[start] = true
	var out: Array = [start]
	var at: Motion = start
	while true:
		var next: Motion = null
		for motion: Motion in list:
			if not motion.is_sequence() and motion.after.to_lower() == at.name.to_lower() and not out.has(motion):
				next = motion
				break
		if next == null:
			break
		out.append(next)
		at = next
	return out


static func _chained(motion: Motion) -> bool:
	return motion != null and not motion.is_sequence()


## Every motion in order of play (Play all): each chain from its first,
## each motion after the one it follows, the chains as their first
## motions are listed. Not the sequences: what they play is here already.
func in_order() -> Array:
	var out: Array = []
	for motion: Motion in list:
		if out.has(motion) or motion.is_sequence():
			continue
		for one: Motion in sequence(motion.name):
			if not out.has(one):
				out.append(one)
	return out


## The motions [param motion] plays, in order: itself, or a sequence's
## members, a sequence in it played through; [param reverse] in reverse
## order. [param missing] gets each name it gives that the model has no
## motion of, or that would play the sequence inside itself, as words.
func played_by(motion: Motion, reverse: bool = false, missing: Array = []) -> Array:
	var out: Array = []
	_play_into(motion, out, [], missing)
	if reverse:
		out.reverse()
	return out


func _play_into(motion: Motion, out: Array, within: Array, missing: Array) -> void:
	if not motion.is_sequence():
		out.append(motion)
		return
	within.append(motion)
	for name: String in motion.sequence:
		var one: Motion = named(name)
		if one == null:
			missing.append("%s: the model has no motion %s" % [quoted(motion.name), quoted(name)])
		elif within.has(one):
			missing.append("%s: %s would play %s inside itself" % [quoted(motion.name), quoted(name),
				quoted(one.name)])
		else:
			_play_into(one, out, within, missing)
	within.pop_back()


## How long [param motion] runs, seconds: a sequence its members' lengths
## together.
func seconds_of(motion: Motion) -> float:
	var total: float = 0.0
	for one: Motion in played_by(motion):
		total += one.length()
	return total


## [param order] with every sequence in it played through (played_by),
## each [param reverse]d.
func flat(order: Array, reverse: bool = false, missing: Array = []) -> Array:
	var out: Array = []
	for motion: Motion in order:
		out.append_array(played_by(motion, reverse, missing))
	return out


## A name no motion has: [param words], or with a number after it.
func free_name(words: String) -> String:
	if named(words) == null:
		return words
	var n: int = 2
	while named("%s %d" % [words, n]) != null:
		n += 1
	return "%s %d" % [words, n]


# -- the lines in the file --------------------------------------------------------


## [param joint]'s ref as written. A part's not found since the file was
## read (its lead 0: one the web is still fetching) is written where the
## drives kept since have moved the whole model ([member moved]), as that
## part's own line is (drvcheck D): written where the file had it, the next
## open found nothing there. One [param placed] has (Joint -> its place,
## LDraw's coordinates) is written there: building together's words
## (Together._motion_words).
func _ref_written(joint: Joint, placed: Dictionary = {}) -> String:
	if placed.has(joint):
		var there: Joint = joint.copy()
		there.place = placed[joint]
		return there.ref_words()
	if joint.by != "part" or joint.lead != 0 or moved.is_equal_approx(Transform3D.IDENTITY):
		return joint.ref_words()
	var now: Joint = joint.copy()
	now.place = moved_place(joint)
	return now.ref_words()


## Where [param joint]'s part stands in the file's coordinates (LDraw's)
## once the model has moved whole by [member moved]: for a joint not found
## since the file was read, whose place is where the file had it.
func moved_place(joint: Joint) -> Vector3:
	return (moved * (joint.place * LdrModel.FLIP)) * LdrModel.FLIP


## The motion lines, without line breaks, in the order they are written;
## each joint [param placed] has written where it has it ([method
## _ref_written]); those this could not read last, unless not
## [param with_unread].
func lines(placed: Dictionary = {}, with_unread: bool = true) -> PackedStringArray:
	var out := PackedStringArray()
	for motion: Motion in list:
		if motion.is_sequence():
			var names := PackedStringArray()
			for one: String in motion.sequence:
				names.append(quoted(one))
			out.append("%s %s SEQUENCE %s" % [META, quoted(motion.name), " ".join(names)])
			continue
		out.append('%s %s AFTER %s SECONDS %s' % [META, quoted(motion.name), quoted(motion.after),
			num(motion.length(), 3)])
		for n: int in motion.tracks.size():
			var track: Track = motion.tracks[n]
			out.append("%s_TRACK %s %d %s AT %s JOINT %s" % [META, quoted(motion.name), n + 1,
				track.joint.mode.to_upper(), num(track.joint.at, 2), _ref_written(track.joint, placed)])
			for key: Array in track.keys:
				out.append("%s_KEY %s %d %s %s %s" % [META, quoted(motion.name), n + 1,
					num(float(key[0]), 3), num(float(key[1]), 2), str(key[2])])
		if motion.driver != null:
			out.append("%s_DRIVER %s TURNS %s SECONDS %s AT %s JOINT %s" % [META, quoted(motion.name),
				num(motion.turns, 3), num(motion.driver_seconds, 3), num(motion.driver.at, 2),
				_ref_written(motion.driver, placed)])
		if motion.path != null:
			out.append("%s_PATH %s SECONDS %s %s %s" % [META, quoted(motion.name), num(motion.path.seconds, 3),
				motion.path.how, motion.path.leg_words()])
			for wheel: Joint in motion.path.wheels:
				out.append("%s_WHEEL %s AT %s JOINT %s" % [META, quoted(motion.name), num(wheel.at, 2),
					_ref_written(wheel, placed)])
			if motion.path.steer != null:
				out.append("%s_STEER %s AT %s JOINT %s" % [META, quoted(motion.name),
					num(motion.path.steer.at, 2), _ref_written(motion.path.steer, placed)])
		if motion.camera != null:
			for key: Array in motion.camera.keys:
				out.append(camera_line(motion.name, key))
	# And the lines this could not read, as the file had them: after the rest
	# here; a save puts each where the file had it (ModelStore, MetaIndex
	# .lines_for), and a refused key stays between the keys either side.
	if with_unread:
		out.append_array(unread)
	return out


## A camera key's line (the header's MOTION_CAMERA) for [param motion].
static func camera_line(motion: String, key: Array) -> String:
	var at: Vector3 = key[1]
	return "%s_CAMERA %s %s AT %s %s %s TURN %s TILT %s AWAY %s FOV %s %s" % [META, quoted(motion),
		num(float(key[0]), 3), num(at.x, 2), num(at.y, 2), num(at.z, 2), num(float(key[2]), 2),
		num(float(key[3]), 2), num(float(key[4]), 2), num(float(key[5]), 2), str(key[6])]


## A camera line's words after the motion's name ("0 AT 0 -40 0 TURN -35 TILT
## 26 AWAY 640 FOV 30 EASE") read: its key, or why not.
static func _read_camera(rest: PackedStringArray) -> Variant:
	if rest.size() != 14 or rest[1] != "AT" or rest[5] != "TURN" or rest[7] != "TILT" or rest[9] != "AWAY" \
			or rest[11] != "FOV":
		return "a camera line this does not read"
	for n: int in [0, 2, 3, 4, 6, 8, 10, 12]:
		if not rest[n].is_valid_float():
			return "a camera line this does not read"
	return camera_key_of(rest[0].to_float(), Vector3(rest[2].to_float(), rest[3].to_float(), rest[4].to_float()),
		rest[6].to_float(), rest[8].to_float(), rest[10].to_float(), rest[12].to_float(), rest[13])


## [param line], a camera key's, with the point it looks at carried by
## [param through] (LDraw's coordinates to LDraw's) and the way it looks
## from turned with it: a turn round the upright adds to its TURN, so a
## turntable's full turn stays one; a mirror turns it the other way round.
static func _camera_through(line: String, through: Transform3D) -> String:
	var cr: String = "\r" if line.ends_with("\r") else ""
	var words: PackedStringArray = tokens(line.trim_suffix("\r").strip_edges())
	if words.size() < 5:
		return line
	var key: Variant = _read_camera(words.slice(4))
	if key is String:
		return line
	var flip: Basis = Basis.from_scale(LdrModel.FLIP)
	var turn: Basis = flip * through.basis.orthonormalized() * flip
	var yaw: float = deg_to_rad(float(key[2]))
	var pitch: float = deg_to_rad(float(key[3]))
	var way: Vector3 = turn * Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw))
	var base: float = yaw if through.basis.determinant() > 0.0 else -yaw
	var turned: float = base + angle_difference(base, atan2(way.x, way.z))
	var moved: Variant = camera_key_of(float(key[0]), through * (key[1] as Vector3), rad_to_deg(turned),
		clampf(rad_to_deg(asin(clampf(way.y, -1.0, 1.0))), -MOST_TILT, MOST_TILT), float(key[4]), float(key[5]),
		str(key[6]))
	return line if moved is String else camera_line(words[3], moved) + cr


## [param text] with [param motion_lines] in the head of its main model
## (MetaIndex.HEAD: with the floor's line), in place of the motion lines it
## had, each it had kept where it is: written the same every time, so a
## model saved twice is the same file. A sub-model's lines are its own.
static func written_into(text: String, motion_lines: PackedStringArray) -> String:
	return MetaIndex.written(text, [MetaIndex.family(["MOTION*"], motion_lines, MetaIndex.HEAD)])


## The motions a model's text carries, read at the edge. A line this
## cannot read is left out of the motions, kept as it is in [member unread]
## to be written back, and said ([method unread_words]): its own reason, or
## that the motion it is part of moves nothing this reads (drivereview F5:
## six lines a save dropped without a word). A key, wheel or steering line
## is read after every track and path, so the order the lines are in does
## not matter (F4).
static func read(text: String) -> Motions:
	if not text.contains("MOTION") and not text.contains("LOCK"):
		return Motions.new()
	return read_from(MetaIndex.of_text(text))


## [method read] of the model's own lines read once (MetaIndex): a
## sub-model's motion lines are its own, and stay in it as they are. Each
## line read taken.
static func read_from(metas: MetaIndex) -> Motions:
	var out := Motions.new()
	var tracks: Dictionary = {}   ## "motion|n" -> Track
	var later: Array = []         ## [n, line, words]: keys, wheels and steering
	var lines_of: Dictionary = {} ## Motion -> [[n, line, part]]: the lines read into it
	var refused: Array = []       ## [n, line, motion name, why, rank]
	var own: Array[MetaIndex.Line] = metas.own(["MOTION*"])
	for n: int in own.size():
		var raw: String = own[n].raw
		# 0 !BRICKWORKS MOTION_TRACK "name" ...: its words split on any run of
		# spaces, but a quoted name kept whole. The name is the person's, and
		# a line made one space apart (MetaIndex clean) read "Fly  round"
		# back as "Fly round" (camreview F2).
		var words: PackedStringArray = tokens("%s %s %s" % [MetaIndex.LEAD.strip_edges(), own[n].word,
			own[n].said])
		if words.size() < 4 or words[3].strip_edges().is_empty():
			refused.append([n, raw, "", "a motion line with no motion's name", 0])
			continue
		if words[2] in ["MOTION_KEY", "MOTION_WHEEL", "MOTION_STEER"]:
			later.append([n, raw, words])
			continue
		var name: String = words[3].strip_edges()
		var motion: Motion = out.named(name)
		if motion == null:
			motion = Motion.new()
			motion.name = name
			out.list.append(motion)
		var rest: PackedStringArray = words.slice(4)
		var why: String = ""
		match words[2]:
			"MOTION":
				if not _read_motion(motion, rest):
					why = "its MOTION line is not one this reads"
			"MOTION_TRACK":
				var track: Track = _read_track(out, rest)
				if track == null:
					why = "a track line this does not read"
				else:
					motion.tracks.append(track)
					tracks["%s|%s" % [name.to_lower(), rest[0]]] = track
			"MOTION_DRIVER":
				if not _read_driver(out, motion, rest):
					why = "a driver line this does not read"
			"MOTION_PATH":
				why = "it has two path lines" if motion.path != null else _read_path(motion, rest)
			"MOTION_CAMERA":
				var key: Variant = _read_camera(rest)
				if key is String:
					why = str(key)
				elif motion.camera != null and motion.camera.keys.any(func(one: Array) -> bool:
						return absf(float(one[0]) - float(key[0])) < 0.001):
					why = "it has two camera keys at %s s" % num(float(key[0]), 3)
				else:
					if motion.camera == null:
						motion.camera = CameraTrack.new()
					motion.camera.add_key(key)
			_:
				why = "%s is not a motion line this reads" % words[2]
		if why.is_empty():
			if not lines_of.has(motion):
				lines_of[motion] = []
			(lines_of[motion] as Array).append([n, raw, words[2]])
		else:
			refused.append([n, raw, name, why, 0])
	for entry: Array in later:
		var words: PackedStringArray = entry[2]
		var name: String = words[3].strip_edges()
		var motion: Motion = out.named(name)
		var rest: PackedStringArray = words.slice(4)
		var why: String = ""
		if words[2] == "MOTION_KEY":
			var key: String = "%s|%s" % [name.to_lower(), rest[0] if not rest.is_empty() else ""]
			if not tracks.has(key):
				why = "a key of a track it does not have"
			elif rest.size() < 4 or not rest[1].is_valid_float() or not rest[2].is_valid_float() \
					or not rest[3] in HOWS:
				why = "a key line this does not read"
			else:
				(tracks[key] as Track).add_key(clampf(rest[1].to_float(), 0.0, MOST_SECONDS),
					rest[2].to_float(), rest[3])
		else:
			# AT deg JOINT ref..., with its motion's path.
			var joint: Joint = _read_ref(rest.slice(3)) if rest.size() >= 4 and rest[0] == "AT" \
				and rest[1].is_valid_float() and rest[2] == "JOINT" else null
			if motion == null or motion.path == null:
				why = "a wheel or steering line with no path read"
			elif joint == null:
				why = "a wheel or steering line this does not read"
			elif words[2] == "MOTION_STEER" and motion.path.steer != null:
				why = "it has two steering lines"
			else:
				joint.at = rest[1].to_float()
				joint = out.joint_for(joint)
				if words[2] == "MOTION_STEER":
					motion.path.steer = joint
				elif not motion.path.wheels.has(joint):
					motion.path.wheels.append(joint)
		if why.is_empty():
			if not lines_of.has(motion):
				lines_of[motion] = []
			(lines_of[motion] as Array).append([int(entry[0]), str(entry[1]), words[2]])
		else:
			refused.append([int(entry[0]), str(entry[1]), name, why, 1])
	# A sequence has no tracks of its own: those lines are not read.
	for one: Motion in out.list:
		if one.is_sequence() and one.has_own():
			one.tracks.clear()
			one.driver = null
			one.path = null
			one.camera = null
			var kept: Array = []
			for read_line: Array in lines_of.get(one, []):
				if str(read_line[2]) == "MOTION":
					kept.append(read_line)
				else:
					refused.append([int(read_line[0]), str(read_line[1]), one.name,
						"a sequence plays motions, and moves nothing of its own", 1])
			lines_of[one] = kept
	# A motion that moves nothing and plays nothing is nothing: its lines,
	# read or not, are kept as they are.
	for one: Motion in out.list:
		if one.has_own() or one.is_sequence():
			continue
		for read_line: Array in lines_of.get(one, []):
			refused.append([int(read_line[0]), str(read_line[1]), one.name,
				"nothing it moves was read", 2])
	out.list = out.list.filter(func(one: Motion) -> bool: return one.has_own() or one.is_sequence())
	out._tidy_joints()
	out._read_locks(metas)
	refused.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	# Each line read into a motion taken; one refused is kept as it is.
	var not_read: Dictionary = {}
	for one: Array in refused:
		not_read[int(one[0])] = true
	for n: int in own.size():
		own[n].taken = not not_read.has(n)
	# Each motion's lines said once, by the first of its own reasons.
	var why_of: Dictionary = {}   ## name -> [rank, why]
	var count_of: Dictionary = {} ## name -> lines
	for one: Array in refused:
		out.unread.append(str(one[1]))
		var name: String = str(one[2])
		count_of[name] = int(count_of.get(name, 0)) + 1
		if not why_of.has(name) or int(one[4]) < int((why_of[name] as Array)[0]):
			why_of[name] = [int(one[4]), str(one[3])]
	for name: String in why_of:
		var why: String = str((why_of[name] as Array)[1])
		var lines: int = int(count_of[name])
		if name.is_empty():
			out.unread_why.append(why)
		elif lines == 1:
			out.unread_why.append("%s: %s" % [quoted(name), why])
		else:
			out.unread_why.append("%s (%d lines): %s" % [quoted(name), lines, why])
	return out


## Lines read and left out, as they were (without a line end): written back
## after the motion lines ([method lines]) so a save loses none of them.
var unread := PackedStringArray()
## Why, a motion at a time, in words: '"Drive" (5 lines): a path has at most
## 32 legs, not 33'.
var unread_why := PackedStringArray()


## The lines [member unread] has, said where an open says what it left out:
## "3 motion lines not read, kept in the file as they are: ..."; "" for none.
func unread_words() -> String:
	if unread.is_empty():
		return ""
	var said: String = "1 motion line not read, kept in the file as it is" if unread.size() == 1 \
		else "%d motion lines not read, kept in the file as they are" % unread.size()
	return "%s: %s" % [said, "; ".join(unread_why)]


## The lines of [member unread] the last change here let go ([method put],
## [method remove]), as they were; said by whoever made it
## ([method let_go_words]).
var let_go := PackedStringArray()


## After a change here, a refused line stays as the file had it while the
## next open would refuse it too; one it would read into a motion goes: a
## second path line, read as the path of a motion whose path was taken out
## or of one taken out whole (it would come back), an old MOTION line
## setting the seconds of one made again. Every other is kept through an
## edit (drvcheck C: an edit of a motion's seconds dropped its refused
## steering line, unsaid), its reason as the next open will say it. What
## goes is in [member let_go]; an undo brings it back.
func _settle_unread() -> void:
	let_go = PackedStringArray()
	# Again until none goes: a line refused only for one that went (a third
	# path line, "it has two path lines") would be read in its place.
	while not unread.is_empty():
		var again: Motions = Motions.read("\n".join(lines()))
		var refused: Dictionary = {}   ## line -> times the next open would refuse it
		for line: String in again.unread:
			refused[line] = int(refused.get(line, 0)) + 1
		var kept := PackedStringArray()
		var gone := PackedStringArray()
		for line: String in unread:
			if int(refused.get(line, 0)) > 0:
				refused[line] = int(refused[line]) - 1
				kept.append(line)
			else:
				gone.append(line)
		unread = kept
		if gone.is_empty():
			if again.unread.size() == kept.size():
				unread_why = again.unread_why
			return
		let_go.append_array(gone)
	unread_why = PackedStringArray()


## What [member let_go] holds, said where the change is said: "1 motion
## line not read let go, as the next open would read it into “Drive”:
## 0 !BRICKWORKS MOTION_PATH ..."; "" for none.
func let_go_words() -> String:
	if let_go.is_empty():
		return ""
	var names := PackedStringArray()
	for line: String in let_go:
		var words: PackedStringArray = tokens(line.strip_edges())
		var name: String = quoted(words[3].strip_edges()) if words.size() >= 4 else '""'
		if not names.has(name):
			names.append(name)
	if let_go.size() == 1:
		return "1 motion line not read let go, as the next open would read it into %s: %s" % [names[0],
			let_go[0].strip_edges()]
	var shown := PackedStringArray()
	for line: String in let_go:
		shown.append(line.strip_edges())
	return "%d motion lines not read let go, as the next open would read them into %s: %s" % [
		let_go.size(), ", ".join(names), "; ".join(shown)]


## [param was] renamed [param now] in the lines of [member unread] that
## name it, so they stay with it.
func rename_unread(was: String, now: String) -> void:
	for n: int in unread.size():
		var line: String = unread[n]
		var words: PackedStringArray = tokens(line.strip_edges())
		if words.size() < 4 or words[3].strip_edges().to_lower() != was.strip_edges().to_lower():
			continue
		# The name's own words, quoted or not, after its keyword.
		var from: int = line.find(words[2]) + words[2].length()
		var at: int = line.find('"%s"' % words[3], from)
		var length: int = words[3].length() + 2
		if at < 0:
			at = line.find(words[3], from)
			length = words[3].length()
		if at >= 0:
			unread[n] = line.left(at) + quoted(now) + line.substr(at + length)
	for n: int in unread_why.size():
		var head: String = quoted(was)
		if unread_why[n].begins_with(head + ":") or unread_why[n].begins_with(head + " ("):
			unread_why[n] = quoted(now) + unread_why[n].substr(head.length())
	# Renamed onto the name of a motion taken out, whose refused lines stay:
	# one the next open would read into it goes, as after any change.
	_settle_unread()


static func _read_motion(motion: Motion, rest: PackedStringArray) -> bool:
	if not rest.is_empty() and rest[0] == "SEQUENCE":
		var names: PackedStringArray = rest.slice(1)
		if names.is_empty() or Array(names).any(func(one: String) -> bool: return one.strip_edges().is_empty()):
			return false
		motion.sequence = names
		return true
	var n: int = 0
	while n + 1 < rest.size():
		match rest[n]:
			"AFTER":
				motion.after = rest[n + 1]
			"SECONDS":
				if not rest[n + 1].is_valid_float():
					return false
				motion.seconds = clampf(rest[n + 1].to_float(), 0.0, MOST_SECONDS)
			_:
				return false
		n += 2
	return n == rest.size()


static func _read_track(into: Motions, rest: PackedStringArray) -> Track:
	# n MODE AT deg JOINT ref...
	if rest.size() < 6 or not rest[0].is_valid_int() or not rest[1].to_lower() in ["turn", "slide"] \
			or rest[2] != "AT" or not rest[3].is_valid_float() or rest[4] != "JOINT":
		return null
	var joint: Joint = _read_ref(rest.slice(5))
	if joint == null:
		return null
	joint.mode = rest[1].to_lower()
	joint.at = rest[3].to_float()
	var track := Track.new()
	track.joint = into.joint_for(joint)
	return track


static func _read_driver(into: Motions, motion: Motion, rest: PackedStringArray) -> bool:
	# TURNS n SECONDS s AT deg JOINT ref...
	if rest.size() < 8 or rest[0] != "TURNS" or not rest[1].is_valid_float() or rest[2] != "SECONDS" \
			or not rest[3].is_valid_float() or rest[4] != "AT" or not rest[5].is_valid_float() \
			or rest[6] != "JOINT":
		return false
	var joint: Joint = _read_ref(rest.slice(7))
	if joint == null:
		return false
	joint.at = rest[5].to_float()
	motion.driver = into.joint_for(joint)
	motion.turns = rest[1].to_float()
	motion.driver_seconds = clampf(rest[3].to_float(), 0.1, MOST_SECONDS)
	return true


## SECONDS s EASE|LINEAR legs...: each leg STRAIGHT studs, or LEFT|RIGHT
## degrees RADIUS studs. "" when it is read into [param motion], else why not.
static func _read_path(motion: Motion, rest: PackedStringArray) -> String:
	if rest.size() < 5 or rest[0] != "SECONDS" or not rest[1].is_valid_float() or not rest[2] in ["EASE", "LINEAR"]:
		return "its path line is not one this reads"
	var seconds: Variant = path_seconds_of(rest[1].to_float())
	if seconds is String:
		return str(seconds)
	var path := Path.new()
	path.seconds = seconds
	path.how = rest[2]
	var n: int = 3
	while n < rest.size():
		var leg: Variant = null
		if rest[n] == "STRAIGHT" and n + 1 < rest.size() and rest[n + 1].is_valid_float():
			leg = leg_of(rest[n], rest[n + 1].to_float())
			n += 2
		elif rest[n] in ["LEFT", "RIGHT"] and n + 3 < rest.size() and rest[n + 1].is_valid_float() \
				and rest[n + 2] == "RADIUS" and rest[n + 3].is_valid_float():
			leg = leg_of(rest[n], rest[n + 1].to_float(), rest[n + 3].to_float())
			n += 4
		elif rest[n] in ["LEFT", "RIGHT"]:
			return "a turn of its path has no RADIUS"
		else:
			return "its path has %s where a leg goes" % rest[n].to_lower()
		if leg is String:
			return str(leg)
		path.legs.append(leg)
	if path.legs.size() > MOST_LEGS:
		return "a path has at most %d legs, not %d" % [MOST_LEGS, path.legs.size()]
	motion.path = path
	return ""


static func _read_ref(words: PackedStringArray) -> Joint:
	var joint := Joint.new()
	if words.size() == 2 and words[0] == "ASSEMBLY" and not words[1].strip_edges().is_empty():
		joint.by = "assembly"
		joint.assembly = words[1]
		return joint
	if words.size() == 6 and words[0] == "PART" and words[2].is_valid_int() and words[3].is_valid_float() \
			and words[4].is_valid_float() and words[5].is_valid_float():
		joint.by = "part"
		joint.part = words[1]
		joint.colour = words[2].to_int()
		joint.place = Vector3(words[3].to_float(), words[4].to_float(), words[5].to_float())
		return joint
	return null


## A line's words, a "quoted" word whole and without its quotes.
static func tokens(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var n: int = 0
	var size: int = line.length()
	while n < size:
		while n < size and (line[n] == " " or line[n] == "\t"):
			n += 1
		if n >= size:
			break
		if line[n] == '"':
			var end: int = line.find('"', n + 1)
			if end < 0:
				end = size
			out.append(line.substr(n + 1, end - n - 1))
			n = end + 1
		else:
			var end: int = n
			while end < size and line[end] != " " and line[end] != "\t":
				end += 1
			out.append(line.substr(n, end - n))
			n = end
	return out


## A name in quotes, its own quotes made single.
static func quoted(words: String) -> String:
	return '"%s"' % words.replace('"', "'").replace("\n", " ").strip_edges()


## A number written the same every time: at most [param places] decimals,
## no trailing zeros, no "-0".
static func num(value: float, places: int) -> String:
	if not is_finite(value) or absf(value) >= 1e15:
		# A whole number past what an int holds: 1e30 was said as
		# -9223372036854775808 (drivereview F7).
		return String.num_scientific(value)
	var snapped: float = snappedf(value, pow(10.0, -places))
	if is_equal_approx(snapped, roundf(snapped)):
		return str(int(roundf(snapped)))
	return String.num(snapped, places)
