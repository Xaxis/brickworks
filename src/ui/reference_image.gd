## Make, Reference picture…: a photo, a plan or a drawing laid in the scene
## to build over, as Studio's Add Reference Image lays one (docs/APP_UX2.md,
## refimage). A PNG or a JPEG (or a WebP, BMP or SVG: PictureFile) on a plane
## on the floor, or standing behind the model as the front view or the side
## view sees it; its width typed in studs or dragged by a corner, its opacity,
## and a lock that leaves the mouse to the model.
##
## - Unlocked, a click on it (the Select tool, nothing in hand, no part in
##   front of it) picks it out: its corners show, a corner dragged sizes it
##   from the corner across, and the picture dragged slides it in its plane.
##   Esc, or a click anywhere else, puts it down.
## - Locked, it is not there for the mouse: a click through it is the
##   model's, and picks the part behind.
## - Each change is one step of the person's history: laid, chosen again,
##   moved, sized, faded, locked or taken away, Undo puts it back as it was
##   (Builder.reference_hook). A slider dragged or a width typed a figure at
##   a time is one step, not one a figure.
## - Kept in the model's file after its first line, on two lines LDraw
##   readers ignore (META, PICTURE_META): where it lies and how it looks, then
##   the picture itself, as a WebP in base64 made once when it is chosen, so
##   a save opened again gives the same picture back. Never in what is
##   published or exported (ModelStore.reference).
## - Never in a picture of the model: Render and the booklet draw worlds of
##   their own, and Export's picture leaves it aside with the ghost
##   (Picture.aside). The parts list counts parts, and it is none.
class_name ReferenceImage
extends Node3D

const META := "0 !BRICKWORKS REFERENCE "
const PICTURE_META := "0 !BRICKWORKS REFERENCE_PICTURE "
## Where it can lie: on the floor, or standing behind the model, square to
## the front view (From the front) or to the side view (From the right).
const PLANES: Array[String] = ["floor", "front", "side"]
const PLANE_WORDS: Dictionary = {"floor": "On the floor",
	"front": "Standing, seen from the front", "side": "Standing, seen from the side"}
## Its longer side as it is kept, px, at most: enough to trace a plan or a
## photo by, and the model's file carries it.
const LONGEST := 2048
const QUALITY := 0.85
## The most of the picture a file may carry, in base64 characters.
const MOST_KEPT := 24 * 1024 * 1024
## How far over the floor it lies, LDU: above a baseplate's top and under
## its studs, which stand through it as through a sheet of paper.
const ABOVE_FLOOR := 0.5
## How far behind the model a standing one stands, LDU.
const BEHIND := 20.0
const STUD := 20.0
## Its least and greatest width, LDU.
const NARROWEST := 20.0
const WIDEST := 40000.0
## Its width when it is first laid, at least, LDU: 16 studs.
const LEAST_FIRST := 320.0
const START_OPACITY := 0.5
## A press that moves no further than this is a click, px.
const DRAG_SLOP := 4.0
## A corner's square across, and how near the pointer takes it, px.
const CORNER := 10.0
const PICK := 9.0
## A corner and the one across from it, as (along, up) from the middle.
const SIGNS: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
## A change to the same setting within this of the last is the same step, ms.
const ONE_STEP_MS := 1500

var store: ModelStore
var camera: CadCamera
var builder: Builder
var verbs: EditVerbs
## The model's box, or the floor's when nothing is built: where it is laid.
var bounds: Callable = func() -> AABB: return AABB()
## Whether a point of the window is over a panel rather than the model.
var over_panel: Callable = func(_at: Vector2) -> bool: return false
## Says a line in the bar along the top.
var say: Callable = func(_line: String) -> void: pass

## Which plane it lies in (PLANES).
var on: String = "floor"
## Its middle, in the world.
var centre := Vector3.ZERO
## Its width, LDU; its height follows the picture's shape.
var width: float = 640.0
var opacity: float = START_OPACITY
## Locked, the mouse goes through it to the model.
var locked: bool = false
## The file it came from, as it was called.
var picture_name: String = ""
## Picked out, its corners showing.
var selected: bool = false

## The picture as kept: a WebP in base64.
var _data: String = ""
## Its height over its width.
var _aspect: float = 1.0
var _mesh: MeshInstance3D
var _quad: QuadMesh
var _material: StandardMaterial3D
var _overlays: ViewOverlays
## The picture chooser (PictureFile), made the first time a picture is asked
## for (Later): null until then.
var _files: Node = null
## A press on it that has not been let go: {at, view, corner (-1 for the
## picture itself), centre, width, grip, moved}.
var _press: Dictionary = {}
## Its settings, a card that leaves the model to hand ([method _make_dialog]).
var _dialog: BwSurface
var _named: Label
var _plane: OptionButton
var _width: SpinBox
var _fade: HSlider
var _opacity: SpinBox
var _lock: CheckBox
var _filling: bool = false
## The newest step this kept in the history, which setting it changed, and
## when it last did; and whether the opacity slider is being dragged.
var _step: Dictionary = {}
var _step_field: String = ""
var _step_at: int = 0
var _sliding: bool = false


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Drawn before any see-through part, which is drawn over it.
	_material.render_priority = -1
	_quad = QuadMesh.new()
	_mesh = MeshInstance3D.new()
	_mesh.name = "Picture"
	_mesh.mesh = _quad
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mesh.visible = false
	add_child(_mesh)
	# Its corners, over the model and under the menus, as the handles'.
	_overlays = ViewOverlays.new()
	_overlays.name = "ReferenceCorners"
	_overlays.camera = camera
	_overlays.draw_in = _draw_corners
	add_child(_overlays)
	_make_dialog()
	set_process(false)
	if builder != null:
		builder.selection_changed.connect(func(count: int) -> void:
			if count > 0:
				set_selected(false))
	if store != null:
		store.loaded.connect(func(_name: String, _bricks: int) -> void: from_store())
		store.begun.connect(func(_name: String) -> void: from_store())
		# The model's frame moved (ModelStore._frame_moved: the web's settle,
		# a naming): the store's picture is said again where it now lies, and
		# shown from it goes with the model. Left where it lay, a fade or a
		# lock wrote it as far off as the model came down.
		store.framed.connect(func(_by: Vector3) -> void: _set_to(store.reference))
		from_store()


func has_picture() -> bool:
	return not _data.is_empty()


## A picture asked for: the chooser made the first time.
func _choose() -> void:
	if _files == null:
		_files = Later.make(&"PictureFile")
		_files.title = "Choose a picture to build over"
		_files.picked.connect(take)
		_files.failed.connect(func(why: String) -> void: say.call(why))
		add_child(_files)
	_files.ask()


## The command: a picture to choose when there is none, else its settings,
## the picture picked out.
func open() -> void:
	if not has_picture():
		_choose()
		return
	_fill()
	# One surface at a time: a popover open goes first.
	BwPopover.close_any()
	var was_open: bool = _dialog.visible
	_dialog.show()
	_place_settings()
	# The keys go to it as it opens, as they went to its window: Tab
	# through its fields, Escape puts it away.
	if not was_open:
		_plane.grab_focus.call_deferred()
	if not locked:
		set_selected(true)


## [param image], called [param called], as the picture: kept as it will be
## saved, and shown. The first is laid on the floor under the model, as wide
## as it; one chosen again takes its place and keeps where it was.
func take(image: Image, called: String) -> void:
	if image == null or image.is_empty():
		say.call("could not read that picture")
		return
	var kept: Image = image.duplicate()
	var longest: int = maxi(kept.get_width(), kept.get_height())
	if longest > LONGEST:
		var scale: float = float(LONGEST) / longest
		kept.resize(maxi(1, roundi(kept.get_width() * scale)),
			maxi(1, roundi(kept.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	var bytes: PackedByteArray = kept.save_webp_to_buffer(true, QUALITY)
	var data: String = Marshalls.raw_to_base64(bytes)
	var first: bool = not has_picture()
	if bytes.is_empty() or not _use(data):
		say.call("could not keep %s as a reference picture" % called)
		return
	picture_name = called.get_file().left(120)
	if first:
		on = "floor"
		width = _first_width()
		opacity = START_OPACITY
		locked = false
		centre = _laid_centre()
	_show()
	_kept(("laid the reference picture %s" if first else "chose another reference picture, %s")
		% picture_name)
	if builder != null:
		builder.clear_selection()
	open()
	say.call("%s laid to build over: drag a corner to size it, or type its width" % picture_name)


## The picture taken away, from the scene and the model's file.
func remove_picture() -> void:
	var was: String = picture_name
	_clear()
	_kept("took away the reference picture %s" % was)
	_dialog.hide()
	say.call("took away the reference picture %s" % was)


## Picked out, its corners shown, or put down. Never while it is locked.
func set_selected(yes: bool) -> void:
	selected = yes and has_picture() and not locked
	if not selected:
		_press = {}
	# Its corners drawn while it is picked out, then put away.
	set_process(true)


## The picture as the model's file keeps it (ModelStore.reference), {} for
## none: where it is put back to the file's coordinates, as the model's
## parts are (ModelStore.lift).
func said() -> Dictionary:
	if not has_picture():
		return {}
	var at: Vector3 = centre - (store.lift() if store != null else Vector3.ZERO)
	return {"on": on, "at": [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)],
		"width": width, "opacity": snappedf(opacity, 0.001), "locked": locked,
		"name": picture_name, "picture": _data}


## Shown as the model's file says, or taken away when it says none: after a
## model is opened, and when one is begun.
func from_store() -> void:
	set_selected(false)
	_set_to(store.reference if store != null else {})
	if store != null and not has_picture():
		store.reference = {}


## Put as [param kept] says ([method said], {} for none, its place in the
## world: [method _in_world]), and kept so: Undo and Redo
## (Builder.reference_hook). How it was is returned, the step that puts it
## back, said the same way.
func put(kept: Dictionary) -> Dictionary:
	var was: Dictionary = _in_world(store.reference if store != null else said())
	_press = {}
	_set_to(moved(kept, -_lift()))
	if store != null:
		store.reference = said()
		store.touch()
	return was


## [param kept] ([method said], in the file's coordinates under the lift now)
## with its place in the world's, as a step of the history keeps it. The
## parts' steps keep theirs so, and a step means the same place whatever the
## lift does after it: kept in the file's, a picture moved after a design
## named a lifted Untitled file (lift 24 to none) came back 24 LDU above
## where it was laid when its move was undone under the lift the run's undo
## gave back (picrev F1).
func _in_world(kept: Dictionary) -> Dictionary:
	return moved(kept, _lift())


func _lift() -> Vector3:
	return store.lift() if store != null else Vector3.ZERO


## [param kept] with its place moved by [param by]: a step's, as the lift
## turns it to the world's and back, and as the model's frame moves under it
## (ModelStore._frame_moved, Builder.move_history). Not rounded: a place in
## the world is never written, and [method said] rounds what is.
static func moved(kept: Dictionary, by: Vector3) -> Dictionary:
	if kept.is_empty() or by == Vector3.ZERO:
		return kept
	var out: Dictionary = kept.duplicate()
	var at: Array = kept["at"]
	out["at"] = [float(at[0]) + by.x, float(at[1]) + by.y, float(at[2]) + by.z]
	return out


func _set_to(kept: Dictionary) -> void:
	var data: String = str(kept.get("picture", ""))
	if kept.is_empty() or not (data == _data or _use(data)):
		_clear()
		_dialog.hide()
		return
	var at: Array = kept["at"]
	on = kept["on"]
	centre = Vector3(at[0], at[1], at[2]) + (store.lift() if store != null else Vector3.ZERO)
	width = kept["width"]
	opacity = kept["opacity"]
	locked = kept["locked"]
	picture_name = kept["name"]
	# Picked out still only where it may be.
	set_selected(selected)
	_show()
	if _dialog.visible:
		_fill()


## Its four corners in the world, from the top left round.
func corners() -> Array[Vector3]:
	var axes: Basis = _axes()
	var half := Vector2(width, width * _aspect) * 0.5
	var out: Array[Vector3] = []
	for way: Vector2 in SIGNS:
		out.append(centre + axes.x * way.x * half.x + axes.y * way.y * half.y)
	return out


func height() -> float:
	return width * _aspect


## Where the ray from [param at] meets the picture, as a distance along it,
## or -1 when it misses.
func meets(origin: Vector3, direction: Vector3) -> float:
	if not has_picture() or not visible:
		return -1.0
	var axes: Basis = _axes()
	var facing: float = direction.dot(axes.z)
	if absf(facing) < 0.000001:
		return -1.0
	var along: float = (centre - origin).dot(axes.z) / facing
	if along <= 0.0:
		return -1.0
	var off: Vector3 = origin + direction * along - centre
	if absf(off.dot(axes.x)) > width * 0.5 or absf(off.dot(axes.y)) > height() * 0.5:
		return -1.0
	return along


## What a browser check reads (window.brickworksState.reference): the
## picture as the model keeps it, its pixels by how many characters they take.
func page_state() -> Dictionary:
	var kept: Dictionary = said()
	if kept.is_empty():
		return {}
	kept["picture"] = str(kept["picture"]).length()
	kept["shown"] = _mesh.visible and is_visible_in_tree()
	kept["settings"] = _dialog.visible
	return kept


## The settings' fields by name, for a probe to fill as a person does.
func controls_by_name() -> Dictionary:
	return {"reference_plane": _plane, "reference_width": _width,
		"reference_opacity": _opacity, "reference_fade": _fade, "reference_lock": _lock,
		"reference_dialog": _dialog, "reference_files": _files}


# -- the mouse ---------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if not has_picture() or not is_visible_in_tree():
		return
	if not _press.is_empty():
		_while_pressed(event)
		return
	var key: InputEventKey = event as InputEventKey
	# Escape puts its settings away first (the newest surface), which puts
	# the picture down too; then, with them away, the picture.
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and _dialog.visible:
		get_viewport().set_input_as_handled()
		close_settings()
		return
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and selected:
		set_selected(false)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	if over_panel.call(button.position):
		return
	var corner: int = _corner_at(button.position) if selected else -1
	if corner < 0 and not _takes(button):
		set_selected(false)
		return
	get_viewport().set_input_as_handled()
	var view: int = camera.view_at(button.position)
	_press = {"at": button.position, "view": view, "corner": corner, "centre": centre,
		"width": width, "grip": _on_plane(button.position, view), "moved": false}


## Whether a press is the picture's: unlocked, the Select tool with nothing
## in hand, no key held that makes it something else, and no part of the
## model nearer along the ray than the picture.
func _takes(button: InputEventMouseButton) -> bool:
	if locked or verbs == null or verbs.mode != "select" or verbs.shows_ghost() \
			or builder.is_carrying() or button.shift_pressed or button.ctrl_pressed \
			or button.alt_pressed or button.meta_pressed or button.double_click \
			or Input.is_key_pressed(KEY_SPACE):
		return false
	var origin: Vector3 = camera.ray_origin(button.position)
	var direction: Vector3 = camera.ray_normal(button.position)
	var along: float = meets(origin, direction)
	if along < 0.0:
		return false
	var hit: BrickLattice.Hit = builder.lattice.raycast(origin, direction)
	return not hit.is_valid() or store.scenery.has(hit.brick_id) or hit.distance >= along


func _while_pressed(event: InputEvent) -> void:
	var moved: InputEventMouseMotion = event as InputEventMouseMotion
	if moved != null:
		get_viewport().set_input_as_handled()
		if not bool(_press["moved"]) and moved.position.distance_to(_press["at"]) <= DRAG_SLOP:
			return
		_press["moved"] = true
		_drag_to(moved.position)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null:
		return
	get_viewport().set_input_as_handled()
	if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		# Put back as it was.
		centre = _press["centre"]
		width = _press["width"]
		_press = {}
		_show()
		return
	if button.button_index != MOUSE_BUTTON_LEFT or button.pressed:
		return
	var press: Dictionary = _press
	_press = {}
	if bool(press["moved"]):
		_kept("%s the reference picture" % ("moved" if int(press["corner"]) < 0 else "sized"))
		_fill()
		say.call("reference picture %s wide" % _studs_words(width))
		return
	if builder != null:
		builder.clear_selection()
	set_selected(true)
	say.call("the reference picture: drag it to slide it, a corner to size it; "
		+ "Make › Reference picture… types its width, or locks it")


## The press dragged to [param at]: a corner sizes it from the one across,
## keeping its shape; the picture itself slides in its plane.
func _drag_to(at: Vector2) -> void:
	var view: int = int(_press["view"])
	var point: Variant = _on_plane(at, view)
	if point == null or _press["grip"] == null:
		return
	var axes: Basis = _axes()
	var corner: int = int(_press["corner"])
	var was: Vector3 = _press["centre"]
	if corner < 0:
		var by: Vector3 = (point as Vector3) - (_press["grip"] as Vector3)
		centre = was + by.round()
		_show()
		return
	var way: Vector2 = SIGNS[corner]
	var half := Vector2(float(_press["width"]), float(_press["width"]) * _aspect) * 0.5
	var across: Vector3 = was - axes.x * way.x * half.x - axes.y * way.y * half.y
	var off: Vector3 = (point as Vector3) - across
	var wide: float = maxf(off.dot(axes.x) * way.x, off.dot(axes.y) * way.y / maxf(_aspect, 0.0001))
	width = clampf(roundf(wide), NARROWEST, WIDEST)
	centre = across + axes.x * way.x * width * 0.5 + axes.y * way.y * height() * 0.5
	_show()
	say.call("%s wide" % _studs_words(width))


## Where the ray through [param at] in [param view] meets the picture's
## plane, or null.
func _on_plane(at: Vector2, view: int) -> Variant:
	var origin: Vector3 = camera.ray_origin(at, view)
	var direction: Vector3 = camera.ray_normal(at, view)
	var normal: Vector3 = _axes().z
	var facing: float = direction.dot(normal)
	if absf(facing) < 0.000001:
		return null
	var along: float = (centre - origin).dot(normal) / facing
	return origin + direction * along if along > 0.0 else null


## The corner under [param at], in whichever view it is in, or -1.
func _corner_at(at: Vector2) -> int:
	var view: int = camera.view_at(at)
	var points: Array[Vector3] = corners()
	for n: int in points.size():
		if not camera.behind(points[n], view) \
				and camera.screen_of(points[n], view).distance_to(at) <= PICK:
			return n
	return -1


func _process(_delta: float) -> void:
	var shown: bool = has_picture() and is_visible_in_tree() and selected
	_overlays.show_drawn(shown)
	if not shown:
		set_process(false)


func _draw_corners(canvas: Control, view: int) -> void:
	var points: Array[Vector2] = []
	for corner: Vector3 in corners():
		if camera.behind(corner, view):
			return
		points.append(camera.screen_of(corner, view))
	for n: int in 4:
		canvas.draw_line(points[n], points[(n + 1) % 4], Look.ACCENT, 2.0, true)
	for point: Vector2 in points:
		var square := Rect2(point - Vector2.ONE * CORNER * 0.5, Vector2.ONE * CORNER)
		canvas.draw_rect(square, Look.FACE)
		canvas.draw_rect(square, Look.ACCENT, false, 2.0)


# -- in the scene ------------------------------------------------------------


## The plane's axes: x along the picture, y up it, z out of its face.
func _axes() -> Basis:
	match on:
		# Its top towards the back, as From above shows the model.
		"floor": return Basis(Vector3.RIGHT, -PI * 0.5)
		# Square to From the right, its left towards the front.
		"side": return Basis(Vector3.UP, PI * 0.5)
	return Basis.IDENTITY


## Shown where it is and as it looks now.
func _show() -> void:
	if not has_picture():
		_mesh.visible = false
		return
	_quad.size = Vector2(width, height())
	_mesh.transform = Transform3D(_axes(), centre)
	_material.albedo_color = Color(1, 1, 1, clampf(opacity, 0.0, 1.0))
	_mesh.visible = true


## [param data] (a picture in base64) as the picture shown. False when it
## does not read as one.
func _use(data: String) -> bool:
	if data.is_empty() or data.length() > MOST_KEPT:
		return false
	var bytes: PackedByteArray = Marshalls.base64_to_raw(data)
	var image: Image = Later.script(&"PictureFile").decode(bytes, "webp") if not bytes.is_empty() else null
	if image == null or image.is_empty():
		return false
	_aspect = float(image.get_height()) / maxf(1.0, image.get_width())
	image.generate_mipmaps()
	_material.albedo_texture = ImageTexture.create_from_image(image)
	_data = data
	return true


func _clear() -> void:
	_data = ""
	picture_name = ""
	set_selected(false)
	_material.albedo_texture = null
	_mesh.visible = false


## Told to the model, whose next save and autosave keep it, and kept as one
## step of the person's history called [param words]. A change to the same
## [param field] straight after the last (the slider dragged, a width typed
## a figure at a time) is part of that step.
func _kept(words: String, field: String = "") -> void:
	if store == null:
		return
	var was: Dictionary = store.reference
	var now: Dictionary = said()
	if same(was, now):
		return
	var at: int = Time.get_ticks_msec()
	var going_on: bool = not field.is_empty() and field == _step_field and builder != null \
		and is_same(builder.last_step(), _step) and (_sliding or at - _step_at < ONE_STEP_MS)
	if builder != null and not going_on:
		builder.record([{"undo": "reference", "reference": _in_world(was)}], words)
		_step = builder.last_step()
		_step_field = field
	_step_at = at
	store.reference = now
	store.touch()


## As wide as the model, or the floor under it, in whole studs.
func _first_width() -> float:
	var box: AABB = bounds.call()
	var across: float = maxf(box.size.x, box.size.z)
	return clampf(ceilf(maxf(across, LEAST_FIRST) / STUD) * STUD, NARROWEST, WIDEST)


## Where it is laid in its plane: under the model's middle on the floor,
## or standing on the floor behind the model.
func _laid_centre() -> Vector3:
	var box: AABB = bounds.call()
	var middle: Vector3 = box.get_center()
	match on:
		"front":
			return Vector3(middle.x, height() * 0.5, box.position.z - BEHIND)
		"side":
			return Vector3(box.position.x - BEHIND, height() * 0.5, middle.z)
	return Vector3(middle.x, ABOVE_FLOOR, middle.z)


static func _studs_words(ldu: float) -> String:
	return "%s studs" % String.num(ldu / STUD, 2)


# -- the settings ------------------------------------------------------------


## Its settings: a card with a dialog's face (its title row and ×) over the
## right-hand column, that holds nothing. The model stays to hand while it
## is open, its corners dragged and the view turned, which a BwDialog (it
## holds the window) and a BwPopover (gone at the first click beside it)
## would not allow. The × or Escape put it away; Remove takes the picture.
func _make_dialog() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ReferenceSettings"
	# Over the studio's panels, under a question or a popover.
	layer.layer = BwTheme.OVERLAY_LAYER - 1
	add_child(layer)
	var room := Control.new()
	room.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.theme = BwTheme.theme()
	layer.add_child(room)
	var card := BwSurface.new()
	card.name = "reference_settings"
	card.theme_type_variation = &"Dialog"
	card.role = DisplayServer.ROLE_DIALOG
	card.accessibility_name = "Reference picture"
	card.visible = false
	room.add_child(card)
	_dialog = card
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	card.add_child(column)
	var title_row := HBoxContainer.new()
	title_row.theme_type_variation = &"TitleRow"
	var title := Label.new()
	title.text = "Reference picture"
	title.theme_type_variation = &"DialogTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close := Button.new()
	close.name = "reference_close"
	close.theme_type_variation = &"IconButton"
	close.tooltip_text = "Close"
	close.accessibility_name = "Close"
	close.icon = room.get_theme_icon(&"close", &"BwIcons")
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(close_settings)
	title_row.add_child(close)
	column.add_child(title_row)

	var chosen := HBoxContainer.new()
	chosen.theme_type_variation = &"ButtonRow"
	_named = Label.new()
	_named.theme_type_variation = &"DialogBody"
	_named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	chosen.add_child(_named)
	var another := Button.new()
	another.text = "Choose another…"
	another.theme_type_variation = &"SecondaryButton"
	another.pressed.connect(_choose)
	chosen.add_child(another)
	column.add_child(chosen)

	var lies: BwField = BwField.choice("Lies", PackedStringArray(PLANES.map(
		func(plane: String) -> String: return str(PLANE_WORDS[plane]))))
	_plane = lies.control as OptionButton
	_plane.item_selected.connect(func(index: int) -> void:
		if _filling:
			return
		on = PLANES[index]
		centre = _laid_centre()
		_changed("the reference picture %s" % str(PLANE_WORDS[on]).to_lower()))
	column.add_child(lies)

	# A stud is 20 LDU, so a step of 0.05 is one LDU.
	var wide: BwField = BwField.number("Width, studs", NARROWEST / STUD, WIDEST / STUD, 1.0 / STUD)
	_width = _spin(wide.control as SpinBox, "Width, studs")
	_width.value_changed.connect(func(studs: float) -> void:
		if _filling:
			return
		var bottom: float = centre.y - height() * 0.5
		width = clampf(roundf(studs * STUD), NARROWEST, WIDEST)
		# A standing one stays standing where it stood.
		if on != "floor":
			centre.y = bottom + height() * 0.5
		_changed("sized the reference picture", "width"))
	column.add_child(wide)

	# Opacity: a slider and its figure, side by side under one label.
	var see_through: BwField = BwField.number("Opacity, %", 0, 100, 1)
	_opacity = _spin(see_through.control as SpinBox, "Opacity, percent")
	_opacity.custom_minimum_size = Vector2(80, 0)
	_opacity.size_flags_horizontal = Control.SIZE_SHRINK_END
	_fade = HSlider.new()
	_fade.min_value = 0
	_fade.max_value = 100
	_fade.step = 1
	_fade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fade.custom_minimum_size = Vector2(140, 0)
	_fade.accessibility_name = "Opacity"
	for field: Range in [_fade, _opacity]:
		var other: Range = _opacity if field == _fade else _fade
		field.value_changed.connect(func(percent: float) -> void:
			if _filling:
				return
			_filling = true
			other.value = percent
			_filling = false
			opacity = clampf(percent / 100.0, 0.0, 1.0)
			_changed("changed the reference picture's opacity", "opacity"))
	_fade.drag_started.connect(func() -> void: _sliding = true)
	_fade.drag_ended.connect(func(_moved: bool) -> void: _sliding = false)
	# The slider before the figure, in the field's own row (BwField's slot,
	# where its SpinBox is).
	see_through.ready.connect(func() -> void:
		var slot: Node = _opacity.get_parent()
		slot.add_child(_fade)
		slot.move_child(_fade, 0)
		_opacity.size_flags_horizontal = Control.SIZE_SHRINK_END)
	column.add_child(see_through)

	_lock = CheckBox.new()
	_lock.text = "Locked: clicks go through it to the model"
	_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lock.toggled.connect(func(on_now: bool) -> void:
		if _filling:
			return
		locked = on_now
		set_selected(not locked)
		_changed("%s the reference picture" % ("locked" if locked else "unlocked")))
	column.add_child(_lock)

	# Remove takes the picture away (Undo gives it back): an act on it, in
	# the danger role, at the foot.
	var foot := HBoxContainer.new()
	foot.theme_type_variation = &"ButtonRow"
	var remove := Button.new()
	remove.name = "reference_remove"
	remove.text = "Remove"
	remove.theme_type_variation = &"DangerButton"
	remove.pressed.connect(remove_picture)
	foot.add_child(remove)
	column.add_child(foot)
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel", false, true):
			card.accept_event()
			close_settings())
	_dialog.visibility_changed.connect(func() -> void:
		if not _dialog.visible:
			set_selected(false))
	room.resized.connect(_place_settings)


## The settings put away, as the × and Escape put them away.
func close_settings() -> void:
	if _dialog != null and _dialog.visible:
		_dialog.hide()


## Over the right-hand column, clear of the model's middle; on a phone along
## the foot, the model above it in sight.
func _place_settings() -> void:
	if _dialog == null or not _dialog.visible:
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	var narrow: bool = BwTheme.narrow(room.x)
	_dialog.size = Vector2.ZERO
	_dialog.custom_minimum_size.x = minf(380.0, room.x - 16.0)
	_dialog.reset_size()
	var tall: float = _dialog.size.y
	if narrow:
		_dialog.position = Vector2(8.0, maxf(0.0, room.y - tall - 8.0))
	else:
		_dialog.position = Vector2(maxf(0.0, room.x - _dialog.size.x - 16.0), minf(72.0, maxf(0.0, room.y - tall)))


## Shown now, and kept as [method _kept] keeps it.
func _changed(words: String, field: String = "") -> void:
	_show()
	_kept(words, field)


## The fields filled from the picture as it is.
func _fill() -> void:
	_filling = true
	_named.text = picture_name
	_named.tooltip_text = picture_name
	_plane.select(maxi(0, PLANES.find(on)))
	_width.value = width / STUD
	_fade.value = roundf(opacity * 100.0)
	_opacity.value = roundf(opacity * 100.0)
	_lock.button_pressed = locked
	_filling = false


## A form's number box (BwField.number's) as these settings type in it: a
## figure at a time, all of it chosen at the first click.
func _spin(spin: SpinBox, named: String) -> SpinBox:
	spin.update_on_text_changed = true
	spin.select_all_on_focus = true
	spin.custom_minimum_size = Vector2(96, 0)
	spin.accessibility_name = named
	return spin


# -- in the file ---------------------------------------------------------------


## The reference picture a model's [param text] keeps, as [method said]
## gives it, or {} when it keeps none or what it keeps is not one. The
## picture is checked when it is shown ([method _use]).
static func read(text: String) -> Dictionary:
	return read_from(MetaIndex.of_text(text))


## [method read] of the model's own lines read once (MetaIndex): its first
## line of each, both taken when they read. A later pair that reads is
## beaten (MetaIndex.Line.beaten): with the first gone it would be the
## picture, so it goes when the picture changes.
static func read_from(metas: MetaIndex) -> Dictionary:
	var settings_lines: Array[MetaIndex.Line] = metas.own(["REFERENCE"])
	var picture_lines: Array[MetaIndex.Line] = metas.own(["REFERENCE_PICTURE"])
	if settings_lines.is_empty() or picture_lines.is_empty():
		return {}
	var kept: Dictionary = _read(settings_lines[0].said, picture_lines[0].said)
	if not kept.is_empty():
		settings_lines[0].taken = true
		picture_lines[0].taken = true
		for n: int in range(1, mini(settings_lines.size(), picture_lines.size())):
			if not _read(settings_lines[n].said, picture_lines[n].said).is_empty():
				settings_lines[n].beaten = true
				picture_lines[n].beaten = true
	return kept


static func _read(settings: String, picture: String) -> Dictionary:
	if settings.is_empty() or picture.is_empty() or picture.length() > MOST_KEPT:
		return {}
	var parsed: Variant = JSON.parse_string(settings)
	if not (parsed is Dictionary):
		return {}
	var kept: Dictionary = parsed
	var plane: String = str(kept.get("on", ""))
	var at: Variant = kept.get("at")
	var wide: Variant = kept.get("width")
	if plane not in PLANES or not (at is Array) or (at as Array).size() != 3 \
			or not (wide is float or wide is int):
		return {}
	var place: Array = []
	for each: Variant in at:
		if not (each is float or each is int) or not is_finite(float(each)) \
				or absf(float(each)) > 1000000.0:
			return {}
		place.append(float(each))
	var faded: Variant = kept.get("opacity", START_OPACITY)
	return {"on": plane, "at": place,
		"width": clampf(float(wide), NARROWEST, WIDEST) if is_finite(float(wide)) else LEAST_FIRST,
		"opacity": clampf(float(faded), 0.0, 1.0) if faded is float or faded is int
			else START_OPACITY,
		"locked": kept.get("locked") is bool and bool(kept["locked"]),
		"name": str(kept.get("name", "")).left(120),
		"picture": picture}


## [param text] with the picture [param kept] ([method said]) on two lines
## after its first, inside the model itself for an .mpd, as SetBin and
## ModelStore.with_share write theirs; as it is for none.
static func written_into(text: String, kept: Dictionary) -> String:
	if str(kept.get("picture", "")).is_empty():
		return text
	# Under the model's title, in its own section (MetaIndex).
	return MetaIndex.written(text, [MetaIndex.family(["REFERENCE", "REFERENCE_PICTURE"],
		lines_of(kept))])


## The two lines [param kept] is kept on, none for none.
static func lines_of(kept: Dictionary) -> PackedStringArray:
	var picture: String = str(kept.get("picture", ""))
	if picture.is_empty():
		return PackedStringArray()
	return PackedStringArray([META + JSON.stringify(_settings(kept)), PICTURE_META + picture])


## Whether [param one] and [param other] ([method said], or [method read]
## of a file) are the same picture, laid the same, as a file would keep them.
static func same(one: Dictionary, other: Dictionary) -> bool:
	return str(one.get("picture", "")) == str(other.get("picture", "")) \
		and JSON.stringify(_settings(one)) == JSON.stringify(_settings(other))


static func _settings(kept: Dictionary) -> Dictionary:
	var settings: Dictionary = kept.duplicate()
	settings.erase("picture")
	return settings

