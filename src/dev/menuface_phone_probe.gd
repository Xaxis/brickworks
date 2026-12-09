## menuface_probe in a phone's layout, at a browser's scale: the menus
## TouchSizing lays out for a finger placed by the panel they draw.
##
##   godot --path . --resolution 390x844 --script src/dev/menuface_phone_probe.gd -- --pictures=DIR
##   tools/probe.sh menuface_phone_probe --pictures=@out
extends "res://src/dev/menuface_probe.gd"


func _initialize() -> void:
	phone = true
	super._initialize()
