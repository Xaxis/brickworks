## framefit_probe's tablet half, so the suite runs it in a window a tablet's
## sizes fit in (framefit, 2026-12-04): in Simple at 820 x 1180 and 1180 x
## 820, a part on the new sketch's plate, a tower of 24 and 346-2, none of the
## model under a bar after Fit, with the month's challenge and a notice shown
## or not, or after they come; a finger down as they come holds the view.
## The picture of the house with the challenge at 1180 x 820.
##
##   godot --path . --resolution 1180x1180 --script src/dev/framefit_tablet_probe.gd -- --pictures=DIR
extends "res://src/dev/framefit_probe.gd"


func _initialize() -> void:
	_tablet = true
	super()
