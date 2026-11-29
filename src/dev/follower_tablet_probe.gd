## follower_probe in a tablet's window.
##
##   ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 820x1180 \
##     --script src/dev/follower_tablet_probe.gd
##
## The suite gives a probe its header's window: so a script of its own, which
## is follower_probe in all else (the layout is the window's: a tablet's here).
extends "res://src/dev/follower_probe.gd"
