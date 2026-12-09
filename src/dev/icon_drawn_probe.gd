## Are the interface's icons made from the pictures as drawn, never read back?
##
##   godot --headless --path . --script src/dev/icon_drawn_probe.gd
##
## Icons.icon_for made each new icon from its texture's get_image(), a read
## back from the graphics card. In a browser that waits for whatever frame is
## being drawn in software: the first icon made after the first frame waited
## 1.7 s, and the forty of a toolbar made then held one frame 1.8 to 4.6 s
## before the studio was usable (buildlazy, 12-08). Now each is made from the
## picture it was drawn as. Here, at 1x, 2x and a stretched 1.75: every icon
## has the pixels its SVG draws at that size, says it is as tall as asked,
## and is the same texture when asked again; and icons.gd reads no texture
## back (no get_image() in its code).
extends SceneTree

const NAMES: Array[String] = ["new", "undo", "search", "close", "grid", "share"]
const TALL := 20.0

var _fails: int = 0


func _check(what: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _init() -> void:
	for density: float in [1.0, 2.0, 1.75]:
		for name: String in NAMES:
			var path: String = "res://assets/ui/tools/%s.svg" % name
			var icon: ImageTexture = Icons.icon_for(path, TALL, density)
			var pixels: int = maxi(roundi(TALL * density), 1)
			var natural: Image = Icons.image(path, 1.0)
			var drawn: Image = Icons.image(path, float(pixels) / float(natural.get_height()))
			_check("%s at %.2fx has the pixels its SVG draws %d tall" % [name, density, pixels],
				icon != null and icon.get_image().get_data() == drawn.get_data())
			_check("...says it is %d units tall" % roundi(TALL),
				icon != null and is_equal_approx(icon.get_size().y, TALL))
			_check("...and is the same texture asked again", icon == Icons.icon_for(path, TALL, density))
	var code: String = ""
	for line: String in FileAccess.get_file_as_string("res://src/ui/icons.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			code += line + "\n"
	_check("icons.gd reads no texture back from the graphics card", not code.contains("get_image("))
	print("icon_drawn_probe: %d FAIL" % _fails)
	quit(1 if _fails > 0 else 0)
