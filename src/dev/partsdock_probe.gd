## The parts browser (PartsDock, partsdock 12-06), as a builder meets it.
##
##   godot --path . --resolution 1280x720 --script src/dev/partsdock_probe.gd -- --pictures=DIR --place
##   godot --headless --path . --script src/dev/partsdock_probe.gd -- --search
##   PROBE_SIZE=1920x1080 tools/probe.sh partsdock_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh partsdock_probe --pictures=DIR --phone
##
## --search (headless, the catalogue alone): the dock in a 320-unit column,
## and
## - thirty queries a builder types, each timed from the key to its tiles
##   bound in the grid (the search on a worker, the window drawing
##   meanwhile): the p95 under 50 ms (SEARCH_MS), three times that at a load
##   past the box's cores (ProbeTime.slack);
## - twenty builder queries, each with the part meant in the first row of
##   tiles (as many as a row holds at that width, three);
## - a colour named ("red 2x4") draws the tiles in Red and keeps the query's
##   part; a part's prints fold under it, and open.
##
## In a window (the app's main scene, the first visit's car, Full): the dock
## mounted where today's parts column is, and
## - --pictures=DIR (not --out, the app's export): today's panel and the dock
##   beside it, dark and light, tiles and a list, a search, a part's versions
##   open; --phone mounts it as the Parts sheet, laid out for a finger;
## - scrolling the grid through 60 rows with its pictures coming: each
##   step's own work and the frames, p95 under 16.7 ms;
## - --place: 3001 dragged from today's bin into the model and from the dock
##   to the same point, and clicked then clicked at that point, each undone
##   after: what Save writes is the same, byte for byte; then a part taken by
##   a click on its tile first in PartShelf.recent(), and the Recent chip
##   clicked listing it first (handbuild_probe's, re-homed in reds19); then
##   (handbuild's, re-homed in reds20) Next step by hand: two parts taken by
##   their tile and E a step, two more and E the next, Ctrl+Z and
##   Ctrl+Shift+Z, E with nothing since making no empty step; the tile
##   clicked last keeping no keys, B on the steps just made, Right and Left
##   stepping it.
extends SceneTree

## [what is typed, the parts any one of which is meant]: a builder's words,
## sizes, numbers, nicknames, misspellings (search_rank_probe's sets, the
## parts read off the catalogue by hand there).
const MEANT: Array = [
	["2x4", ["3001"]], ["1x2", ["3004"]], ["2x2", ["3003"]], ["1x2 plate", ["3023b"]],
	["tile 2x2", ["3068b"]], ["slope 45 2x2", ["3039"]], ["technic beam 5", ["32316"]],
	["technic beam 7", ["32524"]], ["cheese slope", ["54200"]], ["jumper", ["15573", "3794b"]],
	["headlight", ["4070"]], ["round 1x1", ["6141", "3062b", "98138"]], ["quarter tile", ["25269"]],
	["half pin", ["4274"]], ["door frame", ["60596"]], ["axle 4", ["3705"]], ["grille tile", ["2412b"]],
	["3001", ["3001"]], ["brik 2x4", ["3001"]], ["liftarm 5", ["32316"]],
]
## Thirty queries timed, as typed: a letter, a word, a number, a size.
const TIMED: Array[String] = ["b", "br", "bri", "brick", "brick 2", "brick 2x", "brick 2x4", "s", "sl",
	"slope", "slope 45", "p", "plate 1x2", "t", "tile", "technic", "technic pin", "3", "30", "300", "3001",
	"2x4", "1x1 round", "hinge", "door frame", "wheel", "red 2x4", "minifig head", "window", "arch 1x4"]
const SEARCH_MS := 50.0
const FRAME_MS := 16.7

var _failures: int = 0
var _main: Node
var _out: String = "user://partsdock"
var _phone: bool = false
var _tag: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	if args.has("--search"):
		await _search()
	else:
		await _window(args.has("--place"))
	print("")
	if _failures == 0:
		print("partsdock probe: the parts browser finds, shows and places as meant")
	else:
		print("partsdock probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


# ---------------------------------------------------------------- search

func _search() -> void:
	var library := PartLibrary.new()
	if not library.load_catalogue():
		_check("the catalogue loads", false)
		return
	PartShelf.clear()
	var dock := PartsDock.new()
	dock.library = library
	root.add_child(dock)
	dock.position = Vector2.ZERO
	dock.size = Vector2(320, 900)
	await _frames(3)
	dock.size = Vector2(320, 900)
	var frames: int = 0
	while not library.search_ready() and frames < 1200:
		await process_frame
		frames += 1
	var quick: int = 0
	while dock._quick == null and quick < 1200:
		await process_frame
		quick += 1
	print("partsdock: %d parts, the index ready after %d frames, the quick one %d after; %d tiles a row at 320 units"
		% [library.parts.size(), frames, quick, dock.across()])
	_check("the grid shows parts with nothing typed (%d)" % dock.listed_count(), dock.listed_count() > 1000)
	# The first search of a run is the engine's to warm (WorkerTasks.first_here).
	await _ask(dock, "macaroni")

	print("")
	print("  answering as it is typed")
	var times: Array[float] = []
	var wholes: Array[float] = []
	var spans: Array = []
	var said := PackedStringArray()
	for query: String in TIMED:
		var span := ProbeTime.Span.new()
		var whole: float = await _ask(dock, query)
		span.end()
		spans.append(span)
		times.append(dock.first_ms)
		wholes.append(whole)
		said.append("%s %.0f/%.0f" % [query, dock.first_ms, whole])
	print("    each, first results / the whole list, ms: %s" % ", ".join(said))
	var sorted: Array[float] = times.duplicate()
	sorted.sort()
	var whole_sorted: Array[float] = wholes.duplicate()
	whole_sorted.sort()
	var p95: float = sorted[mini(sorted.size() - 1, ceili(sorted.size() * 0.95) - 1)]
	var whole95: float = whole_sorted[mini(whole_sorted.size() - 1, ceili(whole_sorted.size() * 0.95) - 1)]
	var median: float = sorted[sorted.size() / 2]
	var slack: float = ProbeTime.slack(ProbeTime.busiest(spans))
	var slowest: int = times.find(sorted[sorted.size() - 1])
	print("    %d queries over %d parts: first results median %.1f ms, p95 %.1f ms, slowest %.1f ms (\"%s\"); the whole list p95 %.1f ms; load %.0f of %d cores"
		% [times.size(), library.parts.size(), median, p95, sorted[sorted.size() - 1], TIMED[slowest],
			whole95, ProbeTime.busiest(spans), ProbeTime.cores()])
	if p95 >= SEARCH_MS:
		print("    --    over the %d ms meant on a quiet desktop" % roundi(SEARCH_MS))
	_check("search to first results p95 %.1f ms, under %d ms%s" % [p95, roundi(SEARCH_MS * slack),
		"" if slack == 1.0 else " (the box past its cores: x3)"], p95 < SEARCH_MS * slack)

	print("")
	print("  the part meant, in the first row (%d tiles)" % dock.across())
	var hits: int = 0
	for row: Array in MEANT:
		await _ask(dock, str(row[0]))
		var first: PackedStringArray = dock.first_found(dock.across())
		var hit: bool = false
		for id: String in first:
			if (row[1] as Array).has(id):
				hit = true
		if hit:
			hits += 1
		print("    %s  \"%s\": %s" % ["ok  " if hit else "MISS", row[0], ", ".join(first)])
	_check("%d of %d builder queries find the part meant in the first row" % [hits, MEANT.size()],
		hits == MEANT.size())

	print("")
	print("  colour named, versions folded")
	await _ask(dock, "red 2x4")
	_check("\"red 2x4\" draws in Red (%d) and lists 3001 first (%s)" % [dock.shown_colour(),
		", ".join(dock.first_found(3))], dock.shown_colour() == 4 and dock.first_found(1) == PackedStringArray(["3001"]))
	await _ask(dock, "3001")
	var folded: int = 0
	if not dock._items.is_empty():
		folded = int(dock._items[0][1])
	_check("3001's printed versions fold under its tile (%d)" % folded, folded > 0)
	var before: int = dock.listed_count()
	dock.toggle_versions("3001")
	_check("pressed, they open after it (%d -> %d tiles)" % [before, dock.listed_count()],
		dock.listed_count() == before + folded)
	dock.toggle_versions("3001")
	await _ask(dock, "")
	_check("cleared, every part again (%d)" % dock.listed_count(), dock.listed_count() > 1000)
	dock.show_place(PartsDock.FAVOURITES)
	await _frames(2)
	_check("Favourites, empty, says how to keep one", dock.listed_count() == 0)
	dock.toggle_favourite("3001")
	await _frames(2)
	_check("a part kept is in Favourites (%s)" % ", ".join(dock.first_found(3)),
		dock.first_found(3) == PackedStringArray(["3001"]))
	dock.toggle_favourite("3001")
	dock.show_place(PartsDock.ALL)
	dock.show_kind("Slope")
	await _frames(2)
	var all_slopes: bool = dock.listed_count() > 0
	for n: int in mini(30, dock._items.size()):
		all_slopes = all_slopes and (dock._items[n][0] as PartLibrary.PartInfo).category == "Slope"
	_check("Slope lists slopes alone (%d)" % dock.listed_count(), all_slopes)
	var pool: int = 0
	for child: Node in dock.grid().get_children():
		if child is PartsDock.Cell:
			pool += 1
	_check("virtualised: %d tile controls for %d parts listed" % [pool, dock.listed_count()],
		pool < 80 and dock.listed_count() > 200)
	dock.queue_free()
	await _frames(2)


## [param query] typed into [param dock], and its answer waited for: its time,
## from the key to its tiles bound (PartsDock.answered_ms).
func _ask(dock: PartsDock, query: String) -> float:
	var asked: int = dock.answers.size()
	dock.search_for(query)
	for _n: int in 600:
		if dock.answers.size() > asked and not dock.searching() and dock.answered_for == query:
			break
		await process_frame
	return dock.answered_ms


# ---------------------------------------------------------------- window

func _window(place: bool) -> void:
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	PartShelf.clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("partsdock: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	var library: PartLibrary = _main.get("_library")
	for _n: int in 600:
		if library.search_ready():
			break
		await process_frame

	# Today's panel first, as it is.
	await _settle()
	await _shot(tag + "_0_today")

	var dock: PartsDock = _main.call("parts_dock")
	var bin_dock: Control = _main.get("_bin_dock")
	_mount(dock, bin_dock)
	await _settle()
	await _wait_pictures(dock)
	_check("the dock shows parts (%d listed, %d a row)" % [dock.listed_count(), dock.across()],
		dock.listed_count() > 1000)
	await _shot(tag + "_1_dock_dark")
	dock.dark = false
	await _settle()
	await _shot(tag + "_2_dock_light")
	dock.dark = true
	dock.search_for("slope 45")
	await _until_answered(dock, "slope 45")
	await _wait_pictures(dock)
	await _shot(tag + "_3_search_slope45")
	dock.search_for("3001")
	await _until_answered(dock, "3001")
	dock.toggle_versions("3001")
	await _wait_pictures(dock)
	await _shot(tag + "_4_versions_open")
	dock.toggle_versions("3001")
	dock.search_for("red 2x4")
	await _until_answered(dock, "red 2x4")
	await _wait_pictures(dock)
	await _shot(tag + "_5_red_2x4")
	dock.set_as_list(true)
	dock.search_for("technic beam")
	await _until_answered(dock, "technic beam")
	await _wait_pictures(dock)
	await _shot(tag + "_6_list")
	dock.dark = false
	await _settle()
	await _shot(tag + "_7_list_light")
	dock.dark = true
	dock.set_as_list(false)
	dock.search_for("")
	await _until_answered(dock, "")
	await _scroll(dock)
	if place and not _phone:
		await _place(dock, bin_dock, world)
		await _recent(dock)
		await _steps_by_hand(dock)


## [param dock] where today's parts column is: in its place on a desk, as
## the Parts sheet over the foot of the window on a phone.
func _mount(dock: PartsDock, bin_dock: Control) -> void:
	var room: Rect2 = root.get_visible_rect()
	# Under the studio's frame Main mounts it in the parts column itself, the
	# bin's column folded out of sight under it (Main._parts_slot).
	if not _phone and dock.get_parent() != null:
		print("    the dock where the frame mounts it: %s (in %s)" % [dock.get_global_rect(), dock.get_parent().name])
		return
	if _phone:
		var layer := CanvasLayer.new()
		layer.layer = 20
		root.add_child(layer)
		layer.add_child(dock)
		dock.position = Vector2(0.0, room.size.y * 0.42)
		dock.size = Vector2(room.size.x, room.size.y * 0.58)
		return
	var holder: Node = bin_dock.get_parent() if bin_dock != null else _main
	var at: Rect2 = bin_dock.get_global_rect() if bin_dock != null else Rect2(0, 60, 320, room.size.y - 90)
	# Over today's column, which stays where it is under it: hidden, the column
	# folds and the model's view widens, and one point of the window is
	# another point of the model (a drop from each landed 240 units apart).
	var layer := CanvasLayer.new()
	layer.layer = 5
	root.add_child(layer)
	layer.add_child(dock)
	dock.position = at.position
	dock.size = Vector2(maxf(at.size.x, 300.0), at.size.y)
	print("    the dock where today's column was: %s (holder %s)" % [Rect2(dock.position, dock.size), holder.name])


func _until_answered(dock: PartsDock, query: String) -> void:
	for _n: int in 600:
		if dock.answered_for == query and not dock.searching():
			return
		await process_frame


## Until the tiles in sight have their pictures, or ten seconds.
func _wait_pictures(dock: PartsDock) -> void:
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 10000:
		await process_frame
		var waiting: int = 0
		for cell: PartsDock.Cell in dock.grid().visible_cells():
			if cell.tile.in_sight and cell.tile.state == ThumbTile.State.LOADING:
				waiting += 1
		if waiting == 0:
			break
	await _frames(12)


## The grid scrolled through 60 rows a row a frame, its pictures coming:
## each step's own work and the frames drawn.
func _scroll(dock: PartsDock) -> void:
	var grid: PartsDock.Grid = dock.grid()
	var steps: Array[float] = []
	var frames: Array[float] = []
	await _wait_pictures(dock)
	# The window's frames standing still first, the model and all: what a
	# frame costs on this box before the grid moves.
	var still: Array[float] = []
	var was: int = Time.get_ticks_usec()
	for n: int in 60:
		await process_frame
		var at_now: int = Time.get_ticks_usec()
		still.append(float(at_now - was) / 1000.0)
		was = at_now
	still.sort()
	var still95: float = still[ceili(still.size() * 0.95) - 1]
	print("    standing still: frames p95 %.1f ms (median %.1f)" % [still95, still[still.size() / 2]])
	await _frames(5)
	var last: int = Time.get_ticks_usec()
	for n: int in 60:
		var at: int = Time.get_ticks_usec()
		grid.scroll_by(grid.cell.y + PartsDock.GAP)
		steps.append(float(Time.get_ticks_usec() - at) / 1000.0)
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
	steps.sort()
	frames.sort()
	var step95: float = steps[ceili(steps.size() * 0.95) - 1]
	var frame95: float = frames[ceili(frames.size() * 0.95) - 1]
	print("    scrolling 60 rows: a step's own work p95 %.2f ms (most %.2f); frames p95 %.1f ms (median %.1f)"
		% [step95, steps[steps.size() - 1], frame95, frames[frames.size() / 2]])
	# The bar is the dock's: its own work in a frame, and the frames no dearer
	# than standing still by more than a sixtieth of a second's quarter. A
	# window whose frames standing still are over 16.7 ms on a loaded box is
	# the box's, said, not the dock's.
	var slack: float = ProbeTime.slack(ProbeTime.box_load())
	var allowed: float = maxf(FRAME_MS, still95 + 4.0) * slack
	_check("scrolling with pictures: a step's work p95 %.2f ms, under %.1f; frames p95 %.1f ms, standing still %.1f, under %.1f"
		% [step95, FRAME_MS * 0.25 * slack, frame95, still95, allowed],
		step95 < FRAME_MS * 0.25 * slack and frame95 < allowed)
	if frame95 >= FRAME_MS:
		print("    --    frames over 16.7 ms while scrolling on this box (standing still %.1f)" % still95)


# ---------------------------------------------------------------- placing

## 3001 put down from today's bin and from the dock, by a drag and by a click
## then a click, at one point of the model: Save writes the same bytes.
func _place(dock: PartsDock, bin_dock: Control, world: BrickWorld) -> void:
	print("")
	print("  placing from the dock as from today's bin")
	var store: ModelStore = _main.get("_store")
	var bin: PartsBin = _main.get("_bin")
	var room: Rect2 = root.get_visible_rect()
	var point := Vector2(room.size.x * 0.62, room.size.y * 0.55)
	var before: String = store.saved_text()
	var count: int = world.brick_count()
	# Today's bin, its tile for 3001: the dock over it put away, the column
	# under it where it was all along, so the model's view is the same. Under
	# the frame the two share the parts column (Main._parts_slot), the bin's
	# folded out of sight: shown in the dock's place while it is used. Since
	# the studio started over (studio2) the dock is the left panel's Parts
	# page, the panel the slot's other child: the panel is put away for it.
	var stack: Control = _main.get("_stack")
	var frame: Node = _main.get("_frame")
	var panel: Control = frame.get("left") if frame != null else null
	var in_panel: bool = stack != null and panel != null and panel.is_ancestor_of(dock) \
		and panel.get_parent() == stack.get_parent()
	var framed: bool = stack != null and (dock.get_parent() == stack.get_parent() or in_panel)
	var stack_was: bool = stack != null and stack.visible
	if framed:
		stack.visible = true
		if in_panel:
			panel.visible = false
	else:
		dock.get_parent().visible = false
	dock.visible = false
	bin.search_for("3001")
	await _settle()
	var bin_tile: Control = _bin_tile(bin, "3001")
	_check("today's bin shows 3001's tile", bin_tile != null)
	if bin_tile == null:
		return
	var by_bin: String = await _drag(bin_tile, point, store, world, count)
	var bin_click: String = await _click_then(bin_tile, point, store, world, count)
	_check("back as it was after each (%d parts)" % world.brick_count(), store.saved_text() == before)
	# The dock, its tile for 3001, over the column again.
	if framed:
		stack.visible = stack_was
		if in_panel:
			panel.visible = true
	else:
		dock.get_parent().visible = true
	dock.visible = true
	dock.search_for("3001")
	await _until_answered(dock, "3001")
	await _settle()
	var cell: Control = dock.controls_by_name().get("parts_tile_3001")
	_check("the dock shows 3001's tile", cell != null)
	if cell == null:
		return
	var by_dock: String = await _drag(cell, point, store, world, count)
	var dock_click: String = await _click_then(cell, point, store, world, count)
	_check("a drag put one part down from each (%d, %d bytes)" % [by_bin.length(), by_dock.length()],
		not by_bin.is_empty() and by_bin != before)
	_check("dragged from the dock, Save writes what it writes dragged from the bin", by_dock == by_bin)
	_check("a click then a click put one part down from each", not bin_click.is_empty() and bin_click != before)
	_check("clicked from the dock, Save writes what it writes clicked from the bin", dock_click == bin_click)
	if by_dock != by_bin:
		_diff(by_bin, by_dock)


## Recent (handbuild_probe's until reds18, re-homed in reds19): a part taken
## by a click on its tile goes first in PartShelf.recent(), and the dock's
## Recent, chosen by a click on its chip, lists it first.
func _recent(dock: PartsDock) -> void:
	print("")
	print("  Recent")
	dock.search_for("3023")
	await _until_answered(dock, "3023")
	await _settle()
	var first: PackedStringArray = dock.first_found(1)
	var chosen: String = first[0] if not first.is_empty() else ""
	var cell: Control = dock.controls_by_name().get("parts_tile_" + chosen)
	_check("the dock shows %s's tile for \"3023\"" % chosen, cell != null and cell.is_visible_in_tree())
	if cell == null:
		return
	var at: Vector2 = cell.get_global_rect().get_center()
	await _mouse_move(at, false)
	await _mouse_button(at, true)
	await _mouse_button(at, false)
	await _frames(5)
	_check("a click on its tile puts %s first in Recent (%s)" % [chosen, ", ".join(PartShelf.recent().slice(0, 3))],
		not PartShelf.recent().is_empty() and PartShelf.recent()[0] == chosen)
	var builder: Builder = _main.get("_builder")
	builder.empty_hand()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	dock.search_for("")
	await _until_answered(dock, "")
	var named: Dictionary = dock.controls_by_name()
	var filter: Control = named.get("parts_filter")
	if filter != null and filter.is_visible_in_tree():
		await _mouse_move(filter.get_global_rect().get_center(), false)
		await _mouse_button(filter.get_global_rect().get_center(), true)
		await _mouse_button(filter.get_global_rect().get_center(), false)
		await _settle()
		named = dock.controls_by_name()
	var chip: Control = named.get("parts_place_recent")
	_check("the dock has a Recent chip in sight", chip != null and chip.is_visible_in_tree())
	if chip == null or not chip.is_visible_in_tree():
		return
	await _mouse_move(chip.get_global_rect().get_center(), false)
	await _mouse_button(chip.get_global_rect().get_center(), true)
	await _mouse_button(chip.get_global_rect().get_center(), false)
	await _settle()
	var listed: PackedStringArray = dock.first_found(3)
	_check("a click on Recent lists it first (%s: %s)" % [dock.get("_place"), ", ".join(listed)],
		str(dock.get("_place")) == PartsDock.RECENT and not listed.is_empty() and listed[0] == chosen)
	await _shot("recent")
	dock.show_place(PartsDock.ALL)
	await _settle()


## Next step as a builder following a booklet uses it, each part taken by a
## click on its tile (handbuild_probe's until reds18, re-homed in reds20):
## two parts down and E makes them step 1; two more and E makes step 2;
## Ctrl+Z takes that step back, the parts staying; Ctrl+Shift+Z makes it
## again; E with nothing put down since says so and makes no empty step. The
## tile clicked last kept no keys, so B opens the timeline on the two steps
## just made and Left and Right step it: a tile that kept them walked them
## round the parts instead (the CAD task test's browser run, 2026-10-16).
## B after building by hand opens on the last step, the model as it was left
## (b760c3e0b, uxaudit14 #6): "1 of 2" here was read before that (reds6).
func _steps_by_hand(dock: PartsDock) -> void:
	print("")
	print("  Next step by hand, then the timeline by its keys")
	_main.call("clear_model")
	await _settle()
	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var camera: CadCamera = _main.get("_camera")
	var steps: StepsBar = _main.get("_steps")
	var store: ModelStore = _main.get("_store")
	var said: Array[String] = []
	(_main.get("_bar") as ModelBar).said.connect(func(text: String) -> void: said.append(text))
	camera.frame(AABB(Vector3(-160, 0, -160), Vector3(320, 40, 320)))
	await _settle()
	var first: Array[int] = await _two_by_tile(dock, "3001", [Vector3(-80, 0, -60), Vector3(80, 0, -60)])
	await _key(KEY_E)
	var stepped: Callable = func(ids: Array[int]) -> Array:
		return ids.map(func(id: int) -> int: return world.get_brick(id).step if world.get_brick(id) != null else -9)
	_check("two parts down by their tile and E: they are step 1 (%s; \"%s\")" % [str(stepped.call(first)),
		said.back() if not said.is_empty() else ""], first.size() == 2
		and stepped.call(first).all(func(s: int) -> bool: return s == 0))
	var second: Array[int] = await _two_by_tile(dock, "3003", [Vector3(-80, 0, 80), Vector3(80, 0, 80)])
	await _key(KEY_E)
	_check("two more and E: step 2, the first still step 1 (%s, %s; \"%s\")" % [str(stepped.call(second)),
		str(stepped.call(first)), said.back() if not said.is_empty() else ""], second.size() == 2
		and stepped.call(second).all(func(s: int) -> bool: return s == 1)
		and stepped.call(first).all(func(s: int) -> bool: return s == 0))
	var count: int = world.brick_count()
	await _key(KEY_Z, true)
	_check("Ctrl+Z takes the step back and leaves the parts (%s, %d parts of %d)" % [str(stepped.call(second)),
		world.brick_count(), count], world.brick_count() == count
		and stepped.call(second).all(func(s: int) -> bool: return s == -1))
	await _key(KEY_Z, true, true)
	_check("...and Ctrl+Shift+Z makes it again (%s)" % str(stepped.call(second)),
		stepped.call(second).all(func(s: int) -> bool: return s == 1))
	await _key(KEY_E)
	var made: int = AuthorSteps.steps_in(world, "", store.scenery).size()
	_check("E with nothing put down since says so and makes no empty step (%d steps; \"%s\")" % [made,
		said.back() if not said.is_empty() else ""], made == 2 and not said.is_empty()
		and str(said.back()).contains("Step 2 is done"))
	var owner: Control = root.gui_get_focus_owner()
	_check("the tile clicked last kept no keys (%s)" % (str(owner.get_path()) if owner != null else "none"),
		owner == null or not dock.is_ancestor_of(owner))
	await _key(KEY_ESCAPE)
	await _key(KEY_B)
	for _n: int in 600:
		if steps.is_playing_back() and not steps.is_starting():
			break
		await process_frame
	await _frames(20)
	var on: Callable = func() -> String:
		return "%d of %d" % [steps.current_step().number if steps.current_step() != null else 0,
			int(steps.row_state()["cells"])]
	_check("B opens the timeline on the steps just made, at the last as it was left (%s)" % on.call(),
		steps.is_playing_back() and on.call() == "2 of 2")
	await _key(KEY_LEFT)
	_check("Left steps it back (%s)" % on.call(), on.call() == "1 of 2")
	await _key(KEY_RIGHT)
	_check("...and Right on (%s)" % on.call(), on.call() == "2 of 2")
	await _shot("steps_by_hand")
	steps.stop()
	await _key(KEY_ESCAPE)
	_main.call("clear_model")
	await _settle()


## [param part] taken by a click on its tile in the dock, then put down by a
## click at each of [param spots] on the floor: the parts it made.
func _two_by_tile(dock: PartsDock, part: String, spots: Array) -> Array[int]:
	var world: BrickWorld = _main.get("_world")
	var camera: CadCamera = _main.get("_camera")
	dock.search_for(part)
	await _until_answered(dock, part)
	await _settle()
	var made: Array[int] = []
	var cell: Control = dock.controls_by_name().get("parts_tile_" + part)
	_check("the dock shows %s's tile" % part, cell != null and cell.is_visible_in_tree())
	if cell == null:
		return made
	var from: Vector2 = cell.get_global_rect().get_center()
	await _mouse_move(from, false)
	await _mouse_button(from, true)
	await _mouse_button(from, false)
	await _frames(5)
	for spot: Vector3 in spots:
		var had: Dictionary = {}
		for brick: BrickWorld.Brick in world.bricks():
			had[brick.id] = true
		var point: Vector2 = camera.unproject_position(spot)
		for n: int in range(1, 9):
			await _mouse_move(from.lerp(point, n / 8.0), false)
		await _frames(10)
		await _mouse_button(point, true)
		await _mouse_button(point, false)
		await _settle()
		for brick: BrickWorld.Brick in world.bricks():
			if not had.has(brick.id):
				made.append(brick.id)
		from = point
	return made


func _key(code: Key, ctrl: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.ctrl_pressed = ctrl
		key.shift_pressed = shift
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _frames(6)


func _bin_tile(bin: PartsBin, part: String) -> Control:
	var grid: GridContainer = bin.get("_grid")
	for child: Node in grid.get_children():
		if child is Control and str(child.get_meta("part", "")) == part and (child as Control).is_visible_in_tree():
			return child
	return null


## [param tile] dragged to [param point] by the mouse, a press, moves and a
## release: what Save writes then, and the drop undone.
func _drag(tile: Control, point: Vector2, store: ModelStore, world: BrickWorld, count: int) -> String:
	var from: Vector2 = tile.get_global_rect().get_center()
	await _mouse_button(from, true)
	for n: int in range(1, 13):
		await _mouse_move(from.lerp(point, n / 12.0), true)
	await _frames(20)
	await _mouse_button(point, false)
	await _settle()
	var after: String = store.saved_text() if world.brick_count() == count + 1 else ""
	await _undo(world, count)
	return after


## [param tile] clicked, then [param point] of the model: the part taken in
## hand and put down there.
func _click_then(tile: Control, point: Vector2, store: ModelStore, world: BrickWorld, count: int) -> String:
	var from: Vector2 = tile.get_global_rect().get_center()
	await _mouse_move(from, false)
	await _mouse_button(from, true)
	await _mouse_button(from, false)
	await _frames(5)
	for n: int in range(1, 13):
		await _mouse_move(from.lerp(point, n / 12.0), false)
	await _frames(20)
	await _mouse_button(point, true)
	await _mouse_button(point, false)
	await _settle()
	var after: String = store.saved_text() if world.brick_count() == count + 1 else ""
	await _undo(world, count)
	return after


func _undo(world: BrickWorld, count: int) -> void:
	var shell: Shell = _main.get("_shell")
	for _n: int in 3:
		if world.brick_count() <= count:
			break
		shell.run("undo")
		await _settle()
	var builder: Builder = _main.get("_builder")
	builder.empty_hand()
	var verbs: EditVerbs = _main.get("_verbs")
	verbs.set_mode("select")
	await _frames(5)


func _mouse_button(at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	press.global_position = at
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await _frames(3)


func _mouse_move(at: Vector2, held: bool) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	move.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.warp_mouse(at)
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	await _frames(2)


func _diff(a: String, b: String) -> void:
	var left: PackedStringArray = a.split("\n")
	var right: PackedStringArray = b.split("\n")
	for n: int in maxi(left.size(), right.size()):
		var l: String = left[n] if n < left.size() else ""
		var r: String = right[n] if n < right.size() else ""
		if l != r:
			print("    line %d: bin  %s" % [n + 1, l])
			print("    line %d: dock %s" % [n + 1, r])


# ---------------------------------------------------------------- frames

func _settle() -> void:
	await _frames(20)
	await create_timer(SideDock.SLIDE_SECONDS + 0.2).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()
