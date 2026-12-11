## Every menu in one look (menus2, 12-07): the menus along the top, their
## submenus, the menu on a part and on empty space, the pickers, a field's own
## menu, any PopupMenu at all. The owner called the old ones "inconsistent"
## and "disorganized chaos": each menu set its own words' size, the bar's
## titles their own boxes, and the engine's menus had a third look put over
## them (Look.menus). The look is the theme's Menu role (BwThemeBuilder.
## _menus, from the tokens), and the engine's PopupMenu is given that same
## look in the default theme ([method follow_theme]), so no menu dresses itself.
##
##   BwMenu.dress(popup)                 # its least width and submenu delay
##   BwMenu.set_icon(popup, index, "save")   # a line picture, in the menu's tint
##   BwMenu.face_of(popup)               # where it is drawn: its rect less its shadow's room
##
## The target is bench/results/lead-2026-11-05/studio2/menu.png.
class_name BwMenu
extends RefCounted

const TYPE := &"PopupMenu"
## How long the pointer rests on a submenu's row before it opens (Shell.SUBMENU_DELAY).
const SUBMENU_DELAY := 0.08


## The engine's PopupMenu in the default theme given the Menu role's look of
## the theme of the moment (light or dark), and the line pictures with it:
## at the start (Look.dialogs) and as light and dark change (BwTheme.set_dark).
static func follow_theme(into: Theme = null) -> void:
	if into == null:
		into = ThemeDB.get_default_theme()
	var from: Theme = BwTheme.theme()
	if from == null:
		return
	# One change of the theme (BwTheme.as_one): each of its sixty-odd items set
	# alone told every control with no theme above it, the whole studio's at a
	# switch of light or dark (startcost, 12-08).
	BwTheme.as_one([into], func() -> void: _follow(into, from))


static func _follow(into: Theme, from: Theme) -> void:
	for kind: int in [Theme.DATA_TYPE_COLOR, Theme.DATA_TYPE_CONSTANT, Theme.DATA_TYPE_FONT,
			Theme.DATA_TYPE_FONT_SIZE, Theme.DATA_TYPE_ICON, Theme.DATA_TYPE_STYLEBOX]:
		for type: StringName in [TYPE, &"BwLineIcons"]:
			for item: StringName in from.get_theme_item_list(kind, type):
				into.set_theme_item(kind, item, type, from.get_theme_item(kind, item, type))
	if not into.is_type_variation(&"Menu", TYPE):
		into.set_type_variation(&"Menu", TYPE)
	# A menu title on the bar: the dark theme's, as the bar is dark in both
	# (StudioFrame.retheme keeps it); a bar given a theme of its own takes
	# its MenuBarButton from that.
	var bar: Theme = BwTheme.theme(true, BwTheme.touch)
	for kind: int in [Theme.DATA_TYPE_COLOR, Theme.DATA_TYPE_CONSTANT, Theme.DATA_TYPE_FONT,
			Theme.DATA_TYPE_FONT_SIZE, Theme.DATA_TYPE_STYLEBOX]:
		for item: StringName in bar.get_theme_item_list(kind, &"MenuBarButton"):
			into.set_theme_item(kind, item, &"MenuBarButton", bar.get_theme_item(kind, item, &"MenuBarButton"))
	if not into.is_type_variation(&"MenuBarButton", &"MenuButton"):
		into.set_type_variation(&"MenuBarButton", &"MenuButton")


## A menu the app makes, ready: no narrower than the look's least width, and
## its submenus quick to open.
static func dress(popup: PopupMenu) -> void:
	popup.submenu_popup_delay = SUBMENU_DELAY
	popup.min_size = Vector2i(popup.get_theme_constant(&"min_width", TYPE), 0)


## Where [param window] is drawn, in the units of the window it shows in:
## its rect less the room round it for its panel's shadow (shade_of). What
## a person sees as the menu, and what is placed against what opened it and
## kept inside the window. By its rect a menu stood 28 units right of and
## 14 below what opened it, and a shadow's width in from the window's edge
## (polish5, loose410).
static func face_of(window: Window) -> Rect2:
	var shade: Array[float] = shade_of(window)
	return Rect2(Vector2(window.position) + Vector2(shade[0], shade[1]),
		Vector2(window.size) - Vector2(shade[0] + shade[2], shade[1] + shade[3]))


## How far [param window]'s rect reaches past its face on each side (left,
## top, right, bottom), in the units of the window it shows in. The engine
## shows a PopupMenu or a PopupPanel whose panel casts a shadow grown by the
## shadow, and moved up and left by it so its face is where it was asked to
## be: the Menu role's e3 shadow, 28 round and 14 down, leaves 28 left and
## right, 14 above and 42 below. Its panel inside it is placed so; nothing
## for any other window, or for one not showing (the room is given back
## as it hides).
static func shade_of(window: Window) -> Array[float]:
	if window is Popup and window.get_child_count(true) > window.get_child_count():
		var face := window.get_child(0, true) as Control
		if face != null:
			var k: float = window.content_scale_factor
			return [face.offset_left * k, face.offset_top * k, -face.offset_right * k, -face.offset_bottom * k]
	return [0.0, 0.0, 0.0, 0.0]


## Row [param index] of [param popup] given the line picture [param icon]
## (BwLineIcons), in the menu's tint.
static func set_icon(popup: PopupMenu, index: int, icon: String) -> void:
	popup.set_item_icon(index, ThemeDB.get_default_theme().get_icon(StringName(icon), &"BwLineIcons"))
	popup.set_item_icon_modulate(index, popup.get_theme_color(&"icon_color", TYPE))


## Every picture of [param popup] in the menu's tint of the moment: as it
## opens, after light and dark have changed. A colour's picture
## (ColourFace.MARK, the right-click menu's Paint) as it is: in the light
## theme's tint the colour in hand was drawn near black.
static func tint(popup: PopupMenu) -> void:
	var tint_now: Color = popup.get_theme_color(&"icon_color", TYPE)
	for index: int in popup.item_count:
		var icon: Texture2D = popup.get_item_icon(index)
		if icon != null:
			popup.set_item_icon_modulate(index, Color.WHITE if icon.has_meta(ColourFace.MARK) else tint_now)
