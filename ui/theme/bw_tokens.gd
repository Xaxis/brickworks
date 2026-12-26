## The app's design tokens: one table of every colour, size, corner, shadow
## and motion the app's look is made of, light and dark, taken from the
## site's (web/site.css :root), so the app and brickworks.diy are one family.
##
## Nothing draws from here directly. ui/theme/make_themes.gd builds the two
## Theme resources from it (brickworks_light.tres, brickworks_dark.tres),
## and the components (ui/components/) read only its motion. A colour a
## control needs and this table lacks is added here, never written into a
## control (docs/APP_DESIGN_SYSTEM.md).
##
## The colours are the site's, by the site's names. Where the app differs
## from the site it says why: it is a tool used for hours at a desk, so its
## type and its controls are a step smaller than a web page's (a control is
## 32 units tall, the site's 44; a finger still gets 44, CONTROL_TOUCH), and
## its corners follow its smaller controls. Contrast is measured, not
## guessed: every words colour here is at least 4.5:1 on each surface it is
## drawn on, and every edge that shows a control is there at least 3:1, in
## both themes (WCAG AA; tests/test_app_theme.py reads it off the themes).
class_name BwTokens
extends RefCounted

## The site's colours by its own names (web/site.css), dark first, as the
## app has been. Hex with alpha where the site uses rgba().
const DARK: Dictionary = {
	"bg": "#0b0c0e",
	"bg_soft": "#101215",
	"panel": "#15171b",
	"panel_hi": "#1c1f24",
	# A raised surface over a panel: a menu, a popover, a toast's ground in
	# light. One step lighter than panel_hi, so it reads as above it.
	"raised": "#22262c",
	# The line role (lookrules, 12-07): every outline, a hairline of white 10%
	# over a dark surface (the site's 8% to 12%); never a bright grey. The
	# accent's colours only for focus and the chosen.
	"line": "#ffffff1a",
	"line_strong": "#ffffff29",
	"ink": "#f3f4f6",
	"ink_soft": "#b4b9c2",
	"ink_faint": "#8b929d",
	"accent": "#f2cd37",
	"accent_hi": "#ffdc55",
	"accent_down": "#d9b52a",
	"on_accent": "#17130a",
	"accent_edge": "#f2cd37",
	"accent_ink": "#f2cd37",
	"accent_soft": "#f2cd371f",
	"focus": "#7cb8ff",
	"bad": "#ef7a72",
	"bad_soft": "#ef7a721f",
	"good": "#57c97e",
	"field": "#101215",
	"field_edge": "#6b717b",
	"scrim": "#00000099",
	"shadow": "#00000099",
	"shadow_soft": "#00000059",
	"highlight": "#ffffff0d",
	# A skeleton's blocks (BwSkeleton): the ink at a whisper, so they read
	# as a quiet fill on whatever surface they stand on (a panel, a card, a
	# dialog, the welcome's own dark card), as the site's .bone does.
	"bone": "#ffffff14",
	# The toast is the page's ink as its ground (the site's .toast).
	"toast": "#f3f4f6",
	"on_toast": "#0b0c0e",
}

const LIGHT: Dictionary = {
	"bg": "#fbfbfa",
	"bg_soft": "#f3f3f1",
	"panel": "#ffffff",
	"panel_hi": "#f7f7f5",
	"raised": "#ffffff",
	# Ink 12% over a light surface (10% to 14%).
	"line": "#1113171f",
	"line_strong": "#11131733",
	"ink": "#111317",
	"ink_soft": "#454a54",
	"ink_faint": "#5b616b",
	"accent": "#f2cd37",
	"accent_hi": "#ffdc55",
	"accent_down": "#e0bb26",
	"on_accent": "#17130a",
	"accent_edge": "#a67c00",
	"accent_ink": "#7a5b00",
	"accent_soft": "#f2cd3738",
	"focus": "#1f5fbf",
	"bad": "#b42318",
	"bad_soft": "#b423180f",
	"good": "#1f7a3d",
	"field": "#f3f3f1",
	"field_edge": "#80868f",
	"scrim": "#11131773",
	"shadow": "#14203259",
	"shadow_soft": "#10182812",
	"highlight": "#ffffffe6",
	"bone": "#11131712",
	"toast": "#111317",
	"on_toast": "#fbfbfa",
}

## The type scale, in the app's units (the window's content scale makes
## them points on the screen). The site's is for pages read at arm's
## length; these are its steps for a tool: words 13, a label 12, a dialog's
## title 17. Nothing in the app is sized off this scale.
const TYPE: Dictionary = {
	"micro": 11,     ## a count on a badge, a key on a menu row
	"tiny": 12,      ## a label, a section's header, a tool group's name, a status line
	"small": 13,     ## the words of a control, a list row, a field: the default
	"body": 14,      ## a dialog's words, a paragraph
	"h3": 15,        ## a dock's title, a card's
	"title": 17,     ## a dialog's or a sheet's title
	"h2": 20,        ## a page inside a dialog (Settings' sections)
	"display": 28,   ## a start screen's one line
}

## The weights, a face of Inter each (ui/theme/fonts/InterText-N.ttf):
## words, a label or button, a title. The site's buttons are 640 and its
## titles 650-700.
const WEIGHT: Dictionary = {"text": 400, "medium": 500, "strong": 620}

## How far the type's glyphs sit below where the engine lays them, as a
## fraction of a line (FontVariation.baseline_offset), every face, every size
## (lookrules3; the owner, 12-07: "minute spacing between tops and bottoms of
## buttons"). The engine centres a line's box in a button, but draws Inter's
## distance-field glyphs a twentieth of their size high: read off the
## window's pixels, a capital stood 1 px nearer a button's top than its foot
## at 13 and 1x, 2 at 14 and 2x, 3 to 5 at 14 to 18 and 3x, whatever the
## button's height or room. A pixel added above at 2x and 3x (lookrules2)
## mended 12 and 13 alone. Lowered by this fraction of its line, every size
## from 11 to 18 at 1x, 2x and 3x stands within a pixel of the middle
## (0.03 left 14 at 2x high, 0.04 put 13 at 3x low).
const WORDS_DOWN: float = 0.035

## A 4-unit grid: the room inside and between everything.
const SPACE: Dictionary = {"s1": 4, "s2": 8, "s3": 12, "s4": 16, "s5": 24, "s6": 32, "s7": 48, "s8": 64}

## Corners, the site's five by its names (--r-1 .. --r-pill), and which
## surface takes which in the app.
const RADIUS: Dictionary = {"r1": 6, "r2": 10, "r3": 14, "r4": 20, "pill": 999}

## Heights: a control at a desk, a compact one (a tool, a chip, a list
## row), and a finger's (the site's --control-h; touch screens and sheets).
const CONTROL: int = 32
const CONTROL_SMALL: int = 28
const CONTROL_TOUCH: int = 44

## The size scale: every button's and field's height is one of these, its
## words (or its picture) centred in it with as much room above as below
## (lookrules, 12-07; the owner: "minute spacing between tops and bottoms of
## buttons"). A chip, a key, a segment in a compact track; a list's row, a
## picker, a tab; every button and field; a panel's tab, a card; a finger's
## (the touch themes make every target this); a tool, its picture over its
## word, in the tool bar's 56. lookrules_probe measures every one.
const HEIGHTS: Dictionary = {"xs": 24, "sm": 28, "md": 32, "lg": 40, "touch": 44, "xl": 48}

## The focus ring: its width and how far outside the control it stands
## (the site's outline 3 px, offset 3 px, a step finer at the app's size).
const FOCUS_WIDTH: int = 2
const FOCUS_OFFSET: int = 2

## Scroll bars, everywhere one shows (scrollgutter; the owner, 12-25: the
## bar "appears to be in the wrong place and rubs up right against the
## content"). A pill this thick at a desk, and thinner under a finger, where
## it only says there is more (a finger drags the list itself, as on a
## phone). What it scrolls always stops SCROLL_GUTTER short of it, a focus
## ring's reach (FOCUS_OFFSET) well inside that. It stands SCROLL_INSET in
## from the edge of the face it is drawn on, in the face's margin rather
## than in the content's column, and as far in from its scroller's top and
## foot. Its room is kept whether it shows or not, so nothing moves sideways
## as a list grows past its room or shrinks back (BwScroll).
const SCROLL_BAR: float = 6.0
const SCROLL_BAR_TOUCH: float = 4.0
const SCROLL_GUTTER: float = 8.0
const SCROLL_INSET: float = 4.0

## Elevation, the site's three steps (--shadow-1, --shadow-2, --shadow):
## resting (a card, a secondary button), raised (a menu, a popover, a
## dock that floats), floating (a dialog, a sheet, a toast).
## Each: [blur size, offset y, which shadow colour].
const ELEVATION: Dictionary = {
	"e0": [0, 0, "shadow_soft"],
	"e1": [2, 1, "shadow_soft"],
	"e2": [12, 6, "shadow"],
	"e3": [28, 14, "shadow"],
}

## Motion (the site's --motion, --motion-open, --ease), in seconds: a
## control answering the pointer, a surface opening, one closing (quicker:
## it is out of the way), how long a toast stays, and how far a surface
## rises as it opens. Nothing moves under the system's reduced motion
## (BwTheme.duration). And the hand's, in the model (BuildFeel): the ghost
## easing onto the studs it snaps to, quicker than any control so it never
## trails the pointer, and a part put down settling onto its studs, a press
## and a rebound.
const MOTION: Dictionary = {
	"quick": 0.10,
	"control": 0.15,
	"open": 0.18,
	"close": 0.12,
	"toast": 4.0,
	"snap": 0.075,
	"settle": 0.11,
	# Loading (BwSkeleton): a skeleton breathes once in this, and what came
	# fades in over its place in "reveal" (the site's .bone, its breathe).
	"pulse": 1.2,
	"reveal": 0.12,
}
const RISE: float = 8.0
## cubic-bezier(0.2, 0.7, 0.2, 1): the site's --ease, an ease-out.
const EASE: Vector4 = Vector4(0.2, 0.7, 0.2, 1.0)

## Below this width (the window's, in units) a dialog is a sheet from the
## foot of the window and a row of buttons stacks: the site's 600 px.
const PHONE_WIDTH: float = 600.0

## The swatch-edge role: the one-pixel edge round a colour's swatch, which is
## all that marks a swatch whose colour is near its ground's (black on the
## dark panel, white on the light). A neutral grey at least 3:1 (WCAG 1.4.11)
## from every ground of both themes, 3.8:1 to 4.6:1 (panel, panel_hi, bg,
## bg_soft), so a swatch's picture is made once whatever the theme. The line
## role (a 10% hairline) is for a control's outline where its words or picture
## mark it; a swatch has neither (contrast2, 12-09: the palette's black read
## 1.3:1 and its dark greys 1.5:1).
const SWATCH_EDGE := Color("#777b83")


## [param name]'s colour in the dark or the light set.
static func colour(name: String, dark: bool) -> Color:
	var table: Dictionary = DARK if dark else LIGHT
	assert(table.has(name), "BwTokens: no colour %s" % name)
	return Color.html(str(table.get(name, "#ff00ff")))


static func size(name: String) -> int:
	return int(TYPE[name])


static func space(name: String) -> int:
	return int(SPACE[name])


static func radius(name: String) -> int:
	return int(RADIUS[name])
