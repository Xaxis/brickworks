## What the studio's frame folds as a desktop window narrows (narrowfit, 12-07;
## docs/STUDIO_LAYOUT.md, "Narrow windows"): one table, read by every zone.
##
## startfix found a 933 x 600 browser window at 2x with the app bar and the
## tool bar off its right edge: each bar folded by rules of its own (the tools'
## words under 1200, the search under 1200 and again under 900, the menus one
## at a time into "…" as they ran out of room, Simple | Full into "…" when it
## cost a menu, the columns' turns under 1350 points) and none of them below
## 900, so a narrow window ran the bars off its side.
##
## Each row is a fold, its zone and the width (the window's units across, a
## point each at Interface size 100%) under which it holds. A zone's bar that
## is still wider than the window (another language's words, a larger
## Interface size, a long name) takes its next folds in the table's order
## until it fits ([method fit]), so nothing leaves the window at any size the
## frame is laid out at, 760 x 560 the least.
extends RefCounted

## The side panels: both beside the model from here across; narrower they take
## turns (the right column on its rail while the left panel shows).
const BOTH_FROM := 1350.0
## The side panels at 260 under this, and the tools' words gone.
const NARROW_BELOW := 1200.0

## [fold, zone, below], each zone's rows in the order they fold.
const TABLE: Array = [
	# The tool bar (toolbar, 12-19: every tool a 32 square, its picture
	# alone): what is made, its pictures alone, their words in their tooltips;
	# then Snap's and Turn's words, their picture and chevron kept (the choice
	# in the tooltip, and the status line's right end says both).
	[&"tool_words", &"tools", NARROW_BELOW],
	[&"picker_words", &"tools", 920.0],
	# Wall and Roof (wallroof) into More at the bar's right end, the Tools
	# menu's Tool and their keys keeping them too. They went at 960 when each
	# tool was 58 across with its word under it, and with nowhere on the bar
	# to find them.
	[&"house_tools", &"tools", 720.0],
	# Under the frame's least width (a desktop window or a browser narrowed
	# to a phone's 390 or 360), the groups after the six tools fold into More
	# at the bar's right end, its menu under it: Steps, Stability, Booklet and
	# Render; then Paint, Clone, Hide and Delete; then Snap and Turn, each its
	# choices. The bar stood 702 wide in a 390 window, and the window's column
	# with it: app bar, room and status bar ran off the right edge (walkfix).
	[&"making_more", &"tools", 700.0],
	[&"edits_more", &"tools", 580.0],
	[&"pickers_more", &"tools", 440.0],
	# The app bar: the search 200 wide saying "Search" (the History's chevron
	# goes, the arrows' hold opening it); the search its picture; Simple |
	# Full one control; Share its picture; the menus in one Menu.
	[&"finder_short", &"app", NARROW_BELOW],
	[&"finder_icon", &"app", 1040.0],
	[&"switch_one", &"app", 1000.0],
	[&"share_icon", &"app", 960.0],
	[&"menus_one", &"app", 900.0],
	# The side panels: narrower, then the right column on its rail beside the
	# left panel (they take turns), then the left panel on its rail too.
	[&"sides_narrow", &"sides", NARROW_BELOW],
	[&"right_rail", &"sides", BOTH_FROM],
	[&"left_rail", &"sides", 800.0],
]

## The folds holding now, by zone: {zone: {fold: true}}.
static var _held: Dictionary = {}


## Whether [param fold] holds now (as its zone last fitted).
static func on(fold: StringName) -> bool:
	for zone: StringName in _held:
		if (_held[zone] as Dictionary).has(fold):
			return true
	return false


## The width under which [param fold] holds by the table.
static func below(fold: StringName) -> float:
	for row: Array in TABLE:
		if row[0] == fold:
			return float(row[2])
	return 0.0


## [param zone]'s folds for a window [param units] across, by the table alone.
static func forced(zone: StringName, units: float) -> Dictionary:
	var held: Dictionary = {}
	for row: Array in TABLE:
		if row[1] == zone and units < float(row[2]):
			held[row[0]] = true
	return held


## [param zone] fitted to a window [param units] across: the table's folds
## for that width, and then, while [param fits] says its bar is still wider
## than the window, its next fold in the table's order. [param apply] lays the
## zone out as [method on] says, after each. True when it fits.
static func fit(zone: StringName, units: float, apply: Callable, fits: Callable) -> bool:
	var held: Dictionary = forced(zone, units)
	_held[zone] = held
	apply.call()
	for row: Array in TABLE:
		if row[1] != zone or held.has(row[0]):
			continue
		if bool(fits.call()):
			return true
		held[row[0]] = true
		apply.call()
	return bool(fits.call())


## [param zone]'s folds as its owner laid them out by the table alone (the
## side panels, which are not measured).
static func hold(zone: StringName, held: Dictionary) -> void:
	_held[zone] = held


## Every fold holding now, for a check's lines.
static func holding() -> PackedStringArray:
	var out: PackedStringArray = []
	for row: Array in TABLE:
		if on(row[0]):
			out.append(str(row[0]))
	return out
