## Buy or export: one menu, and one set of words, for every list of parts a
## person takes elsewhere (uxaudit5 item 6). The parts list, What do I need?
## and File › Export each said one file three ways ("BrickLink", "BrickLink
## wanted list", "BrickLink wanted list (.xml)"); the parts list had five
## buttons in a row and What do I need? two others. Now each is this button,
## and its rows are [constant WORDS], which File › Export's rows are too
## (Shell's export commands).
##
##   var menu := ShopMenu.made(["csv", "bricklink", "rebrickable", "pickabrick"], "parts")
##   menu.chosen.connect(func(shop: String) -> void: ...)
##   header.add_child(menu)
##
## Each row is named for a check by its row prefix and its shop
## ("parts_bricklink", "collection_export_bricklink"), the button itself
## prefix + "_export".
class_name ShopMenu
extends Button

## Each list, as every place names it.
const WORDS: Dictionary = {
	"bricklink_add": "Add to a BrickLink wanted list",
	"csv": "Parts list (.csv)",
	"bricklink": "BrickLink wanted list (.xml)",
	"brickowl": "Brick Owl wishlist (.xml)",
	"rebrickable": "Rebrickable parts list (.csv)",
	"pickabrick": "LEGO® Pick a Brick list (.csv)",
}
## What each is for, its row's tooltip.
const TIPS: Dictionary = {
	"bricklink_add": "The wanted list copied, and BrickLink's upload page opened: paste it under Upload BrickLink XML format",
	"csv": "A spreadsheet of the parts, or a shop's bulk-add box",
	"bricklink": "A BrickLink wanted list, to upload under Wanted › Upload",
	"brickowl": "The parts in BrickLink's XML, which Brick Owl's wishlist import reads, and your Brick Owl wishlists opened",
	"rebrickable": "A Rebrickable parts list, to import into a list of your own",
	"pickabrick": "LEGO® element numbers and how many of each, to upload at LEGO® Pick a Brick: the parts "
		+ "it has no number for are named",
}
## The row that asks what a BrickLink wanted list asks of each part.
const WANTS := "BrickLink wanted list choices…"
const WANTS_TIP := "New or used, which of your wanted lists, and an email when one is listed"

## A row pressed: its shop ("csv", "bricklink", "rebrickable", "pickabrick"),
## or "bricklink_wants".
signal chosen(shop: String)

var rows: MenuRows
## The rows by their names (prefix + "_" + shop).
var named: Dictionary = {}


## The button, its menu holding [param shops] in their order (any of
## [constant WORDS]' keys, and "bricklink_wants" after "bricklink").
static func made(shops: Array, prefix: String, row_prefix: String = "") -> ShopMenu:
	if row_prefix.is_empty():
		row_prefix = prefix + "_"
	var menu := ShopMenu.new()
	menu.name = prefix + "_export"
	menu.text = "Buy or export"
	menu.tooltip_text = "The parts as a list for a shop or a spreadsheet"
	menu.focus_mode = Control.FOCUS_NONE
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.rows = MenuRows.new()
	menu.add_child(menu.rows)
	for shop: String in shops:
		var words: String = WANTS if shop == "bricklink_wants" else str(WORDS[shop])
		var tip: String = WANTS_TIP if shop == "bricklink_wants" else str(TIPS[shop])
		var row: Button = menu.rows.row(words, tip, menu.chosen.emit.bind(shop))
		menu.named[row_prefix + shop] = row
	menu.pressed.connect(func() -> void: menu.rows.open_at(menu, "Buy or export"))
	return menu


func _ready() -> void:
	# A drop-down's own arrow after its words, in the button's ink.
	icon = get_theme_icon(&"arrow", &"OptionButton")
