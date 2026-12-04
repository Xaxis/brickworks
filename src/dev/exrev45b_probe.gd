extends SceneTree
## exrev45b: every exact shape of the catalogue read as the app reads it (Exact.own over Exact.parse), against the
## file's own connectors (Exact.parse alone), for snot45b's holes put back (f79af7e9f, 611bfba2c).
##
##   godot --headless --path . --script src/dev/exrev45b_probe.gd -- --dump=OUT.tsv
##
## Names no method pre261 lacks, so it runs unchanged on pre261 beside snot45b, at the same moment, for the time.
## Checks, per shape (one per mesh hash, read with the bounds the library passes):
##   - every labelled connector kept: the first ones own gives are the file's, kind, sub, polarity, length and frame;
##   - the pieces kept;
##   - what own adds is a hole/hole pointing up, on no labelled hole and on no other added one (none doubled);
##   - own a second time adds nothing (a shape read twice, or kept and read again, gets no more holes).
## Writes a row per shape (mesh hash, part, connectors as read, holes added and where in LDraw's frame, a digest of
## the file's connectors) and, for the parts with holes added, a row per labelled up hole under an up stud (the
## real-mesh check's control). Times: the first read of ten everyday parts (shape_for, as a first snap reads it),
## then every shape's parse and own.

var _fails: int = 0
var _passes: int = 0


func _initialize() -> void:
	_run()


func _ok(cond: bool, what: String) -> void:
	if cond:
		_passes += 1
	else:
		_fails += 1
		print("FAIL: ", what)


static func _ld(p: Vector3) -> String:
	return "%s,%s,%s" % [snappedf(p.x, 0.01), snappedf(-p.y, 0.01), snappedf(-p.z, 0.01)]


static func _up(shape: Exact.Shape, k: int) -> bool:
	return (-shape.frames[k].basis.y).y >= Exact.AXIS_THR


static func _digest(shape: Exact.Shape, count: int) -> String:
	var bits := PackedStringArray()
	for k: int in count:
		var f: Transform3D = shape.frames[k]
		bits.append("%d/%d/%d/%s/%s %s %s %s" % [shape.kind[k], shape.sub[k], shape.pol[k], shape.length[k],
			f.origin, f.basis.x, f.basis.y, f.basis.z])
	return "|".join(bits).md5_text()


func _run() -> void:
	var dump: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--dump="):
			dump = arg.substr(7)
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("FAIL: no catalogue")
		quit(1)
		return
	# A first snap's read: the part's shape read on the main thread, the first time asked.
	var firsts := PackedStringArray()
	for id: String in ["3001", "3020", "3023", "3003", "3004", "3022", "3936", "3039", "4286", "87058"]:
		var t0: int = Time.get_ticks_usec()
		var shape: Exact.Shape = Exact.shape_for(library, id)
		firsts.append("%s %d us (%d connectors)" % [id, Time.get_ticks_usec() - t0,
			shape.kind.size() if shape != null else -1])
	print("first read: ", ", ".join(firsts))
	var root: String = library._resolve_root() + "exact/"
	var ids: Array = library.parts.keys()
	ids.sort()
	var seen: Dictionary = {}
	var rows := PackedStringArray(["hash\tpart\tname\tconnectors\tadded\twhere_ldraw\tdigest"])
	var control := PackedStringArray(["part\tlabelled_hole_ldraw"])
	var shapes: int = 0
	var refused: int = 0
	var with_added: int = 0
	var added_all: int = 0
	var parse_us: int = 0
	var own_us: int = 0
	var own_each: Array = []
	var began: int = Time.get_ticks_msec()
	for id: Variant in ids:
		var shaped: PartLibrary.PartInfo = library.shaped_as(str(id))
		if shaped == null or not shaped.exact or shaped.mesh_hash.is_empty() or seen.has(shaped.mesh_hash):
			continue
		seen[shaped.mesh_hash] = true
		var path: String = root + shaped.mesh_hash + ".bwx"
		if not FileAccess.file_exists(path):
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var t0: int = Time.get_ticks_usec()
		var read: Exact.Shape = Exact.parse(bytes)
		var t1: int = Time.get_ticks_usec()
		var owned: Exact.Shape = Exact.own(read, shaped.bounds, bytes)
		var t2: int = Time.get_ticks_usec()
		parse_us += t1 - t0
		own_us += t2 - t1
		own_each.append([t2 - t1, str(id)])
		var raw: Exact.Shape = Exact.parse(bytes)
		if raw == null or not raw.has_pieces():
			continue
		shapes += 1
		var n: int = raw.kind.size()
		var digest: String = _digest(raw, n)
		if owned == null:
			refused += 1
			rows.append("%s\t%s\t%s\trefused\t0\t\t%s" % [shaped.mesh_hash, shaped.id, shaped.name.strip_edges(), digest])
			continue
		_ok(owned.kind.size() >= n, "%s: own gives %d connectors, the file %d" % [shaped.id, owned.kind.size(), n])
		_ok(owned.pieces.size() == raw.pieces.size(), "%s: pieces %d, the file's %d" % [shaped.id,
			owned.pieces.size(), raw.pieces.size()])
		var same: bool = owned.kind.size() >= n and _digest(owned, n) == digest
		_ok(same, "%s: a labelled connector lost, moved or changed by own" % shaped.id)
		var where := PackedStringArray()
		for k: int in range(n, owned.kind.size()):
			var at: Vector3 = owned.frames[k].origin
			where.append(_ld(at))
			_ok(owned.kind[k] == Exact.HOLE and owned.sub[k] == Exact.S_HOLE and _up(owned, k),
				"%s: added connector %d is not an up hole/hole" % [shaped.id, k])
			for j: int in owned.kind.size():
				if j != k and owned.kind[j] == Exact.HOLE and owned.frames[j].origin.distance_to(at) < 1.0:
					_ok(false, "%s: hole put back at LDraw %s doubles connector %d" % [shaped.id, _ld(at), j])
		var added: int = owned.kind.size() - n
		if added > 0:
			with_added += 1
			added_all += added
			var studs: Dictionary = {}
			for k: int in n:
				if owned.kind[k] == Exact.STUD and _up(owned, k):
					var s: Vector3 = owned.frames[k].origin
					studs[Vector2i(roundi(s.x), roundi(s.z))] = s.y
			var labelled := PackedStringArray()
			for k: int in n:
				if owned.kind[k] != Exact.HOLE or owned.sub[k] != Exact.S_HOLE or not _up(owned, k):
					continue
				var h: Vector3 = owned.frames[k].origin
				var column := Vector2i(roundi(h.x), roundi(h.z))
				if studs.has(column) and float(studs[column]) > h.y:
					labelled.append(_ld(h))
			control.append("%s\t%s" % [shaped.id, " ".join(labelled)])
			var again: int = Exact.own(owned, shaped.bounds, bytes).kind.size()
			_ok(again == owned.kind.size(), "%s: own read again adds %d more holes" % [shaped.id,
				again - n - added])
		rows.append("%s\t%s\t%s\t%d\t%d\t%s\t%s" % [shaped.mesh_hash, shaped.id, shaped.name.strip_edges(), n, added,
			" ".join(where), digest])
	own_each.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	print("shapes %d, refused by own %d, with holes added %d, holes added %d" % [shapes, refused, with_added,
		added_all])
	print("time: parse all %d ms, own all %d ms; own per shape median %d us, 99th %d us, most %s" % [parse_us / 1000,
		own_us / 1000, own_each[own_each.size() / 2][0], own_each[own_each.size() * 99 / 100][0],
		own_each[own_each.size() - 1]])
	print("scan %d ms" % (Time.get_ticks_msec() - began))
	if not dump.is_empty():
		var f := FileAccess.open(dump, FileAccess.WRITE)
		f.store_string("\n".join(rows) + "\n")
		f.close()
		var g := FileAccess.open(dump.get_basename() + "_control.tsv", FileAccess.WRITE)
		g.store_string("\n".join(control) + "\n")
		g.close()
	print("exrev45b: %d passed, %d failed" % [_passes, _fails])
	quit(1 if _fails > 0 else 0)
