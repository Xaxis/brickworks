## Build instructions laid out the way a LEGO booklet lays them out.
##
## The first version was a web page: a parts table, then each step as a
## photograph of the whole baseplate with the model small in the middle,
## and the parts added as a line of text. Anyone who has built a hundred
## sets reads a booklet by its conventions, and that page had none of
## them. This has them:
##
##   pages      landscape, a light blue page, several steps to a page when
##              they are small and one when it is not, numbered at the
##              foot with a bar for how far through you are
##   a step     a big number, and above it a box with a picture of each
##              part the step adds and how many, "2x"; the picture of the
##              model on the page, at a size chosen for the page and the
##              same on every step of the page, from one fixed angle
##   turning    a step whose parts are behind the model is drawn from the
##              back, with the turn-it-round sign, and turned back after
##   callouts   a sub-assembly built in a framed box beside the step that
##              puts it on, "2x" when two are built, with an arrow to
##              where it goes; one too long for a box gets pages of its
##              own in the frame, and the step that puts it on shows it
##   the end    the finished model, front and back; then every part, by
##              colour, with its count and its element number
##
## Every measurement is in millimetres on a page 269 x 199, which fits a
## sheet of A4 and of US Letter turned on its side with a margin to
## spare, so one file prints on both, unless its designer set the page up
## otherwise (BookletSheet): A4, US Letter or A5, either way up, its
## margins, its colour or a picture behind it, and how big the numbers and
## the parts are. On screen the same millimetre is scaled to the window
## (--mm), so the page reads the same way.
##
## The new parts are outlined, as Studio's Instruction Maker and LEGO
## booklets of the app era outline them: a band of orange just outside
## what the step adds, past the ink line round it (booklet_ink), and the
## parts inside keep their own colours, so the band reads as a mark and not
## as plastic. Its designer can turn it off for the whole booklet
## (BookletLooks "highlight"), for a booklet that relies on the parts box
## and the ink line alone, as most printed ones do.
##
## A designer can also lay a page out by hand (BookletLooks "place" and
## "notes"): a step's picture, its parts box, its callout and its number
## where they were dragged to, and words and pictures of their own on the
## page. What was not placed is laid out as below.
##
## Everything goes into one file — pictures as data, each part's picture
## once — because a booklet beside a folder of images is one that arrives
## broken by email.
class_name Booklet
extends RefCounted

## The booklet's own page and margin (BookletSheet: a page set up otherwise).
const PAGE := Vector2(269.0, 199.0)
const MARGIN := 9.0
## The band at the foot for the page number and the progress bar.
const FOOT := 9.0
const GUTTER := 6.0
## The strip at the head of a page that starts a part of the model.
const BANNER := 11.0

## Millimetres on paper per LDU. A model is never drawn bigger than this
## — ten millimetres a stud — or the first steps of a small model are a
## poster of two plates.
const MOST_SCALE := 0.48
## How much larger than that a step given a page alone may be drawn.
const ALONE_MOST := 3.0
## How near, in mm, an item dragged on the page snaps to a margin or to
## another item's edge (BookletPlace).
const SNAP := 2.5
## The least a page of four, or of two, may draw at before fewer steps
## go on the page: six and five millimetres a stud.
const FOUR_UP := 0.3
const TWO_UP := 0.25
## Parts in a parts box, and in the list at the end.
const PART_SCALE := 0.2
const PART_SMALLEST := 6.0
const PART_LARGEST := 30.0

const PAD := 2.2
const QUANTITY := 3.2
const NUMBER := 8.0
const NUMBER_SMALL := 6.5
const CALLOUT_NUMBER := 4.5


## A part as a parts box shows it.
class Lot extends RefCounted:
	## "part:colour", which names its picture.
	var key: String = ""
	var count: int = 0
	## On paper, in mm.
	var size: Vector2 = Vector2(10, 8)
	var name: String = ""
	var colour: String = ""
	var element: String = ""
	var part_id: String = ""
	## BrickLink's number for the part (Inventory.Lot.bricklink_id): what the
	## parts list at the end prints for a part with no LEGO® element number
	## known, a printed head or torso, so every lot names something a shop
	## sells it by.
	var bricklink: String = ""
	## Where the person keeps it (partplaces, CollectionStore.places), "" for
	## nowhere: said under its count, "from drawer 3".
	var place: String = ""


## One step, as it goes on a page.
class Entry extends RefCounted:
	var number: int = 0
	var lots: Array[Lot] = []
	## What the picture must show, on the view plane, in LDU.
	var subject: Rect2 = Rect2()
	var from: Vector3 = BookletStudio.FRONT
	## How the model is turned before it is looked at from [member from]
	## (BookletStudio.View.turn): turned over, as its author's ROTSTEP rolls
	## it or for a step whose parts all go on from below.
	var turn: Basis = Basis.IDENTITY
	## Drawn from the other side to the step before: the turn sign.
	var turned: bool = false
	## Turned and upside down from the step before (the model rolled onto
	## its back, to work underneath): the flip sign in the turn sign's place,
	## as a LEGO® booklet tells turning over from turning round.
	var flipped: bool = false
	var awkward: bool = false
	var section: String = ""
	## An attach step's sub-assembly.
	var callout: Callout = null
	## Inside a callout: numbered small, framed in the callout's colour.
	var in_callout: bool = false
	## Framed on part of a model too big to show whole: the rest runs off
	## the picture, faded.
	var cropped: bool = false
	## The hidden parts' colours that start on this step (BookletMaker
	## .marks): [{label, name, rgb}], a chip each beside the number, or in
	## the banner when the step starts the section it is the colour of.
	var marks: Array = []
	## As its designer set it (BookletLooks): drawn from a direction they
	## chose, zoomed in or out on what it adds, larger or smaller on the
	## page, at the top of a new page ("new") or on one alone ("alone").
	var fixed: bool = false
	var zoom: float = 1.0
	var size: float = 1.0
	var page_break: String = ""
	## The page this step starts locked (BookletLooks "lock"): how many steps
	## it holds, 0 when it is not locked. Its own page set up when frozen
	## (BookletLooks.page_sheet), null when it is the booklet's.
	var lock: int = 0
	var own_sheet: BookletSheet = null
	## On a locked page (Layout): what is placed on it stays where it was
	## placed, in page mm, whatever room the page gives the step now.
	var held: bool = false
	## The step's look's name (BookletLooks.key), "" for a worked-out step.
	var look: String = ""
	## Placed by hand (BookletLooks "place"): item -> [x, y, w, h] in page
	## mm; the words and pictures its designer put on its page, and the
	## arrows they drew on it; all of them as they were placed in [member
	## room], the step's room then, and once laid out, in its room now.
	var place: Dictionary = {}
	var notes: Array = []
	var drawn_arrows: Array = []
	var room: Rect2 = Rect2()
	## Its designer took the turn sign off it (BookletLooks "sign").
	var sign_off: bool = false
	## Its picture drawn with nothing behind the model: its page was laid
	## out by hand, where things may sit in the picture's box. A picture is
	## otherwise drawn on the page's colour, which is a smaller file.
	var clear: bool = false
	## Studio's guides, under its number. Its colour guide (BookletLooks
	## "colours"): each colour its parts come in, [{name, rgb}], in the
	## order its parts box has them; empty when it has none.
	var colours: Array = []
	## Its 1:1 guides (BookletLooks "actual_size"): a part drawn at its
	## real size, as a Technic booklet draws an axle or a beam the first
	## time its length is used, to lay the part on. [{part, name, studs
	## (its length in studs, said in the ring), size (the picture's, in mm),
	## image}]: see [method actual_rects].
	var actual: Array = []
	## Its parts drawn pulled out along the way each goes in, with a red
	## arrow in (BookletLooks "pull", Studio's buffer exchange): {"studs",
	## "parts"}, or {} for none. BookletMaker moves them and draws the arrows.
	var pull: Dictionary = {}
	## What its designer called it ("Build the cockpit", Instructions.Step
	## .name): printed beside its number, as Studio prints a step's name.
	var name: String = ""

	## Laid out: the room the page gives it (its panel), the picture's
	## rect, the part of it the model is drawn in, and how big.
	var page: int = 0
	var panel: Rect2 = Rect2()
	var rect: Rect2 = Rect2()
	var free: Rect2 = Rect2()
	var scale: float = 0.0
	var parts_rect: Rect2 = Rect2()
	## How wide its parts box may be before a row wraps.
	var parts_width: float = 0.0
	var number_at: Vector2 = Vector2()
	var number_size: float = NUMBER
	## How much bigger its number is drawn than the booklet's own
	## (BookletSheet.number).
	var number_scale: float = 1.0
	## Where the parts it adds are drawn on the page, in mm, cut to its
	## picture (BookletMaker._adds); empty when none shows.
	var adds: Rect2 = Rect2()

	## Drawn: the picture (a data URI) and the arrows, in page mm: from a
	## callout to where it goes, and red ones onto small new parts.
	var image: String = ""
	var arrows: Array = []
	var pointers: Array = []
	var note: String = ""

	## The view the picture is drawn from: centre of the picture on the
	## view plane, and pixels per LDU at [param px_per_mm].
	func view(px_per_mm: float) -> BookletStudio.View:
		var size: Vector2 = rect.size * px_per_mm
		var k: float = scale * px_per_mm
		var target: Vector2 = (free.get_center() - rect.position) * px_per_mm
		var middle: Vector2 = subject.get_center()
		var centre := Vector2(
			middle.x - (target.x - size.x * 0.5) / k,
			middle.y + (target.y - size.y * 0.5) / k)
		return BookletStudio.View.new(from, centre, k, turn)

	func pixels(px_per_mm: float) -> Vector2i:
		return Vector2i(rect.size * px_per_mm)


## A sub-assembly: built in a box beside the step that puts it on, or,
## when it is too long for that, on pages of its own.
class Callout extends RefCounted:
	var name: String = ""
	var times: int = 1
	var steps: Array[Entry] = []
	## The finished assembly on the view plane, in LDU.
	var subject: Rect2 = Rect2()
	var from: Vector3 = BookletStudio.FRONT
	var inline: bool = true
	## Laid out: the box on the attach step's panel, a cell per picture.
	var box: Rect2 = Rect2()
	var cells: Array[Rect2] = []
	var cell_scale: float = 0.0
	## Drawn: a picture per cell (data URIs).
	var images: PackedStringArray = PackedStringArray()
	## The hidden colours it is built with: a chip in its corner each.
	var marks: Array = []
	## Built on pages of its own whatever its size: its designer turned the
	## callout box off (BookletLooks.callout_on).
	var own_pages: bool = false
	## On pages of its own, its first page shows it finished in a box at the
	## frame's corner before a part of it is built (Studio's sub-model
	## preview), unless its designer said not (BookletLooks "preview").
	var preview: bool = true
	## Laid out: that box, the picture's rect in it and how big; drawn: the
	## picture.
	var preview_box: Rect2 = Rect2()
	var preview_cell: Rect2 = Rect2()
	var preview_scale: float = 0.0
	var preview_image: String = ""

	## A cell's view: a step posed apart (BookletMaker._callout) from its
	## own side, framed on the assembly as seen from there.
	func cell_view(index: int, px_per_mm: float) -> BookletStudio.View:
		var cell: Rect2 = cells[index]
		var k: float = cell_scale * px_per_mm
		var top: float = CALLOUT_NUMBER + 1.0 if inline else 1.0
		var room := Rect2(Vector2(0.0, top), Vector2(cell.size.x, cell.size.y - top))
		var target: Vector2 = room.get_center() * px_per_mm
		var size: Vector2 = cell.size * px_per_mm
		var seen: Entry = steps[index] if inline and index < steps.size() else null
		var middle: Vector2 = (seen.subject if seen != null else subject).get_center()
		return BookletStudio.View.new(seen.from if seen != null else from, Vector2(
			middle.x - (target.x - size.x * 0.5) / k,
			middle.y + (target.y - size.y * 0.5) / k), k,
			seen.turn if seen != null else Basis.IDENTITY)

	## The preview's view: the finished assembly as the callout faces it,
	## centred in [member preview_cell].
	func preview_view(px_per_mm: float) -> BookletStudio.View:
		return BookletStudio.View.new(from, subject.get_center(), preview_scale * px_per_mm)

	## What every cell must hold, on the view plane in LDU: the finished
	## assembly as the callout faces it, or as a step posed apart sees it,
	## the larger each way.
	func extent() -> Vector2:
		var most: Vector2 = subject.size
		if inline:
			for step: Entry in steps:
				most = most.max(step.subject.size)
		return most.max(Vector2(1.0, 1.0))


class Page extends RefCounted:
	## "cover", "steps", "callout", "finished" or "parts".
	var kind: String = "steps"
	var entries: Array[Entry] = []
	var number: int = 0
	## A part of the model starting: "Part 2 · the gatehouse".
	var banner: String = ""
	## A callout page: its frame, and how many to build.
	var frame: Rect2 = Rect2()
	var times: int = 1
	var name: String = ""
	## How far through the build this page is, 0 to 1.
	var progress: float = 0.0
	## Parts pages: [[Lot, Rect2 of its picture, colour heading or ""], ...]
	var cells: Array = []
	## Cover and finished pages: pictures as [data URI, Rect2].
	var pictures: Array = []
	## Steps pages: what was found on top of something else and where it
	## went ([method _settle]): [{step, item, on_step, on_item, moved}].
	var overlaps: Array = []
	## A callout's first page: the callout whose preview it shows.
	var preview: Callout = null
	## The page it is laid out on (BookletSheet).
	var sheet: BookletSheet = BookletSheet.new()


## Everything a booklet says, ready to write out.
class Document extends RefCounted:
	var title: String = ""
	var pieces: int = 0
	var steps: int = 0
	var pages: Array[Page] = []
	## key -> data URI of each part's picture.
	var parts: Dictionary = {}
	var lots: Array[Lot] = []
	## The legal line at the end.
	var credits: String = ""
	## The pictures a designer put on its pages: name -> data URI.
	var images: Dictionary = {}
	## Its page, as its designer set it up.
	var sheet: BookletSheet = BookletSheet.new()


# -- layout ----------------------------------------------------------------


## The content area of a page, inside the margins and above the foot: of
## [param sheet]'s page, or the booklet's own.
static func content(sheet: BookletSheet = null) -> Rect2:
	var margin: float = sheet.margin if sheet != null else MARGIN
	return Rect2(Vector2(margin, margin), (sheet.size() if sheet != null else PAGE)
		- Vector2(margin * 2.0, margin * 2.0 + FOOT - 3.0))


## Lay steps out on pages. [param entries] are the main steps in order,
## each attach step carrying its callout. Returns the step pages,
## callout pages among them, numbered from [param first_page].
## [param per_page] is the most steps a page may have (1, 2 or 4; 0 as many
## as fit), and a step's [member Entry.page_break] starts a page or has one
## alone.
static func lay_out(entries: Array[Entry], first_page: int = 2,
		per_page: int = 0, sheet: BookletSheet = null) -> Array[Page]:
	var layout := Layout.new(entries, first_page, per_page, sheet)
	var pages: Array[Page] = []
	while not layout.done():
		pages.append_array(layout.next())
	return pages


## [method lay_out] a page at a time, for a booklet drawn as it is laid
## out, its first pages read while the rest are drawn (BookletMaker): the
## next page, and the callout pages before it, need only the steps from
## [member at] to [method reach] seen and sized.
class Layout extends RefCounted:
	var entries: Array[Entry]
	var first_page: int
	## The most steps a page may have.
	var most: int
	## The first step not on a page yet.
	var at: int = 0
	## Pages laid out so far.
	var made: int = 0
	## The page they go on.
	var sheet: BookletSheet
	var _section: String = ""
	var _total: int

	func _init(steps: Array[Entry], first: int = 2, per_page: int = 0,
			on: BookletSheet = null) -> void:
		entries = steps
		first_page = first
		sheet = on if on != null else BookletSheet.new()
		most = per_page if per_page in [1, 2, 4] else 4
		_total = maxi(1, entries.size())

	func done() -> bool:
		return at >= entries.size()

	## The steps the next page may take are those before this.
	func reach() -> int:
		if at >= entries.size():
			return entries.size()
		return mini(at + maxi(most, entries[at].lock), entries.size())

	## The next page, after the pages of its step's callout when it has any.
	func next() -> Array[Page]:
		var pages: Array[Page] = []
		var entry: Entry = entries[at]
		var banner: String = ""
		if entry.section != _section:
			_section = entry.section
			banner = _section
		if entry.callout != null:
			entry.callout.inline = Booklet._fits_inline(entry.callout, sheet) \
				and not entry.callout.own_pages
			if not entry.callout.inline:
				for page: Page in Booklet._callout_pages(entry.callout,
						float(at) / float(_total), sheet):
					pages.append(page)
		# A frozen page on the page it kept (pagetools); a locked one holds
		# the steps it held, whatever page breaks, sections or steps a page
		# say since, and no more: its things stay where they were put.
		var on: BookletSheet = entry.own_sheet if entry.own_sheet != null else sheet
		var area: Rect2 = Booklet.content(on)
		if not banner.is_empty():
			area = Rect2(area.position + Vector2(0.0, BANNER),
				area.size - Vector2(0.0, BANNER))
		var run: Array[Entry] = []
		var holds: int = entry.lock if entry.lock > 0 else most
		for index: int in range(at, mini(at + holds, entries.size())):
			var next_one: Entry = entries[index]
			if index > at and (next_one.callout != null or next_one.lock > 0
					or next_one.own_sheet != null):
				break
			if index > at and entry.lock <= 0 and (next_one.section != _section
					or not next_one.page_break.is_empty() or entries[index - 1].page_break == "alone"):
				break
			next_one.held = entry.lock > 0
			run.append(next_one)
		# A locked page holds exactly its steps, however they now fit
		# (ptreview F4): never split by the sizes a page of four needs.
		var page := Booklet._held_page(run, area, on) if entry.lock > 0 \
			else Booklet._best_page(run, area, false, most, on)
		page.banner = banner
		Booklet._settle(page)
		page.progress = float(at + page.entries.size()) / float(_total)
		pages.append(page)
		at += page.entries.size()
		for laid: Page in pages:
			laid.number = first_page + made
			made += 1
			for one: Entry in laid.entries:
				one.page = laid.number
		return pages


## A locked page: every step of [param run] on it, as many as it held when
## it was locked, at the best of the arrangements of that many (three in
## three of the four panels of four), however small that is.
static func _held_page(run: Array[Entry], area: Rect2, sheet: BookletSheet) -> Page:
	var count: int = run.size()
	var best: Array = []
	var best_scale: float = -1.0
	for panels: Array in _arrangements(4 if count == 3 else count, area):
		var scale: float = _page_scale(run, panels.slice(0, count))
		if scale > best_scale:
			best_scale = scale
			best = panels
	var page := Page.new()
	page.kind = "steps"
	page.sheet = sheet
	for index: int in count:
		_place(run[index], best[index], best_scale, sheet.size())
		page.entries.append(run[index])
	return page


## Where each item of [param page]'s steps is now, as BookletLooks "place"
## keeps it, for a lock to hold them there (Shell.change_look "page_lock"):
## [[entry, place]], each step's own placed items as they were, and the
## booklet's laid-out ones where it laid them, the picture as big as it is
## drawn so it is drawn no bigger, the number under the parts list going
## with it. As Apply to later pages places a page.
static func held_places(page: Page) -> Array:
	var out: Array = []
	for entry: Entry in page.entries:
		var place: Dictionary = entry.place.duplicate(true)
		if not place.has("picture"):
			var need: Vector2 = entry.subject.size.max(Vector2.ONE) * entry.scale / 0.94
			place["picture"] = BookletLooks.said_rect(Rect2(entry.free.get_center() - need * 0.5,
				need))
		if not entry.lots.is_empty() and not place.has("parts"):
			# As wide as the box is drawn: the width it wraps at is wider, and
			# a placed list is drawn at least as wide as it was placed.
			place["parts"] = [snappedf(entry.parts_rect.position.x, 0.1),
				snappedf(entry.parts_rect.position.y, 0.1), snappedf(entry.parts_rect.size.x, 0.1)]
		# The number under the parts list goes with it, as the booklet puts it.
		if not place.has("number") and entry.lots.is_empty():
			place["number"] = [snappedf(entry.number_at.x, 0.1), snappedf(entry.number_at.y, 0.1)]
		if entry.callout != null and entry.callout.inline and not place.has("callout"):
			place["callout"] = BookletLooks.said_rect(entry.callout.box)
		out.append([entry, place])
	return out


## The fullest page the run can make that is still big enough to read.
static func _best_page(run: Array[Entry], area: Rect2, framed: bool,
		most: int = 4, sheet: BookletSheet = null) -> Page:
	var on: BookletSheet = sheet if sheet != null else BookletSheet.new()
	for count: int in [4, 2, 1]:
		if count > run.size() or count > most:
			continue
		var group: Array[Entry] = run.slice(0, count)
		if count == 4 and group.any(func(e: Entry) -> bool: return e.callout != null):
			continue
		var best: Array = []
		var best_scale: float = -1.0
		for panels: Array in _arrangements(count, area):
			var scale: float = _page_scale(group, panels)
			if scale > best_scale:
				best_scale = scale
				best = panels
		var least: float = FOUR_UP if count == 4 else (TWO_UP if count == 2 else 0.0)
		if best_scale < least:
			continue
		var page := Page.new()
		page.kind = "callout" if framed else "steps"
		page.sheet = on
		for index: int in group.size():
			_place(group[index], best[index], best_scale, on.size())
			page.entries.append(group[index])
		return page
	# Nothing fits even alone: one to a page, at whatever size it takes.
	var single := Page.new()
	single.kind = "callout" if framed else "steps"
	single.sheet = on
	_place(run[0], area, _page_scale([run[0]], [area]), on.size())
	single.entries.append(run[0])
	return single


## The panels a page of [param count] is cut into: four as two by two,
## two side by side or one above the other, one as the whole.
static func _arrangements(count: int, area: Rect2) -> Array:
	var half_w: float = (area.size.x - GUTTER) * 0.5
	var half_h: float = (area.size.y - GUTTER) * 0.5
	if count == 4:
		var four: Array = []
		for row: int in 2:
			for column: int in 2:
				four.append(Rect2(area.position + Vector2(
					column * (half_w + GUTTER), row * (half_h + GUTTER)),
					Vector2(half_w, half_h)))
		return [four]
	if count == 2:
		return [
			[Rect2(area.position, Vector2(half_w, area.size.y)),
				Rect2(area.position + Vector2(half_w + GUTTER, 0.0),
					Vector2(half_w, area.size.y))],
			[Rect2(area.position, Vector2(area.size.x, half_h)),
				Rect2(area.position + Vector2(0.0, half_h + GUTTER),
					Vector2(area.size.x, half_h))],
		]
	return [[area]]


## The one scale every step on the page can be drawn at: the smallest of
## the scales each fits at, so the model does not change size from one
## step to the next on the same page.
static func _page_scale(group: Array, panels: Array) -> float:
	var scale: float = INF
	for index: int in group.size():
		var entry: Entry = group[index]
		# A 1:1 guide wider than the panel cannot be made smaller: the page
		# takes fewer steps.
		if _header(entry, panels[index]).x > (panels[index] as Rect2).size.x:
			return 0.0
		scale = minf(scale, minf(_most(entry), _fit(entry, panels[index])[0] / _grown(entry)))
	return scale


## The largest [param entry] may be drawn, in mm an LDU: ten millimetres a
## stud, or, for a step its designer gave a page alone, as large as fills
## it up to three times that. A small model alone at ten millimetres a stud
## sat small in the middle of its page.
static func _most(entry: Entry) -> float:
	return MOST_SCALE * (ALONE_MOST if entry.page_break == "alone" else 1.0)


## How much larger than the page's other steps its designer drew [param
## entry]: its size, and its zoom, which frames a smaller part of the model
## in the same room (BookletMaker._zoomed).
static func _grown(entry: Entry) -> float:
	return maxf(entry.size, 0.1) * maxf(entry.zoom, 0.1)


## How big the step's model can be drawn in [param panel], and where:
## [scale, free rect].
static func _fit(entry: Entry, panel: Rect2) -> Array:
	var header: Vector2 = _header(entry, panel)
	var box: Vector2 = Vector2.ZERO
	if entry.callout != null:
		box = _callout_size(entry.callout, panel)
	var options: Array[Rect2] = []
	var top: float = maxf(header.y, box.y) + 3.0
	options.append(Rect2(panel.position + Vector2(0.0, top),
		Vector2(panel.size.x, panel.size.y - top)))
	var left: float = header.x + 3.0
	var right: float = (box.x + 3.0) if box.x > 0.0 else 0.0
	options.append(Rect2(panel.position + Vector2(left, 0.0),
		Vector2(panel.size.x - left - right, panel.size.y)))
	if box.x > 0.0:
		options.append(Rect2(panel.position + Vector2(left, box.y + 3.0),
			Vector2(panel.size.x - left, panel.size.y - box.y - 3.0)))
	var best_scale: float = 0.0
	var best: Rect2 = options[0]
	var size: Vector2 = entry.subject.size.max(Vector2(1.0, 1.0))
	for option: Rect2 in options:
		if option.size.x <= 4.0 or option.size.y <= 4.0:
			continue
		var scale: float = minf(option.size.x * 0.94 / size.x,
			option.size.y * 0.94 / size.y)
		if scale > best_scale:
			best_scale = scale
			best = option
	return [minf(best_scale, _most(entry) * _grown(entry)), best]


static func _place(entry: Entry, panel: Rect2, scale: float, page: Vector2 = PAGE) -> void:
	entry.panel = panel
	entry.rect = panel
	# Larger or smaller than the page's other steps where its designer said.
	entry.scale = minf(scale * _grown(entry), _fit(entry, panel)[0]) \
		if not is_equal_approx(_grown(entry), 1.0) else scale
	entry.number_size = _number_size(entry, panel)
	entry.parts_width = _parts_width(entry, panel)
	var parts: Vector2 = _parts_size(entry.lots, entry.parts_width)
	entry.parts_rect = Rect2(panel.position, parts) if not entry.lots.is_empty() else Rect2()
	entry.number_at = panel.position + Vector2(0.4,
		(parts.y + 1.6) if not entry.lots.is_empty() else 0.0)
	if entry.callout != null:
		var size: Vector2 = _callout_size(entry.callout, panel)
		entry.callout.box = Rect2(Vector2(panel.end.x - size.x, panel.position.y), size)
		_cells(entry.callout)
	entry.free = _fit(entry, panel)[1]
	# Centred where it fits, not stretched: the free rect is narrowed to
	# what the model needs at the page's scale.
	var need: Vector2 = entry.subject.size * scale / 0.94
	var free: Rect2 = entry.free
	entry.free = Rect2(free.get_center() - need.min(free.size) * 0.5,
		need.min(free.size))
	_by_hand(entry, page)


## What its designer placed by hand, where they placed it (BookletLooks
## "place"), within the page: the picture filling the rect it was given,
## the parts box as wide as it was made, the number under it unless it was
## placed itself, the callout box's pictures fitted to its new size. On a
## page [param page] mm.
static func _by_hand(entry: Entry, page: Vector2 = PAGE) -> void:
	# Placed in a room the step no longer has (a step edit or a page break
	# moved it): what was placed goes with the step, into its room now. On
	# a locked page it stays where it was put (ptreview F3).
	if entry.room.size.x > 0.0 and not entry.held \
			and not BookletLooks.same_room(entry.room, entry.panel):
		var moved: Dictionary = BookletLooks.rebased({"place": entry.place, "notes": entry.notes,
			"arrows": entry.drawn_arrows, "panel": BookletLooks.said_rect(entry.room)}, entry.panel)
		entry.place = moved.get("place", {})
		entry.notes = moved.get("notes", [])
		entry.drawn_arrows = moved.get("arrows", [])
		entry.room = entry.panel
	if entry.place.is_empty():
		return
	if entry.place.has("picture"):
		var at: Rect2 = _on_page(BookletLooks.rect_of(entry.place["picture"]), Vector2(8, 8), page)
		entry.rect = at
		var size: Vector2 = entry.subject.size.max(Vector2(1.0, 1.0))
		entry.scale = minf(at.size.x * 0.94 / size.x, at.size.y * 0.94 / size.y)
		entry.free = at
	if entry.place.has("parts") and not entry.lots.is_empty():
		var at: Rect2 = BookletLooks.rect_of(entry.place["parts"])
		entry.parts_width = maxf(at.size.x, 12.0)
		var parts: Vector2 = _parts_size(entry.lots, entry.parts_width)
		# As wide as it was made, and wider where a part needs it.
		parts.x = maxf(parts.x, entry.parts_width)
		entry.parts_rect = _on_page(Rect2(at.position, parts), parts, page)
		entry.number_at = entry.parts_rect.position + Vector2(0.4, parts.y + 1.6)
	if entry.place.has("number"):
		var at: Rect2 = BookletLooks.rect_of(entry.place["number"])
		var size := Vector2(entry.number_size * 0.62 * str(entry.number).length() + 1.0,
			entry.number_size)
		entry.number_at = _on_page(Rect2(at.position, size), size, page).position
	if entry.callout != null and entry.place.has("callout"):
		entry.callout.box = _on_page(BookletLooks.rect_of(entry.place["callout"]),
			Vector2(12, 12), page)
		_cells(entry.callout)


## Nothing on a page of steps drawn over anything else. A page laid out by
## the booklet alone has nothing on top of anything; a page laid out by
## hand can, when a step's page changes round what was placed on it, or an
## item is dropped on another. Each thing keeps its place in turn — what its
## designer placed, step by step, then what the booklet laid out, then words
## and pictures — and one that would land on a thing already kept goes to
## the nearest free room of its size on the page, or, for a picture, a
## callout or a picture of the designer's, smaller (down to half), and is
## said in [member Page.overlaps], for the page editor and a session to say.
## One with no room anywhere stays, and is said as not moved. Words or a
## picture its designer turned are judged by their turned outline, which is
## what the page draws: by its box, one turned 30° beside another was left
## lying on it.
static func _settle(page: Page) -> void:
	page.overlaps.clear()
	var by_hand: bool = page.entries.any(func(entry: Entry) -> bool:
		return not entry.place.is_empty() or not entry.notes.is_empty() \
			or not entry.drawn_arrows.is_empty())
	for entry: Entry in page.entries:
		entry.clear = by_hand
	var kept: Array = []
	# A callout's preview keeps its corner of its first page.
	if page.preview != null and not page.entries.is_empty():
		kept.append({"entry": page.entries[0], "kind": "preview", "rect": page.preview.preview_box})
	for thing: Dictionary in things_on(page):
		var turn: float = float(thing.get("turn", 0.0))
		var under: Dictionary = _under(thing["rect"], kept, turn)
		if under.is_empty():
			kept.append(thing)
			continue
		var spot: Array = _free_spot(thing["rect"], kept, _room_of(page),
			str(thing["kind"]) in ["picture", "callout", "image"], turn)
		var said: Dictionary = {"step": (thing["entry"] as Entry).number, "item": thing["kind"],
			"on_step": (under["entry"] as Entry).number, "on_item": under["kind"],
			"moved": not spot.is_empty()}
		if thing.has("index"):
			said["index"] = thing["index"]
		if under.has("index"):
			said["on_index"] = under["index"]
		page.overlaps.append(said)
		if not spot.is_empty():
			_move_thing(thing, spot[0], float(spot[1]))
			thing["rect"] = spot[0]
		kept.append(thing)


## The part of [param page] things may be moved into: inside its margins,
## under its banner; inside the frame of a callout's own page.
static func _room_of(page: Page) -> Rect2:
	if page.kind == "callout":
		return page.frame.grow(-2.0)
	var area: Rect2 = content(page.sheet)
	if not page.banner.is_empty():
		area = Rect2(area.position + Vector2(0.0, BANNER), area.size - Vector2(0.0, BANNER))
	return area


## Two things overlap where they share more than this, in mm, both ways.
const OVERLAP := 0.6


## What [method _settle] found on [param page], as a person reads it: "step
## 6's picture was on step 5's picture: moved off it", or "".
static func overlaps_said(page: Page) -> String:
	var said := PackedStringArray()
	for one: Dictionary in page.overlaps:
		said.append("step %d's %s was on step %d's %s: %s" % [int(one["step"]),
			_thing_word(str(one["item"])), int(one["on_step"]), _thing_word(str(one["on_item"])),
			"moved off it" if bool(one["moved"]) else "there is no room on the page to move it"])
	return "; ".join(said)


static func _thing_word(kind: String) -> String:
	return {"parts": "parts list", "text": "words", "image": "added picture",
		"preview": "sub-model preview"}.get(kind, kind)


## What is on a page of steps, each a box in page mm, in the order they
## keep their place ([method _settle]): [{entry, kind, rect, index (a
## note's)}]. A picture is the model as drawn in it, not its box; a parts
## box carries its number (and turn sign) under it unless the number was
## placed on its own.
static func things_on(page: Page) -> Array:
	var placed: Array = []
	var laid: Array = []
	var notes: Array = []
	for entry: Entry in page.entries:
		var own: Array = []
		own.append({"kind": "picture", "rect": ink_of(entry), "hand": entry.place.has("picture")})
		var header: Rect2 = number_rect(entry)
		if not entry.name.is_empty():
			header = header.merge(name_rect(entry))
		if entry.turned:
			header = header.merge(sign_rect(entry))
		# Its guides go with its number.
		if extras_rect(entry).size.x > 0.0:
			header = header.merge(extras_rect(entry))
		if entry.lots.is_empty():
			own.append({"kind": "number", "rect": header, "hand": entry.place.has("number")})
		elif entry.place.has("number"):
			own.append({"kind": "parts", "rect": entry.parts_rect, "hand": entry.place.has("parts")})
			own.append({"kind": "number", "rect": header, "hand": true})
		else:
			own.append({"kind": "parts", "rect": entry.parts_rect.merge(header),
				"hand": entry.place.has("parts")})
		if entry.callout != null:
			own.append({"kind": "callout", "rect": entry.callout.box,
				"hand": entry.place.has("callout")})
		for thing: Dictionary in own:
			thing["entry"] = entry
			(placed if bool(thing["hand"]) else laid).append(thing)
		for at: int in entry.notes.size():
			var note: Variant = entry.notes[at]
			if note is Dictionary and ((note as Dictionary).has("text") or (note as Dictionary).has("image")):
				notes.append({"entry": entry, "kind": "text" if (note as Dictionary).has("text") else "image",
					"rect": BookletLooks.rect_of(note.get("at", [])), "index": at,
					"turn": BookletLooks.turn_of(note)})
	return placed + laid + notes


## The model as drawn in [param entry]'s picture, on the page.
static func ink_of(entry: Entry) -> Rect2:
	var need: Vector2 = entry.subject.size * entry.scale
	return Rect2(entry.free.get_center() - need * 0.5, need)


## The step's number on the page.
static func number_rect(entry: Entry) -> Rect2:
	return Rect2(entry.number_at, Vector2(entry.number_size * 0.62 * str(entry.number).length() + 1.0,
		entry.number_size))


## A step's name beside its number: its words' size, how far from the
## number, the most it is across before it wraps, and its lines' height.
const NAME_SIZE := 3.6
const NAME_GAP := 2.0
const NAME_WIDE := 64.0
const NAME_LINE := 1.2


## Where [param entry]'s name is printed: right of its number, its first
## line's middle level with the number's when it is one line, its top at
## the number's when it wraps; no wider than the room its panel gives it
## right of the number, nor than NAME_WIDE. Zero when it has none.
static func name_rect(entry: Entry) -> Rect2:
	if entry.name.is_empty():
		return Rect2(number_rect(entry).end - Vector2(0.0, entry.number_size), Vector2.ZERO)
	var number: Rect2 = number_rect(entry)
	var size: Vector2 = name_size(entry.name, _name_room(entry))
	return Rect2(Vector2(number.end.x + NAME_GAP,
		number.position.y + maxf(0.0, (entry.number_size - size.y) * 0.5)), size)


## How wide [param entry]'s name may be before it wraps: the room its panel
## gives it right of its number, at most NAME_WIDE.
static func _name_room(entry: Entry) -> float:
	if entry.panel.size.x <= 0.0:
		return NAME_WIDE
	return clampf(entry.panel.end.x - number_rect(entry).end.x - NAME_GAP, 12.0, NAME_WIDE)


## How much room [param name] takes printed at NAME_SIZE, wrapped at
## [param room] mm ([method name_lines]): [widest line, lines' height].
static func name_size(name: String, room: float) -> Vector2:
	var lines: PackedStringArray = name_lines(name, room)
	var widest: float = 0.0
	for line: String in lines:
		widest = maxf(widest, Helvetica.text_width(line, NAME_SIZE, true))
	# Each line a line of type high, NAME_LINE apart (Booklet._entry).
	return Vector2(minf(widest, room),
		maxf(0.0, lines.size() - 1.0) * NAME_SIZE * NAME_LINE + NAME_SIZE)


## [param name]'s lines at NAME_SIZE, wrapped between words at [param room]
## mm, and a word wider than that alone broken where it passes it. The page
## prints these lines as they are, each a line of its own: a browser's type
## is not the PDF's, and wrapping where its own measure said would have put
## a third line over the turn sign under the number.
static func name_lines(name: String, room: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line: String = ""
	for word: String in name.split(" ", false):
		var joined: String = word if line.is_empty() else line + " " + word
		if Helvetica.text_width(joined, NAME_SIZE, true) <= room:
			line = joined
			continue
		if not line.is_empty():
			lines.append(line)
		line = word
		while line.length() > 1 and Helvetica.text_width(line, NAME_SIZE, true) > room:
			var cut: int = line.length() - 1
			while cut > 1 and Helvetica.text_width(line.left(cut), NAME_SIZE, true) > room:
				cut -= 1
			# Between letters as a reader sees them, never inside an emoji
			# of several or a letter and its accents (BookletLooks.cut).
			var whole: int = BookletLooks.cut(line, cut).length()
			cut = whole if whole > 0 else cut
			lines.append(line.left(cut))
			line = line.substr(cut)
	if not line.is_empty():
		lines.append(line)
	return lines


## The turn sign's square: under the step's number, as a LEGO booklet puts
## it, as wide as the number is high and a quarter more.
static func sign_rect(entry: Entry) -> Rect2:
	var size: float = entry.number_size * SIGN
	return Rect2(Vector2(entry.number_at.x, under_number(entry) + SIGN_GAP), Vector2(size, size))


## Where what goes under a step's number starts: under the number, or under
## its name beside it where that wraps lower ([method name_rect]).
static func under_number(entry: Entry) -> float:
	var bottom: float = entry.number_at.y + entry.number_size
	if not entry.name.is_empty():
		bottom = maxf(bottom, name_rect(entry).end.y)
	return bottom


## The turn sign's size against the step number's height, and the gap above it.
const SIGN := 1.25
const SIGN_GAP := 2.0


## The first of [param kept] that [param rect], turned [param turn]
## degrees about its middle, overlaps, or {}.
static func _under(rect: Rect2, kept: Array, turn: float = 0.0) -> Dictionary:
	for thing: Dictionary in kept:
		if overlaps(rect, turn, thing["rect"], float(thing.get("turn", 0.0))):
			return thing
	return {}


## Whether [param a] and [param b], each turned clockwise about its middle
## by [param a_turn] and [param b_turn] degrees as the page draws it, share
## more than OVERLAP mm both ways.
static func overlaps(a: Rect2, a_turn: float, b: Rect2, b_turn: float) -> bool:
	var shared: Rect2 = outline_box(a, a_turn).intersection(outline_box(b, b_turn))
	if shared.size.x <= OVERLAP or shared.size.y <= OVERLAP:
		return false
	if is_zero_approx(a_turn) and is_zero_approx(b_turn):
		return true
	for part: PackedVector2Array in Geometry2D.intersect_polygons(outline(a, a_turn),
			outline(b, b_turn)):
		var box := Rect2(part[0], Vector2.ZERO)
		for point: Vector2 in part:
			box = box.expand(point)
		if box.size.x > OVERLAP and box.size.y > OVERLAP:
			return true
	return false


## [param rect]'s corners turned clockwise about its middle by [param turn]
## degrees, as CSS's rotate() turns a word or picture on the page.
static func outline(rect: Rect2, turn: float) -> PackedVector2Array:
	var middle: Vector2 = rect.get_center()
	var out := PackedVector2Array()
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)]:
		out.append(middle + (corner - middle).rotated(deg_to_rad(turn)))
	return out


## The box round [method outline].
static func outline_box(rect: Rect2, turn: float) -> Rect2:
	if is_zero_approx(turn):
		return rect
	var corners: PackedVector2Array = outline(rect, turn)
	var box := Rect2(corners[0], Vector2.ZERO)
	for corner: Vector2 in corners:
		box = box.expand(corner)
	return box


## The nearest room on the page, on a 2 mm grid from where [param rect] was,
## that overlaps none of [param kept]: [rect, scale], or []. One turned
## [param turn] degrees is kept inside [param area] by its turned outline.
static func _free_spot(rect: Rect2, kept: Array, area: Rect2, can_shrink: bool,
		turn: float = 0.0) -> Array:
	var whole: Rect2 = area
	for scale: float in ([1.0, 0.85, 0.7, 0.55] if can_shrink else [1.0]):
		var size: Vector2 = rect.size * scale
		var out: Vector2 = (outline_box(Rect2(Vector2.ZERO, size), turn).size - size) * 0.5
		area = whole.grow_individual(-out.x, -out.y, -out.x, -out.y)
		if size.x > area.size.x or size.y > area.size.y:
			continue
		var best: Rect2 = Rect2()
		var nearest: float = INF
		var x: float = area.position.x + fposmod(rect.position.x - area.position.x, 2.0)
		while x + size.x <= area.end.x + 0.01:
			var y: float = area.position.y + fposmod(rect.position.y - area.position.y, 2.0)
			while y + size.y <= area.end.y + 0.01:
				var at := Rect2(Vector2(x, y), size)
				var away: float = at.get_center().distance_squared_to(rect.get_center())
				if away < nearest and _under(at, kept, turn).is_empty():
					best = at
					nearest = away
				y += 2.0
			x += 2.0
		if nearest < INF:
			return [best, scale]
	return []


## [param thing] put at [param to], [param scale] the size it was.
static func _move_thing(thing: Dictionary, to: Rect2, scale: float) -> void:
	var entry: Entry = thing["entry"]
	var was: Rect2 = thing["rect"]
	var by: Vector2 = to.position - was.position
	match str(thing["kind"]):
		"picture":
			entry.rect.position += to.get_center() - was.get_center()
			entry.free = Rect2(to.get_center() - entry.free.size * scale * 0.5, entry.free.size * scale)
			entry.scale *= scale
		"parts":
			entry.parts_rect.position += by
			if not entry.place.has("number"):
				entry.number_at += by
		"number":
			entry.number_at += by
		"callout":
			entry.callout.box = Rect2(entry.callout.box.position + by, entry.callout.box.size * scale)
			_cells(entry.callout)
		"text", "image":
			# A copy: the notes are the look's own until here.
			entry.notes = entry.notes.duplicate(true)
			entry.notes[int(thing["index"])]["at"] = BookletLooks.said_rect(to)


## Where an item dragged on the page comes to rest: [param at] moved, or
## with [param resize] its far corner moved, onto the nearest of the page's
## margins and middle and the edges and middles of [param others] (Rect2s
## in page mm) within SNAP mm, each way on its own. A guide of [param
## guides] ({"x": [mm], "y": [mm]}, BookletLooks.guides) within SNAP comes
## first: its designer put it there to line things up on. {"rect": Rect2,
## "lines": [["x" or "y", mm]] for the guides it snapped to}.
static func snapped_to(at: Rect2, others: Array, resize: bool = false,
		guides: Dictionary = {}, sheet: BookletSheet = null) -> Dictionary:
	var area: Rect2 = content(sheet)
	var middle: Vector2 = (sheet.size() if sheet != null else PAGE) * 0.5
	var xs: Array = [area.position.x, area.end.x, middle.x]
	var ys: Array = [area.position.y, area.end.y, middle.y]
	for other: Variant in others:
		var rect: Rect2 = other
		xs.append_array([rect.position.x, rect.end.x, rect.get_center().x])
		ys.append_array([rect.position.y, rect.end.y, rect.get_center().y])
	var out: Rect2 = at
	var lines: Array = []
	var edges_x: Array = [at.end.x] if resize else [at.position.x, at.get_center().x, at.end.x]
	var edges_y: Array = [at.end.y] if resize else [at.position.y, at.get_center().y, at.end.y]
	var by_x: Array = _nearest(edges_x, guides.get("x", []))
	if by_x.is_empty():
		by_x = _nearest(edges_x, xs)
	if not by_x.is_empty():
		if resize:
			out.size.x += float(by_x[0])
		else:
			out.position.x += float(by_x[0])
		lines.append(["x", by_x[1]])
	var by_y: Array = _nearest(edges_y, guides.get("y", []))
	if by_y.is_empty():
		by_y = _nearest(edges_y, ys)
	if not by_y.is_empty():
		if resize:
			out.size.y += float(by_y[0])
		else:
			out.position.y += float(by_y[0])
		lines.append(["y", by_y[1]])
	return {"rect": out, "lines": lines}


## The nearest of [param targets] to any of [param edges] within SNAP:
## [how far to move, the target], or [].
static func _nearest(edges: Array, targets: Array) -> Array:
	var best: Array = []
	for edge: Variant in edges:
		for target: Variant in targets:
			var gap: float = float(target) - float(edge)
			if absf(gap) <= SNAP and (best.is_empty() or absf(gap) < absf(float(best[0]))):
				best = [gap, float(target)]
	return best


## [param at] kept on the page, [param page] mm, no smaller than [param least].
static func _on_page(at: Rect2, least: Vector2, page: Vector2 = PAGE) -> Rect2:
	var size: Vector2 = at.size.max(least).min(page)
	var position: Vector2 = at.position.clamp(Vector2.ZERO, page - size)
	return Rect2(position, size)


## Its number's height: smaller on a small panel and in a callout, and as
## much bigger as its page was set up to have them (BookletSheet.number).
static func _number_size(entry: Entry, panel: Rect2) -> float:
	if entry.in_callout:
		return NUMBER_SMALL * entry.number_scale
	return (NUMBER if panel.size.y > 120.0 else NUMBER_SMALL) * entry.number_scale


## The parts box and the number under it, as one block: [width, height].
static func _header(entry: Entry, panel: Rect2) -> Vector2:
	var parts: Vector2 = _parts_size(entry.lots, _parts_width(entry, panel))
	var number: float = _number_size(entry, panel)
	var numbered: float = number * 0.62 * str(entry.number).length() + 1.0
	var width: float = maxf(parts.x, numbered)
	var height: float = parts.y + (1.6 if not entry.lots.is_empty() else 0.0) + number
	if not entry.name.is_empty():
		# Its name beside the number (name_rect), wrapped to the panel.
		var room: float = clampf(panel.size.x - 0.4 - numbered - NAME_GAP, 12.0, NAME_WIDE)
		var named: Vector2 = name_size(entry.name, room)
		width = maxf(width, numbered + NAME_GAP + named.x)
		height += maxf(0.0, named.y - number)
	if entry.turned:
		# The turn sign under the number, as a LEGO booklet puts it.
		width = maxf(width, number * SIGN)
		height += number * SIGN + SIGN_GAP
	# Its colour guide and 1:1 guides under them, below its hidden colours'
	# lines.
	var extras: Vector2 = _extras_size(entry)
	if extras.y > 0.0:
		width = maxf(width, extras.x)
		height += 1.2 + MARK_LINE * entry.marks.size() + extras.y
	return Vector2(width, height)


## A hidden colour's line under the number, and a colour guide's line.
const MARK_LINE := 3.4
## The colour guide's and the 1:1 guide's boxes: their padding, the gap
## between them, the 1:1 ring's size and the room its "1:1" takes.
const GUIDE_PAD := 1.4
const GUIDE_GAP := 1.6
const RING := 5.2
const GUIDE_LABEL := 3.0


## Where a step's guides start on the page: under its number, its turn
## sign and the lines of its hidden colours.
static func _extras_top(entry: Entry) -> Vector2:
	var y: float = (sign_rect(entry).end.y if entry.turned
		else under_number(entry)) + 1.2
	return Vector2(entry.number_at.x, y + MARK_LINE * entry.marks.size())


## The colour guide's box and each 1:1 guide's, one under another:
## [colour guide's rect (zero when none), [each 1:1 guide's rect]].
static func _extras(entry: Entry) -> Array:
	var at: Vector2 = _extras_top(entry)
	var colours := Rect2(at, Vector2.ZERO)
	if not entry.colours.is_empty():
		var widest: float = 0.0
		for colour: Dictionary in entry.colours:
			widest = maxf(widest, Helvetica.text_width(str(colour["name"]), 2.6, true))
		colours.size = Vector2(GUIDE_PAD * 2.0 + 3.4 + widest,
			GUIDE_PAD * 2.0 + MARK_LINE * entry.colours.size() - 0.8)
		at.y += colours.size.y + GUIDE_GAP
	var guides: Array = []
	for guide: Dictionary in entry.actual:
		var picture: Vector2 = guide["size"]
		var box := Rect2(at, Vector2(GUIDE_PAD * 2.0 + picture.x + GUIDE_GAP + RING,
			GUIDE_PAD * 2.0 + GUIDE_LABEL + maxf(picture.y, RING)))
		guides.append(box)
		at.y += box.size.y + GUIDE_GAP
	return [colours, guides]


## The room a step's guides take, all told: [width, height].
static func _extras_size(entry: Entry) -> Vector2:
	if entry.colours.is_empty() and entry.actual.is_empty():
		return Vector2.ZERO
	var laid: Array = _extras(entry)
	var whole: Rect2 = laid[0]
	for box: Rect2 in laid[1]:
		whole = box if whole.size.x <= 0.0 else whole.merge(box)
	return Vector2(whole.size.x, whole.end.y - _extras_top(entry).y)


## Where a step's guides are on the page, all told; zero when it has none.
static func extras_rect(entry: Entry) -> Rect2:
	var size: Vector2 = _extras_size(entry)
	return Rect2(_extras_top(entry), size) if size.y > 0.0 else Rect2()


## Each 1:1 guide's part picture on the page, drawn at its real size: the
## part's ends are its length apart, in mm, across the picture's middle
## ([member Entry.actual]).
static func actual_rects(entry: Entry) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var boxes: Array = _extras(entry)[1]
	for index: int in boxes.size():
		var box: Rect2 = boxes[index]
		var picture: Vector2 = entry.actual[index]["size"]
		var room: float = maxf(picture.y, RING)
		var at := Rect2(box.position + Vector2(GUIDE_PAD,
			GUIDE_PAD + GUIDE_LABEL + (room - picture.y) * 0.5), picture)
		# Drawn to the length its outline reads at (BookletMaker._draw_actual).
		var fit: float = float(entry.actual[index].get("fit", 1.0))
		out.append(Rect2(at.get_center() - at.size * fit * 0.5, at.size * fit))
	return out


## How wide the parts box may be: most of the panel, less the callout
## box beside it.
static func _parts_width(entry: Entry, panel: Rect2) -> float:
	var widest: float = panel.size.x * 0.62
	if entry.callout != null:
		widest = minf(widest, panel.size.x - _callout_size(entry.callout, panel).x - 4.0)
	return maxf(widest, 30.0)


## The parts box: the parts in rows, each over its "2x", no wider than
## [param widest].
static func _parts_size(lots: Array[Lot], widest: float) -> Vector2:
	if lots.is_empty():
		return Vector2.ZERO
	var rows: Array = _rows(lots, widest)
	var width: float = 0.0
	var height: float = PAD
	for row: Array in rows:
		width = maxf(width, float(row[1]))
		height += float(row[2]) + QUANTITY + 1.0 + float(row[3])
	return Vector2(width + PAD * 2.0, height + PAD - 1.0)


## [[lots], width, tallest picture, how much taller its places make it]
## per row.
static func _rows(lots: Array[Lot], widest: float) -> Array:
	var rows: Array = []
	var row: Array[Lot] = []
	var width: float = 0.0
	var tallest: float = 0.0
	var placed: float = 0.0
	for lot: Lot in lots:
		var cell: float = cell_width(lot)
		if not row.is_empty() and width + PAD + cell > widest - PAD * 2.0:
			rows.append([row, width, tallest, placed])
			row = []
			width = 0.0
			tallest = 0.0
			placed = 0.0
		width += (PAD if not row.is_empty() else 0.0) + cell
		tallest = maxf(tallest, lot.size.y)
		if not lot.place.is_empty():
			placed = PLACE_LINE
		row.append(lot)
	if not row.is_empty():
		rows.append([row, width, tallest, placed])
	return rows


## A part's place under its count, in mm: its size, and the room its line
## takes under the count (partplaces). A box with no place set is laid out
## as it always was, to the hundredth of a millimetre.
const PLACE_SIZE := 2.2
const PLACE_LINE := 2.8


## What a part's place says under its count: "from drawer 3", or "".
static func place_words(lot: Lot) -> String:
	return "from " + lot.place if not lot.place.is_empty() else ""


## How wide a part's cell in a parts box is: its picture, its "2x", and
## its place's words.
static func cell_width(lot: Lot) -> float:
	var cell: float = maxf(lot.size.x, QUANTITY * 2.0)
	if not lot.place.is_empty():
		cell = maxf(cell, Helvetica.text_width(place_words(lot), PLACE_SIZE, false) + 0.4)
	return cell


## The callout box on the attach step's panel: a cell for each of its
## steps (or one for the finished assembly, when its steps had pages of
## their own), side by side.
static func _callout_size(callout: Callout, panel: Rect2) -> Vector2:
	var count: int = callout.steps.size() if callout.inline else 1
	var scale: float = _cell_scale(callout, panel, count)
	var cell: Vector2 = _cell_size(callout, scale)
	return Vector2(cell.x * count + PAD * (count + 1),
		cell.y + PAD * 2.0 + (QUANTITY + 1.0 if callout.times > 1 else 0.0))


static func _cell_scale(callout: Callout, panel: Rect2, count: int) -> float:
	var top: float = CALLOUT_NUMBER + 1.0 if callout.inline else 1.0
	var widest: float = (panel.size.x * 0.56 - PAD * (count + 1)) / count
	var tallest: float = panel.size.y * 0.4 - top - PAD * 2.0
	var size: Vector2 = callout.extent()
	return minf(MOST_SCALE * 0.8, minf((widest - 2.0) / size.x, (tallest - 2.0) / size.y))


static func _cell_size(callout: Callout, scale: float) -> Vector2:
	var top: float = CALLOUT_NUMBER + 1.0 if callout.inline else 1.0
	return callout.extent() * scale + Vector2(2.0, 2.0 + top)


## Whether the callout's steps fit in a box on a whole page's panel at a
## size that can be read; if not, they get pages of their own.
static func _fits_inline(callout: Callout, sheet: BookletSheet = null) -> bool:
	if callout.steps.size() > 3:
		return false
	callout.inline = true
	return _cell_scale(callout, content(sheet), callout.steps.size()) >= 0.16


static func _cells(callout: Callout) -> void:
	var count: int = callout.steps.size() if callout.inline else 1
	callout.cells.clear()
	var cell: Vector2 = (callout.box.size - Vector2(PAD * (count + 1),
		PAD * 2.0 + (QUANTITY + 1.0 if callout.times > 1 else 0.0)))
	cell.x /= count
	for index: int in count:
		callout.cells.append(Rect2(callout.box.position
			+ Vector2(PAD + index * (cell.x + PAD), PAD), cell))
	var top: float = CALLOUT_NUMBER + 1.0 if callout.inline else 1.0
	var size: Vector2 = callout.extent()
	callout.cell_scale = minf((cell.x - 2.0) / size.x, (cell.y - 2.0 - top) / size.y)


## A long sub-assembly's own pages, framed: its steps laid out as steps
## are, numbered from 1, the frame saying how many to build.
static func _callout_pages(callout: Callout, progress: float,
		sheet: BookletSheet = null) -> Array[Page]:
	var pages: Array[Page] = []
	var frame: Rect2 = content(sheet).grow(-1.0)
	var area := Rect2(frame.position + Vector2(5.0, 5.0),
		frame.size - Vector2(10.0, 10.0 + (QUANTITY + 3.0 if callout.times > 1 else 0.0)))
	var at: int = 0
	callout.preview_box = Rect2()
	while at < callout.steps.size():
		var run: Array[Entry] = callout.steps.slice(at, mini(at + 4, callout.steps.size()))
		# The first page shows what is built on it, finished, in its corner,
		# and lays its steps out beside it.
		var room: Rect2 = area
		if at == 0 and callout.preview:
			var box: Vector2 = _preview_size(callout, area)
			callout.preview_box = Rect2(Vector2(area.end.x - box.x, area.position.y), box)
			callout.preview_cell = Rect2(callout.preview_box.position + Vector2(PAD, PAD),
				box - Vector2(PAD * 2.0, PAD * 2.0 + (QUANTITY + 1.0 if callout.times > 1 else 0.0)))
			room = Rect2(area.position, Vector2(area.size.x - box.x - GUTTER, area.size.y))
		var page := _best_page(run, room, true, 4, sheet)
		page.frame = frame
		if at == 0 and callout.preview:
			page.preview = callout
		_settle(page)
		page.times = callout.times
		page.name = callout.name
		page.progress = progress
		pages.append(page)
		at += page.entries.size()
	return pages


## The sub-model preview's box on a callout's first page: the finished
## assembly no larger than a callout box draws it, in at most a quarter of
## the page's width and two fifths of its height, its count under it.
static func _preview_size(callout: Callout, area: Rect2) -> Vector2:
	var most := Vector2(minf(64.0, area.size.x * 0.26), minf(52.0, area.size.y * 0.4))
	var under: float = QUANTITY + 1.0 if callout.times > 1 else 0.0
	var size: Vector2 = callout.subject.size.max(Vector2(1.0, 1.0))
	callout.preview_scale = minf(MOST_SCALE * 0.8, minf((most.x - PAD * 2.0 - 2.0) / size.x,
		(most.y - PAD * 2.0 - 2.0 - under) / size.y))
	return size * callout.preview_scale + Vector2(PAD * 2.0 + 2.0, PAD * 2.0 + 2.0 + under)


## The parts list at the end: every part, by colour, a column at a time.
static func parts_pages(lots: Array[Lot], first_page: int,
		sheet: BookletSheet = null, credits: String = "") -> Array[Page]:
	var pages: Array[Page] = []
	var area: Rect2 = content(sheet)
	# The credits' lines past the first, where they wrap on a narrow page.
	var over: float = (credit_lines(credits, sheet) - 1) * CREDIT_SIZE * 1.2 \
		if sheet != null and not credits.is_empty() else 0.0
	if sheet != null and not sheet.footer.is_empty():
		over += FOOTER_ROOM
	area = Rect2(area.position + Vector2(0.0, 10.0), area.size - Vector2(0.0, 10.0 + over))
	const COLUMN := 24.5
	var columns: int = int((area.size.x + 2.0) / COLUMN)
	var page := Page.new()
	page.kind = "parts"
	var column: int = 0
	var y: float = area.position.y
	var colour: String = ""
	for lot: Lot in lots:
		var size: Vector2 = _fitted(lot.size, Vector2(COLUMN - 3.0, 16.0))
		var heading: String = ""
		if lot.colour != colour:
			colour = lot.colour
			heading = colour
		var height: float = size.y + 7.6 + (6.0 if not heading.is_empty() else 0.0)
		if y + height > area.end.y:
			column += 1
			y = area.position.y
			if column >= columns:
				pages.append(page)
				page = Page.new()
				page.kind = "parts"
				column = 0
		var cell := Rect2(Vector2(area.position.x + column * COLUMN,
			y + (6.0 if not heading.is_empty() else 0.0)), size)
		page.cells.append([lot, cell, heading])
		y += height
	if not page.cells.is_empty():
		pages.append(page)
	# What the list holds, at its head: what a seller's buyer counts their
	# bag against, and a check that nothing was left off.
	var pieces: int = 0
	for lot: Lot in lots:
		pieces += lot.count
	if not pages.is_empty():
		pages[0].name = "%d %s, %d %s" % [lots.size(), "lot" if lots.size() == 1 else "lots", pieces,
			"piece" if pieces == 1 else "pieces"]
	for index: int in pages.size():
		pages[index].number = first_page + index
		pages[index].progress = 1.0
		if sheet != null:
			pages[index].sheet = sheet
	return pages


static func _fitted(size: Vector2, most: Vector2) -> Vector2:
	var shrink: float = minf(1.0, minf(most.x / maxf(size.x, 0.1), most.y / maxf(size.y, 0.1)))
	return size * shrink


## A part's size on paper from its size on the view plane, in LDU, at
## [param scale] times the booklet's own (BookletSheet.parts).
static func part_size(extent: Vector2, scale: float = 1.0) -> Vector2:
	var size: Vector2 = extent * PART_SCALE * scale
	var longest: float = maxf(size.x, size.y)
	if longest > PART_LARGEST * scale:
		size *= PART_LARGEST * scale / longest
	elif longest < PART_SMALLEST * scale and longest > 0.0:
		size *= PART_SMALLEST * scale / longest
	return size


# -- writing it out ----------------------------------------------------------


static func html(document: Document) -> String:
	var out := PackedStringArray()
	out.append(head(document))
	for page: Page in document.pages:
		out.append(page_html(page, document))
	out.append(TAIL)
	return "\n".join(out)


## How the file ends.
const TAIL := "</main>\n</html>\n"


## The file up to its first page: its title, its stylesheet, the bar with
## Print. With [param parts] the parts' pictures' rules in the stylesheet;
## without, they come in [method parts_style] after the first pages, which
## a booklet being read as it is drawn shows first.
static func head(document: Document, parts: bool = true) -> String:
	return _head(document, parts)


## The parts' pictures' rules in a stylesheet of their own: see [method head].
static func parts_style(document: Document) -> String:
	# Its id says the parts are drawn to a reader of the booklet as it comes
	# (DRAWING_JS).
	return "<style id=\"part-pictures\">\n%s\n</style>" % "\n".join(_part_rules(document))


## One page of the file.
static func page_html(page: Page, document: Document) -> String:
	return _page(page, document)


static func _part_rules(document: Document) -> PackedStringArray:
	var parts := PackedStringArray()
	for key: String in document.parts:
		var source: String = _url(str(document.parts[key]))
		if not source.is_empty():
			parts.append(".%s{background-image:url(%s)}" % [_class_of(key, document), source])
	return parts


static func _head(document: Document, with_parts: bool = true) -> String:
	var parts: PackedStringArray = _part_rules(document) if with_parts else PackedStringArray()
	# The page as its designer set it up (BookletSheet): its size, colour and
	# picture, and printed on that paper, edge to edge. The booklet's own
	# page is printed on A4 or Letter turned on its side, a margin round it.
	var sheet: BookletSheet = document.sheet
	var size: Vector2 = sheet.size()
	var own: bool = sheet.paper == "booklet"
	var behind: String = _url(sheet.picture_uri)
	if not behind.is_empty():
		parts.insert(0, "section.page{background-image:url(%s);background-size:cover;background-position:center}"
			% behind)
	# The parts box's corners as its designer set them (booklook); its frame
	# and fill are --box-line and --box.
	if not is_equal_approx(sheet.box_corners, BookletSheet.BOX_CORNERS):
		parts.insert(0, ".box{border-radius:calc(%s * var(--mm))}" % _n(sheet.box_corners))
	return """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="%s">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s — building instructions</title>
<style>
:root {
  --mm: 1mm;
  --page: #%s; --box: #%s; --box-line: #%s;
  --callout: #fff3c8; --callout-line: #34393f; --ink: #15191e;
}
/* The site's own controls on the screen round the pages (web/site.css, its
   tokens, both themes): dark unless light was chosen (data-theme, set as the
   site's web/theme.js sets it) or, with nothing chosen, the computer is light.
   The light set twice, as the site has it: CSS cannot say "this attribute or
   this media query" in one rule. Printed, none of it shows. */
:root {
  --bar-desk: #101215; --bar-panel: #15171b; --bar-panel-hi: #1c1f24; --bar-hover: #22262c;
  --bar-line: rgba(255,255,255,.08); --bar-line-strong: rgba(255,255,255,.16);
  --bar-ink: #f3f4f6; --bar-ink-soft: #b4b9c2; --bar-field: #101215; --bar-field-edge: #6b717b;
  --bar-focus: #7cb8ff; --bar-shadow: 0 2px 14px rgba(0,0,0,.45);
  --bar-chevron: url("data:image/svg+xml,%%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12'%%3E%%3Cpath d='M3 4.5l3 3 3-3' stroke='%%23b4b9c2' stroke-width='1.5' fill='none' stroke-linecap='round' stroke-linejoin='round'/%%3E%%3C/svg%%3E");
  color-scheme: dark;
}
:root[data-theme="light"] {
  --bar-desk: #f3f3f1; --bar-panel: #ffffff; --bar-panel-hi: #f7f7f5; --bar-hover: #f3f3f1;
  --bar-line: rgba(17,19,23,.1); --bar-line-strong: rgba(17,19,23,.2);
  --bar-ink: #111317; --bar-ink-soft: #454a54; --bar-field: #f3f3f1; --bar-field-edge: #80868f;
  --bar-focus: #1f5fbf; --bar-shadow: 0 1px 2px rgba(16,24,40,.06), 0 12px 32px -12px rgba(16,24,40,.2);
  --bar-chevron: url("data:image/svg+xml,%%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12'%%3E%%3Cpath d='M3 4.5l3 3 3-3' stroke='%%23454a54' stroke-width='1.5' fill='none' stroke-linecap='round' stroke-linejoin='round'/%%3E%%3C/svg%%3E");
  color-scheme: light;
}
@media (prefers-color-scheme: light) {
  :root:not([data-theme]) {
    --bar-desk: #f3f3f1; --bar-panel: #ffffff; --bar-panel-hi: #f7f7f5; --bar-hover: #f3f3f1;
    --bar-line: rgba(17,19,23,.1); --bar-line-strong: rgba(17,19,23,.2);
    --bar-ink: #111317; --bar-ink-soft: #454a54; --bar-field: #f3f3f1; --bar-field-edge: #80868f;
    --bar-focus: #1f5fbf; --bar-shadow: 0 1px 2px rgba(16,24,40,.06), 0 12px 32px -12px rgba(16,24,40,.2);
    --bar-chevron: url("data:image/svg+xml,%%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12'%%3E%%3Cpath d='M3 4.5l3 3 3-3' stroke='%%23454a54' stroke-width='1.5' fill='none' stroke-linecap='round' stroke-linejoin='round'/%%3E%%3C/svg%%3E");
    color-scheme: light;
  }
}
@media screen {
  :root { --mm: min(3.78px, calc((100vw - 24px) / %s)); }
  body { background: var(--bar-desk); }
  .page { margin: 12px auto; box-shadow: var(--bar-shadow); }
  /* The site's bar and buttons (its .btn): a hairline under it, buttons 32
     high on the 4/8 grid, one yellow primary (Print, the same in both
     themes), the rest secondary, its pickers as its fields are, a focus ring
     in the theme's focus blue (uxaudit3 #3: the browser's own grey buttons). */
  .bar { position: sticky; top: 0; z-index: 9; display: flex; flex-wrap: wrap; gap: 8px;
    align-items: center; padding: 8px 16px; background: var(--bar-panel); color: var(--bar-ink);
    border-bottom: 1px solid var(--bar-line);
    font: 500 14px/1.2 Inter, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
  .bar > span:first-child { font-weight: 600; margin-right: auto; overflow: hidden;
    text-overflow: ellipsis; white-space: nowrap; max-width: 40ch; }
  .bar button, .bar select { font: inherit; height: 32px; padding: 0 14px; border-radius: 8px;
    border: 1px solid var(--bar-line-strong); background: var(--bar-panel-hi); color: var(--bar-ink);
    cursor: pointer; }
  .bar button:hover, .bar select:hover { background: var(--bar-hover); border-color: var(--bar-field-edge); }
  .bar button:focus-visible, .bar select:focus-visible { outline: 2px solid var(--bar-focus); outline-offset: 2px; }
  .bar button:disabled { opacity: .5; cursor: default; }
  .bar button.primary { background: #f2cd37; border-color: #f2cd37; color: #17130a; font-weight: 600; }
  .bar button.primary:hover:not(:disabled) { background: #ffdc55; border-color: #ffdc55; }
  .bar select { appearance: none; -webkit-appearance: none; padding-right: 32px;
    background-color: var(--bar-field); border-color: var(--bar-field-edge); background-repeat: no-repeat;
    background-position: right 10px center; background-image: var(--bar-chevron); }
  #saved, #drawing { color: var(--bar-ink-soft); font-weight: 400; }
  #save-web:not([hidden]) { display: inline-flex; gap: 8px; align-items: center; }
}
@media screen and (pointer: coarse) {
  .bar { flex-wrap: wrap; font-size: 16px; }
  .bar button, .bar select { height: auto; min-height: 44px; min-width: 44px; padding: 10px 16px; }
  .bar select { padding-right: 36px; }
  #save-web:not([hidden]) { flex-wrap: wrap; }
}
@media screen and (max-width: 600px) {
  .bar { position: static; }
}
@media print {
  @page { size: %s; margin: 0; }
  body { background: #fff; }
  .page { margin: %s; break-after: page; page-break-after: always; }
  .bar { display: none; }
}
* { box-sizing: border-box; }
body { margin: 0; color: var(--ink);
  font-family: Inter, "Inter Text", "Helvetica Neue", Arial, "Segoe UI", Roboto, sans-serif; }
.page { position: relative; width: calc(%s * var(--mm)); height: calc(%s * var(--mm));
  background: var(--page); overflow: hidden;
  print-color-adjust: exact; -webkit-print-color-adjust: exact; }
.a { position: absolute; left: calc(var(--x) * var(--mm)); top: calc(var(--y) * var(--mm));
  width: calc(var(--w) * var(--mm)); height: calc(var(--h) * var(--mm)); }
.t { position: absolute; left: calc(var(--x) * var(--mm)); top: calc(var(--y) * var(--mm));
  font-size: calc(var(--s) * var(--mm)); line-height: 1; white-space: nowrap; }
img.a { display: block; }
.box { background: var(--box); border: calc(.35 * var(--mm)) solid var(--box-line);
  border-radius: calc(2.2 * var(--mm)); }
.co { background: var(--callout); border: calc(.4 * var(--mm)) solid var(--callout-line);
  border-radius: calc(2.6 * var(--mm)); }
.frame { background: #fff8de; border: calc(.5 * var(--mm)) solid var(--callout-line);
  border-radius: calc(3.5 * var(--mm)); }
.one { background: #fff; border: calc(.35 * var(--mm)) solid var(--box-line);
  border-radius: calc(1.6 * var(--mm)); }
.pt { position: absolute; left: calc(var(--x) * var(--mm)); top: calc(var(--y) * var(--mm));
  width: calc(var(--w) * var(--mm)); height: calc(var(--h) * var(--mm));
  background-size: contain; background-repeat: no-repeat; background-position: center bottom; }
.q { font-weight: 600; }
.n { font-weight: 700; letter-spacing: -.02em; }
.e { color: #3b4652; }
.ban { background: #23527c; color: #fff; border-radius: calc(2 * var(--mm)); }
.note { background: #fff1d6; color: #7a4a00; border-radius: calc(1.4 * var(--mm));
  padding: calc(1 * var(--mm)) calc(1.6 * var(--mm)); white-space: normal; }
.tx { white-space: pre-wrap; line-height: 1.2; overflow-wrap: break-word; }
svg.over { position: absolute; left: 0; top: 0; width: 100%%; height: 100%%; overflow: visible; }
.chip { display: inline-block; width: calc(2.4 * var(--mm)); height: calc(2.4 * var(--mm));
  border-radius: calc(.5 * var(--mm)); vertical-align: calc(-.3 * var(--mm));
  margin-right: calc(1 * var(--mm)); box-shadow: inset 0 0 0 calc(.2 * var(--mm)) rgba(0,0,0,.3); }
%s
</style>
<div class="bar" data-steps="%d"><span>%s</span><span id="drawing" role="status" hidden></span><button class="primary">Print</button><button id="save-pdf" hidden>Save as PDF</button><button id="save-png" hidden>Save pages as PNG</button><span id="save-web" hidden><select id="web-layout" aria-label="How the web page lays out the steps"><option value="long">One long page</option><option value="steps">A page per step</option></select><select id="web-theme" aria-label="Light or dark"><option value="light">Light</option><option value="dark">Dark</option></select><button id="save-html">Save as web page</button></span><span id="saved" role="status" hidden></span></div>
%s
<main>""" % [policy(), _escape(document.title), sheet.colour.to_html(false),
		sheet.box_fill.to_html(false), sheet.box_frame.to_html(false), _whole(size.x),
		("portrait" if sheet.portrait else "landscape") if own
			else "%smm %smm" % [_whole(size.x), _whole(size.y)],
		"5mm auto 0" if own else "0 auto", _whole(size.x), _whole(size.y), "\n".join(parts),
		document.steps, _escape(document.title), SAVE_SCRIPT]


## Save as PDF, Save pages as PNG and Save as web page (one long page or a
## page per step, light or dark), shown where they work: on the
## desktop, while Brickworks serves the booklet to the browser (BookletOut),
## each asks Brickworks, which asks where to save it and writes it
## (BookletPdf, BookletPng, BookletHtml); on the web the app shows and answers them in
## its tab itself (BookletOut.finish), where this does not run. A booklet
## opened from its file has no Brickworks to ask, and shows Print alone.
const SAVE_SCRIPT := "<script>" + SAVE_JS + "</script>"
## What the booklet's bar says while its pages still come, read from the
## pages come so far: the parts drawn ([method parts_style]'s id), then
## "Drawing step 23 of 114…" from the last page of steps' numbers against
## the bar's count, then the parts list; Print greyed until the last page is
## in, and its words gone then. True once whole. A reader printed a cover
## alone under a ready Print for minutes, and one who glanced took the first
## pages for the booklet (uxaudit14 #5). Run by the page itself when Brickworks
## serves it on the desktop (SAVE_JS), and by the app on the web after each
## piece it writes into the tab (BookletOut), where the tab runs no script:
## [code]drawing(document, whole)[/code].
const DRAWING_JS := """(doc, whole) => {
  const bar = doc.querySelector(".bar");
  if (!bar) return true;
  const coming = !whole && doc.readyState == "loading";
  const print = bar.querySelector("button");
  if (print) {
    print.disabled = coming;
    if (coming) print.title = "Print waits for the last page";
    else print.removeAttribute("title");
  }
  const said = doc.getElementById("drawing");
  if (!said) return !coming;
  said.hidden = !coming;
  if (!coming) {
    said.textContent = "";
    return true;
  }
  const of = Number(bar.dataset.steps || 0);
  const pages = doc.querySelectorAll("section.page.steps[data-steps]");
  const last = pages.length == 0 ? 0
    : Math.max(...pages[pages.length - 1].dataset.steps.split(" ").map(Number));
  said.textContent = !doc.getElementById("part-pictures") ? "Drawing the parts\\u2026"
    : of > 0 && last >= of ? "Drawing the parts list\\u2026"
    : of > 0 ? "Drawing step " + Math.min(last + 1, of) + " of " + of + "\\u2026"
    : "Drawing the steps\\u2026";
  return false;
}"""
## Print, and the Save buttons on the desktop: the one script the
## booklet may run (policy).
const SAVE_JS := "const drawing = " + DRAWING_JS + """;
document.querySelector(".bar button").addEventListener("click", () => print());
// Served by Brickworks as it is drawn: Print waits for the last page.
if (location.protocol == "http:" && location.hostname == "127.0.0.1" && document.readyState == "loading") {
  drawing(document, false);
  const told = setInterval(() => { if (drawing(document, false)) clearInterval(told); }, 500);
  addEventListener("DOMContentLoaded", () => drawing(document, true));
}
if (location.protocol == "http:" && location.hostname == "127.0.0.1") addEventListener("DOMContentLoaded", () => {
  const said = document.getElementById("saved");
  document.getElementById("save-web").hidden = false;
  for (const [id, kind] of [["save-pdf", "pdf"], ["save-png", "png"], ["save-html", "html"]]) {
    const button = document.getElementById(id);
    button.hidden = false;
    button.onclick = async () => {
      button.disabled = true;
      said.hidden = false;
      said.textContent = "Saving\u2026";
      // Save as web page: its layout and its look, as chosen beside it.
      const asked = kind != "html" ? kind : ["html", document.getElementById("web-layout").value,
        document.getElementById("web-theme").value].join("-");
      try {
        const answer = await fetch("/save?" + asked, {method: "POST"});
        said.textContent = await answer.text();
      } catch (error) {
        said.textContent = "Brickworks is closed: open the instructions from it again to save them";
      }
      button.disabled = false;
    };
  }
});
"""


## The booklet's Content-Security-Policy, the first thing in it: no script
## but its own Print and Save (SAVE_JS, by its hash), pictures only as
## data, its own styles, nothing fetched but its Save from Brickworks. A
## page's words and pictures come from a model file, which is anyone's;
## were one ever to break out of the HTML, it still runs nothing. On the
## web the tab gets no script at all (BookletOut.take: SCRIPT_ALLOWED to
## 'none').
static func policy() -> String:
	return ("default-src 'none'; script-src %s; style-src 'unsafe-inline'; img-src data:; "
		+ "connect-src 'self'; base-uri 'none'; form-action 'none'") % script_allowed()


## The script the booklet's policy allows: its own, by its hash.
static func script_allowed() -> String:
	return "'sha256-%s'" % Marshalls.raw_to_base64(SAVE_JS.sha256_buffer())


static func _class_of(key: String, document: Document) -> String:
	return "p%d" % document.parts.keys().find(key)


static func _page(page: Page, document: Document) -> String:
	var sheet: BookletSheet = frozen_sheet(page, document)
	var size: Vector2 = sheet.size()
	var margin: float = sheet.margin
	var out := PackedStringArray()
	var numbers := PackedStringArray()
	for entry: Entry in page.entries:
		numbers.append(str(entry.number))
	out.append("<section class=\"page %s\" id=\"page-%d\"%s%s>" % [page.kind, page.number,
		(" data-steps=\"%s\"" % " ".join(numbers)) if not numbers.is_empty() else "",
		_frozen_style(sheet, document.sheet)])
	var svg := PackedStringArray()
	match page.kind:
		"cover":
			_cover(page, document, out)
		"finished":
			for index: int in page.pictures.size():
				var picture: Array = page.pictures[index]
				if index > 0:
					out.append(_div(picture[1], "", "background:#fff;border-radius:calc(2.5 * var(--mm));"
						+ "box-shadow:0 0 0 calc(.35 * var(--mm)) #" + sheet.box_frame.to_html(false)))
				_image(out, picture[0], picture[1], "The finished model")
			out.append(_text(Vector2(margin, margin), 8.0, "Finished", "n"))
		"parts":
			_parts_page(page, document, out)
		_:
			if page.kind == "callout":
				out.append(_div(page.frame, "frame"))
				if page.times > 1:
					var badge: Vector2 = page.frame.end - Vector2(18.0, 10.0)
					out.append(_text(badge, 7.0, "%dx" % page.times, "n"))
				if page.preview != null and page.preview.preview_box.size.x > 0.0:
					var callout: Callout = page.preview
					out.append(_div(callout.preview_box, "one"))
					if not callout.preview_image.is_empty():
						_image(out, callout.preview_image, callout.preview_cell,
							"The %s, finished" % callout.name)
					if callout.times > 1:
						out.append(_text(callout.preview_box.end - Vector2(PAD + 7.0,
							PAD + QUANTITY + 0.6), QUANTITY * 1.15, "%dx" % callout.times, "n"))
			var in_banner: Array = []
			if not page.banner.is_empty():
				var strip := Rect2(Vector2(margin, margin), Vector2(content(sheet).size.x, BANNER - 3.0))
				out.append(_div(strip, "ban"))
				var said: String = page.banner.capitalize() if page.banner.begins_with("part ") \
					else page.banner
				out.append(_text(strip.position + Vector2(3.0, 2.0), 4.2, _escape(said), "n",
					"color:#fff"))
				# The section's hidden colour, where the section starts.
				var starting: Array = page.entries[0].marks if not page.entries.is_empty() else []
				for mark: Dictionary in starting:
					if said in (mark.get("sections", [str(mark["label"])]) as Array):
						in_banner.append(mark)
						out.append(_text(Vector2(strip.end.x - 64.0, strip.position.y + 2.4), 3.0,
							_mark_words(mark, false), "q mk",
							"color:#fff;width:calc(61 * var(--mm));text-align:right"))
			for entry: Entry in page.entries:
				_entry(entry, document, out, svg, in_banner, sheet)
			# What its designer put on the page, over the rest: pictures, then words,
			# and the arrows they drew over all.
			for entry: Entry in page.entries:
				_notes(entry, document, out)
			for entry: Entry in page.entries:
				for arrow: Variant in entry.drawn_arrows:
					if arrow is Dictionary:
						svg.append(drawn_arrow(arrow))
	# The foot: the page number at the outer corner, and how far through, in
	# the bottom margin.
	if page.kind != "cover":
		var left: bool = page.number % 2 == 0
		var bar := Rect2(Vector2(margin + 12.0, size.y - margin + 2.0),
			Vector2(size.x - margin * 2.0 - 24.0, 1.2))
		svg.append("<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\".6\" fill=\"#a9c9e3\"/>"
			% [_n(bar.position.x), _n(bar.position.y), _n(bar.size.x), _n(bar.size.y)])
		svg.append("<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\".6\" fill=\"#2c6496\"/>"
			% [_n(bar.position.x), _n(bar.position.y),
				_n(bar.size.x * clampf(page.progress, 0.0, 1.0)), _n(bar.size.y)])
		var x: float = margin if left else size.x - margin - 8.0
		out.append(_text(Vector2(x, size.y - margin + 0.4), 3.6, str(page.number), "q",
			"" if left else "text-align:right;width:calc(8 * var(--mm))"))
		# The designer's words at the head of the page, in its top margin, and
		# at its foot, over the bar, between the page numbers (booklook).
		if not sheet.header.is_empty():
			out.append(_line(sheet.header, Rect2(Vector2(margin, (margin - HEADER_SIZE) * 0.5),
				Vector2(size.x - margin * 2.0, HEADER_SIZE)), "center"))
		if not sheet.footer.is_empty():
			out.append(_line(sheet.footer, footer_rect(sheet), "center"))
	elif not sheet.footer.is_empty():
		# The cover's foot: beside the line that says the booklet was made here.
		var credit: float = Helvetica.text_width(COVER_CREDIT, 2.6, false)
		var at := Rect2(Vector2(margin + credit + 6.0, size.y - margin),
			Vector2(size.x - margin * 2.0 - credit - 6.0, FOOTER_SIZE))
		out.append(_line(sheet.footer, at, "right"))
	if not svg.is_empty():
		out.append("<svg class=\"over\" viewBox=\"0 0 %s %s\" aria-hidden=\"true\">%s</svg>"
			% [_n(size.x), _n(size.y), "".join(svg)])
	out.append("</section>")
	return "\n".join(out)


## The page [param page] is printed on: its own when its first step's page
## is frozen (pagetools, BookletLooks "freeze"), else the booklet's.
static func frozen_sheet(page: Page, document: Document) -> BookletSheet:
	if not page.entries.is_empty() and page.entries[0].own_sheet != null:
		return page.entries[0].own_sheet
	return document.sheet


## A frozen page's colours where they are not the booklet's: its own
## --page, --box and --box-line on its section, which the stylesheet's
## rules and BookletRead both take.
static func _frozen_style(sheet: BookletSheet, booklet: BookletSheet) -> String:
	if sheet == booklet:
		return ""
	var vars := PackedStringArray()
	for pair: Array in [["--page", sheet.colour, booklet.colour], ["--box", sheet.box_fill,
			booklet.box_fill], ["--box-line", sheet.box_frame, booklet.box_frame]]:
		if not BookletSheet.same_colour(pair[1], pair[2]):
			vars.append("%s:#%s" % [pair[0], (pair[1] as Color).to_html(false)])
	return (" style=\"%s\"" % ";".join(vars)) if not vars.is_empty() else ""


static func _entry(entry: Entry, document: Document, out: PackedStringArray,
		svg: PackedStringArray, in_banner: Array = [], sheet: BookletSheet = null) -> void:
	if sheet == null:
		sheet = document.sheet
	if not entry.image.is_empty():
		# Escaped once, by _image: escaped here too, "&" read "&amp;amp;"
		# (snreview).
		_image(out, entry.image, entry.rect, "Step %d" % entry.number
			+ ((": " + entry.name) if not entry.name.is_empty() else ""))
	# A hidden colour starting here: under the number and its turn sign, one
	# line a colour.
	var line: float = (sign_rect(entry).end.y if entry.turned
		else under_number(entry)) + 1.2
	for mark: Dictionary in entry.marks:
		if mark in in_banner:
			continue
		out.append(_text(Vector2(entry.number_at.x, line), 2.6, _mark_words(mark), "q mk"))
		line += MARK_LINE
	_guides(entry, out, svg)
	if not entry.lots.is_empty():
		out.append(_div(entry.parts_rect, "box", "" if is_equal_approx(sheet.box_corners,
			document.sheet.box_corners) else "border-radius:calc(%s * var(--mm))" % _n(sheet.box_corners)))
		var y: float = entry.parts_rect.position.y + PAD
		for row: Array in _rows(entry.lots, entry.parts_width):
			var x: float = entry.parts_rect.position.x + PAD
			var tallest: float = float(row[2])
			for lot: Lot in row[0]:
				var cell: float = cell_width(lot)
				var at := Rect2(Vector2(x + (cell - lot.size.x) * 0.5, y + tallest - lot.size.y),
					lot.size)
				out.append(_part(at, lot, document))
				out.append(_text(Vector2(x, y + tallest + 0.6), QUANTITY * 0.82,
					"%dx" % lot.count, "q"))
				# Where it is kept, under its count (partplaces).
				if not lot.place.is_empty():
					out.append(_text(Vector2(x, y + tallest + 0.6 + QUANTITY * 0.82 + 0.5), PLACE_SIZE,
						_escape(place_words(lot)), "e pl"))
				x += cell + PAD
			y += tallest + QUANTITY + 1.0 + float(row[3])
	out.append(_text(entry.number_at, entry.number_size, str(entry.number), "n",
		sheet.number_style()))
	if not entry.name.is_empty():
		# Beside the number, wrapped to its room (name_rect), in the
		# booklet's ink: a line each, so the browser, the PDF and the PNG
		# break it at the same words and start each line at the same edge.
		var named: Rect2 = name_rect(entry)
		var lines: PackedStringArray = name_lines(entry.name, _name_room(entry))
		for index: int in lines.size():
			out.append(_text(named.position + Vector2(0.0, index * NAME_SIZE * NAME_LINE),
				NAME_SIZE, _escape(lines[index]), "q nm"))
	if entry.turned:
		svg.append(_flip_sign(sign_rect(entry)) if entry.flipped else _turn_sign(sign_rect(entry)))
	for pointer: Array in entry.pointers:
		svg.append(_arrow(pointer[0], pointer[1], "#d01012", 0.9, 2.6))
	if not entry.note.is_empty():
		var note := Rect2(Vector2(entry.rect.position.x, entry.rect.end.y - 9.0),
			Vector2(minf(78.0, entry.rect.size.x), 8.0))
		out.append("<div class=\"t note\" style=\"--x:%s;--y:%s;--s:2.8;width:calc(%s * var(--mm))\">%s</div>"
			% [_n(note.position.x), _n(note.position.y), _n(note.size.x), _escape(entry.note)])
	if entry.callout != null:
		var callout: Callout = entry.callout
		out.append(_div(callout.box, "co"))
		for index: int in callout.cells.size():
			if index < callout.images.size() and not callout.images[index].is_empty():
				_image(out, callout.images[index], callout.cells[index],
					"%s, step %d" % [callout.name, index + 1])
			if callout.inline and callout.steps.size() > 1:
				out.append(_text(callout.cells[index].position + Vector2(0.6, 0.4),
					CALLOUT_NUMBER, str(index + 1), "n", sheet.number_style()))
		if callout.times > 1:
			out.append(_text(callout.box.end - Vector2(PAD + 7.0, PAD + QUANTITY + 0.6),
				QUANTITY * 1.15, "%dx" % callout.times, "n"))
		var corner: float = callout.box.end.y - PAD - 2.8
		for mark: Dictionary in callout.marks:
			out.append(_text(Vector2(callout.box.position.x + PAD, corner), 2.4,
				_mark_words(mark), "q mk"))
			corner -= 3.2
		for arrow: Array in entry.arrows:
			svg.append(_arrow(arrow[-2], arrow[-1], "#15191e", 0.45, 1.4,
				arrow.slice(0, arrow.size() - 1)))


## A step's colour guide, a line a colour, and its 1:1 guides: the part at
## its real size with "1:1" over it and its length in a ring at its end.
static func _guides(entry: Entry, out: PackedStringArray, svg: PackedStringArray) -> void:
	var laid: Array = _extras(entry)
	var colours: Rect2 = laid[0]
	if colours.size.x > 0.0:
		out.append(_div(colours, "one cg"))
		for index: int in entry.colours.size():
			var colour: Dictionary = entry.colours[index]
			out.append(_text(colours.position + Vector2(GUIDE_PAD, GUIDE_PAD + MARK_LINE * index),
				2.6, "<i class=\"chip\" style=\"background:%s\"></i>%s" % [_colour(str(colour["rgb"])),
					_escape(str(colour["name"]))], "q cg"))
	var pictures: Array[Rect2] = actual_rects(entry)
	for index: int in pictures.size():
		var guide: Dictionary = entry.actual[index]
		var box: Rect2 = laid[1][index]
		var at: Rect2 = pictures[index]
		out.append(_div(box, "one actual"))
		out.append(_text(box.position + Vector2(GUIDE_PAD, GUIDE_PAD - 0.2), 2.4, "1:1", "n"))
		if not str(guide.get("image", "")).is_empty():
			_image(out, str(guide["image"]), at, "1:1: %s" % str(guide["name"]))
		var ring := Rect2(Vector2(at.end.x + GUIDE_GAP, at.get_center().y - RING * 0.5),
			Vector2(RING, RING))
		svg.append("<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"none\" stroke=\"#15191e\" stroke-width=\".35\"/>"
			% [_n(ring.position.x + 0.175), _n(ring.position.y + 0.175), _n(RING - 0.35),
				_n(RING - 0.35), _n((RING - 0.35) * 0.5)])
		var said: String = str(guide["studs"])
		var size: float = 3.2 if said.length() < 2 else 2.8
		var wide: float = Helvetica.text_width(said, size, true, -0.02 * size)
		out.append(_text(ring.get_center() - Vector2(wide * 0.5, size * 0.488), size, _escape(said), "n"))


## The words and pictures a designer put on [param entry]'s page
## (BookletLooks "notes"), where they put them.
static func _notes(entry: Entry, document: Document, out: PackedStringArray) -> void:
	for kind: String in ["image", "text"]:
		for note: Variant in entry.notes:
			if not (note is Dictionary) or not (note as Dictionary).has(kind):
				continue
			var at: Rect2 = BookletLooks.rect_of(note.get("at", []))
			var how: String = note_style(note, at)
			if kind == "image":
				var source: String = str(document.images.get(str(note["image"]), ""))
				if not source.is_empty():
					_image(out, source, at, "A picture of the designer's", how)
				continue
			var size: float = clampf(float(note.get("size", 4.0)), 1.5, 40.0)
			var words: String = _escape(str(note["text"])).replace("\n", "<br>")
			out.append("<div class=\"t tx\" style=\"--x:%s;--y:%s;--s:%s;width:calc(%s * var(--mm));min-height:calc(%s * var(--mm))%s\">%s</div>"
				% [_n(at.position.x), _n(at.position.y), _n(size), _n(at.size.x), _n(at.size.y),
					how, words])


## A word or picture of the designer's turned about the middle of its box
## [param at] and faded, as the page's style says it (BookletRead reads
## it back): "" for one neither turned nor faded.
static func note_style(note: Dictionary, at: Rect2) -> String:
	var how: String = ""
	var turn: float = BookletLooks.turn_of(note)
	if not is_zero_approx(turn):
		how += ";transform:rotate(%sdeg);transform-origin:calc(%s * var(--mm)) calc(%s * var(--mm))" % [
			BookletLooks._number(snappedf(turn, 0.1)), _n(at.size.x * 0.5), _n(at.size.y * 0.5)]
	if BookletLooks.opacity_of(note) < 1.0:
		how += ";opacity:%s" % BookletLooks._number(snappedf(BookletLooks.opacity_of(note), 0.01))
	return how


## A hidden colour's chip and words: "■ Tower: Bright Green"; in its own
## section's banner, "■ inside: Bright Green".
static func _mark_words(mark: Dictionary, with_label: bool = true) -> String:
	return "<i class=\"chip\" style=\"background:%s\"></i>%s: %s" % [
		_colour(str(mark.get("rgb", "#888"))),
		_escape(str(mark.get("label", ""))) if with_label else "inside",
		_escape(str(mark.get("name", "")))]


static func _cover(page: Page, document: Document, out: PackedStringArray) -> void:
	var sheet: BookletSheet = document.sheet
	var page_size: Vector2 = sheet.size()
	var margin: float = sheet.margin
	out.append(_div(Rect2(Vector2.ZERO, Vector2(page_size.x, 30.0)), "", "background:%s" % COVER_BAND))
	if not sheet.own_cover():
		# The app's own mark (web/icon.svg), as its bar shows it, where a red
		# box said BRICKWORKS in a type of its own (uxaudit5 #1).
		_image(out, _MARK_URI, Rect2(Vector2(margin, 7.0), Vector2(16.0, 16.0)), "Brickworks")
		# As big as fits on one line: the example car is "Example Car for
		# Demonstration of LDRAW Library", which at 10 mm ran off the page.
		var room: float = page_size.x - margin * 2.0 - 24.0
		var size: float = clampf(room / (0.58 * maxf(1.0, float(document.title.length()))), 4.0, 10.0)
		out.append(_text(Vector2(margin + 24.0, 15.0 - size * 0.5), size, _escape(document.title),
			"n", "color:#fff"))
	else:
		_own_cover_head(document, out)
	for picture: Array in page.pictures:
		_image(out, picture[0], picture[1], "The finished model" if sheet.cover_uri.is_empty()
			else "The cover")
	if not sheet.cover_line.is_empty():
		var line: Array = _fit_line(sheet.cover_line, COVER_LINE_SIZE, 2.6,
			page_size.x - margin * 2.0, true)
		out.append(_text(Vector2(margin, page_size.y - margin - 9.0 - float(line[1])), line[1],
			_escape(line[0]), "q"))
	# Parts, the one word the app and the site count a model in (uxfixM); it
	# said "61 pieces", and "1 pieces" of one (reds7).
	out.append(_text(Vector2(margin, page_size.y - margin - 6.0), 4.0, "%s · %s" % [
		Counted.of(document.pieces, "part"), Counted.of(document.steps, "step")], "q"))
	out.append(_text(Vector2(margin, page_size.y - margin), 2.6, COVER_CREDIT, "e"))


## The line at the foot of the cover.
const COVER_CREDIT := "Building instructions made with Brickworks — brickworks.diy"
## The cover's band: the app's own ground (BwTokens' dark "bg"), the mark's
## yellow, red and blue clear on it, where a blue band put the mark's blue
## face on blue.
const COVER_BAND := "#16181d"
## The app's mark (web/icon.svg, its one source), as a PNG the booklet's
## pages, its PDF and its pictures can all carry: made once as the class
## loads (a table made at first use raced between threads, gdscript-traps).
const MARK_SVG := "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 64 64\" width=\"64\" height=\"64\">" \
	+ "<path d=\"M32 4L56.25 18L44.125 25L32 18L19.875 25L7.75 18Z\" fill=\"#f2cd37\"/>" \
	+ "<path d=\"M7.75 18L19.875 25V39L32 46V60L7.75 46Z\" fill=\"#d0332f\"/>" \
	+ "<path d=\"M56.25 18L44.125 25V39L32 46V60L56.25 46Z\" fill=\"#2a6fc4\"/>" \
	+ "<path d=\"M32 46L44.125 39L32 32L19.875 39Z\" fill=\"#c29d22\"/>" \
	+ "<path d=\"M44.125 25L32 18V32L44.125 39Z\" fill=\"#94211e\"/>" \
	+ "<path d=\"M19.875 25L32 18V32L19.875 39Z\" fill=\"#1c4b88\"/></svg>"
static var _MARK_URI: String = _mark_uri()


static func _mark_uri() -> String:
	var image := Image.new()
	if image.load_svg_from_string(MARK_SVG, 4.0) != OK or image.is_empty():
		return ""
	return "data:image/png;base64," + Marshalls.raw_to_base64(image.save_png_to_buffer())
## booklook: the sizes of the designer's words, in mm, at their largest: the
## cover's title (with a line under it, and without), that line, the line
## of their words on the cover, and those at the head and foot of a page.
const TITLE_SIZE := 10.0
const TITLE_UNDER := 8.5
const SUBTITLE_SIZE := 4.6
const COVER_LINE_SIZE := 5.0
const HEADER_SIZE := 3.0
const FOOTER_SIZE := 2.6
## The room the parts list's credits keep over a footer.
const FOOTER_ROOM := 2.6


## A cover of the designer's own: their title across the band, as big as
## fits, the line under it beneath, and no badge of the app's.
static func _own_cover_head(document: Document, out: PackedStringArray) -> void:
	var sheet: BookletSheet = document.sheet
	var room: float = sheet.size().x - sheet.margin * 2.0
	var title: Array = _fit_line(document.title, TITLE_SIZE if sheet.subtitle.is_empty()
		else TITLE_UNDER, 4.0, room, true, -0.02)
	var under: Array = _fit_line(sheet.subtitle, SUBTITLE_SIZE, 2.6, room, false) \
		if not sheet.subtitle.is_empty() else ["", 0.0]
	var tall: float = float(title[1]) + (1.6 + float(under[1]) if not sheet.subtitle.is_empty() else 0.0)
	var top: float = 15.0 - tall * 0.5
	out.append(_text(Vector2(sheet.margin, top), title[1], _escape(title[0]), "n", "color:#fff"))
	if not sheet.subtitle.is_empty():
		out.append(_text(Vector2(sheet.margin, top + float(title[1]) + 1.6), under[1],
			_escape(under[0]), "", "color:#d7e5f2"))


## A line of the designer's words, as big as [param most] mm where it fits
## across [param room], smaller where it does not, down to [param least],
## and cut short with "…" past that: [words, size].
static func _fit_line(text: String, most: float, least: float, room: float, bold: bool,
		spacing: float = 0.0) -> Array:
	var wide: float = maxf(Helvetica.text_width(text, 1.0, bold, spacing), 0.01)
	var size: float = clampf(snappedf(room / wide - 0.005, 0.01), least, most)
	while text.length() > 1 and Helvetica.text_width(text, size, bold, spacing * size) > room:
		text = text.left(text.length() - 2).strip_edges() + "…"
	return [text, size]


## A line of the designer's words in [param at], as tall as it is where it
## fits, set [param align] ("center" or "right") across it, its foot on
## its foot: in the booklet's grey.
static func _line(text: String, at: Rect2, align: String) -> String:
	var line: Array = _fit_line(text, at.size.y, 1.8, at.size.x, false)
	return _text(Vector2(at.position.x, at.end.y - float(line[1])), line[1], _escape(line[0]), "e",
		"width:calc(%s * var(--mm));text-align:%s" % [_n(at.size.x), align])


## Where a page's footer goes: over the bar at its foot, between its page
## numbers.
static func footer_rect(sheet: BookletSheet) -> Rect2:
	var size: Vector2 = sheet.size()
	return Rect2(Vector2(sheet.margin + 12.0, size.y - sheet.margin + 1.0 - FOOTER_SIZE),
		Vector2(size.x - sheet.margin * 2.0 - 24.0, FOOTER_SIZE))


## Where the cover's picture of the finished model goes, under its band.
static func cover_area(sheet: BookletSheet) -> Rect2:
	return Rect2(Vector2(sheet.margin, 36.0), Vector2(sheet.size().x - sheet.margin * 2.0,
		sheet.size().y - 54.0 - sheet.margin))


static func _parts_page(page: Page, document: Document, out: PackedStringArray) -> void:
	var margin: float = document.sheet.margin
	out.append(_text(Vector2(margin, margin), 6.0, "Parts", "n"))
	if not page.name.is_empty():
		out.append(_text(Vector2(margin + Helvetica.text_width("Parts", 6.0, true) + 3.0, margin + 2.4),
			3.0, _escape(page.name), "e"))
	for cell: Array in page.cells:
		var lot: Lot = cell[0]
		var at: Rect2 = cell[1]
		var heading: String = cell[2]
		if not heading.is_empty():
			out.append(_text(at.position - Vector2(0.0, 4.4), 2.5, _escape(heading), "e"))
		out.append(_part(at, lot, document))
		out.append(_text(Vector2(at.position.x, at.end.y + 0.8), 3.0, "%dx" % lot.count, "q"))
		out.append(_text(Vector2(at.position.x, at.end.y + 4.4), 2.5, _escape(lot_label(lot)), "e"))
	var foot: float = document.sheet.size().y - margin - 4.0 \
		- (FOOTER_ROOM if not document.sheet.footer.is_empty() else 0.0)
	var lines: int = credit_lines(document.credits, document.sheet)
	if lines <= 1:
		out.append(_text(Vector2(margin, foot), CREDIT_SIZE, _escape(document.credits), "e"))
	else:
		# Too long for one line across a narrow page (A4 or A5 upright): it
		# ran off the page's edge, the trademark notice with it. Wrapped to
		# the page's width, its last line where the one line goes.
		out.append(_text(Vector2(margin, foot - (lines - 1) * CREDIT_SIZE * 1.2), CREDIT_SIZE,
			_escape(document.credits), "e tx", "width:calc(%s * var(--mm))"
			% _n(document.sheet.size().x - margin * 2.0)))


## The parts list's credits' size, in mm.
const CREDIT_SIZE := 2.3


## How many lines [param credits] take across [param sheet]'s page between
## its margins, wrapped between words as the page sets them.
static func credit_lines(credits: String, sheet: BookletSheet) -> int:
	var room: float = sheet.size().x - sheet.margin * 2.0
	if Helvetica.text_width(credits, CREDIT_SIZE, false) <= room:
		return 1
	var lines: int = 1
	var line: String = ""
	for word: String in credits.split(" ", false):
		var longer: String = word if line.is_empty() else line + " " + word
		if not line.is_empty() and Helvetica.text_width(longer, CREDIT_SIZE, false) > room:
			lines += 1
			line = word
		else:
			line = longer
	return lines


## What the parts list prints under a part to order it by: its LEGO® element
## number, as LEGO's own lists do; for a part with none known (a printed
## head or torso), BrickLink's number for it, said so ("BL 973pb0538"), as
## Studio's list prints BrickLink's; the part's own number only when neither
## is known.
static func lot_label(lot: Lot) -> String:
	if not lot.element.is_empty():
		return lot.element
	if not lot.bricklink.is_empty():
		return "BL " + lot.bricklink
	return lot.part_id


static func _part(at: Rect2, lot: Lot, document: Document) -> String:
	return "<i class=\"pt %s\" style=\"--x:%s;--y:%s;--w:%s;--h:%s\" title=\"%s\"></i>" % [
		_class_of(lot.key, document), _n(at.position.x), _n(at.position.y),
		_n(at.size.x), _n(at.size.y),
		_escape("%s, %s%s" % [lot.name, lot.colour,
			(" (%s)" % lot.element) if not lot.element.is_empty() else ""])]


static func _image(out: PackedStringArray, source: String, at: Rect2, alt: String,
		how: String = "") -> void:
	source = _url(source)
	if source.is_empty():
		return
	out.append("<img class=\"a\" style=\"--x:%s;--y:%s;--w:%s;--h:%s%s\" src=\"%s\" alt=\"%s\">"
		% [_n(at.position.x), _n(at.position.y), _n(at.size.x), _n(at.size.y), how, source,
			_escape(alt)])


static func _div(at: Rect2, kind: String, style: String = "") -> String:
	return "<div class=\"a %s\" style=\"--x:%s;--y:%s;--w:%s;--h:%s;%s\"></div>" % [
		kind, _n(at.position.x), _n(at.position.y), _n(at.size.x), _n(at.size.y), style]


static func _text(at: Vector2, size: float, text: String, kind: String,
		style: String = "") -> String:
	return "<div class=\"t %s\" style=\"--x:%s;--y:%s;--s:%s;%s\">%s</div>" % [
		kind, _n(at.x), _n(at.y), _n(size), style, text]


## The path of an arrow from a callout box to [param target], as a
## booklet draws it: out of the box's nearest side at a right angle, and
## round one corner to the target — down and across, or across and down
## — rather than a diagonal across the picture. [start, corner, target],
## or [start, target] when it is straight; empty when the target is in
## the box or touching it.
static func elbow(box: Rect2, target: Vector2) -> Array:
	const INSET := 3.0
	if box.grow(2.0).has_point(target):
		return []
	var inside := Vector2(
		clampf(target.x, box.position.x + INSET, box.end.x - INSET),
		clampf(target.y, box.position.y + INSET, box.end.y - INSET))
	var start: Vector2
	var corner: Vector2
	if target.y > box.end.y and target.x >= box.position.x - 20.0:
		start = Vector2(inside.x, box.end.y)
		corner = Vector2(start.x, target.y)
	elif target.x < box.position.x:
		start = Vector2(box.position.x, inside.y)
		corner = Vector2(target.x, start.y)
	elif target.x > box.end.x:
		start = Vector2(box.end.x, inside.y)
		corner = Vector2(target.x, start.y)
	else:
		start = Vector2(inside.x, box.position.y)
		corner = Vector2(start.x, target.y)
	if corner.distance_to(target) < 2.0 or corner.distance_to(start) < 2.0:
		return [start, target]
	return [start, corner, target]


## A line with a head: from the callout box to where the assembly goes
## (through [param bends], when it turns a corner), or a red one onto a
## small new part.
static func _arrow(from: Vector2, to: Vector2, colour: String = "#15191e",
		width: float = 0.45, head: float = 1.4, bends: Array = []) -> String:
	var way: Vector2 = (to - from).normalized()
	if way == Vector2.ZERO:
		return ""
	var side := Vector2(-way.y, way.x)
	var base: Vector2 = to - way * head * 2.3
	var outline: String = " stroke=\"#fff\" stroke-width=\".35\" paint-order=\"stroke\""
	var points := PackedStringArray()
	for bend: Vector2 in bends.slice(0, bends.size() - 1) if bends.size() > 1 else []:
		points.append("%s,%s" % [_n(bend.x), _n(bend.y)])
	points.append("%s,%s" % [_n(from.x), _n(from.y)])
	points.append("%s,%s" % [_n(base.x), _n(base.y)])
	var line: String = " ".join(points)
	# Under the line a white one a little wider: a black arrow across a
	# black tower was no arrow at all.
	return ("<polyline points=\"%s\" fill=\"none\" stroke=\"#fff\" stroke-width=\"%s\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
		% [line, _n(width + 0.7)]
		+ "<polyline points=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\" stroke-linejoin=\"round\"/>"
		% [line, colour, _n(width)]
		+ "<path d=\"M%s %s L%s %s L%s %s Z\" fill=\"%s\"%s/>" % [
			_n(to.x), _n(to.y), _n(base.x + side.x * head), _n(base.y + side.y * head),
			_n(base.x - side.x * head), _n(base.y - side.y * head), colour, outline])


## An arrow its designer drew (BookletLooks "arrows"), drawn as the
## booklet's own are: a line with a white edge under it, so it reads across
## a model of its colour, and a head; through its bends, when it has any,
## as a curve, for a part turned or swung in (BookletLooks.arrow_line). The
## head is as big for its width as the booklet's red pointer's.
static func drawn_arrow(arrow: Dictionary) -> String:
	var points: Array = BookletLooks.arrow_points(arrow)
	if points.is_empty():
		return ""
	var from: Vector2 = points[0]
	var to: Vector2 = points[1]
	var width: float = BookletLooks.arrow_width(float(arrow.get("width", 0.9)))
	var colour: String = str(BookletLooks.ARROW_COLOURS.get(str(arrow.get("colour", "red")),
		BookletLooks.ARROW_COLOURS["red"]))
	var head: float = width * 2.9
	var drawn: Dictionary = BookletLooks.arrow_line(points, head * 2.3)
	if drawn.is_empty():
		return ""
	var way: Vector2 = drawn["way"]
	var side := Vector2(-way.y, way.x)
	var base: Vector2 = to - way * head * 2.3
	var line: String = ""
	if drawn.has("control"):
		# Straight, or through one bend at its middle: a quadratic whose
		# control point is the bend pushed out by as much again.
		var control: Vector2 = drawn["control"]
		line = "M%s %s Q%s %s %s %s" % [_n(from.x), _n(from.y), _n(control.x),
			_n(control.y), _n(base.x), _n(base.y)]
	else:
		var said := PackedStringArray()
		for point: Vector2 in drawn["line"]:
			said.append("%s %s" % [_n(point.x), _n(point.y)])
		line = "M" + " L".join(said)
	return ("<path class=\"drawn-arrow\" d=\"%s\" fill=\"none\" stroke=\"#fff\" stroke-width=\"%s\" stroke-linecap=\"round\"/>"
		% [line, _n(width + 0.7)]
		+ "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\"/>" % [line, colour, _n(width)]
		+ "<path d=\"M%s %s L%s %s L%s %s Z\" fill=\"%s\" stroke=\"#fff\" stroke-width=\".35\" paint-order=\"stroke\"/>"
		% [_n(to.x), _n(to.y), _n(base.x + side.x * head), _n(base.y + side.y * head),
			_n(base.x - side.x * head), _n(base.y - side.y * head), colour])


## Turn the model: the sign a LEGO booklet puts under the step's number
## where the model is turned round or over, a white rounded square with two
## rings round a middle, one upright and one flat, each with an arrowhead
## on it, the flat one over the upright where they cross.
static func _turn_sign(at: Rect2) -> String:
	var s: float = at.size.x
	var stroke: float = s * 0.055
	var out := PackedStringArray()
	out.append("<g class=\"turn-sign\">")
	out.append("<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"#fff\" stroke=\"#15191e\" stroke-width=\".35\"/>"
		% [_n(at.position.x), _n(at.position.y), _n(s), _n(at.size.y), _n(s * 0.16)])
	# The upright ring, from low on the right round under, up the left and
	# over the top to its head on the right, pointing down; then the flat
	# one, from low on the left round the back to its head at the front,
	# pointing left, on a white edge so it reads in front where they cross.
	# Angles clockwise from the right, as the page's y runs down.
	var heads := PackedStringArray()
	for ring: Array in [[Vector2(0.22, 0.36), 95.0, 415.0, false],
			[Vector2(0.37, 0.15), 150.0, 470.0, true]]:
		var drawn: Array = _ring_arrow(at.get_center(), (ring[0] as Vector2) * s, float(ring[1]),
			float(ring[2]), stroke, s * 0.15, bool(ring[3]))
		out.append(drawn[0])
		heads.append(drawn[1])
	# The heads over both rings.
	out.append("".join(heads))
	out.append("</g>")
	return "".join(out)


## Turn the model over: the sign put in the turn sign's place where the step
## is seen with the model upside down from the step before (Entry.flipped).
## The same white rounded square, a level line across it for the axis the
## model rolls about, and one upright ring round that axis with its head
## coming over the top towards the reader: a turn over, never read as the
## turn sign's turn round, whose rings cross.
static func _flip_sign(at: Rect2) -> String:
	var s: float = at.size.x
	var stroke: float = s * 0.055
	var c: Vector2 = at.get_center()
	var out := PackedStringArray()
	out.append("<g class=\"flip-sign\">")
	out.append("<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"#fff\" stroke=\"#15191e\" stroke-width=\".35\"/>"
		% [_n(at.position.x), _n(at.position.y), _n(s), _n(at.size.y), _n(s * 0.16)])
	# The axis, level, past the ring on both sides.
	out.append("<path d=\"M%s %s L%s %s\" fill=\"none\" stroke=\"#15191e\" stroke-width=\"%s\"/>"
		% [_n3(at.position.x + s * 0.1), _n3(c.y), _n3(at.end.x - s * 0.1), _n3(c.y), _n3(stroke * 0.8)])
	# The ring about it, from low on the left up over the top and down the
	# right, its head low on the right pointing down: over the top and
	# towards the reader, on a white edge so it reads over the axis.
	var drawn: Array = _ring_arrow(c, Vector2(0.24, 0.37) * s, 130.0, 410.0, stroke, s * 0.17, true)
	out.append(drawn[0])
	out.append(drawn[1])
	out.append("</g>")
	return "".join(out)


## Part of an ellipse round [param c] ([param radii]) from [param from] to
## [param to] degrees, clockwise, on a white edge when [param edged], and
## an arrowhead [param head] long at its end: [ring, head] as SVG.
static func _ring_arrow(c: Vector2, radii: Vector2, from: float, to: float, stroke: float,
		head: float, edged: bool) -> Array:
	var at := func(degrees: float) -> Vector2:
		return c + Vector2(cos(deg_to_rad(degrees)) * radii.x, sin(deg_to_rad(degrees)) * radii.y)
	var start: Vector2 = at.call(from)
	var end: Vector2 = at.call(to)
	var way: Vector2 = Vector2(-sin(deg_to_rad(to)) * radii.x, cos(deg_to_rad(to)) * radii.y).normalized()
	var arc: String = "M%s %s A%s %s 0 1 1 %s %s" % [_n3(start.x), _n3(start.y), _n3(radii.x),
		_n3(radii.y), _n3(end.x), _n3(end.y)]
	var out: String = ""
	if edged:
		out += "<path d=\"%s\" fill=\"none\" stroke=\"#fff\" stroke-width=\"%s\"/>" % [arc, _n3(stroke * 2.4)]
	out += "<path d=\"%s\" fill=\"none\" stroke=\"#15191e\" stroke-width=\"%s\"/>" % [arc, _n3(stroke)]
	var side := Vector2(-way.y, way.x)
	var tip: Vector2 = end + way * head * 0.7
	var base: Vector2 = end - way * head * 0.3
	return [out, "<path d=\"M%s %s L%s %s L%s %s Z\" fill=\"#15191e\" stroke=\"#fff\" stroke-width=\"%s\" paint-order=\"stroke\"/>" % [
		_n3(tip.x), _n3(tip.y), _n3(base.x + side.x * head * 0.5), _n3(base.y + side.y * head * 0.5),
		_n3(base.x - side.x * head * 0.5), _n3(base.y - side.y * head * 0.5), _n3(stroke * 0.8)]]


static func _n3(value: float) -> String:
	return String.num(value, 3)


static func _n(value: float) -> String:
	return String.num(value, 2)


## A page's side in mm as its styles say it: 269, not 269.0, as the booklet's
## own page always said it; 279.4 as it is.
static func _whole(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else _n(value)


## Text going into HTML, between tags or in a double-quoted attribute,
## which is every attribute the booklet writes. The part library has
## ampersands and quotes in its names — "Brick 1 x 4 with 4 Studs on Side
## & Groove" — and a name written straight into markup is a name that
## breaks the page. A model file's words are anyone's.
static func _escape(raw: String) -> String:
	return (raw.replace("&", "&amp;").replace("<", "&lt;")
		.replace(">", "&gt;").replace("\"", "&quot;"))


## A picture's address going into HTML, in src="" or a stylesheet's url():
## a PNG, JPEG or WebP as base64 data, which has nothing in it that ends
## either; "" for anything else, which is left out. The pictures a model
## file carries are checked as it is read (BookletLooks.picture_kind);
## this holds every picture the booklet writes to the same.
static func _url(source: String) -> String:
	return source if RegEx.create_from_string(PICTURE_URL).search(source) != null else ""


const PICTURE_URL := "^data:image/(?:png|jpeg|webp);base64,[A-Za-z0-9+/]*={0,2}$"


## A colour going into a style: # and hex digits; grey for anything else.
static func _colour(raw: String) -> String:
	return raw if RegEx.create_from_string("^#[0-9a-fA-F]{3,8}$").search(raw) != null \
		else "#888888"
