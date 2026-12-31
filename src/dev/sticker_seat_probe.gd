## Is a sticker seated with what it lies on (PathTracer.riders), so Best's
## seating never puts its part's face through it?
##
##   godot --headless --path . --script src/dev/sticker_seat_probe.gd
##
## stickerbest (2026-12-31): the product look seats every part a hair off
## exact, its own way by its place (PathTracer.seat), and a sticker, a film
## 0.25 LDU thick laid flush on a face, was seated its own way too: its
## part's face came through it and it vanished from Best (sticker_best_probe
## draws it on the card). Here the same in numbers, without a card:
##
##   a model with no sticker: nothing rides on anything, every part seated
##     as before;
##   a film laid on a torso's front as Stickers.laid_on lays one, at 60
##     places turned every way, seated 1 and 2.5: every point across the
##     film's top stays in front of the torso's face by most of the film's
##     thickness (seated its own way, as before, some went behind it);
##   a film across two 1 x 4 tiles: the second tile and the film ride on
##     the first, and the film's top stays over both tiles' tops;
##   a part placed at no size under a film carries nothing;
##   5,000 parts and 14 films are sorted in well under a tenth of a second.
extends SceneTree

const TORSO := AABB(Vector3(-20, -32, -10), Vector3(40, 32, 20))
const TILE := AABB(Vector3(-40, -8, -10), Vector3(80, 8, 20))

var _failures: int = 0


func _initialize() -> void:
	_alone()
	_torso()
	_tiles()
	_no_size()
	_cost()
	if _failures == 0:
		print("\na sticker is seated with what it lies on, and stays on top of it")
	else:
		print("\n%d check%s failed" % [_failures, "" if _failures == 1 else "s"])
	quit(1 if _failures > 0 else 0)


## A film's box, its back on 0 and its top THICK out of the face, in its own
## axes: as Stickers makes one.
static func _film(size: Vector2) -> AABB:
	return AABB(Vector3(-size.x * 0.5, 0, -size.y * 0.5), Vector3(size.x, Stickers.THICK, size.y))


## Where a film goes on the face of a part at [param place] through
## [param centre] (its own axes), facing [param normal], down [param down].
static func _laid(place: Transform3D, centre: Vector3, normal: Vector3, down: Vector3,
		size: Vector2) -> Transform3D:
	var face := Stickers.Face.new()
	face.centre = place * centre
	face.normal = (place.basis * normal).normalized()
	face.down = (place.basis * down).normalized()
	face.right = face.normal.cross(face.down).normalized()
	face.size = size
	return Stickers.laid_on(face, _film(face.sticker_size()))


static func _key(place: Transform3D) -> int:
	return PathTracer._part_key(place)


func _alone() -> void:
	var parts: Array = []
	for n: int in 20:
		var place := Transform3D(Basis.IDENTITY, Vector3(n * 50.0, 0, 0))
		parts.append([_key(place), place, TORSO, false])
	_say("a model with no sticker: nothing rides on anything", PathTracer.riders(parts).is_empty())


func _torso() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1231
	var ridden: int = 0
	var worst := {1.0: INF, 2.5: INF}
	var own_worst := {1.0: INF, 2.5: INF}
	for n: int in 60:
		var place := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-PI, PI),
			rng.randf_range(-PI, PI), rng.randf_range(-PI, PI))),
			Vector3(rng.randf_range(-400, 400), rng.randf_range(-100, 300), rng.randf_range(-400, 400)))
		var film_box: AABB = _film(Vector2(40, 32) - Vector2.ONE * 2.0 * (Stickers.SHY + Stickers.MARGIN))
		var film_at: Transform3D = _laid(place, Vector3(0, -16, 10), Vector3.BACK, Vector3.DOWN,
			Vector2(40, 32))
		var parts: Array = [[_key(place), place, TORSO, false], [_key(film_at), film_at, film_box, true]]
		var leads: Dictionary = PathTracer.riders(parts)
		if leads.get(_key(film_at)) == place:
			ridden += 1
		for seating: float in [1.0, 2.5]:
			var torso: Transform3D = PathTracer.seat(place, _key(place), seating, 1.0)
			var film: Transform3D = PathTracer.seat_with(film_at, place, seating, 1.0) \
				if leads.has(_key(film_at)) else PathTracer.seat(film_at, _key(film_at), seating, 1.0)
			var own: Transform3D = PathTracer.seat(film_at, _key(film_at), seating, 1.0)
			worst[seating] = minf(float(worst[seating]), _clear(film, film_box, torso))
			own_worst[seating] = minf(float(own_worst[seating]), _clear(own, film_box, torso))
	_say("a film on a torso rides on it at all 60 places (%d)" % ridden, ridden == 60)
	for seating: float in [1.0, 2.5]:
		_say("seated %.1f, the film's top stays %.3f LDU or more in front of the face (its own way: %.3f)"
			% [seating, float(worst[seating]), float(own_worst[seating])],
			float(worst[seating]) > Stickers.THICK * 0.8 and float(own_worst[seating]) < 0.0)


## How far the film's top is in front of the torso's front face (its own
## z = 10), at the least, over a grid across the film.
static func _clear(film: Transform3D, box: AABB, torso: Transform3D) -> float:
	var normal: Vector3 = (torso.basis * Vector3.BACK).normalized()
	var plane: float = normal.dot(torso * Vector3(0, -16, 10))
	var least: float = INF
	for i: int in 9:
		for j: int in 9:
			var p := Vector3(box.position.x + box.size.x * i / 8.0, box.end.y,
				box.position.z + box.size.z * j / 8.0)
			least = minf(least, normal.dot(film * p) - plane)
	return least


func _tiles() -> void:
	var a := Transform3D(Basis(Vector3.UP, 0.3), Vector3(100, 40, 0))
	var b := Transform3D(a.basis, a * Vector3(0, 0, 20))
	var film_box: AABB = _film(Vector2(80, 40) - Vector2.ONE * 2.0 * (Stickers.SHY + Stickers.MARGIN))
	var film_at: Transform3D = _laid(a, Vector3(0, 0, 10), Vector3.UP, Vector3.BACK, Vector2(80, 40))
	var parts: Array = [[_key(a), a, TILE, false], [_key(b), b, TILE, false],
		[_key(film_at), film_at, film_box, true]]
	var leads: Dictionary = PathTracer.riders(parts)
	_say("a film across two tiles: the second tile and the film ride on the first",
		leads.get(_key(b)) == a and leads.get(_key(film_at)) == a and not leads.has(_key(a)))
	var least: float = INF
	for seating: float in [1.0, 2.5]:
		var film: Transform3D = PathTracer.seat_with(film_at, a, seating, 1.0)
		for tile: Transform3D in [a, b]:
			var seated: Transform3D = PathTracer.seat(a, _key(a), seating, 1.0) if tile == a \
				else PathTracer.seat_with(b, a, seating, 1.0)
			var up: Vector3 = (seated.basis * Vector3.UP).normalized()
			var top: float = up.dot(seated.origin)
			for i: int in 9:
				for j: int in 9:
					var p := Vector3(film_box.position.x + film_box.size.x * i / 8.0, film_box.end.y,
						film_box.position.z + film_box.size.z * j / 8.0)
					var q: Vector3 = film * p
					# Only where the film is over this tile.
					var local: Vector3 = seated.affine_inverse() * q
					if absf(local.x) <= 40.0 and absf(local.z) <= 10.0:
						least = minf(least, up.dot(q) - top)
	_say("seated 1 and 2.5, the film's top stays %.3f LDU or more over both tiles" % least,
		least > Stickers.THICK * 0.8)


func _no_size() -> void:
	var torso := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
	var flat := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -16, 9.5))
	var film_box: AABB = _film(Vector2(38.5, 30.5))
	var film_at: Transform3D = _laid(torso, Vector3(0, -16, 10), Vector3.BACK, Vector3.DOWN,
		Vector2(40, 32))
	var leads: Dictionary = PathTracer.riders([[_key(flat), flat, TORSO, false],
		[_key(torso), torso, TORSO, false], [_key(film_at), film_at, film_box, true]])
	_say("a part placed at no size carries nothing; the film rides on the torso",
		not leads.has(_key(flat)) and leads.get(_key(film_at)) == torso)


func _cost() -> void:
	var parts: Array = []
	for n: int in 5000:
		var place := Transform3D(Basis.IDENTITY, Vector3((n % 50) * 40.0, (n / 2500) * 40.0,
			((n / 50) % 50) * 40.0))
		parts.append([_key(place), place, TORSO, false])
	for n: int in 14:
		var place: Transform3D = parts[n * 300][1]
		var film_at: Transform3D = _laid(place, Vector3(0, -16, 10), Vector3.BACK, Vector3.DOWN,
			Vector2(40, 32))
		parts.append([_key(film_at), film_at, _film(Vector2(38.5, 30.5)), true])
	var started: int = Time.get_ticks_usec()
	var leads: Dictionary = PathTracer.riders(parts)
	var ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	_say("5,000 parts and 14 films sorted in %.1f ms (14 ride)" % ms, ms < 100.0 and leads.size() == 14)


func _say(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
