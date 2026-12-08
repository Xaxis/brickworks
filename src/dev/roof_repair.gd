## Repair a pitched roof that does not close or does not rest, keeping the rest
## of the model as it is (owner, 12-07: the AI-built sets' roofs "don't
## physically work nor sit flat"; roofbuild2). The roof's two highest halves
## facing each other (ridge along z) are taken off with their hinges and laid
## again by the app's roof pattern (Roofs) on the same eave walls, at the same
## pitch, in the same colours and as long along the ridge: cut to meet, the
## left lapping the right's top edge and resting on it, its top row the cap.
## The house's own gables stay ("gables": false). A part of the old ridge the
## new halves would run into (a cap or a beam over the old gap) is taken off
## too, and said; nothing else is.
##
##   godot --headless --path . --script src/dev/roof_repair.gd -- \
##     --repair=IN.mpd --repaired=OUT.mpd [--overhang=N] [--cap=COLOUR]
##
## OUT is the model as the app saves it (ModelStore.export_to). It is audited
## whole by roof_audit (this extends it); exits 1 unless the audit passes.
extends "res://src/dev/roof_audit.gd"

const STUD_LDU := 20.0
const PLATE_LDU := 8.0


func _initialize() -> void:
	_repair_main()


func _repair_main() -> void:
	var source: String = ""
	var target: String = ""
	var over: int = -1
	var cap: int = -1
	var lap: String = ""
	var keep: String = ""
	## --colour= and --under= in place of the colours read off the old halves'
	## tiles and plates (a snow roof's white top is its plates').
	var colours: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--repair="):
			source = argument.trim_prefix("--repair=")
		elif argument.begins_with("--repaired="):
			target = argument.trim_prefix("--repaired=")
		elif argument.begins_with("--overhang="):
			over = argument.trim_prefix("--overhang=").to_int()
		elif argument.begins_with("--cap="):
			cap = argument.trim_prefix("--cap=").to_int()
		elif argument.begins_with("--lap="):
			lap = argument.trim_prefix("--lap=")
		elif argument.begins_with("--keep="):
			keep = argument.trim_prefix("--keep=")
		elif argument.begins_with("--colour="):
			colours["color"] = argument.trim_prefix("--colour=").to_int()
		elif argument.begins_with("--under="):
			colours["under_color"] = argument.trim_prefix("--under=").to_int()
	if source.is_empty() or target.is_empty() or not await _setup():
		print("roof_repair: --repair=IN --repaired=OUT, and a catalogue")
		quit(1)
		return
	print("before: %s" % _gate_line(source, await _audit(source)))
	_store.open_text(FileAccess.get_file_as_string(source), source.get_file())
	var roof: Dictionary = _roof()
	if roof.is_empty():
		print("roof_repair: no two roof halves leaning opposite ways about a ridge along z, on 3937 hinges")
		quit(1)
		return
	var pattern: Dictionary = roof["pattern"]
	if over >= 0:
		pattern["overhang"] = over
	if cap >= 0:
		pattern["cap"] = cap
	if not lap.is_empty():
		pattern["lap"] = lap
	pattern.merge(colours, true)
	if cap < 0 and colours.has("color"):
		pattern["cap"] = colours["color"]
	print("old halves: %d parts and %d hinge bases; laid again as %s" % [(roof["parts"] as Array).size(),
		(roof["bases"] as Array).size(), JSON.stringify(pattern)])
	var design: Dictionary = {}
	if keep in ["left", "right"]:
		# One half kept as it is (something stands on it: the chalet's chimney
		# on its hinge), the other laid again to lap its top edge.
		var gone: int = 0 if keep == "right" else 1
		for brick: BrickWorld.Brick in (roof["halves"] as Array)[gone] + (roof["half_bases"] as Array)[gone]:
			_world.remove_brick(brick.id)
		design = _half(roof, gone, pattern)
		if design.is_empty():
			print("roof_repair: no pitch from 15 to 65 degrees laps the kept half's top edge")
			quit(1)
			return
	else:
		for brick: BrickWorld.Brick in roof["parts"] + roof["bases"]:
			_world.remove_brick(brick.id)
		var trouble: Array = []
		var said: Array = []
		design = _assistant._with_roofs({"patterns": [pattern]}, trouble, said)
		if not trouble.is_empty():
			print("roof_repair: %s" % "; ".join(trouble))
			quit(1)
			return
		print(said[0])
	var model: Assistant.Model = _assistant._read_model({"name": "repair", "sections": design["sections"],
		"bricks": design["bricks"]})
	var added: Array = []
	for placement: Assistant.Placement in model.placements:
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh == null:
			continue
		var section: Assistant.Section = model.sections.get(placement.section)
		var id: int = _world.add_brick(placement.part, placement.color,
			_assistant._transform(placement, mesh, section))
		if id != 0:
			added.append(id)
	print("laid %d parts" % added.size())
	# What of the old ridge the new halves run into, taken off.
	var taken: Array = []
	for round_: int in 3:
		_store.export_to(target, _store.title)
		var row: Dictionary = await _audit(target)
		var clashes: Array = (row.get("faults", []) as Array).filter(func(fault: Dictionary) -> bool:
			return str(fault.get("kind", "")) in ["collision", "sunk", "floating"])
		if clashes.is_empty():
			break
		# The audit opened the file again: the new parts by where they are.
		var by_place: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			by_place[brick.id] = brick
		var off: Dictionary = {}
		for fault: Dictionary in clashes:
			# A run into the new halves takes off the old part; a piece of the
			# old ridge left held by nothing (a beam's end under a cap taken
			# off) goes too, every part of it, while it is within the roof's span.
			var ids: Array = [fault.get("id", 0), fault.get("other_id", 0)]
			if str(fault.get("kind", "")) == "floating":
				ids = fault.get("members", [])
			for key: Variant in ids:
				var brick: BrickWorld.Brick = by_place.get(int(key))
				if brick != null and str(fault.get("kind", "")) == "floating":
					var middle: float = _box(brick).get_center().x
					if middle < float(roof["from_x"]) or middle > float(roof["to_x"]):
						continue
				if brick == null or not BrickLattice.is_square_to_grid(brick.transform.basis.orthonormalized()):
					continue
				if brick.part_id in ["3937", "3938"] or _box(brick).end.y < float(roof["eave"]):
					continue
				off[brick.id] = brick
		if off.is_empty():
			break
		for brick: BrickWorld.Brick in off.values():
			taken.append("%s (colour %d) at %s" % [brick.part_id, brick.color_code, brick.transform.origin])
			_world.remove_brick(brick.id)
	_store.export_to(target, _store.title)
	if not taken.is_empty():
		print("taken off the old ridge: %s" % ", ".join(taken))
	var after: Dictionary = await _audit(target)
	_say(after)
	var line: String = _gate_line(target, after)
	print("after: %s" % line)
	quit(0 if line.begins_with("AUDIT PASS") else 1)


## The roof's highest two halves facing each other about a ridge along z, and
## the pattern that lays them again: {"parts", "bases", "eave", "pattern"}.
func _roof() -> Dictionary:
	var groups: Dictionary = {}    ## lean in whole degrees about z -> [bricks]
	for brick: BrickWorld.Brick in _world.bricks():
		var basis: Basis = brick.transform.basis.orthonormalized()
		if BrickLattice.is_square_to_grid(basis):
			continue
		var up: Vector3 = basis.y
		for column: Vector3 in [basis.x, basis.z]:
			if absf(column.y) > absf(up.y):
				up = column
		if up.y < 0.0:
			up = -up
		if up.y < 0.2 or up.y > 0.985 or absf(up.z) > 0.02:
			continue
		var lean: int = roundi(rad_to_deg(atan2(up.x, up.y)))
		if not groups.has(lean):
			groups[lean] = []
		(groups[lean] as Array).append(brick)
	var best: Array = []
	var highest: float = -INF
	for lean: int in groups:
		# The left half's face looks toward -x: it rises toward +x.
		if lean >= 0 or not groups.has(-lean):
			continue
		var height: float = maxf(_top_of(groups[lean]), _top_of(groups[-lean]))
		if height > highest:
			highest = height
			best = [groups[lean], groups[-lean], absf(float(lean))]
	if best.is_empty():
		return {}
	var bases: Array = []
	var half_bases: Array = []
	var feet: Array = []    ## per half: [stud x, plates y]
	for half: Array in [best[0], best[1]]:
		var tops: Array = half.filter(func(brick: BrickWorld.Brick) -> bool: return brick.part_id == "3938")
		var found: Array = []
		for brick: BrickWorld.Brick in _world.bricks():
			if brick.part_id != "3937":
				continue
			for top: BrickWorld.Brick in tops:
				if brick.transform.origin.distance_to(top.transform.origin) < 24.0:
					found.append(brick)
					break
		if found.is_empty():
			return {}
		bases.append_array(found)
		half_bases.append(found)
		var box: AABB = _box(found[0])
		feet.append([roundi(box.position.x / STUD_LDU), roundi(box.position.y / PLATE_LDU)])
	var z_lo: float = INF
	var z_hi: float = -INF
	var tiles: Dictionary = {}
	var plates: Dictionary = {}
	var top: float = maxf(_top_of(best[0]), _top_of(best[1]))
	for brick: BrickWorld.Brick in best[0] + best[1]:
		var box: AABB = _box(brick)
		z_lo = minf(z_lo, box.position.z)
		z_hi = maxf(z_hi, box.end.z)
		if brick.part_id in ["3937", "3938"]:
			continue
		var kind: Dictionary = tiles if _is_tile(brick.part_id) else plates
		kind[brick.color_code] = int(kind.get(brick.color_code, 0)) + 1
	var lo: int = roundi(z_lo / STUD_LDU)
	var hi: int = roundi(z_hi / STUD_LDU)
	var tile: int = _most(tiles, 72)
	var pattern: Dictionary = {"pattern": "roof", "at": {"x": feet[0][0], "y": feet[0][1], "z": lo + 1},
		"span": int(feet[1][0]) - int(feet[0][0]) + 1, "eaves": hi - lo - 2, "pitch": best[2],
		"overhang": 1, "gable_overhang": 1, "color": tile, "under_color": _most(plates, tile),
		"cap": tile, "hinge_color": (bases[0] as BrickWorld.Brick).color_code, "gables": false}
	return {"parts": best[0] + best[1], "bases": bases, "halves": [best[0], best[1]], "half_bases": half_bases,
		"feet": feet, "eave": float(feet[0][1]) * PLATE_LDU,
		"pattern": pattern, "top": top, "from_x": float(feet[0][0]) * STUD_LDU,
		"to_x": float(int(feet[1][0]) + 1) * STUD_LDU}


## Half [param gone] (0 the left, 1 the right) laid again on its own eave to
## lap the kept half's top edge [constant Roofs.LAP] over it, at the pitch
## nearest the old one: {"sections", "bricks"}, or {} when none laps it.
func _half(roof: Dictionary, gone: int, pattern: Dictionary) -> Dictionary:
	var kept: Array = (roof["halves"] as Array)[1 - gone]
	var old: float = float(pattern["pitch"])
	# The kept half's top edge, top and bottom corners, by its parts' corners up its slope.
	var lean: float = deg_to_rad(old)
	var up_slope := Vector3(cos(lean), sin(lean), 0.0) if gone == 1 else Vector3(-cos(lean), sin(lean), 0.0)
	var normal := Vector3(-sin(lean), cos(lean), 0.0) if gone == 1 else Vector3(sin(lean), cos(lean), 0.0)
	var most: float = -INF
	var corners: Array = []
	for brick: BrickWorld.Brick in kept:
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		for i: int in 8:
			var corner: Vector3 = brick.transform * mesh.bounds.get_endpoint(i)
			corners.append(corner)
			most = maxf(most, corner.dot(up_slope))
	var top: float = -INF
	var bottom: float = INF
	var z: float = 0.0
	for corner: Vector3 in corners:
		if corner.dot(up_slope) >= most - 0.5:
			top = maxf(top, corner.dot(normal))
			bottom = minf(bottom, corner.dot(normal))
			z = corner.z
	var edge: Array = [up_slope * most + normal * top + Vector3(0, 0, z),
		up_slope * most + normal * bottom + Vector3(0, 0, z)]
	var feet: Array = roof["feet"][gone]
	var at: Dictionary = pattern["at"]
	var sign: float = 1.0 if gone == 0 else -1.0
	var name: String = "roof left" if gone == 0 else "roof right"
	var raw: Dictionary = {"name": name, "x": feet[0], "y": feet[1], "z": int(at["z"]) + 1, "roll": sign * old,
		"hinge": "tilting", "hinge_color": pattern["hinge_color"]}
	var section: Assistant.Section = _assistant._fitted_hinge(raw)
	if section == null:
		return {}
	# The pitch: where the kept edge's higher corner stands LAP under this half.
	var gap := func(pitch: float) -> float:
		section.roll = sign * pitch
		var worst: float = -INF
		for point: Vector3 in edge:
			worst = maxf(worst, (section.placed().affine_inverse() * point).y)
		return worst + Roofs.LAP
	var roots: Array = []
	var was: float = gap.call(15.0)
	var pitch: float = 15.25
	while pitch <= 65.0:
		var now: float = gap.call(pitch)
		if signf(now) != signf(was):
			var lo: float = pitch - 0.25
			var hi: float = pitch
			for _n: int in 30:
				var mid: float = (lo + hi) * 0.5
				if signf(gap.call(mid)) == signf(was):
					lo = mid
				else:
					hi = mid
			roots.append((lo + hi) * 0.5)
		was = now
		pitch += 0.25
	var best: float = NAN
	for root: float in roots:
		section.roll = sign * root
		var reach: float = (section.placed().affine_inverse() * edge[0]).x * sign
		if reach < 2.0 * STUD_LDU or reach > 40.0 * STUD_LDU:
			continue
		if is_nan(best) or absf(root - old) < absf(best - old):
			best = root
	if is_nan(best):
		return {}
	section.roll = sign * best
	raw["roll"] = snappedf(sign * best, 0.001)
	var over: int = int(pattern["overhang"])
	var reach: float = (section.placed().affine_inverse() * edge[0]).x * sign
	var long: int = ceili((reach + Roofs.PAST) / STUD_LDU + over + (0.0 if gone == 0 else 1.0) - 0.001)
	var low: int = -over if gone == 0 else 1 + over - long
	var g: int = int(pattern["gable_overhang"])
	var eaves: int = int(pattern["eaves"])
	var bricks: Array = []
	Roofs._panel(bricks, name, false, low, long, -1 - g, eaves - 1 + g, int(pattern["under_color"]),
		int(pattern["color"]), (long - 1) if gone == 0 else 0, int(pattern["cap"]))
	var last: int = eaves - 4
	if last >= 2:
		var count: int = 1 + ceili(last / 4.0)
		for n: int in range(1, count):
			var along: int = roundi(last * n / float(count - 1))
			bricks.append({"part": "3937", "color": raw["hinge_color"], "x": section.x, "y": section.y,
				"z": section.z + along, "rot": section.base_rot})
			bricks.append({"part": "3938", "color": raw["hinge_color"], "x": section.top_at.x,
				"y": section.top_at.y, "z": section.top_at.z + along, "rot": section.top_rot, "section": name})
	print("%s laid again: %d studs up its slope at %.1f degrees (was %.1f), lapping the kept half's top edge" % [
		name, long, best, old])
	return {"sections": [raw], "bricks": bricks}


## The tiles a roof's half is surfaced with, which give the new halves' colour.
static func _is_tile(part: String) -> bool:
	return part in ["2431", "3069b", "3070b", "63864", "6636", "4162", "3068b", "87079", "26603", "69729",
		"3633", "2412b", "15068", "3070", "3069"]


static func _most(counts: Dictionary, otherwise: int) -> int:
	var best: int = otherwise
	var most: int = 0
	for key: int in counts:
		if int(counts[key]) > most:
			most = int(counts[key])
			best = key
	return best


func _box(brick: BrickWorld.Brick) -> AABB:
	var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
	return (brick.transform * mesh.bounds).abs() if mesh != null else AABB(brick.transform.origin, Vector3.ZERO)


func _top_of(bricks: Array) -> float:
	var top: float = -INF
	for brick: BrickWorld.Brick in bricks:
		top = maxf(top, _box(brick).end.y)
	return top
