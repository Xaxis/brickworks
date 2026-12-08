## Making a minifigure, slot by slot, and putting it in the model.
##
## Down the left, the figure's slots, each showing what is in it. In the
## middle, what the chosen slot can be — every real part the catalogue
## has for it, searchable, drawn with its print — and the colours, with a
## dot on the ones that part is really made in. On the right, the figure
## itself, turning, exactly as it will stand in the model; a name; and
## the figures kept so far.
##
## "Place in model" hands the figure to the builder, which holds it the
## way it holds a part: point at a stud, R to turn it, click to stand it
## there. Every figure placed is kept, under its name, in user:// — the
## browser's own storage on the web — so it can be placed again.
class_name MinifigDialog
extends PanelContainer

var library: PartLibrary
var thumbnails: PartThumbnails
## Who is signed in: a mould saved here is kept on their account too, for
## the site's minifig maker (MouldsOnAccount). Null keeps it on the device.
var account: Account
## What the account said of the last mould sent: "" kept, else why not;
## null before any was sent (for a check to read).
var mould_on_account: Variant = null

signal place_wanted(figure: Minifig)
signal closed()

## What is on the bench.
var figure: Minifig = Minifig.new()

const CELL := 66
const MOST_SHOWN := 160

var _slot: String = "head"
var _slot_buttons: Dictionary = {}       ## slot -> Button
var _slot_tiles: Dictionary = {}         ## slot -> ThumbTile
var _slot_words: Dictionary = {}         ## slot -> Label
## The slots' pictures have changed since the thumbnailer was last told
## what is in sight.
var _slots_moved: bool = false
var _sight: ThumbTile.Sight
var _name: LineEdit
var _search: LineEdit
## The slot's choices by mould or kind: every head mould, every kind of
## thing to hold (Minifig.groups).
var _group: OptionButton
var _groups: Array[Dictionary] = []
var _found: Label
## How many of the matching parts the grid shows; "more" adds a page.
var _limit: int = MOST_SHOWN
var _grid: GridContainer
var _palette: FlowContainer
var _colour_note: Label
var _swatches: Dictionary = {}           ## code -> PartsBin.Swatch
var _shelf: VBoxContainer
var _summary: Label
## The question for moulds made here signed out (MouldsOnAccount.unclaimed):
## its words, and its two answers.
var _claim: VBoxContainer
var _claim_words: Label
var _claim_ids: Array[String] = []
var _rng := RandomNumberGenerator.new()

var _viewport: SubViewport
## The figure's world's look: its ground follows light and dark (retheme).
var _environment: Environment
var _camera: Camera3D
var _stage: BrickWorld
## "Draw a print…" or "Make a mould…", whichever the slot takes, and the
## editors they open (made the first time they are wanted).
var _make: Button
var _print_editor: PrintEditor
var _mould_editor: MouldEditor
## Hair's "Your own…", a shape from one's own STL or OBJ, and the panel it
## opens (MeshPartDialog, by name: made the first time it is wanted).
var _own: Button
var _own_editor: Control = null
var _waiting: Dictionary = {}            ## part id -> true, geometry on its way
var _turn: float = 0.45
var _dragging: bool = false

## Its parts as the desktop lays them out, moved where there is less room
## (_arrange): the header, the name's label, the body and its three
## columns, the slot's search row and its grid, and the figure's column:
## its picture, Keep and Place in model, and the figures kept.
var _column: VBoxContainer
var _header: HBoxContainer
var _called: Label
var _body: HBoxContainer
var _slots_scroll: ScrollContainer
var _picker: VBoxContainer
var _search_row: HBoxContainer
var _grid_scroll: ScrollContainer
var _figure_column: VBoxContainer
var _frame: SubViewportContainer
var _actions: HBoxContainer
var _kept: Label
var _shelf_scroll: ScrollContainer
## How it is laid out for a finger: [the slots and a slot's choices taking
## turns, the figure over them], or empty before it has been.
var _laid: Array = []
## The slot's choices shown in the slots' place, while they take turns.
var _choosing: bool = false
## What a small screen's layout adds, made the first time it is wanted:
## Back to the slots, the search row's second line, the slots with the
## figures kept under them, the name on a line of its own, and the colours
## in a list of their own that scrolls.
var _back: Button
var _second_row: HBoxContainer
var _bench: VBoxContainer
var _name_row: HBoxContainer
var _palette_scroll: ScrollContainer
## Where the keyboard is said to be (_make_way).
var _touch: TouchSizing


func _ready() -> void:
	visible = false
	_rng.randomize()
	_build()
	add_to_group(BwTheme.FOLLOWS)
	# A tablet turned: laid out again for the room it has now.
	if Phone.on():
		get_viewport().size_changed.connect(_arrange)
	if library != null:
		library.fetched.connect(_on_geometry)
	# Hidden is nothing in sight, however it was hidden: Place in model
	# hides it without closing it.
	visibility_changed.connect(func() -> void:
		if not visible and thumbnails != null:
			thumbnails.watch(self, []))


## The figure's ground in the theme of the moment (BwTheme.set_dark calls
## this): light's soft ground in light, as dark as it always was in dark.
## Drawn dark in light, the figure stood in a dark box on a white sheet.
func retheme() -> void:
	if _environment != null:
		_environment.background_color = Color(0.16, 0.17, 0.2) if BwTheme.dark \
			else BwTokens.colour("bg_soft", false)


func open() -> void:
	# Laid out for the room there is before it shows: shown first, its
	# rows too wide for a phone would be made to flow (TouchSizing).
	_arrange()
	_take_turn(false)
	HudFront.show_panel(self)
	_name.text = figure.name
	_sight.forget()
	_refresh_all()
	_to_account()


## The moulds this person made signed in and their account lacks, sent; and
## the ones made here signed out, asked about (MouldsOnAccount).
func _to_account() -> void:
	_claim.visible = false
	if account == null or not account.signed_in():
		return
	await MouldsOnAccount.sweep(account, library)
	_claim_ids = MouldsOnAccount.unclaimed(account)
	if _claim_ids.is_empty() or not visible:
		return
	_claim_words.text = MouldsOnAccount.ASK_ONE if _claim_ids.size() == 1 \
		else MouldsOnAccount.ASK_MANY % _claim_ids.size()
	_claim.visible = true


## "Put on my account": the moulds asked about are this person's.
func _claim_them() -> void:
	_claim.visible = false
	var ids: Array[String] = _claim_ids.duplicate()
	_claim_ids.clear()
	var said: Array = await MouldsOnAccount.claim(account, ids)
	var words: String = MouldsOnAccount.CLAIMED % int(said[0]) if str(said[1]).is_empty() \
		else MouldsOnAccount.NOT_KEPT % str(said[1])
	_summary.text = "%s · %s" % [_summary.text, words] if not _summary.text.is_empty() else words


## "Not mine": never asked of this account again.
func _not_mine() -> void:
	_claim.visible = false
	MouldsOnAccount.decline(account, _claim_ids)
	_claim_ids.clear()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## Escape closes it, even with the search box in hand — which is where
## the keyboard is most of the time this is open, and where the app's
## own Escape never sees the key.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key: InputEventKey = event
	if key.pressed and key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


## Every other key stops here while it is open: they are the model's
## shortcuts, and Delete or Q pressed while choosing a hat would delete
## or turn a model nobody can see. Typing into the search or the name
## is not affected; a focused line takes its keys before this.
func _unhandled_key_input(_event: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or _camera == null:
		return
	if not _dragging:
		_turn += delta * 0.35
	_aim()
	_watch_tiles()
	_make_way()


## Tell the thumbnailer what is in sight: the slots' pictures, then the
## grid's rows on screen. This used to ask again twice a second for
## every picture still missing, because a request could be lost — the
## bin emptied the shared queue whenever it searched, and a part fetched
## over the wire was drawn only if somebody asked after it landed. Tiles
## in sight are not a request that can be lost: the thumbnailer keeps
## the list until it is told another, and draws a part when it lands.
func _watch_tiles() -> void:
	if thumbnails == null or not (_sight.changed() or _slots_moved):
		return
	_slots_moved = false
	var tiles: Array[ThumbTile] = []
	for slot: String in Minifig.SLOTS:
		tiles.append(_slot_tiles[slot])
	tiles.append_array(_sight.tiles())
	thumbnails.watch(self, tiles)


## Point a tile at a part, with its picture at once if it is to hand.
func _point(tile: ThumbTile, part: String, colour: int) -> void:
	tile.show_part(part, colour, true)
	if tile.state == ThumbTile.State.LOADING and thumbnails != null:
		var ready_now: ImageTexture = thumbnails.peek(part, colour, true)
		if ready_now != null:
			tile.show_picture(ready_now, false)


# -- building the panel ------------------------------------------------------


func _build() -> void:
	# A dialog's body (BwPanel, Main._make_figures): its title,
	# "Minifigure", and its x are the dialog's, as every panel over the
	# model has them; it drew a face, a title at 15 and a Close of its own
	# (uxaudit). Its mould and print editors are laid over that dialog
	# (HudFront.add_beside, BwDialog.cover).
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)
	_column = column

	var header := HBoxContainer.new()
	header.theme_type_variation = &"ButtonRow"
	column.add_child(header)
	_header = header
	# Where its title stood: the name's place in the row is kept (_arrange).
	header.add_child(Control.new())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	var called := Label.new()
	called.text = "Name"
	called.theme_type_variation = &"FieldLabel"
	header.add_child(called)
	_called = called
	_name = LineEdit.new()
	_name.custom_minimum_size = Vector2(170, 0)
	_name.placeholder_text = "Saruman"
	_name.tooltip_text = ("What the figure is called. It is the name of its "
		+ "sub-model in the saved file, and of the figure kept for next time")
	_name.text_changed.connect(func(text: String) -> void: figure.name = text)
	header.add_child(_name)
	_button(header, "Surprise me", _surprise,
		"A figure from real parts in colours they come in")

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_body = body

	body.add_child(_build_slots())
	body.add_child(_build_picker())
	body.add_child(_build_figure())


func _build_slots() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(200, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_slots_scroll = scroll
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var group := ButtonGroup.new()
	for slot: String in Minifig.SLOTS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 35)
		button.pressed.connect(_choose_slot.bind(slot))
		button.pressed.connect(_take_turn.bind(true))
		list.add_child(button)
		_slot_buttons[slot] = button
		# The picture and the words are the button's children rather than
		# its own icon and text. Its icon was nothing until the picture
		# landed, and then the words jumped sideways to make room for it.
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6
		row.offset_right = -6
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		var tile := ThumbTile.new()
		tile.custom_minimum_size = Vector2(30, 30)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tile)
		_slot_tiles[slot] = tile
		var words := Label.new()
		words.add_theme_font_size_override("font_size", 12)
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.clip_text = true
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(words)
		_slot_words[slot] = words
	return scroll


func _build_picker() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker = column

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_search_row = row
	_search = LineEdit.new()
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void:
		_limit = MOST_SHOWN
		_fill_grid())
	row.add_child(_search)
	_group = OptionButton.new()
	_group.focus_mode = Control.FOCUS_NONE
	_group.custom_minimum_size = Vector2(190, 0)
	_group.fit_to_longest_item = false
	_group.clip_text = true
	_group.tooltip_text = "Show one mould, or one kind of thing, at a time"
	_group.add_theme_font_size_override("font_size", 12)
	_group.item_selected.connect(func(_index: int) -> void:
		_limit = MOST_SHOWN
		_fill_grid())
	row.add_child(_group)
	# Its quiet words and its own-made buttons in the theme's roles, light or
	# dark: a pale yellow drawn by hand was under 2:1 on light's white, and a
	# label faded by hand under 4.5:1 (polish1).
	_found = Label.new()
	_found.theme_type_variation = &"FieldHelp"
	row.add_child(_found)
	# A print of one's own for a head, a torso or a pair of legs; a mould
	# of one's own for what is worn on the head, round the neck or held.
	_make = Button.new()
	_make.theme_type_variation = &"SecondaryButton"
	_make.focus_mode = Control.FOCUS_NONE
	_make.pressed.connect(_make_own)
	row.add_child(_make)
	_own = Button.new()
	_own.text = "Your own…"
	_own.tooltip_text = ("Your own hair from a 3D file, an STL or an OBJ: seated on the head, "
		+ "its socket on the head's stud")
	_own.theme_type_variation = &"SecondaryButton"
	_own.focus_mode = Control.FOCUS_NONE
	_own.pressed.connect(_own_hair)
	row.add_child(_own)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	_sight = ThumbTile.Sight.new(scroll, _grid)
	_grid_scroll = scroll
	scroll.resized.connect(_fit_grid)

	_colour_note = Label.new()
	_colour_note.theme_type_variation = &"FieldHelp"
	_colour_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_colour_note)
	_palette = FlowContainer.new()
	_palette.add_theme_constant_override("h_separation", 2)
	_palette.add_theme_constant_override("v_separation", 2)
	column.add_child(_palette)
	return column


func _build_figure() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.custom_minimum_size = Vector2(250, 0)
	_figure_column = column

	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.custom_minimum_size = Vector2(250, 300)
	frame.tooltip_text = "Drag to turn it"
	frame.accessibility_name = "The minifigure"
	frame.gui_input.connect(_on_preview_input)
	column.add_child(frame)
	_frame = frame
	_viewport = SubViewport.new()
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	# A world of its own, so the figure is not drawn into the model and
	# the model is not drawn behind the figure. Set before it enters the
	# tree, which is when the world is made.
	var world := World3D.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	_environment = environment
	retheme()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.87, 0.87, 0.88)
	environment.ambient_light_energy = BrickWorld.light_energy(0.65)
	world.environment = environment
	_viewport.world_3d = world
	frame.add_child(_viewport)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.near = 5.0
	_camera.far = 4000.0
	_viewport.add_child(_camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	key.light_energy = BrickWorld.light_energy(0.95)
	_viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-14.0, 150.0, 0.0)
	fill.light_energy = BrickWorld.light_energy(0.4)
	_viewport.add_child(fill)
	_stage = BrickWorld.new()
	_stage.library = library
	_viewport.add_child(_stage)

	_summary = Label.new()
	_summary.theme_type_variation = &"FieldHelp"
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_summary)

	_claim = VBoxContainer.new()
	_claim.add_theme_constant_override("separation", 4)
	_claim.visible = false
	column.add_child(_claim)
	_claim_words = Label.new()
	_claim_words.add_theme_font_size_override("font_size", 12)
	_claim_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_claim.add_child(_claim_words)
	var answers := HBoxContainer.new()
	answers.add_theme_constant_override("separation", 8)
	_claim.add_child(answers)
	_button(answers, MouldsOnAccount.PUT_ON, _claim_them,
		"Send them to the account signed in now, for the site's minifig maker")
	_button(answers, MouldsOnAccount.NOT_MINE, _not_mine, "Keep them in the studio only, and ask no more")

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	_actions = buttons
	_button(buttons, "Keep", _keep, "Keep this figure to use again")
	var place: Button = _button(buttons, "Place in model", _place, "")
	Keymap.tell(place, "Stand it on a stud: point, {rotate_held|to turn it}, click to put it down")
	# Its one primary action, in the theme's primary role.
	place.theme_type_variation = &"PrimaryButton"
	place.remove_theme_font_size_override("font_size")

	var kept := Label.new()
	kept.text = "Kept"
	kept.theme_type_variation = &"FieldLabel"
	column.add_child(kept)
	_kept = kept
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_shelf_scroll = scroll
	_shelf = VBoxContainer.new()
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelf.add_theme_constant_override("separation", 2)
	scroll.add_child(_shelf)
	return column


func _button(row: Container, text: String, action: Callable, tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	# Never keeps the keyboard, like every button in the app: a focused
	# button eats the keys the model wants.
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(action)
	row.add_child(button)
	return button


# -- laid out for a finger ---------------------------------------------------


## The room across, in the interface's units, the three columns want once
## sized for a finger: a phone has 720 across, and so does a tablet held
## upright (Main.screen_factor, Phone.tablet_factor); a tablet held
## sideways 960 or more.
const COLUMNS := 900.0

## The rows of colours shown at once where they scroll: a part of the next
## one says there are more.
const COLOUR_ROWS := 2.5
## A screen fewer points tall than this (a phone on its side, 390) has the
## three columns at its foot too: the figure 300 units tall and the colours'
## two and a half rows put Keep, Place in model and the colours' first row
## under its foot (sizes_probe, 844 x 390). There the figure is two fifths
## of the screen tall and the colours a row and a half.
const SHORT := 600.0
const SHORT_COLOUR_ROWS := 1.5
## The slots shown at once on a phone, under the figure: the rest scroll.
const SLOT_ROWS := 3.5


## [param points] in the builder's own units. Since it is held in a dialog
## (BwPanel, 84de34868) it is drawn on the dialog's layer, at the surfaces'
## scale (BwTheme.surface_scale): there a phone's unit is a point. Sized in
## the window's units, every size here was that scale too big on a phone
## (1.85 at 390): the figure 312 points tall, the kept figures' shelf 122, and
## the slots, which give way, none at all, the torso's search out of reach
## (dlgold, 12-08).
func _points(points: float) -> float:
	return Phone.px(get_viewport(), points) / BwTheme.surface_scale_now()


## The window's height in the builder's own units (_points).
func _room_tall() -> float:
	return get_viewport().get_visible_rect().size.y / BwTheme.surface_scale_now()


## Laid out for the room there is, on a phone or a tablet. The desktop's
## three columns want 860 units across at the least, and a phone has 720:
## the figure, Keep and Place in model were off its screen. Where they
## fit (a tablet held sideways) they stay. Where they do not, the slots
## and a slot's choices take turns in one column: a slot pressed shows
## what it can be, and Back goes back to the slots. On a phone, which has
## no room beside them for the figure either, the figure is over them,
## turning, with Keep and Place in model along the foot and the figures
## kept under the slots. Every way the moulds and Draw a print… are on a
## line under the search, and the colours are a list of their own that
## scrolls: 84 of them a fingertip each are taller than a phone. The same
## controls moved, never made again, so each works as it does on the
## desktop; and nothing is moved there.
func _arrange() -> void:
	if not Phone.on():
		return
	if _back == null:
		_make_for_a_finger()
	var turns: bool = get_viewport().get_visible_rect().size.x < COLUMNS
	var stacked: bool = turns and not Phone.wide()
	var room_tall: float = get_viewport().get_visible_rect().size.y
	var short: bool = room_tall < Phone.px(get_viewport(), SHORT)
	if _laid == [turns, stacked, short]:
		return
	_laid = [turns, stacked, short]
	_back.visible = turns
	_slots_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL if turns else Control.SIZE_FILL
	# Sized in the builder's own units: the window's room and a fingertip as
	# its dialog draws them (_points, _room_tall).
	var row: float = _points(Phone.TARGET)
	room_tall = _room_tall()
	_shelf_scroll.custom_minimum_size.y = row * 1.5 if turns else 60.0
	_palette_scroll.custom_minimum_size.y = (row
		+ float(_palette.get_theme_constant("v_separation"))) * (SHORT_COLOUR_ROWS if short else COLOUR_ROWS)
	# Some slots always in sight, a part of the next saying there are more:
	# the list was what gave way when the sheet ran short, down to nothing.
	_slots_scroll.custom_minimum_size.y = (row + 3.0) * SLOT_ROWS if stacked else 0.0
	# The figure over the slots, or beside them as on the desktop.
	if stacked:
		_put(_called, _name_row, 0)
		_put(_name, _name_row, 1)
		_put(_name_row, _column, 1)
		_put(_frame, _column, 2)
		_put(_summary, _column, 3)
		_put(_claim, _column, 4)
		_put(_body, _column, 5)
		_put(_actions, _column, 6)
		_put(_slots_scroll, _bench, 0)
		_put(_kept, _bench, 1)
		_put(_shelf_scroll, _bench, 2)
		_put(_bench, _body, 0)
	else:
		_put(_called, _header, 2)
		_put(_name, _header, 3)
		_put(_slots_scroll, _body, 0)
		_put(_frame, _figure_column, 0)
		_put(_summary, _figure_column, 1)
		_put(_claim, _figure_column, 2)
		_put(_actions, _figure_column, 3)
		_put(_kept, _figure_column, 4)
		_put(_shelf_scroll, _figure_column, 5)
		_column.move_child(_name_row, -1)
		_body.move_child(_bench, -1)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
	_slots_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
	_shelf_scroll.size_flags_vertical = Control.SIZE_FILL if stacked else Control.SIZE_EXPAND_FILL
	# The figure a fifth of the screen tall, and 150 points at the least.
	_frame.custom_minimum_size = Vector2(0.0, maxf(_points(150.0),
		room_tall * 0.2)) if stacked else Vector2(250, minf(300.0, room_tall * 0.4) if short else 300.0)
	_name_row.visible = stacked
	_bench.visible = stacked
	_figure_column.visible = not stacked
	for shown: Control in [_frame, _colour_note, _palette_scroll, _slots_scroll, _picker, _header, _summary]:
		shown.visible = true
	# A slot's choices two rows tall at the least on a phone, never squeezed
	# out by the figure and the colours.
	_grid_scroll.custom_minimum_size.y = (maxf(CELL, _points(Phone.TARGET)) + 4.0) * 2.0 if stacked else 0.0
	_show_second()
	_take_turn(_choosing)
	_fit_grid_later()


## What only a finger's layout has, made the first time it is wanted:
## Back, first in the search row, and the moulds and Draw a print… on a
## line of their own under it (at a fingertip the row was wider than a
## tablet's middle column, which ran the figure's off the screen); the
## slots with the figures kept under them, the name's own line, and the
## colours' own list.
func _make_for_a_finger() -> void:
	_second_row = HBoxContainer.new()
	_second_row.add_theme_constant_override("separation", 8)
	_picker.add_child(_second_row)
	_picker.move_child(_second_row, _search_row.get_index() + 1)
	_back = _button(_search_row, "Back", _take_turn.bind(false), "Back to the figure's slots")
	_search_row.move_child(_back, 0)
	_put(_group, _second_row, 0)
	_put(_make, _second_row, 1)
	_put(_own, _second_row, 2)
	_group.custom_minimum_size.x = 0.0
	_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench = VBoxContainer.new()
	_bench.add_theme_constant_override("separation", 8)
	_bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench.visible = false
	_body.add_child(_bench)
	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 8)
	_name_row.visible = false
	_column.add_child(_name_row)
	_palette_scroll = ScrollContainer.new()
	_palette_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_picker.add_child(_palette_scroll)
	_palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_put(_palette, _palette_scroll, 0)
	# The grid as wide as its room, not its room as wide as the grid: laid
	# out again narrower, its columns from before held it wider than the
	# screen, and its width is what they are worked out from.
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER


## The slots, or the chosen slot's choices, where they take turns: a slot
## pressed shows what it can be, and Back the slots again.
func _take_turn(choosing: bool) -> void:
	if _laid.is_empty() or not bool(_laid[0]):
		return
	_choosing = choosing
	(_bench if bool(_laid[1]) else _slots_scroll).visible = not choosing
	_picker.visible = choosing
	# On a phone the figure's own lines (Surprise me, its name, its count)
	# make way for a slot's choices while they show, the figure kept over them
	# to show each choice on it: with them, the choices had no room at all
	# under the search and the colours (polish1). Back brings them again.
	if bool(_laid[1]):
		_header.visible = not choosing
		_name_row.visible = not choosing
		_summary.visible = not choosing


## The search row's second line, while it has something on it.
func _show_second() -> void:
	if _second_row != null:
		_second_row.visible = _group.visible or _make.visible or _own.visible


## While the keyboard is up for its search or its name, the figure and the
## colours make way for the field and the parts found: the room above the
## keyboard is a little over half a phone's screen, and less of a tablet
## held sideways, and with the figure there the parts found were under it.
func _make_way() -> void:
	if _laid.is_empty():
		return
	if not is_instance_valid(_touch):
		_touch = get_tree().get_first_node_in_group(TouchSizing.SELF) as TouchSizing
	# Its own field typed in, wherever it is held: typing_in(self) asked
	# whether this panel is the dialog typed in, and since it is held in a
	# design-system dialog (BwPanel, 84de34868) that is the dialog round it,
	# so nothing made way and 25 colours stood under a tablet's keyboard
	# (dialogs_1024, dlgold).
	var way: bool = _touch != null and _touch.keyboard_over(self) > 0.0
	# Not under a finger: a part found, pressed with the keyboard up, takes
	# the keys from the search, and the figure coming back moved the part
	# down from under the finger before it lifted (TouchSizing._place).
	if _frame.visible == way and not TouchSizing.finger_down():
		_frame.visible = not way
		_colour_note.visible = not way
		_palette_scroll.visible = not way


## As many columns as the grid's room takes, each a part's cell, which on a
## phone or a tablet is as wide as a fingertip makes it.
func _fit_grid() -> void:
	var cell: float = CELL
	if Phone.on():
		cell = maxf(CELL, _points(Phone.TARGET))
	_grid.columns = maxi(2, int((_grid_scroll.size.x - 14.0) / (cell + 4)))


func _fit_grid_later() -> void:
	await LaidOut.settled(self)
	if is_instance_valid(_grid_scroll):
		_fit_grid()


## [param node] moved into [param parent], at [param index].
static func _put(node: Node, parent: Node, index: int) -> void:
	if node.get_parent() != parent:
		node.reparent(parent, false)
	parent.move_child(node, mini(index, parent.get_child_count() - 1))


# -- choosing ----------------------------------------------------------------


func _refresh_all() -> void:
	_refresh_slots()
	_choose_slot(_slot)
	_restage()
	_fill_shelf()


func _choose_slot(slot: String) -> void:
	_slot = slot
	BwSegmented.press_only(_slot_buttons[slot] as Button)
	var noun: String = "things to hold" if Minifig.HELD.has(slot) \
		else str(Minifig.TITLES[slot]).to_lower()
	_search.placeholder_text = "Search %s…" % noun
	_search.text = ""
	_search.editable = true
	_make.visible = PRINTED.has(slot) or MOULDED.has(slot)
	_own.visible = slot == "headwear"
	_make.text = "Draw a print…" if PRINTED.has(slot) else "Make a mould…"
	_make.tooltip_text = ("Draw your own print for this part: a face, a torso's front and "
		+ "back, a pair of legs") if PRINTED.has(slot) else ("Sculpt your own from this part, "
		+ "a dome or a club: its connection to the figure stays exactly as it is")
	_limit = MOST_SHOWN
	_fill_groups()
	_fill_grid()
	_fill_palette()
	_show_second()


## The slot's moulds or kinds, biggest first, behind "every one".
func _fill_groups() -> void:
	_group.clear()
	_groups = Minifig.groups(library, _slot)
	var total: int = Minifig.choices(library, _slot).size()
	_group.add_item("All %d" % total)
	for group: Dictionary in _groups:
		_group.add_item("%s · %d" % [group["label"], int(group["count"])])
	_group.select(0)
	_group.visible = _groups.size() > 1


func _refresh_slots() -> void:
	for slot: String in Minifig.SLOTS:
		var button: Button = _slot_buttons[slot]
		var part: String = figure.part_for_colour(slot)
		var what: String = "none"
		if not part.is_empty():
			var info: PartLibrary.PartInfo = library.parts.get(part)
			what = _short(info.name if info != null else part)
		if part in [Minifig.PLAIN_HIPS, Minifig.PLAIN_LEGS, "973", "3626c", "3626b",
				Minifig.ARM_RIGHT, Minifig.HAND]:
			what = "plain"
		# A print or mould made here, by what it was called.
		if PartPrints.bases.has(part) and library.parts.has(part):
			what = PartPrints.made_title(library.parts[part].name)
		if what == "plain":
			what = "%s, %s" % [what, library.color(int(figure.colours[slot])).name]
		if slot == "hips" and not figure.legs_take_hips(library):
			what = "one piece with the legs"
		if part.is_empty() and slot in ["head", "arms", "hands", "hips", "legs"] \
				and Minifig.body_of(library, figure.part("torso")).has(slot):
			what = "none on this body"
		(_slot_words[slot] as Label).text = "%s\n%s" % [Minifig.TITLES[slot], what]
		button.tooltip_text = "%s: %s" % [Minifig.TITLES[slot], what]
		_point(_slot_tiles[slot], part, int(figure.colours[slot]))
	_slots_moved = true


## A part's name without what every name in the slot says.
static func _short(full: String) -> String:
	var text: String = full.strip_edges().replace("  ", " ")
	for lead: String in ["Minifig Torso with ", "Minifig Head with ",
			"Minifig Hips and Legs ", "Minifig Hips with ", "Minifig Leg Right with ",
			"Minifig "]:
		if text.begins_with(lead):
			return text.substr(lead.length())
	return text


func _fill_grid() -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var words: PackedStringArray = _search.text.to_lower().split(" ", false)
	var all: Array[PartLibrary.PartInfo] = Minifig.choices(library, _slot)
	var group: String = ""
	if _group.selected > 0 and _group.selected - 1 < _groups.size():
		group = str(_groups[_group.selected - 1]["key"])
	var shown: int = 0
	var matching: int = 0
	if Minifig.OPTIONAL.has(_slot) and words.is_empty() and group.is_empty():
		_grid.add_child(_cell(null))
	# Those whose own name says the words first, then those only their
	# keywords do, each in the slot's order, as the parts bin lists them
	# (PartLibrary.matched): "space" for a torso led with 30375, a battle
	# droid's, which says Space only in its keywords and takes the hands and
	# hips off, before the Classic Space torsos (ux13's walk, p10).
	var by_keywords: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in all:
		if not group.is_empty() and Minifig.group_of(info, _slot) != group:
			continue
		var by: int = PartLibrary.matched(info, words)
		if by == PartLibrary.NOT_MATCHED:
			continue
		if by == PartLibrary.BY_KEYWORDS:
			by_keywords.append(info)
			continue
		matching += 1
		if shown < _limit:
			_grid.add_child(_cell(info))
			shown += 1
	for info: PartLibrary.PartInfo in by_keywords:
		matching += 1
		if shown < _limit:
			_grid.add_child(_cell(info))
			shown += 1
	if matching > shown:
		_grid.add_child(_more(matching - shown))
	_found.text = ("%d" % matching) if matching <= shown \
		else "%d of %d" % [shown, matching]


## The last cell when there are more than are shown: another page.
func _more(left: int) -> Button:
	var more := Button.new()
	more.focus_mode = Control.FOCUS_NONE
	more.custom_minimum_size = Vector2(CELL, CELL)
	more.text = "+%d" % mini(left, MOST_SHOWN)
	more.tooltip_text = "Show %d more of the %d not shown" % [mini(left, MOST_SHOWN), left]
	more.add_theme_font_size_override("font_size", 12)
	more.set_meta("part", "+")
	more.pressed.connect(func() -> void:
		_limit += MOST_SHOWN
		_fill_grid())
	return more


## The parts bin's index, keywords included: a torso printed as Homer
## says so only in its keywords (16360pd11), and the name and number
## alone did not find it.
static func _matches(info: PartLibrary.PartInfo, words: PackedStringArray) -> bool:
	return PartLibrary.matched(info, words) != PartLibrary.NOT_MATCHED


func _cell(info: PartLibrary.PartInfo) -> Button:
	var cell := Button.new()
	cell.toggle_mode = true
	cell.focus_mode = Control.FOCUS_NONE
	cell.custom_minimum_size = Vector2(CELL, CELL)
	# A shade lighter than the panel, so a black hat on it is a hat.
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.3, 0.32, 0.36) if state.begins_with("hover") \
			else Color(0.24, 0.26, 0.3)
		back.set_corner_radius_all(4)
		if state.ends_with("pressed"):
			back.border_color = Color(1.0, 0.92, 0.55)
			back.set_border_width_all(2)
		else:
			# Edged as every button is (Look.OUTLINE): the shade alone was
			# 1.7:1 on the panel.
			back.border_color = Look.OUTLINE
			back.set_border_width_all(1)
		cell.add_theme_stylebox_override(state, back)
	var id: String = "" if info == null else info.id
	cell.set_meta("part", id)
	cell.set_pressed_no_signal(str(figure.parts.get(_slot, "")) == id)
	if info == null:
		cell.text = "none"
		cell.tooltip_text = "Nothing in this slot"
	else:
		cell.tooltip_text = "%s\n%s" % [info.id, info.name.strip_edges().replace("  ", " ")]
		cell.accessibility_name = "%s, %s" % [Inventory._tidy(info.name), info.id]
		# Named while it waits: these cells have no label, and a grid of
		# forty identical placeholders says nothing about what is coming.
		var tile := ThumbTile.new()
		tile.caption = info.id
		tile.set_anchors_preset(Control.PRESET_FULL_RECT)
		for side: Side in [SIDE_LEFT, SIDE_TOP]:
			tile.set_offset(side, 3)
		for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
			tile.set_offset(side, -3)
		cell.add_child(tile)
		cell.set_meta("tile", tile)
		_point(tile, info.id, int(figure.colours[_slot]))
	cell.pressed.connect(_choose_part.bind(id))
	return cell


func _choose_part(id: String) -> void:
	figure.choose(library, _slot, id)
	for cell: Node in _grid.get_children():
		(cell as Button).set_pressed_no_signal(str(cell.get_meta("part")) == id)
	_refresh_slots()
	_mark_swatches()
	_restage()


func _fill_palette() -> void:
	for child: Node in _palette.get_children():
		_palette.remove_child(child)
		child.queue_free()
	_swatches.clear()
	var offered: Array[PartLibrary.BrickColor] = []
	var shown: int = int(figure.colours[_slot])
	for code: int in library.colors:
		if code in PartsBin.NOT_A_COLOUR:
			continue
		if library.is_current(code) or code == shown:
			offered.append(library.colors[code])
	offered.sort_custom(PartsBin._in_palette_order)
	for colour: PartLibrary.BrickColor in offered:
		var swatch := PartsBin.Swatch.new(colour)
		swatch.set_pressed_no_signal(colour.code == shown)
		swatch.pressed.connect(_choose_colour.bind(colour.code))
		_swatches[colour.code] = swatch
		_palette.add_child(swatch)
	_mark_swatches()


## A dot on the colours the part in the slot is made in, from the
## inventories; for a print, those of the moulding it is printed on, and
## for a worn drawing of cloth (50231c01), the cloth's.
func _mark_swatches() -> void:
	var part: String = figure.part_for_colour(_slot)
	var info: PartLibrary.PartInfo = null if part.is_empty() \
		else Minifig.colours_of(library, part)
	for code: int in _swatches:
		var swatch: PartsBin.Swatch = _swatches[code]
		var made: int = 0
		if info != null and info.availability_known():
			if info.colors.has(code):
				made = 1
			elif info.never_made_in(code):
				made = -1
		swatch.made_in = made
		swatch.set_pressed_no_signal(code == int(figure.colours[_slot]))
		swatch.tooltip_text = library.color(code).name
		swatch.queue_redraw()
	var colour: PartLibrary.BrickColor = library.color(int(figure.colours[_slot]))
	# In plain words, every slot, never a part's number: it read "Torso: Red.
	# A dot marks the 54 colours 76382 (what 973 is printed on) comes in."
	# (polish1). A print's colours are its plain moulding's, which is still
	# this part to a person; a worn drawing of cloth's are the cloth's; a
	# mould or shape of one's own, the part it stands in for.
	var note: String = "%s: %s." % [Minifig.TITLES[_slot], PartWords.colour_shown(colour)]
	if info != null and info.availability_known():
		var count: int = info.colors.size()
		var made: String = PartPrints.made_title(library.parts[part].name) \
			if library.parts.has(part) else ""
		if info.id == Minifig.flat_of(library.parts.get(part)):
			note += " " + ("A dot marks the 1 colour its cloth comes in." if count == 1
				else "A dot marks the %d colours its cloth comes in." % count)
		elif made.begins_with("mould: ") or made.begins_with("shape: "):
			note += " " + ("A dot marks the 1 colour of the part it stands in for." if count == 1
				else "A dot marks the %d colours of the part it stands in for." % count)
		else:
			note += " " + ("A dot marks the 1 colour this part comes in." if count == 1
				else "A dot marks the %d colours this part comes in." % count)
	_colour_note.text = note


func _choose_colour(code: int) -> void:
	var was: int = int(figure.colours[_slot])
	figure.colours[_slot] = code
	# Plain arms are the torso's colour, and hips the legs', unless
	# somebody has made them otherwise.
	if _slot == "torso" and int(figure.colours["arms"]) == was:
		figure.colours["arms"] = code
	if _slot == "legs" and int(figure.colours["hips"]) == was:
		figure.colours["hips"] = code
	_mark_swatches()
	_refresh_slots()
	_fill_grid()
	_restage()


# -- prints and moulds of one's own ---------------------------------------------


## The slots a print is drawn for, and the part to draw on when the slot
## is empty; the hips are printed with the legs, as one picture.
const PRINTED: Dictionary = {"head": "3626c", "torso": "973", "legs": Minifig.PLAIN_LEGS,
	"hips": Minifig.PLAIN_LEGS}

## The slots a mould is made for, and the part it starts from when the
## slot is empty.
const MOULDED: Dictionary = {"headwear": "3901", "hat_extra": "3901", "neck": "",
	"back": "", "accessory": "3847", "accessory_left": "3847"}


func _make_own() -> void:
	if PRINTED.has(_slot):
		_open_print_editor()
	elif MOULDED.has(_slot):
		_open_mould_editor()


func _overlay(editor: Control) -> void:
	# A panel of the HUD's as the builder is, in front while it shows and
	# under the sign-in screen (HudFront).
	HudFront.add_beside(self, editor)
	# The dialog's face, laid over the builder's dialog as its next step:
	# the print editor has none of its own (uxaudit F3).
	editor.theme_type_variation = &"Dialog"
	editor.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: Side in [SIDE_LEFT, SIDE_TOP]:
		editor.set_offset(side, 24)
	for side: Side in [SIDE_RIGHT, SIDE_BOTTOM]:
		editor.set_offset(side, -24)


func print_editor() -> PrintEditor:
	if _print_editor == null:
		_print_editor = PrintEditor.new()
		_print_editor.library = library
		_overlay(_print_editor)
		_print_editor.made.connect(_on_made)
	return _print_editor


func _open_print_editor() -> void:
	var slot: String = "legs" if _slot == "hips" else _slot
	var part: String = figure.part(slot)
	if part.is_empty() or Minifig.is_short_legs(part) and slot == "legs":
		part = str(PRINTED[slot])
	var with: Dictionary = {}
	if slot == "legs":
		var hips: String = figure.part("hips")
		with = {"hips": hips if not hips.is_empty() else Minifig.PLAIN_HIPS,
			"left": figure.left_leg(library)}
	print_editor().open(part, slot, int(figure.colours[slot]), with)


func mould_editor() -> MouldEditor:
	if _mould_editor == null:
		_mould_editor = MouldEditor.new()
		_mould_editor.library = library
		_overlay(_mould_editor)
		_mould_editor.made.connect(_on_made)
		_mould_editor.made.connect(_mould_to_account)
	return _mould_editor


## A mould saved: written in this device's ledger as made by whoever is
## signed in, kept on their account too (MouldsOnAccount), and said after
## what the figure is made of. Signed out, it stays in the studio, and the
## builder says so.
func _mould_to_account(ids: Array, slot: String) -> void:
	if ids.is_empty() or slot.is_empty():
		return
	var id: String = str(ids[0])
	var replaces: String = _mould_editor.remade if _mould_editor != null else ""
	MouldsOnAccount.made(id, slot, account, replaces)
	var why: String = MouldsOnAccount.SIGNED_OUT
	if account != null and account.signed_in():
		why = await MouldsOnAccount.send(account, id, slot, replaces)
		mould_on_account = why
		if not why.is_empty() and why != MouldsOnAccount.NO_ROOM and why != MouldsOnAccount.TOO_BIG \
				and why != MouldsOnAccount.NOT_A_MOULD:
			# Not through: the next opening of the builder sends it.
			MouldsOnAccount.swept_for = ""
	var words: String = MouldsOnAccount.KEPT if why.is_empty() else MouldsOnAccount.NOT_KEPT % why
	_summary.text = "%s · %s" % [_summary.text, words] if not _summary.text.is_empty() else words


func own_editor() -> Control:
	if _own_editor == null:
		_own_editor = Later.make(&"MeshPartDialog")
		_own_editor.set("library", library)
		_overlay(_own_editor)
		_own_editor.connect("made", func(part_id: String, _hair: bool) -> void:
			_on_made([part_id], "headwear"))
	return _own_editor


## Straight from the press: a browser hands its file chooser only to a click.
func _own_hair() -> void:
	own_editor().set("colour_code", int(figure.colours.get("headwear", 6)))
	own_editor().call("choose_file", true)


func _open_mould_editor() -> void:
	var part: String = figure.part(_slot)
	if part.is_empty():
		part = str(MOULDED[_slot])
	if part.is_empty():
		part = "dome"
	mould_editor().open(part, _slot, int(figure.colours[_slot]))


## A print or mould made: on the figure, in the slot it was made for — a
## pair of legs by its right leg, which brings its hips.
func _on_made(ids: Array, slot: String) -> void:
	if ids.is_empty():
		return
	if slot.is_empty():
		# Not for the figure: a tile or a slope, in the parts bin.
		_summary.text = "Made %s: it is in the parts bin under Custom." % ", ".join(ids)
		return
	var chosen: String = str(ids[0])
	for id: Variant in ids:
		var info: PartLibrary.PartInfo = library.parts.get(str(id))
		if info != null and Minifig.slot_for(info) == ("accessory" if slot == "accessory_left"
				else slot) and (slot != "legs" or Minifig.side_of(info) == "r"):
			chosen = str(id)
			break
	figure.choose(library, slot, chosen)
	_slot = slot
	_refresh_all()


func _surprise() -> void:
	var called: String = _name.text
	figure = Minifig.surprise(library, _rng)
	figure.name = called
	_refresh_all()


func _keep() -> void:
	if _name.text.strip_edges().is_empty():
		_name.text = "Minifig"
	figure.name = _name.text.strip_edges()
	Minifig.keep(figure)
	_fill_shelf()


func _place() -> void:
	_keep()
	visible = false
	place_wanted.emit(figure.copy())


func _fill_shelf() -> void:
	for child: Node in _shelf.get_children():
		_shelf.remove_child(child)
		child.queue_free()
	var kept: Array[Minifig] = Minifig.shelf()
	if kept.is_empty():
		var none := Label.new()
		none.text = "Nothing kept yet. Keep or place a figure and it is here next time."
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.theme_type_variation = &"FieldHelp"
		_shelf.add_child(none)
	for one: Minifig in kept:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var open_it := Button.new()
		open_it.text = one.name
		open_it.focus_mode = Control.FOCUS_NONE
		open_it.alignment = HORIZONTAL_ALIGNMENT_LEFT
		open_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_it.add_theme_font_size_override("font_size", 12)
		open_it.clip_text = true
		open_it.tooltip_text = "Put %s on the bench" % one.name
		open_it.pressed.connect(func() -> void:
			figure = one.copy()
			_name.text = figure.name
			_refresh_all())
		row.add_child(open_it)
		var forget := Button.new()
		forget.text = "×"
		forget.focus_mode = Control.FOCUS_NONE
		forget.tooltip_text = "Stop keeping %s" % one.name
		forget.pressed.connect(func() -> void:
			Minifig.forget(one.name)
			_fill_shelf())
		row.add_child(forget)
		_shelf.add_child(row)


# -- the figure, turning -----------------------------------------------------


func _restage() -> void:
	if _stage == null:
		return
	_stage.clear()
	var parts: Array[Dictionary] = FigureTool.parts_of(figure, library)
	var missing: int = 0
	for item: Dictionary in parts:
		var part: String = str(item["part"])
		if _stage.add_brick(part, int(item["color"]), item["at"]) == 0:
			missing += 1
			if library.request_mesh(part, true):
				_waiting[part] = true
	var printed: int = 0
	for item: Dictionary in parts:
		if str(item["part"]).contains("p"):
			printed += 1
	_summary.text = "%d parts%s%s" % [parts.size(),
		", %d of them printed" % printed if printed > 0 else "",
		" — fetching %d…" % missing if missing > 0 else ""]


func _on_geometry(part_id: String) -> void:
	if _waiting.erase(part_id) and visible:
		_restage()


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging = (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventMouseMotion and _dragging:
		_turn -= (event as InputEventMouseMotion).relative.x * 0.01
		_aim()


## Round the figure at a third of its height, a little above it: the
## view a person holding one has.
func _aim() -> void:
	var centre := Vector3(0.0, 58.0, 0.0)
	var reach: float = 330.0
	_camera.position = centre + Vector3(sin(_turn) * reach, 70.0, cos(_turn) * reach)
	_camera.look_at(centre, Vector3.UP)


## Its controls by name, which the web build tells the page where to
## find (main._tell_page), so a browser check can press them.
func controls_by_name() -> Dictionary:
	var named: Dictionary = {}
	for button: Node in find_children("*", "Button", true, false):
		match (button as Button).text:
			"Surprise me": named["minifig_surprise"] = button
			"Place in model": named["minifig_place"] = button
			"Keep": named["minifig_keep"] = button
	# Its close is its dialog's x (BwPanel), by the name a check pressed it by.
	var held: BwPanel = BwPanel.of(self)
	if held != null:
		named["minifig_close"] = held.dialog.close_button()
	for slot: String in _slot_buttons:
		named["minifig_" + slot] = _slot_buttons[slot]
	named["minifig_search"] = _search
	named["minifig_group"] = _group
	named["minifig_make"] = _make
	named["minifig_own"] = _own
	named["minifig_name"] = _name
	# Back to the slots, where they and a slot's choices take turns.
	if _back != null:
		named["minifig_back"] = _back
	# And the editor in front, while one is open.
	if _print_editor != null and _print_editor.visible:
		named.merge(_print_editor.controls_by_name())
	if _mould_editor != null and _mould_editor.visible:
		named.merge(_mould_editor.controls_by_name())
	if _own_editor != null and _own_editor.visible:
		named.merge(_own_editor.call("controls_by_name"))
	# The first part the grid offers, so a browser check can choose one.
	for cell: Node in _grid.get_children():
		var id: String = str(cell.get_meta("part", ""))
		if not id.is_empty() and id != "+" and (cell as Control).is_visible_in_tree():
			named["minifig_choice"] = cell
			break
	return named
