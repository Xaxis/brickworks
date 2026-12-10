## Make it cheaper (buyparts, 12-10): the lots of a model that cost the most
## at BrickLink, each with the swap that costs less and the saving in money,
## put in as one undo step (RareSwap.swap, Find and Replace).
##
## Only with the builder's own keys (ShopPrices): a lot's price and every
## swap's are BrickLink's six-month averages, asked on this device. The swaps
## offered are RareSwap's own kinds, never a look the builder did not choose:
##   - another colour of the part that comes in COMMON_IN sets or more, of
##     the same see-through and finish (RareSwap.keeps_finish), the nearest
##     few by CIEDE2000 priced; only a close one (CLOSE_DE) starts picked;
##   - the plain part a print is on, in the lot's colour: never picked, as
##     the print was chosen.
## Each lot is offered the cheapest of those that saves at least
## [constant LEAST_SAVING] of what it costs, or none, said why.
class_name CheapSwap
extends RareSwap

## The most costly lots looked at: a model's cost is mostly its first few.
const MOST_LOTS := 20
## The colours priced for a lot, nearest first.
const COLOURS_PRICED := 3
## A swap saves at least this share of what the lot costs, and a cent.
const LEAST_SAVING := 0.1

var prices: ShopPrices
## What each lot costs now and would cost swapped, by its key: [now, then].
var costs: Dictionary = {}


func _init(from: PartLibrary = null, asking: ShopPrices = null) -> void:
	super(from)
	prices = asking


## The lots of [param stock] that cost the most (per_lot of
## ShopPrices.priced_stock), each a RareSwap.Lot with its cheaper swap or why
## none: their candidates priced first ([param progress] told), a second's
## worth of calls at a time. {"lots", "saving" (picked ones' total), "why"}.
func cheaper_of(stock: Inventory, per_lot: Dictionary, progress: Callable = Callable()) -> Dictionary:
	costs.clear()
	var dear: Array = []
	for lot: Inventory.Lot in stock.lots:
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		if float(per_lot.get(key, -1.0)) > 0.0 and not lot.custom and lot.stand_in < 0:
			dear.append(lot)
	dear.sort_custom(func(a: Inventory.Lot, b: Inventory.Lot) -> bool:
		return float(per_lot["%s/%d" % [a.part_id, a.color_code]]) > float(per_lot["%s/%d" % [b.part_id, b.color_code]]))
	dear = dear.slice(0, MOST_LOTS)
	var lots: Array = []
	var asked: Array = []
	for stock_lot: Inventory.Lot in dear:
		var lot := RareSwap.Lot.new()
		lot.key = "%s/%d" % [stock_lot.part_id, stock_lot.color_code]
		lot.part = stock_lot.part_id
		lot.colour = stock_lot.color_code
		lot.name = PartWords.english(stock_lot.name)
		lot.colour_name = stock_lot.color_name
		lot.count = stock_lot.count
		var info: PartLibrary.PartInfo = library.parts.get(library.resolve(lot.part))
		lot.printed = info != null and not info.print_of.is_empty()
		var choices: Array = []
		for choice: Array in _colour_choices(lot.part, lot.colour):
			if bool(choice[4]) and bool(choice[5]):
				choices.append(choice)
		choices.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) < float(b[2]))
		lot.choices = choices.slice(0, COLOURS_PRICED)
		for choice: Array in lot.choices:
			_want(asked, stock_lot, lot.part, int(choice[0]))
		if lot.printed:
			_want(asked, stock_lot, info.print_of, lot.colour)
		lots.append(lot)
	var said: Dictionary = await prices.ask(asked, progress)
	var saving: float = 0.0
	for n: int in lots.size():
		var lot: RareSwap.Lot = lots[n]
		var now: float = float(per_lot[lot.key])
		var best: Array = []     ## [cost, part, colour, sets, ΔE]
		for choice: Array in lot.choices:
			var cost: float = _cost_of(dear[n], lot.part, int(choice[0]))
			if cost >= 0.0 and (best.is_empty() or cost < float(best[0])):
				best = [cost, "", int(choice[0]), int(choice[1]), float(choice[2])]
		if lot.printed:
			var plain: String = (library.parts.get(library.resolve(lot.part)) as PartLibrary.PartInfo).print_of
			var cost: float = _cost_of(dear[n], plain, lot.colour)
			var sets: int = maxi(1, library.sets_in_colour(plain, lot.colour))
			if cost >= 0.0 and (best.is_empty() or cost < float(best[0])):
				best = [cost, plain, -1, sets, 0.0]
		if best.is_empty() or now - float(best[0]) < maxf(0.01, now * LEAST_SAVING):
			lot.none_why = "nothing that keeps its look costs less" if not best.is_empty() \
				else "no other colour of its finish, or no sales of one"
			continue
		lot.into_part = str(best[1])
		lot.into_colour = int(best[2])
		lot.into_sets = int(best[3])
		lot.delta_e = float(best[4])
		lot.picked = lot.into_part.is_empty() and lot.close()
		costs[lot.key] = [now, float(best[0])]
		if lot.picked:
			saving += now - float(best[0])
	return {"lots": lots, "saving": saving, "why": str(said.get("why", ""))}


## The most a swap of [param lots] saves, picked or not.
func most_saving(lots: Array) -> float:
	var most: float = 0.0
	for lot: RareSwap.Lot in lots:
		if costs.has(lot.key):
			most += float(costs[lot.key][0]) - float(costs[lot.key][1])
	return most


## What the picked swaps of [param lots] save.
func picked_saving(lots: Array) -> float:
	var saved: float = 0.0
	for lot: RareSwap.Lot in lots:
		if lot.picked and costs.has(lot.key):
			saved += float(costs[lot.key][0]) - float(costs[lot.key][1])
	return saved


func _want(asked: Array, stock_lot: Inventory.Lot, part: String, colour: int) -> void:
	var item: Array = _item(stock_lot, part, colour)
	if not item.is_empty():
		asked.append(item)


## [param part] in [param colour] as BrickLink numbers it: the lot's own
## number where it is the lot's part, the part's otherwise.
func _item(stock_lot: Inventory.Lot, part: String, colour: int) -> Array:
	var bricklink: int = library.bricklink_colour(colour)
	var item: String = stock_lot.bricklink_id if part == stock_lot.part_id and not stock_lot.bricklink_id.is_empty() \
		else library.shop_part(part, "BrickLink")
	if bricklink < 0 or RegEx.create_from_string(ShopPrices.ITEM_SHAPE).search(item) == null:
		return []
	return [item, bricklink]


## What [param stock_lot]'s count of [param part] in [param colour] costs,
## or -1 where it is not priced or has no sales.
func _cost_of(stock_lot: Inventory.Lot, part: String, colour: int) -> float:
	var item: Array = _item(stock_lot, part, colour)
	if item.is_empty():
		return -1.0
	var found: Dictionary = prices.price(str(item[0]), int(item[1]))
	if found.is_empty() or found.has("missing") or int(found["sold"]) == 0:
		return -1.0
	return float(found["each"]) * stock_lot.count


func from_words(lot: RareSwap.Lot) -> String:
	var now: float = float(costs[lot.key][0]) if costs.has(lot.key) else -1.0
	return "%d × %s (%s) in %s%s" % [lot.count, lot.name, lot.part, lot.colour_name,
		(", " + ShopPrices.money(now)) if now >= 0.0 else ""]


## What [param lot] becomes and what it saves, in a builder's words: a
## colour said close (ΔE at or under CLOSE_DE) or different, never the
## number (the lead, 12-10: nobody buying parts knows what "ΔE 15.7" is).
## Each a whole pattern of locale/*.po, its places said in the language.
func into_words(lot: RareSwap.Lot) -> String:
	if not lot.offered():
		return "no cheaper swap: %s" % lot.none_why
	var pair: Array = costs[lot.key]
	var then: String = ShopPrices.money(float(pair[1]))
	var saved: String = ShopPrices.money(float(pair[0]) - float(pair[1]))
	if not lot.into_part.is_empty():
		var info: PartLibrary.PartInfo = library.parts.get(lot.into_part)
		return "the plain %s (%s), without its print: %s, saving %s" % [
			PartWords.english(info.name) if info != null else lot.into_part, lot.into_part, then, saved]
	var now: PartLibrary.BrickColor = library.color(lot.into_colour)
	return "%s: %s, saving %s; %s" % [now.name.replace("_", " ") if now != null else str(lot.into_colour),
		then, saved, "a close colour" if lot.close() else "a different colour"]


func _step_words(rare: Array, lots: int, parts: int) -> String:
	return "made %s cheaper, %s, saving %s" % [Counted.of(lots, "lot"), Counted.of(parts, "part"),
		ShopPrices.money(picked_saving(rare))]
