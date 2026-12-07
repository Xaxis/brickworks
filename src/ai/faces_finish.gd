## The app's own finish of a design's plain faces, laid after the designer's
## last save as one step the person can take back (undo), and said in one line.
##
## Why the app does it. The showcase gate placed every design of round 53 last
## of six beside real sets, and its top reason on 34 of 40 of our builds was
## "boxy, a slab-sided mass with no shaping": what shows of a design is a
## median 27% plain bricks and plates stacked studs up, where the real set it
## was of shows 3% (Style.faces). Rounds 52 and 53 told the designer so at the
## save, in words, with where and what to do; both cost likeness and the
## outside got plainer, not less. And in 5 of 5 sessions read, the designer
## never ran the surface pass that would have laid the finish for it. So the
## app lays it: the surface pass's own findings (SurfacePass.find, the same
## reading the designer and Edit › Finish the surfaces… are handed: tiles over
## open studs on tops, slopes and curves where a top steps or a body's edge is
## hard, studs on a side tiled, a building's long plain wall laid again with
## masonry; never a skin, SKIN_WHY), and on the
## plain faces they do not reach, the design's own texture (_textured: its
## plain bricks on show laid again where they stand as masonry, Technic bricks
## or logs, whichever it already uses), each laid only where it keeps what a
## designer keeps:
##   - the design's own parts only: nothing of the person's is taken off, and
##     nothing is laid on it (Assistant.Placement.mine); a model that is not a
##     design from outside is never touched;
##   - the silhouette within a plate: from the front, the side and above, no
##     edge of the outline moves out or in by more than a plate, but where a
##     slope fills or cuts a step's corner, inside the step itself (outline);
##   - every part joined and none over its load: each piece laid through
##     edit_model as a designer's is (no overlap, nothing loose, the model in
##     no more pieces), and afterwards the model weighed and checked by the
##     parts' real shapes: a finding that put a joint past its working load,
##     or a part that collides or hangs loose, is taken back;
##   - where the designer settled the surface pass (keep, reject), its word
##     stands: the pass never proposes there again.
## It runs once the design chain has handed everything (Assistant.design_done)
## and at a bench's own save after its session ("finish": true), never on a
## model a person opened. What shows plain is measured before and after; the
## save says both in its one line.
class_name FacesFinish
extends RefCounted

## The outline is read in cells half a stud across and half a plate up; from
## above, half a stud each way (Style.FACES_STEP's).
const ACROSS := 10.0
const UP := 4.0
## How far the outline may move: a plate, in cells. Across, a cell (10 LDU)
## is the nearest to a plate (8): a skin of tiles a plate proud of a flank
## reaches into the next cell.
const NEAR_ACROSS := 1
const NEAR_UP := 2
## A step's corner, filled or cut by a slope: the outline beside it within the
## deepest tread a slope is laid on (SurfacePass.DEEPEST_TREAD, three studs)
## and under it within a brick and a half, the tallest step it is laid in.
const STEP_ACROSS := 6
const STEP_DOWN := 9
## The three outlines: the axis across, the axis up (or deep, from above), and
## whether up is height (front and side) or depth (from above).
const VIEWS: Array = [[0, 1, true], [2, 1, true], [0, 2, false]]
## Why a finding was taken back, said in the pass's record.
const BY_THE_APP := "laid by the app's finish after the last save"
## Why the finish lays no skin. A skin is tiles on studs turned out of a plain
## flank, a plate proud of it, a rounded tile at each end: held, and within a
## plate of the outline, but stood on a face whose bricks around it are flush
## it is a slab added on, not a face finished. Round 54's judge, on the 21
## designs given a skin and nothing rounded: buildability won 13% of the
## verdicts against the same design unskinned, overall 26%, technique 37%
## ("side panels look poorly attached or floating", "the red oval sticks out
## past the base"); a set designer sets a skin into the face, which a course
## of side studs a plate back from the stud grid cannot be. The designer's
## own surface pass still offers skins, where a person settles each.
const SKIN_WHY := "a skin stands a plate proud of a flush face, a slab added on: the finish lays none"

var assistant: Assistant
## What the last finish did: {} until one ran or when it found nothing to do;
## else "laid" (findings laid), "parts" (parts put down), "taken" (taken off),
## "kinds" (what of each, as SurfacePass.record counts them), "before" and
## "after" (seen plain, Style.faces), "band" (its kind's real sets: median),
## "left" (why each finding found was not laid) and "back" (those taken back).
var last: Dictionary = {}
## Times the finish has run on this design.
var runs: int = 0


func _init(of: Assistant) -> void:
	assistant = of


## A new design: nothing finished yet.
func reset() -> void:
	last = {}
	runs = 0


## Finish the plain faces of the design that stands, as [param by], the save
## that asked (Builder.Intent): the pass's findings laid, guarded, accepted on
## the design's behalf, and what shows measured before and after. Returns
## [member last]. Awaited.
func run(by: Builder.Intent) -> Dictionary:
	last = {}
	if not can_run():
		return last
	var model: Assistant.Model = assistant._model_from_world()
	# Under Style.LEAST parts what shows is not measured; it is finished all the same.
	var parts: Array = assistant._faces_parts(model)
	var shows: Dictionary = {}
	var before: Dictionary = Style.faces(parts, shows)
	var own: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		if placement.mine and placement.id != 0:
			own[placement.id] = true
	if own.is_empty():
		return last
	runs += 1
	var clock: int = Time.get_ticks_msec()
	var ms: Dictionary = {}
	var reading: SurfacePass = assistant.surface_pass()
	assistant.progress.emit("finishing its faces: reading what shows")
	var found: Array[SurfacePass.Finding] = reading.find()
	var outline := Outline.new(assistant, model)
	var ready: Array[SurfacePass.Finding] = []
	var left := PackedStringArray()
	for one: SurfacePass.Finding in found:
		if one.offered:
			continue
		var why: String = _why_not(one, own, reading, outline)
		if why.is_empty():
			ready.append(one)
		else:
			left.append("%s %s: %s" % [one.kind, SurfacePass._where_said(one.box), why])
	var band: Array = Style.faces_band(Style.group_for(assistant._subject_of(model)))
	var was: float = float(before.get("all", -1.0))
	var family: String = _family(parts, shows, reading)
	ms["read"] = Time.get_ticks_msec() - clock
	last = {"laid": 0, "parts": 0, "taken": 0, "kinds": {}, "before": was, "after": was,
		"band": float(band[0]) if not band.is_empty() else -1.0, "left": left,
		"back": PackedStringArray(), "family": family, "ms": ms}
	# And the plain faces the pass's findings do not reach: the design's own
	# texture laid on them, never on a brick a finding lays again, and each
	# face read with what those findings lay standing (SurfacePass.laying_of):
	# read before, a face behind the slope or raised tread of a step's edge
	# read open and its masonry looked into them.
	var taken: Dictionary = {}
	for one: SurfacePass.Finding in ready:
		for id: int in one.remove:
			taken[id] = true
	ready.append_array(_textured(model, own, reading, outline, parts, shows, before,
		float(last["band"]), taken, reading.laying_of(ready, model)))
	ms["texture"] = Time.get_ticks_msec() - clock
	if ready.is_empty():
		return last
	var over_before: Dictionary = await _over_load()
	ms["weighed"] = Time.get_ticks_msec() - clock
	assistant.progress.emit("finishing its faces: laying %d" % ready.size())
	var laid: Array[SurfacePass.Finding] = await reading._lay_all(ready,
		Time.get_ticks_msec() + SurfacePass.LAYING_MS, by)
	ms["laid"] = Time.get_ticks_msec() - clock
	for one: SurfacePass.Finding in laid:
		reading._numbered += 1
		one.key = "S%d" % reading._numbered
		one.verdict = "accepted"
		one.reason = BY_THE_APP
		reading.findings.append(one)
	reading.ran = true
	laid = await _held_up(laid, over_before, reading, by)
	ms["held"] = Time.get_ticks_msec() - clock
	var after: Dictionary = Style.faces(assistant._faces_parts(assistant._model_from_world()))
	var put: int = 0
	var off: int = 0
	var kinds: Dictionary = {}
	for one: SurfacePass.Finding in laid:
		put += one.ids.size()
		off += one.remove.size()
		var kind: String = _kind_of(one)
		kinds[kind] = int(kinds.get(kind, 0)) + (one.studs if kind.ends_with("tiled") else 1)
	last["laid"] = laid.size()
	last["parts"] = put
	last["taken"] = off
	last["kinds"] = kinds
	last["after"] = float(after.get("all", was))
	assistant.progress.emit("finished its faces: %s" % said())
	return last


## Whether the finish may run now: a design from outside standing, the app's
## own loop not running, and something to read it with.
func can_run() -> bool:
	return assistant != null and assistant.library != null and assistant.world != null \
		and assistant._outside_designed and assistant._outside_standing and not assistant._busy \
		and assistant.world.brick_count() > 0


## The one line saving says of [member last]: "" when nothing was laid.
func said() -> String:
	if last.is_empty() or int(last.get("laid", 0)) == 0:
		return ""
	var what := PackedStringArray()
	var kinds: Dictionary = last["kinds"]
	for kind: String in KIND_ORDER:
		if kinds.has(kind):
			var n: int = int(kinds[kind])
			var words: Array = TEXTURE_WORDS[str(last.get("family", ""))] if kind == "texture" \
				else KIND_WORDS[kind]
			what.append(Language.count(n, words[0], words[1]) % n)
	var put: int = int(last["parts"])
	what.append(Language.count(put, "%d part put down and %d taken off",
		"%d parts put down and %d taken off") % [put, int(last["taken"])])
	var band: float = float(last.get("band", -1.0))
	var shows: String = ""
	if float(last.get("before", -1.0)) >= 0.0:
		shows = "; plain stacked brick seen from outside %s, was %s%s" % [
			Style._share(last["after"]), Style._share(last["before"]),
			"; real sets of its kind show about %s" % Style._share(band) if band >= 0.0 else ""]
	return ("The app finished its faces as a set designer would, the shape kept, as one step "
		+ "(undo takes it back): %s%s." % [", ".join(what), shows])


## The kinds the line names, in its order, and what it says of each: a whole
## sentence for one and for many (Language.count), each an entry with a form
## for each count in every language (locale/<code>.po). Not a noun with an "s"
## put on: German, French and Spanish would draw one form for every count, and
## the line said "1 studs tiled" in English (tools/plural_check.py).
const KIND_ORDER: Array[String] = ["texture", "studs tiled", "side studs tiled", "staircase",
	"edge", "wall"]
const KIND_WORDS: Dictionary = {
	"studs tiled": ["%d stud tiled", "%d studs tiled"],
	"side studs tiled": ["%d side stud tiled", "%d side studs tiled"],
	"staircase": ["%d stepped edge sloped", "%d stepped edges sloped"],
	"edge": ["%d hard top edge rounded", "%d hard top edges rounded"],
	"wall": ["%d plain wall textured", "%d plain walls textured"],
}
## A plain brick on show laid again in the design's own texture, by its
## family (_family), each whole.
const TEXTURE_WORDS: Dictionary = {
	"masonry": ["%d plain brick on show laid again as masonry",
		"%d plain bricks on show laid again as masonry"],
	"technic": ["%d plain brick on show laid again as Technic bricks",
		"%d plain bricks on show laid again as Technic bricks"],
	"log": ["%d plain brick on show laid again as logs",
		"%d plain bricks on show laid again as logs"],
}


## The plain faces themselves. A face is plain where its bricks are (Style:
## kind "p"), and the pass reads tops, steps, edges and one-wide flanks clear
## in front: on round 53's designs it laid 6 tiles where 27% of what showed
## was plain from the sides, a third of it the faces of one-wide bricks and a
## quarter of two-wide ones. A set designer carries a model's own texture
## across its plain faces: masonry where it has masonry, Technic bricks where
## it is built of them, logs where it has logs; a building with none is given
## masonry. So each plain brick of the design's own that shows from a side,
## studs up, one face open to the air (Assistant._open_side, as Restyle reads
## a wall), is laid again where it stands in that family's brick of its
## length (or lengths that make it up), in its colour, the textured face out;
## a two-wide brick's open row so, the other row a plain brick. The box is the
## brick's, so the outline does not move; its joints are the brick's own.
## Whole faces, the most plain first, until what shows plain would be down to
## the median of real sets of its kind ([param target]); a face showing fewer
## than PLAIN_LEAST plain cells is a detail, left.
func _textured(model: Assistant.Model, own: Dictionary, reading: SurfacePass,
		outline: Outline, parts: Array, shows: Dictionary, before: Dictionary,
		target: float, taken: Dictionary, laying: BrickLattice) -> Array[SurfacePass.Finding]:
	var out: Array[SurfacePass.Finding] = []
	var family: String = str(last.get("family", ""))
	if family.is_empty() or before.is_empty():
		return out
	var by_id: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		by_id[placement.id] = placement
	var middle := Vector3.ZERO
	var standing: Array[BrickWorld.Brick] = assistant._bricks_inside({})
	for brick: BrickWorld.Brick in standing:
		middle += brick.transform.origin
	if not standing.is_empty():
		middle /= float(standing.size())
	var walls: Dictionary = {}    ## facing|depth -> {"cells", "found"}
	for raw: Variant in shows:
		var entry: Array = parts[int(raw)]
		var placement: Assistant.Placement = by_id.get(int(entry[4]) if entry.size() > 4 else 0)
		if placement == null or not own.has(placement.id) or taken.has(placement.id):
			continue
		var made: Array = _texture_one(placement, family, middle, reading, laying)
		if made.is_empty() or not _why_not(made[0], own, reading, outline).is_empty():
			continue
		var key: String = made[1]
		if not walls.has(key):
			walls[key] = {"cells": 0, "found": []}
		walls[key]["cells"] = int(walls[key]["cells"]) + int(shows[raw])
		(walls[key]["found"] as Array).append(made[0])
	var keys: Array = walls.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return int(walls[a]["cells"]) > int(walls[b]["cells"]))
	var plain: int = int(before.get("plain", 0))
	var shown: int = maxi(int(before.get("shown", 0)), 1)
	for key: String in keys:
		if target >= 0.0 and float(plain) / float(shown) <= target:
			break
		if int(walls[key]["cells"]) < PLAIN_LEAST:
			break
		for one: SurfacePass.Finding in walls[key]["found"]:
			out.append(one)
		plain -= int(walls[key]["cells"])
	return out


## [param placement] laid again in [param family]'s texture, as a finding,
## with the face it is in ("facing|depth"): [finding, face], or [] where it is
## not a plain brick with one long face open, no length of the family makes
## it up, or a part of it was never made in its colour.
func _texture_one(placement: Assistant.Placement, family: String, middle: Vector3,
		reading: SurfacePass, laying: BrickLattice) -> Array:
	if placement.face != "up" or not placement.section.is_empty():
		return []
	var two: bool = TWO_WIDE.has(placement.part)
	var long: int = int(TWO_WIDE.get(placement.part, ONE_WIDE.get(placement.part, 0)))
	if long == 0:
		return []
	var tint: PartLibrary.BrickColor = assistant.library.color(placement.color)
	if tint != null and tint.is_transparent():
		return []
	var sizes: Dictionary = TEXTURES[family]
	var lengths: Array = _lengths(long, sizes)
	if lengths.is_empty():
		return []
	# A one-by-one brick has no long face: either way it shows.
	var ways: Array = [true, false] if long == 1 and not two else [placement.rot % 2 == 0]
	for along_x: bool in ways:
		var open: Array = []
		for half: int in (2 if two else 1):
			var row := {"part": SurfacePass.ONE_WIDE_BRICK[long], "color": placement.color,
				"x": placement.x + (half if two and not along_x else 0), "y": placement.y,
				"z": placement.z + (half if two and along_x else 0), "rot": placement.rot}
			var facing: String = assistant._open_side(Assistant.Placement.from_dict(row), long,
				along_x, middle, Transform3D.IDENTITY, laying)
			if not facing.is_empty():
				open.append([row, facing, half])
		# A two-wide wall standing alone, open both sides, is a wall of its own.
		if open.size() != 1:
			continue
		var row: Dictionary = open[0][0]
		var facing: String = open[0][1]
		var rot: int = ["+z", "+x", "-z", "-x"].find(facing) if ONE_SIDED.has(family) \
			else (0 if facing in ["+z", "-z"] else 1)
		var add: Array = []
		var at: float = 0.0
		for size: int in lengths:
			var part: String = sizes[size]
			if reading._never_made(part, placement.color):
				return []
			add.append({"part": part, "color": placement.color,
				"x": float(row["x"]) + (at if along_x else 0.0), "y": placement.y,
				"z": float(row["z"]) + (0.0 if along_x else at), "rot": rot})
			at += size
		if two:
			var other: int = 1 - int(open[0][2])
			add.append({"part": SurfacePass.ONE_WIDE_BRICK[long], "color": placement.color,
				"x": placement.x + (other if not along_x else 0), "y": placement.y,
				"z": placement.z + (other if along_x else 0), "rot": placement.rot})
		var one := SurfacePass.Finding.new()
		one.kind = "texture"
		one.remove.append(placement.id)
		one.restore.append(SurfacePass._as_dict(placement))
		one.add = add
		one.studs = long * (2 if two else 1)
		var wide: int = 2 if two else 1
		one.box = AABB(Vector3(placement.x * Assistant.STUD, placement.y * Assistant.PLATE,
			placement.z * Assistant.STUD), Vector3((long if along_x else wide) * Assistant.STUD,
			3.0 * Assistant.PLATE, (wide if along_x else long) * Assistant.STUD))
		one.said = "a plain %s brick of the %s face %s, laid again as %s, the shape kept." % [
			assistant._colour_name(placement.color).to_lower(), facing,
			SurfacePass._where_said(one.box), FAMILY_WORDS[family]]
		one.laid = reading._pieces_said(one)
		one.seen_from = "corner" if facing.begins_with("+") else "far corner"
		var depth: float = float(row["z"]) if along_x else float(row["x"])
		return [one, "%s|%s" % [facing, snappedf(depth, 0.5)]]
	return []


## [param long] made up of [param sizes]' lengths, longest first; [] if none do.
static func _lengths(long: int, sizes: Dictionary) -> Array:
	var keys: Array = sizes.keys()
	keys.sort()
	keys.reverse()
	var out: Array = []
	var left: int = long
	while left > 0:
		var fit: int = 0
		for size: Variant in keys:
			if int(size) <= left:
				fit = int(size)
				break
		if fit == 0:
			return []
		out.append(fit)
		left -= fit
	return out


## The texture the design's outside already speaks: the family of
## FAMILY_PARTS it shows most of from its sides ([param shows], Style.faces's
## cells by part), FAMILY_LEAST parts or more; a Technic brick inside a set's
## wall is no vocabulary of its face. Masonry for a building that shows none
## (SurfacePass._straight_first); "" for anything else, whose faces are left.
func _family(parts: Array, shows: Dictionary, reading: SurfacePass) -> String:
	var counts: Dictionary = {}
	for raw: Variant in shows:
		var part: String = str((parts[int(raw)] as Array)[0])
		for family: String in FAMILY_PARTS:
			if (FAMILY_PARTS[family] as Array).has(part):
				counts[family] = int(counts.get(family, 0)) + 1
	var best: String = ""
	for family: String in counts:
		if int(counts[family]) >= FAMILY_LEAST \
				and (best.is_empty() or int(counts[family]) > int(counts[best])):
			best = family
	if best.is_empty() and reading._straight_first():
		best = "masonry"
	return best


## Each family's bricks by length: masonry (embossed bricks), Technic bricks
## with holes, logs. Catalogue parts, the same box as the plain brick of their
## length.
const TEXTURES: Dictionary = {
	"masonry": {2: "98283", 4: "15533"},
	"technic": {1: "6541", 2: "3700", 4: "3701", 6: "3894", 8: "3702"},
	"log": {2: "30136"},
}
## The parts that say a design already speaks a family.
const FAMILY_PARTS: Dictionary = {
	"masonry": ["98283", "15533"],
	"technic": ["6541", "3700", "3701", "3894", "3702", "2730", "3895", "3703", "32018"],
	"log": ["30136", "30137"],
}
const FAMILY_WORDS: Dictionary = {"masonry": "masonry", "technic": "Technic bricks",
	"log": "logs"}
## Families whose texture is on one face only, which looks +z at rot 0
## (Assistant.TEXTURE_FACES); a Technic brick's holes and a log's rounds go
## through.
const ONE_SIDED: Array[String] = ["masonry"]
const FAMILY_LEAST := 2
## The fewest plain cells a face shows to be textured: four studs by four
## plates of it (Style.FACES_STEP's cells); a smaller one is a detail.
const PLAIN_LEAST := 32
## The plain bricks a face is laid again from, by length.
const ONE_WIDE: Dictionary = {"3005": 1, "3004": 2, "3622": 3, "3010": 4, "3009": 6,
	"3008": 8}
const TWO_WIDE: Dictionary = {"3003": 2, "3002": 3, "3001": 4, "2456": 6, "3007": 8}


static func _kind_of(one: SurfacePass.Finding) -> String:
	match one.kind:
		"studs":
			return "side studs tiled" if one.of == "side" else "studs tiled"
		"edge":
			return "studs tiled" if one.of == "flat" else "edge"
	return one.kind


## Why [param one] is not laid by the finish, or "": it is a skin (SKIN_WHY),
## takes off a part not the design's own, lays a part held by one not the
## design's own, or moves the outline by more than a plate.
func _why_not(one: SurfacePass.Finding, own: Dictionary, reading: SurfacePass,
		outline: Outline) -> String:
	if one.kind == "flank":
		return SKIN_WHY
	var skip: Dictionary = {}
	for id: int in one.remove:
		if not own.has(id):
			return "it lays again a part that is not the design's"
		skip[id] = true
	for raw: Variant in one.add:
		var trial: Dictionary = reading._read.test(Assistant.Placement.from_dict(raw), skip)
		for held: Variant in trial.get("held_by", []):
			if int(held) > 0 and not own.has(int(held)) and not skip.has(int(held)):
				return "it lays a part on one that is not the design's"
	return outline.moved(one, reading._read.model)


## The stud joints of the model as it stands past their working load, and
## any it tips at: "beyond|held_by" (brick ids) -> true. Awaited.
func _over_load() -> Dictionary:
	var model: Assistant.Model = assistant._model_from_world()
	var report: Dictionary = await assistant._checked(model, true, true)
	var out: Dictionary = {}
	var balance: Variant = report.get("balance")
	if not balance is Balance.Report or (balance as Balance.Report).empty:
		return out
	for one: Balance.JointLoad in (balance as Balance.Report).joints:
		if one.ratio > 1.0 or one.holds_nothing():
			out["%d|%d" % [_id_at(model, one.beyond), _id_at(model, one.held_by)]] = true
	if (balance as Balance.Report).margin < 0.0:
		out["tips"] = true
	return out


static func _id_at(model: Assistant.Model, index: int) -> int:
	return model.placements[index - 1].id if index > 0 and index <= model.placements.size() else 0


## [param laid], less any finding that put a stud joint past its load (not
## past it in [param over_before]), tipped the model, or laid a part that
## collides by its real shape or hangs loose: each taken back as the pass's
## reject is, the parts it replaced put back. Twice at most, then all of it.
func _held_up(laid: Array[SurfacePass.Finding], over_before: Dictionary,
		reading: SurfacePass, by: Builder.Intent) -> Array[SurfacePass.Finding]:
	var kept: Array[SurfacePass.Finding] = laid.duplicate()
	for attempt: int in 3:
		if kept.is_empty():
			break
		var model: Assistant.Model = assistant._model_from_world()
		var report: Dictionary = await assistant._checked(model, true, true)
		var at_fault: Dictionary = {}
		for index: Variant in report.get("unheld", []) + report.get("colliding", []):
			var id: int = _id_at(model, int(index) + 1)
			if id != 0:
				at_fault[id] = "a part of it collides or hangs loose"
		var balance: Variant = report.get("balance")
		var tips: bool = false
		if balance is Balance.Report and not (balance as Balance.Report).empty:
			tips = (balance as Balance.Report).margin < 0.0 and not over_before.has("tips")
			for one: Balance.JointLoad in (balance as Balance.Report).joints:
				var key: String = "%d|%d" % [_id_at(model, one.beyond), _id_at(model, one.held_by)]
				if (one.ratio > 1.0 or one.holds_nothing()) and not over_before.has(key):
					for id: int in [_id_at(model, one.beyond), _id_at(model, one.held_by)]:
						if id != 0:
							at_fault[id] = "a joint of it past its load"
		var back: Array[SurfacePass.Finding] = []
		for one: SurfacePass.Finding in kept:
			for id: int in one.ids:
				if at_fault.has(id):
					back.append(one)
					break
		if back.is_empty() and not tips:
			break
		if tips or attempt == 2:
			back = kept.duplicate()
		for one: SurfacePass.Finding in back:
			var why: String = "the model tips" if tips else "still not held up after two tries" \
				if attempt == 2 else "a part of it collides, hangs loose or puts a joint past its load"
			if await reading._take_off(one, by):
				one.verdict = "rejected"
				one.reason = why
				kept.erase(one)
				# Not through a cast: a packed array's append through one writes
				# to a copy, and "back" stayed empty.
				var back_said: PackedStringArray = last["back"]
				back_said.append("%s %s: %s" % [one.kind, SurfacePass._where_said(one.box), why])
				last["back"] = back_said
	return kept


## A model's outline from the front, the side and above, each cell counted
## by the parts that fill it, so a finding's parts can be tried in it: what
## it takes off and lays, the outline after, and whether any edge moved by
## more than a plate.
class Outline extends RefCounted:
	var assistant: Assistant
	## For each of VIEWS: Vector2i cell -> how many parts fill it.
	var views: Array = [{}, {}, {}]

	func _init(of: Assistant, model: Assistant.Model) -> void:
		assistant = of
		for placement: Assistant.Placement in model.placements:
			var box: AABB = _box_of_brick(placement.id)
			if box.has_volume():
				_count(box, 1, null)

	## A standing part's box, the floor's left out (Style.faces leaves it).
	func _box_of_brick(id: int) -> AABB:
		var brick: BrickWorld.Brick = assistant.world.get_brick(id)
		if brick == null:
			return AABB()
		var info: PartLibrary.PartInfo = assistant.library.parts.get(brick.part_id)
		if info != null and info.category == "Baseplate":
			return AABB()
		var mesh: Lbm.PartMesh = assistant.library.mesh_for(brick.part_id)
		return (brick.transform * mesh.bounds).abs() if mesh != null else AABB()

	## [param box]'s cells in each view, counted by [param by]; each cell
	## whose count goes to or from 0 is put in [param changed] (view -> cells).
	func _count(box: AABB, by: int, changed: Variant) -> void:
		for v: int in VIEWS.size():
			var how: Array = VIEWS[v]
			var u: int = how[0]
			var w: int = how[1]
			var size_u: float = ACROSS
			var size_w: float = UP if bool(how[2]) else ACROSS
			var from := Vector2i(floori(box.position[u] / size_u + 0.25),
				floori(box.position[w] / size_w + 0.25))
			var to := Vector2i(maxi(ceili(box.end[u] / size_u - 0.25), from.x + 1),
				maxi(ceili(box.end[w] / size_w - 0.25), from.y + 1))
			var cells: Dictionary = views[v]
			for a: int in range(from.x, to.x):
				for b: int in range(from.y, to.y):
					var cell := Vector2i(a, b)
					var was: int = int(cells.get(cell, 0))
					var now: int = was + by
					if now <= 0:
						cells.erase(cell)
					else:
						cells[cell] = now
					if changed != null and (was == 0) != (now <= 0):
						((changed as Array)[v] as Dictionary)[cell] = now > 0

	## Why [param one] moves the outline by more than a plate, or "": tried
	## on the counts and taken back off them.
	func moved(one: SurfacePass.Finding, model: Assistant.Model) -> String:
		var off: Array[AABB] = []
		for id: int in one.remove:
			off.append(_box_of_brick(id))
		var on: Array[AABB] = []
		for raw: Variant in one.add:
			var placement := Assistant.Placement.from_dict(raw)
			var mesh: Lbm.PartMesh = assistant.library.mesh_for(placement.part)
			if mesh == null:
				continue
			on.append((assistant._transform(placement, mesh, model.section_for(placement))
				* mesh.bounds).abs())
		var changed: Array = [{}, {}, {}]
		for box: AABB in off:
			if box.has_volume():
				_count(box, -1, changed)
		for box: AABB in on:
			if box.has_volume():
				_count(box, 1, changed)
		var why: String = ""
		for v: int in VIEWS.size():
			var cells: Dictionary = views[v]
			var side: bool = bool((VIEWS[v] as Array)[2])
			for raw: Variant in (changed[v] as Dictionary):
				var cell: Vector2i = raw
				var filled: bool = bool((changed[v] as Dictionary)[cell])
				# A cell filled now must be near the outline as it was; a cell
				# emptied, near the outline as it is now. The outline as it was
				# is the cells as they stand less those filled now.
				if filled and not _near(cells, cell, side, changed[v], true):
					why = "it moves the outline out by more than a plate"
				elif not filled and not _near(cells, cell, side, changed[v], false):
					why = "it cuts into the outline by more than a plate"
				if not why.is_empty():
					break
			if not why.is_empty():
				break
		for box: AABB in on:
			if box.has_volume():
				_count(box, -1, null)
		for box: AABB in off:
			if box.has_volume():
				_count(box, 1, null)
		return why

	## Whether [param cell] is within a plate of the outline on the other side
	## of the change ([param was]: the outline before, else after), or is a
	## step's corner there: that outline under it within a brick and a half and
	## beside it, on its row, within three studs.
	func _near(cells: Dictionary, cell: Vector2i, side: bool, changed: Dictionary,
			was: bool) -> bool:
		var other := func(at: Vector2i) -> bool:
			if changed.has(at):
				# Changed by this finding: before, it was the opposite of now.
				return not bool(changed[at]) if was else bool(changed[at])
			return cells.has(at)
		var up: int = NEAR_UP if side else NEAR_ACROSS
		for du: int in range(-NEAR_ACROSS, NEAR_ACROSS + 1):
			for dw: int in range(-up, up + 1):
				if (du != 0 or dw != 0) and other.call(cell + Vector2i(du, dw)):
					return true
		if not side:
			return false
		# Under is down the model, and the world's y grows up (a placement's
		# y is plates up, Assistant._square_transform): looked for up the
		# model, the tread was never under a slope laid in a step's corner,
		# and every such slope was refused as moving the outline out.
		var under: bool = false
		for dw: int in range(1, STEP_DOWN + 1):
			if other.call(cell - Vector2i(0, dw)):
				under = true
				break
		if not under:
			return false
		for du: int in range(1, STEP_ACROSS + 1):
			if other.call(cell + Vector2i(du, 0)) or other.call(cell - Vector2i(du, 0)):
				return true
		return false
