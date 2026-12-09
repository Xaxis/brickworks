## A minifigure and a set kept on the website are in the app's My collection
## (collect1, 2026-12-09): the answer GET /api/collection gave after
## tools/web/sitecollection_flow.mjs pressed I have it on a minifigure (twice)
## and a set in the gallery, kept as tests/fixtures/collect1/collection.json,
## read by the app's own Collection.from_json as the app reads it on sign-in.
##
##   godot --headless --path . --script src/dev/collect1_probe.gd
##
## The minifigure reads as a figure with its name and count, names itself as
## one in an op (so the app's Remove takes it out by number and source, as
## api/collection.js remove_set asks), and adds no parts and no set to an
## export; the set reads as the set it is. Then back: the app's own copy,
## written and read again, is the same.
extends SceneTree

const FIXTURE := "res://tests/fixtures/collect1/collection.json"

var _failures: int = 0


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(FIXTURE)
	var data: Variant = JSON.parse_string(text)
	_check("the fixture is the API's answer: a dictionary with sets", data is Dictionary and (data as Dictionary).has("sets"))
	var mine: Collection = Collection.from_json(data)
	var figs: Array = mine.sets.filter(func(entry: Dictionary) -> bool: return Collection.is_fig(entry))
	var sets: Array = mine.sets.filter(func(entry: Dictionary) -> bool: return not Collection.is_fig(entry))
	_check("one minifigure, read as one: %s" % [figs], figs.size() == 1)
	if figs.size() == 1:
		var fig: Dictionary = figs[0]
		_check("its number is the catalogue's (%s)" % fig["set"], str(fig["set"]).begins_with("fig-"))
		_check("its count is the two pressed (%d)" % int(fig["qty"]), int(fig["qty"]) == 2)
		_check("its name came with it (%s)" % str(fig.get("name", "")), str(fig.get("name", "")).length() > 3)
		_check("it is the person's own (src %s)" % str(fig.get("src", "")), str(fig.get("src", "")) == "hand")
		var named: Dictionary = Collection.named(fig)
		_check("an op names it as a figure, by number and source: %s" % [named],
			named.get("fig") == true and named.get("src") == "hand" and named.get("set") == fig["set"])
	_check("one set, read as the set: %s" % [sets], sets.size() == 1 and str(sets[0]["set"]) == "10497-1" and int(sets[0]["qty"]) == 1)
	_check("an export lists the set and leaves the figure out", mine.sets_csv().contains("10497-1") and not mine.sets_csv().contains("fig-"))
	var again: Collection = Collection.from_json(JSON.parse_string(JSON.stringify(mine.to_json())))
	_check("the app's own copy reads back the same", JSON.stringify(again.to_json()) == JSON.stringify(mine.to_json()))
	if _failures == 0:
		print("collect1 probe: what the website kept is the app's My collection")
	else:
		print("collect1 probe: %d FAILED" % _failures)
	quit(1 if _failures else 0)
