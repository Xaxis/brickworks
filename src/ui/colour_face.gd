class_name ColourFace
extends RefCounted
## One colour's face, drawn as what it is, for every colour grid in the app:
## the parts browser's palette and All colours (PartsBin.Swatch), the phone's
## Colour sheet, a minifig's colours, the inspector's and the dock's swatches
## (pictures of it) and Simple's dots. Drawn as design tools draw a colour:
##
##   see-through   its colour at its alpha over a fine white and grey check;
##   chrome, metallic paint, pearl
##                 a short gradient, light above and darker below, with a
##                 sheen across it (chrome's sharp, with a horizon, pearl's
##                 soft);
##   speckle       the base with its flecks; glitter its see-through face
##                 with bright flecks; opal milky with a sheen and specks;
##   rubber        its colour, as a plain one (matte has no look of its own
##                 in a square).
##
## The see-through ones were a 2x2 of a light and a dark grey under the
## colour: on the phone's big swatches four squares of two colours each, read
## as a broken picture (polish4, 12-08).
##
## Filled rectangles and nothing else (rects()): a polygon, a circle or a
## line between them breaks the 2D batch (PartsBin.Swatch says what that
## cost), and the same rectangles make the pictures (picture()).

const F := PartLibrary.BrickColor.Finish

## The checks behind a see-through colour: white and a light grey, as a
## design tool shows what is behind a colour with alpha.
const CHECK_LIGHT := Color(0.97, 0.97, 0.98)
const CHECK_DARK := Color(0.78, 0.79, 0.81)
## The meta a colour's picture carries, the colour it shows: the swatches
## (PartsDock.swatch_icon), a menu row's (the right-click menu's Paint) and a
## check's keyed rows. Whatever tints its pictures with its words' ink leaves
## one with it as it is: a button by its role (ColourOption, ColourButton,
## SwatchButton, white), a menu by BwMenu.tint. Tinted, the light theme's ink
## drew "Red" beside a square of RGB 12, 0, 0 (uxaudit10 #8).
const MARK := &"colour_shown"


## [param texture] marked as the picture of [param colour] ([constant MARK]),
## given back.
static func marked(texture: Texture2D, colour: Color) -> Texture2D:
	texture.set_meta(MARK, colour)
	return texture


## [param colour]'s face in a box [param across] wide, from its top left:
## [Rect2, Color] pairs, each laid over the ones before it.
static func rects(colour: PartLibrary.BrickColor, across: Vector2) -> Array:
	var out: Array = []
	var whole := Rect2(Vector2.ZERO, across)
	var body := Color(colour.shown, 1.0)
	var finish: int = colour.drawn_as
	if colour.is_transparent():
		out.append([whole, CHECK_LIGHT])
		# Fine: a check about a fifth of the face, from 3 to 6 across, so a
		# palette's 17 has five and the phone's 46 eight.
		var cell: float = clampf(roundf(minf(across.x, across.y) / 5.0), 3.0, 6.0)
		for row: int in ceili(across.y / cell):
			for column: int in ceili(across.x / cell):
				if (row + column) % 2 == 1:
					out.append([Rect2(Vector2(column, row) * cell, Vector2(cell, cell)).intersection(whole),
						CHECK_DARK])
		out.append([whole, Color(body, clampf(colour.alpha / 255.0, 0.35, 1.0))])
	else:
		out.append([whole, body])
	match finish:
		F.CHROME:
			# A polished face mirrors the room: bright sky, a dark horizon a
			# little below the middle, the lit ground under it.
			_gradient(out, whole, [[0.0, body.lerp(Color.WHITE, 0.72)], [0.46, body.lerp(Color.WHITE, 0.18)],
				[0.52, body.lerp(Color.BLACK, 0.42)], [1.0, body.lerp(Color.WHITE, 0.28)]])
			_sheen(out, whole, 0.14, 0.42)
		F.METAL:
			_gradient(out, whole, [[0.0, body.lerp(Color.WHITE, 0.42)], [0.55, body],
				[1.0, body.lerp(Color.BLACK, 0.32)]])
			_sheen(out, whole, 0.18, 0.28)
		F.PEARL:
			_gradient(out, whole, [[0.0, body.lerp(Color.WHITE, 0.3)], [0.6, body.lerp(Color.WHITE, 0.04)],
				[1.0, body.lerp(Color.BLACK, 0.14)]])
			_sheen(out, whole, 0.2, 0.18)
		F.SPECKLE:
			_flecks(out, whole, colour.code, Color(colour.fleck, 1.0), 0.16)
		F.GLITTER:
			_flecks(out, whole, colour.code, Color(colour.fleck, 1.0).lightened(0.55), 0.1)
			_flecks(out, whole, colour.code + 7, Color(1, 1, 1, 0.9), 0.03)
		F.OPAL:
			out.append([whole, Color(1, 1, 1, 0.22)])
			_sheen(out, whole, 0.2, 0.22)
			_flecks(out, whole, colour.code, Color(1, 1, 1, 0.75), 0.05)
		F.GLOW, F.FLUORESCENT:
			# Lit from inside: lighter toward the middle in soft steps. A
			# lighter frame inside the edge read as the ring of a chosen one.
			for step: int in 3:
				var inset: float = minf(across.x, across.y) * (0.12 + 0.1 * step)
				out.append([whole.grow(-inset), Color(body.lightened(0.7), 0.22)])
		F.MILKY:
			out.append([whole, Color(1, 1, 1, 0.3)])
		# Rubber is its colour, matte: a darker band across its foot read as a
		# second colour, a swatch of two.
		F.FABRIC:
			for n: int in 3:
				out.append([Rect2(across.x * (0.2 + 0.3 * n), 0, maxf(1.0, roundf(across.x / 17.0)), across.y),
					Color(0, 0, 0, 0.25)])
	return out


## [param colour]'s face drawn by [param on] (in its _draw) into [param box].
static func paint(on: CanvasItem, colour: PartLibrary.BrickColor, box: Rect2) -> void:
	for one: Array in rects(colour, box.size):
		var area: Rect2 = one[0]
		on.draw_rect(Rect2(box.position + area.position, area.size), one[1])


## [param colour]'s face as an image [param px] pixels square: the same face
## as [method paint] draws, for a picture button or an icon.
static func picture(colour: PartLibrary.BrickColor, px: int) -> Image:
	var image := Image.create(px, px, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for one: Array in rects(colour, Vector2(px, px)):
		var area: Rect2i = Rect2i((one[0] as Rect2).position.round(), (one[0] as Rect2).size.round())
		area = area.intersection(Rect2i(0, 0, px, px))
		if area.size.x <= 0 or area.size.y <= 0:
			continue
		var tint: Color = one[1]
		if tint.a >= 1.0:
			image.fill_rect(area, tint)
			continue
		var paint_with := Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
		paint_with.fill(tint)
		image.blend_rect(paint_with, Rect2i(Vector2i.ZERO, area.size), area.position)
	return image


## Whether [param colour] draws as one flat colour: a plain one's picture
## needs no face (a fill does).
static func plain(colour: PartLibrary.BrickColor) -> bool:
	return not colour.is_transparent() and colour.drawn_as in [F.PLASTIC, F.RUBBER]


## A picture's edge round [param colour]'s face: a step from the face itself,
## darker round a light one and lighter round a dark one, so white stands on a
## light panel and black on a dark one whatever the theme (a picture is made
## once, not again when the theme turns).
static func edge(colour: PartLibrary.BrickColor) -> Color:
	var face: Color = colour.shown.lerp(CHECK_LIGHT, 0.5) if colour.is_transparent() else colour.shown
	return Color(face.darkened(0.3) if face.get_luminance() > 0.45 else face.lightened(0.32), 1.0)


## The four strips, [param width] pixels, round the inside of [param box].
static func frame_of(box: Rect2i, width: int) -> Array[Rect2i]:
	return [Rect2i(box.position, Vector2i(box.size.x, width)),
		Rect2i(box.position + Vector2i(0, box.size.y - width), Vector2i(box.size.x, width)),
		Rect2i(box.position + Vector2i(0, width), Vector2i(width, box.size.y - width * 2)),
		Rect2i(box.position + Vector2i(box.size.x - width, width), Vector2i(width, box.size.y - width * 2))]


## Strips down [param whole], each the colour of [param stops] ([t, Color],
## t from 0 at the top to 1 at the foot) at its middle.
static func _gradient(out: Array, whole: Rect2, stops: Array) -> void:
	var strips: int = clampi(int(whole.size.y / 2.0), 4, 24)
	var tall: float = whole.size.y / strips
	for n: int in strips:
		var t: float = (n + 0.5) / strips
		var tint: Color = (stops[0] as Array)[1]
		for at: int in range(1, stops.size()):
			var before: Array = stops[at - 1]
			var after: Array = stops[at]
			if t <= float(after[0]):
				tint = (before[1] as Color).lerp(after[1], inverse_lerp(float(before[0]), float(after[0]), t))
				break
			tint = after[1]
		out.append([Rect2(whole.position.x, whole.position.y + tall * n, whole.size.x, tall), tint])


## A band of light across [param whole] at [param at] of its height, its
## middle brightest.
static func _sheen(out: Array, whole: Rect2, at: float, strength: float) -> void:
	var tall: float = maxf(1.0, roundf(whole.size.y * 0.06))
	var middle: float = whole.position.y + whole.size.y * at
	out.append([Rect2(whole.position.x, middle - tall * 1.5, whole.size.x, tall * 3.0), Color(1, 1, 1, strength * 0.45)])
	out.append([Rect2(whole.position.x, middle - tall * 0.5, whole.size.x, tall), Color(1, 1, 1, strength)])


## Flecks of [param tint] over about [param share] of [param whole], placed
## the same each time for one [param seed] (a colour's code).
static func _flecks(out: Array, whole: Rect2, seed: int, tint: Color, share: float) -> void:
	var side: float = maxf(1.0, roundf(minf(whole.size.x, whole.size.y) / 12.0))
	var many: int = maxi(4, roundi(whole.size.x * whole.size.y * share / (side * side)))
	var state: int = (seed * 2654435761 + 12345) & 0x7fffffff
	for n: int in many:
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var x: float = float(state % 10007) / 10007.0
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var y: float = float(state % 10007) / 10007.0
		var at := Vector2(whole.position.x + x * (whole.size.x - side), whole.position.y + y * (whole.size.y - side))
		out.append([Rect2(at.round(), Vector2(side, side)), tint])
