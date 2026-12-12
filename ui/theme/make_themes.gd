## Writes the app's two themes from its tokens, or says how they differ.
##
##   godot --headless --path . --script res://ui/theme/make_themes.gd            write both
##   godot --headless --path . --script res://ui/theme/make_themes.gd -- --check say what differs, exit 1 if any
##
## brickworks_light.tres and brickworks_dark.tres are this script's output
## and nothing else's (BwThemeBuilder, BwTokens): change a token, run it,
## commit the three together. app_theme_probe runs --check, so a theme
## edited by hand or a token changed without a run fails the suite.
##
## The type is Inter (ui/theme/fonts/, SIL Open Font License 1.1), imported
## as a multichannel signed distance field: one set of glyphs drawn sharp at
## every size and scale the window shows, rather than a set per size. Three
## faces of it, one per weight the app uses (BwTokens.WEIGHT), each made
## from Inter's variable font at its text size with its overlapping
## contours merged (fontTools, docs/APP_DESIGN_SYSTEM.md "Type"): a distance
## field drawn from a variable font's overlapping contours shows notches
## where two strokes cross (R, M, k, y), which the first pictures did. Each
## cut to the characters the app shows (tools/web/inter_subset.py, from the
## whole faces in tools/fonts/inter/). Each a FontVariation in each theme, so
## a role names a weight, not a file.
extends SceneTree

## The face for each weight, by its wght.
const FONT := "res://ui/theme/fonts/InterText-%d.ttf"


func _initialize() -> void:
	var check: bool = OS.get_cmdline_user_args().has("--check")
	var failed: int = 0
	for which: Array in [[false, false], [true, false], [false, true], [true, true]]:
		var is_dark: bool = which[0]
		var is_touch: bool = which[1]
		var path: String = BwTheme.path(is_dark, is_touch)
		var built: Theme = BwThemeBuilder.build(is_dark, fonts(), is_touch)
		if check:
			var saved: Theme = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Theme \
				if ResourceLoader.exists(path) else null
			var differ: PackedStringArray = differences(built, saved)
			for line: String in differ.slice(0, 20):
				print("  %s: %s" % [path.get_file(), line])
			if not differ.is_empty():
				print("make_themes: %s is not the tokens' (%d differences): run make_themes.gd" % [path, differ.size()])
				failed += 1
			else:
				print("make_themes: %s is the tokens'" % path)
		else:
			var error: int = ResourceSaver.save(built, path)
			print("make_themes: wrote %s (%s)" % [path, error_string(error)])
			failed += int(error != OK)
	quit(1 if failed > 0 else 0)


## The three weights of the type (BwTokens.WEIGHT), each a FontVariation
## of its own face.
static func fonts() -> Dictionary:
	var made: Dictionary = {}
	for name: String in BwTokens.WEIGHT:
		var font := FontVariation.new()
		font.base_font = load(FONT % int(BwTokens.WEIGHT[name])) as FontFile
		# Its glyphs in the middle of their line (BwTokens.WORDS_DOWN).
		font.baseline_offset = BwTokens.WORDS_DOWN
		font.resource_scene_unique_id = "font_" + name
		made[name] = font
	# Emphasis in words at length (RichTextLabel's italics): the words' face
	# slanted, as Inter's own italic is not shipped.
	var oblique := FontVariation.new()
	oblique.base_font = load(FONT % int(BwTokens.WEIGHT["text"])) as FontFile
	oblique.baseline_offset = BwTokens.WORDS_DOWN
	oblique.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	oblique.resource_scene_unique_id = "font_oblique"
	made["oblique"] = oblique
	return made


## How [param saved] differs from [param built]: every theme item, each box
## and picture by its properties, each font by its file and weight.
static func differences(built: Theme, saved: Theme) -> PackedStringArray:
	var out := PackedStringArray()
	if saved == null:
		out.append("no theme there")
		return out
	if _value(built.default_font) != _value(saved.default_font):
		out.append("default font")
	if built.default_font_size != saved.default_font_size:
		out.append("default font size")
	var types: Dictionary = {}
	for type: String in built.get_type_list():
		types[type] = true
	for type: String in saved.get_type_list():
		types[type] = true
	for type: String in types:
		if built.get_type_variation_base(type) != saved.get_type_variation_base(type):
			out.append("%s: base type" % type)
		for kind: int in Theme.DATA_TYPE_MAX:
			var names: Dictionary = {}
			for name: String in built.get_theme_item_list(kind, type):
				names[name] = true
			for name: String in saved.get_theme_item_list(kind, type):
				names[name] = true
			for name: String in names:
				var a: Variant = _value(built.get_theme_item(kind, name, type)) \
					if built.has_theme_item(kind, name, type) else null
				var b: Variant = _value(saved.get_theme_item(kind, name, type)) \
					if saved.has_theme_item(kind, name, type) else null
				if str(a) != str(b):
					out.append("%s/%s" % [type, name])
	return out


## A theme item as something to compare: a resource by its stored
## properties, anything else as it is.
static func _value(item: Variant) -> Variant:
	if item is FontVariation:
		var font: FontVariation = item
		return ["FontVariation", font.base_font.resource_path if font.base_font != null else "",
			font.variation_opentype, font.variation_transform, font.baseline_offset]
	if item is Resource:
		var resource: Resource = item
		var fields: Array = [resource.get_class()]
		for property: Dictionary in resource.get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_STORAGE and not str(property["name"]).begins_with("resource_") \
					and str(property["name"]) != "script":
				fields.append([property["name"], resource.get(property["name"])])
		return fields
	return item
