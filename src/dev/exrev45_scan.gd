extends SceneTree
## exrev45_scan.gd [OUT.tsv]: every hole snot45's Exact.missed_holes puts back over the catalogue's exact shapes, with
## how the part stands round it, against its labelled holes. For each hole put back and each labelled up hole/hole
## under an up stud: the nearest of the part round the stud's line halfway up the stud (r, LDU: the first radius from
## 5.5 out, in 0.25 steps, where any of 16 ways meets a piece) and how many of 8 ways meet it at 6.5 and at 7 LDU.
## A stud is 6 LDU round: a wall at 6 grips it, one at 7 does not touch it. Writes a row per hole put back to OUT.tsv,
## and the counts and times to stdout. Only on a tree with Exact.missed_holes (snot45).

var _library: PartLibrary


func _initialize() -> void:
	_run()


static func _near(shape: Exact.Shape, at: Vector3) -> Array:
	var near: Array[Exact.Piece] = Exact._pieces_in(shape, at - Vector3(8.0, 0.0, 8.0), at + Vector3(8.0, 4.0, 8.0))
	var r_hit: float = 99.0
	var r: float = 5.5
	while r <= 8.0 and r_hit > 90.0:
		for n: int in 16:
			var turn: float = TAU * n / 16.0
			if Exact._in_pieces(near, at + Vector3(cos(turn) * r, 2.0, sin(turn) * r)):
				r_hit = r
				break
		r += 0.25
	var ways: Array = []
	for reach: float in [6.5, 7.0]:
		var c: int = 0
		for n: int in 8:
			var turn: float = TAU * n / 8.0
			if Exact._in_pieces(near, at + Vector3(cos(turn) * reach, 2.0, sin(turn) * reach)):
				c += 1
		ways.append(c)
	return [r_hit, ways[0], ways[1]]


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else ""
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var root_dir: String = _library._resolve_root() + "exact/"
	var seen: Dictionary = {}
	var shapes: int = 0
	var parts_with: int = 0
	var holes: int = 0
	var rows: PackedStringArray = PackedStringArray(["part\tname\tx\ty\tz\tr_hit\tways65\tways7"])
	var labelled_r: Array = []
	var put_r: Array = []
	var usec: Array = []
	var parse_usec: Array = []
	var began: int = Time.get_ticks_msec()
	for id: Variant in _library.parts:
		var info: PartLibrary.PartInfo = _library.parts[id]
		if info.mesh_hash.is_empty() or seen.has(info.mesh_hash):
			continue
		seen[info.mesh_hash] = true
		var path: String = root_dir + info.mesh_hash + ".bwx"
		if not FileAccess.file_exists(path):
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var p0: int = Time.get_ticks_usec()
		var shape: Exact.Shape = Exact.parse(bytes)
		parse_usec.append(Time.get_ticks_usec() - p0)
		if shape == null or not shape.has_pieces():
			continue
		shapes += 1
		var t0: int = Time.get_ticks_usec()
		var found: Array = Exact.missed_holes(shape)
		usec.append([Time.get_ticks_usec() - t0, str(id)])
		# The labelled holes under an up stud, measured the same way.
		var studs: Dictionary = {}
		for k: int in shape.kind.size():
			if shape.kind[k] == Exact.STUD and (-shape.frames[k].basis.y).y >= Exact.AXIS_THR:
				var at: Vector3 = shape.frames[k].origin
				studs[Vector2i(roundi(at.x), roundi(at.z))] = at.y
		for k: int in shape.kind.size():
			if shape.kind[k] != Exact.HOLE or shape.sub[k] != Exact.S_HOLE or (-shape.frames[k].basis.y).y < Exact.AXIS_THR:
				continue
			var at: Vector3 = shape.frames[k].origin
			var column := Vector2i(roundi(at.x), roundi(at.z))
			if studs.has(column) and float(studs[column]) > at.y and shapes % 7 == 0:
				labelled_r.append(_near(shape, at))
		if found.is_empty():
			continue
		parts_with += 1
		for one: Array in found:
			var p: Vector3 = one[0]
			var m: Array = _near(shape, p)
			put_r.append(m)
			holes += 1
			rows.append("%s\t%s\t%s\t%s\t%s\t%s\t%d\t%d" % [id, info.name.strip_edges(), snappedf(p.x, 0.1),
				snappedf(-p.y, 0.1), snappedf(-p.z, 0.1), m[0], m[1], m[2]])
	print("shapes ", shapes, ", parts with a hole put back ", parts_with, ", holes put back ", holes)
	for pair: Array in [["labelled (every 7th shape)", labelled_r], ["put back", put_r]]:
		var hist: Dictionary = {}
		for m: Array in pair[1]:
			var key: String = str(m[0])
			hist[key] = int(hist.get(key, 0)) + 1
		var keys: Array = hist.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return float(a) < float(b))
		var line: PackedStringArray = PackedStringArray()
		for key: String in keys:
			line.append("%s:%d" % [key, hist[key]])
		print("nearest wall r, ", pair[0], " (", (pair[1] as Array).size(), "): ", " ".join(line))
	usec.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var total: int = 0
	for u: Array in usec:
		total += int(u[0])
	if not usec.is_empty():
		print("missed_holes per shape usec: median ", usec[usec.size() / 2][0], ", 99th ", usec[usec.size() * 99 / 100][0],
			", most ", usec[usec.size() - 1], "; all ", total / 1000, " ms")
		print("slowest: ", usec.slice(usec.size() - 10))
	parse_usec.sort()
	var ptotal: int = 0
	for t: int in parse_usec:
		ptotal += t
	if not parse_usec.is_empty():
		print("Exact.parse per shape usec: median ", parse_usec[parse_usec.size() / 2], ", 99th ",
			parse_usec[parse_usec.size() * 99 / 100], ", most ", parse_usec[parse_usec.size() - 1], "; all ",
			ptotal / 1000, " ms")
	print("scan ", Time.get_ticks_msec() - began, " ms")
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
	quit(0)
