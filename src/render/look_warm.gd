## Every look the studio draws, drawn once out of sight before anybody needs
## it, in a browser.
##
## WebGL keeps no program binaries: each look (the ghost, the outline, the
## pivot's cross, each kind of plastic) links its shader programs in the frame
## it is first drawn, on every visit. Drawn in software that was the frame a
## person waited on: the first turn built five programs, the first selection
## eight, and perfmap traced 1.1 s and 5.2 s frames to them (2026-12-06). A
## card links each in tens of milliseconds, still a dropped frame in the act.
##
## So once the studio is up and the model back, each look is drawn once, at
## no size where the camera looks, one look a frame, and only in frames when
## nobody has touched anything for IDLE_MS: a person who acts meanwhile meets
## at most one look's frame queued before theirs. In a browser the next waits
## for the card to have done the last (GpuFence), so nothing piles up behind a
## person's next frame. Godot links nothing again for a look it has drawn
## with the same lights, so a look the model already drew costs nothing here.
##
## The list is [constant LOOKS]: each look and what it draws with, a shader
## or the script that makes its material. tests/test_look_warm.py holds it,
## with [constant NOT_WARMED], to every shader and material src/ can make, so
## a new look fails the suite until it is warmed here or said why not.
##
## Not on the desktop, whose drivers keep built programs between runs, and not
## in a probe (--script), whose window starts as it did.
class_name LookWarm
extends Node

## The looks, in the order a person meets them, and what each draws with.
const LOOKS: Dictionary = {
	# A part picked from the bin, held over the model (Builder.warm_ghost).
	&"ghost": ["res://src/render/ghost.gdshader"],
	# Its connection points' marks, where the preference shows them.
	&"marks": ["res://src/ui/joint_marks.gd"],
	# The line round a selection, the part under the pointer and a page's new
	# parts: one mask and two passes, shared by every outline.
	&"outline": ["res://src/render/outline_mask.gdshader", "res://src/render/outline_rows.gdshader",
		"res://src/render/outline_line.gdshader"],
	# The cross at the point the view turns about.
	&"pivot": ["res://src/render/pivot_mark.gd"],
	# What a grab, a paste or a duplicate holds: the ghost, drawn as instances.
	&"carry": ["res://src/assembly/carry.gd"],
	# The model's plastic, each kind a batch can be drawn with: a model that
	# has none of one yet links it at the first part of that kind put in.
	&"plastic": ["res://src/render/plastic.gdshader", "res://src/render/plastic_two_sided.gdshader",
		"res://src/render/plastic_trans.gdshader", "res://src/render/plastic_trans_two_sided.gdshader",
		"res://src/render/plastic_print.gdshader", "res://src/render/plastic_print_two_sided.gdshader"],
	# View, See inside: the same plastic past a cut, and the outline under it.
	&"cut": ["res://src/render/plastic_cut.gdshader", "res://src/render/plastic_trans_cut.gdshader",
		"res://src/render/plastic_trans_two_sided_cut.gdshader", "res://src/render/plastic_print_cut.gdshader",
		"res://src/render/outline_mask_cut.gdshader"],
	# X-ray's see-through parts, and what a cut leaves as ghosts.
	&"see_through": ["res://src/render/see_through.gdshader"],
	# Build your first model's glowing place for the next part (FirstBuild):
	# first drawn the moment the welcome's first door is pressed.
	&"guide": ["res://src/ui/first_build.gd"],
}

## What is not warmed, and why: each is drawn by a viewport or a tool of its
## own, which makes it when it is opened and draws its first frame behind a
## progress bar or a dialog's own wait, or is not in a browser at all.
const NOT_WARMED: Dictionary = {
	"res://src/ai/shot_edges.gdshader": "the assistant's model shots, drawn off screen by ModelShot",
	"res://src/ai/model_shot.gd": "the assistant's model shots, drawn off screen by ModelShot",
	"res://src/render/booklet_band.gdshader": "the booklet's pages, drawn behind its progress bar",
	"res://src/render/booklet_codes.gdshader": "the booklet's pages, drawn behind its progress bar",
	"res://src/render/booklet_ink.gdshader": "the booklet's pages, drawn behind its progress bar",
	"res://src/render/booklet_studio.gd": "the booklet's pages, drawn behind its progress bar",
	"res://src/render/line_art.gdshader": "line art for the booklet and Render's line look, behind their bars",
	"res://src/render/line_normals.gdshader": "line art for the booklet and Render's line look, behind their bars",
	"res://src/render/line_art.gd": "line art for the booklet and Render's line look, behind their bars",
	"res://src/render/studio_backdrop.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_contact.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_copy.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_resolve.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_sky.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_sum.gdshader": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/studio_render.gd": "Render's photo-real studio, warmed by StudioRender.warm_up",
	"res://src/render/plastic_product.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_two_sided.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_trans.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_trans_two_sided.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_print.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_print_two_sided.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/plastic_product_glass.gdshader": "Render's Product look, in StudioRender's own world",
	"res://src/render/seen_codes.gdshader": "which parts a step shows, read back from a viewport of its own",
	"res://src/render/seen_codes_two_sided.gdshader": "which parts a step shows, read back from a viewport of its own",
	"res://src/render/seen_tally.gdshader": "which parts a step shows, read back from a viewport of its own",
	"res://src/render/seen_parts.gd": "which parts a step shows, read back from a viewport of its own",
	"res://src/render/floor_shadow.gdshader": "the floor, drawn in the studio's first frame",
	"res://src/render/floor_layer.gd": "the floor, drawn in the studio's first frame",
	"res://src/ui/shimmer.gdshader": "the bin's loading tiles, drawn in the studio's first frames",
	"res://src/ui/thumb_tile.gd": "the bin's loading tiles, drawn in the studio's first frames",
	"res://src/ui/part_thumbnails.gd": "the bin's pictures, drawn in their own small viewports from the start",
	"res://src/render/ghost_through.gdshader": "Strengthen's suggestions, behind its own working bar",
	"res://src/assembly/strengthen.gd": "Strengthen's suggestions, behind its own working bar",
	"res://src/assembly/pattern.gd": "Pattern's copies, drawn once its dialog is filled in",
	"res://src/assembly/builder.gd": "the ghost and its tint, warmed as the ghost look",
	"res://src/render/balance_mark.gd": "warmed by GrabDrag itself before the first drag (BalanceMark.warm)",
	"res://src/prints/part_prints.gd": "a print's plastic, warmed as the plastic look",
	"res://src/prints/print_editor.gd": "the print editor's own preview, in its dialog",
	"res://src/ui/element_dialog.gd": "the element maker's own preview, in its dialog",
	"res://src/ui/mesh_part_dialog.gd": "the 3D file importer's own preview, in its dialog",
	"res://src/ui/brickify_dialog.gd": "Brickify's own preview, in its dialog",
	"res://src/minifig/mould_editor.gd": "the mould editor's own preview, in its dialog",
	"res://src/ui/reference_image.gd": "a reference picture, put in by hand behind its file picker",
	"res://src/ui/measure.gd": "the measuring tape, a tool chosen from a menu",
	"res://src/ui/stud_grid.gd": "the stud grid, a view setting",
	"res://src/ui/flex_tool.gd": "the flexible-part tool, chosen from a menu",
	"res://src/ui/house_tool.gd": "the Wall and Roof tools' slabs, the ghost look (warmed), once a drag on the plate starts",
	"res://src/ui/see_inside.gd": "See inside's knob lines, drawn with the cut look",
	"res://src/parts/mesh_export.gd": "3D export's materials, written to a file, never drawn",
	"res://src/render/brick_world.gd": "the model's batches, warmed as the plastic, cut and see-through looks",
	"res://src/render/selection_outline.gd": "warmed as the outline look",
	# buildfeel and perfshader met only in ngint (12-06): the lit studs and the
	# line in the way are linked at the first aim over studs, a frame of wait
	# not yet warmed. Its warm (BuildFeel drawing both at no size) is a
	# follow-up, not a reason.
	"res://src/render/build_feel.gd": "NOT YET: the lit studs and the line in the way, linked at the first aim",
}

## How long nobody may have touched anything before a look is drawn, in ms.
const IDLE_MS := 600
## Looks drawn as soon as the bin is usable, touched or not: the first part
## picked, the act most visits begin with, found them drawn (Main._warm_first_pick).
const AT_ONCE: Array[StringName] = [&"ghost", &"marks"]

var world: BrickWorld
var builder: Builder
var outline: SelectionOutline
var pivot: PivotMark
var camera: CadCamera
var library: PartLibrary
## Whether the connection points' marks are shown (ShellPrefs "joint_marks").
var marks_shown: Callable = func() -> bool: return false
## JointMarks' own warm, (builder, at) -> void, made on first use (Later).
var marks_warm: Callable = Callable()
## Build your first model's ghost drawn once, (mesh, at) -> void
## (FirstBuild.warm).
var guide_warm: Callable = Callable()

## The frame's cuts now (FrameBudget.cuts), () -> Array.
var cuts_now: Callable = func() -> Array: return []

## Looks drawn, by name, how long the last warm-up took, in ms, and how many
## times it has run again for new cuts.
var warmed: Array[StringName] = []
var took_ms: int = 0
var rounds: int = 0
var _touched_ms: int = 0


func _ready() -> void:
	get_tree().root.window_input.connect(func(_event: InputEvent) -> void:
		_touched_ms = Time.get_ticks_msec())


## Every look in [constant LOOKS], each item a frame of its own, in idle frames.
## Then again whenever the frame's cuts change (FrameBudget, [member cuts_now]):
## a cut of the sun's shadow or the glow is a new set of programs for every
## look, which a look drawn before it does not have.
func run() -> void:
	var began: int = Time.get_ticks_msec()
	var cuts: Array = cuts_now.call()
	for look: StringName in LOOKS:
		for item: String in LOOKS[look]:
			if rounds > 0 or not AT_ONCE.has(look):
				await _idle()
			if not is_inside_tree():
				return
			await _warm(look, item)
		if not warmed.has(look):
			warmed.append(look)
	took_ms = Time.get_ticks_msec() - began
	while is_inside_tree() and cuts_now.call() == cuts:
		await get_tree().create_timer(1.0).timeout
	if is_inside_tree():
		rounds += 1
		run()


## What the page is told (Main._tell_page).
func page_state() -> Dictionary:
	return {"warmed": warmed, "of": LOOKS.size(), "took_ms": took_ms, "again": rounds}


## Until nobody has touched anything for IDLE_MS and the card has done what
## it was asked: the next look is drawn in nobody's frame.
func _idle() -> void:
	while is_inside_tree():
		await get_tree().process_frame
		if Time.get_ticks_msec() - _touched_ms < IDLE_MS:
			continue
		await GpuFence.finished()
		if Time.get_ticks_msec() - _touched_ms >= IDLE_MS:
			return


## [param item] of [param look] drawn once, at no size where the camera looks.
func _warm(look: StringName, item: String) -> void:
	var mesh: Mesh = _a_mesh()
	var at: Vector3 = camera.focus if camera != null else Vector3.ZERO
	match look:
		&"ghost":
			builder.warm_ghost(mesh, at)
		&"marks":
			if marks_shown.call() and marks_warm.is_valid():
				marks_warm.call(builder, at)
		&"outline":
			# The three shaders of one outline, drawn together.
			if item == LOOKS[look][0]:
				outline.warm_look(mesh, at)
		&"pivot":
			pivot.warm(at)
		&"guide":
			if guide_warm.is_valid():
				guide_warm.call(mesh, at)
		&"carry":
			builder.carrying.warm(mesh, at)
		&"plastic", &"cut", &"see_through":
			if item.ends_with("outline_mask_cut.gdshader"):
				outline.warm_look(mesh, at, true)
			else:
				_batch(load(item) as Shader, mesh, at)
	await RenderingServer.frame_post_draw


## [param shader] drawn as the world draws a batch (BrickWorld._create_batch):
## a MultiMesh with a colour and a finish an instance, casting the sun's
## shadow, in the world's own node, for one frame.
func _batch(shader: Shader, mesh: Mesh, at: Vector3) -> void:
	if world == null or shader == null or mesh == null:
		return
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("linearise", BrickWorld._linearise_colors())
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = 1
	multimesh.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.001), at))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = multimesh
	drawn.material_override = material
	drawn.custom_aabb = AABB(at - Vector3.ONE, Vector3.ONE * 2.0)
	world.add_child(drawn)
	await RenderingServer.frame_post_draw
	drawn.queue_free()


## A part's surface to draw a look with: the first in the model whose part is
## here, or a triangle of no size when the model has none.
func _a_mesh() -> Mesh:
	if world != null and library != null:
		for brick: BrickWorld.Brick in world.bricks():
			if library.is_resident(brick.part_id):
				var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
				if part != null and not part.surfaces.is_empty():
					return part.surfaces[0]
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
