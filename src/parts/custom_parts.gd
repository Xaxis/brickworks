## Made parts: making them, keeping them, and carrying them in model files.
##
## A part made in the element maker is an LDraw source and nothing else.
## Everything the app needs — geometry, connectors, collision — is built
## from that source by [PartForge], here, whenever the part is wanted: when
## it is made, when the app starts and finds it kept, and when a model file
## arrives carrying it. Keeping only the source means there is nothing that
## can go stale against it.
##
## Kept in user://custom_parts/, one .dat per part: the app's own folder on
## the desktop and IndexedDB in a browser, as saved models are.
##
## A model that uses a made part carries the part inside it, as LDraw's
## multi-part document spec allows (`0 FILE bw-b2x7x3.dat` and the part's
## own text), so the file opens in LDCad or Studio on a machine that has
## never seen the part, and opens here on one that has not either.
class_name CustomParts
extends RefCounted

## Where made parts are kept. A probe points this elsewhere, so a check
## never adds parts to the person's own bin.
static var dir: String = "user://custom_parts/"

## Whether a part a model file carries is kept for next time. Off for a
## model shared by link and opened to look at: somebody else's parts
## are built for this visit only, and nothing is written.
static var keeps: bool = true


## How many hex digits of its text's SHA-256 end a made part's id ([method
## named]): 80 bits. Two texts share a tag by chance alone, so this is long
## enough that no two of every part anyone makes ever do: among a hundred
## million made parts, the chance that any two share one is about one in 240
## million (n squared over 2 to the 81st). Up to moulds4 a cut's tag was 12
## bits, and a mould's, a print's and a part from a 3D file's 24: 180 cut
## boxes of a 3001 made 174 ids, and a model of someone else's whose part had
## the id of one of mine was drawn and saved with mine (mouldreview3).
const TAG_DIGITS := 20


## Where a made part's id goes in its text while the text is made: its id is
## a tag of the rest of the text ([method named]), so the text comes first.
static func hole() -> String:
	return String.chr(1) + "id" + String.chr(1)


## A made part's id and text: [param text], made with [method hole] where its
## id goes, named [param stem] (what it was made from, or its shape) and a tag
## of the whole of the rest of it ([constant TAG_DIGITS]). One text is one id
## and one id one text: the same part made twice, here or by anyone, is one
## part, and any change to it (a title, a cut, a corner) is another.
## [id, the text with the id in it].
static func named(stem: String, text: String) -> Array:
	var id: String = "%s-%s" % [stem, PartPrints.tag_of([text.replace(hole(), "")])]
	return [id, text.replace(hole(), id)]


## Make a part from a spec, add it to the library and keep it. Returns
## {"id": the part's id, "problem": why not, or ""}.
##
## The same shape under another name is another part: a designer who calls
## one 2 x 7 brick a sill and another a lintel gets both, each its own tag.
static func make(library: PartLibrary, spec: RefCounted,
		keep: bool = true) -> Dictionary:
	var maker: GDScript = Later.script(&"ElementMaker")
	var problem: String = maker.problem(spec)
	if not problem.is_empty():
		return {"id": "", "problem": problem}
	var own: Array = named(maker.id_for(spec), maker.dat(spec, hole()))
	return add(library, own[1], own[0], keep)


## Make a part by changing one that exists (see [PartEditor]), add it to
## the library and keep it. The part's geometry has to be to hand
## ([method PartLibrary.mesh_for]); on the web that can mean fetching it
## first. Returns {"id", "problem"}, as [method make] does.
static func make_modified(library: PartLibrary, edit: RefCounted,
		keep: bool = true) -> Dictionary:
	var result: Dictionary = modified_text(library, edit)
	if not str(result["problem"]).is_empty():
		return {"id": "", "problem": result["problem"]}
	return add(library, result["text"], result["id"], keep)


## The part file an edit makes, named by its whole text ([method named]):
## {"text", "id", "problem"}.
static func modified_text(library: PartLibrary, edit: RefCounted) -> Dictionary:
	var info: PartLibrary.PartInfo = library.parts.get(edit.from)
	if info == null:
		return {"text": "", "id": "", "problem": "there is no part %s" % edit.from}
	var mesh: Lbm.PartMesh = library.mesh_for(edit.from)
	var category: String = info.ldraw_category if info.custom else info.category
	var editor: GDScript = Later.script(&"PartEditor")
	var made: Dictionary = editor.make_dat(edit, mesh, info.name, category, hole())
	if not str(made["problem"]).is_empty():
		return {"text": "", "id": "", "problem": made["problem"]}
	var own: Array = named(editor.id_for(edit), str(made["text"]))
	return {"text": own[1], "id": own[0], "problem": ""}


## Add a part from its LDraw text: built, registered and, with [param
## keep], written to [member dir]. [param others] are files it may draw on
## from the same model file. [param built]: the part built already
## ([method _built_at_once]), or null to build it here.
static func add(library: PartLibrary, text: String, id: String, keep: bool = true,
		others: Dictionary = {}, built: RefCounted = null) -> Dictionary:
	if built == null:
		built = _built(library, text, id, others)
	if built == null:
		return {"id": id, "problem": "the code that builds it did not come"}
	if not built.problem.is_empty():
		return {"id": id, "problem": built.problem}
	var base: String = PartPrints.base_in(text)
	if not base.is_empty():
		PartPrints.bases[id] = base
	var info: PartLibrary.PartInfo = info_for(built)
	# A model file's own copy of a part, described only by the part's number
	# ("23798", 42081-1's "42081 - 23798.dat"), is named as the catalogue
	# names that part: what a part is is read from its name, and a tyre called
	# "23798" was not read as a tyre, so its tread's gaps stood on a stud.
	var known: PartLibrary.PartInfo = library.parts.get(info.name.strip_edges())
	if known != null and not known.custom and info.name.strip_edges() != id:
		info.name = known.name
	# Prints and stickers in bins of their own, as the bin shows them.
	info.category = PartPrints.bin_for(text)
	read_as_copy(library, info, built.mesh)
	# A band's segment or a spring's coil the app made (Bands) is one too.
	var skin: bool = is_skin_text(text) or Bands.is_piece_id(id)
	if skin:
		# A file's hose, not a part to pick from the bin, and not kept.
		info.category = SKIN_CATEGORY
		info.reachable = false
		info.keywords = PackedStringArray(["flexible", "ldcad"])
	library.add_custom(info, built.mesh, text)
	if keep and not skin and not own_name(id + ".dat"):
		# Its name came from a file or the other side of a session: kept
		# nowhere it could choose (own_name), and built for now alone.
		push_warning("custom part %s: not kept, its name is not a file's own" % id.c_escape())
	elif keep and not skin:
		DirAccess.make_dir_recursive_absolute(dir)
		var file: FileAccess = FileAccess.open(dir + id + ".dat", FileAccess.WRITE)
		if file == null:
			return {"id": id, "problem": "it was made but could not be kept (%d)"
				% FileAccess.get_open_error()}
		file.store_string(text)
		file.close()
		_keep_needs(id, needs(text, others))
		for name: String in built.mesh.print_files:
			var picture: FileAccess = FileAccess.open(dir + name, FileAccess.WRITE) \
				if own_name(name) else null
			if picture != null:
				picture.store_buffer(built.mesh.print_files[name])
				picture.close()
	return {"id": id, "problem": ""}


## Beside a kept part, the subparts and parts it is drawn from that the file
## it came in carried ([method needs]), as one file of FILE sections; none
## when it needs nothing of the file's. Kept as the part alone, it was not
## built at the next start (the file was gone), and a model saved after
## that went out without them: 19 of the sets' carried parts (2026-10-17).
static func _keep_needs(id: String, needed: Dictionary) -> void:
	var path: String = dir + id + NEEDS
	if needed.is_empty():
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	var out := PackedStringArray()
	for name: String in needed:
		out.append("0 FILE %s" % name)
		out.append(str(needed[name]).strip_edges(false, true))
		out.append("0 NOFILE")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(out) + "\n")
		file.close()


## What [method _keep_needs] kept for [param id]: name -> text, or {}.
static func _kept_needs(id: String) -> Dictionary:
	var path: String = dir + id + NEEDS
	if not FileAccess.file_exists(path):
		return {}
	var out: Dictionary = {}
	var name: String = ""
	var lines := PackedStringArray()
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("0 FILE "):
			name = line.trim_prefix("0 FILE ").strip_edges()
			lines = PackedStringArray()
		elif line.strip_edges() == "0 NOFILE" and not name.is_empty():
			out[name] = "\n".join(lines) + "\n"
			name = ""
		elif not name.is_empty():
			lines.append(line)
	return out


## The file beside a kept part that holds what it is drawn from.
const NEEDS := ".needs.ldr"


# -- A file's own copy of a part LEGO made -------------------------------------
#
# Studio writes the parts it has versions of its own into the file, each as
# "<set> - <part>.dat" with its subparts and primitives renamed the same way:
# 42125-1's 1 x 2 thick beams are "42125 - 60483.dat", drawn from
# "s\42125 - 60483s01.dat" and "42125 - connectcollar3.dat". Built from that
# text a copy has no joint (the primitives that say where a pin goes are
# named the file's way), no exact shape (those are the library's parts') and
# a cover of its own making, so 42125-1's tie rods were held in its copied
# steering knuckles only by overlap, and Grab's room test judged its copied
# beams by their boxes. A copy drawn as the part is drawn is read as that
# part for all three; one drawn otherwise is a part of the file's own, as
# before. What is drawn is the copy's own geometry, and what is written back
# its own text.

## How near a copy's geometry must be to the part's it is named for, in LDU:
## its box face by face, and every corner of either's triangles to the
## other's surface. The exact check's own allowance (Exact.TAU), and the
## least a joint tells two rounds apart by (Joints.ROUND_FIT): nearer than
## that, nothing that reads the part could tell the copy from it. Of the
## 2,017 copies the OMR's sets carry, 1,606 are within 0.1 LDU of their
## parts, and 162 more within 1 LDU: an older drawing of the part, the edge
## of a pin hole or an axle hole's corners drawn otherwise. 243 are further,
## 78 of them more than 2 LDU, and 5 do not build (own_copies_probe --
## --survey).
const COPY_WITHIN := 1.0
## Two corners in one cell of this, in LDU, or cells side by side, are one
## corner: both are encoded alike (Lbm), so a copy drawn from the part's own
## LDraw text is the same to a few thousandths.
const CORNER_CELL := 0.1


## The part LEGO made that [param id], a part a model file carries, is named
## for: what follows the last " - " ("42125 - 60483" is 60483), where the
## library has a part of that number. "" for every other name.
static func named_for(library: PartLibrary, id: String) -> String:
	var at: int = id.rfind(" - ")
	if at < 0:
		return ""
	var named: String = id.substr(at + 3).strip_edges()
	var info: PartLibrary.PartInfo = library.parts.get(named)
	return named if info != null and not info.custom else ""


## The part [param id] is a copy of, for [param mesh], its geometry as the
## file draws it: the part it is named for ([method named_for]), or the one
## that number moved to where the move turns nothing (42125-1's 3023 is
## 3023b), when the two are drawn alike ([method likeness]). "" for a part
## of the file's own, and for one whose part has no geometry here: on the
## web, fetched before the file opens ([method _fetch_copied]).
static func copy_of(library: PartLibrary, id: String, mesh: Lbm.PartMesh) -> String:
	var named: String = named_for(library, id)
	if named.is_empty() or mesh == null:
		return ""
	if library.moved_by(named) != Transform3D.IDENTITY:
		return ""
	var made: String = library.resolve(named)
	var theirs: Lbm.PartMesh = library.mesh_for(made)
	if theirs == null:
		return ""
	var alike: Dictionary = likeness(mesh, theirs, true)
	if float(alike["box"]) > COPY_WITHIN or int(alike["missed"]) > 0:
		return ""
	return made


## How far apart two parts' geometry is: {"box": the furthest a face of one's
## box is from the other's, in LDU; "far": the furthest a corner of either's
## triangles is from the other's surface; "missed": how many corners are
## further than [constant COPY_WITHIN]; "of": how many corners there are,
## each counted once}. A corner with one of the other's beside it is on its
## surface; only the rest are measured: a copy drawn from an older version of
## the part (42125-1's 23801, before the library's 2022 one) is the same shape
## in other triangles. With [param first], only as far as the first thing
## that tells them apart: a box further than [constant COPY_WITHIN], or one
## corner (10261-1's 47 copies were 888 ms measured whole).
static func likeness(one: Lbm.PartMesh, other: Lbm.PartMesh, first: bool = false) -> Dictionary:
	var low: Vector3 = (one.bounds.position - other.bounds.position).abs()
	var high: Vector3 = (one.bounds.end - other.bounds.end).abs()
	var box: float = maxf(maxf(low.x, maxf(low.y, low.z)), maxf(high.x, maxf(high.y, high.z)))
	if first and box > COPY_WITHIN:
		return {"box": box, "far": box, "missed": 0, "of": 0}
	var mine: Dictionary = _corners(one)
	var theirs: Dictionary = _corners(other)
	var far: Array = [0.0, 0]
	_measure(_unmatched(mine, theirs), other, far, first)
	if not first or int(far[1]) == 0:
		_measure(_unmatched(theirs, mine), one, far, first)
	return {"box": box, "far": far[0], "missed": far[1], "of": mine.size() + theirs.size()}


## Every corner of a part's triangles, each once, in cells of
## [constant CORNER_CELL]: Vector3i -> the corner.
static func _corners(mesh: Lbm.PartMesh) -> Dictionary:
	var out: Dictionary = {}
	for surface: ArrayMesh in mesh.surfaces:
		var points: PackedVector3Array = surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			out[Vector3i((point / CORNER_CELL).round())] = point
	return out


## The corners of [param these] with none of [param those] in or beside
## their cell.
static func _unmatched(these: Dictionary, those: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for cell: Vector3i in these:
		if those.has(cell):
			continue
		var near: bool = false
		for dx: int in [-1, 0, 1]:
			for dy: int in [-1, 0, 1]:
				for dz: int in [-1, 0, 1]:
					if not near and those.has(cell + Vector3i(dx, dy, dz)):
						near = true
		if not near:
			out.append(these[cell])
	return out


## The cells a part's triangles are filed under for [method _measure], in LDU,
## and how far from a triangle a corner is measured to it: further is INF.
const SURFACE_CELL := 4.0
const SURFACE_REACH := 2.0


## How far each of [param points] is from [param mesh]'s surface, into
## [param far]: [the furthest, how many further than COPY_WITHIN]. With
## [param first], no further than the first that is.
static func _measure(points: PackedVector3Array, mesh: Lbm.PartMesh, far: Array,
		first: bool = false) -> void:
	if points.is_empty():
		return
	# Each triangle filed under every cell its box, grown by SURFACE_REACH,
	# reaches, so a corner looks in its own cell only; and only under the
	# cells a corner is in, so a ramp's big slopes are not filed under
	# hundreds of cells nothing looks in.
	var wanted: Dictionary = {}
	for point: Vector3 in points:
		wanted[Vector3i((point / SURFACE_CELL).floor())] = true
	var corners := PackedVector3Array()
	var cells: Dictionary = {}
	for surface: ArrayMesh in mesh.surfaces:
		var arrays: Array = surface.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for n: int in range(0, index.size() - 2, 3):
			var a: Vector3 = at[index[n]]
			var b: Vector3 = at[index[n + 1]]
			var c: Vector3 = at[index[n + 2]]
			var lo: Vector3i = Vector3i(((a.min(b).min(c) - Vector3.ONE * SURFACE_REACH)
				/ SURFACE_CELL).floor())
			var hi: Vector3i = Vector3i(((a.max(b).max(c) + Vector3.ONE * SURFACE_REACH)
				/ SURFACE_CELL).floor())
			var t: int = corners.size() / 3
			corners.append_array([a, b, c])
			var span: Vector3i = hi - lo + Vector3i.ONE
			if span.x * span.y * span.z <= wanted.size():
				for x: int in range(lo.x, hi.x + 1):
					for y: int in range(lo.y, hi.y + 1):
						for z: int in range(lo.z, hi.z + 1):
							_file(cells, wanted, Vector3i(x, y, z), t)
			else:
				for cell: Vector3i in wanted:
					if cell.clamp(lo, hi) == cell:
						_file(cells, wanted, cell, t)
	for point: Vector3 in points:
		var best: float = INF
		for t: int in cells.get(Vector3i((point / SURFACE_CELL).floor()), []):
			best = minf(best, point.distance_to(_closest_on_triangle(point,
				corners[t * 3], corners[t * 3 + 1], corners[t * 3 + 2])))
		far[0] = maxf(float(far[0]), best)
		if best > COPY_WITHIN:
			far[1] = int(far[1]) + 1
			if first:
				return


## File triangle [param t] under [param cell], where a corner looks.
static func _file(cells: Dictionary, wanted: Dictionary, cell: Vector3i, t: int) -> void:
	if not wanted.has(cell):
		return
	if not cells.has(cell):
		cells[cell] = []
	(cells[cell] as Array).append(t)


## The point of triangle [param a] [param b] [param c] nearest [param p]
## (Ericson, Real-Time Collision Detection, 5.1.5).
static func _closest_on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab: Vector3 = b - a
	var ac: Vector3 = c - a
	var ap: Vector3 = p - a
	var d1: float = ab.dot(ap)
	var d2: float = ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp: Vector3 = p - b
	var d3: float = ab.dot(bp)
	var d4: float = ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc: float = d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp: Vector3 = p - c
	var d5: float = ab.dot(cp)
	var d6: float = ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb: float = d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va: float = d3 * d6 - d5 * d4
	if va <= 0.0 and d4 - d3 >= 0.0 and d5 - d6 >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var whole: float = va + vb + vc
	if absf(whole) < 1e-12:
		return a
	return a + ab * (vb / whole) + ac * (vc / whole)


## Read [param info], a part built from a model file's text with [param
## mesh], as the part it is a copy of ([method copy_of]), if it is one: that
## part's joints, cover and exact shape (PartInfo.copy_of, which Exact reads),
## and its entries in the gear table (Mechanism.reads_as): a copy of a gear
## is a gear. The copy's surfaces stay its own. Whether it is a copy.
static func read_as_copy(library: PartLibrary, info: PartLibrary.PartInfo,
		mesh: Lbm.PartMesh) -> bool:
	var made: String = copy_of(library, info.id, mesh)
	Mechanism.read_as(info.id, made)
	if made.is_empty():
		return false
	var theirs: Lbm.PartMesh = library.mesh_for(made)
	var part: PartLibrary.PartInfo = library.parts[made]
	mesh.connectors = theirs.connectors
	mesh.boxes = theirs.boxes
	mesh.sockets = theirs.sockets
	mesh.cell_ldu = theirs.cell_ldu
	info.copy_of = made
	info.name = part.name
	info.connector_counts = part.connector_counts.duplicate()
	info.stud_count = part.stud_count
	info.socket_count = part.socket_count
	info.box_count = part.box_count
	return true


## Whether [param name] names a file of [member dir]'s own: what a part and
## its pictures are kept as, and the only files read back from it. A name a
## model file or the other side of Build together gives (a part's id, a
## print's picture as its TEXMAP line names it) never reaches past it.
static func own_name(name: String) -> bool:
	return not name.is_empty() and name.length() <= 160 and name == name.get_file() \
		and not name.contains("..") and not name.contains(":") and not name.begins_with(".")


## [param words] as words of one line of a part's file: each control
## character a space, and none at either end. Someone else's part
## carried in a model may hold a carriage return in its name or category,
## which this app reads as a space and a program ending lines at one reads as
## a new line: "\r0 FILE evil.dat" in a name became a part and a file inside
## a mould made from it (figreview).
static func one_line(words: String) -> String:
	var out: String = ""
	for n: int in words.length():
		var code: int = words.unicode_at(n)
		out += " " if code < 32 or (code >= 127 and code < 160) else words[n]
	return out.strip_edges()


## PartForge, which builds a part from its text: late code on the web
## (Later), null only where that code did not come (WebPacks.code_for says
## so). Asked for through here, and a part it cannot build is said not to
## build: never a call into a null script, which a release engine runs as
## "null function" where a debug run only says so. A start with parts of
## the person's own kept (load_all) asked for it inside the engine's start,
## where the page refused the late code, and every PartForge call after was
## into null (restoretrap, 2026-12-23: the owner's loading screen).
static func _forge() -> GDScript:
	return Later.script(&"PartForge")


## The files of LDraw's own [param text] is drawn from that are not here
## (PartForge.unreached): none to fetch when the forge did not come, whose
## build then says it did not ([method _built]).
static func _unreached(text: String, sources: Dictionary = {}) -> PackedStringArray:
	var forge: GDScript = _forge()
	return forge.unreached(text, sources) if forge != null else PackedStringArray()


## A part built from its LDraw text, as [method add] builds it; null when
## the forge did not come ([method _forge]).
static func _built(library: PartLibrary, text: String, id: String,
		others: Dictionary) -> RefCounted:
	# A print drawn here carries pictures (PartPrints): from the model file
	# it came in, or kept beside it.
	var pictures: Dictionary = {}
	var sources: Dictionary = {}
	for name: String in others:
		if others[name] is PackedByteArray:
			pictures[name.to_lower()] = others[name]
		else:
			sources[name] = others[name]
	# A print's too (PartPrints.build forges its shape).
	if _forge() == null:
		return null
	var built: RefCounted
	if PartPrints.has_pictures(text):
		for name: String in PartPrints.pictures_named(text):
			if not pictures.has(name.to_lower()) and own_name(name) \
					and FileAccess.file_exists(dir + name):
				pictures[name.to_lower()] = FileAccess.get_file_as_bytes(dir + name)
			if pictures.has(name.to_lower()):
				pictures[name] = pictures[name.to_lower()]
		built = PartPrints.build(text, id, pictures, library, sources)
	elif is_skin_text(text):
		built = _forge().build_skin(text, id, sources)
	else:
		built = _forge().build(text, id, sources)
	return built


## What the catalogue would say about a built part. Its name and category
## read once into words of ours, each one line ([method one_line]).
static func info_for(built: RefCounted) -> PartLibrary.PartInfo:
	var info := PartLibrary.PartInfo.new()
	info.id = built.id
	info.name = one_line(built.name)
	info.category = "Custom"
	info.ldraw_category = one_line(built.category)
	info.custom = true
	info.kind = "Unofficial_Part"
	info.mesh_hash = "custom/" + built.id
	info.triangles = built.triangles
	var lo := Vector3(built.bounds_min[0], built.bounds_min[1], built.bounds_min[2])
	var hi := Vector3(built.bounds_max[0], built.bounds_max[1], built.bounds_max[2])
	info.bounds = AABB(lo, hi - lo)
	info.size = hi - lo
	info.stud_count = int(built.connector_counts.get("stud", 0))
	info.socket_count = built.sockets.size()
	info.box_count = built.boxes.size()
	info.connector_counts = built.connector_counts.duplicate()
	info.recolourable = true
	info.unofficial = true
	info.keywords = PackedStringArray(["custom element", built.category.to_lower()])
	return info


## Every part kept in [member dir], built and added. Returns how many.
## On the web one drawn from LDraw's own files is built once they are
## fetched ([method _load_later]): a carried part a file brought, kept, was
## said at every start not to build.
static func load_all(library: PartLibrary) -> int:
	var found: int = 0
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	var texts: Dictionary = {}
	## file name -> what it was kept with (_keep_needs), for those kept so.
	var sources: Dictionary = {}
	for file_name: String in DirAccess.get_files_at(dir):
		if file_name.ends_with(".dat"):
			texts[file_name] = FileAccess.get_file_as_string(dir + file_name)
			var needed: Dictionary = _kept_needs(file_name.get_basename())
			if not needed.is_empty():
				sources[file_name] = needed
				_drawn_as(file_name.get_basename(), needed)
	var later: Dictionary = {}
	if not texts.is_empty() and fetches():
		for file_name: String in texts.keys():
			if not _unreached(texts[file_name], sources.get(file_name, {})).is_empty():
				later[file_name] = texts[file_name]
				texts.erase(file_name)
	if not later.is_empty():
		_load_later(library, later, sources)
	# Those kept with sources are built each with its own: two files may
	# carry a subpart of one name drawn two ways.
	var alone: Dictionary = {}
	for file_name: String in sources:
		if texts.has(file_name):
			alone[file_name] = texts[file_name]
			texts.erase(file_name)
	var built: Dictionary = _built_at_once(texts, {})
	for file_name: String in alone:
		var id: String = file_name.get_basename()
		var result: Dictionary = add(library, alone[file_name], id, false, sources[file_name])
		if str(result["problem"]).is_empty():
			found += 1
		else:
			push_warning("custom part %s: %s" % [id, result["problem"]])
	for file_name: String in texts:
		var id: String = file_name.get_basename()
		var result: Dictionary = add(library, texts[file_name], id, false, {},
			built.get(file_name))
		if str(result["problem"]).is_empty():
			found += 1
		else:
			push_warning("custom part %s: %s" % [id, result["problem"]])
	return found


## The kept parts [param texts] (file name -> text) draw on files of LDraw's
## own: fetched, once the deployment says where from, then built and added.
static func _load_later(library: PartLibrary, texts: Dictionary,
		sources: Dictionary = {}) -> void:
	await _fetch_until(library, func() -> PackedStringArray:
		var named: Dictionary = {}
		for file_name: String in texts:
			for key: String in _unreached(texts[file_name], sources.get(file_name, {})):
				named[key] = true
		return PackedStringArray(named.keys()))
	for file_name: String in texts:
		var id: String = file_name.get_basename()
		if library.parts.has(id):
			continue
		var result: Dictionary = add(library, texts[file_name], id, false,
			sources.get(file_name, {}))
		if not str(result["problem"]).is_empty():
			push_warning("custom part %s: %s" % [id, result["problem"]])


## The parts a model file carries, added to the library so the model can
## be opened. A part the library already has as one of LEGO's is left to
## the library: a file cannot redefine 3001. Returns {"added": [ids],
## "problems": [sentences], "unbuilt": {id: why}, "files": {id: each file of
## one that could not be built as the file has it, its own and those it is
## drawn from that the file carries, by name -> text}}: the model that holds
## it unshown writes them for it (ModelStore._held_files), and no other does.
static func take_from(library: PartLibrary, model: LdrModel) -> Dictionary:
	var out: Array = []
	take_into(out, library, model, null)
	return out[0]


## [method take_from], its answer put in [param out]. With [param pace]
## (it is then a coroutine), the parts it builds are waited for a frame at a
## time and added a slice at a time: 10179-1's seven bent parts, built and
## added in the frame that opened it, were 0.3 s of a desktop's.
##
## With [param redefine] false (a paste, a kept sub-assembly, a file put into
## the model open), a part the library has already is drawn as it is: text
## coming into an open model never draws its parts otherwise ([method
## _to_build]).
static func take_into(out: Array, library: PartLibrary, model: LdrModel,
		pace: Working.Job, redefine: bool = true) -> void:
	var added: PackedStringArray = PackedStringArray()
	var problems: PackedStringArray = PackedStringArray()
	# The carried parts that could not be built, by id: why, for the open to
	# say (ModelBar.left_out_words).
	var unbuilt: Dictionary = {}
	var unbuilt_files: Dictionary = {}
	# Everything a part may be drawn from: the other parts, and the subparts
	# and primitives the file carries for them (LdrModel.embedded_sources).
	var carried: Dictionary = model.embedded_parts.duplicate()
	carried.merge(model.embedded_sources)
	carried.merge(model.embedded_data)
	var wanted: PackedStringArray = PackedStringArray()
	# LDCad's skins first, each on a thread of its own: built while the parts
	# the file carries are built here, and in the model before it opens.
	var skins_begun: Array = begin_skins(library, model, problems)
	wanted = _to_build(library, model, redefine)
	var texts: Dictionary = {}
	for file_name: String in wanted:
		texts[file_name] = model.embedded_parts[file_name]
	# Built on workers while the geometry of the parts its own copies are of
	# comes, not after (_fetch_copied, on the web): what that geometry is
	# needed for is matching each copy once it is built (add).
	var going: Array = _build_begun(texts, carried) if pace != null else []
	if pace != null:
		await _fetch_copied(library, model)
	# One built before as it is, and not read as a copy then: its part's
	# geometry may be here now.
	for file_name: String in model.embedded_parts:
		var id: String = file_name.get_basename()
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info != null and info.custom and info.copy_of.is_empty() \
				and not wanted.has(file_name) and not named_for(library, id).is_empty():
			read_as_copy(library, info, library.mesh_for(id))
	var built: Dictionary
	if pace != null:
		built = await _built_by(going)
	else:
		built = _built_at_once(texts, carried)
	for file_name: String in wanted:
		var id: String = file_name.get_basename()
		var text: String = model.embedded_parts[file_name]
		if pace != null and pace.due():
			await pace.next()
		var result: Dictionary = add(library, text, id,
			keeps and not FileAccess.file_exists(dir + id + ".dat"), carried,
			built.get(file_name))
		if str(result["problem"]).is_empty():
			added.append(id)
			_drawn_as(id, needs(text, model.embedded_sources))
			# One kept before its sources were kept beside it gets them now,
			# from the file it came in.
			if keeps and not FileAccess.file_exists(dir + id + NEEDS) \
					and FileAccess.file_exists(dir + id + ".dat") \
					and FileAccess.get_file_as_string(dir + id + ".dat") == text:
				_keep_needs(id, needs(text, carried))
		else:
			unbuilt[id] = _with_why(str(result["problem"]))
			problems.append("%s: %s" % [id, unbuilt[id]])
			# Kept as the file has it, with what it is drawn from that the file
			# carries: a model written whole carries it still.
			var kept: Dictionary = {file_name: text}
			kept.merge(needs(text, carried))
			unbuilt_files[id] = kept
	var flexible: PackedStringArray = end_skins(library, model, skins_begun, problems)
	out.append({"added": added, "problems": problems, "unbuilt": unbuilt, "files": unbuilt_files,
		"skins": flexible})


## The parts [param model] carries that [method take_from] builds, by file
## name: not one of the library's own, and not one built already as it is.
## Nor, with [param redefine] false, one the library has at all; nor ever a
## part made here the library has ([method _made_here]): the file's text of
## it is the library's, or a copy of it cut short, since every other text was
## given a name of its own before the file was read ([method own_names]).
static func _to_build(library: PartLibrary, model: LdrModel,
		redefine: bool = true) -> PackedStringArray:
	var wanted := PackedStringArray()
	for file_name: String in model.embedded_parts:
		var id: String = file_name.get_basename()
		var text: String = model.embedded_parts[file_name]
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info != null and not info.custom:
			continue
		if info != null and library.custom_source(id) == text:
			continue
		if info != null and (not redefine or _made_here(id)):
			continue
		# A part Studio drew itself that LDraw has since drawn (bl_5095 is
		# 5095): the library's, as ModelStore.studio_part reads the name.
		var plain: PartLibrary.PartInfo = library.parts.get(id.trim_prefix("bl_"))
		if id.begins_with("bl_") and plain != null and not plain.custom:
			continue
		wanted.append(file_name)
	return wanted


## Whether [param id] is in the space of the parts made in the app ("bw-",
## which no LDraw number is in), other than a flexible part's piece the app
## makes from its name alone (Bands). A file's text never redraws one the
## library has: up to moulds3 it was built over it, and the person's bin and
## every model they saved that session had the other text (mouldreview,
## mouldreview2: a copy cut short at 40% drew 2,683 of the goblet's 6,484
## triangles).
static func _made_here(id: String) -> bool:
	return id.begins_with("bw-") and not Bands.is_piece_id(id)


## [param text], a model's file or a paste, read as [param model], with each
## part made in the app ([method _made_here]) that it carries as other text
## than the library's part of that name, or with other pictures, given a name
## of its own: its FILE and Name lines, each line that places it, and each of
## its pictures that differs (its !DATA and TEXMAP lines). The library's part,
## the person's own, is untouched and the file's is drawn as the file has it,
## both kept. A copy cut short of the library's (a file cut off at 40%, or
## inside a face line, or its header alone) keeps its name: it is the same
## part, drawn whole, and a save mends it (SourceFile.parts_carried_into).
## Up to moulds4 every other text was taken for a damaged copy as well: two
## people's cuts of a 3001 had one id, and a model of theirs opened here drew
## mine where they had theirs, and a save wrote mine over it (mouldreview3).
## {"text", "model", "names"}: the text renamed and read again, or both as
## given, and each part's old id -> the name it was given. Renamed again
## while a section's text changes with a name in it (a print on a part
## renamed), a few times at most.
static func own_names(library: PartLibrary, text: String, model: LdrModel,
		name: String) -> Dictionary:
	var given: Dictionary = {}
	for _round: int in 4:
		if model == null or model.embedded_parts.is_empty():
			break
		var names: Dictionary = _other_names(library, model)
		if names["parts"].is_empty() and names["pictures"].is_empty():
			break
		text = _renamed(text, names["parts"], names["pictures"])
		model = LdrModel.parse(text, name)
		for old: String in given:
			given[old] = names["parts"].get(given[old], given[old])
		for old: String in names["parts"]:
			if not given.values().has(old):
				given[old] = names["parts"][old]
	return {"text": text, "model": model, "names": given}


## The names [method own_names] gives: {"parts": old id -> new id,
## "pictures": old file name, lowercase -> new name}.
static func _other_names(library: PartLibrary, model: LdrModel) -> Dictionary:
	var parts: Dictionary = {}
	var pictures: Dictionary = {}
	for file_name: String in model.embedded_parts:
		var id: String = LdrModel.stem(file_name)
		if parts.has(id) or not _made_here(id):
			continue
		var other: Dictionary = other_name(library, id, model.embedded_parts[file_name],
			model.embedded_data)
		if not str(other["part"]).is_empty():
			parts[id] = other["part"]
			pictures.merge(other["pictures"])
	return {"parts": parts, "pictures": pictures}


## The name another's part made in the app comes in under here, [param id]
## its name there, [param theirs] its text and [param bytes_of] its pictures
## (lowercase name -> bytes): {"part": "" where it is the library's part of
## that name (or none here has it), else its own name, "pictures": lowercase
## name -> its own name, for each picture other than the one here of that
## name}. Its own name is its old one and a tag of its text and pictures as
## they came ([method carried_name] gives the same for the library's part),
## so the same part brought in twice is named alike and kept once.
static func other_name(library: PartLibrary, id: String, theirs: String,
		bytes_of: Dictionary) -> Dictionary:
	# A picture brought in under a name kept here, or drawn here, as other
	# bytes: kept, it would be written over the person's own (add), whether
	# the part's own name is the library's or not.
	var other_pictures: Dictionary = {}
	var bytes_had: Array = []
	if PartPrints.has_pictures(theirs):
		for picture: String in PartPrints.pictures_named(theirs):
			var bytes: Variant = bytes_of.get(picture.to_lower())
			if not bytes is PackedByteArray:
				continue
			bytes_had.append(bytes)
			var have: PackedByteArray = _picture_of(library, id, picture)
			if not have.is_empty() and have != bytes:
				other_pictures[picture.to_lower()] = _picture_named(picture, bytes)
	var info: PartLibrary.PartInfo = library.parts.get(id)
	var mine: String = library.custom_source(id) if info != null and info.custom else ""
	var same: bool = info == null or not info.custom or theirs == mine
	if not same:
		same = as_read(theirs) == as_read(mine) or cut_short(theirs, mine)
	if same and other_pictures.is_empty():
		return {"part": "", "pictures": {}}
	return {"part": "%s-%s" % [id, PartPrints.tag_of([as_read(theirs)] + bytes_had)],
		"pictures": other_pictures}


## A picture's own name: [param name] and a tag of its bytes.
static func _picture_named(name: String, bytes: PackedByteArray) -> String:
	return "%s-%s.%s" % [name.get_basename(), PartPrints.tag_of([bytes]), name.get_extension()]


## Whether [param id] ends in a tag (TAG_DIGITS lowercase hex digits): every
## id made since moulds4, and every name [method other_name] gives. One that
## does not is an older app's, which two people's parts can share.
static func names_its_text(id: String) -> bool:
	if id.length() <= TAG_DIGITS:
		return false
	for c: String in id.right(TAG_DIGITS):
		if not "0123456789abcdef".contains(c):
			return false
	return true


## The name the library's part [param id] goes under to another app (Build
## together): an older app's name for a part made in the app given the tag
## of its text and pictures, the name [method other_name] gives that part
## where another part has its name; any other id as it is. So two people's
## parts of one older name never meet under it.
static func carried_name(library: PartLibrary, id: String) -> String:
	if not _made_here(id) or names_its_text(id):
		return id
	var text: String = library.custom_source(id)
	if text.is_empty():
		return id
	var tagged: Array = [as_read(text)]
	if PartPrints.has_pictures(text):
		for picture: String in PartPrints.pictures_named(text):
			var bytes: PackedByteArray = _picture_of(library, id, picture)
			if not bytes.is_empty():
				tagged.append(bytes)
	return "%s-%s" % [id, PartPrints.tag_of(tagged)]


## The library's part of the name [param wire] another app sent ([method
## carried_name]): the part of that name, or the older name whose carried
## name it is; [param wire] when there is neither.
static func local_name(library: PartLibrary, wire: String) -> String:
	if library.parts.has(wire) or not names_its_text(wire) or wire.length() < TAG_DIGITS + 2 \
			or wire[wire.length() - TAG_DIGITS - 1] != "-":
		return wire
	var base: String = wire.left(wire.length() - TAG_DIGITS - 1)
	if library.parts.has(base) and carried_name(library, base) == wire:
		return base
	return wire


## The library's part [param id] as files to go to another app ([method
## sources_for]) under the name it goes by there ([method carried_name]),
## its pictures under names of their own: [name, files].
static func carried_files(library: PartLibrary, id: String) -> Array:
	var files: Dictionary = sources_for(library, [id])
	var wire: String = carried_name(library, id)
	if wire == id:
		return [id, files]
	var pictures: Dictionary = {}
	for name: String in files:
		if files[name] is PackedByteArray:
			pictures[name.to_lower()] = _picture_named(name, files[name])
	return [wire, files_renamed(files, {id: wire}, pictures)]


## [param files] (a part's, as [method sources_for] gives them) with the parts
## in [param parts] (id -> new id) and the pictures in [param pictures]
## (lowercase name -> new name) called by their new names: in the texts, and
## the files' own names.
static func files_renamed(files: Dictionary, parts: Dictionary, pictures: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for name: String in files:
		var given: String = name
		var stem: String = LdrModel.stem(name)
		if pictures.has(name.to_lower()):
			given = pictures[name.to_lower()]
		elif parts.has(stem) and name.get_extension().to_lower() == "dat":
			given = str(parts[stem]) + ".dat"
		var file: Variant = files[name]
		out[given] = _renamed(file, parts, pictures) if file is String else file
	return out


## The picture [param name] as the library's part [param id] draws it, from
## its built print, or as kept here. Empty where there is none.
static func _picture_of(library: PartLibrary, id: String, name: String) -> PackedByteArray:
	var mesh: Lbm.PartMesh = library.mesh_for(id) if library.parts.has(id) else null
	if mesh != null:
		for key: String in [name, name.to_lower()]:
			if mesh.print_files.has(key):
				return mesh.print_files[key]
	if own_name(name) and FileAccess.file_exists(dir + name):
		return FileAccess.get_file_as_bytes(dir + name)
	return PackedByteArray()


## A part's text as a reader takes it, to tell two apart: each line's own
## words, the blank lines and the line ends left out.
static func as_read(text: String) -> String:
	var out := PackedStringArray()
	for raw: String in text.split("\n"):
		var line: String = raw.strip_edges()
		if not line.is_empty():
			out.append(line)
	return "\n".join(out)


## Whether [param copy] is [param whole] cut short: its lines, as a reader
## takes them, the first of whole's, the last of them perhaps cut inside, and
## fewer or shorter. A file cut off by a failed write or a short download.
static func cut_short(copy: String, whole: String) -> bool:
	var some: PackedStringArray = as_read(copy).split("\n", false)
	var all: PackedStringArray = as_read(whole).split("\n", false)
	if some.is_empty() or some.size() > all.size():
		return false
	var last: int = some.size() - 1
	for n: int in last:
		if some[n] != all[n]:
			return false
	if some[last] == all[last]:
		return some.size() < all.size()
	return all[last].begins_with(some[last])


## [param text] with the parts in [param parts] (id -> new id) and the
## pictures in [param pictures] (lowercase name -> new name) called by their
## new names, wherever a reader finds them: FILE and !DATA lines, a part's
## Name line, the lines that place a part and a print's TEXMAP lines. Every
## other character as it was, the line ends too.
static func _renamed(text: String, parts: Dictionary, pictures: Dictionary) -> String:
	var lines: PackedStringArray = text.split("\n")
	for n: int in lines.size():
		var raw: String = lines[n]
		var line: String = raw.strip_edges()
		if not line.begins_with("0") and not line.begins_with("1"):
			continue
		var fields: PackedStringArray = LdrModel._fields(line)
		var named: String = ""
		if fields[0] == "1":
			named = LdrModel.reference_of(line) if fields.size() >= 15 else ""
		elif fields[0] == "0":
			var word: String = LdrModel.section_word(line)
			if word == "FILE" or word == "!DATA":
				named = " ".join(fields.slice(2))
			elif fields.size() >= 3 and fields[1].to_lower() == "name:":
				named = " ".join(fields.slice(2))
			elif PartPrints.has_pictures(line) or line.begins_with("0 !TEXMAP NEXT"):
				named = fields[fields.size() - 1]
		if named.is_empty():
			continue
		var bare: String = named.replace("\\", "/").get_file()
		var key: String = bare.to_lower()
		var id: String = key.trim_suffix(".dat")
		var given: String = ""
		if pictures.has(key):
			given = pictures[key]
		elif parts.has(id):
			# Its ".dat" as the line has it, or none.
			given = str(parts[id]) + bare.substr(id.length())
		if given.is_empty():
			continue
		var at: int = raw.rfind(bare)
		if at >= 0:
			lines[n] = raw.substr(0, at) + given + raw.substr(at + bare.length())
	return "\n".join(lines)


# -- The library's own files, fetched -----------------------------------------
#
# A part a file carries is drawn from LDraw text: the file's own sections,
# the primitives every build ships (PartForge.SHIPPED), and often the
# library's own subparts and parts, which a checkout reads from vendor/ldraw
# and no build ships (parts/ is 34,000 files, 601 MB). 42082-1's three
# 13971 are drawn from s\13971s01.dat, and a Studio file's own part from
# whatever LDraw part it was made from. So the web and a desktop download
# fetch the ones a file needs, from beside the geometry
# (tools/storage_ldraw.py put the library's parts/ there, under ldraw/),
# before the file opens: the web for the session, a desktop download for
# good (PartForge.kept_dir), so a file opened once opens offline after.


## Where the library's files are fetched from: "" for the default, which is
## beside the geometry (PartLibrary.remote_parts) on the web and in a desktop
## download, and nowhere in a checkout, which reads them from vendor/ldraw.
## A probe points it at a server of its own.
static var sources_from: String = ""
## Under the root: the library's parts/ as LDraw lays it out.
const SOURCES_DIR := "ldraw/parts/"
## Fetches open at once, as PartLibrary.MAX_IN_FLIGHT.
const MOST_FETCHES := 6
## How long a file waits for the deployment to say where geometry lives,
## at start-up, before its carried parts are built without what it names.
const DEPLOYMENT_WAIT_MS := 20000
## Names that could not be fetched -> [why, whether to ask again]: not
## there (asked once a session), or the network failing (asked next time).
static var _unfetched: Dictionary = {}


## The root the library's files are fetched from, or "" for nowhere.
static func fetch_root(library: PartLibrary) -> String:
	if not sources_from.is_empty():
		return sources_from.rstrip("/") + "/"
	if (OS.has_feature("web") or not Later.script(&"PartForge").library_here) \
			and not library.remote_parts.is_empty():
		return library.remote_parts.rstrip("/") + "/"
	return ""


## Whether this build fetches the library's files a file's own parts are
## drawn from ([method fetch_root]): the web; a desktop download, which
## ships LDraw's primitives and not its parts (PartForge.library_here); and
## a probe that says where from. A checkout reads them from vendor/ldraw.
static func fetches() -> bool:
	return OS.has_feature("web") or not sources_from.is_empty() or not Later.script(&"PartForge").library_here


## The files the parts [param model] carries and its flexible parts are drawn
## from that this build cannot read (PartForge.unreached), each once: what
## [method take_from] would leave them out for. In a checkout, with the
## library to hand, only what is nowhere.
static func unreached_by(library: PartLibrary, model: LdrModel) -> PackedStringArray:
	var found: Dictionary = {}
	var wanted: PackedStringArray = _to_build(library, model)
	if not wanted.is_empty():
		var carried: Dictionary = {}
		for name: String in model.embedded_parts:
			carried[name] = model.embedded_parts[name]
		carried.merge(model.embedded_sources)
		for file_name: String in wanted:
			for key: String in _unreached(model.embedded_parts[file_name], carried):
				found[key] = true
	if not model.generated.is_empty():
		var sources: Dictionary = model.section_texts.duplicate()
		sources.merge(model.embedded_sources)
		var pieces: Dictionary = {}
		for key: String in model.generated:
			var sub: LdrModel.SubModel = model.submodels.get(key)
			if sub == null:
				continue
			var body: String = str(model.section_texts.get(key, ""))
			var seen: Array = _seen_skin(body)
			if not seen.is_empty() and (str(seen[0]).is_empty() or library.parts.has(seen[0])):
				continue
			if not model.skin_texts.has(body):
				model.skin_texts[body] = _skin_text(library, model, sub, body, pieces)
			var made_of: Dictionary = model.skin_texts[body]
			if made_of.is_empty():
				continue
			made_of["unreached"] = _unreached(str(made_of["text"]), sources)
			for name: String in made_of["unreached"]:
				found[name] = true
	return PackedStringArray(found.keys())


## Fetch what [param model]'s carried parts and flexible parts are drawn from
## that this build has not got, before it opens ([method unreached_by]):
## a few at a time, from [method fetch_root], and again for what those draw
## on, the status bar saying so while it waits. Kept for the session
## (PartForge.keep_fetched). One that cannot be had is left, and the part
## drawn from it is said not shown when the file opens, with why. Nothing
## to do, and nothing waited for, in a checkout or for a file that needs
## nothing.
## With [param copies] false, the geometry of the parts the file's own
## copies are of is not waited for here: an open over frames waits for it
## while its carried parts are built ([method take_into]).
static func fetch_sources(library: PartLibrary, model: LdrModel, copies: bool = true) -> void:
	if model == null or (model.embedded_parts.is_empty() and model.generated.is_empty()):
		return
	await _fetch_until(library, func() -> PackedStringArray:
		return unreached_by(library, model))
	if copies:
		await _fetch_copied(library, model)


## How long a file waits for the geometry of the parts its own copies are of
## before it opens without it.
const COPIES_WAIT_MS := 20000


## On the web, the geometry of the parts [param model]'s own copies are named
## for ([method named_for]), fetched before it opens, so each copy is matched
## against its part when it is built ([method copy_of]). One whose part does
## not come is read as a part of the file's own.
static func _fetch_copied(library: PartLibrary, model: LdrModel) -> void:
	if not OS.has_feature("web") and sources_from.is_empty():
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var wanted := PackedStringArray()
	for made: String in copied_parts(library, model):
		# Read from the build's pack where it is there, or asked for.
		if library.mesh_for(made) == null and library.is_on_its_way(made):
			wanted.append(made)
	var began: int = Time.get_ticks_msec()
	while not wanted.is_empty() and Time.get_ticks_msec() - began < COPIES_WAIT_MS:
		for n: int in range(wanted.size() - 1, -1, -1):
			if not library.is_on_its_way(wanted[n]):
				wanted.remove_at(n)
		if not wanted.is_empty():
			await tree.process_frame


## The parts LEGO made that [param model]'s parts not yet read as copies are
## named for, each once.
static func copied_parts(library: PartLibrary, model: LdrModel) -> PackedStringArray:
	var out := PackedStringArray()
	for file_name: String in model.embedded_parts:
		var id: String = file_name.get_basename()
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info != null and (not info.custom or not info.copy_of.is_empty()):
			continue
		var named: String = named_for(library, id)
		if not named.is_empty() and not out.has(library.resolve(named)):
			out.append(library.resolve(named))
	return out


## LDraw's primitives, which the web fetches the first time a part is built
## from LDraw's text (WebPacks): waited for before what a file carries, its
## flexible parts or a kept part are built on workers, which cannot ask for
## them, and before what they lack is fetched from the library, which has
## no primitives. The status bar says so; a megabyte, a moment.
static func _primitives_here() -> void:
	if WebPacks.here(WebPacks.PRIMITIVES):
		return
	var job: Working.Job = Working.begin("Fetching LDraw's primitives…")
	if not await WebPacks.need(WebPacks.PRIMITIVES):
		push_warning("LDraw's primitives did not come: parts drawn from them are not shown")
	job.end()


## Fetch what [param named] (a callable giving the names still unreached)
## names, until it names nothing that can be had: [method fetch_sources]'s
## loop, for a file or for kept parts.
static func _fetch_until(library: PartLibrary, named: Callable) -> void:
	if not fetches():
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not WebPacks.here(WebPacks.PRIMITIVES) and not named.call().is_empty():
		await _primitives_here()
	# The network's failures of last time are asked again.
	for key: String in _unfetched.keys():
		if bool(_unfetched[key][1]):
			_unfetched.erase(key)
	var job: Working.Job = null
	var waited_from: int = Time.get_ticks_msec()
	# What the files fetched draw on is fetched as each arrives
	# (_fetch_each); a pass after looks again, for what failed. Bounded, as a
	# reference that loops would not be.
	for _pass: int in 32:
		var wanted := PackedStringArray()
		for key: String in named.call():
			if not _unfetched.has(key):
				wanted.append(key)
		if wanted.is_empty():
			break
		if job == null:
			job = Working.begin("Fetching the LDraw files carried parts are drawn from…")
		# At start-up the deployment may not have said where yet. Once it has
		# answered or given up, nothing is waited for: offline, a desktop
		# download opens the file at once and says what it could not draw.
		while fetch_root(library).is_empty() and not Deployment.over \
				and Time.get_ticks_msec() - waited_from < DEPLOYMENT_WAIT_MS:
			await tree.process_frame
		var root: String = fetch_root(library)
		if root.is_empty():
			for key: String in wanted:
				_unfetched[key] = ["the parts store could not be reached", true]
			break
		await _fetch_each(tree, root, wanted, job)
	if job != null:
		job.end()


## Fetch [param keys] from [param root], [constant MOST_FETCHES] at a time,
## and what each names that is not here yet as it arrives: a subpart's own
## subparts, asked for at once rather than after the rest (a frame drawing a
## big model in software can take seconds, and each request is polled once
## a frame). [param job] says how many. How many arrived.
##
## Each answer is taken by a callable of its own, whenever it comes. Awaited
## one after another, an answer that came while an earlier one was awaited
## was never heard, and in a browser, where answers come in any order,
## 21321-1 waited for ever before it opened.
static func _fetch_each(tree: SceneTree, root: String, keys: PackedStringArray,
		job: Working.Job = null) -> int:
	var arrived: Array = [0]
	var going: Array = [0]
	var todo: Array = Array(keys)
	var asked: Dictionary = {}
	for key: String in keys:
		asked[key] = true
	var say: Callable = func() -> void:
		if job != null:
			job.say("Fetching %d LDraw %s carried parts are drawn from…"
				% [asked.size(), "file" if asked.size() == 1 else "files"])
	say.call()
	while not todo.is_empty() or int(going[0]) > 0:
		while not todo.is_empty() and int(going[0]) < MOST_FETCHES:
			var key: String = todo.pop_front()
			# No time limit, as the geometry's fetches have none: a frame
			# drawing a big model in software can take seconds, and 42115-1
			# opened after 42082-1 had all six of its files arrive in the
			# browser and given up on by a 30 s limit.
			going[0] = int(going[0]) + 1
			(func() -> void:
				var got: Array = await PageFetch.ask(tree.root,
					root + SOURCES_DIR + key.uri_encode().replace("%2F", "/"))
				going[0] = int(going[0]) - 1
				if not _took(key, int(got[0]), int(got[1]), got[2], got[3]):
					return
				arrived[0] = int(arrived[0]) + 1
				var forge: GDScript = _forge()
				for named: String in _unreached(forge.fetched(key)) if forge != null else PackedStringArray():
					if not asked.has(named) and not _unfetched.has(named):
						asked[named] = true
						todo.append(named)
						say.call()).call()
		await tree.process_frame
	return int(arrived[0])


## Keep what came for [param key], or why it is not LDraw. Whether it was.
static func _took(key: String, result: int, code: int, headers: PackedStringArray,
		body: PackedByteArray) -> bool:
	var why: String = _fetch_problem(result, code, headers, body)
	if not why.is_empty():
		# Not there is so for the session; the network may come back.
		_unfetched[key] = [why, code == 0 or code >= 500]
		push_warning("could not fetch the LDraw file %s: %s" % [key, why])
		return false
	Later.script(&"PartForge").keep_fetched(key, body.get_string_from_utf8())
	return true


## Why a fetched body is not an LDraw file, or "". A missing file is a
## status (Supabase says 400 for one), and a web page is not LDraw even with
## 200: a missing part once came back as the landing page.
static func _fetch_problem(result: int, code: int, headers: PackedStringArray,
		body: PackedByteArray) -> String:
	if result != HTTPRequest.RESULT_SUCCESS:
		return FetchWords.of(result, "the parts store")
	if code != 200:
		return "not there (HTTP %d)" % code
	for header: String in headers:
		if header.to_lower().begins_with("content-type:") and header.to_lower().contains("html"):
			return "a web page came back, not LDraw"
	var start: String = body.slice(0, 64).get_string_from_utf8().strip_edges()
	if body.is_empty() or start.begins_with("<"):
		return "a web page came back, not LDraw" if not body.is_empty() else "it came back empty"
	return ""


## [param problem] with why each file it names could not be fetched, where
## one was asked for.
static func _with_why(problem: String) -> String:
	var why := PackedStringArray()
	for key: String in _unfetched:
		if problem.contains(key):
			why.append("%s: %s" % [key, _unfetched[key][0]])
	return problem if why.is_empty() else "%s (fetching %s)" % [problem, "; ".join(why)]


# -- LDCad's flexible parts --------------------------------------------------
#
# LDCad keeps the path a hose, a band, a rope or a string follows in meta
# lines, and writes what it draws along it below them, after a line `0
# !LDCAD GENERATED`: primitives bent along the path a segment at a time
# (`4-4cyli.dat` 886 times for 42082's rope), pieces of a donor section the
# file carries, or the polygons themselves; and the parts at its ends (a
# pneumatic tube's 165, a string's 572a) as parts. None of the skin is a
# part, so none of it was drawn: 225 of the repository's 1,576 files have
# one, and a builder opening a Technic set saw its hoses missing
# (docs/CADTASK.md).
#
# Each such sub-model's skin is made here one part of its own, drawn as the
# file has it (its primitives and its colours, where it puts them), built on
# another thread while the file's carried parts are, and put in the
# sub-model as one piece, where its GENERATED line is: one piece
# a copy of the sub-model, to select, hide and see in its step. The parts at
# its ends stay parts. The file is not changed: the piece is paired with that
# meta line (SourceFile), so a save writes the section as it was, and a
# change to the piece writes the model whole, the skin carried as a part.


## Skin part id -> the key of the sub-model it is the skin of.
static var skins: Dictionary = {}
## A generated sub-model's text -> [its skin's id, the skin's text], or
## ["", ""] for one that draws only parts: what begin_skins made of it.
static var _skins_of_body: Dictionary = {}
## Held round each read and write of [member skins], [member _skins_of_body]
## and [member drawn_from]: a model's file is written on a worker reading
## them (is_skin, sources_for) and its skins begun on one (begin_skins),
## while an open adds to them here, which no longer waits for any reader of
## the library (PartLibrary.begin_reading). Made at class load.
static var _tables_lock := Mutex.new()


## Whether [param part_id] is a flexible part's skin built from a file.
## Any thread.
static func is_skin(part_id: String) -> bool:
	_tables_lock.lock()
	var skin: bool = skins.has(part_id)
	_tables_lock.unlock()
	return skin


## What [method begin_skins] made of a generated sub-model's [param body]
## ([member _skins_of_body]), or []. Any thread.
static func _seen_skin(body: String) -> Array:
	_tables_lock.lock()
	var seen: Array = _skins_of_body.get(body, [])
	_tables_lock.unlock()
	return seen


## [param seen] kept as what [param body] made ([method _seen_skin]).
static func _see_skin(body: String, seen: Array) -> void:
	_tables_lock.lock()
	_skins_of_body[body] = seen
	_tables_lock.unlock()


## [param needed] kept as what part [param id] is drawn from
## ([member drawn_from]), unless [param unless_known] and one is kept.
static func _drawn_as(id: String, needed: Dictionary, unless_known: bool = false) -> void:
	_tables_lock.lock()
	if not unless_known or not drawn_from.has(id):
		drawn_from[id] = needed
	_tables_lock.unlock()


## Start building each flexible part's skin [param model] carries (see
## above): one entry for [method end_skins] each, its build on a worker
## thread when the library has not got it built already. A skin that draws
## on a file this build has not got is left as it was, kept in the file and
## said, with why in [param problems].
##
## On a thread because a skin is new work at every first open: 42082's four
## took a second, and on a small model that was a third more than its open.
## Begun before the parts the file carries are built (take_from builds
## those here, seconds of a big set's first open), it is mostly done by the
## time it is wanted.
static func begin_skins(library: PartLibrary, model: LdrModel,
		problems: PackedStringArray) -> Array:
	var begun: Array = []
	if model.generated.is_empty():
		return begun
	var sources: Dictionary = {}
	var pieces: Dictionary = {}     ## reference key -> whether it is a piece
	for key: String in model.generated:
		var sub: LdrModel.SubModel = model.submodels.get(key)
		if sub == null:
			continue
		var body: String = str(model.section_texts.get(key, ""))
		# A sub-model seen before this session is not read again: its skin,
		# or that it has none (42058's hose is 15,760 lines: read again on
		# every open, 40 ms of a 150 ms one).
		var seen: Array = _seen_skin(body)
		if not seen.is_empty() and (str(seen[0]).is_empty() or (library.parts.has(seen[0])
				and library.custom_source(seen[0]) == str(seen[1]))):
			if not str(seen[0]).is_empty():
				begun.append({"key": key, "sub": sub, "id": seen[0], "text": seen[1],
					"sources": {}, "pieces": pieces, "task": -1, "built": [null]})
			continue
		var made_of: Dictionary = model.skin_texts[body] if model.skin_texts.has(body) \
			else _skin_text(library, model, sub, body, pieces)
		# Kept with the model, so what it reaches for is not made again from
		# its sub-model before the open (unreached_by): 8466-1's are 36 MB.
		model.skin_texts[body] = made_of
		if made_of.is_empty():
			_see_skin(body, ["", ""])
			continue
		if sources.is_empty():
			sources = model.section_texts.duplicate()
			sources.merge(model.embedded_sources)
		var text: String = made_of["text"]
		var id: String = _skin_id(library, key, text)
		_see_skin(body, [id, text])
		var entry: Dictionary = {"key": key, "sub": sub, "id": id, "text": text,
			"sources": sources, "pieces": pieces, "task": -1, "built": [null]}
		if not (library.parts.has(id) and library.custom_source(id) == text):
			# Found already where the web looked before it opened (unreached_by).
			var unreached: PackedStringArray = made_of["unreached"] if made_of.has("unreached") \
				else _unreached(text, sources)
			made_of["unreached"] = unreached
			if not unreached.is_empty():
				problems.append(_with_why("%s (flexible): it uses files this build does not have: %s"
					% [sub.name, ", ".join(unreached)]))
				continue
			# Its own copy of what it reads, and nothing it shares
			# (PartForge.build_skin): it is read on another thread.
			var given: Dictionary = sources.duplicate()
			var built: Array = entry["built"]
			var forge: GDScript = _forge()
			if forge == null:
				problems.append(_with_why("%s (flexible): the code that builds it did not come" % sub.name))
				continue
			var build: Callable = func() -> void:
				built[0] = forge.build_skin(text, id, given, true, false)
			if OS.has_feature("web") and not OS.has_feature("threads"):
				build.call()
			else:
				# The pool's high side, as the carried parts are built
				# (_built_at_once): the app's own checks of the last model
				# keep its low side busy for seconds. The forge run once here
				# first, as there (WorkerTasks.first_here): the skins of a
				# file all start it at once, and the carried parts with them.
				WorkerTasks.first_here("the forge", Callable(forge, &"warm"))
				entry["task"] = WorkerTasks.add(build, true, "build a flexible part")
		begun.append(entry)
	return begun


## The skins [method begin_skins] began, waited for, added to the library and
## put in their sub-models: one piece a copy, where the GENERATED line is,
## and the skin's own references out of the sub-model (each was a part the
## library has not got). Returns the skins' ids.
static func end_skins(library: PartLibrary, model: LdrModel, begun: Array,
		problems: PackedStringArray) -> PackedStringArray:
	var made := PackedStringArray()
	for entry: Dictionary in begun:
		if int(entry["task"]) >= 0:
			WorkerTasks.collect(int(entry["task"]))
		var sub: LdrModel.SubModel = entry["sub"]
		var id: String = entry["id"]
		var text: String = entry["text"]
		var built: RefCounted = (entry["built"] as Array)[0]
		if built != null:
			var problem: String = _add_skin(library, built, text)
			if not problem.is_empty():
				problems.append("%s (flexible): %s" % [sub.name, problem])
				continue
		var key: String = entry["key"]
		_tables_lock.lock()
		skins[id] = key
		_tables_lock.unlock()
		_drawn_as(id, needs(text, entry["sources"]), (entry["sources"] as Dictionary).is_empty())
		var kept: Array[LdrModel.Placement] = []
		for placement: LdrModel.Placement in sub.placements:
			if _is_piece(library, model, _named(placement), entry["pieces"]):
				kept.append(placement)
		var at: Array = model.generated[key]
		var piece := LdrModel.Placement.new(id, 16, Transform3D.IDENTITY, int(at[1]))
		piece.line = int(at[0])
		kept.append(piece)
		sub.placements = kept
		made.append(id)
	return made


## [param model]'s flexible parts as the open puts them ([method end_skins]):
## in each sub-model LDCad generated a skin into, the skin the library has
## for its text in place of the drawing, its pieces kept. Nothing is built
## or added: a skin the library has not got for that text is left as
## drawing. A save reads its text back before it may go over anyone's
## file (SourceFile.gate): read without, 31037-1's rope read back as 50
## cylinders (keeptext4).
static func put_skins(library: PartLibrary, model: LdrModel) -> void:
	var pieces: Dictionary = {}
	for key: String in model.generated:
		var sub: LdrModel.SubModel = model.submodels.get(key)
		if sub == null:
			continue
		var body: String = str(model.section_texts.get(key, ""))
		var id: String = ""
		var seen: Array = _seen_skin(body)
		if not seen.is_empty():
			id = str(seen[0])
		elif library.parts.has(LdrModel.stem(key) + "-flex"):
			# With no skin of its name in the library there is none of its
			# text either (_skin_id), so its text is not read for nothing:
			# 8466-1's, never opened, held a set check's frame 0.9 s.
			var made_of: Dictionary = _skin_text(library, model, sub, body, pieces)
			if not made_of.is_empty():
				id = _skin_id(library, key, str(made_of["text"]))
		if id.is_empty() or not library.parts.has(id):
			continue
		var kept: Array[LdrModel.Placement] = []
		for placement: LdrModel.Placement in sub.placements:
			if _is_piece(library, model, _named(placement), pieces):
				kept.append(placement)
		var at: Array = model.generated[key]
		var piece := LdrModel.Placement.new(id, 16, Transform3D.IDENTITY, int(at[1]))
		piece.line = int(at[0])
		kept.append(piece)
		sub.placements = kept


## A skin built (PartForge.build_skin) put in the library as a part no bin
## shows; why not, or "".
static func _add_skin(library: PartLibrary, built: RefCounted, text: String) -> String:
	built = Later.script(&"PartForge").with_mesh(built)
	if not built.problem.is_empty():
		return built.problem
	var info: PartLibrary.PartInfo = info_for(built)
	info.category = SKIN_CATEGORY
	info.reachable = false
	info.keywords = PackedStringArray(["flexible", "ldcad"])
	library.add_custom(info, built.mesh, text)
	return ""


## The flexible parts' skins [param model] carries, built on workers while
## the frames go on, and put in the library: its open (take_from) then finds
## each built, and waits for none. 8466-1 carries 29: their build held a
## browser's frame for seconds, with the bar saying only "Opening". A skin
## that could not be built is left for the open, which builds it again and
## says why. Each skin's text is made from its sub-model on a worker too,
## where there are threads: made here, 8466-1's 29 were 0.95 s of a desktop's
## frame. That reads a version of the library (PartLibrary.begin_reading),
## and adds nothing to it; each skin is added here once it is built, waiting
## for no reader of the library.
static func warm_skins(library: PartLibrary, model: LdrModel) -> void:
	if not model.generated.is_empty():
		await _primitives_here()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var reading: PartLibrary = library.begin_reading()
	var begun: Array = await WorkerTasks.awaited(func() -> Variant:
		return begin_skins(reading, model, PackedStringArray()),
		"read a model's flexible parts", reading)
	for entry: Dictionary in begun:
		var task: int = int(entry["task"])
		if task < 0:
			continue
		while not WorkerThreadPool.is_task_completed(task):
			await tree.process_frame
		WorkerTasks.collect(task)
		var built: RefCounted = (entry["built"] as Array)[0]
		if built != null:
			_add_skin(library, built, str(entry["text"]))


## The part file a sub-model's skin is: its own lines without the parts and
## sub-models in it (its ends, its other skins), under a header that says it
## is a part. With the path's meta lines where nothing but the skin is in
## it, so a file written whole keeps the path LDCad can open again. {"text"}
## or {} when it draws nothing.
static func _skin_text(library: PartLibrary, model: LdrModel, sub: LdrModel.SubModel,
		body: String, pieces: Dictionary) -> Dictionary:
	var kept := PackedStringArray()
	var faces: int = 0
	var with_pieces: bool = false
	var author: String = model.author
	var licence: String = ""
	var first: bool = true
	# By each line's first character, split only where a reference is read:
	# 42058's hose is 15,760 lines, and reading every one a character at a
	# time (LdrModel._fields) took a second of every open.
	for raw: String in body.split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		var kind: String = line.left(1) if line.length() == 1 or line[1] == " " \
			or line[1] == "\t" else ""
		if kind == "0":
			var said: String = line.substr(1).strip_edges()
			var lower: String = said.to_lower()
			var title_line: bool = first and not said.begins_with("!") \
				and not said.begins_with("//") and not lower.begins_with("name:")
			first = false
			if lower.begins_with("author:"):
				author = said.substr(7).strip_edges()
				continue
			if said.begins_with("!LICENSE"):
				licence = line
				continue
			if title_line or lower.begins_with("name:") or said.begins_with("!LDRAW_ORG") \
					or said.begins_with("!CATEGORY"):
				continue
			kept.append(line)
			continue
		first = false
		if kind == "1":
			var words: PackedStringArray = line.replace("\t", " ").split(" ", false)
			if words.size() < 15:
				continue
			if _is_piece(library, model, LdrModel._key(LdrModel.reference_of(line)), pieces):
				with_pieces = true
				# An INVERTNEXT goes with the reference it stood before.
				if not kept.is_empty() and kept[kept.size() - 1].to_upper() \
						.replace("\t", " ").begins_with("0 BFC INVERTNEXT"):
					kept.remove_at(kept.size() - 1)
				continue
			faces += 1
		elif kind == "3" or kind == "4":
			faces += 1
		kept.append(line)
	if faces == 0:
		return {}
	if with_pieces:
		# The path is the whole flexible part's, its ends with it: not this.
		kept = PackedStringArray(Array(kept).filter(func(l: String) -> bool:
			return not l.begins_with("0 !LDCAD")))
	var title: String = sub.title if not sub.title.is_empty() else LdrModel.stem(sub.name)
	var head := PackedStringArray([
		"0 %s (flexible)" % title,
		"0 Name: %s-flex.dat" % LdrModel.stem(sub.name),
		"0 Author: %s" % (author if not author.is_empty() else "LDCad"),
		"0 !LDRAW_ORG Unofficial_Part"])
	if not licence.is_empty():
		head.append(licence)
	head.append(SKIN_MARK)
	return {"text": "\n".join(head + kept) + "\n"}


## The line a skin's part file says what it is by: opened again from a file
## a skin was written whole into, it is built as a skin, not voxelised.
const SKIN_MARK := "0 !CATEGORY Flexible"
const SKIN_CATEGORY := "Flexible"


## Whether a part's text is a flexible part's skin ([method _skin_text]).
static func is_skin_text(text: String) -> bool:
	return text.contains("\n" + SKIN_MARK + "\n")


## An id for a sub-model's skin no other part has, unless it is this very
## skin: its file name's stem and "-flex" ("hose-flex" for "hose.ldr").
static func _skin_id(library: PartLibrary, key: String, text: String) -> String:
	var base: String = LdrModel.stem(key) + "-flex"
	var id: String = base
	var n: int = 1
	while library.parts.has(id) and library.custom_source(id) != text:
		n += 1
		id = "%s-%d" % [base, n]
	return id


## Whether a reference in a flexible part's sub-model is a piece of its own
## rather than skin: another skin, a sub-model with a part in it, or a part
## (the library's, or one the file carries). [param key] is what it names, as
## LDraw compares names (LdrModel._key): a sub-model of the file of that name
## before a part of its number, as the open reads it (LdrModel._inline). A
## primitive, a donor section of nothing but drawing, or a file nobody has, is
## skin.
static func _is_piece(library: PartLibrary, model: LdrModel, key: String,
		pieces: Dictionary, depth: int = 0) -> bool:
	if pieces.has(key):
		return pieces[key]
	var piece: bool = false
	var number: String = LdrModel.stem(key)
	if model.generated.has(key) and model.submodels.has(key):
		piece = true
	elif model.submodels.has(key):
		if depth < 16:
			pieces[key] = false     # a section that refers to itself
			for placement: LdrModel.Placement in (model.submodels[key] as LdrModel.SubModel).placements:
				if _is_piece(library, model, _named(placement), pieces, depth + 1):
					piece = true
					break
	elif library.parts.has(number) or model.embedded_parts.has(number + ".dat"):
		piece = true
	pieces[key] = piece
	return piece


## What [param placement] names, as [method _is_piece] takes it: its line's
## reference, or for one the open put in (a skin) its part's file name.
static func _named(placement: LdrModel.Placement) -> String:
	return placement.reference if not placement.reference.is_empty() \
		else LdrModel._key(placement.part_id + ".dat")


## The parts [param texts] holds (file name -> LDraw text), drawn from
## [param others] as [method add] has them, built all at once on the
## engine's worker threads as [method add] would build each, their meshes
## made here: file name -> RefCounted. Built one after another they
## were most of opening a file that carries parts (42082-1: 1.8 s of 4.3),
## and of starting the app after opening one ([method load_all]). A print is
## left out (PartPrints builds it with the library), and so is everything on
## a build without threads.
static func _built_at_once(texts: Dictionary, others: Dictionary) -> Dictionary:
	var going: Array = _build_begun(texts, others)
	if going.is_empty():
		return {}
	WorkerTasks.collect_group(int(going[0]))
	return _build_ended(going)


## The builds [method _build_begun] set going ([method _built_at_once]'s),
## waited for a frame at a time.
static func _built_by(going: Array) -> Dictionary:
	if going.is_empty():
		return {}
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_group_task_completed(int(going[0])):
		await tree.process_frame
	WorkerTasks.collect_group(int(going[0]))
	return _build_ended(going)


## The builds of [method _built_at_once] set going: [its group task, the
## file names, what each made]; [] for none.
static func _build_begun(texts: Dictionary, others: Dictionary) -> Array:
	if texts.size() < 2 or (OS.has_feature("web") and not OS.has_feature("threads")) \
			or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return []
	var sources: Dictionary = {}
	for name: String in others:
		if not others[name] is PackedByteArray:
			sources[name] = others[name]
	var plain: PackedStringArray = PackedStringArray()
	for file_name: String in texts:
		if not PartPrints.has_pictures(texts[file_name]):
			plain.append(file_name)
	if plain.size() < 2:
		return []
	var made: Array = []
	made.resize(plain.size())
	var writing := Mutex.new()
	# The forge run once here first: every worker starting it at once, the
	# first time it ran, crashed the app (WorkerTasks.first_here). None come:
	# each is built here and said not to build (add).
	var forge: GDScript = _forge()
	if forge == null:
		return []
	WorkerTasks.first_here("the forge", Callable(forge, &"warm"))
	var task: int = WorkerTasks.add_group(func(n: int) -> void:
		var result: RefCounted = forge.build(texts[plain[n]],
			plain[n].get_basename(), sources, true, null, false)
		writing.lock()
		made[n] = result
		writing.unlock(),
		plain.size(), -1, true, "carried parts")
	return [task, plain, made]


## What the builds [method _build_begun] set going made, their meshes made
## here: file name -> RefCounted.
static func _build_ended(going: Array) -> Dictionary:
	var plain: PackedStringArray = going[1]
	var made: Array = going[2]
	var out: Dictionary = {}
	for n: int in plain.size():
		out[plain[n]] = Later.script(&"PartForge").with_mesh(made[n])
	return out


## The subparts and primitives a part a model file carried is drawn from,
## that the file carried with it: part id -> {name as the part refers to
## it -> its text}. Written back with the part (sources_for), or a file
## saved here carried 3315's parts without what they are drawn from, and
## they were gone when it was opened again (docs/CADTASK.md, 2026-10-16).
static var drawn_from: Dictionary = {}


## The files of [param carried] (LdrModel.embedded_sources) that [param
## text] refers to, and those they refer to, by the name as referred to.
static func needs(text: String, carried: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	# Nothing to find, so nothing read: a skin built earlier this session is
	# asked with none, and 8466-1's 29 were 0.2 s of its open read for it.
	if carried.is_empty():
		return out
	var todo: Array = [text]
	while not todo.is_empty():
		for raw: String in str(todo.pop_back()).split("\n"):
			var line: String = raw.strip_edges()
			# Only a reference names a file: the rest unread (a skin's
			# polygons are thousands of lines).
			if not line.begins_with("1 ") and not line.begins_with("1\t"):
				continue
			var words: PackedStringArray = LdrModel._fields(line)
			if words.size() < 15 or words[0] != "1":
				continue
			var named: String = LdrModel.reference_of(line)
			var key: String = LdrModel._key(named)
			if out.has(named):
				continue
			var found: Variant = carried.get(key, carried.get(key.get_file(), null))
			if found == null:
				continue
			out[named] = str(found)
			todo.append(str(found))
	return out


## The sources of the custom parts among [param part_ids], by file name,
## for writing into a model file: each part's text, and each print's
## pictures as PNG bytes.
static func sources_for(library: PartLibrary, part_ids: Array) -> Dictionary:
	var out: Dictionary = {}
	for part_id: Variant in part_ids:
		var text: String = library.custom_source(str(part_id))
		if not text.is_empty():
			out[str(part_id) + ".dat"] = text
			_tables_lock.lock()
			var needed: Dictionary = drawn_from.get(str(part_id), {})
			_tables_lock.unlock()
			for named: String in needed:
				out[named] = needed[named]
			# And a print's pictures, which go in as !DATA sections.
			var mesh: Lbm.PartMesh = library.mesh_for(str(part_id))
			if mesh != null:
				for name: String in mesh.print_files:
					out[name] = mesh.print_files[name]
	return out
