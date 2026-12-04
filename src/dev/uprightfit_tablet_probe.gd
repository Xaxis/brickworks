## uprightfit_probe's tablet half, so the suite runs it in a window a tablet's
## 1024 x 768 fits in (uprightfit, 2026-12-03): This part's most used rows in
## sight without a scroll, Colour's solid colours first, and a part in hand
## kept through Settings and put back by Sign out, in Full and in Simple.
##
##   godot --path . --resolution 1280x1024 --script src/dev/uprightfit_tablet_probe.gd -- --pictures=DIR
extends "res://src/dev/uprightfit_probe.gd"


func _initialize() -> void:
	_tablet = true
	super()
