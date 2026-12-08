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
##     [--cupola=X,Z,W,D[,PART[,COLOUR]]]
##
## --cupola seats what stood over X,Z (a cupola's head) on the ridge itself, on
## a hinge on the lapping half's cap turned level and a base PART (3022): both
## halves stay whole. The new parts go in steps of their own after the file's,
## a half a step, and a column's in the step of what it stands on, so each is
## put onto what is built and seen there (Tested's steps).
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
	## --trim=, --snow= and --opening=X,Z,W,D dress both halves alike (Roofs);
	## --column=X,Z,W,D[,PART[,COLOUR]] is an opening with a column standing in it.
	var dress: Dictionary = {}
	var columns: Array = []
	## --cupola=X,Z,W,D[,PART[,COLOUR]]: what stood there (a cupola's head)
	## seated on the ridge on a base PART, through nothing (_seat).
	var cupola: Dictionary = {}
	var gambrel: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--cupola="):
			var bits: PackedStringArray = argument.trim_prefix("--cupola=").split(",")
			if bits.size() < 4:
				print("roof_repair: --cupola wants X,Z,W,D in studs")
				quit(1)
				return
			cupola = {"at": {"x": bits[0].to_int(), "z": bits[1].to_int(), "w": bits[2].to_int(),
				"d": bits[3].to_int()}, "part": bits[4] if bits.size() > 4 else "3022",
				"color": bits[5].to_int() if bits.size() > 5 else 72}
		elif argument.begins_with("--trim="):
			dress["trim"] = argument.trim_prefix("--trim=").to_int()
		elif argument.begins_with("--snow="):
			dress["snow"] = argument.trim_prefix("--snow=").to_int()
		elif argument.begins_with("--opening=") or argument.begins_with("--column="):
			var bits: PackedStringArray = argument.get_slice("=", 1).split(",")
			if bits.size() < 4:
				print("roof_repair: %s wants X,Z,W,D in studs" % argument)
				quit(1)
				return
			var opening: Dictionary = {"x": bits[0].to_int(), "z": bits[1].to_int(), "w": bits[2].to_int(),
				"d": bits[3].to_int()}
			if not dress.has("openings"):
				dress["openings"] = []
			(dress["openings"] as Array).append(opening)
			if argument.begins_with("--column="):
				columns.append({"at": opening, "part": bits[4] if bits.size() > 4 else "3003",
					"color": bits[5].to_int() if bits.size() > 5 else 71,
					"rise": bits[6].to_int() if bits.size() > 6 else 0})
		elif argument == "--gambrel":
			gambrel = true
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
	pattern.merge(dress, true)
	if cap < 0 and colours.has("color"):
		pattern["cap"] = colours["color"]
	if cap < 0 and dress.has("snow"):
		pattern["cap"] = dress["snow"]
	# What stood where a column rises (a chimney's top, a cupola), taken off to
	# stand again on the column once the roof is laid.
	for column: Dictionary in columns:
		column["head"] = _head(column["at"], float(roof["eave"]), roof["parts"] + roof["bases"])
	if not cupola.is_empty():
		cupola["head"] = _head(cupola["at"], float(roof["eave"]), roof["parts"] + roof["bases"])
	print("old halves: %d parts and %d hinge bases; laid again as %s" % [(roof["parts"] as Array).size(),
		(roof["bases"] as Array).size(), JSON.stringify(pattern)])
	var design: Dictionary = {}
	if gambrel:
		# Its lower pair: the next pair down, steeper.
		var lower: Dictionary = _roof(1)
		if lower.is_empty() or float(lower["pattern"]["pitch"]) <= float(pattern["pitch"]):
			print("roof_repair: --gambrel wants a steeper pair of halves under the highest")
			quit(1)
			return
		# What stands under the breaks, across the ridge: the purlins and the
		# upper hinges' bases on them, the gables, within the roof's length.
		var z_lo: float = INF
		var z_hi: float = -INF
		for brick: BrickWorld.Brick in roof["parts"]:
			z_lo = minf(z_lo, _box(brick).position.z)
			z_hi = maxf(z_hi, _box(brick).end.z)
		var walls: Array = []
		for brick: BrickWorld.Brick in _world.bricks():
			if not BrickLattice.is_square_to_grid(brick.transform.basis.orthonormalized()) \
					or (lower["bases"] as Array).has(brick):
				continue
			var box: AABB = _box(brick)
			if box.end.z > z_lo and box.position.z < z_hi and box.end.y > float(lower["eave"]) + 1.0:
				walls.append(Rect2(box.position.x, box.position.y, box.size.x, box.size.y))
		for brick: BrickWorld.Brick in roof["parts"] + roof["bases"] + lower["parts"] + lower["bases"]:
			_world.remove_brick(brick.id)
		design = _gambrel(lower, pattern, walls)
		if design.is_empty():
			quit(1)
			return
		roof["from_x"] = minf(float(roof["from_x"]), float(lower["from_x"]))
		roof["to_x"] = maxf(float(roof["to_x"]), float(lower["to_x"]))
		roof["eave"] = minf(float(roof["eave"]), float(lower["eave"]))
	elif keep in ["left", "right"]:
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
	if not cupola.is_empty() and not _seat_cupola(design, cupola, pattern):
		quit(1)
		return
	var model: Assistant.Model = _assistant._read_model({"name": "repair", "sections": design["sections"],
		"bricks": design["bricks"]})
	var added: Array = []
	## Each new part's section, a hinge's base its top's: the step it goes in.
	var groups: Dictionary = {}
	var places: Array = model.placements
	for n: int in places.size():
		var placement: Assistant.Placement = places[n]
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh == null:
			continue
		var section: Assistant.Section = model.sections.get(placement.section)
		var id: int = _world.add_brick(placement.part, placement.color,
			_assistant._transform(placement, mesh, section))
		if id != 0:
			added.append(id)
			var group: String = placement.section
			if placement.part == "3937" and n + 1 < places.size() \
					and (places[n + 1] as Assistant.Placement).part == "3938":
				group = (places[n + 1] as Assistant.Placement).section
			groups[id] = group
	print("laid %d parts" % added.size())
	if not cupola.is_empty():
		for id: int in _crown(cupola, added, groups):
			added.append(id)
			groups[id] = "cupola"
	_in_steps(added, groups, str(pattern.get("lap", "")).strip_edges().to_lower() in ["right", "front"])
	# What was laid here stays: the clashes below take off the old ridge only.
	var laid: Array = []
	for id: int in added:
		var brick: BrickWorld.Brick = _world.get_brick(id)
		laid.append([brick.part_id, brick.transform.origin])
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
				if laid.any(func(one: Array) -> bool: return str(one[0]) == brick.part_id \
						and (one[1] as Vector3).distance_to(brick.transform.origin) < 0.5):
					continue
				off[brick.id] = brick
		if off.is_empty():
			break
		for brick: BrickWorld.Brick in off.values():
			taken.append("%s (colour %d) at %s" % [brick.part_id, brick.color_code, brick.transform.origin])
			_world.remove_brick(brick.id)
	for column: Dictionary in columns:
		print(_stand(column))
	_store.export_to(target, _store.title)
	if not taken.is_empty():
		print("taken off the old ridge: %s" % ", ".join(taken))
	var after: Dictionary = await _audit(target)
	_say(after)
	var line: String = _gate_line(target, after)
	print("after: %s" % line)
	quit(0 if line.begins_with("AUDIT PASS") else 1)


## A gambrel laid again (--gambrel): its upper pair by [param pattern] on the
## purlins it stood on, lapped at the ridge; each half of [param lower] (the
## steeper pair) on its own eave wall, as long and as steep as puts its top
## edge [constant Roofs.LAP] under the upper half's eave overhang, nearest its
## old pitch: so each break meets and is closed from outside, the upper half
## resting on the lower's top edge there. {"sections", "bricks"}, or {}.
func _gambrel(lower: Dictionary, pattern: Dictionary, walls: Array) -> Dictionary:
	var trouble: Array = []
	var said: Array = []
	var design: Dictionary = _assistant._with_roofs({"patterns": [pattern]}, trouble, said)
	if not trouble.is_empty():
		print("roof_repair: %s" % "; ".join(trouble))
		return {}
	print(said[0])
	var sections: Array = (design["sections"] as Array).duplicate()
	var bricks: Array = (design["bricks"] as Array).duplicate()
	var old: float = float(lower["pattern"]["pitch"])
	var over: int = int(pattern["overhang"])
	var low_over: int = int(lower["pattern"]["overhang"])
	var thick: float = 3.0 if int(pattern.get("snow", -1)) >= 0 else 2.0
	var g: int = int(pattern["gable_overhang"])
	var eaves: int = int(pattern["eaves"])
	for side: int in 2:
		var upper: Assistant.Section = _assistant._fitted_hinge(sections[side])
		var feet: Array = lower["feet"][side]
		var sign: float = 1.0 if side == 0 else -1.0
		var name: String = "gambrel left" if side == 0 else "gambrel right"
		var raw: Dictionary = {"name": name, "x": feet[0], "y": feet[1], "z": int(pattern["at"]["z"]) + 1,
			"roll": sign * old, "hinge": "tilting", "hinge_color": lower["pattern"]["hinge_color"]}
		var section: Assistant.Section = _assistant._fitted_hinge(raw)
		if upper == null or section == null:
			print("roof_repair: the gambrel's hinges could not be fitted")
			return {}
		var frame: Transform3D = upper.placed().affine_inverse()
		var best: Array = []    ## [pitch, long, score, off the purlin]
		for long: int in range(2, 16):
			var end: float = Roofs._top_end(long, low_over, side == 0)
			var gap := func(p: float) -> float:
				section.roll = sign * p
				var worst: float = -INF
				for plates: float in [0.0, thick]:
					worst = maxf(worst, (frame * Roofs._corner(section, false, end, plates, 0.0)).y)
				return worst + Roofs.LAP
			var was: float = gap.call(35.0)
			var p: float = 35.25
			while p <= 85.0:
				var now: float = gap.call(p)
				if signf(now) != signf(was):
					var lo: float = p - 0.25
					var hi: float = p
					for _n: int in 30:
						var mid: float = (lo + hi) * 0.5
						if signf(gap.call(mid)) == signf(was):
							lo = mid
						else:
							hi = mid
					var root: float = (lo + hi) * 0.5
					section.roll = sign * root
					# Under the upper half's eave overhang, clear of its hinge's stud;
					# its top end clear of the purlin under the break, leaning on it.
					var x: float = (frame * Roofs._corner(section, false, end, thick, 0.0)).x
					var out: float = -x if side == 0 else x - Roofs.STUD
					var lean: float = _leaning(section, low_over, end, thick, walls)
					print("  %s: %d studs at %.2f degrees: %.1f LDU out under the eave, %s off the purlin" % [
						name, long, root, out, "into it" if lean < 0.0 else "%.2f LDU" % lean])
					if out > 1.0 and out < over * Roofs.STUD - 2.0 and lean >= 0.0:
						# Leaning on the purlin (within REST) first, then nearest the old pitch.
						var score: float = absf(root - old) + (0.0 if lean <= REST else 100.0)
						if best.is_empty() or score < float(best[2]):
							best = [root, long, score, lean]
				was = now
				p += 0.25
		if best.is_empty():
			print("roof_repair: no pitch from 35 to 85 degrees puts the %s's top edge under the upper half's eave" % name)
			return {}
		section.roll = sign * float(best[0])
		raw["roll"] = snappedf(sign * float(best[0]), 0.001)
		var long: int = best[1]
		var low: int = -low_over if side == 0 else 1 + low_over - long
		var eave: int = low if side == 0 else low + long - 1
		var trim: int = int(pattern.get("trim", -1))
		var snow: int = int(pattern.get("snow", -1))
		if trim >= 0 or snow >= 0:
			Roofs._dressed(bricks, name, false, low, long, -1 - g, eaves - 1 + g, eave, 1 if side == 0 else -1, {},
				int(pattern["under_color"]), int(pattern["color"]), -9999, int(pattern["cap"]), trim, snow)
		else:
			Roofs._panel(bricks, name, false, low, long, -1 - g, eaves - 1 + g, int(pattern["under_color"]),
				int(pattern["color"]), -1, int(pattern["cap"]))
		var last: int = eaves - 4
		if last >= 2:
			var count: int = 1 + ceili(last / 4.0)
			for n: int in range(1, count):
				var along: int = roundi(last * n / float(count - 1))
				bricks.append({"part": "3937", "color": raw["hinge_color"], "x": section.x, "y": section.y,
					"z": section.z + along, "rot": section.base_rot})
				bricks.append({"part": "3938", "color": raw["hinge_color"], "x": section.top_at.x,
					"y": section.top_at.y, "z": section.top_at.z + along, "rot": section.top_rot, "section": name})
		sections.append(raw)
		print("%s laid again: %d studs up its slope at %.1f degrees (was %.1f), its top edge under the upper half's eave, its top end %.2f LDU off the purlin under the break" % [
			name, long, float(best[0]), old, float(best[3])])
	return {"sections": sections, "bricks": bricks}


## How far a gambrel's lower half [param section], at its pitch, stands off
## what is under its break, LDU, or -1 when it runs into it: its upper half
## (from halfway up to its top end [param end], [param thick] plates thick)
## against [param walls], the sections across the ridge (x, y) of the parts
## square to the grid there (a purlin, its hinge bases, the gables).
func _leaning(section: Assistant.Section, low_over: int, end: float, thick: float, walls: Array) -> float:
	var eave_end: float = float(-low_over) if end > 0.0 else float(1 + low_over)
	var middle: float = (end + eave_end) * 0.5
	var slab := PackedVector2Array()
	for at: Array in [[middle, 0.0], [end, 0.0], [end, thick], [middle, thick]]:
		var p: Vector3 = Roofs._corner(section, false, float(at[0]), float(at[1]), 0.0)
		slab.append(Vector2(p.x, p.y))
	var least: float = INF
	for wall: Rect2 in walls:
		var inside: Rect2 = wall.grow(-0.25)
		var box := PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y), inside.end,
			Vector2(inside.position.x, inside.end.y)])
		if not Geometry2D.intersect_polygons(slab, box).is_empty():
			return -1.0
		for p: Vector2 in slab:
			least = minf(least, Vector2(maxf(maxf(wall.position.x - p.x, p.x - wall.end.x), 0.0),
				maxf(maxf(wall.position.y - p.y, p.y - wall.end.y), 0.0)).length())
		for corner: Vector2 in [wall.position, Vector2(wall.end.x, wall.position.y), wall.end,
				Vector2(wall.position.x, wall.end.y)]:
			for n: int in 4:
				least = minf(least, corner.distance_to(Geometry2D.get_closest_point_to_segment(corner, slab[n],
					slab[(n + 1) % 4])))
	return least


## The roof's [param rank]-th highest two halves facing each other about a
## ridge along z (0 the highest), and the pattern that lays them again:
## {"parts", "bases", "eave", "pattern"}.
func _roof(rank: int = 0) -> Dictionary:
	var groups: Dictionary = {}    ## lean in whole degrees about z -> [bricks]
	for brick: BrickWorld.Brick in _world.bricks():
		var basis: Basis = brick.transform.basis.orthonormalized()
		if BrickLattice.is_square_to_grid(basis):
			continue
		# Its own up, studs up the half (a gambrel's lower half leans 65
		# degrees); a part on its side in a half, the column most upright.
		var up: Vector3 = basis.y
		if up.y < 0.35:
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
	var pairs: Array = []
	for lean: int in groups:
		# The left half's face looks toward -x: it rises toward +x.
		if lean >= 0 or not groups.has(-lean):
			continue
		var height: float = maxf(_top_of(groups[lean]), _top_of(groups[-lean]))
		pairs.append([groups[lean], groups[-lean], absf(float(lean)), height])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[3]) > float(b[3]))
	if rank >= pairs.size():
		return {}
	var best: Array = pairs[rank]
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


## What stood over the column [param at] (studs {x, z, w, d}) above the roof's
## [param eave]: the parts square to the grid whose shape lies within it (a
## stud's half over, an old chimney stood off the grid on a hinge), taken off
## the model and kept as {"parts": [{part, color, at}], "box"} to stand again
## on the column. A hinge an old head stood on goes, not kept: it hinged
## nothing once the roof under it is laid again.
func _head(at: Dictionary, eave: float, roof_parts: Array) -> Dictionary:
	var lo := Vector2(float(at["x"]) * STUD_LDU - 10.0, float(at["z"]) * STUD_LDU - 10.0)
	var hi := Vector2(float(at["x"] + at["w"]) * STUD_LDU + 10.0, float(at["z"] + at["d"]) * STUD_LDU + 10.0)
	var skip: Dictionary = {}
	for brick: BrickWorld.Brick in roof_parts:
		skip[brick.id] = true
	var parts: Array = []
	var box := AABB()
	var gone: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if skip.has(brick.id) or not BrickLattice.is_square_to_grid(brick.transform.basis.orthonormalized()):
			continue
		var shape: AABB = _box(brick)
		if shape.position.y < eave - 0.5 or shape.position.x < lo.x or shape.end.x > hi.x \
				or shape.position.z < lo.y or shape.end.z > hi.y:
			continue
		gone.append(brick.id)
		if brick.part_id in ["3937", "3938"]:
			continue
		box = shape if parts.is_empty() else box.merge(shape)
		parts.append({"part": brick.part_id, "color": brick.color_code, "at": brick.transform})
	for id: int in gone:
		_world.remove_brick(id)
	print("column at %s: %d parts over it taken off to stand on it again" % [JSON.stringify(at), parts.size()])
	return {"parts": parts, "box": box}


## The cupola [param cupola] ({at, part, color}) seated ON the ridge, nothing
## through the roof (the lead, 12-07: a post through an opening read as a hole
## in the upper roof from every side, and showed daylight): the lapping half's
## top row, its cap, left bare of tiles over the two cells along the ridge
## from the head's corner, a tilting hinge on those studs turned back level
## (section "cupola", within that half, its base on the cap), and the base
## part on the hinge's top over the ridge, for the head ([method _crown]).
## Changes [param design]; false, said, when there is no cap to seat on.
func _seat_cupola(design: Dictionary, cupola: Dictionary, pattern: Dictionary) -> bool:
	var right: bool = str(pattern.get("lap", "")).strip_edges().to_lower() in ["right", "front"]
	var lap: String = "roof right" if right else "roof left"
	var half: Dictionary = {}
	for raw: Dictionary in design["sections"]:
		if str(raw.get("name", "")) == lap:
			half = raw
	# The tiles' plates up: a snow blanket's a plate higher.
	var y: int = 2 if int(pattern.get("snow", -1)) >= 0 else 1
	var lengths: Dictionary = {}
	for n: int in Roofs.TILES:
		lengths[Roofs.TILES[n]] = n
	var top: int = 0
	var any: bool = false
	for brick: Dictionary in design["bricks"]:
		if str(brick.get("section", "")) == lap and int(brick["y"]) == y and lengths.has(str(brick["part"])):
			if not any or (int(brick["x"]) < top if right else int(brick["x"]) > top):
				top = int(brick["x"])
			any = true
	if half.is_empty() or not any:
		print("roof_repair: --cupola found no cap on the lapping half to seat it on")
		return false
	var from: int = int(cupola["at"]["z"]) - int(half["z"])
	var to: int = from + 2
	var kept: Array = []
	for brick: Dictionary in design["bricks"]:
		var part: String = str(brick["part"])
		var start: int = int(brick["z"])
		var end: int = start + int(lengths.get(part, 0))
		if str(brick.get("section", "")) != lap or int(brick["y"]) != y or int(brick["x"]) != top \
				or not lengths.has(part) or end <= from or start >= to:
			kept.append(brick)
			continue
		# A cap tile over the seat: its cells either side tiled again.
		for run: Array in [[start, mini(end, from)], [maxi(start, to), end]]:
			var along: int = run[0]
			if int(run[1]) <= along:
				continue
			for piece: int in Roofs._split(int(run[1]) - along, Roofs.TILES.keys(), false):
				kept.append(Roofs._on(lap, false, Roofs.TILES[piece], int(brick["color"]), top, y, along, true))
				along += piece
	design["bricks"] = kept
	(design["sections"] as Array).append({"name": "cupola", "within": lap, "x": top, "y": y, "z": from,
		"roll": -float(half["roll"]), "hinge": "tilting", "hinge_color": int(pattern["cap"])})
	(design["bricks"] as Array).append({"part": cupola["part"], "color": cupola["color"], "x": -1 if right else 0,
		"y": 0, "z": 0, "rot": 0, "section": "cupola"})
	print("cupola: seated on the %s's cap (row %d, studs %d-%d along the ridge) on a tilting hinge turned level, a %s base on it" % [
		lap, top, from, to - 1, cupola["part"]])
	return true


## The head [param cupola] had ([method _head]) set on its base, laid with
## [param added] ([param groups] says which is the cupola's), centred on the
## base's top, its look kept: the new parts' ids.
func _crown(cupola: Dictionary, added: Array, groups: Dictionary) -> Array:
	var head: Dictionary = cupola["head"]
	var base: BrickWorld.Brick = null
	for id: int in added:
		var brick: BrickWorld.Brick = _world.get_brick(id)
		if str(groups.get(id, "")) == "cupola" and brick.part_id == str(cupola["part"]):
			base = brick
	if base == null or (head["parts"] as Array).is_empty():
		print("cupola: no base or no head to set on it")
		return []
	var box: AABB = _box(base)
	# Its top face, under its studs.
	var top := Vector3(box.get_center().x, box.end.y - Roofs.STUD_TALL, box.get_center().z)
	var old: AABB = head["box"]
	var shift := Vector3(top.x - old.get_center().x, top.y - old.position.y, top.z - old.get_center().z)
	var ids: Array = []
	for kept: Dictionary in head["parts"]:
		var was: Transform3D = kept["at"]
		var id: int = _world.add_brick(str(kept["part"]), int(kept["color"]), Transform3D(was.basis, was.origin + shift))
		if id != 0:
			ids.append(id)
	print("cupola: its head of %d parts on the base at %.1f LDU up (moved %.1f, %.1f, %.1f); the base %.1f LDU tall" % [
		ids.size(), top.y, shift.x, shift.y, shift.z, box.size.y])
	return ids


## The new parts in steps of their own after the model's last, a section a
## step: a gambrel's lower halves, the half lapped, the lapping half, then
## the cupola; so each goes onto what is already built and is seen there
## (Tested's steps: the app's plan of them put a 2 x 4 of the barn's down in
## the air). Only in a file with its author's steps; else the app plans all.
func _in_steps(added: Array, groups: Dictionary, right_laps: bool) -> void:
	var fresh: Dictionary = {}
	for id: int in added:
		fresh[id] = true
	var last: int = -1
	for brick: BrickWorld.Brick in _world.bricks():
		if not fresh.has(brick.id):
			last = maxi(last, brick.step)
	if last < 0:
		return
	var lapper: String = "roof right" if right_laps else "roof left"
	var rank := func(group: String) -> int:
		if group.begins_with("gambrel"):
			return 1
		if group == "cupola":
			return 4
		if group == lapper:
			return 3
		return 2 if group.begins_with("roof") else 0
	var ranks: Array = []
	for id: int in added:
		var r: int = rank.call(str(groups.get(id, "")))
		if not ranks.has(r):
			ranks.append(r)
	ranks.sort()
	for id: int in added:
		_world.get_brick(id).step = last + 1 + ranks.find(rank.call(str(groups.get(id, ""))))
	print("the new parts in %d steps of their own after the model's %d" % [ranks.size(), last + 1])


## A column [param column] ({at, part, color, head}) built up from the highest
## part under it, square to the grid, in courses of its part (a 1 x 2 laid two
## a course, each course turned across the one under it), through the roof's
## opening, as high as clears the roof round it by its top's lowest part; its
## head set on top, centred on it, its look kept. Said back.
func _stand(column: Dictionary) -> String:
	var at: Dictionary = column["at"]
	var head: Dictionary = column["head"]
	var x0: float = float(at["x"]) * STUD_LDU
	var x1: float = float(at["x"] + at["w"]) * STUD_LDU
	var z0: float = float(at["z"]) * STUD_LDU
	var z1: float = float(at["z"] + at["d"]) * STUD_LDU
	var old_bottom: float = (head["box"] as AABB).position.y if not (head["parts"] as Array).is_empty() else INF
	var base: float = -INF
	## The step of what it stands on: the column and its head are built in it,
	## before the walls and roof round it hide it (Tested's steps: planned
	## after the roof, the chalet's chimney courses were hidden behind it).
	var floor_step: int = -1
	var roof_top: float = -INF
	var round_: float = float(column.get("rise", 0)) * STUD_LDU
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		if not BrickLattice.is_square_to_grid(brick.transform.basis.orthonormalized()):
			# The roof round it, "rise" studs out: its corners there.
			for i: int in 8:
				var corner: Vector3 = brick.transform * mesh.bounds.get_endpoint(i)
				if corner.x > x0 - round_ and corner.x < x1 + round_ and corner.z > z0 - round_ \
						and corner.z < z1 + round_:
					roof_top = maxf(roof_top, corner.y)
			continue
		var box: AABB = _box(brick)
		if box.position.x < x1 - 0.5 and box.end.x > x0 + 0.5 and box.position.z < z1 - 0.5 \
				and box.end.z > z0 + 0.5 and box.end.y <= old_bottom + 0.5:
			# Its top face, under its studs: on the plates' lattice.
			var face: float = floorf((box.end.y + 0.01) / PLATE_LDU) * PLATE_LDU
			if face > base:
				base = face
				floor_step = brick.step
	if base == -INF:
		return "column at %s: nothing under it to stand on" % JSON.stringify(at)
	# The part's own footprint and height, in studs and plates.
	var mesh: Lbm.PartMesh = _library.mesh_for(str(column["part"]))
	var size: Vector3 = mesh.bounds.size
	var across: int = roundi(minf(size.x, size.z) / STUD_LDU)
	var course: float = 3.0 * PLATE_LDU
	# The head where it stood, to the nearest course; or, with "rise", wholly
	# over the roof that many studs round it (a cupola stands clear of a ridge).
	var courses: int = maxi(1, roundi((old_bottom - base) / course)) if old_bottom < INF else 1
	if int(column.get("rise", 0)) > 0 or old_bottom == INF:
		courses = maxi(courses, ceili((roof_top - base) / course - 0.01))
	var new_bottom: float = base + courses * course
	# The head's lowest course runs along x or z: the column's top course across it.
	var lowest_along_x: bool = true
	for kept: Dictionary in head["parts"]:
		var shape: AABB = (kept["at"] as Transform3D) * _library.mesh_for(str(kept["part"])).bounds
		if absf(shape.position.y - old_bottom) < 1.0:
			lowest_along_x = shape.size.x > shape.size.z + 1.0
	var bricks: Array = []
	for k: int in courses:
		var y: int = roundi(base / PLATE_LDU) + 3 * k
		if across >= mini(int(at["w"]), int(at["d"])):
			bricks.append({"part": column["part"], "color": column["color"], "x": at["x"], "y": y, "z": at["z"],
				"rot": 0})
			continue
		var along_x: bool = (courses - 1 - k) % 2 == (0 if not lowest_along_x else 1)
		for n: int in 2:
			bricks.append({"part": column["part"], "color": column["color"],
				"x": int(at["x"]) + (0 if along_x else n), "y": y, "z": int(at["z"]) + (n if along_x else 0),
				"rot": 0 if along_x else 1})
	var model: Assistant.Model = _assistant._read_model({"name": "column", "sections": [], "bricks": bricks})
	var stood: Array = []
	for placement: Assistant.Placement in model.placements:
		var part: Lbm.PartMesh = _library.mesh_for(placement.part)
		if part != null:
			stood.append(_world.add_brick(placement.part, placement.color, _assistant._transform(placement, part, null)))
	var middle: Vector3 = (head["box"] as AABB).get_center() if not (head["parts"] as Array).is_empty() else Vector3.ZERO
	var shift := Vector3((x0 + x1) * 0.5 - middle.x, new_bottom - old_bottom, (z0 + z1) * 0.5 - middle.z)
	for kept: Dictionary in head["parts"]:
		var was: Transform3D = kept["at"]
		stood.append(_world.add_brick(str(kept["part"]), int(kept["color"]), Transform3D(was.basis, was.origin + shift)))
	if floor_step >= 0:
		for id: int in stood:
			if id != 0:
				_world.get_brick(id).step = floor_step
	return "column at %s: %d courses of %s from %.0f LDU up, through the roof (its top round it %.1f), its head of %d parts on it at %.0f (moved %.1f, %.1f, %.1f)" % [
		JSON.stringify(at), courses, column["part"], base, roof_top, (head["parts"] as Array).size(), new_bottom,
		shift.x, shift.y, shift.z]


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
