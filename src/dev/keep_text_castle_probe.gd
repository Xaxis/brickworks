## keep_text_probe on the two castles with no steps of their own
## (keep_text_probe.STEPLESS): the castle as another's file with no steps, and
## the castle with a part no library has. Each is given a step edit by
## Shift-] and over MCP and the twelve edits to its sub-models, saved,
## undone, opened again and saved again, held as keep_text holds every model.
##
##   godot --headless --path . --script src/dev/keep_text_castle_probe.gd
##   tools/probe.sh keep_text_castle_probe
##
## A script of its own so each half has the nightly's 1,200 s: with these two
## keep_text took 637 s calm, and the nightly's load ran it 2 to 5 times as
## long (nightreds). keep_text_probe in all else.
extends "res://src/dev/keep_text_probe.gd"


func _initialize() -> void:
	_stepless_only = true
	super()
