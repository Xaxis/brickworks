## railfit_probe's tablet half, so the suite runs it in a window a tablet's
## sizes fit in (railfit, 2026-12-03): More at 1024 x 768, 768 x 1024 and
## 1280 x 800 (100% and 150%, English and German), Settings in its head
## without a scroll and Account beside it where there is room, the title
## whole or not drawn; and how much of Colour, Open recent and a part's
## sheet is below the foot at 1024 x 768, with the rows there named.
##
##   godot --path . --resolution 1280x1024 --script src/dev/railfit_tablet_probe.gd -- --pictures=DIR
extends "res://src/dev/railfit_probe.gd"


func _initialize() -> void:
	_tablet = true
	super()
