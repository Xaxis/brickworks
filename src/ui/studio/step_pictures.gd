## Each step's picture for the Steps list (uxfixG, uxaudit4 #6), drawn as the
## booklet draws its steps: by the booklet's own camera (BookletStudio), the
## model so far from the booklet's angle, inked, its new parts as the booklet
## marks them, framed on what is built by then. Small, and only for the rows
## in sight, nearest first: the list asks for those ([method want]) as it is
## shown and scrolled, and a row is drawn again when its picture lands
## ([signal drawn]).
##
## The model is put on the booklet's stage in the plan's order
## (BookletStudio.stage), so the picture after any step is the first so many
## bricks and costs the same at step 1 as at step 100; only as many as the
## pictures wanted show, grown by doubling as later ones are wanted. Nothing is drawn with
## no window to draw in (headless), where each picture would be waited for in
## vain, as the page editor's are not (PageEditor._draw_pictures).
extends Node

## A step's picture landed: the row of step [param index] (its place in the
## plan) draws it.
signal drawn(index: int)

## The picture's side in pixels: the row shows it at 52 to 64 units, so it is
## sharp at a phone's or a desk's 2x as well.
const SIZE := 128
## How many pictures are drawn at once (BookletStudio.PICTURE_LANES).
const AT_ONCE := 4
## Of the picture's side, the most the model so far may take, a margin round it.
const FILLS := 0.88

var library: PartLibrary

var _studio: BookletStudio
var _stage: BookletStudio.Stage
## How many of the plan's bricks, from its first, are on [member _stage].
var _staged: int = 0
## What the pictures are of: [the world's instance, its revision], as the list
## keys its plan.
var _key: Array = []
## The plan's bricks in its order, read when it was given: [id, part, colour,
## transform] each, as BookletMaker stages them.
var _order: Array = []
## A step's place in the plan -> [its first brick's rank, its last's], from 1.
var _ranks: Array = []
var _cache: Dictionary = {}
## The last plan's pictures, shown while this one's are drawn (see [method use]).
var _stale: Dictionary = {}
## The steps whose pictures are being drawn now, for this plan.
var _shooting: Dictionary = {}
## Steps whose pictures are asked for and not yet begun, nearest the eye first.
var _wanted: Array[int] = []
var _drawing: int = 0
## Stages of plans since replaced, forgotten once no picture is drawn on them.
var _old: Array[BookletStudio.Stage] = []
## How many pictures have been drawn, for a check to read.
var made: int = 0


static func can_draw() -> bool:
	return DisplayServer.get_name() != "headless"


func _ready() -> void:
	set_process(false)


## The steps [param steps] of [param world], as [param key] names them: the
## bricks read now in the plan's order. The pictures of another plan are
## forgotten, and what is being drawn of it is let go as it lands.
func use(world: BrickWorld, steps: Array, key: Array) -> void:
	if key == _key:
		return
	_key = key
	# The last plan's pictures stand in while this one's are drawn, where it
	# has as many steps (a part nudged, a colour changed): every row went
	# empty at each change and waited for its picture again (uxaudit5 item 8).
	_stale = _cache if steps.size() == _ranks.size() else {}
	_cache = {}
	_shooting.clear()
	_wanted.clear()
	_order.clear()
	_ranks.clear()
	# Let go once nothing is being drawn on it: a picture under way reads it.
	if _stage != null:
		_old.append(_stage)
		_stage = null
	_staged = 0
	_let_go()
	var rank: int = 0
	# Where each callout's first step began: the step that puts its
	# sub-assembly on marks the whole of it new, as the booklet's arrow does,
	# not only the loose parts beside it (none, most often: uxaudit9 #6).
	var callout_from: Dictionary = {}
	for step: Variant in steps:
		var from: int = rank + 1
		var callout: int = int(step.get("callout"))
		if callout > 0 and int(step.get("callout_step")) > 0 and not callout_from.has(callout):
			callout_from[callout] = from
		elif callout > 0 and int(step.get("callout_step")) == 0:
			from = int(callout_from.get(callout, from))
		for brick_id: int in (step.get("brick_ids") as PackedInt64Array):
			var brick: BrickWorld.Brick = world.get_brick(brick_id)
			if brick == null or library.mesh_for(brick.part_id) == null:
				continue
			_order.append([brick_id, brick.part_id, brick.color_code, brick.transform])
			rank += 1
		_ranks.append([from, rank])


## Step [param index]'s picture, or the last plan's while it is being drawn
## ([member _stale]), or null.
func picture(index: int) -> Texture2D:
	return _cache.get(index, _stale.get(index))


## Draw the pictures of [param indices] (the rows in sight, nearest first)
## and no others still waiting: a fast scroll does not leave the screen being
## looked at behind every row scrolled past.
func want(indices: Array) -> void:
	_wanted.clear()
	if not can_draw():
		return
	for index: Variant in indices:
		var at: int = int(index)
		# Not one being drawn now: asked again by each scroll and resize, a
		# picture under way was drawn twice, and in a browser drawing in
		# software each is seconds (uxaudit5 item 8).
		if at >= 0 and at < _ranks.size() and not _cache.has(at) and not _shooting.has(at) \
				and int(_ranks[at][1]) > 0:
			_wanted.append(at)
	set_process(not _wanted.is_empty())


func _process(_delta: float) -> void:
	if _wanted.is_empty():
		set_process(false)
		return
	var need: int = _need()
	if _stage == null or _staged < need:
		# The studio made, the bricks staged and the first picture begun in one
		# frame: a frame each, the Booklet's first page waited three of them
		# (each 90 ms with the rest of its pages being laid out) for its quick
		# picture (reds12).
		if _studio == null:
			_studio = BookletStudio.new()
			_studio.library = library
			_studio.mark_new = true
			add_child(_studio)
		if _stage != null:
			_old.append(_stage)
			_stage = null
			_let_go()
		# The plan's first bricks, as many as the pictures wanted show, room to
		# grow doubled: staged whole, the corner shop's 797 bricks were most of
		# a second before its first step's picture of four, and many seconds in
		# a browser drawing in software (walkfix). A list scrolled to its end
		# stages its plan at most twice over.
		_staged = mini(_order.size(), maxi(need, _staged * 2))
		_stage = _studio.stage(_order.slice(0, _staged))
	# From the top as they come: the first alone, so the top row's picture
	# lands in the time of one, then as many at once as the lanes take; in a
	# browser one at a time, top down. The lanes draw in the same frames, so
	# four begun together landed together, four pictures' time after the list
	# opened: in a browser drawing in software every row of the corner shop
	# stood as the same grey brick for seconds (uxaudit7 #7). A card draws one
	# such picture in a frame.
	var most: int = AT_ONCE if made > 0 and not OS.has_feature("web") else 1
	while _drawing < most and not _wanted.is_empty():
		# A row past what is staged waits for the stage to grow (next frame).
		if int(_ranks[_wanted[0]][1]) > _staged:
			break
		_shoot(_wanted.pop_front())


## How many of the plan's bricks the next picture shows: up to the last brick
## of the first step wanted, the top row in sight. Staged for every row
## wanted, a screen below the list's foot as well, the top row's picture
## waited on bricks no row in sight shows (uxaudit9 #6: every row the same
## grey brick as the tab opened); the stage grows by doubling as later rows
## come, so it is made a few times over at most.
func _need() -> int:
	return int(_ranks[_wanted[0]][1]) if not _wanted.is_empty() else 0


func _shoot(index: int) -> void:
	_drawing += 1
	_shooting[index] = true
	var key: Array = _key
	var stage: BookletStudio.Stage = _stage
	var span: Array = _ranks[index]
	var upto: int = mini(int(span[1]), stage.boxes.size())
	var from: int = int(span[0])
	# Framed on what is built by the end of the step, as the booklet frames a
	# step on its page: the first step's few parts fill the picture as well.
	var built: Rect2 = BookletStudio.extent(stage.boxes.slice(0, upto), BookletStudio.FRONT)
	var across: float = maxf(maxf(built.size.x, built.size.y), 20.0)
	var view := BookletStudio.View.new(BookletStudio.FRONT, built.get_center(), SIZE * FILLS / across)
	var shot: BookletStudio.Shot = await _studio.shoot(stage, upto, from, view, Vector2i(SIZE, SIZE))
	await _studio.finished(shot)
	_drawing -= 1
	_let_go()
	if not _wanted.is_empty():
		set_process(true)
	if key != _key:
		return
	_shooting.erase(index)
	if shot.image == null:
		return
	# Clear round the model, on the row's tile in the theme's ground as the
	# parts browser's pictures are (StepsList.Row): laid on the booklet's
	# white page, each row was a sheet of paper in the dark theme (uxaudit6
	# #3). The booklet inks every edge, so a dark chassis keeps its outline.
	_cache[index] = ImageTexture.create_from_image(shot.image)
	made += 1
	drawn.emit(index)


func _let_go() -> void:
	if _drawing > 0 or _studio == null:
		return
	for old: BookletStudio.Stage in _old:
		_studio.forget(old)
	_old.clear()
