## The radial menu's rings (BwRadialMenu), made from the commands: what is
## under the hand, its most used commands, each where it always is.
##
## A ring is eight ways, each a command, as the command registry places them
## (Commands.RADIAL; Simple's Commands.SIMPLE_RADIAL), every command knowing
## its own ways (Command.radial). The command's words, key, picture, whether
## it can run and whether it is on are its own, and choosing an item runs it
## as its menu row does (Shell.run), so a command does the same thing, and is
## called the same, from the ring, the menus, the keys and Find a command.
##
## No AI on any ring (docs/NEXTGEN.md 6): a builder's own tools only.
class_name RadialRings
extends RefCounted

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
	var ways: Dictionary = (Commands.SIMPLE_RADIAL if simple != null else Commands.RADIAL).get(name,
		Commands.RADIAL.get(name, {}))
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
		item.words = _tr(Commands.RADIAL_WORDS.get(id, sub.capitalize()))
		item.name = _tr(Commands.RADIAL_RING_NAMES.get(sub, item.words))
		item.icon = _icon(str(Commands.RADIAL_ICONS.get(id, "")))
		item.sub = ring.bind(sub)
		item.then = str(Commands.RADIAL_THEN.get(sub, ""))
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
	var command: Commands.Command = shell.command(id)
	if command == null:
		return null
	item.id = id
	item.name = _tr(command.label())
	# The ring's word, else the command's word for a fingertip's room, else
	# its label; Simple's Copy is its Duplicate, as its own button says.
	var words: String = str(Commands.RADIAL_WORDS.get(id, command.short if not command.short.is_empty()
		else command.label()))
	item.words = _tr("Copy" if id == "duplicate" and simple != null else words)
	item.key = shell.key_words(id)
	item.icon = _icon(command.icon if not command.icon.is_empty()
		else str(Commands.RADIAL_ICONS.get(id, "")))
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
	if name.is_empty():
		return null
	var path: String = "res://assets/ui/tools/%s.svg" % name
	return Icons.texture_for(path, 24.0, 2.0) if FileAccess.file_exists(path) else null


static func _tr(words: String) -> String:
	return TranslationServer.translate(words)
