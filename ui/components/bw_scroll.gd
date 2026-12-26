## A list or a panel that scrolls down: the one way the app scrolls
## (scrollgutter; the owner, 12-25: the bar in a modal "appears to be in the
## wrong place and rubs up right against the content").
##
## The bar's look and room are the design's (BwTokens.SCROLL_*), drawn by
## the theme for every ScrollContainer: a pill, the content a gutter short
## of it, its ends clear of the scroller's top and foot. This adds what a
## theme cannot say:
## - **its room is kept** whether the bar shows or not (RESERVE): a list
##   grown past its room, or found down to three rows, keeps its width, and
##   nothing in it moves sideways as the bar comes or goes;
## - **a scroller that is its face's body hands its bar to the face's
##   margin**: where nothing stands between its right edge and the edge of
##   the face it is drawn on (a dialog's, a sheet's, a card's, a popover's)
##   but that face's margin, it reaches out into the margin, its bar
##   SCROLL_INSET from the face's edge, and its gutter grows so that what it
##   scrolls keeps the face's own margin on the right as on the left. The
##   room it took is the margin's, so a face that does not scroll looks as
##   it did. A list beside other things (a column with buttons to its right)
##   keeps its bar inside its own room.
##
## Made as a ScrollContainer is ([method new], or [method make] with what
## it holds); every property and method is ScrollContainer's. Code that
## lays something out to the room a scroller gives asks [method beside],
## never the bar's width alone.
class_name BwScroll
extends ScrollContainer

# Its own names start _bw_: a scroller that extends it (StepsList,
# SelectionCard) has members of its own, and one of the same name is a
# parse error there (SelectionCard's _place was).

## Set false where a scroller must keep its bar in its own room even at its
## face's edge (none needs it yet).
var lends_margin: bool = true
## How far it reaches out into its face's margin now, units; 0 when it
## does not. Read by checks (scrollgutter_probe).
var reach: float = 0.0
var _bw_holder: Container = null
## Its holder when that is no container (a page pinned in a plain Control
## by its anchors): it reaches out by its right offset, from this one.
var _bw_pinned_in: Control = null
## The face found by the last look round has a rounded right corner.
var _bw_face_rounded: bool = false
var _bw_right_offset: float = 0.0


func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_RESERVE


## One holding [param content], filling it across.
static func make(content: Control = null) -> BwScroll:
	var made := BwScroll.new()
	if content != null:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		made.add_child(content)
	return made


## The room [param scroll]'s bar takes from what it scrolls, units: its
## thickness, its gutter and its inset while it shows or its room is kept,
## else 0. Any ScrollContainer, a BwScroll or not.
static func beside(scroll: ScrollContainer) -> float:
	if scroll == null:
		return 0.0
	var mode: ScrollContainer.ScrollMode = scroll.vertical_scroll_mode
	var kept: bool = mode == SCROLL_MODE_RESERVE or mode == SCROLL_MODE_SHOW_ALWAYS \
		or (mode == SCROLL_MODE_AUTO and scroll.get_v_scroll_bar().visible)
	if not kept:
		return 0.0
	var panel: StyleBox = scroll.get_theme_stylebox(&"panel")
	return scroll.get_v_scroll_bar().get_combined_minimum_size().x \
		+ float(scroll.get_theme_constant(&"scrollbar_h_separation")) \
		+ (panel.get_margin(SIDE_RIGHT) if panel != null else 0.0)


## The room [param scroll]'s bar takes from the width its holder gave it:
## [method beside], less what it reaches out into its face's margin. What
## lays rows out beside a list (a table's head over its rows) gives up this.
static func taken(scroll: ScrollContainer) -> float:
	var out: float = (scroll as BwScroll).reach if scroll is BwScroll else 0.0
	return maxf(beside(scroll) - out, 0.0)


## The width what [param scroll] holds is given: its width less its bar's
## room ([method beside]).
static func room_inside(scroll: ScrollContainer) -> float:
	return maxf(scroll.size.x - beside(scroll), 0.0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PARENTED:
			_bw_hear_holder()
		NOTIFICATION_UNPARENTED:
			_bw_let_go()
		NOTIFICATION_THEME_CHANGED, NOTIFICATION_VISIBILITY_CHANGED:
			# The face's margin, the bar's thickness and the gutter are the
			# theme's: asked again under the new one, once it has laid out.
			if is_inside_tree() and _bw_holder != null:
				_bw_holder.queue_sort()
			elif is_inside_tree() and _bw_pinned_in != null:
				_bw_lend_pinned.call_deferred()


func _bw_hear_holder() -> void:
	_bw_let_go()
	_bw_holder = get_parent() as Container
	# Laid out by its holder, then reaching out: after every sort the holder
	# gives it its room again, and it takes the margin again in the same
	# frame, before anything is drawn.
	if _bw_holder != null:
		_bw_holder.sort_children.connect(_bw_lend)
		_bw_holder.queue_sort()
		return
	# Pinned by its anchors in a plain Control: asked again as that resizes.
	_bw_pinned_in = get_parent() as Control
	if _bw_pinned_in != null:
		_bw_right_offset = offset_right
		_bw_pinned_in.resized.connect(_bw_lend_pinned, CONNECT_DEFERRED)
		_bw_lend_pinned.call_deferred()


func _bw_let_go() -> void:
	if _bw_holder != null and is_instance_valid(_bw_holder) and _bw_holder.sort_children.is_connected(_bw_lend):
		_bw_holder.sort_children.disconnect(_bw_lend)
	if _bw_pinned_in != null and is_instance_valid(_bw_pinned_in) and _bw_pinned_in.resized.is_connected(_bw_lend_pinned):
		_bw_pinned_in.resized.disconnect(_bw_lend_pinned)
	_bw_holder = null
	_bw_pinned_in = null


## [method _bw_lend] for one pinned by its anchors: its right offset reaches out,
## set whole each time (never added to).
func _bw_lend_pinned() -> void:
	if not is_inside_tree() or _bw_pinned_in == null or not is_visible_in_tree():
		return
	var out: float = _bw_settle(_bw_margin_room(reach))
	if absf(offset_right - (_bw_right_offset + out)) > 0.25:
		offset_right = _bw_right_offset + out


## Out into the face's margin, where nothing else stands there.
func _bw_lend() -> void:
	if not is_inside_tree() or _bw_holder == null or not visible:
		return
	var out: float = _bw_settle(_bw_margin_room(0.0))
	if out > 0.0:
		size.x += out


## Its gutter, its inset and how far it reaches out for [param room] of its
## face's margin beside it (-1: none, something stands there): the reach.
func _bw_settle(room: float) -> float:
	if not lends_margin:
		room = -1.0
	var bar: float = get_v_scroll_bar().get_combined_minimum_size().x
	var gutter: float = BwTokens.SCROLL_GUTTER
	var out: float = 0.0
	var pull: float = 0.0
	var scrolls: bool = vertical_scroll_mode != SCROLL_MODE_DISABLED and vertical_scroll_mode != SCROLL_MODE_SHOW_NEVER
	if room > BwTokens.SCROLL_INSET + 0.5 and scrolls:
		out = room - BwTokens.SCROLL_INSET
		# What it scrolls keeps the face's margin: the bar and the gutter
		# fill the margin it lent, the gutter never less than the design's.
		gutter = maxf(gutter, out - bar)
	elif room >= 0.0 and scrolls and _bw_face_rounded:
		# At a rounded face's edge with less margin than the inset (a card's
		# with none): the bar drawn the inset in, off its rounded corner. A
		# square side panel keeps its bar at its edge, as a window's own: its
		# column is as wide as it was (the lent tools ran 14 past 1280).
		pull = BwTokens.SCROLL_INSET - room
	_bw_pull_in(pull)
	# Said on it, whatever theme it is under (a panel's own theme may not
	# have the app's gutter).
	var gap := int(roundf(gutter))
	if get_theme_constant(&"scrollbar_h_separation") != gap:
		add_theme_constant_override(&"scrollbar_h_separation", gap)
	reach = out
	return out


## The bar drawn [param pull] units in from its right edge (0: at it), by
## its own panel's margin, which the engine keeps beside the bar.
func _bw_pull_in(pull: float) -> void:
	var now := get_theme_stylebox(&"panel")
	var had: float = now.get_margin(SIDE_RIGHT) if now != null else 0.0
	if absf(had - pull) < 0.25:
		return
	if pull <= 0.0:
		remove_theme_stylebox_override(&"panel")
		return
	var inset := StyleBoxEmpty.new()
	inset.content_margin_right = pull
	add_theme_stylebox_override(&"panel", inset)


## How far it may reach out to the right, in its own units: the margin
## between its right edge and the edge of the face it is drawn on, where
## nothing but margins lies between (each holder up to the face ends where
## it ends, less its own margin); -1 where something stands beside it, or
## there is no face.
func _bw_margin_room(reached: float) -> float:
	var holder: Node = get_parent()
	# Its right edge as its holder laid it out: asked just after the holder's
	# sort, before it reaches out again; or, pinned by anchors, less the
	# reach it has now ([param reached]).
	var right: float = get_global_rect().end.x - reached * _bw_scale_of(self)
	while holder != null and holder is Control and not (holder is Window):
		var at := holder as Control
		var inner: float = at.get_global_rect().end.x - _bw_right_margin(at) * _bw_scale_of(at)
		# Within a unit and a half: a phone draws at a fraction of a unit a
		# pixel, and its layout rounds by one.
		if absf(right - inner) > 1.5 * _bw_scale_of(at):
			return -1.0
		if _bw_is_face(at):
			var room: float = (at.get_global_rect().end.x - right) / maxf(_bw_scale_of(self), 0.001)
			# A face's own edge line is its, not the margin's.
			var box := at.get_theme_stylebox(&"panel") as StyleBoxFlat
			_bw_face_rounded = box != null and maxi(box.corner_radius_top_right, box.corner_radius_bottom_right) > 0
			if box != null:
				room -= float(box.border_width_right)
			return maxf(room, 0.0)
		if at is ScrollContainer and (at as ScrollContainer).get_v_scroll_bar().visible:
			# Inside another scroller's content whose bar shows: the strip is
			# that bar's. Not shown (its room kept), the inner list's bar
			# stands where the outer's would.
			return -1.0
		# The next holder up laid this one out to its own room: a BwScroll
		# reaching out stands past it by its reach.
		right = at.get_global_rect().end.x
		if at is BwScroll:
			right -= (at as BwScroll).reach * _bw_scale_of(at)
		holder = at.get_parent()
	return -1.0


static func _bw_scale_of(control: Control) -> float:
	return control.get_global_transform().get_scale().x


## The room [param holder] keeps inside its right edge for itself: a
## margin, a face's padding, a scroller's bar.
static func _bw_right_margin(holder: Control) -> float:
	if holder is MarginContainer:
		return float(holder.get_theme_constant(&"margin_right"))
	if holder is PanelContainer:
		var box: StyleBox = holder.get_theme_stylebox(&"panel")
		return box.get_margin(SIDE_RIGHT) if box != null else 0.0
	if holder is ScrollContainer:
		return beside(holder as ScrollContainer)
	return 0.0


## A surface with a ground or an edge of its own: a dialog, a sheet, a card,
## a popover, a panel. A ground the same as the face it stands on is none of
## its own (a panel's body on its dialog: the theme's PanelContainer has the
## panel's ground), and its scroller's bar belongs at the dialog's edge.
static func _bw_is_face(control: Control) -> bool:
	if not (control is PanelContainer or control is Panel):
		return false
	var box := control.get_theme_stylebox(&"panel") as StyleBoxFlat
	if box == null:
		return false
	if box.border_width_right > 0 or box.border_width_left > 0:
		return true
	if box.bg_color.a <= 0.05:
		return false
	var up: Node = control.get_parent()
	while up != null and up is Control:
		if up is PanelContainer or up is Panel:
			var under := (up as Control).get_theme_stylebox(&"panel") as StyleBoxFlat
			if under != null and (under.bg_color.a > 0.05 or under.border_width_right > 0):
				return not under.bg_color.is_equal_approx(box.bg_color)
		up = up.get_parent()
	return true
