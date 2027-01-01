## A brickworks.diy link the desktop app was started with: a model's page, its
## build, a library set or the studio's own address, opened in the app
## (desktopparity, 12-14). The Linux packages register the brickworks: scheme
## (tools/release.py desktop_entry, x-scheme-handler/brickworks), so a link
## the site offers people with the app, brickworks://brickworks.diy/m/ID,
## starts the app with the link as a bare argument, as a model file
## double-clicked is (TabSession.given_file). An https://brickworks.diy link
## given the same way opens the same.
##
## What it opens is said as the arguments the web's page passes for the same
## address (src/boot/shell.html: ?view=ID is --view=ID), so the desktop opens a
## link through the very paths the web does (Main._argument). Only the names
## in [constant KEYS]: a link can say what to open, never where the app writes
## or what it runs (--out, --model, --mcp, --script and the rest are not
## taken). A link to a page the app has nothing for (a challenge's page, the
## village, the gallery) opens in the browser ([method page]).
class_name AppLink
extends RefCounted

const SCHEME := "brickworks:"
const HOSTS: Array[String] = ["brickworks.diy", "www.brickworks.diy"]
## The /app address's names a link may carry, as the web's page passes them.
const KEYS: Array[String] = ["view", "copy", "v", "step", "build", "motion", "library", "parts", "together",
	"party", "brief", "share", "lang", "tour", "settings"]
## A value of one, at most: an id, a number, a secret, a brief's words.
const VALUE_MOST := 400

static var _arguments: PackedStringArray = PackedStringArray()
static var _read: bool = false


## The link the app was started with, or "". A Mac hands a brickworks: link
## to the engine as an argument of its own, --uri="brickworks://...", quotes
## and all (Godot's application:openURLs:), where Linux and Windows give the
## link itself.
static func given() -> String:
	if OS.has_feature("web"):
		return ""
	return given_in(OS.get_cmdline_args())


## [method given] of [param arguments]: the first that is a link, or "".
static func given_in(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		var link: String = argument.trim_prefix(URI_ARGUMENT).trim_prefix("\"").trim_suffix("\"") \
			if argument.begins_with(URI_ARGUMENT) else argument
		if is_link(link):
			return link
	return ""


## How the engine passes a link the system opened the app with on a Mac.
const URI_ARGUMENT := "--uri="


## Whether [param text] is a brickworks: link or a brickworks.diy address.
static func is_link(text: String) -> bool:
	return not _site_path(text).is_empty()


## Why [param text], pasted into File › Open a link… (Main.open_link_asked),
## is no link to open, as the field says it; "" for one of ours.
static func refusal(text: String) -> String:
	if is_link(text):
		return ""
	return TranslationServer.translate("That is not a Brickworks link: it starts https://brickworks.diy/ or brickworks://")


## The given link's arguments ([method arguments_of]), read once.
static func arguments() -> PackedStringArray:
	if not _read:
		_read = true
		_arguments = arguments_of(given())
	return _arguments


## The page the given link names when the app has nothing to open for it:
## its https address, for the browser; "" when the app opens it, or there
## is no link.
static func page() -> String:
	return page_of(given())


## [method page] of [param link]: one another start handed this window
## (DeskHandoff).
static func page_of(link: String) -> String:
	if link.is_empty() or not arguments_of(link).is_empty() or _studio(_site_path(link)):
		return ""
	return "https://" + HOSTS[0] + _site_path(link)


## Whether [param path] is the studio's own address (/app, with what it asks
## or not): the app itself, even when it asks nothing of it.
static func _studio(path: String) -> bool:
	var bare: String = path.get_slice("?", 0)
	return bare == "/app" or bare == "/app/"


## [param link] as the app's own arguments ("--view=ID", "--build"), the
## names in [constant KEYS] alone; empty for a link to nothing the app opens.
##
##   /m/ID               --view=ID          the model, in the viewer
##   /m/ID/steps         --view=ID --build  its build, step by step
##   /m/ID/v/N           --view=ID --v=N    a version of it
##   /library/ID         --library=ID       a set of the library
##   /library/ID/steps   --library=ID --build
##   /app?copy=ID&...    --copy=ID ...      the studio's own address
static func arguments_of(link: String) -> PackedStringArray:
	var out := PackedStringArray()
	var path: String = _site_path(link)
	if path.is_empty():
		return out
	var query: String = path.get_slice("?", 1) if path.contains("?") else ""
	var parts: PackedStringArray = path.get_slice("?", 0).split("/", false)
	var pairs: Dictionary = _pairs(query)
	if parts.size() == 1 and parts[0] == "app":
		for key: String in pairs:
			out.append(("--" + key) if str(pairs[key]).is_empty() else "--%s=%s" % [key, pairs[key]])
		return out
	if parts.size() >= 2 and parts[0] == "m":
		out.append("--view=" + parts[1])
		if parts.size() == 3 and parts[2] == "steps":
			out.append("--build")
			if pairs.has("step"):
				out.append("--step=" + str(pairs["step"]))
		elif parts.size() == 4 and parts[2] == "v":
			out.append("--v=" + parts[3])
		elif parts.size() != 2:
			return PackedStringArray()
		return out
	if parts.size() >= 2 and parts[0] == "library" and (parts.size() == 2 or parts[2] == "steps"):
		out.append("--library=" + parts[1])
		if parts.size() == 3:
			out.append("--build")
		return out
	return out


## The saved model the given link asks the studio for ([method saved_model_of]),
## or "": on the desktop alone, where the web's page passes its own ?model=.
static func saved_model() -> String:
	return "" if OS.has_feature("web") else saved_model_of(given())


## The saved model of this computer's own a studio link asks for,
## /app?model=user://models/NAME.ldr (/profile's In your studio card,
## web/profile.js yoursAt, sent here by web/desktop-links.js), or "". Not one
## of [constant KEYS]: the web's ?model= is its --model, which names any file
## and opens in place of the work left; a link names only a model saved here
## (ModelStore.SAVE_DIR, one file, no folder), which opens first, beside that
## work (Main._asked_first). It opened the studio with nothing asked.
static func saved_model_of(link: String) -> String:
	var path: String = _site_path(link)
	if not _studio(path) or not path.contains("?"):
		return ""
	for pair: String in path.get_slice("?", 1).split("&", false):
		if pair.get_slice("=", 0).uri_decode() != "model" or not pair.contains("="):
			continue
		var value: String = pair.substr(pair.find("=") + 1).uri_decode()
		var name: String = value.trim_prefix(ModelStore.SAVE_DIR).trim_suffix(".ldr")
		var plain: bool = value.begins_with(ModelStore.SAVE_DIR) and value.ends_with(".ldr") \
			and value.length() <= VALUE_MOST and not name.strip_edges().is_empty() \
			and name.validate_filename() == name and not name.begins_with(".") \
			and not name.contains("\n") and not name.contains("\r")
		return value if plain else ""
	return ""


## The query's names in [constant KEYS], each to its value, decoded.
static func _pairs(query: String) -> Dictionary:
	var pairs: Dictionary = {}
	for pair: String in query.split("&", false):
		var key: String = pair.get_slice("=", 0).uri_decode()
		var value: String = pair.substr(pair.find("=") + 1).uri_decode() if pair.contains("=") else ""
		if key in KEYS and not pairs.has(key) and value.length() <= VALUE_MOST \
				and not value.contains("\n") and not value.contains("\r"):
			pairs[key] = value
	return pairs


## The site's path and query [param text] names ("/m/ID?x=1"), or "" when it
## is no link of ours. brickworks://brickworks.diy/m/ID, brickworks:///m/ID,
## brickworks://m/ID and https://brickworks.diy/m/ID all name /m/ID.
static func _site_path(text: String) -> String:
	var rest: String = text.strip_edges()
	if rest.begins_with(SCHEME):
		rest = rest.substr(SCHEME.length()).trim_prefix("//")
		for host: String in HOSTS:
			if rest == host or rest.begins_with(host + "/") or rest.begins_with(host + "?"):
				rest = rest.substr(host.length())
				break
	elif rest.begins_with("https://") or rest.begins_with("http://"):
		rest = rest.substr(rest.find("//") + 2)
		var host: String = rest.get_slice("/", 0).get_slice("?", 0).to_lower()
		if not host in HOSTS:
			return ""
		rest = rest.substr(host.length())
	else:
		return ""
	rest = rest.get_slice("#", 0)
	if not rest.begins_with("/"):
		rest = "/" + rest
	return rest
