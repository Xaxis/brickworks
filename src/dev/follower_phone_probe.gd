## follower_probe in a phone's window.
##
##   ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 390x844 \
##     --script src/dev/follower_phone_probe.gd
##
## The suite gives a probe its header's window: so a script of its own, which
## is follower_probe in all else (the layout is the window's: a phone's here,
## where rough edge 13 was met).
extends "res://src/dev/follower_probe.gd"
