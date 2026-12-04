extends RefCounted
## Every lift's ask of the copies (Assemblies.locked_in_copies) answered by
## the app's and by pre261's beside it (src/dev/lift_same_old.gd), and each
## pair of answers compared (reds376: 04bac5909 must answer as pre261 did).
## The old one is asked cold every time (its index, its copies and its paths
## read afresh from the model as it is), so it is the answer the model
## gives, and an app index or copies' read left stale by an edit, an undo, a
## paste or an open shows as a difference. A probe takes it up with
## LIFTSAME=1 (from_env), which puts it in the builder's copies_lock, so each
## lift a probe makes is asked of both; report() prints the count.

const Old := preload("res://src/dev/lift_same_old.gd")

var real: Assemblies
var old: Assemblies
var asked: int = 0
var with_lock: int = 0
var refused: int = 0
var in_pass: int = 0
var differ: int = 0
var cases: Array = []
var new_us: int = 0
var new_most: int = 0
var old_us: int = 0
var old_most: int = 0
var label: String = ""
## Kind (a case's words before ":") -> [asked, differing, refused, app most us,
## pre261 cold most us, pre261 warm most us, app us in all, pre261 cold us in
## all, pre261 warm us in all].
var kinds: Dictionary = {}
## Put before "a lift" in the kind of a lift the builder asks.
var at: String = ""


## The comparer for [param main] (main.tscn's root) when LIFTSAME=1 ([method
## over]); null otherwise, the app's ask left alone.
static func from_env(main: Node, name: String = "") -> RefCounted:
	if OS.get_environment("LIFTSAME") != "1":
		return null
	return over(main, name)


## The comparer for [param main], put in its builder's copies_lock, so each
## lift the builder asks is asked of both.
static func over(main: Node, name: String = "") -> RefCounted:
	var same: RefCounted = load("res://src/dev/lift_same.gd").new()
	same.label = name
	same.real = (main.get("_shell") as Object).get("assemblies")
	var builder: Builder = main.get("_builder")
	builder.copies_lock = same.ask
	return same


## The app's answer, as the builder asks it at a lift, compared with the old.
func ask(ids: Array) -> String:
	var said: String = app(ids)
	compare(ids, said, took, at + "a lift")
	return said


## The app's ask of [param ids], its time left in [member took] and what it
## read in [member read] (Assemblies.ask_read), with the part covers and
## meshes it was the first to need: the builder's and the library's caches
## are shared with the old one asked after it, so a first look the app pays
## for the old one finds kept.
func app(ids: Array) -> String:
	var covers: int = _covers()
	var meshes: int = _meshes()
	var mirrors: int = Mirror._found.size()
	var began: int = Time.get_ticks_usec()
	var said: String = real.locked_in_copies(ids)
	took = Time.get_ticks_usec() - began
	read = real.ask_read.duplicate()
	read["covers made"] = _covers() - covers
	read["meshes read"] = _meshes() - meshes
	# Shapes whose mirror image was weighed for the first time (Mirror._found,
	# static): best_match lays a copy mirrored where it does not lie exactly
	# as it is, as one a paint left in another colour does not.
	read["mirrors weighed"] = Mirror._found.size() - mirrors
	return said


var took: int = 0
var read: Dictionary = {}
## The app's slowest ask: its words, us, [member read] and pre261's cold us.
var slowest: Array = ["", 0, {}, 0]
## Asks that weighed a mirror image first, and the rest: [asks, app us in all,
## app most, pre261 cold us in all, pre261 cold most, shapes weighed].
var first_looks: Array = [0, 0, 0, 0, 0, 0]
var no_looks: Array = [0, 0, 0, 0, 0, 0]


func _covers() -> int:
	return (real.builder.get("_turned_cache") as Dictionary).size() \
		+ (real.builder.get("_stretched_cache") as Dictionary).size()


func _meshes() -> int:
	var library: PartLibrary = real.library
	var live: Variant = library.get("_live")
	if live != null:
		library = live
	return (library.get("_mesh_cache") as Dictionary).size()


## The old answer to [param ids], asked cold, beside [param said] (the
## app's, which took [param took] us): true where they are the same.
func compare(ids: Array, said: String, took: int, what: String) -> bool:
	# A new one each time: nothing kept from an ask before.
	old = Old.new()
	old.world = real.world
	old.builder = real.builder
	old.library = real.library
	old.scenery = real.scenery
	old.lift = real.lift
	old.entered = real.entered
	var began: int = Time.get_ticks_usec()
	var was: String = old.locked_in_copies(ids)
	var old_took: int = Time.get_ticks_usec() - began
	# Asked again warm, as pre261 answered a second ask on the same model.
	began = Time.get_ticks_usec()
	var again: String = old.locked_in_copies(ids)
	var old_warm: int = Time.get_ticks_usec() - began
	var kind: String = what.get_slice(":", 0)
	var row: Array = kinds.get(kind, [0, 0, 0, 0, 0, 0, 0, 0, 0])
	row[0] += 1
	row[1] += 0 if was == said and again == said else 1
	row[2] += 0 if was.is_empty() else 1
	row[3] = maxi(row[3], took)
	row[4] = maxi(row[4], old_took)
	row[5] = maxi(row[5], old_warm)
	row[6] += took
	row[7] += old_took
	row[8] += old_warm
	kinds[kind] = row
	if again != was:
		said = "%s [pre261 warm said \"%s\"]" % [said, again]
	asked += 1
	if not real.builder.locked.is_empty():
		with_lock += 1
	if not was.is_empty():
		refused += 1
	if real._passing > 0:
		in_pass += 1
	if took > int(slowest[1]):
		slowest = ["%s (%d parts)" % [what, ids.size()], took, read.duplicate(), old_took]
	if not read.is_empty():
		var looks: Array = first_looks if int(read["mirrors weighed"]) > 0 else no_looks
		looks[0] += 1
		looks[1] += took
		looks[2] = maxi(looks[2], took)
		looks[3] += old_took
		looks[4] = maxi(looks[4], old_took)
		looks[5] += int(read["mirrors weighed"])
	read = {}
	new_us += took
	new_most = maxi(new_most, took)
	old_us += old_took
	old_most = maxi(old_most, old_took)
	if was == said:
		return true
	differ += 1
	if cases.size() < 10:
		cases.append("%s (%d parts): app \"%s\", pre261 \"%s\"" % [what, ids.size(), said, was])
	return false


## The count printed; the number of differing answers returned, which a
## probe adds to its failures.
func report() -> int:
	print("\nLIFTSAME %s: %d lifts asked (%d with a lock, %d refused, %d inside a pass), %d answered otherwise than pre261"
		% [label, asked, with_lock, refused, in_pass, differ])
	print("LIFTSAME %s: ms app %.1f in all (most %.2f), pre261 cold %.1f in all (most %.2f)"
		% [label, new_us / 1000.0, new_most / 1000.0, old_us / 1000.0, old_most / 1000.0])
	print("LIFTSAME   %-40s %5s %7s %6s  %-23s %-23s %-23s" % ["kind", "asked", "refused",
		"differ", "app ms mean/most", "pre261 cold mean/most", "pre261 warm mean/most"])
	for kind: String in kinds:
		var row: Array = kinds[kind]
		var count: float = maxf(float(row[0]), 1.0) * 1000.0
		print("LIFTSAME   %-40s %5d %7d %6d  %8.2f / %-12.2f %8.2f / %-12.2f %8.2f / %-12.2f"
			% [kind, row[0], row[2], row[1], row[6] / count, row[3] / 1000.0,
			row[7] / count, row[4] / 1000.0, row[8] / count, row[5] / 1000.0])
	print("LIFTSAME %s: the app's slowest ask, %.2f ms (pre261 cold after it %.2f): %s; read %s"
		% [label, int(slowest[1]) / 1000.0, int(slowest[3]) / 1000.0, slowest[0], slowest[2]])
	for row: Array in [["weighed a mirror image first", first_looks], ["weighed none", no_looks]]:
		var looks: Array = row[1]
		var count: float = maxf(float(looks[0]), 1.0) * 1000.0
		print("LIFTSAME %s: %d asks %s (%d shapes): app ms mean %.2f, most %.2f; pre261 cold after each mean %.2f, most %.2f"
			% [label, looks[0], row[0], looks[5], looks[1] / count, looks[2] / 1000.0,
			looks[3] / count, looks[4] / 1000.0])
	for line: String in cases:
		print("LIFTSAME differs: " + line)
	return differ
