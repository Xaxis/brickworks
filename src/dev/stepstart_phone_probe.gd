## stepstart_probe in a phone's window.
##
##   ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 390x844 \
##     --script src/dev/stepstart_phone_probe.gd
##
## The suite gives a probe its header's window: so a script of its own, which
## is stepstart_probe in all else (the layout is the window's: a phone's five
## here, where Next stayed lit blue at 11/11).
extends "res://src/dev/stepstart_probe.gd"
