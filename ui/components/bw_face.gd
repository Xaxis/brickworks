## A person's face (docs/APP_DESIGN_SYSTEM.md "Faces"), drawn as the site
## draws one (web/card.js avatarHtml), so the app and the site never differ:
## their own picture (api/people.js ?op=avatar&id=, a photo they cropped or a
## minifigure they made on Edit profile), else the minifigure made from their
## handle (?op=avatar&handle=), head and shoulders closer at a small size as
## the site's .minifig, and Brickworks' own account its mark. Under it, while
## the picture comes and where none comes, the first letter of their name on
## their colour ([method tone_of], the minifigure's own ground), so a face is
## never blank and never a stranger's. Somebody not said yet breathes, as a
## face still to come does (BwSkeleton).
##
##   var face := BwFace.made(32.0)
##   face.show_person({"handle": "ada", "name": "Ada", "picture": ""})
##   face.show_person({}, "ada@example.com")    # no profile: the address's letter
##   face.show_waiting()                        # nobody has said yet
##
## The account button (ModelBar), More's Account on a phone (PhoneShell) and
## Welcome back's rows (StudioStart) are each one of these: the owner, 12-07,
## "the user account icon isnt loading the users account image/minifig in the
## app", where Welcome back drew people and the account a generic person.
## The disc and the letter are drawn, not a box and a label dressed by hand:
## the colour is the person's, not a role's.
class_name BwFace
extends Control

## The site's avatar colours, in its order (web/site.css --avatar-N), which
## are the minifigures' grounds too (web/card.js MINIFIG.backgrounds).
const TONES: Array[Color] = [Color("#b42318"), Color("#1f5fbf"), Color("#1f7a3d"), Color("#7a3fb0"),
	Color("#9a4a00"), Color("#0e6f8a"), Color("#a3175a"), Color("#4b5563")]
## Brickworks' own account (web/card.js HOUSE_HANDLE): its mark, never a
## minifigure (docs/TRADEMARKS.md Decision 3).
const HOUSE := "brickworks"
const MARK := "res://assets/ui/mark.svg"
## A person's own picture, this site's address for it and nothing else's
## (web/card.js PICTURE).
const OWN := "^/api/people\\?op=avatar&id=[A-Za-z0-9]{10}$"
## Under this across the minifigure made from a handle is drawn closer, its
## head and shoulders (web/site.css .avatar.minifig:not(.big)): 150% of the
## face, its top 8% down.
const CLOSE_UNDER := 64.0
const CLOSER := 1.5
const CLOSE_TOP := 0.08
## The most a face's picture may be (a 256 minifigure, a 112 photo).
const MOST := 512 * 1024
## The letter's size to the face's, and white on every colour (--on-avatar).
const LETTER := 0.42
const INK := Color.WHITE

## What fetches the pictures of every face not given its own: Main's
## ModelLibrary (fetch(url, most) -> {code, bytes}). None: the letter alone,
## as in a probe that asks nothing of the network.
static var source: ModelLibrary = null
## Every picture asked this run, by its address: a texture, or null where
## there is none to be had. Asked once, however many faces show it.
static var _pictures: Dictionary = {}
static var _asking: Dictionary = {}
static var _own: RegEx = RegEx.create_from_string(OWN)

## Who it shows: {handle, name, picture} as the site's answers name one.
var person: Dictionary = {}
## The letter drawn while no picture covers it, and its ground.
var letter: String = ""
var tone: Color = TONES[7]
## The picture it shows or waits for, whole ("" for none), and whether it
## has come.
var address: String = ""
var pictured: bool = false
## A neutral ground (the house's, somebody nobody named) in place of a tone.
var _plain: bool = false
## Its picture the minifigure made from the handle, drawn closer when small;
## and the one on its way, laid so once it has come.
var _minifig: bool = false
var _minifig_coming: bool = false
var _picture: TextureRect
var _mark: TextureRect


## A face [param across] units wide.
static func made(across: float) -> BwFace:
	var face := BwFace.new()
	face.custom_minimum_size = Vector2(across, across)
	return face


## A person's colour, as the site picks it (web/card.js avatarTone): FNV-1a
## of their handle, lower case, into the eight.
static func tone_of(handle: String) -> Color:
	var mixed: int = 0x811c9dc5
	var lower: String = handle.to_lower()
	for i: int in lower.length():
		mixed = mixed ^ lower.unicode_at(i)
		mixed = (mixed * 0x01000193) & 0xFFFFFFFF
	return TONES[mixed % 8]


## Where [param person]'s picture is, as the site would show it: their own,
## else the minifigure of their handle; "" for none (no handle, the house).
static func picture_of(person: Dictionary) -> String:
	var own: String = str(person.get("picture", ""))
	if _own.search(own) != null:
		return own
	var handle: String = str(person.get("handle", ""))
	if handle.is_empty() or handle == HOUSE:
		return ""
	return "/api/people?op=avatar&handle=" + handle.uri_encode()


func _init() -> void:
	name = "Face"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The picture inside the disc it draws, round as the disc is.
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	resized.connect(_lay)


func _enter_tree() -> void:
	add_to_group(BwTheme.FOLLOWS)
	# Shown before it was in a window, it had no size to lay its picture
	# to; pinned there before it came in, it is its size already when it
	# comes, and no resize tells it (More's Account row showed the disc
	# alone).
	_lay.call_deferred()


## Light or dark changed (BwTheme.set_dark): the neutral ground follows.
func retheme() -> void:
	queue_redraw()


## [param who] ({handle, name, picture}) shown: their letter on their colour
## at once, their picture over it as it comes. [param said] names them where
## [param who] does not (a row's "who", an account's address); [param from]
## fetches the picture in place of [member source]. Shown again as the same
## person, a picture already there stays until its new one has come.
func show_person(who: Dictionary, said: String = "", from: ModelLibrary = null) -> void:
	BwSkeleton.clear(self)
	var handle: String = str(who.get("handle", ""))
	var same: bool = not person.is_empty() and str(person.get("handle", "")) == handle
	person = who
	var named: String = str(who.get("name", "")).strip_edges()
	var called: String = named if not named.is_empty() else (handle if not handle.is_empty() else said.strip_edges())
	letter = called.left(1).to_upper()
	tone = tone_of(handle if not handle.is_empty() else called)
	var house: bool = handle == HOUSE and _own.search(str(who.get("picture", ""))) == null
	_plain = house or called.is_empty()
	if house:
		letter = ""
	_show_mark(house)
	var wanted: String = picture_of(who)
	var whole: String = "" if wanted.is_empty() else _absolute(wanted)
	_minifig_coming = wanted.begins_with("/api/people?op=avatar&handle=")
	if not same and _picture != null:
		_picture.texture = null
		pictured = false
	if not pictured:
		_minifig = _minifig_coming
	var before: String = address
	address = whole
	if whole.is_empty():
		if _picture != null:
			_picture.texture = null
		pictured = false
	elif _pictures.has(whole):
		_landed(_pictures[whole], whole, false)
	else:
		var fetcher: ModelLibrary = from if from != null else source
		if fetcher != null and not (before == whole and _asking.has(_asked_as(whole, fetcher))):
			_ask(whole, fetcher, _landed.bind(whole, true))
	_lay()
	queue_redraw()


## Nobody has said who yet: the face's place breathes (BwSkeleton) until
## [method show_person].
func show_waiting() -> void:
	person = {}
	letter = ""
	address = ""
	pictured = false
	if _picture != null:
		_picture.texture = null
	_show_mark(false)
	if not BwSkeleton.waiting(self):
		var bone: BwSkeleton = BwSkeleton.cover(self)
		bone.kind = BwSkeleton.Kind.ROUND
	queue_redraw()


## Whether it breathes, waiting to be told who.
func waiting() -> bool:
	for child: Node in get_children():
		if child is BwSkeleton:
			return true
	return false


## [param texture] come for [param whole] (null: none there): over the
## letter, faded in when it came over the wire ([param fade]).
func _landed(texture: Texture2D, whole: String, fade: bool) -> void:
	if whole != address:
		return
	if texture == null:
		if _picture != null:
			_picture.texture = null
		pictured = false
		queue_redraw()
		return
	if _picture == null:
		_picture = TextureRect.new()
		_picture.name = "Picture"
		_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(_picture)
	var was: bool = pictured
	_picture.texture = texture
	pictured = true
	_minifig = _minifig_coming
	_lay()
	if fade and not was:
		BwSkeleton.reveal(_picture)
	queue_redraw()


## The picture over the whole disc, or closer for a minifigure made from a
## handle at a small size, as the site places it (50% across, 8% down).
func _lay() -> void:
	var across: float = minf(size.x, size.y)
	if across <= 0.0:
		return
	var corner := Vector2((size.x - across) * 0.5, (size.y - across) * 0.5)
	if _picture != null:
		if _minifig and across < CLOSE_UNDER:
			var big: float = across * CLOSER
			_picture.stretch_mode = TextureRect.STRETCH_SCALE
			_picture.position = corner + Vector2((across - big) * 0.5, (across - big) * CLOSE_TOP)
			_picture.size = Vector2(big, big)
		else:
			_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			_picture.position = corner
			_picture.size = Vector2(across, across)
	if _mark != null:
		var tall: float = roundf(across * 0.64)
		_mark.position = corner + Vector2.ONE * (across - tall) * 0.5
		_mark.size = Vector2(tall, tall)
		if _mark.texture == null or absf(_mark.texture.get_height() - tall * Icons.density(self)) > 1.0:
			_mark.texture = Icons.icon_for(MARK, tall, Icons.density(self))


func _show_mark(on: bool) -> void:
	if on and _mark == null:
		_mark = TextureRect.new()
		_mark.name = "Mark"
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(_mark)
	elif not on and _mark != null:
		_mark.queue_free()
		_mark = null


func _draw() -> void:
	var across: float = minf(size.x, size.y)
	if across <= 0.0 or waiting():
		return
	var centre: Vector2 = size * 0.5
	var radius: float = across * 0.5
	if _plain:
		# The house's ground, and somebody nobody named: the neutral circle
		# with its fine edge (web/site.css .avatar.unknown, .house).
		draw_circle(centre, radius, BwTokens.colour("panel_hi", BwTheme.dark), true, -1.0, true)
		draw_circle(centre, radius - 0.5, BwTokens.colour("line_strong", BwTheme.dark), false, 1.0, true)
	else:
		draw_circle(centre, radius, tone, true, -1.0, true)
	if letter.is_empty() or pictured:
		return
	# The letter's capital in the disc's middle: its baseline half a capital
	# under the centre (Inter's capitals are 0.73 of its size).
	var font: Font = get_theme_font(&"font", &"DialogTitle")
	var font_size: int = maxi(8, roundi(across * LETTER))
	var wide: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(centre.x - wide * 0.5, centre.y + font_size * 0.365), letter,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)


## [param whole] asked once of [param fetcher], however many faces wait on
## it; each told by [param done] (texture or null), if still there. An
## answer that never came (code 0) is asked again next time; a 404 is kept.
## Static, so a face put away while it is asked leaves the rest told. Asked
## of another fetcher it is asked again: a face never waits on a source it
## was not given (Welcome back's pictures handed in after its first fill
## waited on the network's failure and kept the letter).
static func _ask(whole: String, fetcher: ModelLibrary, done: Callable) -> void:
	var key: String = _asked_as(whole, fetcher)
	if _asking.has(key):
		(_asking[key] as Array).append(done)
		return
	_asking[key] = [done]
	var got: Dictionary = await fetcher.fetch(whole, MOST)
	var code: int = int(got.get("code", 0))
	var texture: Texture2D = ModelLibrary.picture(got.get("bytes", PackedByteArray())) if code == 200 else null
	if code != 0:
		_pictures[whole] = texture
	var waiting_on: Array = _asking.get(key, [])
	_asking.erase(key)
	for one: Callable in waiting_on:
		if one.is_valid():
			one.call(texture)


static func _asked_as(whole: String, fetcher: ModelLibrary) -> String:
	return "%d %s" % [fetcher.get_instance_id(), whole]


static func _absolute(where: String) -> String:
	return where if where.begins_with("http") else Deployment.api_base() + where
