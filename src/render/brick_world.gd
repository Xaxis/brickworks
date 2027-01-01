## Draws a model: every brick in it, batched by the geometry it shares.
##
## A model is a list of bricks, and a brick is a part id, a colour and a
## transform. Drawing them one node each would put tens of thousands of
## [MeshInstance3D]s in the tree and spend the whole frame on culling and
## draw calls, so bricks are grouped instead: one [MultiMesh] per distinct
## (surface geometry, material class), with the colour carried per instance
## and so is the finish — chrome, glitter, rubber — in its custom data.
##
## The grouping key is the mesh hash rather than the part id, so the hundred
## part numbers that share one shape share one batch too.
##
## Rebuilds are deferred. Placing a brick marks its batch dirty and the
## rebuild happens once at the end of the frame, which is what keeps
## dropping a ten thousand piece model in from being quadratic.
class_name BrickWorld
extends Node3D

## Four variants cover every part: opaque or transparent, and culled or
## not. They differ only in render_mode, which a shader fixes at compile
## time; the shading itself is shared through plastic_body.gdshaderinc.
const SHADERS := {
	"opaque": preload("res://src/render/plastic.gdshader"),
	"opaque_two_sided": preload("res://src/render/plastic_two_sided.gdshader"),
	"trans": preload("res://src/render/plastic_trans.gdshader"),
	"trans_two_sided": preload("res://src/render/plastic_trans_two_sided.gdshader"),
}

## Each plastic shader's variant in the product look (plastic_body's
## PLASTIC_PRODUCT), for a world set [member product].
const PRODUCT_SHADERS := {
	preload("res://src/render/plastic.gdshader"): preload("res://src/render/plastic_product.gdshader"),
	preload("res://src/render/plastic_two_sided.gdshader"):
		preload("res://src/render/plastic_product_two_sided.gdshader"),
	preload("res://src/render/plastic_trans.gdshader"):
		preload("res://src/render/plastic_product_trans.gdshader"),
	preload("res://src/render/plastic_trans_two_sided.gdshader"):
		preload("res://src/render/plastic_product_trans_two_sided.gdshader"),
	preload("res://src/render/plastic_print.gdshader"):
		preload("res://src/render/plastic_product_print.gdshader"),
	preload("res://src/render/plastic_print_two_sided.gdshader"):
		preload("res://src/render/plastic_product_print_two_sided.gdshader"),
}
## What the product look's clear plastic lets through, drawn before its
## reflections: a transparent batch's second pass (plastic_product_glass).
const PRODUCT_GLASS := preload("res://src/render/plastic_product_glass.gdshader")

## How a surface is drawn. Transparent plastic needs a different blend mode
## and draw order, so it cannot share a batch with opaque plastic even when
## the geometry is identical.
enum MaterialClass { OPAQUE, TRANSPARENT }


## One placed brick.
class Brick extends RefCounted:
	var id: int                       ## stable handle, unique within the world
	var part_id: String:
		set(value):
			part_id = value
			if journal != null:
				journal[id] = true
	## In hand (Builder's: lifted by X, a figure, a selection carried), set by
	## BrickWorld alone: its place and colour change only through the hand,
	## which puts it down or back ([method BrickWorld.put_from_hand]), or after
	## the hand has let go of it ([method BrickWorld._hand_change]). A write
	## that goes round the hand is counted ([member BrickWorld.round_the_hand]).
	var in_hand: bool = false
	var color_code: int:
		set(value):
			if in_hand and value != color_code:
				BrickWorld._went_round_the_hand(id, "paint")
			color_code = value
			if journal != null:
				journal[id] = true
	var transform: Transform3D:
		set(value):
			if in_hand and value != transform:
				BrickWorld._went_round_the_hand(id, "move")
			transform = value
			if journal != null:
				journal[id] = true
	## Kept out of the picture without being removed, so step playback
	## can walk a finished model forwards and back without rebuilding it.
	## Not in the [member journal]: nothing written reads it, and the steps
	## bar's walk hides and shows every part (savereview8 F2).
	var hidden: bool = false
	## The part of the model it belongs to — an assembly a design named,
	## or a sub-model of the file it came from. Empty for most bricks.
	var group: String = "":
		set(value):
			if value != group:
				group = value
				BrickWorld._paths_moved()
				if journal != null:
					journal[id] = true
	## Which copy of which sub-model it was read from, for the booklet to
	## build as a sub-assembly: see LdrModel.Placement.unit.
	var unit: String = "":
		set(value):
			if value != unit:
				unit = value
				BrickWorld._paths_moved()
				if journal != null:
					journal[id] = true
	## The build step it goes on in, as the model's author set it, counted
	## from 0 within its own sub-model (its unit's, or the model's when it
	## is in none); -1 for a part nobody gave one, whose step is worked out
	## (Instructions.plan). A file's "0 STEP" lines were read and dropped,
	## so a Studio model opened and saved here lost its designer's steps.
	var step: int = -1:
		set(value):
			step = value
			if journal != null:
				journal[id] = true
	## The line of someone else's file it was read from, and the copies
	## round it there (LdrModel.Placement.origin): kept through a move, a
	## turn, a new colour, a step edit and any change to the tree of
	## sub-models, so a save writes it back on its own line (SourceFile).
	## "" for a part put down here, copied or pasted.
	var origin: String = "":
		set(value):
			origin = value
			if journal != null:
				journal[id] = true
	## Who laid it, one of ModelStore.MADE_WAYS past a person's hand:
	## "assistant" (the panel's designer, a Claude session's call) or
	## "brickify"; "" for a part laid by hand, read from a file, or brought by
	## anyone else. Set as it is laid ([method BrickWorld.add_brick], [method
	## BrickWorld.set_maker]) and given back with it by the history step that
	## puts it back (Builder's "add" entries carry it). Never written to a
	## file: the file says the strongest, once (ModelStore.made_with).
	var maker: String = ""
	## A brick of a world's own (BrickWorld._place): that world's
	## [member BrickWorld._changed], where each write of a field a file is
	## written from puts this brick's number, so a snapshot taken over frames
	## is brought up to its moment by copying again only those
	## ([method BrickWorld.snapshot_paced]). Null on a copy, which no one edits.
	var journal: Variant = null

	func _init(brick_id: int, part: String, color: int, at: Transform3D) -> void:
		id = brick_id
		part_id = part
		color_code = color
		transform = at


## What one maker changed in the model with no step of its own, part by part,
## while a run or a call of theirs is open (ClaudeStep.mark): each part it put
## down, took off, moved or painted, by number, as it stood before the first
## of those changes. Noted here, at the one door every change to the model
## goes through, and only as the maker the code making the change names
## (Builder.by): never anything else that changed while it was open. Measured
## instead as the model's difference over the time a call worked, a chat's
## review_model took 916 parts the person's own panel design laid meanwhile
## into its steps, and the chat's undo took them (savereview5 F1).
class Ledger extends RefCounted:
	## Whose changes it holds (Builder.BY): "" the person's.
	var by: String = ""
	## The model's scenery (ModelStore.scenery): a floor's plate is no part.
	var scenery: Dictionary = {}
	## Part number -> [part, colour, transform, group, unit, step, maker] as it
	## stood before its first change here, or null for one put down here.
	var was: Dictionary = {}
	## The world was cleared since it opened ([method BrickWorld.clear]): what
	## it held went with that model, and it holds what was changed since.
	var begun_again: bool = false
	## History steps that take back what the maker changed that is no part's
	## own (a copy's step, [member BrickWorld.unit_steps]), as its code noted
	## them ([method BrickWorld.note_undo]): taken back with its parts.
	var also: Array = []

	## The parts put down here that still stand in [param world], in the order
	## they were laid: a piece's own parts (FeaturePass.lay), never one laid by
	## someone else while it went down.
	func laid(world: BrickWorld) -> Array[int]:
		var out: Array[int] = []
		for brick_id: int in was:
			if was[brick_id] == null and world.get_brick(brick_id) != null:
				out.append(brick_id)
		return out


## A MultiMesh and the bricks currently drawn by it.
class Batch extends RefCounted:
	var instance: MultiMeshInstance3D
	var multimesh: MultiMesh
	var brick_ids: PackedInt64Array = PackedInt64Array()
	var dirty: bool = false
	## Drawn from both sides (a surface whose winding LDraw does not
	## certify); the rest are culled to their outside.
	var two_sided: bool = false
	## Triangles in one instance, read once when the batch is made.
	var triangles: int = 0
	## While the build animation plays (see [method begin_reveal]): how
	## many of [member brick_ids] were shown from the start, and the
	## places in the build order of the rest, which follow them in order.
	var shown: int = 0
	var ranks: PackedInt64Array = PackedInt64Array()
	var revealed: int = 0
	## ...and what it was written with, slot by slot in the MultiMesh's own
	## layout (STRIDE floats: the transform's three rows, the colour, the
	## custom data), and the colour code its surface keeps: so one brick's
	## colour is changed by handing the batch this again, whole
	## ([method set_faded_in_order]), with nothing read back.
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var surface_color: int = Lbm.COLOR_INHERIT
	## While x-ray is on (see [method set_xray]): the batch's ghosted
	## bricks, drawn by a MultiMesh of their own under the batch's.
	var xray: MultiMeshInstance3D = null
	## While a cut is on (see [method set_cut]): the batch's bricks the plane
	## goes through, drawn by a MultiMesh of their own with the shader that
	## cuts, and that shader's material.
	var through: MultiMeshInstance3D = null
	## While a cut is on: how far each brick written into the batch's own
	## MultiMesh reaches along the cut's normal, in the order written, which
	## is nearest first. The bricks wholly on the near side are then the
	## first so many, and moving the plane is a count changed. Under a box,
	## a sphere or a cylinder (set_cut_shape), each brick's side of it
	## instead, -1 outside, 0 across, 1 inside, in that order.
	var reaches: PackedFloat32Array = PackedFloat32Array()
	## ...and how near each comes, the brick in each slot, the most any of
	## them spans along the normal, and the slots now drawn cut.
	var nears: PackedFloat32Array = PackedFloat32Array()
	var order: PackedInt64Array = PackedInt64Array()
	var extent: float = 0.0
	var cut_slots: PackedInt32Array = PackedInt32Array()
	## While a cut leaves ghosts: the same MultiMesh again, drawn faintly
	## past the plane.
	var beyond: MultiMeshInstance3D = null
	## While a box, a sphere or a cylinder cuts: the batch's bricks it goes
	## into, whole, casting their shadows and drawn no other way, so the
	## light on what is outside the cut is the whole model's.
	var shade: MultiMeshInstance3D = null
	## The part it draws a surface of, and which: drawn with its studs or
	## without (View › Edges and studs, [member BrickWorld.studs_shown]).
	var part: Lbm.PartMesh = null
	var surface_index: int = 0


var library: PartLibrary

var _bricks: Dictionary = {}         ## int id -> Brick, in the order placed
var _batches: Dictionary = {}        ## String key -> Batch
var _brick_batches: Dictionary = {}  ## int id -> PackedStringArray of keys
var _dirty: Dictionary = {}          ## String key -> true
var _next_id: int = 1
## A brick was put back under a number older than the newest, so it stands
## last in _bricks rather than where it was: put back in order before the
## bricks are next read ([method _in_order]).
var _out_of_order: bool = false
var _rebuild_queued: bool = false
var _materials: Dictionary = {}      ## int MaterialClass -> ShaderMaterial
## Drawn as a product shot (StudioRender's Product look): every batch made
## from here on in the PRODUCT_SHADERS. Only a render's copy of the model
## sets it, before its first brick; the window's never does.
var product: bool = false


## Emitted after a deferred rebuild settles, with the current totals.
signal rebuilt(brick_count: int, batch_count: int, triangle_count: int)
## Emitted when the build animation's reveal ends for any reason: played
## out, stopped, or overtaken by a change to the model.
signal reveal_ended
## Emitted once everything is taken off ([method clear]): another model is
## on the baseplate from here on ([method generation]). A save of the one
## before stops its work on hearing it (ModelStore.to_text_paced): its
## steps were read from bricks no longer here.
signal cleared
## Emitted as [method clear] begins, before anything is taken off: work that
## reads the model on a worker (a section let go, being checked) is stopped
## and dropped here first (GrabDrag), never left reading a model being emptied.
signal clearing

## Goes up by one with every change to what the model is: a brick added,
## removed, moved or recoloured, or the world cleared. Not with what is
## drawn — the build animation and the steps bar hide and show bricks
## without changing the model. Whatever is worked out from the model and
## not from the picture (whether it stands, a copy to photograph) is
## worked out again only when this has moved.
var revision: int = 0
## [member revision] less the hand's: up with every change to what the model
## is, and not with a part taken into the hand or put back where it stood
## ([method _looked_changed]), which changes no part, its place or its
## colour. Read by what is worked out from the parts alone (the piece count,
## the model's size, the tree's index): worked out again after each lift and
## each putting back, they were most of either frame on Orthanc (liftframe).
var model_revision: int = 0
## [member model_revision] less the paints: up with a part added, taken off or
## moved, the model turned or cleared, and not with a part painted, which
## changes no part's shape, place or path. Read by what is worked out from
## the parts' shapes and places alone: the piece count (a hose's real part
## reads where its rings lie, never their colour) and the model's size and
## weight. A paint counted them again, 31 to 44 ms of main's handler and 25
## to 37 ms of Properties' in the frame of a paint on Orthanc (liftframe2).
var shape_revision: int = 0
## [member shape_revision] less the moves: up with a part added or taken off,
## or the world cleared, which change which parts the model holds and their
## order; not with a part moved, turned with the model or painted, which
## keeps the same part. Read by Assemblies' index and paths, which hold each
## sub-assembly's parts and read only their paths (with [member
## paths_written]): made again after a paint or a move, its walk and index
## of Orthanc's 10,101 parts were most of the frame that picked a part next.
var parts_revision: int = 0
## Goes up with every change made past the history, and every change marked
## (ModelStore.touch): a Together peer's, a session's tool, a floor or its
## plates made part of the model or the floor again, a restore, whatever
## [member revision] does not count (a light, a view, a name). With the
## history's newest step and [member revision], the moment an unedited save
## writes the file it was opened from at (ModelStore._moment).
var outside: int = 0
## Goes up with every brick's group or unit changed, in any world: what an
## assembly holds can change with no other change to the model (a part put
## in a sub-assembly), so what is worked out from the tree (Assemblies'
## index) is worked out again when this or [member model_revision] moved.
static var paths_written: int = 0


## [member paths_written] moved by a brick's group or unit, on the main thread
## alone: a worker's bricks are copies ([method ModelStore._source_asked] of a
## snapshot), and a worker writing the count raced the main thread's.
static func _paths_moved() -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		paths_written += 1

## The document this world is the parts of (ModelDocument's own, set as it
## holds it): its parts are then added, taken off, moved, painted, turned or
## cleared only inside that document's edit ([method ModelDocument.edit]),
## and a change made with none open trips the wire (ModelDocument
## .trip_outside), and is made all the same. Null for every other world (a
## copy, a stage, a picture's), which anything may change.
var document: ModelDocument = null
## How deep the edits of [member document] open now are (ModelDocument.edit).
var editing: int = 0
## Up with every step a part, a copy or a part not shown is put in by a step
## edit (AuthorSteps' one door, _put): with [member model_revision], what tells
## ModelDocument.edit that an edit changed the model.
var steps_revision: int = 0

## Whether to keep [member history]. A world that is a copy made to be
## photographed (ModelShot's) has no history worth keeping: it was cleared
## and filled again for every picture, 4,000 events a time on a set-sized
## model, kept to the cap.
var keeps_history: bool = true
## Goes up with every change to parts that [member history] holds no event
## of: the whole model turned ([method rotate_model]) moves every part with
## no event a part. What reads the history for the parts changed since a
## moment (Assistant._since_read) reads every part again when this moved.
var unrecorded: int = 0


## Whether the shader should linearise the instance colour itself.
##
## Forward+ renders in linear space and converts on output, so an sRGB
## palette value has to be linearised going in. The Compatibility
## renderer — which is what the web build gets, since Forward+ needs
## WebGPU — lights in sRGB space and writes the result out as it is:
## measured, a shader that writes linear 0.214 shows as #363636 there
## and as #7F7F7F under Forward+. Linearising for it would render every
## part as a darker, duller version of itself.
static func _linearise_colors() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


## [param colour] as the plastic shader's tint_override or finish_override
## takes it: four numbers, not a Color. Handed a Color, Forward+ took it from
## sRGB to linear on its way into the uniform, and the shader (linearise)
## took it again: a part drawn alone (the parts' pictures, the element
## dialog, the print designer) came out as its colour converted twice, Dark
## Bluish Grey's top 51 on the desktop against 143 on the web, its colour
## lit by a white ambient at 1 its linear value (32 of LDraw's 100), where
## the web's was 100 (reds6, src/dev/thumb_light_probe.gd). A Vector4 goes
## in as it is on both renderers.
static func shader_colour(colour: Color) -> Vector4:
	return Vector4(colour.r, colour.g, colour.b, colour.a)


## How strong a light should be under this renderer, given its strength
## under Forward+.
##
## Compatibility lights in sRGB space, so the same energy reads much
## brighter there: light multiplies the sRGB value itself rather than the
## linear one, and twice the light is twice the value where under
## Forward+ it is a fifth of the way to white. With the same lights as
## Forward+, dark bluish grey came out as light bluish grey and light
## bluish grey as white, which is how every grey looked on the web.
##
## And a light that casts shadows is drawn there as a pass of its own,
## which comes out several times stronger again: with the sun's shadow
## off, the lit greys dropped from L 0.74 to 0.57 at the same energy, and
## a sun at a ninth of its energy added what the whole of it adds under
## Forward+. Both factors were measured with src/dev/true_colour_probe.gd
## against what Forward+ draws: dark and light bluish grey's lit tops at
## L 0.59 and 0.78 here against 0.61 and 0.80 there, red #D32A31 against
## #DA242C, blue #3873BE against #3C78C3.
static func light_energy(forward_plus: float, casts_shadows: bool = false) -> float:
	if _linearise_colors():
		return forward_plus
	return forward_plus * (0.11 if casts_shadows else 0.6)


## A light's specular, set for Forward+, for whichever renderer is
## drawing. The energy above is cut to calibrate the diffuse, and the
## glint goes with it: at the specular that keeps a dark slope from going
## white under Forward+, transparent plastic on the web lost the glint
## that tells it from transparent rubber. Measured with
## src/dev/finish_probe.gd and src/dev/highlight_probe.gd on both: at
## one times, trans rubber stopped differing; at four, slopes went pale
## here too; at two, both hold.
static func light_specular(forward_plus: float) -> float:
	if _linearise_colors():
		return forward_plus
	return forward_plus * 2.0


## Materials are shared, not per batch: four of them cover everything, and
## sharing them lets Godot group the draws.
func _material(material_class: int, two_sided: bool) -> ShaderMaterial:
	var key: int = material_class * 2 + (1 if two_sided else 0)
	var existing: ShaderMaterial = _materials.get(key)
	if existing != null:
		return existing

	var name: String = "trans" if material_class == MaterialClass.TRANSPARENT else "opaque"
	if two_sided:
		name += "_two_sided"

	var material := ShaderMaterial.new()
	material.shader = SHADERS[name]
	material.set_shader_parameter("linearise", _linearise_colors())
	if material_class == MaterialClass.TRANSPARENT:
		# Transparent parts draw after every opaque one, whatever order the
		# batches were created in.
		material.render_priority = 1
	_materials[key] = material
	return material


## Every change to what is in the world, in order: the design history the
## timeline replays, "edits and removals included" — the owner asked for
## the build order and the order it was really made, both. Each event is
## {op: add|remove|move|paint|clear, key, ...}; a key is the brick's number
## and the generation it was placed in, because clear() starts the numbers
## again and the history must not mistake a new brick for an old one.
var history: Array = []
## The step each copy of a sub-assembly goes on in, within the sub-model
## that places it, as the author set it: unit path ("House#1/Window#3") ->
## step. Kept here and not on the bricks, so it outlives taking a copy's
## parts off and putting them back. See [member Brick.step].
var unit_steps: Dictionary = {}
## Whether the steps the parts have ([member Brick.step], [member unit_steps])
## are the ones the app worked out and saved in its own file, read back
## (LdrModel.steps_are_saved): the model's steps, kept as they are, and still
## no one's. A save writes them with no AUTHORED_STEPS line, so the file says
## no more than it did; a part put down goes in the step of what it rests on,
## and one moved where its step would leave it in the air, after that
## (AuthorSteps.follow_saved); a step edit by the person makes them theirs
## (AuthorSteps.ensure). Set by an open, changed only by the history's steps.
var steps_own: bool = false
## The parts of the model that are not here and that a save writes back in
## their steps (ModelStore: those on their way, and those the catalogue has
## not got), LdrModel.Placement each, as a Callable gives them; unset for
## none. A step edit numbers their steps with the rest (AuthorSteps.items_in),
## so each stays in its own step, and the step's look with it. Up to
## 2026-11-11 only the parts here were numbered again: after a merge, a move
## or a step taken out such a part was written in another step, and its
## step's zoom and name were lost (pkreview3).
var held: Callable = Callable()
## The names the model's file holds that nothing here shows (ModelStore
## .names_held): its sections kept as the file has them, the parts it
## carries and what they are drawn from, their pictures. Read by every place
## that decides whether a name is taken (Assemblies.names_taken). Unset for
## none.
var names_held: Callable = Callable()
## Each copy of a sub-model of someone else's file by its path now -> its
## place in the file (LdrModel.unit_chains): carried wherever a change to
## the tree takes the path (Builder.regroup), so a save knows which copy
## a renamed, ungrouped or moved one was (SourceFile).
var unit_chains: Dictionary = {}
## The origins of bricks taken off, by id: one put back under its number
## (Builder's undo) is the line it was again.
var _gone_origins: Dictionary = {}
## How the booklet shows each step, as its designer set it (BookletLooks):
## "<sub-model>|<step>" -> {turn, zoom, size, page, parts}, and the
## sub-models' and the booklet's own. Changed only by the history's steps.
var step_looks: Dictionary = {}
## The lines each sub-model keeps that are not its parts and that a whole
## write would not make again: its own lights and views (SceneLights,
## SavedViews), as its file has them, by its definition (Assemblies
## .definition) -> PackedStringArray. Read at the open (LdrModel
## .section_lines), written in its section wherever it is (LdrModel
## .write_tree). By its definition, not a copy's path: a rename, a Make round
## it or the sub-model it is in taken apart moves the path, and the lines kept
## by it were lost (lreview3). A rename and a copy made one of its own carry
## them (Assemblies.lines_renamed); the step that leaves a sub-model no copy
## takes them (Assemblies.lines_follow, Assemblies.ungroup), so no gone
## sub-model's are kept for whatever next takes its name. Changed only by the
## history's steps, a whole table each (Assemblies.set_lines).
var section_lines: Dictionary = {}
## Where the frame those lines are in stands for each copy of a sub-model
## with lines, by the copy's path, in the window's coordinates (a mirrored
## copy's reflecting): a definition's lines are in its own frame, and each
## copy places it. Set at the open from the file's references, every copy's
## (Assemblies.frames_read), and from then carried with the copy by each
## change through the transform the change applies: a move, a turn, a tip, a
## drag (Assemblies.frames_moved), a mirror, a paste, a rename or a Make (by
## its path: Builder._carry), a take-apart, a delete, and Undo and Redo of
## each, in the same step (Assemblies.set_lines). Never found again from the
## parts. Up to 2026-11-11 the lines were written as read, so a light stayed
## where its copy had been (lp2check M, P, P_moved; lpcheck s7); then a few
## of the first copy's parts were kept and matched where they stood, and no
## match saw a mirrored copy, a copy deleted, or a turn of one whose parts
## look the same turned (pccheck FW, FX, FY).
var section_frames: Dictionary = {}
## Where each part not on the baseplate that the file has is in the tree:
## those on their way and those the catalogue lacks (ModelStore.awaited,
## _absent), by the path the file had them in -> the path every change since
## gave it (Builder._carry), so a rename or a Make round their copy takes them
## too. Up to 2026-11-11 they kept the path they were read in, and landed in,
## or were written in, a second sub-model under the old name. Changed only by
## the history's steps.
var held_paths: Dictionary = {}
## Those of them that have landed since (ModelStore.place_awaited): brick id
## -> the path the file had it in, so the undo of a change made before it
## landed takes it back with the rest (Builder._apply's "heldpaths").
var held_landed: Dictionary = {}
## The name each sub-model's section had in the file the model was opened
## from, by its definition, and the model's own by "" (LdrModel.file_names):
## a whole write writes each under it again (LdrModel.write_tree), as LDCad
## and Studio keep a file's names. Named again from its title at every save,
## "0 FILE hssub.ldr" titled "hssub.ldr" went out as "hssub.ldr.ldr", and the
## next open lost it (hscheck). A definition renamed is not in it, and is
## named from its new name.
var section_files: Dictionary = {}
## The lines of the file the model was opened from that it does not read
## (comments, other programs' lines, TEXMAP blocks), each by the line it was
## beside (LdrModel.kept_lines): a whole write writes each there again
## (LdrModel.write_tree), wherever its part now is. By the file's lines, which
## no edit changes (Brick.origin), so set once at the open and never changed.
var kept_lines: Dictionary = {}
## The model's own named movements (Motions: "Open the doors"), read from
## its file and written into it. Changed only by the history's steps.
var motions: Motions = null
## The program for its motors (HubProgram), as written: what Simulate plays,
## read from its file and written into it; "" for none. Changed only by the
## history's steps (Builder's "program").
var program: String = ""
## The cut-away kept with the model, as its file says it (CutShape.read):
## SeeInside sets it as the person cuts and the model's file carries it
## (ModelStore); none for a model with none, and none again when the model
## is cleared.
var cut_kept: Dictionary = {}
## The views kept with the model (SavedViews), in the window's coordinates:
## View › Viewpoint › Save this view… adds them and the model's file carries
## them (ModelStore); none for a model with none, and none again when the
## model is cleared.
var saved_views: Array = []
## The lights placed in the model (SceneLights), in the window's coordinates:
## Render's Lights in the model adds them, a sub-model taken apart into the
## model gives it its own (Assemblies.ungroup, a step of the history), and
## the model's file carries them (ModelStore); none for a model with none,
## and none again when the model is cleared.
var scene_lights: Array = []
## The sections broken out of the model to be worked on (Sections.break_out):
## a sub-assembly's path -> {"offset": Vector3, how far it was moved, LDU;
## "home": brick id -> the Transform3D it stood at}. Changed only by the
## history's steps, so undo and redo carry it; and a file is written with
## each put back where it was ([method home_of]), so a save never keeps a
## section where it was pulled out to.
var broken_out: Dictionary = {}
## What [method out_parts] and [method out_offsets] found, and for which
## paths and sections ([method _out_current]).
var _out_kept: Array = []
var _generation: int = 0
## Enough for a long session's designs; past it the oldest go.
const HISTORY_MOST := 60000
## Bricks that are drawn and are not in the model: the timeline's history
## putting back what was taken out. Left out of bricks(), brick_count(),
## get_brick() and the bounds, so nothing that reads the model — a save,
## the autosave, the assistant over the connector, a pick — can take one
## for a brick. They were plain bricks at first, and a save made while the
## history was open would have written every one of them into the file.
var _ghosts: Dictionary = {}  ## int id -> true

## Parts in hand to be moved (Builder's hand: a figure lifted by X, a
## selection carried), id -> true: still the model's, where they stood, in
## their steps, sub-models and file lines, so every writer, read tool and the
## timeline has them there; drawn nowhere until put down or put back
## (handkeep). Taken off the model instead, a figure or a selection in hand
## was in no file: the autosave, Ctrl+S and closing the window wrote the
## model without it, and a crash or a discarded tab lost it for good
## (figreview2 F3).
var _in_hand: Dictionary = {}
## Told before anything but the hand moves, recolours or takes off a part in
## hand, (id, "move" | "paint" | "remove"): the hand puts what it holds back
## first (Builder._hand_touched), so the change is made to the part where it
## stands. Unset, the part alone is drawn again where it stands.
var hand_touched: Callable = Callable()
## How many writes moved or painted a part in hand without the hand letting go
## of it first (Brick's setters): none, or what Escape or Undo puts back is not
## what the model holds. The Shift+E turn did, and the figure in hand was put
## back where it stood before the turn (figreview3 F2). Read by the probes;
## each one is said as an error, with the part.
static var round_the_hand: int = 0


static func _went_round_the_hand(brick_id: int, kind: String) -> void:
	round_the_hand += 1
	push_error("brick %d in hand: a %s went round the hand (BrickWorld._hand_change)" % [brick_id, kind])


## Take [param brick_id] into hand: drawn nowhere, and still the model's.
func take_in_hand(brick_id: int) -> bool:
	if not _bricks.has(brick_id) or _ghosts.has(brick_id) or _in_hand.has(brick_id):
		return false
	_bricks[brick_id].in_hand = true
	_touching_brick(brick_id)
	for key: String in _brick_batches.get(brick_id, NO_KEYS):
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		var at: int = batch.brick_ids.find(brick_id)
		if at >= 0:
			batch.brick_ids.remove_at(at)
		_mark_dirty(key)
	_brick_batches.erase(brick_id)
	_spans.erase(brick_id)
	_drawn.erase(brick_id)
	_in_hand[brick_id] = true
	_looked_changed()
	return true


## Put [param brick_id] down out of hand at [param to] (where it stood, for
## one put back), drawn again: a move of the model's part, noted as one when
## it went somewhere else.
func put_from_hand(brick_id: int, to: Transform3D) -> bool:
	if not _in_hand.has(brick_id):
		return false
	if editing == 0 and document != null and _bricks[brick_id].transform != to:
		ModelDocument.trip_outside(self, "a move out of hand", brick_id)
	# Shown a step at a time, the order was ranked with it in no batch, and it
	# came back hidden at every step until the timeline was put away
	# (figreview3 F4): the reveal ends, and the timeline shows its step again
	# with the part in its batch (StepsBar._on_reveal_ended).
	if not _reveal_order.is_empty():
		_stop_reveal()
	if not (_ledgers.is_empty() and _at_work.is_empty()) and _bricks[brick_id].transform != to:
		_ledger_note(brick_id)
	_in_hand.erase(brick_id)
	var brick: Brick = _bricks[brick_id]
	brick.in_hand = false
	var moved: bool = brick.transform != to
	brick.transform = to
	_draw_again(brick)
	if moved:
		_note({"op": "move", "id": brick_id, "at": to})
	else:
		_looked_changed()
	return true


func in_hand(brick_id: int) -> bool:
	return _in_hand.has(brick_id)


## The parts in hand, id -> true.
func hand() -> Dictionary:
	return _in_hand


## A part in hand about to be changed by something other than the hand:
## [member hand_touched] puts it back first.
func _hand_change(brick_id: int, kind: String) -> void:
	if not _in_hand.has(brick_id):
		return
	if hand_touched.is_valid():
		hand_touched.call(brick_id, kind)
	if _in_hand.erase(brick_id):
		_bricks[brick_id].in_hand = false
		_draw_again(_bricks[brick_id])


## [param brick] into the batches for its part and colour, as a recolour puts
## it (its slot written at the frame's end).
func _draw_again(brick: Brick) -> void:
	var part: Lbm.PartMesh = library.mesh_for(brick.part_id) if library != null else null
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id) if library != null else null
	if part == null or info == null:
		return
	var keys := PackedStringArray()
	for surface_index: int in part.surface_count():
		var key: String = _batch_key(info.mesh_hash, surface_index, part, brick.color_code)
		var batch: Batch = _batches.get(key)
		if batch == null:
			batch = _create_batch(key, part, surface_index, brick.color_code, info)
			_batches[key] = batch
		_touching(batch)
		batch.brick_ids.append(brick.id)
		keys.append(key)
		_mark_dirty(key)
	_brick_batches[brick.id] = keys


## What is drawn changed, and nothing in the model: looked at again, as an
## edit is ([method _note]), and kept out of the history watchers read.
func _looked_changed() -> void:
	revision += 1
	if is_inside_tree():
		Wake.all("world")


func _note(event: Dictionary) -> void:
	_note_quietly(event)
	# Whatever shows the model looks at it again (Wake): an edit by the
	# connector or a Together peer comes with no input of this window's.
	if is_inside_tree():
		Wake.all("world")


## [method _note] but the waking, which a change of many parts does once
## (add_bricks, remove_bricks): Wake.all wakes once a frame however often.
func _note_quietly(event: Dictionary) -> void:
	revision += 1
	model_revision += 1
	var op: String = str(event.get("op", ""))
	if op != "paint":
		shape_revision += 1
		if op != "move":
			parts_revision += 1
	if not keeps_history:
		return
	if event.has("id"):
		event["key"] = key_of(int(event["id"]))
	history.append(event)
	if history.size() > HISTORY_MOST:
		history = history.slice(history.size() - HISTORY_MOST * 9 / 10)


## [member held]'s parts now: none when it is unset.
func held_parts() -> Array:
	return held.call() if held.is_valid() else []


## The path in the tree of [param placement], one of [member held]'s parts:
## where every change since the open took the copy the file had it in
## ([member held_paths]). Read through this by everything that places one,
## as the placement itself is the one a step edit numbers (AuthorSteps
## .held_name), so it keeps the path it was read in.
func held_path(placement: LdrModel.Placement) -> String:
	var open: String = held_key(placement)
	return str(held_paths.get(open, Assemblies.path_from(placement.group, placement.unit)))


## What [member held_paths] keeps [param placement] by: the path the file had
## it in, or for one a paste put down, a name of its own (Placement.held_key):
## a copy pasted under a name a copy the file had went by before a rename
## would otherwise be taken for that one.
static func held_key(placement: LdrModel.Placement) -> String:
	if not placement.held_key.is_empty():
		return placement.held_key
	return Assemblies.path_from(placement.group, placement.unit)


## [member names_held]'s names now: none when it is unset.
func names_held_now() -> Array:
	return names_held.call() if names_held.is_valid() else []


## How many times the world has been cleared: what was placed in one
## generation is never put down in the next.
func generation() -> int:
	return _generation


## How far apart a window's documents number their worlds ([method number_from]).
const NUMBERED_APART := 1000000000


## Numbered from [param base], a world made for another of the window's
## documents (Main._make_document): its generations and revisions never those
## of any other document's world, so a panel's note of "the model it last
## drew" ([method generation], the revisions), carried to another document as
## the window shows it, is never taken for that one's. Before anything is put
## in it.
func number_from(base: int) -> void:
	_generation = base
	revision = base
	model_revision = base
	shape_revision = base
	parts_revision = base
	steps_revision = base


## A brick's number as the history names it: with its generation.
func key_of(brick_id: int) -> String:
	return "%d:%d" % [_generation, brick_id]


## The ledgers open now ([class Ledger]): as a rule none, and then a change
## costs nothing more than it did.
var _ledgers: Array[Ledger] = []


## A ledger of what [param by] changes from now with no step of its own,
## until [method close_ledger] (ClaudeStep.mark).
func open_ledger(by: String, scenery: Dictionary) -> Ledger:
	var ledger := Ledger.new()
	ledger.by = by
	ledger.scenery = scenery
	_ledgers.append(ledger)
	return ledger


func close_ledger(ledger: Ledger) -> void:
	_ledgers.erase(ledger)


func ledger_open(ledger: Ledger) -> bool:
	return ledger != null and _ledgers.has(ledger)


## The makers whose run or call is at work now (an assistant's run, a
## session's call that keeps a step), each by how many: [method at_work].
var _at_work: Dictionary = {}
## Changes named as a maker at work with no ledger of theirs open: each in no
## step, so no undo takes it back. Counted for the probes, which fail on any.
var in_no_step: int = 0
## Said out loud (push_error): off only for the probe that makes one on
## purpose to see it counted.
var say_in_no_step: bool = true
var _said_in_no_step: Dictionary = {}


## A run or a call whose code names its changes as [param by]'s at work
## ([param working]) or done. It names them so from the ledger its mark opened,
## the one source of whose it is, so a ledger of theirs is open all the while;
## a change named as theirs with none is in no step ([method _ledger_note]).
## An Assistant run read its maker after a wait, got "" with the ledger its
## chat's, and laid a whole design in no step (savereview6 F1).
func at_work(by: String, working: bool) -> void:
	var count: int = int(_at_work.get(by, 0)) + (1 if working else -1)
	if count > 0:
		_at_work[by] = count
	else:
		_at_work.erase(by)
	_said_in_no_step.erase(by)


## History [param steps] that take back a change of the model that is no
## part's own (a copy's step, [member unit_steps]), noted in each open ledger
## of the maker the code making it names, as a part's change is: its Undo then
## takes it back with that maker's parts (ClaudeStep.steps_of). Kept by no one,
## a design's copy put down whole kept its step after an Undo took the copy
## off (dfrev L1).
func note_undo(steps: Array) -> void:
	if not Builder.naming() or steps.is_empty():
		return
	for ledger: Ledger in _ledgers:
		if ledger.by == Builder.acting:
			ledger.also.append_array(steps)


## [param brick_id] about to change, or [param laid] just now: noted as it
## stands in each open ledger of the maker the code changing it names
## (Builder.naming), the first time only. Code that names no maker changes
## the model as nobody's run: the person by hand, keeping their steps as they
## go, a model opened, a part of it whose shape came late. Named as a maker
## whose run is at work with no ledger of theirs open, it is in no step: said
## and counted ([member in_no_step]).
func _ledger_note(brick_id: int, laid: bool = false) -> void:
	if not Builder.naming():
		return
	var who: String = Builder.acting
	var theirs: bool = false
	for ledger: Ledger in _ledgers:
		if ledger.by != who:
			continue
		theirs = true
		if ledger.was.has(brick_id) or ledger.scenery.has(brick_id):
			continue
		if laid:
			ledger.was[brick_id] = null
			continue
		var brick: Brick = _bricks[brick_id]
		ledger.was[brick_id] = [brick.part_id, brick.color_code, brick.transform, brick.group,
			brick.unit, brick.step, brick.maker]
	if not theirs and _at_work.has(who):
		in_no_step += 1
		if say_in_no_step and not _said_in_no_step.has(who):
			_said_in_no_step[who] = true
			push_error(("IN NO STEP: part %d changed as %s's while their run or call is at work "
				+ "with no ledger of theirs open (BrickWorld.at_work): no undo takes it back")
				% [brick_id, "\"%s\"" % who if not who.is_empty() else "the person"])


## Place a brick. Returns its id, or 0 if the part has no geometry.
##
## [param as_id] puts a brick taken off back under the number it had
## (Builder's undo and redo), when that number is free: numbers are never
## handed out twice in a world, so it is unless the brick is back already.
## Back under a new one, every holder of the old went stale: a session's
## next edit by the number it was told found no brick, and a reject of the
## surface pass's pieces said they were off while they stood.
##
## [param maker] who lays it ([member Brick.maker]): null for whoever the code
## running now names (Builder.maker_now: a session's call is Claude's), a
## String to say it (the panel's designer, an undo giving a part back, a
## file's parts).
func add_brick(part_id: String, color_code: int, at: Transform3D, as_id: int = 0,
		maker: Variant = null) -> int:
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "an add", 0)
	var brick_id: int = _place(part_id, color_code, at, as_id)
	if brick_id != 0:
		set_maker(brick_id, Builder.maker_now() if maker == null else str(maker))
		if not (_ledgers.is_empty() and _at_work.is_empty()):
			_ledger_note(brick_id, true)
		_note({"op": "add", "id": brick_id, "part": _bricks[brick_id].part_id,
			"colour": color_code, "at": _bricks[brick_id].transform})
	return brick_id


## Draw a brick that is not in the model, and is not a change to it: see
## _ghosts. Returns its id, or 0 if the part has no geometry.
func add_ghost(part_id: String, color_code: int, at: Transform3D) -> int:
	var brick_id: int = _place(part_id, color_code, at)
	if brick_id != 0:
		_ghosts[brick_id] = true
	return brick_id


## Stop drawing every ghost.
func clear_ghosts() -> void:
	for brick_id: int in _ghosts:
		_unplace(brick_id)
	_ghosts.clear()


func _place(part_id: String, color_code: int, at: Transform3D, as_id: int = 0) -> int:
	if library == null:
		push_error("brick world: no part library set")
		return 0
	# Whatever the number means today.
	#
	# Here rather than at each caller, because every placement comes
	# through this door — a design, an import, a hand-placed brick, an
	# undo. A retired number renders correctly, since its stub is a
	# reference to the part that replaced it, so the model looks right
	# and is wrong underneath: the parts list offers "~Moved to 3023b"
	# where a name should be, and so does the booklet.
	#
	# And the new part goes where the stub puts it, which for 68 stubs is
	# turned or shifted (PartLibrary.moved_by), and is drawn as itself. Put
	# where the stub stood, a file's 3139 tyres were 3139b turned across
	# their own axles: drawn right, by the stub's geometry, and checked,
	# read back and saved a quarter turn wrong.
	var real: String = library.resolve(part_id)
	var by: Transform3D = library.moved_by(part_id)
	var drawn_as: String = real
	var part: Lbm.PartMesh = library.mesh_for(real)
	if part == null and real != part_id and by == Transform3D.IDENTITY:
		# The stub's geometry is the new part's, where it is to hand first.
		drawn_as = part_id
		part = library.mesh_for(part_id)
	if part == null:
		return 0
	var number: int = as_id if as_id > 0 and as_id < _next_id and not _bricks.has(as_id) \
		else _next_id
	var brick := Brick.new(number, real, color_code, at * by)
	if number == _next_id:
		_next_id += 1
	else:
		_out_of_order = true
		brick.origin = _gone_origins.get(number, "")
	_bricks[brick.id] = brick
	brick.journal = _changed
	_changed[brick.id] = true

	var keys := PackedStringArray()
	var info: PartLibrary.PartInfo = library.parts[drawn_as]
	for surface_index: int in part.surface_count():
		var key: String = _batch_key(info.mesh_hash, surface_index, part, color_code)
		var batch: Batch = _batches.get(key)
		if batch == null:
			batch = _create_batch(key, part, surface_index, color_code, info)
			_batches[key] = batch
		_touching(batch)
		batch.brick_ids.append(brick.id)
		keys.append(key)
		_mark_dirty(key)

	_brick_batches[brick.id] = keys
	return brick.id


func remove_brick(brick_id: int) -> bool:
	if not _bricks.has(brick_id) or _ghosts.has(brick_id):
		return false
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "a removal", brick_id)
	if not (_ledgers.is_empty() and _at_work.is_empty()):
		_ledger_note(brick_id)
	_hand_change(brick_id, "remove")
	_unplace(brick_id)
	_note({"op": "remove", "id": brick_id})
	return true


## Bricks put down together, each as [method add_brick] puts one down and in
## the order given: [param specs] each [part, colour, transform, as_id,
## maker], maker null for whoever the code running names ([method
## Builder.maker_now]). Their ids, 0 for one with no geometry. A part
## number's lookups and its batches' keys are worked out once for all of its
## parts, and each batch is marked to be written once (perfbulk: an undo
## putting back a sub-assembly of 963 parts looked each up and keyed it
## again, 29 ms of one frame).
func add_bricks(specs: Array) -> PackedInt64Array:
	var ids := PackedInt64Array()
	ids.resize(specs.size())
	if editing == 0 and document != null and not specs.is_empty():
		ModelDocument.trip_outside(self, "an add of %d" % specs.size(), 0)
	# A build being revealed stops at the first batch a brick touches: put down
	# one at a time, as ever (in this call's edit, or its one trip).
	if library == null or not _reveal_order.is_empty():
		editing += 1
		for n: int in specs.size():
			var one: Array = specs[n]
			ids[n] = add_brick(one[0], one[1], one[2], one[3], one[4])
		editing -= 1
		return ids
	var noting: bool = not (_ledgers.is_empty() and _at_work.is_empty())
	## part id -> [real, by, the mesh, its info], or null where it has no
	## geometry; and part id -> {colour -> its batches' keys}.
	var looked: Dictionary = {}
	var keyed: Dictionary = {}
	var marked: Dictionary = {}
	var any: bool = false
	for n: int in specs.size():
		var spec: Array = specs[n]
		var part_id: String = spec[0]
		var color_code: int = spec[1]
		var seen: Variant = looked.get(part_id, false)
		if seen is bool:
			# As _place resolves it.
			var real: String = library.resolve(part_id)
			var by: Transform3D = library.moved_by(part_id)
			var drawn_as: String = real
			var part: Lbm.PartMesh = library.mesh_for(real)
			if part == null and real != part_id and by == Transform3D.IDENTITY:
				drawn_as = part_id
				part = library.mesh_for(part_id)
			seen = null if part == null else [real, by, part, library.parts[drawn_as]]
			looked[part_id] = seen
			keyed[part_id] = {}
		if seen == null:
			continue
		var as_id: int = spec[3]
		var number: int = as_id if as_id > 0 and as_id < _next_id and not _bricks.has(as_id) \
			else _next_id
		var at: Transform3D = spec[2]
		var by: Transform3D = seen[1]
		var brick := Brick.new(number, seen[0], color_code, at * by)
		if number == _next_id:
			_next_id += 1
		else:
			_out_of_order = true
			brick.origin = _gone_origins.get(number, "")
		_bricks[brick.id] = brick
		brick.journal = _changed
		_changed[brick.id] = true
		var part: Lbm.PartMesh = seen[2]
		var colours: Dictionary = keyed[part_id]
		var keys: Variant = colours.get(color_code)
		var made: bool = keys == null
		if made:
			var info: PartLibrary.PartInfo = seen[3]
			var listed := PackedStringArray()
			for surface_index: int in part.surface_count():
				listed.append(_batch_key(info.mesh_hash, surface_index, part, color_code))
			colours[color_code] = listed
			keys = listed
		var surface_index: int = 0
		for key: String in keys:
			var batch: Batch = _batches.get(key)
			if batch == null:
				batch = _create_batch(key, part, surface_index, color_code, seen[3])
				_batches[key] = batch
			batch.brick_ids.append(brick.id)
			# Marked as _place marks it, at its first touch here: a second
			# mark in the same frame changes nothing.
			if not marked.has(key):
				marked[key] = true
				_mark_dirty(key)
			surface_index += 1
		# Its own keys, as _place gives each brick a list of its own.
		_brick_batches[brick.id] = PackedStringArray(keys)
		ids[n] = brick.id
		any = true
		# What add_brick does once it is down.
		set_maker(brick.id, Builder.maker_now() if spec[4] == null else str(spec[4]))
		if noting:
			_ledger_note(brick.id, true)
		_note_quietly({"op": "add", "id": brick.id, "part": brick.part_id, "colour": color_code,
			"at": brick.transform})
	if any and is_inside_tree():
		Wake.all("world")
	if specs.size() >= MANY:
		_flush_from_frame = Engine.get_process_frames()
		# Put back under their old numbers, they stand last: put in order at
		# the next frame's start, by itself, unless a reader asks first. Left
		# to the next reader, Orthanc's Ctrl-A after an undo sorted its 10,101
		# parts in its own frame (perfbulk).
		if _out_of_order and is_inside_tree() \
				and not get_tree().process_frame.is_connected(_in_order):
			get_tree().process_frame.connect(_in_order, CONNECT_ONE_SHOT)
	return ids


## Bricks taken off together, each as [method remove_brick] takes one off and
## in the order given: one not in the world (or a ghost) is passed over. Each
## batch is found in once and marked once for all its bricks going, not once
## a brick (perfbulk). How many went.
func remove_bricks(ids: PackedInt64Array) -> int:
	if editing == 0 and document != null and not ids.is_empty():
		ModelDocument.trip_outside(self, "a removal of %d" % ids.size(), ids[0])
	if not _reveal_order.is_empty():
		var taken: int = 0
		editing += 1
		for brick_id: int in ids:
			if remove_brick(brick_id):
				taken += 1
		editing -= 1
		return taken
	var noting: bool = not (_ledgers.is_empty() and _at_work.is_empty())
	## batch key -> the ids leaving it, in the order they go; by first touch.
	var leaving: Dictionary = {}
	var gone: int = 0
	for brick_id: int in ids:
		if not _bricks.has(brick_id) or _ghosts.has(brick_id):
			continue
		if noting:
			_ledger_note(brick_id)
		if _in_hand.has(brick_id):
			_hand_change(brick_id, "remove")
		var going: Brick = _bricks[brick_id]
		if not going.origin.is_empty():
			_gone_origins[brick_id] = going.origin
		if not going.maker.is_empty():
			_made_count[going.maker] = int(_made_count[going.maker]) - 1
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			var list: Variant = leaving.get(key)
			if list == null:
				leaving[key] = [brick_id]
			else:
				(list as Array).append(brick_id)
		_brick_batches.erase(brick_id)
		_bricks.erase(brick_id)
		_changed[brick_id] = true
		_spans.erase(brick_id)
		_drawn.erase(brick_id)
		_note_quietly({"op": "remove", "id": brick_id})
		gone += 1
	for key: String in leaving:
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		for brick_id: int in leaving[key]:
			var at: int = batch.brick_ids.find(brick_id)
			if at >= 0:
				batch.brick_ids.remove_at(at)
		_mark_dirty(key)
	if gone > 0 and is_inside_tree():
		Wake.all("world")
	if gone >= MANY:
		_flush_from_frame = Engine.get_process_frames()
	return gone


func _unplace(brick_id: int) -> void:
	var going: Brick = _bricks.get(brick_id)
	if going != null and not going.origin.is_empty():
		_gone_origins[brick_id] = going.origin
	if going != null and not going.maker.is_empty():
		_made_count[going.maker] = int(_made_count[going.maker]) - 1
	for key: String in _brick_batches.get(brick_id, PackedStringArray()):
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		_touching(batch)
		var at: int = batch.brick_ids.find(brick_id)
		if at >= 0:
			batch.brick_ids.remove_at(at)
		_mark_dirty(key)
	_brick_batches.erase(brick_id)
	_bricks.erase(brick_id)
	_changed[brick_id] = true
	_spans.erase(brick_id)
	_drawn.erase(brick_id)


## The origin a brick taken off had (Brick.origin), "" for none.
func gone_origin(brick_id: int) -> String:
	return str(_gone_origins.get(brick_id, ""))


## How many parts standing each maker laid ([member Brick.maker]), "" not
## counted: so who laid what stands is read at once, whatever the model's
## size (ModelStore.made_with, read by every save and autosave).
var _made_count: Dictionary = {}


## [param brick_id] laid by [param maker] ([member Brick.maker]).
func set_maker(brick_id: int, maker: String) -> void:
	var brick: Brick = _bricks.get(brick_id)
	if brick == null or _ghosts.has(brick_id) or brick.maker == maker:
		return
	if not brick.maker.is_empty():
		_made_count[brick.maker] = int(_made_count[brick.maker]) - 1
	brick.maker = maker
	if not maker.is_empty():
		_made_count[maker] = int(_made_count.get(maker, 0)) + 1


## Whether a part [param maker] laid stands in the model now; a floor's plate
## is never laid by anyone (FloorLayer).
func has_made(maker: String) -> bool:
	return int(_made_count.get(maker, 0)) > 0


## How many parts standing [param maker] laid.
func made_count(maker: String) -> int:
	return int(_made_count.get(maker, 0))


func move_brick(brick_id: int, to: Transform3D) -> bool:
	var brick: Brick = get_brick(brick_id)
	if brick == null:
		return false
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "a move", brick_id)
	if not (_ledgers.is_empty() and _at_work.is_empty()):
		_ledger_note(brick_id)
	_hand_change(brick_id, "move")
	_touching_brick(brick_id)
	brick.transform = to
	_spans.erase(brick_id)
	for key: String in _brick_batches.get(brick_id, PackedStringArray()):
		_mark_dirty(key)
	_note({"op": "move", "id": brick_id, "at": to})
	return true


## Change a brick's colour, keeping the brick.
##
## A colour change can move a brick between the opaque and transparent
## batches, so the drawing side really is a remove and re-add. What must
## not change is the id: everything outside this file refers to a brick
## by it — the collision lattice, the undo history, which bricks the
## assistant placed, which are scenery.
##
## It did renumber, and the damage was quiet. The lattice went on
## reserving space for an id that no longer existed while the brick that
## replaced it occupied nothing, so parts would pass straight through a
## recoloured brick and undo had nothing to put back.
func recolor_brick(brick_id: int, color_code: int) -> bool:
	var brick: Brick = get_brick(brick_id)
	if brick == null or brick.color_code == color_code:
		return false
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "a paint", brick_id)
	if not (_ledgers.is_empty() and _at_work.is_empty()):
		_ledger_note(brick_id)
	_hand_change(brick_id, "paint")
	_touching_brick(brick_id)

	# Out of its old batches, into the ones for the new colour, under the
	# same id throughout.
	for key: String in _brick_batches.get(brick_id, PackedStringArray()):
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		var slot: int = batch.brick_ids.find(brick_id)
		if slot >= 0:
			batch.brick_ids.remove_at(slot)
		_mark_dirty(key)

	brick.color_code = color_code

	var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
	var info: PartLibrary.PartInfo = library.parts[brick.part_id]
	var keys := PackedStringArray()
	for surface_index: int in part.surface_count():
		var key: String = _batch_key(
			info.mesh_hash, surface_index, part, color_code)
		var batch: Batch = _batches.get(key)
		if batch == null:
			batch = _create_batch(key, part, surface_index, color_code, info)
			_batches[key] = batch
		_touching(batch)
		batch.brick_ids.append(brick_id)
		keys.append(key)
		_mark_dirty(key)
	_brick_batches[brick_id] = keys
	# Drawn with everything else at the end of the frame. It was drawn here
	# and then, so a restyle recolouring four hundred bricks rebuilt the
	# same few batches four hundred times over.
	_note({"op": "paint", "id": brick_id, "colour": color_code})
	return true


## Take everything off. [param keep_numbers] for a clear the history keeps
## (Main.clear_model): the numbers go on from where they were, and the lines
## of a file each part was are kept as a part taken off keeps them, so its
## undo puts the parts back under their own numbers and the steps before it
## still name them. Begun again at 1, the baseplate laid after it took the
## number of a part cleared, and the undo's redo took the wrong parts off
## (copyfaults).
func clear(keep_numbers: bool = false) -> void:
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "a clear", 0)
	clearing.emit()
	_stop_reveal()
	if keep_numbers:
		for brick: Brick in _bricks.values():
			if not brick.origin.is_empty():
				_gone_origins[brick.id] = brick.origin
	else:
		_next_id = 1
		_gone_origins.clear()
	for key: String in _batches:
		var batch: Batch = _batches[key]
		batch.instance.queue_free()
	_batches.clear()
	_bricks.clear()
	_made_count.clear()
	_changed.clear()
	_brick_batches.clear()
	_dirty.clear()
	_ghosts.clear()
	_in_hand.clear()
	# Numbers start again, so x-ray's would name the next model's bricks.
	_xray.clear()
	_faded.clear()
	_tinted.clear()
	_weak.clear()
	_stressed.clear()
	_painted.clear()
	_spans.clear()
	_drawn.clear()
	_out_of_order = false
	unit_steps.clear()
	steps_own = false
	unit_chains.clear()
	step_looks.clear()
	section_lines.clear()
	# Tables, not cleared in place: a history step may hold the one it found.
	section_frames = {}
	held_paths = {}
	held_landed = {}
	section_files.clear()
	kept_lines = {}
	motions = null
	program = ""
	cut_kept = {}
	saved_views = []
	scene_lights = []
	broken_out.clear()
	_out_kept = []
	_note({"op": "clear"})
	_generation += 1
	# What each open ledger held went with the model; it goes on with what
	# its maker changes next (ClaudeStep.record): a design laid after a clear
	# beside it is a step of its maker's, not parts in none (savereview5 F2).
	for ledger: Ledger in _ledgers:
		ledger.was = {}
		ledger.also = []
		ledger.begun_again = true
	cleared.emit()


## Show only these bricks, hiding the rest. An empty set shows all of
## them again, which is what ends playback.
func show_only(visible_ids: Dictionary) -> void:
	_stop_reveal()
	var everything: bool = visible_ids.is_empty()
	var changed: bool = false
	# Marked here and rebuilt now, not marked a call a key with a rebuild
	# put off to the frame's end as well: the timeline's first step hides
	# all of Orthanc but a few parts, and that was 20 ms of the desktop's
	# frame in calls alone.
	for brick: Brick in _bricks.values():
		var hide: bool = not (everything or visible_ids.has(brick.id))
		if brick.hidden == hide:
			continue
		brick.hidden = hide
		changed = true
		for key: String in _brick_batches.get(brick.id, NO_KEYS):
			_dirty[key] = true
	if changed:
		_flush()


var NO_KEYS: PackedStringArray = PackedStringArray()


## What draws [param ids] and nothing else: each batch every brick of which
## is one of them. Build it hides a floor's plates by them while it shows
## the model turned over (main._turn_with_view), which every brick asked
## again, and the batches written whole, would cost a page turn.
func batches_only_of(ids: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if ids.is_empty():
		return out
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.brick_ids.is_empty() or batch.instance == null:
			continue
		var all_of: bool = true
		for brick_id: int in batch.brick_ids:
			if not ids.has(brick_id):
				all_of = false
				break
		if all_of:
			out.append(batch.instance)
	return out


## Draw only the bricks numbered below [param upto], which, in a world
## filled in one go with nothing hidden or removed, are the first ones
## added. The booklet's stage is filled in the order the booklet builds,
## so a step's picture is a prefix: each batch draws the front of its
## list, and the cost of a picture does not grow with the model. Undone
## by the next change to the world.
func show_first(upto: int) -> void:
	if _rebuild_queued:
		_flush()
	for key: String in _batches:
		var batch: Batch = _batches[key]
		# Numbers are handed out in order and appended in order, so each
		# batch's list is sorted, and its slots are in the same order.
		_draw_first(batch, batch.brick_ids.bsearch(upto))


## Draw every brick with [param material] and in the colour
## [param colour_of] gives its number: a picture of which brick is which,
## for the booklet to draw its outlines from. With [param two_sided], the
## surfaces drawn from both sides take that one, so what the picture hides
## is what the plastic hides (SeenParts). Nothing about the model changes,
## and the next change to the world draws it as it was.
func draw_as(material: ShaderMaterial, colour_of: Callable,
		two_sided: ShaderMaterial = null) -> void:
	if _rebuild_queued:
		_flush()
	for key: String in _batches:
		var batch: Batch = _batches[key]
		batch.instance.material_override = two_sided if two_sided != null and batch.two_sided \
			else material
		var slot: int = 0
		for brick_id: int in batch.brick_ids:
			if _bricks[brick_id].hidden:
				continue
			batch.multimesh.set_instance_color(slot, colour_of.call(brick_id))
			slot += 1


## Give bricks other colours where they are drawn, without moving them in
## their batches: brick id -> LDraw code. recolor_brick takes a brick out of
## its batch and puts it at the end, which changes the order the batch is
## drawn in, and where two faces lie in one plane the order decides which
## shows. A picture before and after (SeenParts.pictures) wants only the
## colours to change. Colours of another material class are left alone.
func repaint_in_place(changes: Dictionary) -> void:
	for brick_id: int in changes:
		var brick: Brick = _bricks.get(brick_id)
		if brick == null:
			continue
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
		var code: int = int(changes[brick_id])
		var same_class: bool = true
		for surface_index: int in part.surface_count():
			if _material_class_for(part, surface_index, code) \
					!= _material_class_for(part, surface_index, brick.color_code):
				same_class = false
		if not same_class:
			continue
		# A picture's own world as a rule, with nothing in hand; one in hand
		# is let go of first, as recolor_brick lets go.
		_hand_change(brick_id, "paint")
		brick.color_code = code
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			_mark_dirty(key)
	_flush()


## What draws the bricks, batch by batch, for a copy of the picture drawn
## somewhere else (BookletStudio's lanes): [[MultiMesh, the batch's brick
## ids, its bounds, its material], ...], in the order the batches were made.
func drawing() -> Array:
	if _rebuild_queued:
		_flush()
	var out: Array = []
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.multimesh.instance_count > 0:
			out.append([batch.multimesh, batch.brick_ids, batch.instance.custom_aabb,
				batch.instance.material_override])
	return out


## The instances that draw see-through plastic, glass and the like: what
## SeenParts leaves out, because a part behind a window is seen.
func see_through_instances() -> Array[MultiMeshInstance3D]:
	if _rebuild_queued:
		_flush()
	var out: Array[MultiMeshInstance3D] = []
	for key: String in _batches:
		if key.get_slice(":", 2).to_int() == MaterialClass.TRANSPARENT:
			out.append((_batches[key] as Batch).instance)
	return out


func brick_count() -> int:
	return _bricks.size() - _ghosts.size()


## The number the next brick made is given: every brick made from now on has
## this one or a higher (one put back by an undo keeps its own, lower).
func next_id() -> int:
	return _next_id


func get_brick(brick_id: int) -> Brick:
	if _ghosts.has(brick_id):
		return null
	return _bricks.get(brick_id)


## Of [param ids] (the keys of a selection), [those standing in the world
## (PackedInt64Array), those not (Array)], each in the order given: what
## [method get_brick] says of each, asked in one call.
func standing(ids: Dictionary) -> Array:
	var here := PackedInt64Array()
	var gone: Array = []
	var plain: bool = _ghosts.is_empty()
	for brick_id: int in ids:
		if _bricks.has(brick_id) and (plain or not _ghosts.has(brick_id)):
			here.append(brick_id)
		else:
			gone.append(brick_id)
	return [here, gone]


func bricks() -> Array:
	_in_order()
	if _ghosts.is_empty():
		return _bricks.values()
	var standing: Array = []
	for brick_id: int in _bricks:
		if not _ghosts.has(brick_id):
			standing.append(_bricks[brick_id])
	return standing


## The bricks in the order they were placed, which is the order of their
## numbers: a part an undo or a redo put back goes back where it stood among
## them, not last. What is worked out from the order went on as if it had
## been placed last: the house's build steps, planned from it, were saved
## as 18 steps, and as 20 after a part was taken off and put back. Put in
## order when next read, not at each part put back, so undoing the taking
## off of 300 parts sorts them once.
func _in_order() -> void:
	if not _out_of_order:
		return
	_out_of_order = false
	var ids: Array = _bricks.keys()
	ids.sort()
	var placed: Dictionary = {}
	for brick_id: int in ids:
		placed[brick_id] = _bricks[brick_id]
	_bricks = placed


## The model's bricks, copied into a world of their own that draws nothing
## and is in no tree, to be read on another thread while this one goes on
## changing. The caller frees it. [ReadingCopy] makes the same copy a slice
## at a time.
func copy_for_reading() -> BrickWorld:
	_in_order()
	var copy := BrickWorld.new()
	copy.library = library
	copy.keeps_history = false
	for brick_id: int in _bricks:
		if _ghosts.has(brick_id):
			continue
		copy._bricks[brick_id] = _reading_twin(_bricks[brick_id])
	copy._next_id = _next_id
	return copy


## [param brick] as a copy to be read holds it.
static func _reading_twin(brick: Brick) -> Brick:
	var twin := Brick.new(brick.id, brick.part_id, brick.color_code, brick.transform)
	# And its sub-model's path (Assemblies.path_of), by which a hose's
	# pieces are one hose: read on a worker without it, 42080-1's
	# pneumatic tubes were one thing in pieces with the parts round them,
	# glued to them, and neither cylinder raised its crane (grabfloor,
	# 2026-11-04).
	_same_paths(twin, brick)
	return twin


## [method copy_for_reading] and [method BrickLattice.copy_for_reading]
## made a slice at a time while the person goes on, for a worker to read
## once whole: copied at once, Orthanc's 10,119 parts held the frame after
## it opened 97 ms (GrabDrag, simple3 2026-11-27). The same copies, the
## parts in the same order. A change to the model or to its lattice
## meanwhile lets it go ([member dropped]), as a reading of the model before
## a change is not kept: the caller begins again.
class ReadingCopy extends RefCounted:
	## The copies, whole once [method step] says so; the caller's then, to
	## let go of (WorkerTasks.let_go).
	var world: BrickWorld = null
	var lattice: BrickLattice = null
	## The parts in the copy by part id, in the order it first has each.
	var part_ids: Dictionary = {}
	## Whether the model changed under it, and it was let go of.
	var dropped: bool = false
	var _from: BrickWorld
	var _cells: BrickLattice
	var _revision: int = 0
	var _cells_revision: int = 0
	var _ids: Array = []
	var _at: int = 0
	var _keys: Array = []
	var _key_at: int = -1

	func _init(from: BrickWorld, cells: BrickLattice) -> void:
		_from = from
		_cells = cells
		_revision = from.revision
		_cells_revision = cells.revision
		from._in_order()
		world = BrickWorld.new()
		world.library = from.library
		world.keeps_history = false
		world._next_id = from._next_id
		_ids = from._bricks.keys()

	## Whether it copies [param from] and [param cells].
	func copies(from: BrickWorld, cells: BrickLattice) -> bool:
		return from == _from and cells == _cells

	## Copied on until the clock (Time.get_ticks_usec) passes [param until],
	## or to the end when it is 0: whether it is whole. False from the moment
	## the model or its lattice has changed since it began, let go of then.
	## The lattice's boxes are copied at the start of a slice of their own,
	## each a whole Dictionary at once: 10,119 parts' are a few ms.
	func step(until: int) -> bool:
		if dropped:
			return false
		# Its model's tab closed while it copied (documents step 5): the world
		# freed, let go of as for a change.
		if not is_instance_valid(_from) or _from.revision != _revision or _cells.revision != _cells_revision:
			drop()
			return false
		# Whether this slice has copied nothing yet.
		var fresh: bool = true
		while _at < _ids.size():
			fresh = false
			var brick: Brick = _from._bricks.get(_ids[_at])
			_at += 1
			if brick != null and not _from._ghosts.has(brick.id):
				world._bricks[brick.id] = BrickWorld._reading_twin(brick)
				part_ids[brick.part_id] = true
			if until > 0 and _at % 32 == 0 and Time.get_ticks_usec() > until:
				return false
		if _key_at < 0:
			if not fresh and until > 0:
				return false
			lattice = _cells.copy_begun()
			_keys = _cells.bucket_keys()
			_key_at = 0
			if until > 0:
				return false
		_key_at = _cells.copy_buckets(lattice, _keys, _key_at, until)
		return _key_at >= _keys.size()

	## Let go of, on a worker: the model changed under it, or its reader went.
	func drop() -> void:
		dropped = true
		var copies: Array = [world, lattice]
		world = null
		lattice = null
		WorkerTasks.let_go(copies)


## The model's bricks where they stand in the model as built ([method
## home_of]), each with its sub-assembly and step: what a file is written
## from while a section is broken out (ModelStore), sub-models' frames and
## all; with [param at_home] false, each where it stands, for a worker to
## read (Sections). Draws nothing and is in no tree; the caller frees it.
func copy_at_home(at_home: bool = true) -> BrickWorld:
	_in_order()
	var copy: BrickWorld = _copy_head()
	for brick_id: int in _bricks:
		if not _ghosts.has(brick_id):
			copy._bricks[brick_id] = _twin(_bricks[brick_id], at_home)
	return copy


## [method copy_at_home], a slice of [param job] at a time: what
## Instructions.plan_paced plans, over many frames, while the person goes on
## building. Planned from the model itself, a part deleted under the plan
## stopped it on a script error (clickfast, modelinfo's Delete). A part
## changed while the copy is taken is in it as it was or as it is, and one
## put down meanwhile is not, as with an edit made just after. Null when the
## job is cancelled; the caller frees it.
##
## Each part where it stands in the model as built ([method home_of]): a
## plan is of the model, and a file is written with it. Twinned where it
## stood, with a section broken out the paced Save, Export, .io, Share and
## the challenge test planned the model pulled apart and wrote another
## order: 3,254 of 42093-1's 4,134 lines, 115 steps for 110 (sectreview F1).
func copy_paced(job: Working.Job) -> BrickWorld:
	_in_order()
	var copy: BrickWorld = _copy_head()
	var ids: Array = _bricks.keys()
	for n: int in ids.size():
		if n % 64 == 63 and job.due():
			await job.next()
			if job.cancelled:
				copy.free()
				return null
		var brick: Brick = _bricks.get(ids[n])
		if brick != null and not _ghosts.has(brick.id):
			copy._bricks[brick.id] = _twin(brick, true)
	return copy


## The model's parts as built ([method bricks], each where [method home_of]
## has it): the parts themselves when no section is broken out, else a twin
## of each in no world, its sub-assembly and step the same. What a writer
## that reads parts one by one, not a copy of the world, writes from
## (MeshExport's 3D file).
func bricks_as_built() -> Array:
	if broken_out.is_empty():
		return bricks()
	var out: Array = []
	for item: Variant in bricks():
		out.append(_twin(item, true))
	return out


## A world of its own for a copy of this one, with all of it but its bricks
## ([method copy_at_home]).
func _copy_head() -> BrickWorld:
	var copy := BrickWorld.new()
	copy.library = library
	copy.keeps_history = false
	_head_into(copy)
	return copy


## The model as it is now, copied a slice of [param pace] at a time while the
## person goes on building, and never changed after: what the autosave and a
## big model's Save write from on a worker (ModelStore._snapshot_store). Made
## at once, Orthanc's 10,119 parts held a frame for 64 to 147 ms, and the text
## written from the world itself held one of 1 to 1.5 s (savecopy, savereview8).
##
## [stand, home]: stand a world of its own, each part where it stands, with
## all the world's model as well (its sub-models' lines and frames, steps,
## looks, motions, the sections broken out and its generation), to be read as
## this world is; home null, or with a section broken out the model as built,
## as [method copy_at_home] copies it, sharing stand's copy of each part not
## out. Neither draws nor is in a tree. The caller lets go of both
## (WorkerTasks.let_go).
##
## Its moment is the frame of its last slice: each part changed, put down or
## taken off since it was copied ([member _changed]) is copied again then,
## which costs what changed and nothing for the rest, and all of the model
## but its parts is taken then. [] once [param still] says, as a slice
## begins, it is not wanted, or once another model is on the baseplate
## ([method generation]). Begun again when the sections broken out changed
## meanwhile: their parts' homes moved with them.
func snapshot_paced(pace: FramePace, still: Callable) -> Array:
	if _snapshots_open == 0:
		_changed.clear()
	_snapshots_open += 1
	var out: Array = await _snapshot_slices(pace, still)
	_snapshots_open -= 1
	return out


## Bricks whose fields a file is written from were written ([member
## Brick.journal]), put down or taken off since the last snapshot began with
## none under way: id -> true.
var _changed: Dictionary = {}
## Snapshots under way ([method snapshot_paced]).
var _snapshots_open: int = 0


func _snapshot_slices(pace: FramePace, still: Callable) -> Array:
	var begun: int = _generation
	while true:
		_in_order()
		var out_then: Dictionary = broken_out.duplicate(true)
		var stand := BrickWorld.new()
		stand.library = library
		stand.keeps_history = false
		var home: BrickWorld = null
		if not broken_out.is_empty():
			home = BrickWorld.new()
			home.library = library
			home.keeps_history = false
		var ids: Array = _bricks.keys()
		var wanted: bool = true
		var slices: int = 1
		for n: int in ids.size():
			if n % 32 == 31 and pace.due():
				await pace.next()
				slices += 1
				if _generation != begun or not still.call():
					wanted = false
					break
			var brick: Brick = _bricks.get(ids[n])
			if brick != null and not _ghosts.has(brick.id):
				_snapshot_one(brick, stand, home)
		# The moment in a frame of its own when this one's slice is spent.
		if wanted and pace.due():
			await pace.next()
			slices += 1
		if wanted and (_generation != begun or not still.call()):
			wanted = false
		if not wanted:
			WorkerTasks.let_go([stand, home])
			return []
		if broken_out != out_then:
			WorkerTasks.let_go([stand, home])
			await pace.next()
			continue
		# The moment: what changed since it was copied, copied again.
		# The highest id the copy holds in order: one put after it that is
		# lower (an Undo putting a part back under its own id) is out of it.
		var top: int = int(ids.back()) if not ids.is_empty() else 0
		var caught_from: int = Time.get_ticks_usec()
		var caught: int = _changed.size()
		for brick_id: int in _changed:
			var brick: Brick = get_brick(brick_id)
			if brick == null or _ghosts.has(brick_id):
				stand._bricks.erase(brick_id)
				if home != null:
					home._bricks.erase(brick_id)
				continue
			if not stand._bricks.has(brick_id):
				if brick_id < top:
					stand._out_of_order = true
					if home != null:
						home._out_of_order = true
				top = maxi(top, brick_id)
			_snapshot_one(brick, stand, home)
		_head_into(stand)
		_model_into(stand)
		if home != null:
			_head_into(home)
			home.motions = stand.motions
		snapshot_said = {"parts": ids.size(), "slices": slices, "caught": caught,
			"moment_ms": (Time.get_ticks_usec() - caught_from) / 1000.0}
		return [stand, home]
	return []


## How the last snapshot went, for a probe to weigh ([method snapshot_paced]):
## the parts it copied, the frames it took, the parts copied again at its
## moment and that moment's cost in ms.
var snapshot_said: Dictionary = {}


## [param brick] copied into a snapshot's [param stand] where it stands, and
## into its [param home] where it was pulled from: the same copy when that is
## where it stands ([method snapshot_paced]).
func _snapshot_one(brick: Brick, stand: BrickWorld, home: BrickWorld) -> void:
	var twin: Brick = _twin(brick, false)
	stand._bricks[brick.id] = twin
	if home != null:
		home._bricks[brick.id] = twin if home_of(brick) == brick.transform else _twin(brick, true)


## All of the model but its bricks and what [method _head_into] takes, into a
## snapshot's [param copy], each table its own: what is read of a world as a
## file is written from it ([method snapshot_paced]).
func _model_into(copy: BrickWorld) -> void:
	copy.revision = revision
	copy.model_revision = model_revision
	copy.shape_revision = shape_revision
	copy.parts_revision = parts_revision
	copy.outside = outside
	copy._generation = _generation
	copy.unit_chains = unit_chains.duplicate(true)
	copy.motions = motions.copy() if motions != null else null
	copy.section_lines = section_lines.duplicate(true)
	copy.section_frames = section_frames.duplicate(true)
	copy.section_files = section_files.duplicate(true)
	copy.held_landed = held_landed.duplicate(true)
	copy.broken_out = broken_out.duplicate(true)
	copy.cut_kept = cut_kept.duplicate(true)
	copy.saved_views = saved_views.duplicate(true)
	copy.scene_lights = scene_lights.duplicate(true)
	copy.program = program
	copy._gone_origins = _gone_origins.duplicate()


## All of this world but its bricks, as it is now, into [param copy]
## ([method _copy_head], [method snapshot_paced]).
func _head_into(copy: BrickWorld) -> void:
	# What is held as it is now: a copy is read later, on a worker or over
	# frames, and a part landing meanwhile is not in its bricks.
	var holding: Array = held_parts().duplicate()
	copy.held = func() -> Array: return holding
	copy.held_paths = held_paths.duplicate()
	copy.unit_steps = unit_steps.duplicate()
	copy.steps_own = steps_own
	copy.step_looks = step_looks.duplicate(true)
	copy.motions = motions
	# Read, never changed: the lines the file carried, and where its
	# sub-models' parts stood in them (Assemblies._read_frames).
	copy.kept_lines = kept_lines
	# And the file's names, lines and frames for each sub-model, which the
	# frames are read by (LdrModel.read_levels) and a section is named past
	# (Assemblies.names_in). A copy without them read the file's sub-models
	# as ones made here, so a Save with a section broken out framed every copy
	# anew: 5,312 of 10179-1's 11,052 lines rewritten, each part where it was
	# (sectionsave_probe). Each table is swapped whole by the history's steps
	# but emptied in place by [method clear], so each is the copy's own.
	copy.section_files = section_files.duplicate()
	copy.section_lines = section_lines.duplicate()
	copy.section_frames = section_frames.duplicate()
	copy._next_id = _next_id
	copy.unit_chains = unit_chains.duplicate()


func _twin(brick: Brick, at_home: bool) -> Brick:
	var twin := Brick.new(brick.id, brick.part_id, brick.color_code,
		home_of(brick) if at_home else brick.transform)
	_same_paths(twin, brick)
	twin.step = brick.step
	twin.hidden = brick.hidden
	twin.origin = brick.origin
	return twin


## [param brick]'s group and unit on its [param twin] in a copy, not counted
## in [member paths_written]: a copy holds the same tree as the model it was
## taken of, and counted, every copy put every sub-assembly the model's
## Assemblies had worked out out of date. Properties' plan of the steps
## copies the model over frames once a part is selected (copy_paced), and on
## Orthanc each copy cost the walk of every path again, 30 ms of the frame
## Full came back in from Simple (simple3 T6). On the main thread the only
## writes between the two reads of the count are these. On a worker (the
## copy a snapshot's writer makes, ModelStore._source_asked) none is counted
## ([method _paths_moved]), and the count is not written back either: put
## back from there, it could undo a write the main thread counted meanwhile.
static func _same_paths(twin: Brick, brick: Brick) -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		twin.group = brick.group
		twin.unit = brick.unit
		return
	var written: int = paths_written
	twin.group = brick.group
	twin.unit = brick.unit
	paths_written = written


## A brick written into a world of that kind, which draws nothing and keeps
## no history: a model that is not on the baseplate, to be measured and
## photographed (ModelShot reads a world's bricks and nothing else). A
## sketch is one (Assistant._hold_sketch). Its id, or 0 with no such part.
func add_unseen(part_id: String, color_code: int, at: Transform3D) -> int:
	if library == null or not library.parts.has(part_id):
		return 0
	var brick := Brick.new(_next_id, library.resolve(part_id), color_code,
		at * library.moved_by(part_id))
	_bricks[brick.id] = brick
	_next_id += 1
	# No change of the model's history, but another part all the same: what
	# is kept of its parts and their shapes (the index, the size) looks again.
	shape_revision += 1
	parts_revision += 1
	return brick.id


## The bounding box of everything placed, in LDU.
func model_bounds() -> AABB:
	var result := AABB()
	var first: bool = true
	for brick_id: int in _bricks:
		if _ghosts.has(brick_id):
			continue
		var brick: Brick = _bricks[brick_id]
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		if info == null:
			continue
		var box: AABB = brick.transform * info.bounds
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result


## How these bricks (id -> anything) are drawn, for the selection's outline
## (SelectionOutline) to draw them again: [the MultiMeshes of every batch
## all of whose bricks are among them, the world's own, so nothing is copied
## and they follow the world; surface mesh -> the places of the rest, a
## brick at a time; round all of them; how many triangles all that is].
## Hidden bricks are left out.
##
## All of Orthanc selected was 9,429 bricks written one at a time into
## MultiMeshes of the outline's own, again at every rebuild of the world.
##
## Counted first, a batch's parts among them, and only the batches not
## wholly among them walked again for their parts' places and boxes: a whole
## batch is drawn from its own MultiMesh and bounded by the box the world
## keeps round it. Every part's
## box turned and every part's place copied, for batches drawn whole
## anyway, was 38 ms of Ctrl-A's frame on Orthanc (bigframes).
func drawn_as(bricks: Dictionary) -> Array:
	var counted: Dictionary = {}  ## batch key -> how many of its bricks are among them
	if bricks.size() * 4 > _bricks.size():
		# Most of the model (Select all): each batch asked how many of its
		# parts are among them, by number, rather than each part's batches
		# looked up and counted by name. Whether each is drawn asked here,
		# not called for (_outlined), and its ghosts and hand only when there
		# are any: a call a part was most of Orthanc's walk (perfbulk).
		var plain: bool = _ghosts.is_empty() and _in_hand.is_empty()
		for key: String in _batches:
			var count: int = 0
			for brick_id: int in (_batches[key] as Batch).brick_ids:
				if not bricks.has(brick_id):
					continue
				var brick: Brick = _bricks.get(brick_id)
				if brick != null and not brick.hidden and (plain or (not _ghosts.has(brick_id)
						and not _in_hand.has(brick_id))):
					count += 1
			if count > 0:
				counted[key] = count
	else:
		for brick_id: int in bricks:
			if not _outlined(brick_id):
				continue
			for key: String in _brick_batches.get(brick_id, PackedStringArray()):
				counted[key] = int(counted.get(key, 0)) + 1
	var whole: Array[MultiMesh] = []
	var loose: Dictionary = {}
	var partly: Dictionary = {}  ## batch key -> its mesh, of the batches only partly among them
	var triangles: int = 0
	var bounds := AABB()
	var any: bool = false
	for key: String in counted:
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		var count: int = counted[key]
		triangles += batch.triangles * count
		if count == batch.brick_ids.size():
			whole.append(batch.multimesh)
			# What a cut goes through, and what x-ray sees through, are
			# drawn by MultiMeshes of their own.
			for twin: MultiMeshInstance3D in [batch.through, batch.xray]:
				if twin != null:
					whole.append(twin.multimesh)
			# The batch's own bounds, kept round its parts where they stand
			# (_set_bounds): the MultiMesh's measures from its mesh's custom
			# box, round the origin.
			var box: AABB = batch.instance.custom_aabb if batch.instance != null else AABB()
			if box.has_volume() or box.has_surface():
				bounds = bounds.merge(box) if any else box
				any = true
			else:
				# None kept yet: bounded by its parts, as one drawn in part is.
				partly[key] = null
			continue
		partly[key] = batch.multimesh.mesh
	if partly.is_empty():
		return [whole, loose, bounds, triangles]
	# Most of the model: the parts of the batches drawn in part found in those
	# batches, not by every part selected asked for its batches. Orthanc's
	# baseplates share a batch with plates of the model, and its Ctrl-A
	# walked all 10,101 parts again for them (perfbulk).
	if bricks.size() * 4 > _bricks.size():
		var placed: Dictionary = {}  ## brick id -> where it is drawn
		for key: String in partly:
			var mesh: Variant = partly[key]
			for brick_id: int in (_batches[key] as Batch).brick_ids:
				if not bricks.has(brick_id) or not _outlined(brick_id):
					continue
				var at: Variant = placed.get(brick_id)
				if at == null:
					var brick: Brick = _bricks[brick_id]
					at = drawn_at(brick)
					placed[brick_id] = at
					var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
					if info != null:
						var box: AABB = (at as Transform3D) * info.bounds
						bounds = bounds.merge(box) if any else box
						any = true
				if mesh == null:
					continue
				var places: Array = loose.get(mesh, [])
				if places.is_empty():
					loose[mesh] = places
				places.append(at)
		return [whole, loose, bounds, triangles]
	# The parts of batches drawn in part: each one's place, and its box.
	for brick_id: int in bricks:
		if not _outlined(brick_id):
			continue
		var brick: Brick = _bricks[brick_id]
		var keys: PackedStringArray = _brick_batches.get(brick_id, PackedStringArray())
		var at: Variant = null
		for key: String in keys:
			if not partly.has(key):
				continue
			if at == null:
				at = drawn_at(brick)
				var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
				if info != null:
					var box: AABB = (at as Transform3D) * info.bounds
					bounds = bounds.merge(box) if any else box
					any = true
			var mesh: Variant = partly[key]
			if mesh == null:
				continue
			var places: Array = loose.get(mesh, [])
			if places.is_empty():
				loose[mesh] = places
			places.append(at)
	return [whole, loose, bounds, triangles]


## Whether a selected brick is drawn where an outline goes round it: on the
## model, shown, not a ghost and not in the hand.
func _outlined(brick_id: int) -> bool:
	var brick: Brick = _bricks.get(brick_id)
	return brick != null and not brick.hidden and not _ghosts.has(brick_id) \
		and not _in_hand.has(brick_id)


# -- batching ------------------------------------------------------------


func _batch_key(
	mesh_hash: String, surface_index: int, part: Lbm.PartMesh, color_code: int
) -> String:
	var material_class: int = _material_class_for(part, surface_index, color_code)
	return "%s:%d:%d" % [mesh_hash, surface_index, material_class]


func _material_class_for(
	part: Lbm.PartMesh, surface_index: int, color_code: int
) -> int:
	var surface_color: int = part.surface_colors[surface_index]
	var effective: int = color_code if surface_color == Lbm.COLOR_INHERIT else surface_color
	var color: PartLibrary.BrickColor = library.color(effective)
	return MaterialClass.TRANSPARENT if color.is_transparent() else MaterialClass.OPAQUE


## Whether [param info]'s part is moulded in rubber, not ABS (photoreal49): a
## tyre, in whatever colour it is drawn. Best traces it as rubber (the batch's
## "rubber" meta, which PathTracer reads); the window's look is as it was.
static func _rubber(info: PartLibrary.PartInfo) -> bool:
	return info != null and (info.category == "Tyre" or info.name.begins_with("Tyre")
		or info.name.begins_with("Tire"))


## [param info]: the part's, for what Best traces it as (the batch's "rubber"
## and "film" metas, which PathTracer reads).
func _create_batch(
	key: String, part: Lbm.PartMesh, surface_index: int, color_code: int,
	info: PartLibrary.PartInfo = null
) -> Batch:
	var batch := Batch.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# Per-instance colour is the whole point: one copy of the geometry
	# serves every colour the part was ever moulded in.
	batch.multimesh.use_colors = true
	# And per-instance finish beside it, so chrome, glitter and rubber
	# share the batch and the draw call of the plain plastic: a material
	# per finish would multiply the batches by the finishes in use.
	# Always on, rather than only for batches that hold a finish: the
	# format is fixed before the batch has any bricks, and a batch that
	# carried none would have the shader read whatever the renderer
	# supplies for missing custom data as a finish.
	batch.multimesh.use_custom_data = true
	batch.multimesh.mesh = part.surfaces[surface_index]

	batch.instance = MultiMeshInstance3D.new()
	batch.instance.multimesh = batch.multimesh
	batch.instance.name = key
	var material_class: int = _material_class_for(part, surface_index, color_code)
	var two_sided: bool = part.surface_two_sided[surface_index] == 1
	batch.two_sided = two_sided
	# A copy per batch, carrying the part's box, so the shader can draw
	# the seam where this part meets the next: see plastic_body. Every
	# surface of a part gets the whole part's box, which is what an edge
	# of the part is measured against.
	var material: ShaderMaterial = _material(material_class, two_sided).duplicate()
	material.set_shader_parameter("part_box_min", part.bounds.position)
	material.set_shader_parameter("part_box_max", part.bounds.end)
	# A print drawn in the app is a picture on its surface (PartPrints).
	if part.prints.has(surface_index) and material_class == MaterialClass.OPAQUE:
		material = PartPrints.material_for(material, part.prints[surface_index], two_sided)
	if product:
		material.shader = PRODUCT_SHADERS.get(material.shader, material.shader)
		material.set_shader_parameter("part_body_top", _body_top(part))
		if material_class == MaterialClass.TRANSPARENT:
			# Clear plastic in two passes: what it lets through multiplies
			# the picture behind, then what it reflects is added on top.
			var glass := ShaderMaterial.new()
			glass.shader = PRODUCT_GLASS
			glass.render_priority = material.render_priority
			glass.set_shader_parameter("linearise", _linearise_colors())
			glass.set_shader_parameter("part_box_min", part.bounds.position)
			glass.set_shader_parameter("part_box_max", part.bounds.end)
			glass.set_shader_parameter("part_body_top", _body_top(part))
			material.render_priority += 1
			material.next_pass = glass
	batch.instance.material_override = material
	if _rubber(info):
		batch.instance.set_meta("rubber", true)
	# A film laid on a face, a sticker (PartLibrary.sticks): Best seats it
	# with what it lies on, not its own way (PathTracer.riders).
	if info != null and (info.decor() & PartLibrary.PartInfo.STICKER) != 0:
		batch.instance.set_meta("film", true)
	add_child(batch.instance)
	batch.triangles = _triangles_of(part.surfaces[surface_index])
	_drawn_as_viewed(batch, part, surface_index)
	return batch


## Where a part's body ends at the top, under its studs, in its own
## coordinates: the top of its box when it has no studs on top.
static func _body_top(part: Lbm.PartMesh) -> float:
	var top: float = part.bounds.end.y
	for connector: Lbm.Connector in part.connectors:
		if connector.kind == "stud" and connector.gender == "male" and connector.axis.y > 0.9 \
				and connector.position.y > top - 6.0:
			return top - 4.0
	return top


func _mark_dirty(key: String) -> void:
	_dirty[key] = true
	if not _rebuild_queued:
		_rebuild_queued = true
		# One rebuild per frame however many bricks were touched.
		_flush_when_due.call_deferred()


## What rewriting batches has cost, ms, and how many, since a probe timing
## a drag's frames last took them.
var rebuilt_ms: float = 0.0
var rebuilt_batches: int = 0


## Whether a big rebuild may be spread over frames (FramePace), batches
## not yet rebuilt drawing as they were a frame or two longer. The world on
## screen does: writing every batch of the owner's 4,242-part Falcon Heavy,
## once it was down, was most of a second of a browser's one thread. A copy
## made to be photographed does not, because its picture must be whole.
var rebuilds_in_slices: bool = false


## The deferred rebuild: all of it, or a slice a frame.
func _flush_when_due() -> void:
	if not rebuilds_in_slices:
		_flush()
		return
	# A change of many parts is written from the next frame: the frame it was
	# made in has the change itself, and every panel told of it (perfbulk).
	if _flush_from_frame >= Engine.get_process_frames() and is_inside_tree():
		_rebuild_queued = true
		if not get_tree().process_frame.is_connected(_flush_when_due):
			get_tree().process_frame.connect(_flush_when_due, CONNECT_ONE_SHOT)
		return
	_rebuild_queued = false
	if _drawing_held > 0:
		return
	var pace := FramePace.new(rebuild_slice_us)
	for key: String in _dirty.keys():
		_dirty.erase(key)
		var batch: Batch = _batches.get(key)
		if batch != null:
			_rebuild(batch, key)
		if pace.due():
			# The rest, or once all is written, what reads the model after
			# a change (rebuilt: its counts, the model tree, the inspector,
			# 41-54 ms on Orthanc), in the next frame: after a slice spent,
			# the end of Lay's finish on Orthanc was 106 ms (greenreds).
			_rebuild_queued = true
			if not get_tree().process_frame.is_connected(_flush_when_due):
				get_tree().process_frame.connect(_flush_when_due, CONNECT_ONE_SHOT)
			return
	_flush()


## The frame a change of [constant MANY] parts or more was made in
## (add_bricks, remove_bricks, [method written_next_frame]): its batches
## are written from the frame after.
var _flush_from_frame: int = -1
const MANY := 64


## The change made in this frame written to the batches from the next: one
## of many parts put down one at a time (Builder._put_carried, a paste).
func written_next_frame() -> void:
	_flush_from_frame = Engine.get_process_frames()


## The least each slice of a rebuild in slices is (FramePace). A big model
## let go of once it is laid is drawn in long ones (ModelStore._open_into):
## once its first batches are on the screen, a browser drawing in software
## spends half a second on each frame, whatever the slice was.
var rebuild_slice_us: int = FramePace.LEAST_US


## Holding what is drawn: changes are made but not drawn until the hold is
## released, so a design put down over several frames (Assistant._apply,
## gradually) appears whole rather than a slice at a time.
var _drawing_held: int = 0
## A model drawn before it is whole (ModelStore._open_into): every part
## down and drawn, the lattice still being told of them.
var laying: bool = false


func hold_drawing() -> void:
	_drawing_held += 1


func release_drawing() -> void:
	_drawing_held = maxi(0, _drawing_held - 1)
	if _drawing_held == 0 and not _dirty.is_empty() and not _rebuild_queued:
		_rebuild_queued = true
		_flush_when_due.call_deferred()


func is_drawing_held() -> bool:
	return _drawing_held > 0


## Whether what is here is not the whole model yet: parts going down with
## the drawing held, or a model drawn and still being laid ([member laying]).
## What reads the model as built (its weight, Grab, the pointer's part)
## waits for it.
func is_being_laid() -> bool:
	return _drawing_held > 0 or laying


## Every batch changed so far written now, in one go, however long it takes:
## for the frame a model is first shown in under the page's own loading
## screen (Main._show_whole), which nobody waits on drawn a slice at a time.
## Left to [member rebuilds_in_slices], the batches past the first slice
## waited for frames of their own, each 1 to 3 s in a browser drawing in
## software, and the model filled in on the screen.
func flush_now() -> void:
	if not _dirty.is_empty():
		_flush()


func _flush() -> void:
	_rebuild_queued = false
	if _drawing_held > 0:
		return
	var began: int = Time.get_ticks_usec()
	var triangles: int = 0
	for key: String in _dirty:
		var batch: Batch = _batches.get(key)
		if batch == null:
			continue
		_rebuild(batch, key)
	_dirty.clear()

	var live: int = 0
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.multimesh.instance_count > 0:
			live += 1
			triangles += batch.triangles * batch.multimesh.instance_count
	rebuilt.emit(brick_count(), live, triangles)
	FrameLaps.add(&"world.flush", began)


func _rebuild(batch: Batch, key: String) -> void:
	var began: int = Time.get_ticks_usec()
	_rebuild_batch(batch, key)
	rebuilt_ms += float(Time.get_ticks_usec() - began) / 1000.0
	rebuilt_batches += 1


func _rebuild_batch(batch: Batch, key: String) -> void:
	# Written as usual, a batch laid out for a reveal would draw the wrong
	# bricks at the next count: whatever writes it ends the reveal first.
	if not batch.ranks.is_empty():
		_stop_reveal()
	var count: int = batch.brick_ids.size()
	_studs_into(batch)
	_fresh_slots(batch, count)
	if count == 0:
		batch.multimesh.visible_instance_count = 0
		_write_xray(batch, [], Lbm.COLOR_INHERIT)
		_write_through(batch, [], Lbm.COLOR_INHERIT)
		return

	var surface_index: int = key.split(":")[1].to_int()
	# One mesh per batch — the key is the mesh's hash — so one answer to
	# whether this surface follows the brick's colour or keeps its own.
	var surface_color: int = _surface_colour(batch, surface_index)
	# Hidden bricks are packed off the end rather than left as gaps: a
	# MultiMesh draws its first visible_instance_count slots, so the ones
	# to draw have to be the ones at the front. X-ray's ghosts go to a
	# MultiMesh of their own, drawn see-through; under a cut, the bricks
	# the plane goes through to one drawn with the shader that cuts, and
	# those wholly past it nowhere (see set_cut).
	var slot: int = 0
	var ghosts: Array = []
	var solid: Array = []
	for brick_id: int in batch.brick_ids:
		var brick: Brick = _bricks[brick_id]
		if brick.hidden:
			continue
		if _xray.has(brick_id):
			ghosts.append(brick)
			continue
		if _cut_on:
			solid.append(brick)
			continue
		_write_instance(batch, slot, brick, surface_color)
		slot += 1
	if _cut_on:
		slot = _write_cut(batch, solid, surface_color)
	else:
		batch.reaches = PackedFloat32Array()
		batch.cut_slots = PackedInt32Array()
		_write_through(batch, [], surface_color)
		_write_shade(batch, [], surface_color)
	_write_xray(batch, ghosts, surface_color)

	# Kept in step with instance_count explicitly: raising one does not
	# raise the other, and a batch that grows would otherwise keep
	# drawing only as many instances as it had before.
	batch.multimesh.visible_instance_count = slot

	# Give the instance bounds that cover where the bricks actually are.
	#
	# A MultiMesh derives its own AABB from the instance transforms, but
	# the per-surface meshes here carry a custom_aabb (set when the part
	# is loaded, to save a pass over every vertex), and a custom AABB on
	# the mesh is what the MultiMesh measures from. The result is bounds
	# around the origin rather than around the model, so a batch whose
	# bricks sit away from the origin is frustum-culled and never drawn —
	# which looks exactly like the bricks never having been added.
	var bounds := AABB()
	var first: bool = true
	for brick_id: int in batch.brick_ids:
		var brick: Brick = _bricks[brick_id]
		if brick.hidden:
			continue
		var box: AABB = drawn_at(brick) * batch.multimesh.mesh.get_aabb()
		if first:
			bounds = box
			first = false
		else:
			bounds = bounds.merge(box)
	_set_bounds(batch, bounds)


## A batch's slots let go and taken again, even at the same count, so what
## is written next goes to a new instance buffer.
##
## In a browser, instance data written over in place was never drawn: a
## brick turned, mirrored or nudged stayed on screen where it had been
## while its outline moved on, until something added or took off a brick
## of its batch — a new count, and so a new buffer. Desktop OpenGL drew the
## same writes. A buffer taken fresh is zeroed, not read back, so this
## costs no wait on the GPU. tools/web/redraw_check.mjs is the check.
func _fresh_slots(batch: Batch, count: int) -> void:
	batch.multimesh.instance_count = 0
	batch.multimesh.instance_count = count


## [param multimesh] drawing its first [param count] slots. Raised, the
## slots go over again into a buffer of their own: [param data] where the
## caller keeps them, else read off the MultiMesh. A count raised in place
## has the engine write the slots it adds into the buffer already drawn
## from, the write _fresh_slots says a browser does not draw: the timeline
## at step 4 of a model built a brick a step drew none of its bricks, in
## some runs, while it counted four on show (timeline4). Lowered, nothing is
## written, so it is lowered in place. Off the web it is raised in place, as
## before: Vulkan and desktop OpenGL drew those writes, 20 runs each.
static func draw_first(multimesh: MultiMesh, count: int,
		data: PackedFloat32Array = PackedFloat32Array()) -> void:
	var drawn: int = multimesh.visible_instance_count
	if drawn < 0:
		drawn = multimesh.instance_count
	if count <= drawn or not OS.has_feature("web"):
		multimesh.visible_instance_count = count
		return
	if data.is_empty():
		data = multimesh.buffer
	var slots: int = multimesh.instance_count
	multimesh.instance_count = 0
	multimesh.instance_count = slots
	# The count before the slots: raised with none written, it writes
	# nothing, and the slots go over whole.
	multimesh.visible_instance_count = count
	multimesh.buffer = data


## As draw_first, from the buffer the batch was written with in order, when
## it keeps one.
func _draw_first(batch: Batch, count: int) -> void:
	var kept: bool = batch.buffer.size() == batch.brick_ids.size() * STRIDE
	draw_first(batch.multimesh, count, batch.buffer if kept else PackedFloat32Array())


## One brick into one slot of a batch.
func _write_instance(batch: Batch, slot: int, brick: Brick,
		surface_color: int, into: MultiMesh = null) -> void:
	var multimesh: MultiMesh = into if into != null else batch.multimesh
	multimesh.set_instance_transform(slot, drawn_at(brick))
	var color: PartLibrary.BrickColor = _brick_colour(brick, surface_color)
	multimesh.set_instance_color(slot, _shown_colour(brick, color))
	multimesh.set_instance_custom_data(slot, color.instance_custom)


## The colour a brick's surface is drawn in: a surface moulded in a fixed
## colour ignores the brick's colour; that is what keeps a printed face
## black on a yellow head.
func _brick_colour(brick: Brick, surface_color: int) -> PartLibrary.BrickColor:
	return library.color(brick.color_code if surface_color == Lbm.COLOR_INHERIT else surface_color)


## ...as it is drawn now: faded, tinted, or as it is. View, Stress draws
## over the other two while it is on.
func _shown_colour(brick: Brick, color: PartLibrary.BrickColor) -> Color:
	if _stress_on:
		var tint: Variant = _stressed.get(brick.id)
		return faded(color.shown) if tint == null \
			else Color(color.shown.lerp(tint, STRESSING), color.shown.a)
	if _painted.has(brick.id):
		return _painted[brick.id]
	var shown: Color = faded(color.shown) if _faded.has(brick.id) else color.shown
	if _tinted.has(brick.id):
		shown = Color(shown.lerp(_tinted[brick.id], TINTING), shown.a)
	elif _weak.has(brick.id):
		shown = Color(shown.lerp(_weak[brick.id], WEAKENING), shown.a)
	return shown


## Floats a slot of a MultiMesh's buffer: a Transform3D's three rows, a
## colour and the custom data.
const STRIDE := 20


## One brick into one slot of a buffer laid out as the MultiMesh lays out
## its own (MultiMesh.buffer): what _write_instance writes, call by call.
func _pack(buffer: PackedFloat32Array, slot: int, at: Transform3D, brick: Brick,
		surface_color: int) -> void:
	var o: int = slot * STRIDE
	var b: Basis = at.basis
	buffer[o] = b.x.x
	buffer[o + 1] = b.y.x
	buffer[o + 2] = b.z.x
	buffer[o + 3] = at.origin.x
	buffer[o + 4] = b.x.y
	buffer[o + 5] = b.y.y
	buffer[o + 6] = b.z.y
	buffer[o + 7] = at.origin.y
	buffer[o + 8] = b.x.z
	buffer[o + 9] = b.y.z
	buffer[o + 10] = b.z.z
	buffer[o + 11] = at.origin.z
	var color: PartLibrary.BrickColor = _brick_colour(brick, surface_color)
	_pack_colour(buffer, o, _shown_colour(brick, color))
	var custom: Color = color.instance_custom
	buffer[o + 16] = custom.r
	buffer[o + 17] = custom.g
	buffer[o + 18] = custom.b
	buffer[o + 19] = custom.a


static func _pack_colour(buffer: PackedFloat32Array, o: int, colour: Color) -> void:
	buffer[o + 12] = colour.r
	buffer[o + 13] = colour.g
	buffer[o + 14] = colour.b
	buffer[o + 15] = colour.a


func _surface_colour(batch: Batch, surface_index: int) -> int:
	if batch.brick_ids.is_empty():
		return Lbm.COLOR_INHERIT
	var part: Lbm.PartMesh = library.mesh_for(_bricks[batch.brick_ids[0]].part_id)
	return part.surface_colors[surface_index] if part != null else Lbm.COLOR_INHERIT


## Triangles in a part's surface, from the index count the mesh keeps.
##
## Not from its arrays: those are read back off the graphics card, on the
## web a synchronous getBufferSubData that waits for the card to finish
## everything queued. Drawn in software that is the frame before, and it
## came once for every new batch: a design of twenty shapes going down
## held the page 650 to 1,750 ms a frame, frame after frame, while Claude's
## check_design ran (tools/web/freeze_check.mjs, 2026-10-11). Cached per
## mesh it still cost that the first time each part was put down.
static func _triangles_of(mesh: ArrayMesh) -> int:
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	return mesh.surface_get_array_index_len(0) / 3


# -- the build animation ---------------------------------------------------
#
# Watching a model go up is the bricks to come hidden, then shown a few at a
# time. Done with show_only, every step walked every brick in the model and
# rebuilt every batch it touched — on the 4,242-part Falcon Heavy that froze
# the page (src/render/build_playback.gd has the numbers). Instead each batch
# is written once with its bricks in the order they are built, so the ones on
# show are always the first so many, and a step is only a count raised.


## The bricks of [member _reveal_order] that are still to come, by id ->
## their place in it.
var _reveal_rank: Dictionary = {}
var _reveal_order: PackedInt64Array = PackedInt64Array()
## The batches holding bricks still to come.
var _revealing: Array[Batch] = []
## The order the timeline is showing by ([method reveal_upto]), by the key
## it gave it; -1 for none, or for the build animation's.
var _reveal_key: int = -1


func is_revealing() -> bool:
	return not _reveal_order.is_empty()


## Hide [param order]'s bricks, to be shown in that order by
## [method reveal_through]. Every other brick stays on show.
func begin_reveal(order: PackedInt64Array) -> void:
	# From a world with everything on show, so the order written below is
	# the whole truth about each batch. A batch written in order is written
	# whole, so one waiting to be rebuilt is not rebuilt first as well: the
	# rest are, at the end.
	show_only({})
	_reveal_key = -1
	_reveal_order = PackedInt64Array()
	for brick_id: int in order:
		var brick: Brick = get_brick(brick_id)
		if brick == null or _reveal_rank.has(brick_id):
			continue
		_reveal_rank[brick_id] = _reveal_order.size()
		_reveal_order.append(brick_id)
		brick.hidden = true
	if _reveal_order.is_empty():
		if not _dirty.is_empty():
			_flush()
		return
	_write_revealing()


## The timeline's way of showing a model a step at a time: the first
## [param count] bricks of [param order] on show and the rest of it hidden,
## everything else as it was; [param key] names the order, a new one each
## time it is worked out. The first time for an order every batch is written
## in that order, as [method begin_reveal] writes it; after that a step,
## forwards or back, is a count raised or lowered in each batch holding
## bricks of the order, and nothing is packed again (a count raised hands
## the batch's slots over again, as [method draw_first] says). It was show_only,
## every brick asked whether it was on show and every batch that held one
## that changed written again whole: a step of a 5,025-part set was most of
## a tenth of a second here, more in a browser.
##
## False, with nothing changed, under a cut or x-ray, which the writing in
## order does not draw: the caller shows the step by [method show_only].
## Anything that changes a batch of the order ends it ([signal
## reveal_ended]), everything on show, and the caller shows the step again.
func reveal_upto(order: PackedInt64Array, count: int, key: int) -> bool:
	if _cut_on or not _xray.is_empty():
		return false
	if key != _reveal_key or _reveal_order.is_empty():
		if not _reranked(order):
			show_only({})
			# Ranked by the place in the order, gaps and all, so a count of
			# the order is a count of each batch's ranks.
			_reveal_order = order
			for n: int in order.size():
				var brick: Brick = get_brick(order[n])
				if brick == null or _reveal_rank.has(order[n]):
					continue
				_reveal_rank[order[n]] = n
				brick.hidden = true
			_write_revealing()
		_reveal_key = key
	for batch: Batch in _revealing:
		var upto: int = batch.ranks.bsearch(count)
		if upto == batch.revealed:
			continue
		for n: int in range(mini(upto, batch.revealed), maxi(upto, batch.revealed)):
			var brick: Brick = _bricks.get(_reveal_order[batch.ranks[n]])
			if brick != null:
				brick.hidden = n >= upto
		batch.revealed = upto
		_draw_first(batch, batch.shown + upto)
	return true


## The timeline's order worked out again with the same parts in it, as a
## step edit leaves it (a part moved a step): each part ranked by its new
## place, and only a batch whose own parts changed order between them
## written again, as [method reveal_upto] writes one. Every batch written
## whole for one part moved was 60 ms of a step edit on the Wizard's
## Tower's (race244). False, with nothing changed, when the parts are not
## the same, a batch waits to be rebuilt, or the reveal is the build
## animation's (which ends on a new order): every batch is written then.
func _reranked(order: PackedInt64Array) -> bool:
	if _reveal_key < 0 or _reveal_order.is_empty() or _revealing.is_empty() or _rebuild_queued:
		return false
	var rank: Dictionary = {}
	for n: int in order.size():
		var brick_id: int = order[n]
		if rank.has(brick_id):
			continue
		# A brick ranked before is in the world still: a change to it ends
		# the reveal (_touching).
		if not _reveal_rank.has(brick_id):
			if get_brick(brick_id) != null:
				return false
			continue
		rank[brick_id] = n
	if rank.size() != _reveal_rank.size():
		return false
	var moved: Array[Batch] = []
	for batch: Batch in _revealing:
		var ranks := PackedInt64Array()
		ranks.resize(batch.ranks.size())
		var kept: bool = true
		for k: int in ranks.size():
			ranks[k] = int(rank[batch.brick_ids[batch.shown + k]])
			if k > 0 and ranks[k] < ranks[k - 1]:
				kept = false
		if kept:
			batch.ranks = ranks
		else:
			moved.append(batch)
	_reveal_rank = rank
	_reveal_order = order
	for batch: Batch in moved:
		var ranks := PackedInt64Array()
		for k: int in range(batch.shown, batch.brick_ids.size()):
			var brick_id: int = batch.brick_ids[k]
			ranks.append(int(rank[brick_id]))
			_bricks[brick_id].hidden = true
		ranks.sort()
		var ordered: PackedInt64Array = batch.brick_ids.slice(0, batch.shown)
		for at: int in ranks:
			ordered.append(order[at])
		batch.brick_ids = ordered
		batch.ranks = ranks
		batch.revealed = 0
		for key: String in _batches:
			if _batches[key] == batch:
				_write_in_order(batch, key)
				_dirty.erase(key)
				break
	return true


## Every batch holding bricks of [member _reveal_order] written in its
## order, those not of it first, and only those on show drawn.
func _write_revealing() -> void:
	if _reveal_rank.is_empty():
		_reveal_order = PackedInt64Array()
		if not _dirty.is_empty():
			_flush()
		return
	for key: String in _batches:
		var batch: Batch = _batches[key]
		var shown := PackedInt64Array()
		var ranks := PackedInt64Array()
		for brick_id: int in batch.brick_ids:
			var rank: Variant = _reveal_rank.get(brick_id)
			if rank == null:
				shown.append(brick_id)
			else:
				ranks.append(int(rank))
		if ranks.is_empty():
			continue
		ranks.sort()
		var ordered := shown.duplicate()
		for rank: int in ranks:
			ordered.append(_reveal_order[rank])
		batch.brick_ids = ordered
		batch.shown = shown.size()
		batch.ranks = ranks
		batch.revealed = 0
		_write_in_order(batch, key)
		_dirty.erase(key)
		_revealing.append(batch)
	if not _dirty.is_empty():
		_flush()


## Show every brick up to [param rank] in the order begun with: a count
## raised per batch (draw_first), nothing packed again.
func reveal_through(rank: int) -> void:
	for batch: Batch in _revealing:
		var upto: int = batch.ranks.bsearch(rank + 1)
		if upto == batch.revealed:
			continue
		for n: int in range(batch.revealed, upto):
			var brick: Brick = _bricks.get(_reveal_order[batch.ranks[n]])
			if brick != null:
				brick.hidden = false
		batch.revealed = upto
		_draw_first(batch, batch.shown + upto)
	if rank >= _reveal_order.size() - 1:
		_stop_reveal()


## Everything on show again, however far the reveal had got.
func end_reveal() -> void:
	_stop_reveal()


## A change to a batch whose bricks are being revealed in order: the order
## would no longer hold, so the reveal ends first, everything shown. A change
## anywhere else leaves it playing — the ground laid wider under a design
## that outgrew it, the moment it was built, ended every big one at once.
func _touching(batch: Batch) -> void:
	if not _reveal_order.is_empty() and _revealing.has(batch):
		_stop_reveal()


func _touching_brick(brick_id: int) -> void:
	if _reveal_order.is_empty():
		return
	for key: String in _brick_batches.get(brick_id, PackedStringArray()):
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)


func _stop_reveal() -> void:
	_reveal_key = -1
	if _reveal_order.is_empty():
		return
	for batch: Batch in _revealing:
		_draw_first(batch, batch.brick_ids.size())
		batch.ranks = PackedInt64Array()
		batch.shown = 0
		batch.revealed = 0
		batch.buffer = PackedFloat32Array()
	# Written whole for the reveal, x-ray's ghosts and all, and the cut not
	# made: split again.
	if not _xray.is_empty() or _cut_on:
		for key: String in _batches:
			if _revealing.has(_batches[key]):
				_mark_dirty(key)
	for brick_id: int in _reveal_rank:
		var brick: Brick = _bricks.get(brick_id)
		if brick != null:
			brick.hidden = false
	_revealing.clear()
	_reveal_rank.clear()
	_reveal_order = PackedInt64Array()
	reveal_ended.emit()


## A batch written whole, in the order of its brick_ids, hidden bricks and
## all, with only those on show drawn.
func _write_in_order(batch: Batch, key: String) -> void:
	var count: int = batch.brick_ids.size()
	_fresh_slots(batch, count)
	var surface_color: int = _surface_colour(batch, key.split(":")[1].to_int())
	# The build going up is the model whole: x-ray's ghosts are drawn solid
	# and the cut is not made until it ends (_stop_reveal splits them off
	# again).
	_write_xray(batch, [], surface_color)
	_write_through(batch, [], surface_color)
	_write_shade(batch, [], surface_color)
	batch.reaches = PackedFloat32Array()
	batch.cut_slots = PackedInt32Array()
	# Packed here and handed over in one call, and kept: a step of the step
	# player changes a few bricks' colours in it and hands it over again
	# (set_faded_in_order), where writing a slot in place is never drawn
	# in a browser (_fresh_slots).
	var buffer := PackedFloat32Array()
	buffer.resize(count * STRIDE)
	var bounds := AABB()
	var mesh_box: AABB = batch.multimesh.mesh.get_aabb()
	for slot: int in count:
		var brick: Brick = _bricks[batch.brick_ids[slot]]
		var at: Transform3D = drawn_at(brick)
		_pack(buffer, slot, at, brick, surface_color)
		var box: AABB = at * mesh_box
		bounds = box if slot == 0 else bounds.merge(box)
	# The count first: raised after, it writes the slots in place
	# (draw_first).
	batch.multimesh.visible_instance_count = batch.shown
	batch.multimesh.buffer = buffer
	batch.buffer = buffer
	batch.surface_color = surface_color
	# Bounds for all of them, shown or to come, so the batch is not culled
	# as it grows.
	_set_bounds(batch, bounds)


## Turn the whole model a quarter turn about its own centre.
##
## Not the same thing as orbiting the camera, which changes where you
## stand rather than which way the model faces. This is picking the build
## up off the table and putting it back down the other way round, and it
## has to keep the lattice honest: every brick moves to a cell, not to
## somewhere near one.
##
## Returns the placements so the caller can rebuild its own lattice from
## them, because the world does not own that.
func rotate_model(quarter_turns: int, keep: Dictionary = {}) -> Array:
	var turns: int = posmod(quarter_turns, 4)
	if turns == 0 or brick_count() == 0:
		return []
	if editing == 0 and document != null:
		ModelDocument.trip_outside(self, "a turn of the model", 0)
	# What is in hand goes back where it stood first, and turns with the rest.
	# Turned in hand, it went into the lattice still held, and Escape or an
	# Undo of its put-down put it back where it stood before the turn, against
	# a model that had turned (figreview3 F2).
	for held: int in _in_hand.keys():
		_hand_change(held, "move")
	_stop_reveal()
	revision += 1
	model_revision += 1
	shape_revision += 1
	unrecorded += 1
	if is_inside_tree():
		Wake.all("world")
	_spans.clear()

	# Turn about the centre of the footprint, snapped to the stud grid so
	# a model on the lattice stays on it.
	var box: AABB = model_bounds()
	var pivot := Vector3(
		round(box.get_center().x / BrickLattice.STUD) * BrickLattice.STUD,
		0.0,
		round(box.get_center().z / BrickLattice.STUD) * BrickLattice.STUD)
	# Snapped here, once, rather than on every result.
	#
	# Built from trig a quarter turn is a hair off exact, and four of
	# them walked a model off the grid — so the composed basis used to
	# be snapped instead. That cured the drift and flattened every part
	# that was not square to the grid to begin with. An .ldr written
	# anywhere else can carry any rotation at all and the reader parses
	# it, so one press of Q straightened every angled part in an
	# imported model, silently and with no way back but undo.
	#
	# Snapping the turn makes it exactly integer. Composing it drifts by
	# nothing, and a part at thirty degrees stays at thirty degrees.
	var turn: Basis = BrickLattice.snap_basis(
		Basis(Vector3.UP, turns * PI * 0.5))

	var moved: Array = []
	for brick_id: int in _bricks.keys():
		if keep.has(brick_id) or _ghosts.has(brick_id):
			continue
		var brick: Brick = _bricks[brick_id]
		var offset: Vector3 = brick.transform.origin - pivot
		var at := Transform3D(
			turn * brick.transform.basis, pivot + turn * offset)
		# Exact already: the turn is whole numbers and the pivot is on a
		# stud, so a part on the lattice lands on the lattice. Only the
		# float dust is taken off, to the 1/10000 LDU a file keeps.
		#
		# This used to floor every origin onto a cell, which is the
		# basis bug of the paragraph above over again for positions: a
		# part that was never on the 2 LDU lattice was moved onto it. A
		# minifigure is nine such parts — an arm 15.552 out from its
		# torso — and one press of Q moved its arms up to 2 LDU off its
		# shoulders and its hands out of its arms.
		at.origin = at.origin.snapped(Vector3.ONE * 0.0001)
		moved.append({"id": brick_id, "part": brick.part_id,
			"colour": brick.color_code, "at": at})
		if not (_ledgers.is_empty() and _at_work.is_empty()):
			_ledger_note(brick_id)
		brick.transform = at
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			_mark_dirty(key)
	return moved


# -- seeing inside: the cut-away and x-ray -------------------------------------
#
# Both change the picture and nothing else, as hiding does: the bricks, the
# history and whatever is worked out from them are untouched. A world made to
# be photographed — the booklet's, the assistant's — never has either, which
# is how the booklet ignores them. SeeInside (src/ui/see_inside.gd) drives
# them, and keeps the pointer's lattice in step.
#
# Both are made to be quick on a set-sized model (Orthanc, 8,785 parts).
#
# The cut sorts every brick by where it is against the plane. A brick wholly
# on the near side is drawn as if there were no cut, by its batch, with the
# plain shader and its early depth test. A brick wholly past the plane is not
# drawn. Only the bricks the plane goes through are drawn with a shader that
# cuts, from a MultiMesh of each batch's own (Batch.through). The shader that
# cuts has to discard, which loses the early depth test: given the whole of a
# tower cut through the middle, a software renderer shaded every floor under
# the eye before the depth test threw them away, and a close view of Orthanc
# took minutes a frame. Each batch's bricks are written nearest the near side
# first, so those wholly on it are the first so many: moving the plane changes
# a count, and writes again only the few bricks it went through. X-ray writes
# each batch once when it is turned on, its ghosts into a MultiMesh of their
# own beside the batch's.


const SEE_THROUGH := preload("res://src/render/see_through.gdshader")

## The cut variant of each plastic shader, by the one it replaces. Opaque
## one-sided and two-sided plastic share one, told apart by its cut_cap
## (_cut_into): one program less for a browser to link at the first cut.
static var _to_cut: Dictionary = {}

var _cut_on: bool = false
var _cut_plane: Plane = Plane()
var _cut_ghosts: bool = false
## The box, sphere or cylinder cutting instead of the plane, or null.
var _cut_shape: CutShape = null
## For a probe: the cut's faces drawn magenta, other inside faces green.
var _cut_marks: bool = false
## Each brick's reach along the cut's normal, by id: Vector2(nearest,
## furthest) of its box, measured as the plane's d is; under a shape, the
## box itself. Worked out when a brick is first sorted, and again after it
## moves.
var _spans: Dictionary = {}
## Bricks x-ray draws see-through, by id.
var _xray: Dictionary = {}
var _xray_material: ShaderMaterial = null
var _beyond_material: ShaderMaterial = null


static func _cut_variants() -> void:
	if not _to_cut.is_empty():
		return
	_to_cut = {
		SHADERS["opaque"]: preload("res://src/render/plastic_cut.gdshader"),
		SHADERS["opaque_two_sided"]: preload("res://src/render/plastic_cut.gdshader"),
		SHADERS["trans"]: preload("res://src/render/plastic_trans_cut.gdshader"),
		SHADERS["trans_two_sided"]:
			preload("res://src/render/plastic_trans_two_sided_cut.gdshader"),
		PartPrints.PRINT_SHADERS[false]: preload("res://src/render/plastic_print_cut.gdshader"),
		PartPrints.PRINT_SHADERS[true]: preload("res://src/render/plastic_print_cut.gdshader"),
	}


## Cut the picture at [param plane]: the plastic on the side its normal
## points to is not drawn, and the faces the plane cuts through are drawn as
## faces. With [param ghosts], what is cut away is left as a faint ghost of
## itself. Off with [param on] false.
func set_cut(on: bool, plane: Plane = Plane(), ghosts: bool = false) -> void:
	var was_on: bool = _cut_on
	var was: Plane = _cut_plane
	var had_ghosts: bool = _cut_ghosts
	var was_shape: bool = _cut_shape != null
	_cut_on = on
	_cut_plane = plane
	_cut_ghosts = on and ghosts
	_cut_shape = null
	if on != was_on or (on and (was_shape or not plane.normal.is_equal_approx(was.normal)
			or _cut_ghosts != had_ghosts)):
		# Every brick sorted afresh.
		_spans.clear()
		for key: String in _batches:
			_touching(_batches[key])
			_mark_dirty(key)
	elif on and not is_equal_approx(plane.d, was.d):
		# Moved along its normal. Each batch is in order of how far its
		# bricks reach, so those wholly on the near side are the first so
		# many: a count changed. The bricks it now goes through are found by
		# two searches, and written again only where they changed. A batch
		# waiting to be written whole is left to that.
		_stop_reveal()
		for key: String in _batches:
			var batch: Batch = _batches[key]
			if _dirty.has(key) or batch.reaches.is_empty():
				continue
			draw_first(batch.multimesh, batch.reaches.bsearch(plane.d, false))
			var slots: PackedInt32Array = _cut_slots(batch)
			if slots != batch.cut_slots:
				batch.cut_slots = slots
				_write_cut_slots(batch, _surface_colour(batch, key.split(":")[1].to_int()))
	_cut_follows()
	_see_through_follows()


## Cut the picture by [param shape], a box, a sphere or a cylinder: the
## plastic inside it is not drawn, and the faces it cuts through are drawn
## filled. With [param ghosts], what it takes away is left as a ghost of
## itself. [method set_cut] ends it, or cuts by a plane again.
##
## A shape is pushed and pulled a plate at a time (SeeInside), not dragged
## through every LDU as the plane is, so each change sorts the bricks
## against it again; a batch is written again only when a brick of it
## changed sides.
func set_cut_shape(shape: CutShape, ghosts: bool = false) -> void:
	var was: CutShape = _cut_shape if _cut_on else null
	var had_ghosts: bool = _cut_ghosts
	_cut_on = true
	# A copy: what the caller does with its own after is not the cut.
	_cut_shape = CutShape.new(shape.kind, shape.room)
	_cut_ghosts = ghosts
	if was == null or ghosts != had_ghosts:
		# Every brick sorted afresh.
		_spans.clear()
		for key: String in _batches:
			_touching(_batches[key])
			_mark_dirty(key)
	elif was.kind != shape.kind or was.room != shape.room:
		_stop_reveal()
		for key: String in _batches:
			var batch: Batch = _batches[key]
			if _dirty.has(key) or batch.reaches.is_empty():
				continue
			for slot: int in batch.order.size():
				var brick: Brick = _bricks.get(batch.order[slot])
				if brick == null or _side_of_brick(brick) != int(batch.reaches[slot]):
					_mark_dirty(key)
					break
	_cut_follows()
	_see_through_follows()


## The cut's uniforms on each batch's material that cuts.
func _cut_follows() -> void:
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.through != null:
			_cut_into(batch.through.material_override as ShaderMaterial)


func _cut_into(material: ShaderMaterial) -> void:
	CutShape.set_into(material, _cut_plane, _cut_shape)
	material.set_shader_parameter("cut_marks", 1 if _cut_marks else 0)


## For a probe: the cut's faces drawn magenta and any other inside face of
## a part where the cut goes through it green, so a picture says which is
## which.
func set_cut_marks(on: bool) -> void:
	_cut_marks = on
	_cut_follows()


func is_cut() -> bool:
	return _cut_on


## The box, sphere or cylinder the picture is cut by, or null: none, or the
## plane ([method cut_plane]).
func cut_shape() -> CutShape:
	return _cut_shape if _cut_on else null


## The plane the picture is cut at; meaningless while [method is_cut] is false.
func cut_plane() -> Plane:
	return _cut_plane


## Whether what the cut takes away is left as a ghost.
func cut_leaves_ghosts() -> bool:
	return _cut_ghosts


## Which side of the cut a brick is: -1 wholly on the near side, 1 wholly
## past the plane, 0 across it.
func _side_of_brick(brick: Brick) -> int:
	if _cut_shape != null:
		var box: Variant = _spans.get(brick.id)
		if box == null:
			var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
			box = brick.transform * (mesh.bounds if mesh != null else AABB())
			_spans[brick.id] = box
		return _cut_shape.side_of(box)
	var span: Variant = _spans.get(brick.id)
	if span == null:
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
		var box: AABB = brick.transform * (part.bounds if part != null else AABB())
		var middle: float = _cut_plane.normal.dot(box.get_center())
		var reach: float = (box.size * 0.5).dot(_cut_plane.normal.abs())
		span = Vector2(middle - reach, middle + reach)
		_spans[brick.id] = span
	if (span as Vector2).x > _cut_plane.d:
		return 1
	if (span as Vector2).y <= _cut_plane.d:
		return -1
	return 0


## A batch's solid bricks under a cut: every one into the batch's own
## MultiMesh, nearest first along the cut's normal, of which only those
## wholly on the near side are drawn — the first so many, the count
## returned — and those the plane goes through into the MultiMesh that cuts.
func _write_cut(batch: Batch, solid: Array, surface_color: int) -> int:
	# Sorted by a packed key — the reach, to 1/128 LDU, then the brick's
	# place in the list — which sorts natively: a sort with a callable
	# took most of the time of turning a cut on.
	var keys := PackedFloat64Array()
	keys.resize(solid.size())
	for n: int in solid.size():
		var side: int = _side_of_brick(solid[n])
		if _cut_shape != null:
			# Under a shape, by side: outside, across, inside.
			keys[n] = float(side + 1) * 1048576.0 + n
			continue
		var reach: float = (_spans[(solid[n] as Brick).id] as Vector2).y
		keys[n] = floorf(reach * 128.0) * 1048576.0 + n
	keys.sort()
	var reaches := PackedFloat32Array()
	var nears := PackedFloat32Array()
	var order := PackedInt64Array()
	reaches.resize(solid.size())
	nears.resize(solid.size())
	order.resize(solid.size())
	var extent: float = 0.0
	for slot: int in keys.size():
		var brick: Brick = solid[int(fposmod(keys[slot], 1048576.0))]
		_write_instance(batch, slot, brick, surface_color)
		order[slot] = brick.id
		if _cut_shape != null:
			var side: float = floorf(keys[slot] / 1048576.0) - 1.0
			reaches[slot] = side
			nears[slot] = side
			continue
		var span: Vector2 = _spans[brick.id]
		reaches[slot] = span.y
		nears[slot] = span.x
		extent = maxf(extent, span.y - span.x)
	batch.reaches = reaches
	batch.nears = nears
	batch.order = order
	batch.extent = extent
	batch.cut_slots = _cut_slots(batch)
	_write_cut_slots(batch, surface_color)
	var outside: int = reaches.bsearch(-0.5 if _cut_shape != null else _cut_plane.d, false)
	var shaded: Array = []
	if _cut_shape != null:
		for slot: int in range(outside, order.size()):
			shaded.append(_bricks[order[slot]])
	_write_shade(batch, shaded, surface_color)
	return outside


## The slots of a batch's bricks the plane goes through (and, leaving ghosts,
## those past it). In order of how far they reach, those are the ones past
## the near side's count and no further than the batch's longest brick past
## the plane, so they are found without looking at the rest.
func _cut_slots(batch: Batch) -> PackedInt32Array:
	if _cut_shape != null:
		# Those across it, and leaving ghosts those inside too.
		var out_of: int = batch.reaches.bsearch(-0.5, false)
		var upto: int = batch.reaches.size() if _cut_ghosts \
			else batch.reaches.bsearch(0.5, false)
		var across := PackedInt32Array()
		for slot: int in range(out_of, upto):
			across.append(slot)
		return across
	var at: float = _cut_plane.d
	var start: int = batch.reaches.bsearch(at, false)
	var stop: int = batch.reaches.size() if _cut_ghosts \
		else batch.reaches.bsearch(at + batch.extent + 0.001, false)
	var out := PackedInt32Array()
	for slot: int in range(start, stop):
		if _cut_ghosts or batch.nears[slot] <= at:
			out.append(slot)
	return out


func _write_cut_slots(batch: Batch, surface_color: int) -> void:
	var through: Array = []
	for slot: int in batch.cut_slots:
		through.append(_bricks[batch.order[slot]])
	_write_through(batch, through, surface_color)


## A batch's bricks the plane goes through, written into their own MultiMesh
## drawn with the shader that cuts, and the ghost of what the cut takes away
## from the same MultiMesh; or both let go when there are none.
func _write_through(batch: Batch, bricks: Array, surface_color: int) -> void:
	if bricks.is_empty():
		if batch.through != null:
			batch.through.queue_free()
			batch.through = null
			batch.beyond = null
		return
	if batch.through == null:
		_cut_variants()
		var made := MultiMesh.new()
		made.transform_format = MultiMesh.TRANSFORM_3D
		made.use_colors = true
		made.use_custom_data = true
		made.mesh = batch.multimesh.mesh
		batch.through = MultiMeshInstance3D.new()
		batch.through.multimesh = made
		# The batch's own material — its part's box, its print — with the
		# shader that cuts.
		var material: ShaderMaterial = (batch.instance.material_override as ShaderMaterial) \
			.duplicate()
		var cutting: Shader = _to_cut.get(material.shader)
		if cutting != null:
			material.shader = cutting
		# A back face is the cut's face only where the part has an outside.
		material.set_shader_parameter("cut_cap", not batch.two_sided)
		_cut_into(material)
		batch.through.material_override = material
		batch.instance.add_child(batch.through)
	# Under a shape the whole of each part casts its shadow (Batch.shade);
	# under the plane, what is left of it, as the cut-away always has.
	batch.through.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
		if _cut_shape != null else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _cut_ghosts and batch.beyond == null:
		batch.beyond = MultiMeshInstance3D.new()
		batch.beyond.multimesh = batch.through.multimesh
		batch.beyond.material_override = _see_through(true)
		batch.beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.through.add_child(batch.beyond)
	elif not _cut_ghosts and batch.beyond != null:
		batch.beyond.queue_free()
		batch.beyond = null
	var multimesh: MultiMesh = batch.through.multimesh
	# Fresh slots, for the reason _fresh_slots gives.
	multimesh.instance_count = 0
	multimesh.instance_count = bricks.size()
	var bounds := AABB()
	for slot: int in bricks.size():
		var brick: Brick = bricks[slot]
		_write_instance(batch, slot, brick, surface_color, multimesh)
		var box: AABB = drawn_at(brick) * multimesh.mesh.get_aabb()
		bounds = box if slot == 0 else bounds.merge(box)
	batch.through.custom_aabb = bounds
	if batch.beyond != null:
		batch.beyond.custom_aabb = bounds


## A batch's bricks a box, a sphere or a cylinder goes into, written whole
## into a MultiMesh that only casts their shadows (Batch.shade); or that let
## go when there are none. Taking a car's roof off to see its seats changes
## what is seen through the hole, and nothing round it: not the shadow the
## roof throws on the bonnet and the ground.
func _write_shade(batch: Batch, bricks: Array, surface_color: int) -> void:
	if bricks.is_empty():
		if batch.shade != null:
			batch.shade.queue_free()
			batch.shade = null
		return
	if batch.shade == null:
		var made := MultiMesh.new()
		made.transform_format = MultiMesh.TRANSFORM_3D
		made.use_colors = true
		made.use_custom_data = true
		made.mesh = batch.multimesh.mesh
		batch.shade = MultiMeshInstance3D.new()
		batch.shade.multimesh = made
		batch.shade.material_override = batch.instance.material_override
		batch.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		batch.instance.add_child(batch.shade)
	var multimesh: MultiMesh = batch.shade.multimesh
	multimesh.instance_count = 0
	multimesh.instance_count = bricks.size()
	var bounds := AABB()
	for slot: int in bricks.size():
		var brick: Brick = bricks[slot]
		_write_instance(batch, slot, brick, surface_color, multimesh)
		var box: AABB = drawn_at(brick) * multimesh.mesh.get_aabb()
		bounds = box if slot == 0 else bounds.merge(box)
	batch.shade.custom_aabb = bounds


## Draw these bricks see-through and every other as it is, so what they
## hide can be seen; an empty set is x-ray off. Each batch with a brick
## changing sides is written again, once, at the end of the frame.
func set_xray(see_through: Dictionary) -> void:
	var changed: Dictionary = {}
	for brick_id: int in _xray:
		if not see_through.has(brick_id):
			changed[brick_id] = true
	for brick_id: int in see_through:
		if not _xray.has(brick_id):
			changed[brick_id] = true
	_xray = see_through.duplicate()
	var keys: Dictionary = {}
	for brick_id: int in changed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)
	_see_through_follows()


## The bricks x-ray draws see-through.
func xray_ids() -> Dictionary:
	return _xray


## Bricks drawn faded, by id: in the step player (BuildMode), what is
## already built, so the step's new parts are the ones in full colour.
##
## Washed pale and still solid, rather than x-ray's see-through ghosts. A
## ghost is a few percent of fill and an edge: drawn under a step's new
## parts it left them floating, with nothing to say what they go on. A
## booklet draws the model built so far whole; drawn pale, it is there to
## find the place by and is not what the eye lands on.
var _faded: Dictionary = {}

## How far a faded brick's colour goes towards [constant FADED_TO].
const FADING := 0.62
const FADED_TO := Color(0.86, 0.87, 0.89)


## Draw these bricks faded and every other in its own colour; an empty set
## is none faded. Each batch with a brick changing is written again, once,
## at the end of the frame, as for x-ray.
func set_faded(ids: Dictionary) -> void:
	var changed: Dictionary = {}
	for brick_id: int in _faded:
		if not ids.has(brick_id):
			changed[brick_id] = true
	for brick_id: int in ids:
		if not _faded.has(brick_id):
			changed[brick_id] = true
	_faded = ids.duplicate()
	var keys: Dictionary = {}
	for brick_id: int in changed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


## While the world shows an order a count at a time ([method reveal_upto]):
## these bricks drawn faded (id -> true) or in their own colours (id ->
## false), each written in its slot of the buffer its batch was written
## with, and each batch that holds one handed that buffer again — nothing
## else rewritten and the reveal going on. A page of the step player fades
## the page before's parts, not the model: set_faded asked every brick and
## rewrote every batch holding one that changed, the reveal ended. False,
## with nothing changed, for a brick that is not in the order or a batch
## not written in it: the caller then uses set_faded.
func set_faded_in_order(changes: Dictionary) -> bool:
	if _reveal_order.is_empty() or _rebuild_queued:
		return false
	for brick_id: int in changes:
		if not _reveal_rank.has(brick_id):
			return false
		for key: String in _brick_batches.get(brick_id, NO_KEYS):
			var batch: Batch = _batches.get(key)
			if batch == null or batch.ranks.is_empty() \
					or batch.buffer.size() != batch.brick_ids.size() * STRIDE:
				return false
	var touched: Dictionary = {}
	for brick_id: int in changes:
		var fade: bool = changes[brick_id]
		if fade == _faded.has(brick_id):
			continue
		if fade:
			_faded[brick_id] = true
		else:
			_faded.erase(brick_id)
		var brick: Brick = _bricks[brick_id]
		var rank: int = _reveal_rank[brick_id]
		for key: String in _brick_batches.get(brick_id, NO_KEYS):
			var batch: Batch = _batches[key]
			# The batch's bricks of the order follow those shown from the
			# start, by their place in it.
			var slot: int = batch.shown + batch.ranks.bsearch(rank)
			_pack_colour(batch.buffer, slot * STRIDE,
				_shown_colour(brick, _brick_colour(brick, batch.surface_color)))
			touched[batch] = true
	for batch: Batch in touched:
		# Into a buffer of its own, not the one drawn from written over: in
		# a browser what is written over in place is not drawn
		# (_fresh_slots), and the pages came up with what was built before
		# drawn dark where it should be faded, now and then.
		_fresh_slots(batch, batch.brick_ids.size())
		batch.multimesh.visible_instance_count = batch.shown + batch.revealed
		batch.multimesh.buffer = batch.buffer
	return true


func faded_ids() -> Dictionary:
	return _faded


## Bricks drawn tinted towards a colour: id -> Color. Tools, Check stability
## tints the stud joints carrying most against what their studs hold
## (Balance). An empty set is none.
var _tinted: Dictionary = {}
const TINTING := 0.7


func set_tinted(ids: Dictionary) -> void:
	var changed: Dictionary = {}
	for brick_id: int in _tinted:
		if not ids.has(brick_id) or ids[brick_id] != _tinted[brick_id]:
			changed[brick_id] = true
	for brick_id: int in ids:
		if not _tinted.has(brick_id):
			changed[brick_id] = true
	_tinted = ids.duplicate()
	var keys: Dictionary = {}
	for brick_id: int in changed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


func tinted_ids() -> Dictionary:
	return _tinted


## View, Weak joints (docs/NEXTGEN.md, "Alive": a stability view that shows
## weak joints as you build, not after): the parts on a joint that is weak
## right now, id -> Color, drawn a little towards it, so the model keeps its
## own colours and the weak places read as warm. Under every other view's
## colour: Check stability's tint and Stud directions' paint draw over it,
## and View, Stress over all. For the picture only, as x-ray's ghosts are.
## Set after each weighing (Main._tint_weak), never on a frame of its own;
## only the batches of the parts whose tint changed are written again.
var _weak: Dictionary = {}
const WEAKENING := 0.38


func set_weak(ids: Dictionary) -> void:
	var keys: Dictionary = {}
	for brick_id: int in _weak:
		if not ids.has(brick_id) or ids[brick_id] != _weak[brick_id]:
			for key: String in _brick_batches.get(brick_id, NO_KEYS):
				keys[key] = true
	for brick_id: int in ids:
		if not _weak.has(brick_id):
			for key: String in _brick_batches.get(brick_id, NO_KEYS):
				keys[key] = true
	_weak = ids.duplicate()
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


func weak_ids() -> Dictionary:
	return _weak


## View, Stud directions (StudMap, APP_UX5 seeing2): bricks drawn wholly in
## a colour of their own, id -> Color, every surface of them, x-ray's ghosts
## too, over faded and tinted; View, Stress draws over it. For the picture
## only, as x-ray's ghosts are: a brick keeps its paint, the history no step
## and [member revision] its count. An empty set is none.
var _painted: Dictionary = {}


func set_painted(ids: Dictionary) -> void:
	var changed: Dictionary = {}
	for brick_id: int in _painted:
		if not ids.has(brick_id) or ids[brick_id] != _painted[brick_id]:
			changed[brick_id] = true
	for brick_id: int in ids:
		if not _painted.has(brick_id):
			changed[brick_id] = true
	_painted = ids.duplicate()
	var keys: Dictionary = {}
	for brick_id: int in changed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


func painted_ids() -> Dictionary:
	return _painted


## View, Stress (StressView): while it is on, every brick drawn in its own
## colour faded, but those it names (id -> Color), tinted towards that
## colour: red or amber, by how near its weakest joint is to letting go. For
## the picture only, as x-ray's ghosts are: a brick keeps its paint, the
## history no step and [member revision] its count.
var _stress_on: bool = false
var _stressed: Dictionary = {}
const STRESSING := 0.85


## Turn the stress view on or off, and say which bricks it tints. Turned on
## or off, every batch is written again, once, at the end of the frame; with
## it on, only the batches of the bricks whose tint changed.
func set_stress(on: bool, tints: Dictionary = {}) -> void:
	var changed: Dictionary = {}
	if on != _stress_on:
		changed = _bricks
	else:
		for brick_id: int in _stressed:
			if not tints.has(brick_id) or tints[brick_id] != _stressed[brick_id]:
				changed[brick_id] = true
		for brick_id: int in tints:
			if not _stressed.has(brick_id):
				changed[brick_id] = true
	_stress_on = on
	_stressed = tints.duplicate() if on else {}
	var keys: Dictionary = {}
	for brick_id: int in changed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


func is_stressed() -> bool:
	return _stress_on


func stressed_ids() -> Dictionary:
	return _stressed


## Bricks drawn somewhere other than where they stand: id -> Transform3D.
## Tools, Simulate mechanism turns a gear train with these (SimulatePanel):
## what is drawn moves and the model does not. A brick keeps its transform,
## the lattice its cells, the history no step and [member revision] its
## count, so nothing that reads the model — a save, the autosave, undo, the
## assistant — sees the turn. An empty set draws every brick where it stands.
var _drawn: Dictionary = {}


func set_drawn(placed: Dictionary) -> void:
	var keys: Dictionary = {}
	for brick_id: int in _drawn:
		if not placed.has(brick_id):
			for key: String in _brick_batches.get(brick_id, PackedStringArray()):
				keys[key] = true
	for brick_id: int in placed:
		for key: String in _brick_batches.get(brick_id, PackedStringArray()):
			keys[key] = true
	_drawn = placed.duplicate()
	for key: String in keys:
		var batch: Batch = _batches.get(key)
		if batch != null:
			_touching(batch)
			_mark_dirty(key)


func drawn_ids() -> Dictionary:
	return _drawn


## Where a brick is drawn: where it stands, unless [method set_drawn] moved
## its picture.
func drawn_at(brick: Brick) -> Transform3D:
	return _drawn.get(brick.id, brick.transform)


## Where a brick stands in the model as built: where it is, unless it is in
## a section broken out ([member broken_out]), whose parts are where they were
## pulled from — exactly, for a part not moved since, by its offset taken
## off for one put in or moved while it was out. What a file is written
## with (ModelStore).
func home_of(brick: Brick) -> Transform3D:
	if broken_out.is_empty():
		return brick.transform
	var section: Variant = out_parts().get(brick.id)
	if section == null:
		return brick.transform
	return home_for(brick.transform, broken_out[section], brick.id)


## How far each part of a section broken out stands from where it goes in
## the model as built: brick id -> the section's offset, of those parts
## alone, none when no section is out. Its home less the offset is where
## [method home_of] has it, to the hundredth of an LDU (the stored place, for
## a part not moved since). What a reader of the whole model at each change
## reads beside the parts themselves (ModelSize.of_model, the status bar's,
## every pick-up and put-down): twinning every part at its home
## (bricks_as_built) cost 214 ms of each edit on Orthanc while one was out,
## 23 ms with none (sectrev2 F1).
func out_offsets() -> Dictionary:
	if broken_out.is_empty():
		return {}
	_out_current()
	return _out_kept[4]


## The parts in a section broken out: brick id -> the key in [member
## broken_out] of the first section that has it, by its number in the
## section's home or by its path within the section's ([method home_of]).
func out_parts() -> Dictionary:
	if broken_out.is_empty():
		return {}
	_out_current()
	return _out_kept[3]


## [[method out_parts], [method out_offsets]] as one, each the same
## Dictionary until either changes; [] with none out. What the lattice reads
## at each placement for where the sections out go back to
## (BrickLattice.kept_from).
func out_homes() -> Array:
	if broken_out.is_empty():
		return []
	_out_current()
	return [_out_kept[3], _out_kept[4]]


## [method out_parts] and [method out_offsets], found again when out of
## date: kept until a path is written (Brick.group, Brick.unit: [member
## paths_written]), a section goes out or back or slides on (each record is
## replaced whole, never changed), or the model is cleared. A part put down,
## moved, painted or taken off changes none of it. Found again at each call,
## the path of every part was read and matched at each part's home_of, ~1.5
## µs each, 15 ms of Orthanc's on every change. On the window's thread, as
## the model is: a copy (copy_at_home, copy_for_reading) has none out.
func _out_current() -> void:
	# Asked once a part by a copy at home (copy_paced: 10,105 on Orthanc), so
	# its check makes nothing: no list of the sections.
	if _out_kept.size() == 5 and int(_out_kept[0]) == paths_written \
			and int(_out_kept[1]) == _generation and (_out_kept[2] as Array).size() == broken_out.size():
		var kept_records: Array = _out_kept[2]
		var same: bool = true
		var at: int = 0
		for section: String in broken_out:
			var kept: Array = kept_records[at]
			if kept[0] != section or not is_same(kept[1], broken_out[section]):
				same = false
				break
			at += 1
		if same:
			return
	var sections: Array = broken_out.keys()
	var records: Array = []
	var homes: Array = []
	# Assemblies.within, its "path/" made once a section, not once a part.
	var inside: PackedStringArray = []
	for section: String in sections:
		records.append([section, broken_out[section]])
		homes.append((broken_out[section] as Dictionary).get("home", {}))
		inside.append(section + "/")
	var out: Dictionary = {}
	for brick_id: int in _bricks:
		var path: String = Assemblies.path_of(_bricks[brick_id])
		for n: int in sections.size():
			if (homes[n] as Dictionary).has(brick_id) or (not path.is_empty()
					and (path == sections[n] or path.begins_with(inside[n]))):
				out[brick_id] = sections[n]
				break
	# And a part of one's home taken off since: put back by an undo, it is
	# that section's again before any path of it is written.
	for n: int in sections.size():
		for brick_id: int in (homes[n] as Dictionary):
			if not out.has(brick_id) and not _bricks.has(brick_id):
				out[brick_id] = sections[n]
	var offsets: Dictionary = {}
	for brick_id: int in out:
		offsets[brick_id] = (broken_out[out[brick_id]] as Dictionary).get("offset", Vector3.ZERO)
	_out_kept = [paths_written, _generation, records, out, offsets]


## Where a part of a section broken out goes back to: where it stood, to
## the bit, when it has not moved since; its offset back otherwise.
static func home_for(now: Transform3D, record: Dictionary, brick_id: int) -> Transform3D:
	var offset: Vector3 = record.get("offset", Vector3.ZERO)
	var home: Dictionary = record.get("home", {})
	if home.has(brick_id):
		var was: Transform3D = home[brick_id]
		if now.basis.is_equal_approx(was.basis) \
				and now.origin.distance_to(was.origin + offset) < 0.01:
			return was
	return now.translated(-offset)


## A colour as a faded brick is drawn in. Its alpha is kept: faded
## transparent plastic is still see-through.
static func faded(colour: Color) -> Color:
	var pale: Color = colour.lerp(FADED_TO, FADING)
	pale.a = colour.a
	return pale


## A batch's x-ray ghosts written into their own MultiMesh, or the MultiMesh
## let go when it has none.
func _write_xray(batch: Batch, ghosts: Array, surface_color: int) -> void:
	if ghosts.is_empty():
		if batch.xray != null:
			batch.xray.queue_free()
			batch.xray = null
		return
	if batch.xray == null:
		var made := MultiMesh.new()
		made.transform_format = MultiMesh.TRANSFORM_3D
		made.use_colors = true
		made.mesh = batch.multimesh.mesh
		batch.xray = MultiMeshInstance3D.new()
		batch.xray.multimesh = made
		batch.xray.material_override = _see_through(false)
		batch.xray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.instance.add_child(batch.xray)
	var multimesh: MultiMesh = batch.xray.multimesh
	# Fresh slots, for the reason _fresh_slots gives.
	multimesh.instance_count = 0
	multimesh.instance_count = ghosts.size()
	var bounds := AABB()
	for slot: int in ghosts.size():
		var brick: Brick = ghosts[slot]
		multimesh.set_instance_transform(slot, drawn_at(brick))
		var code: int = brick.color_code if surface_color == Lbm.COLOR_INHERIT \
			else surface_color
		multimesh.set_instance_color(slot, _painted.get(brick.id, library.color(code).shown))
		var box: AABB = drawn_at(brick) * multimesh.mesh.get_aabb()
		bounds = box if slot == 0 else bounds.merge(box)
	batch.xray.custom_aabb = bounds


## The see-through material, for x-ray's ghosts or for what the cut leaves
## as ghosts ([param beyond]); one of each per world.
func _see_through(beyond: bool) -> ShaderMaterial:
	var existing: ShaderMaterial = _beyond_material if beyond else _xray_material
	if existing != null:
		return existing
	var material := ShaderMaterial.new()
	material.shader = SEE_THROUGH
	material.set_shader_parameter("linearise", _linearise_colors())
	material.set_shader_parameter("beyond", beyond)
	# After the transparent plastic, which is behind or inside them.
	material.render_priority = 2
	if beyond:
		_beyond_material = material
	else:
		_xray_material = material
	_see_through_follows()
	return material


## The ghosts cut as the plastic is: x-ray's on the near side of the plane
## unless the cut leaves ghosts anyway, and the cut's own past it.
func _see_through_follows() -> void:
	if _xray_material != null:
		_xray_material.set_shader_parameter("cut_on", _cut_on and not _cut_ghosts)
		CutShape.set_into(_xray_material, _cut_plane, _cut_shape)
	if _beyond_material != null:
		_beyond_material.set_shader_parameter("cut_on", true)
		CutShape.set_into(_beyond_material, _cut_plane, _cut_shape)


func _set_bounds(batch: Batch, bounds: AABB) -> void:
	batch.instance.custom_aabb = bounds


# -- View › Edges and studs (APP_UX6 #19) -------------------------------------
#
# The seam along every part's edges, and the studs, each drawn or not. Only
# the window's world follows the View (Shell, kept by ViewPrefs). Every other
# world draws both, as the plastic is: a render's copy, the booklet's, the
# pictures a session is shown, a thumbnail. A person who turns the studs off
# to see the shapes still renders and prints the model they built.


## Whether the seam along every part's edges is drawn (plastic_body's
## seam_shown).
var edges_shown: bool = true
## Whether the studs are drawn: off, each part as StudsOff draws it, where
## it stands.
var studs_shown: bool = true


## The seam along the parts' edges drawn, or not a pixel of it.
func set_edges_shown(on: bool) -> void:
	if on == edges_shown:
		return
	edges_shown = on
	for key: String in _batches:
		var batch: Batch = _batches[key]
		_seam_into(batch.instance.material_override)
		# A cut's own copy of the material (_write_through) is made from the
		# batch's, and the x-ray's and the shadow's draw no seam of theirs.
		if batch.through != null:
			_seam_into(batch.through.material_override)


## The studs drawn, or each part drawn without them. Each batch is written
## again as a change to it would be, in slices where this world's rebuilds
## are, its part's surfaces made at that moment (StudsOff); a batch drawn as
## it was until then.
func set_studs_shown(on: bool) -> void:
	if on == studs_shown:
		return
	studs_shown = on
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.part != null and batch.multimesh.mesh != _mesh_as_viewed(batch):
			_touching(batch)
			_mark_dirty(key)


## A new batch drawn as the View draws the rest: its part kept for its
## studs, and the seam as it is set.
func _drawn_as_viewed(batch: Batch, part: Lbm.PartMesh, surface_index: int) -> void:
	batch.part = part
	batch.surface_index = surface_index
	if not edges_shown:
		_seam_into(batch.instance.material_override)
	_studs_into(batch)


func _seam_into(material: Material) -> void:
	var plastic := material as ShaderMaterial
	if plastic != null:
		plastic.set_shader_parameter("seam_shown", edges_shown)


## The surface [param batch] draws as the View has it: its part's own, or
## made without the studs.
func _mesh_as_viewed(batch: Batch) -> Mesh:
	if studs_shown or batch.part == null:
		return batch.part.surfaces[batch.surface_index] if batch.part != null \
			else batch.multimesh.mesh
	return StudsOff.surfaces(batch.part)[batch.surface_index]


## The batch's mesh, and its cut's, x-ray's and shadow's, made the one the
## View draws: when the batch is made, and when it is written whole
## (_rebuild_batch), which writes its twins again too. Its slots are let go
## of first: the engine reads a MultiMesh's slots back off the card to
## measure it when its mesh changes with slots in it.
func _studs_into(batch: Batch) -> void:
	if batch.part == null:
		return
	var mesh: Mesh = _mesh_as_viewed(batch)
	if batch.multimesh.mesh == mesh:
		return
	batch.multimesh.instance_count = 0
	batch.multimesh.mesh = mesh
	batch.triangles = _triangles_of(mesh as ArrayMesh)
	for twin: MultiMeshInstance3D in [batch.through, batch.xray, batch.shade]:
		if twin != null and twin.multimesh.mesh != mesh:
			twin.multimesh.instance_count = 0
			twin.multimesh.mesh = mesh
