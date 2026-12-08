## What stands in a place while its content is on its way (docs/APP_DESIGN_SYSTEM.md
## "Loading"): blocks in the content's own shape and size, a tile's picture
## square and its two lines, a row's face and its line, in the quiet fill
## (BwTokens "bone"), breathing once every 1.2 s (MOTION "pulse"), still
## under Reduce motion. Never a blank box, never "Loading…" in its place.
##
## The owner, 12-07: Welcome back and everything else that loads should load
## one way. Each surface had its own: "Looking…" in a list's place, an empty
## dark frame, a grid that grew when its answer came.
##
## A skeleton is built by the surface's own builders, so it is the content's
## size by construction, not by a number kept beside it:
##
##   var tile := _tile_shell()                       # the tile's own frame and size
##   BwSkeleton.cover(tile.frame)                    # its picture's place breathes
##   BwSkeleton.on_line(_label(" ", 13, ink), 0.7)   # a line of 13-unit words, 70% wide
##
## and taken out whole when the content comes, which fades in over the place
## it held (reveal) in 120 ms, so nothing moves.
##
## The breath is one shader on TIME shared by every bone, so a page of them
## reads as one surface loading, not forty clocks, and a bone runs no script.
## A shader on TIME has the window drawn every frame it is on it, so a bone is
## only ever up while something is truly on its way: an answer replaces it,
## and a failure is an error row (BwStateRow), never a bone left breathing.
class_name BwSkeleton
extends Control

enum Kind { BLOCK, LINE, ROUND }

## The group every bone on the window is in: a check finds them by it.
const GROUP := &"bw_skeleton"
## How faint a bone is at the bottom of its breath, as the site's breathe.
const LEAST := 0.55
## The breath's shader, the parts' tiles' too (warmed with the studio's
## first frames: LookWarm).
const BREATH := "res://src/ui/shimmer.gdshader"

static var _breath: ShaderMaterial

var kind: Kind = Kind.BLOCK
## A LINE's or BLOCK's share of its width: a line of words rarely runs it all.
var share: float = 1.0
## Its corners; -1 for the kind's own (a line's half its height, a block's r1).
var radius: float = -1.0
## Light or dark: -1 as the app is (BwTheme.dark), 1 dark, 0 light, for a
## surface that is dark in both (the welcome's card).
var dark: int = -1


## A block [param tall] units high (and [param wide], or the width it is
## given), as the picture or the control it stands for.
static func block(wide: float = 0.0, tall: float = 0.0, corner: float = -1.0) -> BwSkeleton:
	var made := BwSkeleton.new()
	made.custom_minimum_size = Vector2(wide, tall)
	made.radius = corner
	return made


## A disc [param across] units wide: a person's face.
static func disc(across: float) -> BwSkeleton:
	var made := BwSkeleton.new()
	made.kind = Kind.ROUND
	made.custom_minimum_size = Vector2(across, across)
	made.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


## [param label], made by the surface's own builder in the words' size and
## role, as a line of words still to come: one line tall, exactly as the
## words will be, its bone [param of] its width in the line's middle.
static func on_line(label: Label, of: float = 0.7, is_dark: int = -1) -> Label:
	label.text = " "
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bone := BwSkeleton.new()
	bone.kind = Kind.LINE
	bone.share = of
	bone.dark = is_dark
	bone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_child(bone)
	return label


## [param label] as lines of words still to come, one for each of
## [param shares] (each its share of the width): as tall as that many lines
## of its words, a paragraph's place.
static func on_lines(label: Label, shares: Array, is_dark: int = -1) -> Label:
	var n: int = maxi(shares.size(), 1)
	label.text = " \n".repeat(n - 1) + " "
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in n:
		var bone := BwSkeleton.new()
		bone.kind = Kind.LINE
		bone.share = float(shares[i]) if i < shares.size() else 0.7
		bone.dark = is_dark
		bone.anchor_left = 0.0
		bone.anchor_right = 1.0
		bone.anchor_top = float(i) / n
		bone.anchor_bottom = float(i + 1) / n
		label.add_child(bone)
	return label


## The least height [param box] stands at: what its skeleton stood at, when
## a skeleton is what it holds now ([param from_skeleton]); else its own. So
## content landing in a skeleton's place never moves what is under it, even
## where fewer came than the skeleton guessed (a shorter list, a short brief).
static func hold(box: Control, from_skeleton: bool) -> void:
	if box == null:
		return
	box.custom_minimum_size.y = box.size.y if from_skeleton and box.is_inside_tree() else 0.0


## [param place] (a picture's frame, a preview's card) breathing as a block
## the whole of it, until [method clear].
static func cover(place: Control, is_dark: int = -1, corner: float = -1.0) -> BwSkeleton:
	clear(place)
	var bone := BwSkeleton.new()
	bone.name = "Bone"
	bone.dark = is_dark
	bone.radius = corner
	bone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	place.add_child(bone)
	return bone


## The bones [method cover] put on [param place] taken away.
static func clear(place: Control) -> void:
	if place == null:
		return
	for child: Node in place.get_children():
		if child is BwSkeleton:
			place.remove_child(child)
			child.queue_free()


## Whether [param place] holds a bone (cover's, or anywhere under it).
static func waiting(place: Node) -> bool:
	if place == null or not place.is_inside_tree():
		return false
	for bone: Node in place.get_tree().get_nodes_in_group(GROUP):
		if place == bone or place.is_ancestor_of(bone):
			return true
	return false


## [param control], the content come in a skeleton's place, faded in over
## 120 ms (at once under Reduce motion): drawn new, not moved.
static func reveal(control: CanvasItem) -> void:
	if control == null:
		return
	var seconds: float = BwTheme.duration("reveal") if not _still() else 0.0
	if seconds <= 0.0 or not control.is_inside_tree():
		control.modulate.a = 1.0
		return
	control.modulate.a = 0.0
	BwTheme.eased(BwTheme.tween(control), control, ^"modulate:a", 1.0, seconds)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(BwTheme.FOLLOWS)
	material = _breathing()


func _exit_tree() -> void:
	remove_from_group(GROUP)


## Light or dark changed (BwTheme.set_dark).
func retheme() -> void:
	queue_redraw()


func _draw() -> void:
	var colour: Color = BwTokens.colour("bone", BwTheme.dark if dark < 0 else dark == 1)
	var room := Rect2(Vector2.ZERO, size)
	match kind:
		Kind.ROUND:
			var across: float = minf(size.x, size.y)
			draw_circle(size * 0.5, across * 0.5, colour, true, -1.0, true)
			return
		Kind.LINE:
			# In the middle of the line's box, as tall as the words' letters.
			var tall: float = roundf(size.y * 0.56)
			room = Rect2(0.0, roundf((size.y - tall) * 0.5), size.x * clampf(share, 0.05, 1.0), tall)
		_:
			room.size.x *= clampf(share, 0.05, 1.0)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return
	var corner: float = radius if radius >= 0.0 \
		else (room.size.y * 0.5 if kind == Kind.LINE else float(BwTokens.radius("r1")))
	_box.bg_color = colour
	_box.set_corner_radius_all(int(minf(corner, minf(room.size.x, room.size.y) * 0.5)))
	_box.anti_aliasing = true
	draw_style_box(_box, room)


var _box := StyleBoxFlat.new()


## The one breath every bone shares, or none (still) under Reduce motion.
static func _breathing() -> ShaderMaterial:
	return null if _still() else breath()


## The one breath every placeholder shares (bones, a part's tile waiting for
## its picture): one material, one shader, so the renderer makes it once and
## every placeholder on the window breathes together.
static func breath() -> ShaderMaterial:
	if _breath == null:
		_breath = ShaderMaterial.new()
		_breath.shader = load(BREATH)
		_breath.set_shader_parameter(&"seconds", float(BwTokens.MOTION["pulse"]))
		_breath.set_shader_parameter(&"least", LEAST)
	return _breath


## Reduce motion, the system's or the person's own (Settings).
static func _still() -> bool:
	return BwTheme.reduce_motion() or ShellPrefs.reduce_motion()
