## The first build's card measured in the frame it is made (simplefix,
## 2026-12-26). The guide frames the house in the room its card leaves
## (FirstBuild._card_room), as tall as the card fitted at its width
## (Callout.fit). Fitted before its first layout, the card's words were
## shaped at no width, a word a line: 436 points tall for "Tap Brick 2×4 in
## Parts." where it is 75, and at 390 in Simple the house was framed into the
## sliver of room left at the foot, below the screen: the view grey and part
## 1 never put down, in two starts of three on pre261.
##
##   godot --headless --path . --script src/dev/guide_card_fit_probe.gd
##
## Checks, for a card made and fitted in one frame and again once laid out:
## the same height both times, and that height a few lines at most.
extends SceneTree

const SAID := "Tap Brick 2×4 in Parts."
## A few lines of a step's words, with its head and marks, in points.
const FEW_LINES := 160.0

var _failures: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var guide: GDScript = load("res://src/ui/first_build.gd")
	var callout: Control = guide.get("Callout").new()
	root.add_child(callout)
	callout.theme = BwTheme.surface_theme()
	(callout.get("tag") as Label).text = "Part 1 of 9"
	(callout.get("words") as Label).text = SAID
	var first: Vector2 = callout.call("fit", 300.0)
	await process_frame
	await process_frame
	var laid: Vector2 = callout.call("fit", 300.0)
	print("guide_card_fit_probe: in its first frame %s, laid out %s" % [first, laid])
	_check(is_equal_approx(first.y, laid.y),
		"the card fitted in the frame it is made is as tall as laid out (%.0f, %.0f points)" % [first.y, laid.y])
	_check(laid.y > 0.0 and laid.y <= FEW_LINES, "a step's card is a few lines tall (%.0f points, at most %.0f)"
		% [laid.y, FEW_LINES])
	print("")
	print("%d FAILED" % _failures if _failures else "guide_card_fit_probe: every check passed")
	quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
