## A person's face (docs/APP_DESIGN_SYSTEM.md "Faces"), drawn as the site
## draws one (web/card.js avatarHtml), so the app and the site never differ:
## their own picture (api/people.js ?op=avatar&id=, a photo they cropped or a
## minifigure they made on Edit profile), else the minifigure made from their
## handle (?op=avatar&handle=), else, for an account with no profile, the
## minifigure made from its address ([method minifig_of], web/card.js
## minifigOf: the same seed and the same layers the site draws, laid together
## here), head and shoulders closer at a small size as the site's .minifig,
## and Brickworks' own account its mark. Under it, only while the picture
## comes (or where none can), the first letter of their name on their colour
## ([method tone_of], the minifigure's own ground), so a face is never blank
## and never a stranger's. Somebody not said yet breathes, as a face still to
## come does (BwSkeleton). (uxfixJ: an account with no profile wore its
## letter here and its minifigure on the site.)
##
##   var face := BwFace.made(32.0)
##   face.show_person({"handle": "ada", "name": "Ada", "picture": ""})
##   face.show_person({}, "ada@example.com")    # no profile: the address's minifigure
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

## The minifigure made from a seed, as web/card.js MINIFIG lists its parts
## (tests/test_face_minifig.py holds these to card.js's, so they never
## drift): faces, hair (a hat in its own colour), hair colours, torso prints,
## and the torso's and legs' colours, each an LDraw number or code.
const MINIFIG_FACES: Array[String] = ["3626cp01", "3626cp7g", "3626cp8c", "3626cp71", "3626cp87", "3626cp88",
	"3626cp84", "3626cp8b", "3626cp7c", "3626cp73"]
const MINIFIG_HAIR: Array[String] = ["3901", "40251", "6093a", "62711", "53981", "21778", "23186", "36806", "41334",
	"3833", "61506", "3878", "3624", "2514", ""]
const MINIFIG_HATS: Dictionary = {"41334": 4, "3833": 14, "61506": 70, "3878": 0, "3624": 0, "2514": 72}
const MINIFIG_HAIR_COLOURS: Array[int] = [0, 308, 70, 19, 484, 71]
const MINIFIG_PRINTS: Array[String] = ["", "973p13", "973p18", "973p9c", "973p1a", "973pcf", "973p0b", "973pd7f"]
const MINIFIG_COLOURS: Array[int] = [4, 1, 2, 14, 0, 15, 72, 25, 272, 320, 322, 30]
## The site's own files of each layer, at 128 for a face up to 64 across and
## 256 over it (web/card.js MINIFIG.sizes, minifigLayers).
const MINIFIG_AT := "/minifig/%d/"
## A face's address for the minifigure laid together here, and its recipe.
const MINIFIG_KEY := "minifig:"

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
## A ring round the face in this colour, [constant RING_WIDE] wide with
## [constant RING_GAP] between it and the face inside: a Build together
## session's colour for each person (TogetherFaces), so a face tells whose
## pointer is whose once its minifigure covers the colour it waited on.
## None (no alpha) by default.
var ring: Color = Color.TRANSPARENT:
	set(value):
		ring = value
		_lay()
		queue_redraw()
const RING_WIDE := 2.0
const RING_GAP := 1.0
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


## Where [param person]'s picture is, as the site would show it
## (web/card.js avatarHtml): their own, else the minifigure of their handle,
## else the minifigure made from their name, or from [param said] (an
## account's address) where they have none, laid together here
## ([constant MINIFIG_KEY]); "" for none (nobody named, the house).
static func picture_of(person: Dictionary, said: String = "") -> String:
	var own: String = str(person.get("picture", ""))
	if _own.search(own) != null:
		return own
	var handle: String = str(person.get("handle", ""))
	if handle == HOUSE:
		return ""
	if not handle.is_empty():
		return "/api/people?op=avatar&handle=" + handle.uri_encode()
	var named: String = str(person.get("name", "")).strip_edges()
	var seed: String = named if not named.is_empty() else said.strip_edges()
	if seed.is_empty():
		return ""
	var recipe: Dictionary = minifig_of(seed)
	return MINIFIG_KEY + "%s/%s/%d/%s/%d/%d/%d" % [recipe["face"], recipe["hair"], recipe["hairColour"], recipe["print"],
		recipe["torso"], recipe["legs"], recipe["background"]]


## web/card.js hashOf: FNV-1a of [param text], lower case, from its basis
## mixed with [param salt], then mixed once more.
static func minifig_hash(text: String, salt: int) -> int:
	var mixed: int = (0x811c9dc5 ^ salt) & 0xFFFFFFFF
	var lower: String = text.to_lower()
	for i: int in lower.length():
		mixed = mixed ^ lower.unicode_at(i)
		mixed = (mixed * 0x01000193) & 0xFFFFFFFF
	mixed = mixed ^ (mixed >> 15)
	mixed = (mixed * 0x2c1b3c6d) & 0xFFFFFFFF
	return (mixed ^ (mixed >> 12)) & 0xFFFFFFFF


## web/card.js minifigOf: the minifigure made from [param seed], the same
## every time and in the app and the site alike: {face, hair, hairColour,
## print, torso, legs, background} (background 1-8, [method tone_of]'s).
static func minifig_of(seed: String) -> Dictionary:
	var hair: Array = MINIFIG_HAIR.filter(func(one: String) -> bool: return not one.is_empty())
	var background: int = TONES.find(tone_of(seed)) + 1
	return {"face": MINIFIG_FACES[minifig_hash(seed, 1) % MINIFIG_FACES.size()],
		"hair": hair[minifig_hash(seed, 2) % hair.size()],
		"hairColour": MINIFIG_HAIR_COLOURS[minifig_hash(seed, 3) % MINIFIG_HAIR_COLOURS.size()],
		"print": MINIFIG_PRINTS[minifig_hash(seed, 4) % MINIFIG_PRINTS.size()],
		"torso": MINIFIG_COLOURS[minifig_hash(seed, 5) % MINIFIG_COLOURS.size()],
		"legs": MINIFIG_COLOURS[minifig_hash(seed, 6) % MINIFIG_COLOURS.size()],
		"background": background}


## web/card.js minifigLayers: the site's files of [param recipe]'s layers at
## [param side], top first: hair or hat, head, print, torso, legs.
static func minifig_layers(recipe: Dictionary, side: int = 128) -> Array[String]:
	var at: String = MINIFIG_AT % side
	var hair: String = str(recipe.get("hair", ""))
	var layers: Array[String] = []
	if not hair.is_empty():
		layers.append("%shair-%s-%d.webp" % [at, hair, int(MINIFIG_HATS.get(hair, int(recipe.get("hairColour", 0))))])
	layers.append("%sface-%s.webp" % [at, str(recipe.get("face", ""))])
	if not str(recipe.get("print", "")).is_empty():
		layers.append("%sprint-%s.webp" % [at, str(recipe["print"])])
	layers.append("%storso-%d.webp" % [at, int(recipe.get("torso", 0))])
	layers.append("%slegs-%d.webp" % [at, int(recipe.get("legs", 0))])
	return layers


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
	var wanted: String = picture_of(who, said)
	var laid: bool = wanted.begins_with(MINIFIG_KEY)
	var whole: String = "" if wanted.is_empty() else (wanted if laid else _absolute(wanted))
	_minifig_coming = laid or wanted.begins_with("/api/people?op=avatar&handle=")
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
			if laid:
				_lay_together(whole, fetcher, _landed.bind(whole, true))
			else:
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
	# Inside its ring, if it has one.
	var inset: float = _inset()
	corner += Vector2.ONE * inset
	across -= 2.0 * inset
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


## How far the face stands in from its edge: its ring and the gap inside it.
func _inset() -> float:
	return RING_WIDE + RING_GAP if ring.a > 0.0 else 0.0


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
	if ring.a > 0.0:
		draw_arc(centre, radius - RING_WIDE * 0.5, 0.0, TAU, 64, ring, RING_WIDE, true)
		radius -= _inset()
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
	var font_size: int = maxi(8, roundi(radius * 2.0 * LETTER))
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


## The minifigure [param key] names ([constant MINIFIG_KEY] and its recipe)
## laid together as the site lays it (web/card.js minifigHtml): its layers,
## the site's own files at 256 (sharp to the phone's header), fetched by
## [param fetcher] and laid legs first, then torso, print, head and hair,
## on nothing: the face's own disc is its tone under it. Made once a run
## however many faces show it, and [param done] told (texture, or null where
## a layer did not come: the letter stays).
static func _lay_together(key: String, fetcher: ModelLibrary, done: Callable) -> void:
	var asked: String = _asked_as(key, fetcher)
	if _asking.has(asked):
		(_asking[asked] as Array).append(done)
		return
	_asking[asked] = [done]
	var parts: PackedStringArray = key.trim_prefix(MINIFIG_KEY).split("/")
	var made: Texture2D = null
	var reached: bool = true
	if parts.size() == 7:
		var recipe: Dictionary = {"face": parts[0], "hair": parts[1], "hairColour": int(parts[2]), "print": parts[3],
			"torso": int(parts[4]), "legs": int(parts[5])}
		var layers: Array[String] = minifig_layers(recipe, 256)
		var laid: Image = null
		for at: int in range(layers.size() - 1, -1, -1):
			var got: Dictionary = await fetcher.fetch(_absolute(layers[at]), MOST)
			reached = reached and int(got.get("code", 0)) != 0
			var layer: Image = ModelLibrary.picture_image(got.get("bytes", PackedByteArray())) \
				if int(got.get("code", 0)) == 200 else null
			if layer == null:
				laid = null
				break
			layer.convert(Image.FORMAT_RGBA8)
			if laid == null:
				laid = layer
				continue
			if layer.get_size() != laid.get_size():
				layer.resize(laid.get_width(), laid.get_height(), Image.INTERPOLATE_BILINEAR)
			laid.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)
		if laid != null:
			made = ImageTexture.create_from_image(laid)
	# A layer that never came (code 0) is asked again next time; one the
	# site has not got is kept as none.
	if made != null or reached:
		_pictures[key] = made
	var waiting_on: Array = _asking.get(asked, [])
	_asking.erase(asked)
	for one: Callable in waiting_on:
		if one.is_valid():
			one.call(made)


static func _asked_as(whole: String, fetcher: ModelLibrary) -> String:
	return "%d %s" % [fetcher.get_instance_id(), whole]


static func _absolute(where: String) -> String:
	return where if where.begins_with("http") else Deployment.api_base() + where
