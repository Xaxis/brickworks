## roof_audit's --selftest as the suite runs it (tools/suite/headless.txt): every
## planted fault in tests/fixtures/roof_audit found as its kind, every fixture
## that is sound and the two official sets passed.
##
##   godot --headless --path . --script src/dev/roof_selftest_probe.gd
##
## tools/check.sh runs a probe as
## src/dev/NAME_probe.gd and refuses a NAME.gd beside it, so the audit keeps the
## name its users call it by (src/dev/roof_audit.gd) and this runs its selftest.
extends "res://src/dev/roof_audit.gd"


func _initialize() -> void:
	selftest_only = true
	super()
