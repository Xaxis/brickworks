## The radial menu's rings (BwRadialMenu), made from the commands: what is
## under the hand, its most used commands, each where it always is.
##
## A ring is eight ways, each a command's name ([constant RADIAL]). The
## command's words, key, whether it can run and whether it is on come from
## Shell, and choosing an item runs it as its menu row does (Shell.run), so
## a command does the same thing, and is called the same, from the ring, the
## menus, the keys and Find a command. Until the command registry
## (src/core/commands.gd) holds each command's place on the rings, this
## table is it, in the registry's own shape.
##
## No AI on any ring (docs/NEXTGEN.md 6): a builder's own tools only.
class_name RadialRings
extends RefCounted

## The rings by name, way by way (BwRadialMenu.DIRS): a command, ">ring" for
## a second ring, "a|b" for b where it can run and a elsewhere (Swap, or
## Hinge on a hinged part, in one place), and "more" for the whole menu.
const RADIAL: Dictionary = {
	"part": {"N": "rotate_held", "NE": ">colour", "E": "copy", "SE": "select_connected",
		"S": "delete", "SW": ">hide", "W": "replace|swing", "NW": "more"},
	"parts": {"N": "rotate_held", "NE": ">colour", "E": "copy", "SE": "select_connected",
		"S": "delete", "SW": ">hide", "W": "make_submodel", "NW": "more"},
	"empty": {"N": "mode_place", "NE": ">view", "E": "paste", "SE": "redo", "S": "search_parts",
		"SW": "undo", "W": "timeline", "NW": "more"},
	"hide": {"SW": "hide", "W": "isolate", "S": "show_all"},
	"view": {"NE": "fit", "N": "view_top", "E": "view_right", "S": "view_front", "W": "view_left"},
}

## Simple's rings: its own few verbs, each in the way Full has it (Copy is
## Simple's Copy, a copy beside it, as its button), run as Simple runs them
## (SimpleLayer.run_key). Simple has no hiding, sub-models or whole menu.
const SIMPLE_RADIAL: Dictionary = {
	"part": {"N": "rotate_held", "NE": ">colour", "E": "duplicate", "S": "delete"},
	"parts": {"N": "rotate_held", "NE": ">colour", "E": "duplicate", "S": "delete"},
	"empty": {"NE": "fit", "SE": "redo", "S": "search_parts", "SW": "undo"},
}

## What a second ring's item chooses when let go on before its ring opens:
## Colour paints with the colour in hand, Hide hides, View fits.
const THEN: Dictionary = {"colour": "paint", "hide": "hide", "view": "fit"}

## The words on the ring where the menu's are longer than a fingertip's
## room; the menu's whole words are its name, said under the ring and to a
## screen reader.
const WORDS: Dictionary = {"rotate_held": "Turn", "select_connected": "Connected",
	"replace": "Swap", "swing": "Hinge", "make_submodel": "Group", "mode_place": "Last part",
	"search_parts": "Search", "timeline": "Steps", "show_all": "Show all", "isolate": "Only this",
	"view_top": "Top", "view_right": "Side", "view_front": "Front", "view_left": "Left",
	"find_colour": "All colours", "more": "More", "colour": "Colour", "hide": "Hide",
	"view": "View"}

## A second ring's whole name.
const RING_NAMES: Dictionary = {"colour": "Colour", "hide": "Hide or show", "view": "View from"}

## Each item's picture, res://assets/ui/tools/<name>.svg.
const ICONS: Dictionary = {"rotate_held": "rotate", "colour": "paint", "copy": "copy",
	"select_connected": "select_more", "delete": "delete", "hide": "hide", "isolate": "isolate",
	"show_all": "show_all", "replace": "replace", "swing": "swing", "make_submodel": "submodel",
	"mode_place": "build", "view": "orbit", "fit": "fit", "view_top": "orbit", "view_right": "orbit",
	"view_front": "orbit", "view_left": "orbit", "paste": "paste", "redo": "redo",
	"search_parts": "search", "undo": "undo", "timeline": "timeline", "find_colour": "paint"}

## Colours on the Colour ring, at most: the eighth way is every colour.
const COLOURS := 7
## The most parts a colour lit on the ring is shown on as it would be painted.
const PREVIEW_MOST := 300
## Colours chosen from the ring, the newest first, for the ring's own
## first places (kept while the app runs).
static var recent_colours: Array[int] = []

var shell: Shell
## The whole menu for what the ring was opened on (Main): at a point.
var more: Callable = Callable()
## Simple's controls are up: its rings, run by its layer (SimpleLayer).
var simple: Node = null
## The selection's ids when a colour preview began, and BrickWorld's own
## picture-only paint then (StudMap's), put back when it ends.
var _painted_before: Variant = null


## The items of ring [param name], for BwRadialMenu.
func ring(name: String) -> Array:
	if name == "colour":
		return _colour_ring()
	var items: Array = []
	var ways: Dictionary = (SIMPLE_RADIAL if simple != null else RADIAL).get(name, RADIAL.get(name, {}))
	for way: String in ways:
		var item: BwRadialMenu.Item = _item(str(ways[way]))
		if item == null:
			continue
		item.dir = BwRadialMenu.DIRS.find(way)
		items.append(item)
	return items


## The command [param spec] stands for now ("a|b" read), or a ring's ">name".
func pick(spec: String) -> String:
	if spec.contains("|"):
		var either: PackedStringArray = spec.split("|")
		return either[1] if shell.can(either[1]) else either[0]
	return spec


func _item(spec: String) -> BwRadialMenu.Item:
	var id: String = pick(spec)
	var item := BwRadialMenu.Item.new()
	if id.begins_with(">"):
		var sub: String = id.substr(1)
		item.id = id
		item.words = _tr(WORDS.get(sub, sub.capitalize()))
		item.name = _tr(RING_NAMES.get(sub, item.words))
		item.icon = _icon(sub)
		item.sub = ring.bind(sub)
		item.then = str(THEN.get(sub, ""))
		# The views are open with nothing to fit; Colour and Hide want a part.
		item.enabled = sub == "view" or shell.can(item.then)
		if not item.then.is_empty():
			item.key = shell.key_words(item.then)
		return item
	if id == "more":
		item.id = id
		item.words = _tr("More")
		item.name = _tr("Every command for it")
		return item
	var command: Shell.Command = shell.command(id)
	if command == null:
		return null
	item.id = id
	item.name = _tr(command.words.trim_suffix("…"))
	item.words = _tr("Copy" if id == "duplicate" and simple != null else WORDS.get(id, item.name))
	item.key = shell.key_words(id)
	item.icon = _icon(id)
	item.enabled = shell.can(id)
	item.ticked = shell.ticked(id)
	return item


## The colours the part may be painted, the ring's own recent first, then
## the person's favourites (ColourKeys) and the model's most used; never one
## it was never made in, nor the one it is. The eighth way: every colour.
func _colour_ring() -> Array:
	var builder: Builder = shell.builder
	var library: PartLibrary = shell.library
	var parts: Array[PartLibrary.PartInfo] = []
	var now: Dictionary = {}
	for brick_id: int in builder.selection:
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		if brick == null:
			continue
		now[brick.color_code] = true
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		if info != null and parts.size() < 8 and not parts.has(info):
			parts.append(info)
	var wanted: Array[int] = []
	for code: int in recent_colours:
		wanted.append(code)
	for code: int in ColourKeys.favourites():
		wanted.append(code)
	for pair: Array in ColourKeys.most_used(shell.world, shell.store.scenery):
		wanted.append(int(pair[0]))
	var codes: Array[int] = []
	for code: int in wanted:
		if codes.size() >= COLOURS:
			break
		if codes.has(code) or code in ColourKeys.NOT_A_COLOUR or not library.colors.has(code):
			continue
		if now.size() == 1 and now.has(code):
			continue
		var made: bool = true
		for info: PartLibrary.PartInfo in parts:
			if info.never_made_in(code):
				made = false
				break
		if made:
			codes.append(code)
	var items: Array = []
	# From the way the ring was opened toward (NE), round clockwise.
	const WAYS: Array[int] = [1, 2, 3, 4, 5, 6, 0]
	for n: int in codes.size():
		var colour: PartLibrary.BrickColor = library.color(codes[n])
		var item := BwRadialMenu.Item.new()
		item.id = "colour:%d" % codes[n]
		item.name = colour.name.replace("_", " ")
		item.words = item.name
		item.swatch = colour.shown
		item.swatch.a = 1.0
		item.dir = WAYS[n]
		item.enabled = shell.can("paint")
		items.append(item)
	var every: BwRadialMenu.Item = _item("find_colour")
	if every != null:
		every.dir = 7
		items.append(every)
	return items


## Choose [param id]: the command as its menu row runs it, a colour as its
## swatch is pressed, the whole menu where it was opened.
func run(id: String, at: Vector2) -> void:
	end_preview()
	if id == "more":
		if more.is_valid():
			more.call(at)
		return
	if id.begins_with("colour:"):
		var code: int = int(id.substr(7))
		recent_colours.erase(code)
		recent_colours.push_front(code)
		if recent_colours.size() > COLOURS:
			recent_colours.resize(COLOURS)
	# Simple runs its own verbs its own way, as its buttons and keys do.
	if simple != null and bool(simple.call("run_key", id)):
		return
	if id.begins_with("colour:"):
		var code: int = int(id.substr(7))
		# As a swatch of the palette pressed: the colour in hand, and the
		# selection painted it, one undo (Main._on_swatch_pressed, Paint).
		var bin: PartsBin = shell.app.get("_bin") as PartsBin
		if bin != null:
			bin.choose_colour(code)
		else:
			shell.builder.held_color = code
			shell.run("paint")
		return
	if shell.can(id):
		shell.run(id)
	else:
		refuse(id)


## Say why [param id] cannot run now, as a key for it would.
func refuse(id: String) -> void:
	if id.begins_with("colour:"):
		id = "paint"
	var why: String = shell.why_not(id)
	if not why.is_empty() and shell.bar != null:
		shell.bar.say(why[0].to_lower() + why.substr(1))


## The colour lit on the Colour ring, shown on the selection as it would
## be painted: the picture only (BrickWorld.set_painted), the model, its
## history and its count untouched. Any other id ends it.
func preview(id: String) -> void:
	# Past PREVIEW_MOST parts the batches to draw again would hold a frame
	# (Ctrl-A on Orthanc's 10,105): the colour's name under the ring says it.
	if not id.begins_with("colour:") or shell.builder.selection.size() > PREVIEW_MOST:
		end_preview()
		return
	var world: BrickWorld = shell.world
	if _painted_before == null:
		_painted_before = world.painted_ids().duplicate()
	var shown: Color = shell.library.color(int(id.substr(7))).shown
	var paint: Dictionary = (_painted_before as Dictionary).duplicate()
	for brick_id: int in shell.builder.selection:
		paint[brick_id] = shown
	world.set_painted(paint)


func end_preview() -> void:
	if _painted_before == null:
		return
	shell.world.set_painted(_painted_before as Dictionary)
	_painted_before = null


## Drawn from its SVG (Icons: kept as source, not imported) at twice the
## largest the ring shows it, a finger's 24 units, so it is sharp on a dense
## screen too.
static func _icon(name: String) -> Texture2D:
	var path: String = "res://assets/ui/tools/%s.svg" % str(ICONS.get(name, name))
	return Icons.texture_for(path, 24.0, 2.0) if FileAccess.file_exists(path) else null


static func _tr(words: String) -> String:
	return TranslationServer.translate(words)
