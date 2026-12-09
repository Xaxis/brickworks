## Who is building with you, beside Share in the app bar (uxfixJ, uxaudit5
## item 7: nothing in the bar said a session was live or showed the others):
## while a Build together session is live, the others' faces overlapped, the
## ones here first and those away dimmed, three at most and "+N" for the rest,
## as Figma and Google Docs show who is in a file beside Share. Each face is
## the person's letter on the colour their pointer and selection are drawn in
## (Together.colour_of), the same face as their row in the session's tab
## (TogetherDialog). Alone in the session so far: the people picture, its
## tooltip saying the link is waiting. Pressed: the session's tab (Main).
##
## Its width is its faces' alone, the same whichever folds the bar holds,
## so the bar's fold table (Folds, ModelBar.row_needs) measures it the same
## way in both of a fold's states and never undoes its own fit. The bar
## dresses it (StudioLook.dress_header, QuietButton).
class_name TogetherFaces
extends Button

## Faces shown before "+N", and each face's size and overlap.
const MOST := 3
const ACROSS := 28.0
const OVERLAP := 8.0
## The bar's ground round each face, so overlapped faces stay apart.
const RING := 2.0
## Away: a face dimmed this much.
const AWAY := 0.45
## Its pad either side of the faces.
const PAD := 4.0

var _faces: Array[BwFace] = []
var _more: Label
var _shown: Dictionary = {"faces": 0, "more": 0, "names": []}


## [param person] ({who, name, here}) as a face [param across] wide: their
## letter on their session colour, dimmed while away. [param together] is
## the session (a Together, named as a Node: the app bar is the first
## screen's, and Together is loaded later, tests/test_later.py).
static func face_of(person: Dictionary, together: Node, across: float) -> BwFace:
	var face: BwFace = BwFace.made(across)
	face.show_person({"name": str(person.get("name", ""))})
	if together != null and together.has_method(&"colour_of"):
		face.tone = together.call(&"colour_of", str(person.get("who", "")))
		# Ringed in it: the minifigure covers the colour once it has come, and
		# the ring tells whose pointer and selection are whose (the lead, 12-09).
		face.ring = face.tone
	face.queue_redraw()
	if not bool(person.get("here", false)):
		face.modulate.a = AWAY
	return face


func _init() -> void:
	name = "builders"
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = false
	_more = Label.new()
	_more.name = "More"
	_more.theme_type_variation = &"PanelNote"
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_more.visible = false
	add_child(_more)


func _enter_tree() -> void:
	add_to_group(BwTheme.FOLLOWS)


## Light or dark changed: the ring round each face is the bar's new ground.
func retheme() -> void:
	queue_redraw()


## The session as it is: [param people] as Together has them (this person
## among them, never shown here), [param live] whether one is. True when its
## width or whether it shows changed, for the bar to fit itself again.
func show_people(people: Array, together: Node, live: bool) -> bool:
	var was_shown: bool = visible
	var was_wide: float = custom_minimum_size.x
	visible = live
	var others: Array = []
	for item: Variant in people:
		if item is Dictionary and not bool((item as Dictionary).get("me", false)):
			others.append(item)
	# The ones here first, each in the order they came.
	var here: Array = others.filter(func(one: Dictionary) -> bool: return bool(one.get("here", false)))
	var away: Array = others.filter(func(one: Dictionary) -> bool: return not bool(one.get("here", false)))
	var ordered: Array = here + away
	for face: BwFace in _faces:
		face.queue_free()
	_faces.clear()
	var names: Array = []
	for n: int in mini(ordered.size(), MOST):
		var face: BwFace = face_of(ordered[n], together, ACROSS)
		add_child(face)
		_faces.append(face)
		names.append(str((ordered[n] as Dictionary).get("name", "")))
	var more: int = maxi(ordered.size() - MOST, 0)
	_more.text = "+%d" % more
	_more.visible = more > 0
	# Alone so far: the people picture, drawn as the bar's pictures are.
	icon = get_theme_icon(&"users", &"BwLineIcons") if live and ordered.is_empty() else null
	_shown = {"faces": _faces.size(), "more": more, "names": names}
	var everyone: PackedStringArray = []
	for one: Variant in ordered:
		everyone.append("%s (%s)" % [str((one as Dictionary).get("name", "")),
			atr("here") if bool((one as Dictionary).get("here", false)) else atr("away")])
	tooltip_text = (atr("Building together, waiting for someone to join with the link") if ordered.is_empty()
		else atr("Building together with %s") % ", ".join(everyone)) + "\n" + atr("Show who is here, and the chat")
	accessibility_name = tooltip_text
	_lay()
	return was_shown != visible or absf(was_wide - custom_minimum_size.x) > 0.5


## What it shows, for a probe: {faces, more, names}.
func state() -> Dictionary:
	return _shown.duplicate(true)


## Its faces left to right, overlapped, "+N" after them; its width theirs,
## a function of how many it shows and nothing else.
func _lay() -> void:
	var x: float = PAD
	var tall: float = maxf(size.y, BwTokens.CONTROL_SMALL)
	var top: float = roundf((tall - ACROSS) * 0.5)
	for n: int in _faces.size():
		var face: BwFace = _faces[n]
		face.position = Vector2(x, top)
		face.size = Vector2(ACROSS, ACROSS)
		x += ACROSS - (OVERLAP if n < _faces.size() - 1 else 0.0)
	if _more.visible:
		var wide: float = _more.get_combined_minimum_size().x
		_more.position = Vector2(x + 4.0, 0.0)
		_more.size = Vector2(wide, tall)
		x += 4.0 + wide
	var across: float = roundf(x + PAD) if not _faces.is_empty() else BwTokens.CONTROL_SMALL
	custom_minimum_size = Vector2(across, BwTokens.CONTROL_SMALL)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_lay.call_deferred()


## The bar's ground round each face, under it: overlapped faces kept apart.
func _draw() -> void:
	var ground: Color = BwTokens.colour("panel", BwTheme.dark)
	for face: BwFace in _faces:
		var centre: Vector2 = face.position + face.size * 0.5
		draw_circle(centre, ACROSS * 0.5 + RING, ground, true, -1.0, true)
