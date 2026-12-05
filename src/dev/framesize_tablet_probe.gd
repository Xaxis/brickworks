## framesize_probe's tablet half, so the suite runs it in a window a tablet's
## sizes fit in (framefit3, 2026-12-04): in Simple at 820 x 1180 and 1180 x
## 820, each with text at 100%, 130% and 150%, the empty plate, a tower of 24
## and 346-2, the model's share of the window and nothing of it under a bar
## that spans the view; ten drags at the empty plate at 820 x 1180 at 130%.
##
##   godot --path . --resolution 1180x1180 --script src/dev/framesize_tablet_probe.gd -- --pictures=DIR
extends "res://src/dev/framesize_probe.gd"


func _initialize() -> void:
	_tablet = true
	super()
