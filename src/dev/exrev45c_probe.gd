## exrev45c: a fresh review of snot45c (the holes a part's labels miss, judged once on the real LDraw mesh and
## read from data/holes_put_back.txt by Exact.own).
##
##   godot --headless --path . --script src/dev/exrev45c_probe.gd -- [--cases=PATH] [--catalogue]
##
## T: every row of the table, read as the app reads it (Exact.shape_for) beside Exact.parse alone: each labelled
##    connector kept as it was; exactly the row's holes added, each a hole/hole pointing up on its stud's line at
##    its labelled hole's level and framed as it; none on another hole; a second own adding none; a shape read
##    twice the same; a shape whose bytes differ by one byte given none.
## N: shapes not in the table (a sample) read as parse reads them.
## A: attachment_points (the connector's tool) names the hole put back under 3936's slanted-edge stud.
## H: from --cases (part, the foot in LDraw's frame, what real LEGO does: held or apart), a 1 x 1 plate hung by
##    its stud alone under the place, the part held to the floor by a column under a labelled hole, through the
##    studio's check (Assistant._check, as Brickify's lay and check_design ask it). A verdict against real LEGO FAILs.
## C (--catalogue): what the table costs a read: the table read, and put_back_holes over every catalogue shape
##    whose size is a row's, against parse of the same shapes.
## Ends "exrev45c: N passed, M failed".
extends SceneTree

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run()


func _arg(name: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
		if a == name:
			return "1"
	return ""


func _ok(what: String, ok: bool) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		print("     FAIL: " + what)


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("FAIL: no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = _world
	_assistant.builder = _builder
	get_root().add_child(_assistant)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	if Exact.shape_for(_library, "3001") == null:
		print("FAIL: no exact shapes in this build")
		quit(1)
		return
	_assistant.floor_kind = func() -> String: return ModelFloor.NONE
	var rows: Array = _table()
	print("T: %d rows of %s" % [rows.size(), Exact.HOLES_PUT_BACK])
	_table_rows(rows)
	_not_in_table(rows)
	await _attachment()
	var cases: String = _arg("--cases")
	if not cases.is_empty():
		_hangs(cases)
	if not _arg("--catalogue").is_empty():
		_cost(rows)
	print("exrev45c: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## The table's rows as the file has them: {size, md5, mesh, parts, pairs}.
func _table() -> Array:
	var out: Array = []
	for line: String in FileAccess.get_file_as_string(Exact.HOLES_PUT_BACK).split("\n", false):
		if line.begins_with("#"):
			continue
		var c: PackedStringArray = line.split("\t")
		var pairs: Array = []
		for p: String in c[4].split(" ", false):
			pairs.append([int(p.get_slice(":", 0)), int(p.get_slice(":", 1))])
		out.append({"size": int(c[0]), "md5": c[1], "mesh": c[2], "parts": c[3].split(","), "pairs": pairs})
	return out


static func _ld(p: Vector3) -> Vector3:
	return Vector3(p.x, -p.y, -p.z)


func _same(a: Exact.Shape, i: int, b: Exact.Shape, j: int) -> bool:
	return a.kind[i] == b.kind[j] and a.sub[i] == b.sub[j] and a.pol[i] == b.pol[j] \
		and is_equal_approx(a.length[i], b.length[j]) and a.frames[i].is_equal_approx(b.frames[j])


func _table_rows(rows: Array) -> void:
	var shapes: int = 0
	var holes: int = 0
	for row: Dictionary in rows:
		var part: String = ""
		for p: String in row["parts"]:
			if _library.parts.has(p):
				part = p
				break
		if part.is_empty():
			print("   T %s: none of %s is in the catalogue" % [row["mesh"], row["parts"]])
			continue
		var info: PartLibrary.PartInfo = _library.parts[part]
		var path: String = Exact.file_for(_library, part)
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var raw: Exact.Shape = Exact.parse(bytes)
		var got: Exact.Shape = Exact.shape_for(_library, part)
		_ok("%s: the file is the row's bytes (size %d vs %d)" % [part, bytes.size(), row["size"]],
			bytes.size() == int(row["size"]))
		if raw == null or got == null:
			_ok("%s: read" % part, false)
			continue
		shapes += 1
		var n: int = raw.kind.size()
		var pairs: Array = row["pairs"]
		_ok("%s: %d labelled + %d put back = %d connectors, got %d" % [part, n, pairs.size(), n + pairs.size(),
			got.kind.size()], got.kind.size() == n + pairs.size())
		var kept: bool = true
		for k: int in mini(n, got.kind.size()):
			kept = kept and _same(raw, k, got, k)
		_ok("%s: every labelled connector kept as it was" % part, kept)
		for e: int in mini(pairs.size(), got.kind.size() - n):
			var at: int = n + e
			var stud: int = pairs[e][0]
			var like: int = pairs[e][1]
			holes += 1
			var want := Vector3(raw.frames[stud].origin.x, raw.frames[like].origin.y, raw.frames[stud].origin.z)
			_ok("%s hole %d: a hole/hole on stud %d's line at hole %d's level (%s, want %s)" % [part, at, stud, like,
				got.frames[at].origin, want],
				got.kind[at] == Exact.HOLE and got.sub[at] == Exact.S_HOLE
				and got.frames[at].origin.is_equal_approx(want)
				and got.frames[at].basis.is_equal_approx(raw.frames[like].basis)
				and raw.kind[stud] == Exact.STUD and (-raw.frames[stud].basis.y).y >= Exact.AXIS_THR
				and (-got.frames[at].basis.y).y >= Exact.AXIS_THR)
			# On no other hole: neither a labelled one nor another put back.
			var clash: Array = []
			for k: int in got.kind.size():
				if k != at and got.kind[k] == Exact.HOLE \
						and got.frames[k].origin.distance_to(got.frames[at].origin) < 1.0:
					clash.append(k)
			_ok("%s hole %d at LDraw %s stands on no other hole (%s)" % [part, at, _ld(got.frames[at].origin),
				clash], clash.is_empty())
		# Read again: own on a shape it has given holes to adds none; a fresh read is the same.
		var size_before: int = got.kind.size()
		var again: Exact.Shape = Exact.own(got, info.bounds, bytes)
		_ok("%s: a second own adds none (%d -> %d)" % [part, size_before, again.kind.size() if again else -1],
			again != null and again.kind.size() == size_before)
		var fresh: Exact.Shape = Exact.own(Exact.parse(bytes), info.bounds, bytes)
		var alike: bool = fresh != null and fresh.kind.size() == size_before
		for k: int in mini(size_before, fresh.kind.size() if fresh else 0):
			alike = alike and _same(fresh, k, got, k)
		_ok("%s: read again from its bytes, the same shape" % part, alike)
		# A byte of a piece changed: not these bytes, so none put back (the row is for exactly the file).
		var other: PackedByteArray = bytes.duplicate()
		other[other.size() - 1] = (other[other.size() - 1] + 1) % 256
		var stale: Exact.Shape = Exact.own(Exact.parse(other), info.bounds, other)
		_ok("%s: bytes not the row's are given none" % part, stale == null or stale.kind.size() == n)
	print("T: %d shapes, %d holes checked" % [shapes, holes])


func _not_in_table(rows: Array) -> void:
	var sizes: Dictionary = {}
	for row: Dictionary in rows:
		sizes[int(row["size"])] = true
	var ids: Array = _library.parts.keys()
	ids.sort()
	var seen: Dictionary = {}
	var checked: int = 0
	var same_size: int = 0
	for i: int in range(0, ids.size(), maxi(1, ids.size() / 400)):
		var part: String = ids[i]
		var info: PartLibrary.PartInfo = _library.parts[part]
		if info.mesh_hash.is_empty() or seen.has(info.mesh_hash):
			continue
		seen[info.mesh_hash] = true
		var path: String = Exact.file_for(_library, part)
		if not FileAccess.file_exists(path):
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var raw: Exact.Shape = Exact.parse(bytes)
		if raw == null:
			continue
		var got: Exact.Shape = Exact.own(Exact.parse(bytes), info.bounds, bytes)
		if got == null:
			continue
		var in_table: bool = rows.any(func(r: Dictionary) -> bool: return r["mesh"] == info.mesh_hash)
		if in_table:
			continue
		checked += 1
		if sizes.has(bytes.size()):
			same_size += 1
		_ok("N %s (%s): not in the table, %d connectors as parsed, got %d" % [part, info.mesh_hash,
			raw.kind.size(), got.kind.size()], got.kind.size() == raw.kind.size())
	print("N: %d shapes not in the table read as parsed (%d of them a row's size)" % [checked, same_size])


func _attachment() -> void:
	var answer: String = await _assistant._attachment_points({"part": "3936", "x": 0, "y": 0, "z": 0, "rot": 0})
	var holes: PackedStringArray = PackedStringArray()
	for line: String in answer.split("\n"):
		if line.strip_edges().begins_with("hole") or line.contains("anti-stud") or line.contains("tube"):
			holes.append(line.strip_edges())
	print("A: attachment_points of 3936, its hole lines (%d):\n     %s" % [holes.size(), "\n     ".join(holes)])
	_ok("A: attachment_points names 9 holes under 3936's 9 studs (%d)" % holes.size(), holes.size() >= 9)


## The cases: part, x, y, z (the foot, LDraw frame), truth (held or apart), and why, a tab between.
func _hangs(path: String) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		_ok("H: the cases file %s could be read" % path, false)
		return
	for line: String in text.split("\n", false):
		if line.begins_with("#"):
			continue
		var c: PackedStringArray = line.split("\t")
		if c.size() < 5:
			continue
		_hang(c[0], Vector3(float(c[1]), float(c[2]), float(c[3])), c[4], c[5] if c.size() > 5 else "")


func _hang(part: String, foot: Vector3, truth: String, why: String) -> void:
	var path: String = Exact.file_for(_library, part)
	if not FileAccess.file_exists(path):
		print("   H %s: no exact shape" % part)
		return
	var raw: Exact.Shape = Exact.parse(FileAccess.get_file_as_bytes(path))
	var got: Exact.Shape = Exact.shape_for(_library, part)
	var put_back: bool = false
	for k: int in range(raw.kind.size(), got.kind.size()):
		if _ld(got.frames[k].origin).distance_to(foot) < 0.5:
			put_back = true
	# The support: a labelled up hole a stud or more across from the place, lowest first.
	var up_holes: Array = []
	for k: int in raw.kind.size():
		if raw.kind[k] == Exact.HOLE and raw.sub[k] == Exact.S_HOLE and (-raw.frames[k].basis.y).y >= Exact.AXIS_THR:
			up_holes.append(raw.frames[k].origin)
	var cell: Vector3 = _ld(foot)
	var holds: Array = up_holes.filter(func(h: Vector3) -> bool:
		return absf(h.x - cell.x) >= 19.5 or absf(h.z - cell.z) >= 19.5)
	if holds.is_empty():
		print("   H %s at %s: no labelled hole to hold it by" % [part, foot])
		return
	holds.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var h: Vector3 = holds[0]
	var need: float = maxf(h.y - raw.lo.y, h.y - cell.y + 16.0)
	var n: int = maxi(1, ceili(need / 24.0))
	var yh: float = -24.0 * n
	var X: float = -h.x
	var Y: float = yh + h.y
	var Z: float = h.z
	var lines: Array = []
	for k: int in n:
		lines.append("1 4 0 %s 0 1 0 0 0 1 0 0 0 1 3005.dat" % [yh + 24.0 * k])
	lines.append("1 14 %s %s %s 1 0 0 0 1 0 0 0 1 %s.dat" % [X, Y, Z, part])
	lines.append("1 1 %s %s %s 1 0 0 0 1 0 0 0 1 3024.dat" % [X + cell.x, Y - cell.y, Z - cell.z])
	var text: String = "0 probe\n" + "\n".join(PackedStringArray(lines)) + "\n"
	_store.open_text(text, "probe.ldr")
	var model: Assistant.Model = _assistant._model_from_world()
	for placement: Assistant.Placement in model.placements:
		placement.mine = true
	_assistant.set("_strict_mine", true)
	var report: Dictionary = _assistant._check(model, true)
	_assistant.set("_strict_mine", false)
	var target: int = -1
	for i: int in model.placements.size():
		if model.placements[i].part == "3024":
			target = i
	var verdict: String = "held"
	if target < 0:
		verdict = "lost"
	else:
		for key: String in ["floating", "come_away", "unheld"]:
			if (report.get(key, []) as Array).has(target):
				verdict = "apart (%s)" % key
		if verdict == "held" and int(report.get("pieces", 1)) > 1:
			verdict = "apart (pieces %d)" % int(report.get("pieces", 1))
	var said: PackedStringArray = PackedStringArray()
	var found: Dictionary = report.get("exact", {})
	for kind: Variant in found:
		for sentence: Variant in found[kind]:
			said.append("%s: %s" % [kind, str(sentence).left(160)])
	print("   H %s under %s (LDraw %s): %s; plate %s; real LEGO %s (%s) | %s" % [
		"hole put back" if put_back else "no hole", part, foot, why, verdict, truth,
		str(report.get("summary", "")).left(120), " / ".join(said)])
	_ok("H %s at %s: the check says %s, real LEGO %s" % [part, foot, verdict, truth], verdict.begins_with(truth))


## What the table costs: its read, and put_back_holes over every catalogue shape a row's size, beside parse.
func _cost(rows: Array) -> void:
	var t0: int = Time.get_ticks_usec()
	for i: int in 20:
		Exact._read_put_back()
	var table_us: float = float(Time.get_ticks_usec() - t0) / 20.0
	var sizes: Dictionary = {}
	for row: Dictionary in rows:
		sizes[int(row["size"])] = true
	var seen: Dictionary = {}
	var shapes: int = 0
	var matched: int = 0
	var parse_us: int = 0
	var put_us: int = 0
	var lookup_us: int = 0
	for part: String in _library.parts:
		var info: PartLibrary.PartInfo = _library.parts[part]
		if info.mesh_hash.is_empty() or seen.has(info.mesh_hash):
			continue
		seen[info.mesh_hash] = true
		var path: String = Exact.file_for(_library, part)
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var size: int = f.get_length()
		f.close()
		shapes += 1
		var l0: int = Time.get_ticks_usec()
		var hit: bool = sizes.has(size)
		lookup_us += Time.get_ticks_usec() - l0
		if not hit:
			continue
		matched += 1
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var p0: int = Time.get_ticks_usec()
		var shape: Exact.Shape = Exact.parse(bytes)
		parse_us += Time.get_ticks_usec() - p0
		if shape == null:
			continue
		var q0: int = Time.get_ticks_usec()
		Exact.put_back_holes(shape, bytes)
		put_us += Time.get_ticks_usec() - q0
	print("C: the table read %.2f ms; %d catalogue shapes, %d a row's size: put_back_holes %.1f ms over them " % [
		table_us / 1000.0, shapes, matched, put_us / 1000.0]
		+ "(parse of the same %.1f ms); a size looked up for the other %d: %.1f ms" % [parse_us / 1000.0,
		shapes - matched, lookup_us / 1000.0])
