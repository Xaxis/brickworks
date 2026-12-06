## radial_menu_probe laid out for a phone, by finger: a long press opens the
## ring, a slide and a lift choose, a lift in the hole leaves it up for a tap.
##
##   godot --path . --resolution 390x844 --script src/dev/radial_menu_phone_probe.gd -- --pictures=DIR
extends "res://src/dev/radial_menu_probe.gd"


func _finger() -> String:
	return "phone"
