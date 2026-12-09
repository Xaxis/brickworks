## Whether Brickworks can be reached now: the app bar's offline mark and the
## bell's line saying so (uxfixE; uxaudit4 item 4: "offline there is no sign
## until something fails", the gallery, sharing and sign-in each failing on
## their own, later, in words of their own).
##
## Heard two ways. In a browser, the page's own online and offline events
## (navigator.onLine), at once. Everywhere, every answer to a request the app
## makes of Brickworks itself (PageFetch.ask): one that could not connect
## marks it offline, any answer from the server marks it online again. A
## site that is not Brickworks (a shop, a part's picture) failing says
## nothing about Brickworks.
##
##   Online.board().changed.connect(_show_offline)   # the app bar
##   Online.check(self)                              # Retry
class_name Online
extends RefCounted

## Offline began or ended.
signal changed(offline: bool)

var offline: bool = false
var _listening: JavaScriptObject = null

## Set by a check about being offline (uxfixe_err_probe). Two hundred probes
## and the docs' pictures point Brickworks at a port nobody answers
## (BRICKWORKS_API) only to keep the live site out of them: heard, each came
## up offline, an Offline mark in its app bar and the bell's dot lit, its
## pictures not the app a person online sees. Under --script the answers say
## nothing unless this is on, as a probe's settings are not kept unless
## ShellPrefs.kept_by_a_check is.
static var heard_by_a_check: bool = false


## The one the app keeps, on its tree (TreeKept: a static's object kept the
## app's lambdas past the tree).
static func board() -> Online:
	return TreeKept.one(&"online", Online) as Online


static func is_offline() -> bool:
	return board().offline


## Offline now, or not; heard once a change.
static func set_offline(now: bool) -> void:
	var it: Online = board()
	if it.offline == now:
		return
	it.offline = now
	it.changed.emit(now)


## The answer [param done] (PageFetch.ask's [result, code, headers, body]) to
## a request of [param url]: Brickworks' own answers alone say whether it can
## be reached.
static func heard(url: String, done: Array) -> void:
	if done.size() < 2 or not ours(url):
		return
	if not heard_by_a_check and OS.get_cmdline_args().has("--script"):
		return
	var result: int = int(done[0])
	if result in [HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CANT_RESOLVE,
			HTTPRequest.RESULT_CONNECTION_ERROR]:
		set_offline(true)
	elif result == HTTPRequest.RESULT_SUCCESS and int(done[1]) > 0:
		set_offline(false)


## Whether [param url] is Brickworks' own.
static func ours(url: String) -> bool:
	var base: String = Deployment.api_base()
	return not base.is_empty() and url.begins_with(base)


## In a browser, the page's online and offline events heard from now on, and
## how it is now. Nothing off the web: there the answers alone say it.
static func watch_page() -> void:
	if not OS.has_feature("web"):
		return
	var it: Online = board()
	if it._listening != null:
		return
	var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if window == null:
		return
	# A method, not a lambda made in a static: one of those aborted the app
	# at quit (TreeKept).
	it._listening = JavaScriptBridge.create_callback(it._on_page)
	window.brickworksOnline = it._listening
	JavaScriptBridge.eval("""
		(function () {
			var say = function () { window.brickworksOnline(navigator.onLine ? 1 : 0); };
			window.addEventListener('online', say);
			window.addEventListener('offline', say);
		})();
	""", true)
	set_offline(not bool(JavaScriptBridge.eval("navigator.onLine ? 1 : 0", true)))


## The page's event: [1] online, [0] offline.
func _on_page(arguments: Array) -> void:
	set_offline(not arguments.is_empty() and not bool(arguments[0]))


## Retry: Brickworks asked again (its front page's head), which marks it
## online or offline as the answer says (PageFetch hears it).
static func check(host: Node) -> void:
	if host == null or not host.is_inside_tree():
		return
	if OS.has_feature("web") and not bool(JavaScriptBridge.eval("navigator.onLine ? 1 : 0", true)):
		return
	await PageFetch.ask(host, Deployment.api_base() + "/", PackedStringArray(), HTTPClient.METHOD_HEAD,
		"", 8.0)
