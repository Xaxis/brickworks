## What the web build keeps apart from the pack the engine waits for
## (tools/web/pck_split.py), fetched by the page (src/boot/shell.html) and
## written into the engine's files under [constant DIR].
##
## A first visit waited for one pack of 8.4 MB before the engine said a
## word, and most of it was not code (webload, 2026-10-30). Now the engine
## waits for the code alone and compiles it while the rest comes:
##
##   [constant DATA]: what the start reads (the catalogue, the models,
##   LDraw's tables), a pack mounted before the catalogue (main.gd's _ready).
##   [constant PRIMITIVES]: LDraw's primitives, the files themselves, read
##   where they are written ([method primitive]), fetched the first time a
##   part is built from LDraw's text (CustomParts, PartForge).
##   [constant HDRI]: Studio's photographed light, each panorama's texture
##   read where it is written ([method hdri]), fetched the first time Studio
##   lights a picture by one (StudioRender).
##   [constant FONTS]: the booklet's type, each face as imported, read where
##   it is written ([method font]), fetched the first time a booklet's PDF or
##   pages are made (BookletPdf, BookletPng). In the data pack it was 1.1 MB
##   the start waited for, Noto Emoji 0.6 of it (webfaults, 2026-11-14).
##
##   [constant CODE]: the scripts no first visit runs before its Welcome (the
##   assistant, the booklet's makers, Render, prints, Brickify...; the list is
##   tools/web/start_closure.py START_LATER's other side), 2.7 MB of the data
##   pack's 5.9 (brotli) that a stranger's start waited for (speed1,
##   2026-12-11). Fetched after the data pack and written as files where
##   res:// finds what no pack has, so nothing is mounted; the start does not
##   wait for it unless its address opens something (Main), and Later asks
##   for it at once when a class of it is wanted sooner ([method code_for]).
##   With it, the elements to order (PartLibrary's elements.json, 0.45 MB the
##   start waited for in the data pack and no first visit reads, speed4).
##
##   A language's words: each its own file, written before the engine starts
##   for a visitor whose address or site names it, else when asked
##   ([method words]).
##
## Only [constant DATA] is a pack: it is mounted before any worker opens a
## file. A pack mounted while the app runs changes the engine's table of
## files while a worker may be reading it. Elsewhere than the web, and in a
## web build whose pack was not split, everything is in res:// and nothing
## is waited for.
class_name WebPacks
extends RefCounted

const DIR := "/packs/"
const DATA := "data"
const PRIMITIVES := "primitives"
const HDRI := "hdri"
const FONTS := "fonts"
const CODE := "code"
## A file each is whole without: how a build that was not split is told.
const _IN_THE_PACK: Dictionary = {
	DATA: "res://assets/web/catalogue.bin",
	PRIMITIVES: "res://assets/ldraw/p/stud.dat",
	HDRI: "res://assets/hdri/studio_small_09.hdr",
	FONTS: "res://assets/fonts/LiberationSans-Regular.ttf",
	CODE: "res://src/ai/assistant.gd",
}
## Whether [constant CODE] is written in: read by a worker's Later too, so a
## plain flag rather than [member _here].
static var _code_here: bool = false
## How long a worker's Later waits for the page's thread to write the late
## code in ([method code_for]).
const WORKER_WAIT_MS := 30000

## Those mounted or found here, by name; those that came and would not
## mount. The page's thread only.
static var _here: Dictionary = {}
static var _broken: Dictionary = {}
static var _asked: Dictionary = {}


## Whether [param name] can be read now.
static func here(name: String) -> bool:
	if _here.has(name) or not OS.has_feature("web"):
		return true
	var whole: String = str(_IN_THE_PACK.get(name, ""))
	var in_the_pack: bool = ResourceLoader.exists(whole) if name in [HDRI, FONTS, CODE] \
		else FileAccess.file_exists(whole)
	if in_the_pack:
		_here[name] = true
		_code_here = _code_here or name == CODE
		return true
	if _broken.has(name) or not FileAccess.file_exists(DIR + name + ".here"):
		return false
	if name == DATA and not ProjectSettings.load_resource_pack(DIR + "index.data.pck", false):
		push_error("WebPacks: %sindex.data.pck came but would not mount" % DIR)
		_broken[name] = true
		return false
	_here[name] = true
	_code_here = _code_here or name == CODE
	return true


## Before the script at [param path] is loaded: on the web, the late code
## written in if that script is part of it and has not come yet. The page is
## asked to write what it has, or to fetch it now and wait (the page's
## brickworksCodeNow: a request of its own for the same file, which the
## browser answers from the fetch already under way). On a worker, which
## cannot ask the page, it waits up to [constant WORKER_WAIT_MS] for the
## page's thread to write it. Anywhere else, or a script of the start's,
## nothing to do. The same for a file of data that comes with the late code
## (PartLibrary's elements.json, pck_split.AFTER_THE_START; speed4).
static func code_for(path: String) -> void:
	if _code_here or not OS.has_feature("web"):
		return
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		var until: int = Time.get_ticks_msec() + WORKER_WAIT_MS
		while not FileAccess.file_exists(DIR + CODE + ".here") and not _readable(path) \
				and Time.get_ticks_msec() < until:
			OS.delay_msec(20)
		return
	if here(CODE) or _readable(path):
		return
	# The page told which file held it (brickworksPacks.code.by): a first act
	# that waits for the late code is named by what it asked for (speed5).
	JavaScriptBridge.eval("window.brickworksCodeNow && window.brickworksCodeNow(%s)" % JSON.stringify(path), true)
	if not here(CODE):
		push_error("WebPacks: %s is in the code that comes after the start, and it did not come" % path)


## [method code_for] for a caller that awaits anyway (a script compiled in the
## background, Later.script_in_background): on the web, the late code awaited
## a frame at a time until it has come, never with the page's thread held. The
## booklet's maker, readied on a worker as a stranger's Welcome laid the bare
## plate (Main._ready_the_pages), held the page there until all of the late
## code had come: 8.6 s on a 1 Mbps line, the length of the rest of
## index.code.bin on slow 3G, at the first act (speed5, 2026-12-12). True once
## [param path] can be read (at once anywhere but the web); false if the code
## did not come ([method need]), when [method code_for] still asks for it.
static func code_soon(path: String) -> bool:
	if _code_here or not OS.has_feature("web") or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return true
	if here(CODE) or _readable(path):
		return true
	return await need(CODE)


## A script res:// can load, or a file it can read.
static func _readable(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


## Before a language's words are read (Language.apply): on the web, the
## file at [param path] (res://locale/<code>.po) is not in the engine's pack
## but in one of its own beside it (index.<code>.bin, tools/web/pck_split.py),
## 0.19 MB each that every visitor waited for and an English one never read
## (speed3, 2026-12-11). The page wrote in the one its address or the site
## named before the engine started; another (chosen in Settings, or kept only
## in the app's own settings) the page fetches now, its thread held until it
## is here (the page's brickworksLanguageNow). True once [param path] can be read.
## The page's thread only: a worker cannot ask the page, and gets false.
static func words(code: String, path: String) -> bool:
	if not OS.has_feature("web") or FileAccess.file_exists(path):
		return true
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return false
	JavaScriptBridge.eval("window.brickworksLanguageNow && window.brickworksLanguageNow(%s)" % JSON.stringify(code), true)
	return FileAccess.file_exists(path)


## Ask the page for [param name], once: it is fetched and written while
## the app goes on. The page's thread only (a worker cannot ask the page).
static func ask(name: String) -> void:
	if _asked.has(name) or here(name):
		return
	_asked[name] = true
	JavaScriptBridge.eval("window.brickworksPack && window.brickworksPack(%s)" % JSON.stringify(name), true)


## Ask for [param name] and wait for it, a frame at a time: true once it
## can be read, false once the page has given up on it (its state is
## window.brickworksPacks[name], which says why).
static func need(name: String) -> bool:
	ask(name)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not here(name):
		if tree == null or _broken.has(name) or _given_up(name):
			return false
		await tree.process_frame
	return true


static func _given_up(name: String) -> bool:
	return bool(JavaScriptBridge.eval(
		"!!(window.brickworksPacks && window.brickworksPacks[%s] && window.brickworksPacks[%s].gave_up)"
		% [JSON.stringify(name), JSON.stringify(name)], true))


## Where LDraw's primitive [param key] (normalised, under p/) is written on
## the web once [constant PRIMITIVES] has come, or "" elsewhere. Safe on
## any thread: it only names the place.
static func primitive(key: String) -> String:
	return DIR + PRIMITIVES + "/" + key if OS.has_feature("web") else ""


## The panorama [param path] (res://assets/hdri/...) as it can be loaded:
## itself where the build has it, or on the web its texture where
## [constant HDRI] is written.
static func hdri(path: String) -> String:
	if not OS.has_feature("web") or ResourceLoader.exists(path):
		return path
	return DIR + HDRI + "/" + path.get_file() + ".ctex"


## The face [param path] (res://assets/fonts/...) as it can be loaded:
## itself where the build has it, or on the web as imported where
## [constant FONTS] is written. Safe on any thread: it only names the place.
static func font(path: String) -> String:
	if not OS.has_feature("web") or ResourceLoader.exists(path):
		return path
	return DIR + FONTS + "/" + path.get_file() + ".fontdata"
