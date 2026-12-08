## The roof pattern (roofbuild2, Roofs): a small gabled house said with
## {"pattern": "roof"}, asked of check_design and built by submit_design over
## MCP as a session asks them (CommandSocket), then saved.
##
##   godot --headless --path . --script src/dev/roofpattern_probe.gd [-- --roof-file=FILE]
##
## Owner, 12-07: the AI-built sets' roofs "don't physically work nor sit flat".
## Said by hand, every half stopped short of the ridge or rested on nothing.
## This asks:
## - check_design passes the house, its roof said back (halves' lengths, the
##   pitch it was laid at, the lap at the ridge), with no roof ridge, roof
##   resting, overlap or floating fault;
## - the halves lap within 2 LDU at the ridge, laid at a pitch near the one
##   asked, and the same along x as along z;
## - its gables are filled (roofdesign): every step topped with a cheese slope
##   or a tile up to the roof, no gable stud left open under it;
## - a saddle for a cupola is laid on the cap and checks clean; an opening
##   nothing rises through is refused as a "roof hole", said where, and the
##   same with a chimney standing in it passes;
## - a span the pattern cannot lay is refused with what it takes;
## - submit_design builds it, every part; --roof-file= saves it there, for
##   roof_audit --gate and the Share panel's Tested.
extends SceneTree

const CHAT := "probe-roofpattern"
const WATCHDOG := 1200.0
var _main: Node
var _socket: CommandSocket
var _world: BrickWorld
var _assistant: Assistant
var _next: int = 0
var _fails: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("roofpattern_probe: not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	Account.where = "user://probe_roofpattern_session.json"
	Account._clear()
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null and _main.get("_bar") != null:
			break
	for _n: int in 30:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	(_main.get("_store") as ModelStore).keeps = false
	_assistant = _main.get("_assistant")
	_socket = CommandSocket.new()
	_socket.assistant = _assistant
	_socket.app = _main
	_main.add_child(_socket)
	var account: Account = _main.get("_account")
	while account.state == Account.State.CHECKING:
		await account.changed
	await process_frame
	# The model the app opened with is not the house's: check_design asks a
	# design against what is on the baseplate.
	await _say("clear_model", {})

	print("\n1. a house 8 studs across and 10 long under a 45 degree roof, ridge along z")
	var checked: String = await _say("check_design", _house(false, 8, 10, 45.0))
	print(_short(checked))
	_ok(not _faulted(checked), "check_design passes it: no roof ridge, roof resting, overlap or floating", checked)
	var laid: Dictionary = _laid(_house(false, 8, 10, 45.0))
	_ok(not laid.is_empty() and absf(float(laid["pitch"]) - 45.0) <= 6.0,
		"laid at %s degrees, near the 45 asked" % str(laid.get("pitch", "?")), str(laid))
	_ok(checked.contains("lapping") and checked.contains("degrees (asked 45)"),
		"its roof is said back: the halves' lengths, the pitch laid at, the lap", checked)

	# Gable fill (roofdesign): every gable step topped with a slope or a tile
	# up to the roof, no stud of the gable left open under it.
	var capped: int = 0
	var bare: int = 0
	for brick: Dictionary in laid.get("bricks", []):
		if brick.has("section"):
			continue
		if str(brick["part"]) in [Roofs.CHEESE, Roofs.CAP_TILE]:
			capped += 1
	var columns: int = 2 * (8 - 2)
	bare = columns - capped
	_ok(capped >= columns - 4 and checked.contains("topped with a slope"),
		"the gables filled: %d of %d steps topped with a slope or a tile (%d bare, under the eave hinges)" % [
			capped, columns, bare], str(laid.get("bricks", []).slice(0, 4)))

	print("\n1b. a saddle for a cupola on the ridge, and a chimney through an opening")
	var saddled: Dictionary = _house(false, 8, 10, 45.0)
	((saddled["patterns"] as Array)[0] as Dictionary)["saddle"] = {"at": 4}
	var with_saddle: String = await _say("check_design", saddled)
	print(_short(with_saddle))
	_ok(not _faulted(with_saddle) and with_saddle.contains("section 'roof saddle'"),
		"a saddle is laid on the cap and checks clean", with_saddle)
	var holed: Dictionary = _house(false, 8, 10, 45.0)
	((holed["patterns"] as Array)[0] as Dictionary)["openings"] = [{"x": 2, "z": 4, "w": 2, "d": 2}]
	var open: String = await _say("check_design", holed)
	_ok(open.contains("roof hole") and open.contains("x 2, z 4"),
		"an opening nothing rises through is refused as a hole, said where", open)
	# The chimney: 2 x 2 bricks from the floor up past the roof.
	for k: int in 10:
		(holed["bricks"] as Array).append({"part": "3003", "color": 71, "x": 2, "y": 1 + 3 * k, "z": 4, "rot": 0})
	var chimney: String = await _say("check_design", holed)
	print(_short(chimney))
	_ok(not chimney.contains("roof hole") and not _faulted(chimney),
		"with a chimney standing in it, the opening is not refused as a hole (how close the hole fits it is 1d's)",
		chimney)

	# The chalet's chimney (designtested): a 2 x 2 column through a snow roof at
	# 45 degrees stood in a slot five studs up the slope, cut through the whole
	# roof at once. Cut layer by layer it is the column's footprint on the slope
	# and a plate, its collar flush with the blanket, and a hole leaving more than
	# half a stud of sky round the column is refused, said with where it fits.
	print("\n1d. the chalet's chimney: a 2 x 2 column through a snow roof at 45 degrees")
	var chalet: Dictionary = _house(false, 14, 10, 45.0)
	var chalet_roof: Dictionary = (chalet["patterns"] as Array)[0]
	chalet_roof["snow"] = 15
	chalet_roof["trim"] = 70
	chalet_roof["gable_overhang"] = 2
	chalet_roof["openings"] = [{"x": 10, "z": 4, "w": 2, "d": 2}]
	var cut: Dictionary = _laid(chalet)
	var cut_said: String = str(cut.get("said", ""))
	var left_out := RegEx.create_from_string("(\\d+) studs of roof left out")
	var found_out: RegExMatch = left_out.search(cut_said)
	var studs_out: int = int(found_out.get_string(1)) if found_out != null else -1
	# 2 studs along the ridge; up the slope 40 / cos 45 + 8 tan 45 = 64.6 LDU,
	# 4 studs, 5 where it falls across a stud's edge: never the 5 or 6 of before.
	_ok(studs_out > 0 and studs_out <= 10, "the hole is cut to the column and a plate: %d studs of roof left out "
		% studs_out + "(2 x 5 or 2 x 6 cut through the whole roof)", cut_said)
	var opening_box: Dictionary = (cut.get("openings", [{}]) as Array)[0]
	print("     opening: %s" % str(opening_box))
	var collars: int = 0
	for brick: Dictionary in cut.get("bricks", []):
		if int(brick.get("color", -1)) == 70 and int(brick.get("y", 0)) == 2:
			collars += 1
	_ok(collars > 0, "its collar is flush with the snow: %d trim tiles on a plate, at the blanket's height"
		% collars, str(cut.get("bricks", []).slice(0, 6)))
	for k: int in 13:
		(chalet["bricks"] as Array).append({"part": "3003", "color": 71, "x": 10, "y": 1 + 3 * k, "z": 4, "rot": 0})
	var chalet_said: String = await _say("check_design", chalet)
	print(_short(chalet_said))
	var air: float = float(opening_box.get("air", 0.0))
	var fits: Array = opening_box.get("fits", [])
	if air > Roofs.AIR:
		_ok(chalet_said.contains("roof gap") and not fits.is_empty()
				and chalet_said.contains("x %d" % int(fits[0] if not fits.is_empty() else -99)),
			"a hole leaving %s LDU of sky round its chimney is refused as a roof gap, said with where it fits (x %s)"
				% [str(air), str(fits)], chalet_said)
		# Moved where it fits, the chimney passes.
		var moved: int = int(fits[0]) if not fits.is_empty() else 10
		((chalet_roof["openings"] as Array)[0] as Dictionary)["x"] = moved
		for brick: Dictionary in chalet["bricks"]:
			if str(brick.get("part", "")) == "3003" and int(brick.get("color", -1)) == 71:
				brick["x"] = moved
		var refit: String = await _say("check_design", chalet)
		print(_short(refit))
		_ok(not refit.contains("roof gap") and not refit.contains("roof hole") and not _faulted(refit),
			"the chimney stood at x %d, where the pattern said it fits, passes" % moved, refit)
	else:
		_ok(not chalet_said.contains("roof gap") and not _faulted(chalet_said),
			"the chimney fits its hole within half a stud (%s LDU) and passes" % str(air), chalet_said)

	# A snow roof at a shallow pitch (roofdesign's chalet: refused four times as
	# "roof ridge", 6.8 LDU, though laid closed): its lapping half's underside is
	# among its top parts however thick the blanket.
	print("\n1c. a snow roof 14 across at 30 degrees, trimmed, its gables overhung 2")
	var snowy: Dictionary = _house(false, 14, 10, 30.0)
	var snow_roof: Dictionary = (snowy["patterns"] as Array)[0]
	snow_roof["snow"] = 15
	snow_roof["trim"] = 70
	snow_roof["gable_overhang"] = 2
	var snowed: String = await _say("check_design", snowy)
	print(_short(snowed))
	_ok(not _faulted(snowed), "check_design passes a snow roof laid closed at a shallow pitch", snowed)
	# An option sent as false is not said: snow false lays no blanket, never a black one.
	var unsaid: Dictionary = _house(false, 8, 10, 45.0)
	((unsaid["patterns"] as Array)[0] as Dictionary)["snow"] = false
	((unsaid["patterns"] as Array)[0] as Dictionary)["trim"] = false
	((unsaid["patterns"] as Array)[0] as Dictionary)["saddle"] = false
	var plain: Dictionary = _laid(unsaid)
	var black: int = (plain.get("bricks", []) as Array).filter(func(b: Dictionary) -> bool:
		return int(b["color"]) == 0 or str(b["part"]) == Roofs.LIP_WIDE).size()
	_ok(not plain.is_empty() and black == 0 and (plain["bricks"] as Array).size() == (laid["bricks"] as Array).size(),
		"snow, trim and saddle sent as false lay the plain roof (%d parts, %d black or blanket)" % [
			(plain.get("bricks", []) as Array).size(), black], "")

	print("\n2. the same along x, 6 across, at 35 degrees")
	var along_x: String = await _say("check_design", _house(true, 6, 8, 35.0))
	print(_short(along_x))
	_ok(not _faulted(along_x), "check_design passes the roof along x", along_x)

	print("\n3. a span too narrow for two halves")
	var narrow: Dictionary = _house(false, 8, 10, 45.0)
	((narrow["patterns"] as Array)[0] as Dictionary)["span"] = 2
	var refused: String = await _say("check_design", narrow)
	_ok(refused.contains("span is the studs across"), "a span of 2 is refused with what span is", refused)

	print("\n4. submit_design builds it")
	var built: String = await _say("submit_design", _house(false, 8, 10, 45.0))
	print(_short(built))
	var wanted: int = _count(_house(false, 8, 10, 45.0))
	_ok(_world.brick_count() >= wanted and wanted > 100,
		"built: %d parts (%d said and laid)" % [_world.brick_count(), wanted], built)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--roof-file="):
			var path: String = arg.trim_prefix("--roof-file=")
			_ok(bool(_main.call("save_model", path)), "saved to %s" % path, "")

	print("\n%s: %d failure%s" % ["PASS" if _fails == 0 else "FAIL", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


## A house [param span] studs across and [param eaves] long, walls four
## bricks high on two plates, under the roof pattern; along x the house is
## turned: its eave walls along x, its gables at x 0 and x eaves - 1.
static func _house(along_x: bool, span: int, eaves: int, pitch: float) -> Dictionary:
	var bricks: Array = []
	# The floor: 2 x N plates side by side across the span, each the eaves long.
	for n: int in range(0, span, 2):
		var at: Dictionary = {"x": n, "z": 0} if not along_x else {"x": 0, "z": n}
		bricks.append_array(_run_of(PLATES_2, eaves, at, not along_x, 0, 72))
	# Walls: four courses of bricks, a running bond at the corners.
	for k: int in 4:
		var y: int = 1 + 3 * k
		var odd: bool = k % 2 == 1
		# The walls along the footprint's x side and its z side.
		var x_len: int = eaves if along_x else span
		var z_len: int = span if along_x else eaves
		for z: int in [0, z_len - 1]:
			var start: int = 1 if odd else 0
			bricks.append_array(_run_of(BRICKS, x_len - (2 if odd else 0), {"x": start, "z": z}, false, y, 15))
		for x: int in [0, x_len - 1]:
			var start: int = 0 if odd else 1
			bricks.append_array(_run_of(BRICKS, z_len - (0 if odd else 2), {"x": x, "z": start}, true, y, 15))
	var roof: Dictionary = {"pattern": "roof", "at": {"x": 0, "y": 13, "z": 0}, "span": span,
		"eaves": eaves, "pitch": pitch, "overhang": 1, "color": 320, "cap": 308, "gable_color": 15,
		"hinge_color": 72}
	if along_x:
		roof["ridge"] = "x"
	return {"name": "roofpattern house", "floor": "none", "bricks": bricks, "patterns": [roof]}


const BRICKS: Dictionary = {1: "3005", 2: "3004", 3: "3622", 4: "3010", 6: "3009", 8: "3008"}
const PLATES_2: Dictionary = {2: "3022", 3: "3021", 4: "3020", 6: "3795", 8: "3034", 10: "3832", 12: "2445"}


## A run [param length] long of the longest parts in [param parts], from [param at],
## along z when [param on_z], at [param y] plates.
static func _run_of(parts: Dictionary, length: int, at: Dictionary, on_z: bool, y: int, color: int) -> Array:
	var out: Array = []
	var sizes: Array = parts.keys()
	sizes.sort()
	sizes.reverse()
	var left: int = length
	var s: int = 0
	while left > 0:
		var took: bool = false
		for size: int in sizes:
			if size <= left:
				out.append({"part": parts[size], "color": color, "x": int(at["x"]) + (0 if on_z else s),
					"y": y, "z": int(at["z"]) + (s if on_z else 0), "rot": 1 if on_z else 0})
				s += size
				left -= size
				took = true
				break
		if not took:
			break
	return out


## What the roof pattern lays for [param design], as Roofs says it: its pitch.
func _laid(design: Dictionary) -> Dictionary:
	var trouble: Array = []
	var raw: Dictionary = (design["patterns"] as Array)[0]
	var laid: Dictionary = Roofs.lay(raw, _assistant._fitted_hinge, trouble, "roof")
	if laid.is_empty():
		print("     not laid: %s" % "; ".join(trouble))
	return laid


## How many parts [param design] comes to once its roof is laid, hinges in.
func _count(design: Dictionary) -> int:
	var laid: Dictionary = _laid(design)
	if laid.is_empty():
		return 0
	return (design["bricks"] as Array).size() + (laid["bricks"] as Array).size() + 2 * (laid["sections"] as Array).size()


static func _faulted(said: String) -> bool:
	for word: String in ["roof ridge", "roof resting", "roof hole", "roof break", "overlap", "floating",
			"not laid", "Refused", "refused"]:
		if said.contains(word):
			return true
	return false


static func _short(said: String) -> String:
	return "     " + said.strip_edges().left(1600).replace("\n", "\n     ")


func _ok(ok: bool, what: String, detail: String) -> void:
	print("  %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
		print("     " + detail.strip_edges().left(1200).replace("\n", "\n     "))


func _say(tool: String, arguments: Dictionary) -> String:
	var said: String = await _one(tool, arguments)
	var job := RegEx.create_from_string("^Started job (\\d+)")
	var found: RegExMatch = job.search(said)
	var polls: int = 0
	while found != null and polls < 240:
		said = await _one("job", {"id": int(found.get_string(1))})
		polls += 1
		if not said.contains("is still going"):
			break
	return said


func _one(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments,
			"_meta": {CommandSocket.CHAT_KEY: {"chat": CHAT}}}})
	var text := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		if str((block as Dictionary).get("type", "")) == "text":
			text.append(str((block as Dictionary).get("text", "")))
	return "\n".join(text)
