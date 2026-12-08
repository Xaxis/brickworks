## tabplus: the tab strip's + and × pressed with the mouse, in a window
## (doctabs_probe's plus case, tabfix 12-07).
##
##   godot --path . --resolution 1440x900 --script src/dev/tabplus_probe.gd
##
## doctabs_probe runs headless, where a Button never takes a press (it counts
## one only while hovered, and only a window's pointer hovers it), so its plus
## case runs here: the window's pointer warped over each control and the press
## and lift pushed in where the window finds them. + twice from Tabs B, a tab
## each beside the one shown, shown, Untitled then Untitled 2 (the model's own
## name Untitled); × on the shown tab, then another's; + again, Untitled (the
## lowest number no open tab has); the middle button lifted on the shown name
## closes it; every tab's words on the shown name's line the frame after each +
## and after a tab is pressed.
extends "res://src/dev/doctabs_probe.gd"


func _initialize() -> void:
	_cases = PackedStringArray(["plus"])
	super()
