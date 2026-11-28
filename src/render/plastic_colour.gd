class_name PlasticColour
extends RefCounted
## The product look's plastic as a camera photographs it: one table, read by
## every grade of the product look (Fast and Good on the card's raster, Best
## path traced, on the desktop and in the browser).
##
## LDraw's palette is a colour to draw a part in on a screen; a photograph of
## the real part lit as a product shot is lit shows another. Each colour here
## was measured on the photographs of real parts (tools/photoreal: the tent
## close-ups' flat tops, the sets' lit and shaded faces, sorted by colour in
## Oklab) beside Best's render of the same parts in the same light, and its
## linear albedo moved by photograph over render, per channel, with the
## camera's linear saturation undone (docs/RENDERING.md 5am). What it fixed:
## black drew a blue cast (LDraw's #1B2A34 is a blue-black: in the light of
## a room the blue is what is left); white is the warm white ABS is, not a
## screen's grey; yellow leans to orange as the moulded part does. Green and
## blue measured a tenth lighter than their photographs, but drawn at the
## photographs' depth the judge called the bricks flat and saturated (three
## 2x2s 0.85 -> 0.76), so they keep photoreal3's fit, which Best had drawn.
##
## Keyed by the palette's own sRGB (0-255, "r,g,b"), so a colour a shot or a
## person changed is drawn as asked. Colours not here keep the palette's.
const ALBEDO: Dictionary = {
	# Black 0 (and Rubber Black 256).
	"27,42,52": Color(0.0082, 0.0082, 0.0082),
	# Red 4 (photoreal3's fit, a twentieth darker).
	"180,0,0": Color(0.575, 0.0026, 0.0025),
	# Green 2 (photoreal3's fit).
	"0,133,43": Color(0.004, 0.235, 0.031),
	# Blue 1 (photoreal3's fit).
	"30,90,168": Color(0.019, 0.146, 0.564),
	# Yellow 14.
	"250,200,10": Color(0.955, 0.50, 0.003),
	# White 15.
	"244,244,244": Color(0.925, 0.902, 0.872),
}

## The linear albedo the product look draws a solid colour [param rgb] (the
## palette's sRGB) with, or null when the table has none.
static func albedo_of(rgb: Color) -> Variant:
	return ALBEDO.get(key_of(rgb))


## The sRGB a product look's copy of the model writes for a brick whose
## palette colour is [param rgb] and which the window draws [param shown]:
## the table's albedo where it has one, at [param shown]'s alpha.
static func shown_in_product(rgb: Color, shown: Color) -> Color:
	var found: Variant = albedo_of(rgb)
	if found == null:
		return shown
	var lin: Color = found
	var drawn: Color = Color(lin.r, lin.g, lin.b).linear_to_srgb()
	drawn.a = shown.a
	return drawn


static func key_of(rgb: Color) -> String:
	return "%d,%d,%d" % [roundi(rgb.r * 255.0), roundi(rgb.g * 255.0), roundi(rgb.b * 255.0)]
