## english_left_probe on a phone (langsweep, 12-22): its bars, the dock's
## sheets (Parts, Colour, More, the menu on a part, Open recent) and Settings
## as a sheet, every word drawn said in de, fr and es or a name.
##
##   tools/probe.sh english_left_phone_probe
##   godot --path . --resolution 390x844 --script src/dev/english_left_phone_probe.gd
extends "res://src/dev/english_left_probe.gd"


func _run() -> void:
	_phone = true
	await super()
