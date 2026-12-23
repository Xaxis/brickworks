## Makes the booklet: plans the build, decides how each step is seen,
## lays the pages out and draws every picture on them.
##
## The order of the work matters, because each stage needs the one
## before it:
##
##   1. the plan (Instructions), and a stage with the model on it in the
##      order the plan builds it
##   2. a picture of every part, at one scale, for the parts boxes
##   3. which way each step is seen: from the front unless its new parts
##      are hidden there and the back shows them (BookletStudio.shoot,
##      measuring), turning back when the front will do again
##   4. what each step's picture has to show, on that view's plane
##   5. the pages (Booklet.lay_out), which say how big each picture is
##   6. the pictures themselves, the callouts', and the arrows from each
##      callout to where its assembly went, worked out by projecting the
##      assembly through the same camera
##   7. the cover, the finished model and the parts list
##
## A node, because pictures take frames.
class_name BookletMaker
extends Node

## Said as the work goes, for the status line.
signal progress(said: String)
## The booklet's file, a piece at a time as it is drawn: the pieces one
## after another are the file. See [method _make].
signal wrote(piece: String)
## The steps worked out ([member plan]), before anything is laid out: the
## page editor draws its quick pictures of them meanwhile (PageEditor).
signal planned(steps: Array)
## Laying out alone ([member dry]): the pages laid so far, the newest last,
## each time another is laid. Pages said are as they will stay: the page
## editor shows the one it wants at once (PageEditor._lay_out).
signal laid(pages: Array)

## The colours the pictures are laid on: see Booklet's stylesheet. A step's
## picture is laid on its page's colour as its designer set it up
## (BookletSheet.behind), this one unless they did.
const PAGE_COLOUR := Color8(220, 236, 248)
const CALLOUT_COLOUR := Color8(255, 243, 200)
const CALLOUT_PAGE_COLOUR := Color8(255, 248, 222)
## A face this near level is a top or a bottom, and this near upright a side
## ([method telling_faces]): the cosines of its normal with up.
const FLAT := 0.995
const UPRIGHT := 0.005
## The pixels across the longest side of the small picture [method
## telling_faces] measures a part in.
const MEASURED := 40.0
## How far below level a part turned over is seen from ([method part_views]),
## in radians: fifteen degrees.
const BELOW := PI / 12.0
## A part is drawn another way than the usual when that way shows this many
## times its slanted and curved faces ([method telling_view]), and more of
## them by this share of the part's picture: a hinge's chamfer or an arch's
## curve under a 1 x 4 is not worth turning a part over for, a dish's dome
## (a tenth) is.
const TELLS_MORE := 2.0
const TELLS_SHARE := 0.05

var library: PartLibrary
## Pixels per millimetre of paper: 5 is 127 dots an inch (BookletSheet
## .PX_PER_MM, which the picture behind the pages is kept at too). Fewer on
## the web, where a castle's pictures at full size would be a slow afternoon.
var px_per_mm: float = BookletSheet.PX_PER_MM
## For a probe: what each picture showed, [{what, size, model, new, seen}].
var measured: Array = []
var document: Booklet.Document

## What the status bar shows while it works (Working), and Cancel. Null
## for the command line and the probes, which wait for it regardless.
var job: Working.Job = null
## The hidden parts' colours (HiddenColours.live_marks): colour code ->
## {label, name, rgb}. Each is shown on the step where its first part goes
## in, and on a callout that builds with it.
var marks: Dictionary = {}

var _studio: BookletStudio
## The steps the booklet was made from, as planned: an entry's "step" meta
## is its index here (the page editor finds a page's steps by it).
var plan: Array[Instructions.Step] = []
## The steps already worked out for the model as it is now, used as they are
## rather than worked out again: the page editor's own lay-out's plan, given
## to the pass that draws its page (PageEditor._draw_pictures).
var given_plan: Array[Instructions.Step] = []
## Draw the pictures of only these steps, by number ([method draw_steps]):
## the page being laid out by hand. Empty draws every one.
var only: Dictionary = {}
## The parts those steps add, whose pictures their parts boxes need.
var _wanted_lots: Dictionary = {}
## Lay the pages out and draw nothing ([method lay_out_only]): which steps
## go on which page, read in a moment where the pictures take minutes.
var dry: bool = false
## Laying out alone, the window is given a frame each time this many ms have
## gone on it since the last ([signal laid]): the page editor's, so the page
## it shows is drawn while the rest are laid out. 0, as a session's and a
## probe's lay-out, lays every page out without a pause.
var pace_ms: int = 0
var _paced_at: int = 0
var _world: BrickWorld
## The page the booklet is laid out on (BookletSheet.of the model).
var _sheet: BookletSheet = BookletSheet.new()
## The parts list the booklet ends with, which its steps' parts boxes agree
## with.
var _stock: Inventory
var _main: BookletStudio.Stage


## True while a booklet is being made, so a second press waits for it.
static var busy: bool = false
## Part id -> the way its parts box shows it ([method telling_view]), worked
## out once a run: it reads the part's whole mesh. Made and read on the main
## thread only.
static var _views_of: Dictionary = {}
## The toolbar's Instructions button, for the page to find (main._tell_page).
static var shown_button: Button = null
## Open the file in the browser once it is written, on the desktop. A probe
## that presses the button turns this off rather than opening a browser.
static var open_when_written: bool = not OS.has_feature("web")


## Keep the pieces sent out ([signal wrote]) and answer [method make] with
## the whole file, as a probe wants it; off, [method make] answers with its
## last piece, or "" when it came to nothing, and the file is what was
## sent out (Main._export_booklet writes it as it comes).
var keep_html: bool = true


## The booklet's file, or "" when it came to nothing (see [member keep_html]).
func make(world: BrickWorld, scenery: Dictionary, title: String) -> String:
	busy = true
	var html: String = await _make(world, scenery, title)
	busy = false
	return html


## The way the booklet draws [param world]'s plastic made ready by a studio
## of its own under [param parent] (BookletStudio.warm): asked for as
## Instructions is pressed, so it is built while the Save dialog is up.
static func warm(world: BrickWorld, parts: PartLibrary, parent: Node) -> void:
	var studio := BookletStudio.new()
	studio.library = parts
	parent.add_child(studio)
	await studio.warm(world)
	studio.queue_free()


## The booklet's pages as [method make] lays them out, with no picture
## drawn: each step's place, size and look, for the timeline and a session
## (booklet_layout). The steps the booklet turns round by itself are
## decided as it draws them; here they are seen from the front.
func lay_out_only(world: BrickWorld, scenery: Dictionary, title: String) -> Array[Booklet.Page]:
	dry = true
	await _make(world, scenery, title)
	var out: Array[Booklet.Page] = []
	if document != null:
		out = document.pages
	return out


## The booklet's pages of steps with the pictures of steps [param numbers]
## drawn, and no others, their parts' pictures in [member document]'s parts:
## the page editor's (PageEditor), seconds where the whole booklet is
## minutes.
func draw_steps(world: BrickWorld, scenery: Dictionary, title: String,
		numbers: Dictionary) -> Array[Booklet.Page]:
	only = numbers
	await _make(world, scenery, title)
	var out: Array[Booklet.Page] = []
	if document != null:
		out = document.pages
	return out


## The bricks of [param order] on a stage of their own: drawn, or, laying
## out only, their boxes alone, numbered as a drawn one numbers them.
func _stage(order: Array) -> BookletStudio.Stage:
	if not dry:
		return _studio.stage(order)
	var made := BookletStudio.Stage.new()
	for entry: Array in order:
		var part: Lbm.PartMesh = library.mesh_for(str(entry[1]))
		if part == null:
			continue
		made.count += 1
		made.number[int(entry[0])] = made.count
		made.boxes.append((entry[3] as Transform3D) * part.bounds)
	return made


## The booklet of the model as built: with a section broken out, of a copy
## with it where it goes (BrickWorld.copy_at_home), so its steps and every
## picture build the model, not the section pulled away to work on.
func _make(world: BrickWorld, scenery: Dictionary, title: String) -> String:
	if world.broken_out.is_empty():
		return await _made(world, scenery, title)
	var built: BrickWorld = world.copy_at_home()
	var html: String = await _made(built, scenery, title)
	_world = null
	built.free()
	return html


func _made(world: BrickWorld, scenery: Dictionary, title: String) -> String:
	_world = world
	_sheet = BookletSheet.of(world)
	measured.clear()
	_apart.clear()
	_near_grid.clear()
	_over_of.clear()
	_own_turns = BookletLooks.any_turn(world)
	# In the author's steps, when the model has them.
	var steps: Array[Instructions.Step] = []
	# Planned and staged with the drawing held (GpuFence) while the booklet's
	# own tab is in front and says how it goes (BookletTab.tell), a person's
	# input still drawn. Nothing is drawn meanwhile but the model again, as it
	# was, and in a browser drawing in software each of those frames is a
	# second: the castle's plan took 23 of them.
	var held: bool = not dry and only.is_empty() and BookletTab.is_open()
	if held:
		GpuFence.hold()
	if not given_plan.is_empty():
		steps = given_plan
	elif job != null:
		steps = await Instructions.plan_paced(world, library, scenery, {}, _PlanJob.under(job, _stopped), true)
	else:
		steps = Instructions.plan(world, library, scenery, {}, true)
	if steps.is_empty() or _stopped():
		if held:
			GpuFence.let_go()
		return ""
	plan = steps
	_lap("planned")
	planned.emit(steps)
	_say("Setting out %d steps…" % steps.size(), 0)
	for index: int in steps.size():
		if steps[index].attaches():
			_attach_copies[index] = steps[index].copies
	if OS.has_feature("web"):
		px_per_mm = minf(px_per_mm, 4.0)
	# Coarser as the booklet gets longer. At five a millimetre the castle
	# was 104 MB and Orthanc, 1,405 steps, 256 MB: a file a browser takes
	# a minute to open. 3.6 is still 90 dots an inch, and a page a quarter
	# the size of a LEGO PDF's.
	if steps.size() > 1000:
		px_per_mm = minf(px_per_mm, 3.6)
	elif steps.size() > 300:
		px_per_mm = minf(px_per_mm, 4.2)
	if not dry:
		_studio = BookletStudio.new()
		_studio.library = library
		# The parts each step adds outlined, unless its designer said not.
		_studio.mark_new = BookletLooks.highlight_on(world)
		# In the colour its designer chose (booklook).
		if not BookletSheet.same_colour(_sheet.outline_colour, BookletSheet.OUTLINE_COLOUR):
			_studio.new_colour = _sheet.outline_colour
		# As wide as its designer set it (pagetools): their pixels are the
		# booklet's own, 5 a millimetre, drawn at this booklet's pixels a
		# millimetre, so the band printed is the millimetres they saw.
		if _sheet.outline_width != BookletSheet.OUTLINE_WIDTH:
			_studio.new_width = float(_sheet.outline_width) * px_per_mm / BookletSheet.PX_PER_MM
		add_child(_studio)
		await get_tree().process_frame
	# Each step's parts read from the model from here: stopped, before one of
	# another model or one deleted is read in its place ([member bound]).
	if _stopped():
		if held:
			GpuFence.let_go()
		return _forget_all()

	var order: Array = []
	for step: Instructions.Step in steps:
		for brick_id: int in step.brick_ids:
			order.append(_entry_of(brick_id))
	_main = _stage(order)
	_order = order
	await get_tree().process_frame
	if held:
		GpuFence.let_go()
	# What Instructions' press set going, or the same here (BookletStudio.warm).
	if not dry:
		await _studio.warm(world)
	if _stopped():
		return _forget_all()

	document = Booklet.Document.new()
	# The cover's title its designer gave, which names the file's page too.
	document.title = title if _sheet.title.is_empty() else _sheet.title
	document.sheet = _sheet
	# As the timeline and the model's page count them (Instructions.count):
	# two sub-assemblies put on in one step are two entries of one number.
	document.steps = int(Instructions.count(steps)["steps"])
	var stock: Inventory = Inventory.of(world, library, scenery)
	_stock = stock
	document.pieces = stock.pieces
	document.credits = ("Part geometry from the LDraw™ Parts Library, © the LDraw community, "
		+ "CC BY 2.0 and CC BY 4.0. Catalogue data: Rebrickable. LEGO® is a trademark of the LEGO Group of "
		+ "companies which does not sponsor, authorize or endorse this booklet.")
	var pictures: Dictionary = BookletLooks.images(world)
	for name: String in pictures:
		document.images[name] = "data:%s;base64,%s" % [
			"image/png" if name.ends_with(".png") else "image/jpeg", str(pictures[name])]
	_lap("staged")
	if not only.is_empty():
		for step: Instructions.Step in steps:
			if not only.has(step.number):
				continue
			var ids: Array = Array(step.brick_ids)
			for copy: PackedInt64Array in step.copies:
				ids.append_array(Array(copy))
			for brick_id: int in ids:
				var brick: BrickWorld.Brick = world.get_brick(brick_id)
				if brick != null:
					_wanted_lots[stock.key_of(brick)] = true
	# The whole booklet goes out as it is drawn ([signal wrote]): the cover
	# first, which is the finished model and needs nothing else, then each
	# page as soon as its pictures are, so the first are read while the last
	# are drawn. The parts' pictures come after the cover, in a stylesheet
	# of their own.
	var cover: Booklet.Page = null
	if not dry and only.is_empty():
		cover = await _cover()
		_emit(Booklet.head(document, false))
		_emit(Booklet.page_html(cover, document))
		_lap("cover")
	var lots: Dictionary = await _part_pictures(stock)
	_lap("parts drawn")
	if _stopped():
		return _forget_all()
	if cover != null:
		_emit(Booklet.parts_style(document))

	var entries: Array[Booklet.Entry] = _entries(steps, lots)
	_find_apart(entries)
	_pull_out(entries)
	_lap("entries")
	var layout := Booklet.Layout.new(entries, 2,
		int(BookletLooks.booklet(world).get("per_page", 0)), _sheet)
	var pages: Array[Booklet.Page] = []
	var decided: int = 0
	var drawn: int = 0
	_paced_at = Time.get_ticks_msec()
	while not layout.done():
		# The views of the steps the next page may take, a few at a time: the
		# first page is drawn after its own steps are seen, not the booklet's.
		while decided < layout.reach():
			var upto: int = mini(entries.size(), decided + (BookletStudio.LANES
				if decided == 0 else 48))
			await _choose_views(entries, decided, upto)
			if _stopped():
				await _soon(Callable(), 1)
				await _keep_up(0)
				return _forget_all()
			_subjects(entries, decided, upto)
			decided = upto
		# A step's callout's own pages come before its page, and their
		# pictures are drawn with the step's: so they go out together, after.
		var some: Array[Booklet.Page] = layout.next()
		# A wait since the last look, for the last page's pictures, and what a
		# step adds is read from the model.
		if _stopped():
			await _soon(Callable(), 1)
			await _keep_up(0)
			return _forget_all()
		for page: Booklet.Page in some:
			pages.append(page)
			for entry: Booklet.Entry in page.entries:
				_adds(entry)
			if pages.size() == 1:
				_lap("first page")
			if dry:
				continue
			for entry: Booklet.Entry in page.entries:
				# A callout too big to sit beside its step has pages of its own
				# (Booklet._callout_pages), and its steps are drawn with the step
				# it belongs to (_draw, from its callout's stage). Drawn here as
				# well, as a step of the model's own, they had no rank on the
				# main stage and stopped the booklet with a script error (8022
				# Tow Truck, 2026-10-16).
				if entry.in_callout or not only.is_empty() and not only.has(entry.number):
					continue
				drawn += 1
				if drawn % 5 == 1:
					_say("Drawing the steps…", entries.size(), drawn - 1)
				if _stopped():
					await _soon(Callable(), 1)
					await _keep_up(0)
					return _forget_all()
				await _soon(_draw.bind(entry))
		for page: Booklet.Page in some if cover != null else []:
			_soon_then(func() -> void: _emit(Booklet.page_html(page, document)))
		# Laid out alone, each page said as it is laid, and the window given
		# a frame now and then ([member pace_ms]): the corner shop's first
		# page was laid in 60 ms and then waited 600 ms more for the other
		# 140 steps' pages before the page editor could show it (reds12).
		if dry:
			laid.emit(pages)
			if pace_ms > 0 and Time.get_ticks_msec() - _paced_at >= pace_ms:
				await get_tree().process_frame
				_paced_at = Time.get_ticks_msec()
				if _stopped():
					return _forget_all()
	await _soon(Callable(), 1)
	await _keep_up(0)
	_lap("steps drawn")
	if _stopped():
		return _forget_all()
	if dry or not only.is_empty():
		document.pages = pages
		_forget_all()
		return ""
	document.pages.append(cover)
	document.pages.append_array(pages)
	var finished: Booklet.Page = await _finished(pages.size() + 2)
	if _stopped():
		return _forget_all()
	document.pages.append(finished)
	document.lots = _inventory(stock, lots)
	document.pages.append_array(Booklet.parts_pages(document.lots, finished.number + 1, _sheet, document.credits))

	_forget_all()
	_say("Writing the booklet…", 0)
	for page: Booklet.Page in document.pages.slice(pages.size() + 1):
		_emit(Booklet.page_html(page, document))
	_emit(Booklet.TAIL, "")
	_lap("written")
	if keep_html:
		return "".join(_written)
	return Booklet.TAIL


## Send [param text] out ([signal wrote]), and keep it for [method make]'s
## answer when [member keep_html]: the booklet's pieces, each followed by
## [param then].
func _emit(text: String, then: String = "\n") -> void:
	if keep_html:
		_written.append(text + then)
	wrote.emit(text + then)


var _written := PackedStringArray()


## Say how it is going: to the status line (progress), and to the job with
## how far along when [param total] is given (0: not countable).
func _say(words: String, total: int = -1, done: int = 0) -> void:
	if job != null:
		job.say(words)
		if total >= 0:
			job.count(done, total)
	progress.emit(words)


## Whether the model it draws is still the one on the baseplate, unedited
## (ModelStore.still_as_now), asked after every wait; a booklet with none
## set is drawn whatever happens to the model. Once it answers false the
## booklet stops ([member changed]): another model opened while it drew had
## the first one's steps and name drawn of it (tworev3 plainswitch), and a
## part deleted while it drew stopped it with script errors (bookedit).
var bound: Callable = Callable()
## The model changed under it ([member bound]), and it stopped.
var changed: bool = false


## Whether Cancel was pressed, or the model it draws changed ([member bound]).
func _stopped() -> bool:
	if not changed and bound.is_valid() and not bool(bound.call()):
		changed = true
	return changed or job != null and job.cancelled


## The job the plan is worked out under (Instructions.plan_paced): the
## booklet's own, which shows its words and count, cancelled here too once
## the booklet has stopped, so a plan of a model opened over it ends at its
## next slice and not seconds later on the steps of a copy half of each.
class _PlanJob extends Working.Job:
	var real: Working.Job
	var stopped: Callable

	static func under(job: Working.Job, asked: Callable) -> _PlanJob:
		var made := _PlanJob.new()
		made.real = job
		made.stopped = asked
		return made

	func say(text: String) -> void:
		real.say(text)

	func count(at: int, of: int = -1) -> void:
		real.count(at, of)

	func due() -> bool:
		return real.due()

	func next() -> void:
		await real.next()
		if not cancelled and bool(stopped.call()):
			cancelled = true


## Put the stages away, as at the end; an empty booklet, for a stop.
func _forget_all() -> String:
	if is_instance_valid(_studio):
		for made: BookletStudio.Stage in _stages:
			_studio.forget(made)
		if _main != null:
			_studio.forget(_main)
	_stages.clear()
	_main = null
	if is_instance_valid(_studio):
		_studio.queue_free()
	return ""


var _stages: Array[BookletStudio.Stage] = []
var _clock: int = Time.get_ticks_msec()
## How long each stage took, for whoever is timing it: [[what, ms], ...].
var laps: Array = []


func _lap(what: String) -> void:
	var now: int = Time.get_ticks_msec()
	laps.append([what, now - _clock])
	_clock = now
## Each step's bricks as ranks on the main stage: index -> [from, upto].
var _ranks: Dictionary = {}
## World brick id -> its box.
var _boxes: Dictionary = {}
## Callout number -> [stage, [[from, upto] per step], copies' boxes].
var _callouts: Dictionary = {}


func _entry_of(brick_id: int) -> Array:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	return [brick_id, brick.part_id, brick.color_code, brick.transform]


func _box(brick_id: int) -> AABB:
	if not _boxes.has(brick_id):
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
		_boxes[brick_id] = (brick.transform * part.bounds) if part != null \
			else AABB(brick.transform.origin, Vector3.ZERO)
	return _boxes[brick_id]


# -- parts ---------------------------------------------------------------------


## A picture of every part in every colour the model has it in, at one
## scale, the way a parts box draws them. key -> Booklet.Lot (sized).
func _part_pictures(stock: Inventory) -> Dictionary:
	# A hose laid along a bend is listed as the straight hose, which the
	# model never drew: on the web it may not be here yet.
	var waiting: Dictionary = {}
	for lot: Inventory.Lot in stock.lots:
		if stock.items.values().has(lot) and library.mesh_for(lot.part_id) == null \
				and library.request_mesh(lot.part_id, true):
			waiting[lot.part_id] = true
	var until: int = Time.get_ticks_msec() + 30000
	while not waiting.is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		for id: String in waiting.keys():
			if library.is_resident(id):
				waiting.erase(id)
	var lots: Dictionary = {}
	var count: int = 0
	# Every part's telling view set going on the workers at once, before the
	# first is waited for (views_ahead).
	var ahead: Dictionary = {}
	for lot: Inventory.Lot in stock.lots:
		if not ahead.has(lot.part_id):
			ahead[lot.part_id] = library.mesh_for(lot.part_id)
	views_ahead(ahead)
	for lot: Inventory.Lot in stock.lots:
		count += 1
		if count % 10 == 1:
			_say("Drawing the parts…", stock.lots.size(), count - 1)
		if _stopped():
			await _soon(Callable(), 1)
			await _keep_up(0)
			return lots
		var key: String = "%s:%d" % [lot.part_id, lot.color_code]
		var made := Booklet.Lot.new()
		made.key = key
		made.part_id = lot.part_id
		made.name = lot.name
		made.colour = lot.color_name
		made.element = lot.element
		# BrickLink's number where LDraw records one; LDraw's own is no
		# BrickLink number for a print (973p12).
		made.bricklink = lot.bricklink_id if not lot.custom and lot.bricklink_id != lot.part_id else ""
		made.count = lot.count
		# Where the person keeps it (partplaces), unless they turned it off.
		if bool(ShellPrefs.value("booklet_places")) and not lot.custom:
			made.place = Collection.place_in(CollectionStore.places, lot.part_id, lot.color_code, library)
		var part: Lbm.PartMesh = library.mesh_for(lot.part_id)
		if part == null:
			continue
		var from: Vector3 = telling_view(lot.part_id, part)
		var extent: Rect2 = BookletStudio.extent([part.bounds], from)
		made.size = Booklet.part_size(extent.size, _sheet.parts)
		if dry or not only.is_empty() and not _wanted_lots.has(key):
			made.size += Vector2(1.0, 1.0)
			_soon_then(func() -> void: lots[key] = made)
			continue
		await _soon(_part_picture.bind(lot, made, extent, from, lots))
	settle_views()
	_lap("parts sized")
	await _soon(Callable(), 1)
	await _keep_up(0)
	return lots


## The picture of [param lot]'s part seen from [param from], into the parts'
## pictures ([param lots] and the document's), the work done with it put in
## [param into].
func _part_picture(into: Array, lot: Inventory.Lot, made: Booklet.Lot, extent: Rect2,
		from: Vector3, lots: Dictionary) -> void:
	var key: String = made.key
	# The part is turned rather than the camera moved, so the light falls
	# on the side the reader sees as it falls on every part's top: from the
	# booklet's camera the turned part is the part seen from [param from],
	# and [param extent] frames it.
	var turn: Basis = BookletStudio.basis_for(BookletStudio.FRONT) \
		* BookletStudio.basis_for(from).transposed()
	var stage: BookletStudio.Stage = _studio.stage(
		[[0, lot.part_id, lot.color_code, Transform3D(turn, Vector3.ZERO)]])
	# Twice the page's resolution: a part is small on the page and
	# read closely.
	var pixels: Vector2i = Vector2i((made.size + Vector2(1.0, 1.0)) * px_per_mm * 2.0)
	var scale: float = (made.size.x / maxf(extent.size.x, 0.1)) * px_per_mm * 2.0
	var view := BookletStudio.View.new(BookletStudio.FRONT, extent.get_center(), scale)
	var shot: BookletStudio.Shot = await _studio.shoot(stage, 1, 2, view, pixels,
		_encoded.bind(Color(0, 0, 0, 0)))
	_studio.forget(stage)
	made.size += Vector2(1.0, 1.0)
	_later([shot], func() -> void:
		document.parts[key] = _uri(shot)
		lots[key] = made, into)


## The way [param part_id] faces the reader in its parts box, one of [method
## part_views]: turned over when that shows clearly more of its slanted and
## curved faces ([method telling_faces]) than the usual way does, else the
## usual way. A dish's dome and an inverted slope's slope face down, so they
## are drawn from under them. A slope, a plate, a tile or a jumper is told by
## its top, which the usual way shows.
static func telling_view(part_id: String, part: Lbm.PartMesh) -> Vector3:
	if not _views_of.has(part_id):
		var views: Array[Vector3] = part_views()
		var shown: PackedFloat32Array
		# Set going ahead on a worker (views_ahead): waited for, not worked out
		# again here.
		var going: Array = _views_going.get(part_id, [])
		if not going.is_empty():
			_views_going.erase(part_id)
			WorkerThreadPool.wait_for_task_completion(int(going[0]))
			shown = (going[1] as Array)[0]
		if shown.size() != views.size():
			shown = telling_faces(part)
		_views_of[part_id] = _view_from(shown, part.bounds)
	return _views_of[part_id]


## The way [method telling_faces]' [param shown] says a part of [param bounds]
## faces the reader.
static func _view_from(shown: PackedFloat32Array, bounds: AABB) -> Vector3:
	var views: Array[Vector3] = part_views()
	var best: int = 0
	for n: int in shown.size():
		if shown[n] > shown[best] * 1.001:
			best = n
	var box: Rect2 = BookletStudio.extent([bounds], BookletStudio.FRONT)
	var clearly: bool = shown[best] >= shown[0] * TELLS_MORE \
		and shown[best] - shown[0] >= box.get_area() * TELLS_SHARE
	return views[best] if clearly else views[0]


## The workers' telling views that are done kept as views, their tasks let go:
## every task is waited for once, and a part set going but never asked for
## (views_ahead's guess at a model's parts) would hold its task.
static func settle_views() -> void:
	for part_id: String in _views_going.keys():
		var going: Array = _views_going[part_id]
		if not WorkerThreadPool.is_task_completed(int(going[0])):
			continue
		_views_going.erase(part_id)
		WorkerTasks.collect(int(going[0]))
		var shown: PackedFloat32Array = (going[1] as Array)[0]
		if shown.size() == part_views().size():
			_views_of[part_id] = _view_from(shown, going[2])


## The two ways a part can face the reader in its parts box: as it stands
## in the library, seen as every step sees it (thirty degrees above it), and
## turned over, seen from [constant BELOW] under its side. Low enough under it
## that a black part's outline is its profile: a black dish is a silhouette
## from any side, and only from near level is its outline the dome a round
## plate lacks. Never turned round: a seat turned round showed its back.
static func part_views() -> Array[Vector3]:
	var level: Vector3 = Vector3(BookletStudio.FRONT.x, 0.0, BookletStudio.FRONT.z).normalized()
	return [BookletStudio.FRONT, level * cos(BELOW) + Vector3.DOWN * sin(BELOW)]


## How much of [param part]'s slanted and curved faces each of [method
## part_views] shows: the area of its picture they fill (LDU²), what is in
## front of them hiding them, as it hides the dome of a dish seen from above.
## Flat tops and bottoms and upright sides are left out: a plate, a brick and
## a tile have nothing else, and every part shares them with its
## look-alikes. A dish's dome, a slope and a curve are what tell a part from
## the plain one of its footprint, and so from each other. The picture is
## drawn here, small and on the processor ([constant MEASURED] across), only
## for a part that has such faces.
static func telling_faces(part: Lbm.PartMesh) -> PackedFloat32Array:
	return _telling_faces_of(_arrays_of(part), part.bounds)


## [param part]'s surfaces' arrays, read off the graphics card (the part's own
## are not kept once its meshes are made): the main thread's.
static func _arrays_of(part: Lbm.PartMesh) -> Array:
	var out: Array = []
	for surface: ArrayMesh in part.surfaces:
		out.append(surface.surface_get_arrays(0))
	return out


## The telling views of [param parts] (part id -> PartMesh) not known yet set
## going on the worker threads, each part's arrays read here first, on the main
## thread: a lay-out then waits ([method telling_view]) only for what is not
## done. On the corner shop they were 900 ms of the Booklet's first page, one
## part after another, 25 of its 88 parts drawn small to measure their slants
## at 30 ms each (reds12). Where there are no threads, nothing: each is worked
## out as it is asked for, as before.
static func views_ahead(parts: Dictionary) -> void:
	if not OS.has_feature("threads"):
		return
	settle_views()
	for part_id: String in parts:
		var part: Lbm.PartMesh = parts[part_id]
		if part == null or _views_of.has(part_id) or _views_going.has(part_id):
			continue
		var arrays: Array = _arrays_of(part)
		var bounds: AABB = part.bounds
		var into: Array = [PackedFloat32Array()]
		# Through WorkerTasks, which waits for it as the app quits: straight to
		# the pool, a view set going for a booklet that never opened (File ›
		# New, then Booklet › Page setup on the empty model) kept its lambda
		# there past the scripts, and the app aborted as it quit
		# (questions_look, exit 134; sheetsibs).
		var task: int = WorkerTasks.add(func() -> void:
			into[0] = _telling_faces_of(arrays, bounds), false, "a part's telling view")
		_views_going[part_id] = [task, into, bounds]


## Part id -> [the worker's task, [what it found], its bounds], for [method
## views_ahead]'s parts not yet asked for. The main thread's.
static var _views_going: Dictionary = {}


## [method telling_faces] of a part's [param arrays] and [param bounds]: any
## thread.
static func _telling_faces_of(arrays_list: Array, bounds: AABB) -> PackedFloat32Array:
	var views: Array[Vector3] = part_views()
	var shown := PackedFloat32Array()
	shown.resize(views.size())
	# Every face's corners, three by three, and which are slanted; and the
	# most of them each view could show with nothing in front of them.
	var corners := PackedVector3Array()
	var slanted := PackedByteArray()
	var toward: Array[Vector3] = []
	for from: Vector3 in views:
		toward.append(from.normalized())
	var most: float = 0.0
	var could := PackedFloat32Array()
	could.resize(views.size())
	for arrays: Array in arrays_list:
		if arrays.size() <= Mesh.ARRAY_INDEX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] \
			if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count: int = order.size() if not order.is_empty() else points.size()
		for t: int in range(0, count - 2, 3):
			var a: Vector3 = points[order[t] if not order.is_empty() else t]
			var b: Vector3 = points[order[t + 1] if not order.is_empty() else t + 1]
			var c: Vector3 = points[order[t + 2] if not order.is_empty() else t + 2]
			var face: Vector3 = (b - a).cross(c - a)
			var size: float = face.length()
			if size < 1e-6:
				continue
			var up: float = absf(face.y) / size
			var tells: bool = up < FLAT and up > UPRIGHT
			if tells:
				for n: int in views.size():
					could[n] += absf(face.dot(toward[n])) * 0.5
			corners.append(a)
			corners.append(b)
			corners.append(c)
			slanted.append(1 if tells else 0)
	for n: int in views.size():
		most = maxf(most, could[n])
	# A part whose slanted faces could not fill enough of any picture to
	# turn it for ([constant TELLS_SHARE]) is not drawn: most parts.
	if most < BookletStudio.extent([bounds], BookletStudio.FRONT).get_area() * TELLS_SHARE:
		return shown
	for n: int in views.size():
		var turn: Basis = BookletStudio.basis_for(views[n])
		var frame: Rect2 = BookletStudio.extent([bounds], views[n])
		var pixel: float = maxf(frame.size.x, frame.size.y) / MEASURED
		if pixel <= 0.0:
			continue
		var wide: int = int(ceil(frame.size.x / pixel)) + 1
		var high: int = int(ceil(frame.size.y / pixel)) + 1
		# Nearest first: z runs back towards the camera.
		var near := PackedFloat32Array()
		near.resize(wide * high)
		near.fill(-INF)
		var what := PackedByteArray()
		what.resize(wide * high)
		for f: int in slanted.size():
			var p: Array[Vector3] = []
			for k: int in 3:
				var point: Vector3 = corners[f * 3 + k]
				p.append(Vector3((point.dot(turn.x) - frame.position.x) / pixel,
					(point.dot(turn.y) - frame.position.y) / pixel, point.dot(turn.z)))
			var area: float = (p[1].x - p[0].x) * (p[2].y - p[0].y) \
				- (p[2].x - p[0].x) * (p[1].y - p[0].y)
			if absf(area) < 1e-9:
				continue
			var x0: int = maxi(0, int(ceil(minf(p[0].x, minf(p[1].x, p[2].x)) - 0.5)))
			var x1: int = mini(wide - 1, int(floor(maxf(p[0].x, maxf(p[1].x, p[2].x)) - 0.5)))
			var y0: int = maxi(0, int(ceil(minf(p[0].y, minf(p[1].y, p[2].y)) - 0.5)))
			var y1: int = mini(high - 1, int(floor(maxf(p[0].y, maxf(p[1].y, p[2].y)) - 0.5)))
			for y: int in range(y0, y1 + 1):
				for x: int in range(x0, x1 + 1):
					var at := Vector2(x + 0.5, y + 0.5)
					var w0: float = ((p[1].x - at.x) * (p[2].y - at.y) - (p[2].x - at.x) * (p[1].y - at.y)) / area
					var w1: float = ((p[2].x - at.x) * (p[0].y - at.y) - (p[0].x - at.x) * (p[2].y - at.y)) / area
					var w2: float = 1.0 - w0 - w1
					if w0 < 0.0 or w1 < 0.0 or w2 < 0.0:
						continue
					var z: float = w0 * p[0].z + w1 * p[1].z + w2 * p[2].z
					var cell: int = y * wide + x
					if z > near[cell]:
						near[cell] = z
						what[cell] = 1 + slanted[f]
		var seen: int = 0
		for cell: int in what.size():
			if what[cell] == 2:
				seen += 1
		shown[n] = seen * pixel * pixel
	return shown


## The parts list at the end, by colour: the whites, the greys and black,
## then the colours round the wheel, then the clear ones; within a
## colour, small parts first.
func _inventory(stock: Inventory, lots: Dictionary) -> Array[Booklet.Lot]:
	var listed: Array[Booklet.Lot] = []
	var rank: Dictionary = {}
	for lot: Inventory.Lot in stock.lots:
		var key: String = "%s:%d" % [lot.part_id, lot.color_code]
		if not lots.has(key):
			continue
		listed.append(lots[key])
		var colour: PartLibrary.BrickColor = library.color(lot.color_code)
		var order: float = 9.0
		if colour != null:
			var c: Color = colour.rgb
			if colour.is_transparent():
				order = 3.0 + c.h
			elif c.s < 0.18:
				order = 1.0 - c.v
			else:
				order = 2.0 + c.h
		rank[key] = [order, lot.color_code]
	listed.sort_custom(func(a: Booklet.Lot, b: Booklet.Lot) -> bool:
		var ra: Array = rank[a.key]
		var rb: Array = rank[b.key]
		if ra[1] != rb[1]:
			if not is_equal_approx(float(ra[0]), float(rb[0])):
				return float(ra[0]) < float(rb[0])
			return int(ra[1]) < int(rb[1])
		var area_a: float = a.size.x * a.size.y
		var area_b: float = b.size.x * b.size.y
		if not is_equal_approx(area_a, area_b):
			return area_a < area_b
		return a.part_id < b.part_id)
	return listed


func _lots_of(ids: PackedInt64Array, lots: Dictionary, times: int = 1) -> Array[Booklet.Lot]:
	var counts: Dictionary = {}
	var order: Array[String] = []
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		# A hose laid along a bend is the one hose, not its rings.
		var key: String = _stock.key_of(brick)
		if key.is_empty():
			continue
		if not counts.has(key):
			order.append(key)
		counts[key] = int(counts.get(key, 0)) + times
	var out: Array[Booklet.Lot] = []
	for key: String in order:
		if not lots.has(key):
			continue
		var source: Booklet.Lot = lots[key]
		var lot := Booklet.Lot.new()
		lot.key = key
		lot.part_id = source.part_id
		lot.name = source.name
		lot.colour = source.colour
		lot.element = source.element
		lot.size = source.size
		lot.count = int(counts[key])
		lot.place = source.place
		out.append(lot)
	# Biggest first, as a box is filled: the 2 x 4 before the 1 x 1.
	out.sort_custom(func(a: Booklet.Lot, b: Booklet.Lot) -> bool:
		return a.size.x * a.size.y > b.size.x * b.size.y)
	return out


# -- steps ---------------------------------------------------------------------


func _entries(steps: Array[Instructions.Step], lots: Dictionary) -> Array[Booklet.Entry]:
	var entries: Array[Booklet.Entry] = []
	var rank: int = 0
	var pending: Array[Instructions.Step] = []
	for index: int in steps.size():
		var step: Instructions.Step = steps[index]
		var from: int = rank + 1
		rank += step.brick_ids.size()
		_ranks[index] = [from, rank]
		if step.in_callout():
			pending.append(step)
			continue
		var entry := Booklet.Entry.new()
		entry.number = step.number
		entry.number_scale = _sheet.number_scale()
		entry.awkward = step.unsupported
		entry.section = step.section
		# Its name and the one of the step it starts (Step.called).
		entry.name = step.called()
		entry.set_meta("step", index)
		# A section's hidden colour goes where the section starts: its
		# banner (Booklet.lay_out puts one on the step that starts it).
		if not marks.is_empty() and step.section != _section:
			_section = step.section
			var said: String = _section.capitalize() if _section.begins_with("part ") \
				else _section
			# A group joined from several sections shows in each one's banner.
			var here: Dictionary = {}
			for mark: Dictionary in marks.values():
				var label: String = str(mark["label"])
				if here.has(label) or not said in (mark.get("sections", [label]) as Array):
					continue
				here[label] = true
				_marked[label] = true
				entry.marks.append(mark)
		if step.unsupported:
			entry.note = "Hold this in place: it rests on nothing until the next step."
		var own: Dictionary = _look(entry, step)
		if step.attaches():
			var first: int = int(_ranks[index - pending.size()][0]) if not pending.is_empty() else from
			_ranks[index] = [first, rank]
			entry.callout = _callout(step, pending, lots, index - pending.size())
			entry.lots = _lots_of(step.copies[0], lots, step.copies.size())
			# An author's step puts on its own parts with the sub-assembly.
			entry.lots.append_array(_lots_of(step.brick_ids, lots))
			if not marks.is_empty():
				var built: PackedInt64Array = step.brick_ids.duplicate()
				for one: Instructions.Step in pending:
					built.append_array(one.brick_ids)
				entry.callout.marks = _marks_in(built, {})
				entry.marks.append_array(_marks_in(built, _marked))
			pending.clear()
		else:
			entry.lots = _lots_of(step.brick_ids, lots)
			if not marks.is_empty():
				entry.marks.append_array(_marks_in(step.brick_ids, _marked))
		_colour_guide(entry, own)
		if own.get("pull") is Dictionary:
			entry.pull = own["pull"]
		if own.has("parts") and not bool(own["parts"]):
			entry.lots.clear()
		entries.append(entry)
	_actual_guides(entries)
	return entries


## The look its designer gave [param step] (BookletLooks), put on [param
## entry]: the view, the zoom, the size and the page. Returns the step's
## own look, {} for a step worked out here.
func _look(entry: Booklet.Entry, step: Instructions.Step) -> Dictionary:
	if step.authored_step < 0:
		return {}
	var section: String = step.authored_in
	var own: Dictionary = BookletLooks.of(_world, section, step.authored_step)
	entry.look = BookletLooks.key(BookletLooks.definition_of(section), step.authored_step)
	entry.zoom = clampf(float(own.get("zoom", 1.0)), 0.25, 4.0)
	entry.size = clampf(float(own.get("size", 1.0)), 0.4, 3.0)
	entry.page_break = str(own.get("page", ""))
	# The page it starts locked, or frozen on the page it kept (pagetools).
	entry.lock = int(own.get("lock", 0))
	if own.get("freeze") is Dictionary:
		entry.own_sheet = BookletLooks.page_sheet(_sheet, own["freeze"])
		entry.number_scale = entry.own_sheet.number_scale()
	_hand_look(entry, step)
	entry.sign_off = not bool(own.get("sign", true))
	var turn: Dictionary = BookletLooks.turn_at(_world, section, step.authored_step)
	if not turn.is_empty():
		entry.fixed = true
		entry.from = BookletLooks.direction(turn)
		entry.turn = BookletLooks.roll(turn)
	return own


## What its designer placed on [param step]'s page (BookletLooks "place",
## "notes", "arrows" and the room they were placed in), put on [param entry].
func _hand_look(entry: Booklet.Entry, step: Instructions.Step) -> void:
	if step.authored_step < 0:
		return
	var own: Dictionary = BookletLooks.of(_world, step.authored_in, step.authored_step)
	entry.look = BookletLooks.key(BookletLooks.definition_of(step.authored_in), step.authored_step)
	entry.place = own.get("place", {})
	entry.notes = own.get("notes", [])
	entry.drawn_arrows = own.get("arrows", [])
	entry.room = BookletLooks.rect_of(own["panel"]) if own.has("panel") else Rect2()


## The groups whose hidden colour has gone in by now, by label, and the
## section the steps are in.
var _marked: Dictionary = {}
var _section: String = ""


## The marks of the hidden colours [param ids] are in, each group once;
## those in [param shown] already are left out, and the rest added to it.
func _marks_in(ids: PackedInt64Array, shown: Dictionary) -> Array:
	var out: Array = []
	var here: Dictionary = {}
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick == null or not marks.has(brick.color_code):
			continue
		var mark: Dictionary = marks[brick.color_code]
		var label: String = str(mark["label"])
		if shown.has(label) or here.has(label):
			continue
		here[label] = true
		out.append(mark)
	for label: String in here:
		shown[label] = true
	return out


## [param entry]'s colour guide, when its look ([param own]) or the
## booklet's asks for one: each colour of its parts box, once, in its order.
func _colour_guide(entry: Booklet.Entry, own: Dictionary) -> void:
	entry.colours.clear()
	var wanted: bool = bool(own["colours"]) if own.has("colours") \
		else bool(BookletLooks.booklet(_world).get("colours_all", false))
	if not wanted:
		return
	var seen: Dictionary = {}
	for lot: Booklet.Lot in entry.lots:
		var code: int = lot.key.get_slice(":", 1).to_int()
		if seen.has(code):
			continue
		seen[code] = true
		var colour: PartLibrary.BrickColor = library.color(code)
		entry.colours.append({"name": lot.colour if not lot.colour.is_empty() else str(code),
			"rgb": "#" + (colour.rgb.to_html(false) if colour != null else "888888")})


## The 1:1 guides, in the order the parts go in: a Technic axle or a
## straight beam the first time its length is used, as a Technic booklet
## draws one; or, where a step's look says (BookletLooks "actual_size"),
## none, every axle and beam of the step, or the parts it names. A
## sub-assembly built on pages of its own has them on its own steps; one
## built in a callout box, on the step that puts it on, whose parts box
## lists its parts.
func _actual_guides(entries: Array[Booklet.Entry]) -> void:
	var seen: Dictionary = {}
	for entry: Booklet.Entry in entries:
		if entry.callout != null and (entry.callout.own_pages
				or not Booklet._fits_inline(entry.callout, _sheet)):
			for sub: Booklet.Entry in entry.callout.steps:
				_actual_for(sub, seen)
		_actual_for(entry, seen)


func _actual_for(entry: Booklet.Entry, seen: Dictionary) -> void:
	entry.actual.clear()
	var asked: Variant = null
	if not entry.look.is_empty():
		asked = BookletLooks.of(_world, entry.look.get_slice("|", 0),
			entry.look.get_slice("|", 1).to_int()).get("actual_size")
	for lot: Booklet.Lot in entry.lots:
		var part: String = lot.part_id.to_lower()
		var studs: float = actual_studs(_name_of(lot.part_id))
		var first: bool = studs > 0.0 and not seen.has(part)
		if studs > 0.0:
			seen[part] = true
		var wanted: bool = first
		if asked is Array:
			wanted = part in (asked as Array)
		elif asked != null:
			wanted = bool(asked) and studs > 0.0
		if wanted and not asked is Array and not _straight(lot.part_id, studs):
			continue
		if not wanted or entry.actual.any(func(one: Dictionary) -> bool:
				return str(one["part"]) == part):
			continue
		var guide: Dictionary = _actual_pose(lot, studs)
		if not guide.is_empty():
			entry.actual.append(guide)


## Whether [param part_id] is a straight bar [param studs] long, as an
## axle or a beam is, which a ruler laid on its guide reads true: its
## longest side the length within a hair, the other two no thicker than a
## beam. A liftarm with a pin standing out of it is drawn as an L, and is
## given no guide unless it is asked for.
func _straight(part_id: String, studs: float) -> bool:
	var mesh: Lbm.PartMesh = library.mesh_for(part_id)
	if mesh == null:
		return false
	var size: Array = [mesh.bounds.size.x, mesh.bounds.size.y, mesh.bounds.size.z]
	size.sort()
	return absf(float(size[2]) - studs * 20.0) <= 4.5 and float(size[1]) <= 22.0


func _name_of(part_id: String) -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part_id)
	return info.name.strip_edges() if info != null else ""


static var _axle := RegEx.create_from_string(
	"^Technic Axle\\s+(\\d+(?:\\.\\d+)?)(?:\\s+(?:with Stop|Notched|Threaded|with Stud|with Middle Cylindrical Stop)|$)")
static var _beam := RegEx.create_from_string(
	"^Technic Beam\\s+(\\d+)(?:\\s+x\\s+0\\.5)?(?:\\s+Liftarm)?(?:\\s+with\\s.*)?$")


## How long a Technic axle or a straight beam is, in studs, from its name
## ("Technic Axle  4", "Technic Beam  7"): what a 1:1 guide says in its
## ring. 0 for any other part, and for one shorter than two.
static func actual_studs(name: String) -> float:
	var found: RegExMatch = _axle.search(name)
	if found == null and not name.contains("Bent") and not name.contains("Offset"):
		found = _beam.search(name)
	if found == null:
		return 0.0
	var studs: float = found.get_string(1).to_float()
	return studs if studs >= 2.0 else 0.0


## Pixels a millimetre a 1:1 guide's picture is drawn at: fine enough that
## its ink line adds a twentieth of a millimetre at each end.
const ACTUAL_PX := 16.0
## How far up a 1:1 guide is seen from, about its length, which keeps the
## length across the picture and shows the part's top as well.
const ACTUAL_TILT := 20.0


## How [param lot]'s part is drawn for its 1:1 guide: laid along the
## picture (its longest side across, a beam's holes towards the reader),
## seen from a little above, at its real length: [param studs] studs of 8
## mm, which the catalogue's shape is a hair shorter than (an axle 4 is 79
## LDU, its ends drawn back half an LDU so two read apart end to end). 0
## studs: its length rounded to the nearest stud. {part, name, studs,
## id, colour, basis, from, centre, mm (mm an LDU), size (mm)}, or {}.
func _actual_pose(lot: Booklet.Lot, studs: float) -> Dictionary:
	var mesh: Lbm.PartMesh = library.mesh_for(lot.part_id)
	if mesh == null:
		return {}
	var size: Vector3 = mesh.bounds.size
	var long: int = 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
	var others: Array[int] = [(long + 1) % 3, (long + 2) % 3]
	# A beam's holes go through its thinner side, or, where the two are
	# within a hair (a thick beam's 20 against its 18 drawn back), the
	# side that is not drawn back.
	var a: float = size[others[0]]
	var b: float = size[others[1]]
	var through: int = (others[0] if a > b else others[1]) if absf(a - b) <= 2.5 \
		else (others[0] if a < b else others[1])
	var other: int = others[0] if through == others[1] else others[1]
	var images: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	images[long] = Vector3.RIGHT
	images[through] = Vector3.BACK
	images[other] = Vector3.UP
	var basis := Basis(images[0], images[1], images[2])
	if basis.determinant() < 0.0:
		images[other] = Vector3.DOWN
		basis = Basis(images[0], images[1], images[2])
	var length: float = maxf(size[long], 1.0)
	if studs <= 0.0:
		studs = maxf(1.0, roundf(length / 20.0))
	var from := Vector3(0.0, sin(deg_to_rad(ACTUAL_TILT)), cos(deg_to_rad(ACTUAL_TILT)))
	var extent: Rect2 = BookletStudio.extent([Transform3D(basis) * mesh.bounds], from)
	var mm: float = 0.4 * studs * 20.0 / length
	var said: String = str(int(studs)) if is_equal_approx(studs, roundf(studs)) else str(studs)
	return {"part": lot.part_id.to_lower(), "id": lot.part_id, "name": lot.name if not lot.name.is_empty()
		else lot.part_id, "studs": said, "colour": lot.key.get_slice(":", 1).to_int(),
		"basis": basis, "from": from, "centre": extent.get_center(), "mm": mm,
		"size": extent.size * mm + Vector2(1.2, 1.2), "image": ""}


## Each of [param entry]'s 1:1 guides drawn, into [param into] as [method
## _draw]'s pictures are.
func _draw_actual(into: Array, entry: Booklet.Entry) -> void:
	for guide: Dictionary in entry.actual:
		var stage: BookletStudio.Stage = _studio.stage([[0, str(guide["id"]),
			int(guide["colour"]), Transform3D(guide["basis"] as Basis)]])
		var size: Vector2 = guide["size"]
		var view := BookletStudio.View.new(guide["from"], guide["centre"],
			float(guide["mm"]) * ACTUAL_PX)
		var shot: BookletStudio.Shot = await _studio.shoot(stage, 1, 2, view,
			Vector2i((size * ACTUAL_PX).round()), _encoded.bind(Color.WHITE))
		_studio.forget(stage)
		_later([shot], func() -> void:
			guide["image"] = _uri(shot)
			# Its outline is drawn half outside the part: the picture made a
			# hair smaller, so a ruler reads the outline's ends at the length.
			var across: float = _ink_across(shot.image) if shot.image != null else 0.0
			if across > 0.0:
				guide["fit"] = clampf(str(guide["studs"]).to_float() * 8.0 * ACTUAL_PX / across, 0.9, 1.1), into)


## How far across [param image], laid on white, a ruler reads the part
## drawn in it, in pixels: from its first column with ink in it to its
## last, a column with two pixels darker than three-quarters white.
static func _ink_across(image: Image) -> float:
	var ends: Array[int] = []
	var width: int = image.get_width()
	for way: Array in [range(width), range(width - 1, -1, -1)]:
		for x: int in way:
			var dark: int = 0
			for y: int in image.get_height():
				var colour: Color = image.get_pixel(x, y)
				if colour.a * colour.get_luminance() + 1.0 - colour.a < 0.75:
					dark += 1
			if dark >= 2:
				ends.append(x)
				break
	return float(ends[1] - ends[0] + 1) if ends.size() == 2 and ends[1] >= ends[0] else 0.0


## A callout's own stage — the first copy, in the order its steps build
## it — and its steps as entries.
func _callout(attach: Instructions.Step, built: Array[Instructions.Step],
		lots: Dictionary, first: int = -1) -> Booklet.Callout:
	var callout := Booklet.Callout.new()
	callout.name = attach.assembly
	callout.times = attach.times
	var unit: String = BookletLooks.attached(_world, attach, attach.authored_in)
	callout.own_pages = not unit.is_empty() and not BookletLooks.callout_on(_world, unit)
	callout.preview = bool(BookletLooks.of(_world, attach.authored_in, attach.authored_step)
		.get("preview", true))
	var order: Array = []
	var spans: Array = []
	for step: Instructions.Step in built:
		var from: int = order.size() + 1
		for brick_id: int in step.shown_ids:
			order.append(_entry_of(brick_id))
		spans.append([from, order.size()])
	var stage: BookletStudio.Stage = _stage(order)
	_stages.append(stage)
	callout.from = _facing(attach)
	var boxes: Array = []
	for brick_id: int in attach.copies[0]:
		boxes.append(_box(brick_id))
	callout.subject = BookletStudio.extent(boxes, callout.from)
	for at: int in built.size():
		var entry := Booklet.Entry.new()
		entry.number = at + 1
		entry.number_scale = _sheet.number_scale()
		entry.in_callout = true
		entry.from = callout.from
		entry.subject = callout.subject
		entry.lots = _lots_of(built[at].shown_ids, lots)
		# Printed where it has a page of its own, not in a callout's box.
		entry.name = built[at].called()
		if first >= 0:
			entry.set_meta("step", first + at)
		# Laid out by hand when it has pages of its own: what its designer
		# placed on its page, as a step of the model's (its zoom and size are
		# the callout's own).
		_hand_look(entry, built[at])
		_colour_guide(entry, BookletLooks.of(_world, built[at].authored_in,
			built[at].authored_step))
		# Posed apart: turned as its designer turned this step of the
		# sub-model (its 0 ROTSTEP), held for the steps after it as a turn
		# of the model's is, from the way the callout faces, and framed on
		# the assembly as seen from there. Every step had the callout's
		# facing, whatever its file said.
		var turn: Dictionary = BookletLooks.turn_at(_world, built[at].authored_in,
			built[at].authored_step)
		if not turn.is_empty():
			entry.fixed = true
			entry.from = BookletLooks.direction(turn, callout.from)
			entry.turn = BookletLooks.roll(turn, callout.from)
			entry.subject = BookletStudio.extent(boxes, entry.from, entry.turn)
		elif not _own_turns:
			# Turned over where its parts go on from below, as the model's
			# steps are (_turn_over), on what the callout has built so far.
			if _goes_on(int(spans[at][0]), int(spans[at][1]), stage, order) < 0:
				entry.turn = BookletLooks.roll(OVER_TURN, callout.from)
				entry.subject = BookletStudio.extent(boxes, entry.from, entry.turn)
		# The turn sign where it is turned from its step before, as on the
		# model's pages.
		entry.sign_off = not bool(BookletLooks.of(_world, built[at].authored_in,
			built[at].authored_step).get("sign", true))
		_sign(entry, at > 0 and _turned_between(callout.steps[at - 1], entry),
			at > 0 and _flipped_between(callout.steps[at - 1], entry))
		callout.steps.append(entry)
	_callouts[callout] = [stage, spans]
	return callout


## Which way to look at a sub-assembly: as it sits in the model, except a
## figure, which is looked at in the face.
func _facing(attach: Instructions.Step) -> Vector3:
	if not attach.figure:
		return BookletStudio.FRONT
	var bricks: Array = []
	for brick_id: int in attach.copies[0]:
		bricks.append(_world.get_brick(brick_id))
	var frame: Variant = Minifig.frame_of(bricks, library)
	if not (frame is Transform3D):
		return BookletStudio.FRONT
	var facing: Vector3 = (frame as Transform3D).basis.z
	var yaw: float = atan2(facing.x, facing.z)
	return BookletStudio.FRONT.rotated(Vector3.UP, yaw)


## From the front, unless this step's new parts cannot be seen from there
## and can from the back. A real booklet turns the model round with a
## sign, and turns it back with another; so does this, and it stays
## turned while the back is still where the work is.
##
## For [param entries] from [param from] up to [param upto], after those
## before them: the pages are laid out and drawn as the views are chosen,
## so the first is read while the last are still to be seen (_make).
func _choose_views(entries: Array[Booklet.Entry], from: int, upto: int) -> void:
	# Reached after the last page's pictures were waited for: what turns over
	# is read from the model, which may be another now ([member bound]).
	if _stopped():
		return
	_turn_over(entries, from, upto)
	if dry:
		for index: int in range(from, upto):
			var entry: Booklet.Entry = entries[index]
			if not entry.fixed:
				entry.from = BookletStudio.FRONT
				entry.turn = OVER if _over_of.has(entry) else Basis.IDENTITY
			_sign(entry, index > 0 and _turned_from_before(entry),
				index > 0 and _flipped_from_before(entry))
			_before = entry.from
			_before_turn = entry.turn
		return
	var last: int = -1
	for number: Variant in only:
		last = maxi(last, int(number))
	# Every step is measured from the front: from there when it is seen from
	# the front, and to turn back to when it is turned round. So all of them
	# are, first, many at once (BookletStudio.measure_all), and from the back
	# those the front shows too little of; the rest from the back as the
	# walk below comes to them. The walk is the one it was, step by step.
	var asks: Array = []
	var keys: Array = []
	for index: int in range(from, upto):
		var entry: Booklet.Entry = entries[index]
		if entry.fixed or _over_of.has(entry) or last >= 0 and entry.number > last:
			continue
		asks.append(_ask(_where(entry), BookletStudio.FRONT))
		keys.append([entry, BookletStudio.FRONT])
	await _measure(asks, keys, _seen)
	if _stopped():
		return
	asks.clear()
	keys.clear()
	for index: int in range(from, upto):
		var entry: Booklet.Entry = entries[index]
		if not _over_of.has(entry) and float(_seen.get([entry, BookletStudio.FRONT], 1.0)) < 0.4:
			asks.append(_ask(_where(entry), BookletStudio.BACK))
			keys.append([entry, BookletStudio.BACK])
	await _measure(asks, keys, _seen)
	for index: int in range(from, upto):
		var entry: Booklet.Entry = entries[index]
		if _stopped():
			return
		# Past the steps being drawn: seen as laid out, from the front.
		if last >= 0 and entry.number > last:
			if not entry.fixed:
				entry.from = BookletStudio.FRONT
				entry.turn = OVER if _over_of.has(entry) else Basis.IDENTITY
			continue
		# Turned over: its parts all go on from below ([method _turn_over]).
		# Seen from the front, the model rolled over, as 7140's author turns
		# a cart for the dishes under it.
		if _over_of.has(entry):
			entry.from = BookletStudio.FRONT
			entry.turn = OVER
			_sign(entry, index > 0 and _turned_from_before(entry),
				index > 0 and _flipped_from_before(entry))
			_before = entry.from
			_before_turn = entry.turn
			measured.append({"what": "view of step %d" % entry.number, "seen": -1.0,
				"other": -1.0, "turned": entry.turned, "over": true})
			continue
		# Seen the way its designer set it: turned where the turn is more
		# than a glance round from the step before.
		if entry.fixed:
			# The first step is where the reader starts: nothing to turn from.
			_sign(entry, index > 0 and _turned_from_before(entry),
				index > 0 and _flipped_from_before(entry))
			_before = entry.from
			_before_turn = entry.turn
			_turned_to = BookletStudio.FRONT
			measured.append({"what": "view of step %d" % entry.number, "seen": -1.0,
				"other": -1.0, "turned": entry.turned, "fixed": true})
			continue
		var other: Vector3 = BookletStudio.BACK if _turned_to == BookletStudio.FRONT \
			else BookletStudio.FRONT
		var here: float = await _seen_from(entry, _turned_to)
		var turn: bool = false
		var there: float = -1.0
		if here < 0.4:
			there = await _seen_from(entry, other)
			turn = there > here + 0.25
		elif _turned_to == BookletStudio.BACK:
			# Turned round: back to the front as soon as the front shows
			# the work as well.
			there = await _seen_from(entry, other)
			turn = there >= 0.7
		measured.append({"what": "view of step %d" % entry.number, "seen": here,
			"other": there, "turned": turn})
		if turn:
			_turned_to = other
		entry.from = _turned_to
		_sign(entry, turn or _turned_from_before(entry), _flipped_from_before(entry))
		_before = entry.from
		_before_turn = entry.turn


## LDraw's ROTSTEP 0 0 180: the model rolled over about its front-to-back
## axis, its underside up (BookletLooks.roll).
const OVER_TURN := {"turn": [0.0, 0.0, 180.0], "how": "REL"}
static var OVER: Basis = BookletLooks.roll(OVER_TURN)
## How near straight up or down a way in is to say a part goes on from
## above or below: within 45 degrees.
const STRAIGHT_IN := 0.7


## Which of [param entries], from [param from] up to [param upto], are drawn
## turned over, into [member _over_of]: as a LEGO® booklet turns the model
## for parts that go into its underside, so the reader sees where each goes.
## A step is turned over when a part of it goes on from below what was built
## before it and none from above, and turns back at the next step that does
## not. Which way a part goes on is what its stud joints face
## ([method _stud_way]): a dish's stud pressed up into a plate's underside
## goes on from below; a brick's tubes pressed down onto studs from above.
## Held through steps with no stud joints (pins, axles), the turn ran on for
## hundreds of a Technic model's steps its author drew upright, and every
## shorter hold agreed with authors less often than none (ROADMAP 7). Only
## where the model has no turns of its author's: a ROTSTEP anywhere says
## where its author wants the model turned.
func _turn_over(entries: Array[Booklet.Entry], from: int, upto: int) -> void:
	if _own_turns:
		return
	for index: int in range(from, upto):
		var entry: Booklet.Entry = entries[index]
		if entry.fixed or entry.in_callout or not entry.has_meta("step"):
			continue
		var span: Array = _ranks[int(entry.get_meta("step"))]
		if _goes_on(int(span[0]), int(span[1]), _main, _order) < 0:
			_over_of[entry] = true


## Whether the bricks ranked [param first] to [param last] on [param stage]
## ([param order] its entries), a step's, go on from below what is ranked
## before them (-1: one does and none from above), from above (1: one does),
## or neither (0: sideways, or onto nothing): [method _stud_way] each.
func _goes_on(first: int, last: int, stage: BookletStudio.Stage, order: Array) -> int:
	var below: bool = false
	last = mini(last, stage.boxes.size())
	for rank: int in range(first, last + 1):
		var way: int = _stud_way(rank, first, last, stage, order)
		if way > 0:
			return 1
		below = below or way < 0
	return -1 if below else 0


## The steps [method _turn_over] turned over.
var _over_of: Dictionary = {}
## The model has turns of its author's (BookletLooks.any_turn).
var _own_turns: bool = false


## Where the walk of [method _choose_views] has got to: the way the model
## faces, the view of the step before, and every measure so far, by
## [entry, from].
var _turned_to: Vector3 = BookletStudio.FRONT
var _before: Vector3 = BookletStudio.FRONT
var _before_turn: Basis = Basis.IDENTITY
var _seen: Dictionary = {}


## How much of [param entry]'s new parts [param from] shows: as measured
## already, or measured now.
func _seen_from(entry: Booklet.Entry, from: Vector3) -> float:
	if not _seen.has([entry, from]):
		await _measure([_ask(_where(entry), from)], [[entry, from]], _seen)
	return float(_seen.get([entry, from], -1.0))


## Measure [param asks] (BookletStudio.measure_all), a few frames' worth at
## a time, into [param seen] under [param keys].
func _measure(asks: Array, keys: Array, seen: Dictionary) -> void:
	const AT_ONCE := 48
	for from: int in range(0, asks.size(), AT_ONCE):
		await _idle_turn()
		if _stopped():
			return
		var some: Array = await _studio.measure_all(asks.slice(from, from + AT_ONCE))
		for index: int in some.size():
			seen[keys[from + index]] = some[index]


## What [method BookletStudio.measure_all] is asked for how much of a
## step's new parts [param from] shows: [param where] as [method _where]
## gives it.
func _ask(where: Array, from: Vector3) -> Array:
	var stage: BookletStudio.Stage = where[0]
	var extent: Rect2 = _extent_upto(stage, int(where[2]), from)
	var size := Vector2i(360, 270)
	var scale: float = minf(size.x * 0.9 / maxf(extent.size.x, 1.0),
		size.y * 0.9 / maxf(extent.size.y, 1.0))
	var view := BookletStudio.View.new(from, extent.get_center(), scale)
	return [stage, int(where[2]), int(where[1]), view, size]


## BookletStudio.extent of the first [param upto] boxes of [param stage]
## from [param from], read off the extents of every first so many, worked
## out once: each in turn over all the boxes before it was a castle's 400
## steps times its 2,500 boxes.
func _extent_upto(stage: BookletStudio.Stage, upto: int, from: Vector3) -> Rect2:
	var key: Array = [stage, from]
	if not _prefixes.has(key):
		var turn: Basis = BookletStudio.basis_for(from)
		var lows := PackedVector2Array()
		var highs := PackedVector2Array()
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		lows.append(low)
		highs.append(high)
		# The corners as BookletStudio.extent takes them, so the answer is its
		# to the last bit.
		for box: AABB in stage.boxes:
			for n: int in 8:
				var corner: Vector3 = box.position + Vector3(
					box.size.x if n & 1 else 0.0,
					box.size.y if n & 2 else 0.0,
					box.size.z if n & 4 else 0.0)
				var at := Vector2(corner.dot(turn.x), corner.dot(turn.y))
				low = low.min(at)
				high = high.max(at)
			lows.append(low)
			highs.append(high)
		_prefixes[key] = [lows, highs]
	var both: Array = _prefixes[key]
	var at: int = clampi(upto, 0, stage.boxes.size())
	var low: Vector2 = (both[0] as PackedVector2Array)[at]
	var high: Vector2 = (both[1] as PackedVector2Array)[at]
	if low.x > high.x:
		return Rect2()
	return Rect2(low, high - low)


## Stage and view -> the extents of its first so many boxes ([method
## _extent_upto]).
var _prefixes: Dictionary = {}


## The turn sign on [param entry] where it is [param due], unless its
## designer took it off (BookletLooks "sign"); [member Booklet.Entry
## .sign_off] then says it was due and is off, for the page editor to offer
## it back.
static func _sign(entry: Booklet.Entry, due: bool, over: bool = false) -> void:
	var off: bool = entry.sign_off
	entry.turned = due and not off
	entry.sign_off = due and off
	if not due:
		entry.sign_off = false
	# Turned over rather than round: the flip sign (Booklet._flip_sign).
	entry.flipped = entry.turned and over


## How far round, and how far up or down, the view may move from one step
## to the next before the builder is told to turn the model: from these on,
## a LEGO booklet shows its turn sign, and so does this one (60° or more
## round, the seller's rule Studio's flip indicator keeps; sellerbook 12-10).
const TURN_ROUND := 60.0
const TURN_OVER := 45.0
## A hair under a whole degree's worth, so 60° worked out as 59.99999 is 60.
const ANGLE_SLACK := 1.0e-4


## Whether a step seen from [param to] after one seen from [param from] is
## the model turned: TURN_ROUND degrees round or more, or more than
## TURN_OVER degrees up or down (turned over, to work underneath).
static func _round_from(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if from.length() < 0.01 or to.length() < 0.01:
		return false
	var pitch: float = absf(asin(clampf(to.normalized().y, -1.0, 1.0))
		- asin(clampf(from.normalized().y, -1.0, 1.0)))
	if pitch > deg_to_rad(TURN_OVER):
		return true
	if a.length() < 0.01 or b.length() < 0.01:
		return false
	return absf(a.angle_to(b)) >= deg_to_rad(TURN_ROUND) - ANGLE_SLACK


## Whether [param now] is drawn upside down from [param was]: which way is up
## in the picture, on the model as it stands, more than a right angle from
## the step before's. The model rolled over (OVER, an author's ROTSTEP
## roll): the flip sign, not the turn sign.
static func _flipped_between(was: Booklet.Entry, now: Booklet.Entry) -> bool:
	if was.turn == now.turn:
		return false
	var a: Basis = BookletStudio.basis_for(was.from, was.turn)
	var b: Basis = BookletStudio.basis_for(now.from, now.turn)
	return a.y.angle_to(b.y) > PI * 0.5


## [method _flipped_between] the step before, as [method _turned_from_before].
func _flipped_from_before(entry: Booklet.Entry) -> bool:
	var before := Booklet.Entry.new()
	before.from = _before
	before.turn = _before_turn
	return _flipped_between(before, entry)


## Whether [param entry] is drawn turned from the step before it, seen
## from [member _before] with the model turned by [member _before_turn]
## ([method _turned_between]).
func _turned_from_before(entry: Booklet.Entry) -> bool:
	var before := Booklet.Entry.new()
	before.from = _before
	before.turn = _before_turn
	return _turned_between(before, entry)


## Whether [param now] is drawn turned from [param was]: round, up or down
## past the sign's angles ([method _round_from]), or turned over, where
## which way is up in the picture changes.
static func _turned_between(was: Booklet.Entry, now: Booklet.Entry) -> bool:
	if was.turn == now.turn:
		return _round_from(was.from, now.from)
	# Where the eye is, and which way is up in the picture, on the model as
	# it stands.
	var a: Basis = BookletStudio.basis_for(was.from, was.turn)
	var b: Basis = BookletStudio.basis_for(now.from, now.turn)
	return _round_from(a.z, b.z) or a.y.angle_to(b.y) >= deg_to_rad(TURN_ROUND) - ANGLE_SLACK


## The stage a step is drawn on and its new parts' ranks there: [stage,
## from, upto]. The model's, or a section's own ([method _find_apart]).
func _where(entry: Booklet.Entry) -> Array:
	var span: Array = _ranks[int(entry.get_meta("step"))]
	var out: Array = [_main, int(span[0]), int(span[1])]
	if _apart.has(entry):
		var before: int = int(_apart[entry][1])
		out = [_apart[entry][0], int(span[0]) - before, int(span[1]) - before]
	# A step with parts pulled out is drawn on a stage of its own, the same
	# bricks in the same ranks, those moved ([method _pull_out]).
	if _pulled.has(entry):
		out[0] = _pulled[entry][0]
	return out


## The model's bricks in the order they go in, as the main stage has them.
var _order: Array = []
## Steps drawn on a stage of their own: entry -> [stage, the ranks before it].
var _apart: Dictionary = {}


## A section that touches nothing built before it is a new thing, and its
## steps are drawn on their own, as a real booklet draws a second vehicle,
## until the build moves on: 7636 Combine Harvester's harvester began as an
## axle plate drawn in the air over the hay bales and the farmer built
## before it (docs/INSTRUCTIONS.md). What it touches is read off the parts'
## boxes, grown by a hair.
func _find_apart(entries: Array[Booklet.Entry]) -> void:
	_grid.clear()
	_gridded = 0
	var at: int = 0
	while at < entries.size():
		var first: Booklet.Entry = entries[at]
		var end: int = at
		while end + 1 < entries.size() and entries[end + 1].section == first.section:
			end += 1
		var from: int = int(_ranks[int(first.get_meta("step"))][0])
		var upto: int = int(_ranks[int(entries[end].get_meta("step"))][1])
		if not first.section.is_empty() and from > 1 and upto >= from \
				and not _touches(from, upto):
			var stage: BookletStudio.Stage = _stage(_order.slice(from - 1, upto))
			_stages.append(stage)
			for n: int in range(at, end + 1):
				_apart[entries[n]] = [stage, from - 1]
		at = end + 1


## Steps with parts pulled out: entry -> [its stage, [{id, rank, part, by,
## way}]], each part moved [code]by[/code] LDU, [code]way[/code] the unit
## way it goes in, reversed.
var _pulled: Dictionary = {}


## Studio's buffer exchange, worked out: each part a step's designer pulled
## out (BookletLooks "pull") moved that many studs along the way it goes in
## (a stud is 20 LDU, whichever way that is), on a stage of the step's own
## that has the step's bricks in the same ranks, the moved ones moved.
## Studio has its designer push each part out by its arrows; here the way
## is read off the part's connectors, as the part goes in.
func _pull_out(entries: Array[Booklet.Entry]) -> void:
	_pulled.clear()
	for entry: Booklet.Entry in entries:
		if entry.pull.is_empty() or entry.in_callout or not entry.has_meta("step"):
			continue
		var step: Instructions.Step = plan[int(entry.get_meta("step"))]
		var studs: float = clampf(float(entry.pull.get("studs", BookletLooks.PULL_STUDS)),
			0.5, BookletLooks.PULL_MOST)
		var which: Array = entry.pull.get("parts", [])
		var moves: Array = []
		var by_id: Dictionary = {}
		for brick_id: int in step.brick_ids:
			var brick: BrickWorld.Brick = _world.get_brick(brick_id)
			if brick == null or not _main.number.has(brick_id) \
					or not which.is_empty() and not brick.part_id.to_lower() in which:
				continue
			var rank: int = int(_main.number[brick_id])
			var way: Vector3 = _way_in(brick_id, rank)
			var by: Vector3 = way * studs * 20.0
			moves.append({"id": brick_id, "rank": rank, "part": brick.part_id, "by": by,
				"way": way})
			by_id[brick_id] = by
		if moves.is_empty():
			continue
		var where: Array = _where(entry)
		var before: int = int(_apart[entry][1]) if _apart.has(entry) else 0
		var order: Array = _order.slice(before, before + int(where[2]))
		for index: int in order.size():
			var one: Array = order[index]
			if by_id.has(int(one[0])):
				var at: Transform3D = one[3]
				order[index] = [one[0], one[1], one[2],
					Transform3D(at.basis, at.origin + (by_id[int(one[0])] as Vector3))]
		var stage: BookletStudio.Stage = _stage(order)
		_stages.append(stage)
		_pulled[entry] = [stage, moves]


## The boxes of [param entry]'s parts where they are pulled out to.
func _pulled_boxes(entry: Booklet.Entry) -> Array:
	var out: Array = []
	for move: Dictionary in _pulled[entry][1]:
		var box: AABB = _main.boxes[int(move["rank"]) - 1]
		out.append(AABB(box.position + (move["by"] as Vector3), box.size))
	return out


## The way brick [param brick_id] (ranked [param rank]) comes out of what
## it goes into: along the line of the connectors it meets the parts before
## it by (Exact.connections, BrickNet's rules), the line most of them share,
## away from those parts; towards the reader where the line passes through
## (an axle through a hole); straight up where no shape says.
func _way_in(brick_id: int, rank: int) -> Vector3:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	var shape: Exact.Shape = Exact.shape_for(library, brick.part_id)
	if shape == null or rank < 1:
		return Vector3.UP
	var box: AABB = _main.boxes[rank - 1]
	var near: AABB = box.grow(4.0)
	var items: Array = [Exact.Item.new(shape, brick.transform)]
	var centres: Array = [box.get_center()]
	for other: int in range(1, rank):
		var other_box: AABB = _main.boxes[other - 1]
		if not other_box.intersects(near):
			continue
		var other_shape: Exact.Shape = Exact.shape_for(library, str(_order[other - 1][1]))
		if other_shape == null:
			continue
		items.append(Exact.Item.new(other_shape, _order[other - 1][3]))
		centres.append(other_box.get_center())
	if items.size() < 2:
		return Vector3.UP
	var mine: Array = (items[0] as Exact.Item).world()
	# [line, connections along it, how far the part sits out along it from
	# the connectors it meets, and from the parts' middles]
	var lines: Array = []
	for edge: Array in Exact.connections(items):
		if int(edge[0]) != 0 and int(edge[2]) != 0:
			continue
		var own: int = int(edge[1]) if int(edge[0]) == 0 else int(edge[3])
		var other: int = int(edge[2]) if int(edge[0]) == 0 else int(edge[0])
		var theirs: int = int(edge[3]) if int(edge[0]) == 0 else int(edge[1])
		var axis: Vector3 = mine[own][2]
		if axis.length_squared() < 0.5:
			continue
		var there: Vector3 = (items[other] as Exact.Item).world()[theirs][1]
		var found: Array = []
		for line: Array in lines:
			if absf((line[0] as Vector3).dot(axis)) > 0.98:
				found = line
				break
		if found.is_empty():
			found = [axis, 0, 0.0, 0.0]
			lines.append(found)
		var along: Vector3 = found[0]
		found[1] = int(found[1]) + 1
		found[2] = float(found[2]) + (box.get_center() - there).dot(along)
		found[3] = float(found[3]) + (box.get_center() - (centres[other] as Vector3)).dot(along)
	if lines.is_empty():
		return Vector3.UP
	var best: Array = lines[0]
	for line: Array in lines:
		if int(line[1]) > int(best[1]):
			best = line
	var way: Vector3 = (best[0] as Vector3).normalized()
	var out: float = float(best[2]) if absf(float(best[2])) > 0.5 else float(best[3])
	if absf(out) <= 0.5:
		out = way.dot(BookletStudio.FRONT)
	return way if out >= 0.0 else -way


## The ranks of the model's bricks before [param before] whose boxes meet
## [param box], lowest first: off a grid of every brick made once, where
## each brick asking all those before it was the castle's 2,500 bricks
## times as many.
func _ranks_near(box: AABB, before: int) -> Array[int]:
	const CELL := 40.0
	if _near_grid.is_empty() and not _main.boxes.is_empty():
		for rank: int in range(1, _main.boxes.size() + 1):
			for cell: Vector3i in _cells_of(_main.boxes[rank - 1], CELL):
				if not _near_grid.has(cell):
					_near_grid[cell] = []
				(_near_grid[cell] as Array).append(rank)
	var found: Dictionary = {}
	for cell: Vector3i in _cells_of(box, CELL):
		for rank: int in _near_grid.get(cell, []):
			if rank < before and not found.has(rank) and (_main.boxes[rank - 1] as AABB).intersects(box):
				found[rank] = true
	var out: Array[int] = []
	out.assign(found.keys())
	out.sort()
	return out


## Every brick of the model by the cells its box is in: [method _ranks_near].
var _near_grid: Dictionary = {}


## Which way the brick ranked [param rank], of a step's bricks ranked
## [param first] to [param last], goes on, by what its stud joints face
## (Exact.connections): -1 from below, a stud of its own pressed up into the
## underside of a part already there or of another of the step's; 1 from
## above, a hole or tube of its own pressed down onto a stud already there,
## or onto one of the step's parts without hanging from anything; 0 for no
## stud joint, or studs only on a side. Pins, axles, clips and bars go in
## along their lines, either way, and say nothing.
func _stud_way(rank: int, first: int, last: int, stage: BookletStudio.Stage,
		order: Array) -> int:
	var brick: BrickWorld.Brick = _world.get_brick(int(order[rank - 1][0]))
	var shape: Exact.Shape = Exact.shape_for(library, brick.part_id) if brick != null else null
	if shape == null:
		return 0
	var items: Array = [Exact.Item.new(shape, brick.transform)]
	var earlier: Array = [false]
	var near: AABB = (stage.boxes[rank - 1] as AABB).grow(4.0)
	# The model's off its grid; a callout's few, all of them.
	var others: Array = _ranks_near(near, last + 1) if stage == _main else range(1, last + 1)
	for other: int in others:
		if other == rank or not (stage.boxes[other - 1] as AABB).intersects(near):
			continue
		var other_shape: Exact.Shape = Exact.shape_for(library, str(order[other - 1][1]))
		if other_shape != null:
			items.append(Exact.Item.new(other_shape, order[other - 1][3]))
			earlier.append(other < first)
	if items.size() < 2:
		return 0
	var mine: Array = (items[0] as Exact.Item).world()
	var hung: bool = false
	var on_new: bool = false
	for edge: Array in Exact.connections(items):
		if int(edge[0]) != 0 and int(edge[2]) != 0:
			continue
		var own: int = int(edge[1]) if int(edge[0]) == 0 else int(edge[3])
		var other: int = int(edge[2]) if int(edge[0]) == 0 else int(edge[0])
		var kind: int = shape.kind[own]
		if kind != Exact.STUD and kind != Exact.HOLE or shape.sub[own] >= Exact.S_BAR:
			continue
		# A stud and the hole it is in point the same way, out of the stud's
		# part: the way the part with the stud goes in; the hole's part goes
		# in the other way.
		var axis: Vector3 = mine[own][2]
		var goes: float = axis.y if kind == Exact.STUD else -axis.y
		if goes > STRAIGHT_IN:
			hung = true
		elif goes < -STRAIGHT_IN:
			if bool(earlier[other]):
				return 1
			on_new = true
	if hung:
		return -1
	return 1 if on_new else 0


## The red arrows of [param entry]'s parts pulled out, in page mm: from the
## end of each that goes in first, where it is drawn, to where that end
## goes, through the picture's own camera ([param view], [param size]).
func _pulled_arrows(entry: Booklet.Entry, view: BookletStudio.View, size: Vector2i) -> void:
	if not _pulled.has(entry):
		return
	for move: Dictionary in _pulled[entry][1]:
		var home: AABB = _main.boxes[int(move["rank"]) - 1]
		var way: Vector3 = move["way"]
		var by: Vector3 = move["by"]
		var reach: float = absf(home.size.x * way.x) + absf(home.size.y * way.y) \
			+ absf(home.size.z * way.z)
		var lead: Vector3 = home.get_center() - way * reach * 0.5
		var tip: Vector2 = entry.rect.position + view.project(lead, Vector2(size)) / px_per_mm
		var tail: Vector2 = entry.rect.position + view.project(lead + by, Vector2(size)) / px_per_mm
		var out: Vector2 = entry.rect.position \
			+ view.project(home.get_center() + by, Vector2(size)) / px_per_mm
		var at: Vector2 = entry.rect.position + view.project(home.get_center(), Vector2(size)) / px_per_mm
		# Long enough for its head to read, where the way in is nearly
		# towards the reader.
		if tail.distance_to(tip) < 5.0:
			var back: Vector2 = (tail - tip).normalized() if tail.distance_to(tip) > 0.05 \
				else Vector2.UP
			tail = tip + back * 5.0
		entry.pointers.append([tail, tip])
		measured.append({"what": "pulled", "step": entry.number, "part": move["part"],
			"brick": move["id"], "by": by, "way": way, "arrow": [tail, tip], "out": out,
			"home": at})


## Whether the bricks ranked [param from] to [param upto] touch any ranked
## before them. The bricks before are put in a grid as the sections go on,
## each once: a grid of every brick before each section, made afresh, was
## 0.3 s of the castle's window held still.
func _touches(from: int, upto: int) -> bool:
	const CELL := 40.0
	if from <= _gridded:
		_grid.clear()
		_gridded = 0
	for rank: int in range(_gridded + 1, from):
		var box: AABB = (_main.boxes[rank - 1] as AABB).grow(1.0)
		for cell: Vector3i in _cells_of(box, CELL):
			if not _grid.has(cell):
				_grid[cell] = []
			(_grid[cell] as Array).append(box)
	_gridded = from - 1
	for rank: int in range(from, upto + 1):
		var box: AABB = _main.boxes[rank - 1]
		for cell: Vector3i in _cells_of(box, CELL):
			for other: AABB in _grid.get(cell, []):
				if other.intersects(box):
					return true
	return false


## The bricks ranked up to [member _gridded] by the cells they are in, for
## [method _touches].
var _grid: Dictionary = {}
var _gridded: int = 0


static func _cells_of(box: AABB, size: float) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x: int in range(floori(box.position.x / size), floori(box.end.x / size) + 1):
		for y: int in range(floori(box.position.y / size), floori(box.end.y / size) + 1):
			for z: int in range(floori(box.position.z / size), floori(box.end.z / size) + 1):
				out.append(Vector3i(x, y, z))
	return out


## What each step's picture must show: the model as it stands, unless the
## model is too big for that to be read — then what is built of the part
## of it the step is in, so far: on a castle, the tower going up and not
## the whole castle. The rest of the model is still drawn round it, and
## fades out at the picture's edges.
##
## "Too big" is the whole finished model not fitting a page at four
## millimetres a stud.
##
## For [param entries] from [param from] up to [param upto], after those
## before them, as [method _choose_views].
func _subjects(entries: Array[Booklet.Entry], from: int, upto: int) -> void:
	if from == 0:
		var area: Vector2 = Booklet.content(_sheet).size
		var whole: Rect2 = BookletStudio.extent(_main.boxes, BookletStudio.FRONT)
		_fits = minf(area.x / maxf(whole.size.x, 1.0),
			area.y / maxf(whole.size.y, 1.0)) >= 0.2
		_placed.clear()
	var fits: bool = _fits
	var placed: Dictionary = _placed
	for index: int in range(from, upto):
		var entry: Booklet.Entry = entries[index]
		var span: Array = _ranks[int(entry.get_meta("step"))]
		var key: String = "" if fits else entry.section
		if not placed.has(key):
			placed[key] = []
		for rank: int in range(int(span[0]), int(span[1]) + 1):
			(placed[key] as Array).append(_main.boxes[rank - 1])
		entry.subject = BookletStudio.extent(placed[key], entry.from, entry.turn)
		if _pulled.has(entry):
			entry.subject = entry.subject.merge(BookletStudio.extent(_pulled_boxes(entry),
				entry.from, entry.turn))
		entry.cropped = not fits
		if _apart.has(entry):
			var where: Array = _where(entry)
			entry.subject = BookletStudio.extent(
				(where[0] as BookletStudio.Stage).boxes.slice(0, int(where[2])), entry.from,
				entry.turn)
			entry.cropped = false
		_zoomed(entry)


## Whether the whole model fits a page, and each section's boxes so far:
## see [method _subjects].
var _fits: bool = true
var _placed: Dictionary = {}


## A step its designer zoomed: in, framed on what it adds, the rest of the
## model running off the picture and faded; out, more of the page round it.
func _zoomed(entry: Booklet.Entry) -> void:
	if is_equal_approx(entry.zoom, 1.0):
		return
	var where: Array = _where(entry)
	var stage: BookletStudio.Stage = where[0]
	var fresh: Rect2 = BookletStudio.extent(stage.boxes.slice(int(where[1]) - 1, int(where[2])),
		entry.from, entry.turn)
	var whole: Rect2 = entry.subject
	var size: Vector2 = whole.size / entry.zoom
	var centre: Vector2 = whole.get_center()
	if entry.zoom > 1.0:
		if fresh.size.length() > 0.0:
			centre = fresh.get_center()
		centre.x = clampf(centre.x, whole.position.x + size.x * 0.5, whole.end.x - size.x * 0.5)
		centre.y = clampf(centre.y, whole.position.y + size.y * 0.5, whole.end.y - size.y * 0.5)
		entry.cropped = true
	entry.subject = Rect2(centre - size * 0.5, size)


## Where the parts a step adds are on its page, in mm: their boxes projected
## through the picture's own camera, cut to the picture. What a session
## points an arrow at (booklet_layout): one drew its arrow onto the middle of
## a step's picture, reckoned from the zoom, and it pointed at the seat
## beside the steering wheel it meant.
func _adds(entry: Booklet.Entry) -> void:
	entry.adds = Rect2()
	if entry.in_callout or entry.rect.size.x <= 0.0 or not entry.has_meta("step") \
			or not _ranks.has(int(entry.get_meta("step"))):
		return
	var where: Array = _where(entry)
	var stage: BookletStudio.Stage = where[0]
	# At a pixel a millimetre, the picture's pixels are the page's mm.
	var view: BookletStudio.View = entry.view(1.0)
	var seen := Rect2()
	var first: bool = true
	for rank: int in range(int(where[1]), int(where[2]) + 1):
		if rank < 1 or rank > stage.boxes.size():
			continue
		var box: AABB = stage.boxes[rank - 1]
		for corner: int in 8:
			var point: Vector2 = view.project(box.get_endpoint(corner), entry.rect.size)
			seen = Rect2(point, Vector2.ZERO) if first else seen.expand(point)
			first = false
	if first:
		return
	seen.position += entry.rect.position
	entry.adds = seen.intersection(entry.rect)


# -- pictures ------------------------------------------------------------------


## The pictures of [param entry], and of its callout: each drawn here, and
## what is made of it put in place once its worker is done (_later, into
## [param into]), in the order they were drawn.
func _draw(into: Array, entry: Booklet.Entry) -> void:
	# Begun once a lane was free, frames after it was asked for: nothing drawn
	# once the booklet has stopped.
	if _stopped():
		return
	var where: Array = _where(entry)
	var size: Vector2i = entry.pixels(px_per_mm)
	var view: BookletStudio.View = entry.view(px_per_mm)
	# Clear behind the model on a page laid out by hand, where a thing may sit
	# in the picture's box and must not be painted over.
	var shot: BookletStudio.Shot = await _studio.shoot(where[0], int(where[2]),
		int(where[1]), view, size,
		_encoded.bind(Color(0, 0, 0, 0) if entry.clear else (entry.own_sheet
			if entry.own_sheet != null else _sheet).behind()),
		(5.0 * px_per_mm) if entry.cropped else 0.0)
	_later([shot], func() -> void:
		entry.image = _uri(shot)
		_note("step %d" % entry.number, size, shot, entry.free, entry.rect)
		# Where the new parts were laid out to be (booklet_layout), and where the
		# picture drew them, for a probe to hold the one to the other.
		if shot.new_rect.size.x > 0.0:
			measured.append({"what": "new parts of step %d" % entry.number, "laid": entry.adds,
				"drawn": Rect2(entry.rect.position + shot.new_rect.position / px_per_mm,
					shot.new_rect.size / px_per_mm)})
		_point_at_small(entry, shot), into)
	_pulled_arrows(entry, view, size)
	await _draw_actual(into, entry)
	if entry.callout != null:
		var callout: Booklet.Callout = entry.callout
		var stage: BookletStudio.Stage = _callouts[callout][0]
		var spans: Array = _callouts[callout][1]
		if not callout.inline and callout.preview_box.size.x > 0.0:
			var whole: int = int(spans[-1][1])
			var preview_size := Vector2i(callout.preview_cell.size * px_per_mm)
			var preview: BookletStudio.Shot = await _studio.shoot(stage, whole, whole + 1,
				callout.preview_view(px_per_mm), preview_size, _encoded.bind(Color.WHITE))
			_later([preview], func() -> void:
				callout.preview_image = _uri(preview)
				_note("step %d, %s preview" % [entry.number, callout.name], preview_size,
					preview, Rect2(), callout.preview_cell), into)
		if not callout.inline:
			for sub: Booklet.Entry in callout.steps:
				await _draw_actual(into, sub)
				var part: Array = spans[sub.number - 1]
				var sub_size: Vector2i = sub.pixels(px_per_mm)
				var sub_shot: BookletStudio.Shot = await _studio.shoot(stage,
					int(part[1]), int(part[0]), sub.view(px_per_mm), sub_size,
					_encoded.bind(Color(0, 0, 0, 0) if sub.clear else CALLOUT_PAGE_COLOUR))
				_later([sub_shot], func() -> void:
					sub.image = _uri(sub_shot)
					_note("step %d, %s step %d" % [entry.number, callout.name, sub.number],
						sub_size, sub_shot, sub.free, sub.rect), into)
		_later([], func() -> void: callout.images.clear(), into)
		for index: int in callout.cells.size():
			var part: Array = spans[index] if callout.inline else spans[-1]
			var cell_size := Vector2i(callout.cells[index].size * px_per_mm)
			var cell_shot: BookletStudio.Shot = await _studio.shoot(stage,
				int(part[1]), int(part[0]) if callout.inline else int(part[1]) + 1,
				callout.cell_view(index, px_per_mm), cell_size,
				_encoded.bind(CALLOUT_COLOUR))
			_later([cell_shot], func() -> void:
				callout.images.append(_uri(cell_shot))
				_note("step %d, %s box %d" % [entry.number, callout.name, index + 1],
					cell_size, cell_shot, Rect2(), callout.cells[index]), into)
		_arrows(entry, view, size)


## Pictures drawn and still with their workers, each with what is to be done
## with it once they are done: [[shots], Callable], oldest first.
var _pending: Array = []


func _later(shots: Array, then: Callable, into: Array) -> void:
	into.append([shots, then])


## Pictures being drawn alongside each other, as many as the studio has
## lanes (BookletStudio.shoot): each [method _soon]'s work, whether it is
## done, and what is to be done with its pictures, in the order it was
## asked for: {"done", "later": [[shots], Callable], ...}.
var _going: Array = []


## Set [param work] (Array -> nothing, the work to be done with its
## pictures put in the Array) going alongside what is going already, once
## fewer than [param most] are (the studio's lanes, unless said); work done
## at the front handed on to _pending, in order, and what the workers have
## done with it put in place. No work, only the waiting: [code]_soon(
## Callable(), 1)[/code] is until all of it is done.
func _soon(work: Callable, most: int = BookletStudio.PICTURE_LANES) -> void:
	await _idle_turn()
	while true:
		while not _going.is_empty() and bool(_going[0]["done"]):
			_pending.append_array(_going.pop_front()["later"])
		var busy: int = 0
		for one: Dictionary in _going:
			if not bool(one["done"]):
				busy += 1
		if busy < _lanes_now(most):
			break
		await get_tree().process_frame
	await _keep_up()
	if not work.is_valid():
		return
	var one: Dictionary = {"done": false, "later": []}
	_going.append(one)
	_run_soon.call(work, one)


## The whole booklet is drawn in the studio's idle time (uxaudit7 #5): while
## the person acts (Wake.acting: a key, a click, a drag in the last moment)
## no picture starts and none is put in, those under way finishing, so their
## act gets its frames; Ctrl+K took 80 s to open while the corner shop's
## steps were drawn. A render being drawn (StudioRender.drawing) is waited
## for the same way. A page laid out by hand ([member only]) is what the
## person is looking at, and is drawn at once. So is a lay-out alone ([member
## dry]): it draws nothing, and it is the Booklet's page the person just
## pressed for (PageEditor), which waited out the press itself, 1.5 s of
## Wake.ACTING_MS, before its parts were sized (reds12).
func _idle_turn() -> void:
	while only.is_empty() and not dry and (Wake.acting() or StudioRender.drawing > 0) and not _stopped():
		await get_tree().process_frame


## How many pictures may be under way at once, of [param most]: one while the
## window's frames are over [constant FRAME_BUDGET_MS] and the person acted in
## the last [constant SETTLING_MS], so their next act waits for the one frame a
## picture's drawing costs, not for four (a browser drawing in software takes
## seconds over a frame of four). Left alone longer, the booklet has them all.
func _lanes_now(most: int) -> int:
	var lately: bool = Wake.acted_ms > 0 and Time.get_ticks_msec() - Wake.acted_ms < SETTLING_MS
	return 1 if only.is_empty() and lately and _frame_ms > FRAME_BUDGET_MS else most


## The longest frame, in ms, the booklet's drawing leaves the window while the
## person is about ([method _lanes_now]).
const FRAME_BUDGET_MS := 100.0
## How long after an act the person counts as about, in ms.
const SETTLING_MS := 8000
## How long the last frame took, in ms.
var _frame_ms: float = 0.0


func _process(delta: float) -> void:
	_frame_ms = delta * 1000.0


func _run_soon(work: Callable, one: Dictionary) -> void:
	await work.call(one["later"])
	one["done"] = true


## [param then] done once all asked for before it is.
func _soon_then(then: Callable) -> void:
	_going.append({"done": true, "later": [[[], then]]})


## Put in place what the workers have done, oldest first, until no more than
## [param most] are left: a castle's pictures drawn ahead of their workers
## are megabytes each, so only so many are let wait. What is done already at
## the front goes in at once, whatever is left: a page waited behind a dozen
## pictures for its turn, and Print's tab showed the corner shop's cover alone
## for most of a minute (uxaudit7 #5).
func _keep_up(most: int = -1) -> void:
	if most < 0:
		most = maxi(4, OS.get_processor_count())
	while not _pending.is_empty() and (_pending.size() > most or _all_done(_pending[0][0])):
		var next: Array = _pending.pop_front()
		for shot: BookletStudio.Shot in next[0]:
			await _studio.finished(shot)
		(next[1] as Callable).call()


## Whether every one of [param shots] is finished on its worker: put in, it
## waits for nothing. A build without threads does the work when it is
## waited for, so nothing there is finished ahead.
static func _all_done(shots: Array) -> bool:
	for shot: BookletStudio.Shot in shots:
		if shot.task >= 0 and not (OS.has_feature("threads") and WorkerThreadPool.is_task_completed(shot.task)):
			return false
	return true


## What a worker made of [param shot]: its data URI, or "" for a picture
## that was not drawn.
static func _uri(shot: BookletStudio.Shot) -> String:
	return str(shot.made) if shot.made is String else ""


## On a worker: a picture as [method _data_uri] has it, laid on [param on].
static func _encoded(image: Image, on: Color) -> String:
	return _data_uri(image, on)


## A red arrow down onto what the step adds, when that is small enough to
## miss: a flag and a round plate on top of a tower are a few millimetres
## of the page, and a real booklet points at them. Only when what is new
## is in one place — an arrow between two parts points at neither.
func _point_at_small(entry: Booklet.Entry, shot: BookletStudio.Shot) -> void:
	if entry.callout != null or shot.new_rect.size.x <= 0.0 or _pulled.has(entry):
		return
	var fresh := Rect2(entry.rect.position + shot.new_rect.position / px_per_mm,
		shot.new_rect.size / px_per_mm)
	if fresh.size.x > 14.0 or fresh.size.y > 14.0:
		return
	var tip := Vector2(fresh.get_center().x, fresh.position.y - 1.0)
	var tail: Vector2 = tip - Vector2(0.0, 11.0)
	if tail.y < entry.rect.position.y:
		return
	entry.pointers.append([tail, tip])


## An arrow from the callout box to each copy of the assembly, at the
## middle of where it went, projected through the picture's own camera.
func _arrows(entry: Booklet.Entry, view: BookletStudio.View, size: Vector2i) -> void:
	var step: int = int(entry.get_meta("step"))
	var copies: int = entry.callout.times
	var box: Rect2 = entry.callout.box
	for copy: int in copies:
		var bounds := AABB()
		var first: bool = true
		# The copies' bricks come interleaved step by step; take this
		# copy's own, which the plan lists in Step.copies.
		for rank: int in _copy_ranks(step, copy):
			var b: AABB = _main.boxes[rank - 1]
			bounds = b if first else bounds.merge(b)
			first = false
		if first:
			continue
		var pixel: Vector2 = view.project(bounds.get_center(), Vector2(size))
		var target: Vector2 = entry.rect.position + pixel / px_per_mm
		var path: Array = Booklet.elbow(box, target)
		if path.is_empty():
			continue
		entry.arrows.append(path)


## The ranks on the main stage of copy [param copy]'s bricks.
var _copy_rank_cache: Dictionary = {}


func _copy_ranks(step: int, copy: int) -> Array:
	var key: String = "%d:%d" % [step, copy]
	if _copy_rank_cache.has(key):
		return _copy_rank_cache[key]
	var out: Array = []
	var ids := PackedInt64Array()
	if _attach_copies.has(step) and copy < (_attach_copies[step] as Array).size():
		ids = _attach_copies[step][copy]
	for brick_id: int in ids:
		if _main.number.has(brick_id):
			out.append(int(_main.number[brick_id]))
	_copy_rank_cache[key] = out
	return out


## Step index -> each copy's brick ids, for the attach steps.
var _attach_copies: Dictionary = {}


func _note(what: String, size: Vector2i, shot: BookletStudio.Shot, free: Rect2,
		rect: Rect2) -> void:
	measured.append({"what": what, "size": size, "model": shot.model_rect,
		"new": shot.new_rect, "free": free, "rect": rect,
		"drawn": shot.image != null})


func _cover() -> Booklet.Page:
	var page := Booklet.Page.new()
	page.kind = "cover"
	page.number = 1
	page.sheet = _sheet
	var area: Rect2 = Booklet.cover_area(_sheet)
	# A picture of the designer's own (booklook), whole in the same room, or
	# the finished model drawn.
	var own: Image = PictureFile.decode(Marshalls.base64_to_raw(_sheet.cover_uri.substr(
		_sheet.cover_uri.find(",") + 1))) if not _sheet.cover_uri.is_empty() else null
	if own != null and own.get_width() > 0 and own.get_height() > 0:
		var natural := Vector2(own.get_size())
		var shown: Vector2 = natural * minf(area.size.x / natural.x, area.size.y / natural.y)
		page.pictures.append([_sheet.cover_uri, Rect2(area.get_center() - shown * 0.5, shown)])
		return page
	page.pictures.append([await _whole(BookletStudio.FRONT, area, 0.96), area])
	return page


func _finished(number: int) -> Booklet.Page:
	var page := Booklet.Page.new()
	page.kind = "finished"
	page.number = number
	page.progress = 1.0
	page.sheet = _sheet
	var area: Rect2 = Booklet.content(_sheet)
	area = Rect2(area.position + Vector2(0.0, 12.0), area.size - Vector2(0.0, 12.0))
	var corner := Rect2(Vector2(area.end.x - 70.0, area.end.y - 52.0), Vector2(70.0, 52.0))
	area.size.x -= 40.0
	page.pictures.append([await _whole(BookletStudio.FRONT, area, 0.9), area])
	page.pictures.append([await _whole(BookletStudio.BACK, corner, 0.8), corner])
	return page


## The whole finished model, fitted to [param area].
func _whole(from: Vector3, area: Rect2, fill: float) -> String:
	var extent: Rect2 = BookletStudio.extent(_main.boxes, from)
	var size := Vector2i(area.size * px_per_mm)
	var scale: float = minf(size.x * fill / maxf(extent.size.x, 1.0),
		size.y * fill / maxf(extent.size.y, 1.0))
	scale = minf(scale, Booklet.MOST_SCALE * 1.5 * px_per_mm)
	var view := BookletStudio.View.new(from, extent.get_center(), scale)
	var shot: BookletStudio.Shot = await _studio.shoot(_main, _main.count,
		_main.count + 1, view, size, _encoded.bind(_sheet.behind()
			if from == BookletStudio.FRONT and area.size.x > 100.0 else Color.WHITE))
	await _studio.finished(shot)
	return _uri(shot)


## A picture as a data URI. A step's picture is laid on the colour it
## sits on and kept as a JPEG: a browser printing to PDF passes a JPEG
## through as it is and re-encodes anything else without loss, and the
## castle's booklet saved as a PDF was 360 MB of WebP turned into Flate.
## (Kept with alpha, WebP had made the page itself 96 MB.) A part's
## picture keeps its alpha, in WebP, because it sits on a box.
static func _data_uri(image: Image, on: Color = Color(0, 0, 0, 0)) -> String:
	if image == null:
		return ""
	if on.a > 0.0:
		var page := Image.create(image.get_width(), image.get_height(), false,
			Image.FORMAT_RGBA8)
		page.fill(on)
		page.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		page.convert(Image.FORMAT_RGB8)
		var jpeg: PackedByteArray = page.save_jpg_to_buffer(0.82)
		if not jpeg.is_empty():
			return "data:image/jpeg;base64," + Marshalls.raw_to_base64(jpeg)
		image = page
	var bytes: PackedByteArray = image.save_webp_to_buffer(true, 0.82)
	if not bytes.is_empty():
		return "data:image/webp;base64," + Marshalls.raw_to_base64(bytes)
	return "data:image/png;base64," + Marshalls.raw_to_base64(image.save_png_to_buffer())



## Put an Instructions button on the toolbar, after the button that says
## [param after]: the booklet where people are, not only behind B and a
## command-line switch. Found by its words rather than added in the
## toolbar's own code, which another piece of work owns at the moment;
## the button is the same kind as its neighbours either way.
static func add_button(bar: Node, after: String, action: Callable) -> Button:
	var anchor: Button = _find_button(bar, after)
	var button := Button.new()
	shown_button = button
	button.text = "Instructions"
	button.tooltip_text = ("A printable booklet of how to build this, step by step, "
		+ "the way a set's booklet is laid out")
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	if anchor == null:
		bar.add_child(button)
		return button
	button.add_theme_font_size_override("font_size",
		anchor.get_theme_font_size("font_size"))
	anchor.add_sibling(button)
	return button


static func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for child: Node in node.get_children():
		var found: Button = _find_button(child, text)
		if found != null:
			return found
	return null
