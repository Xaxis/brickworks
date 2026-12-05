## Sign in with orangecheck on the desktop, through the person's own browser
## (2026-10-24, orangecheck's "Sign in from an app or a game",
## ochk.io/docs/integration/native-sign-in, whose Godot script this is).
##
## The app cannot open orangecheck's sign-in window, and cannot keep a
## secret: anybody can read what ships in it. So it listens on 127.0.0.1, at
## any free port, and opens orangecheck's authorize page in the browser with
## a PKCE challenge (RFC 7636) and that address to come back to. The person
## signs in there, and orangecheck asks them every time whether to sign in
## to Brickworks in an app on this device. The browser comes back here with
## a one-time code, which [Account] posts to the deployment with the
## verifier only this run knows (api/orangecheck.js ?op=native); the
## deployment trades it for the token and a Brickworks session. Nothing
## secret is in the app.
##
## Sign in with Google and with GitHub go the same way (signin3,
## 2026-11-24): with [member way] set, the browser opens the deployment's
## own /auth/google or /auth/github with this address, the state and the
## challenge (api/_ways.js), and comes back here with a code sealed for the
## verifier only this run knows, traded at ?op=way_app.
class_name OrangecheckSignIn
extends Node

## Over: {code, code_verifier, redirect_uri} for the deployment, or
## {reason}: "access_denied" (the person said no), "timeout" or
## "cancelled" (a newer sign-in, or one by email).
signal answered(answer: Dictionary)

## Where orangecheck is, as the deployment says (Deployment.orangecheck_native).
var project_key: String = ""
## One of the addresses the project proves, the deployment's own.
var audience: String = ""
var auth_host: String = "https://ochk.io"
var timeout_seconds: float = 300.0
## "google" or "github": the deployment's own sign-in with it, at
## [member way_base] (Deployment.api_base()), instead of orangecheck's.
var way: String = ""
var way_base: String = ""
## False to open nothing: a probe opens the link in a browser of its own.
var open_browser: bool = true

const CALLBACK_PATH := "/oc/callback"

## Past this, a request is no browser's coming back: answered 404, and closed.
const MOST_BYTES := 16384

var _server: TCPServer
var _peers: Array[StreamPeerTCP] = []
## What each peer has sent so far: a browser's request arrives in as many
## pieces as it likes, and is answered once its headers have ended.
var _heads: Dictionary = {}
var _verifier: String = ""
var _state: String = ""
var _redirect_uri: String = ""
var _deadline_ms: int = 0


func _ready() -> void:
	set_process(_server != null)


## Listen, and open orangecheck in the browser: the link it opened, or ""
## when nothing could listen, and nothing is answered.
func start() -> String:
	_stop()
	_server = TCPServer.new()
	# 127.0.0.1 only, any free port: never "localhost", which a hosts file
	# can point anywhere.
	if _server.listen(0, "127.0.0.1") != OK:
		_server = null
		return ""
	_redirect_uri = "http://127.0.0.1:%d%s" % [_server.get_local_port(), CALLBACK_PATH]
	var crypto := Crypto.new()
	_verifier = _b64url(crypto.generate_random_bytes(32))
	_state = _b64url(crypto.generate_random_bytes(16))
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(_verifier.to_ascii_buffer())
	var challenge: String = _b64url(sha.finish())
	var query := {
		"project": project_key,
		"redirect_uri": _redirect_uri,
		"state": _state,
		"code_challenge": challenge,
		"code_challenge_method": "S256",
	}
	if not audience.is_empty():
		query["audience"] = audience
	_deadline_ms = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	set_process(true)
	var url: String = auth_host.rstrip("/") + "/native/authorize?" + _encode(query)
	if not way.is_empty():
		url = way_base.rstrip("/") + "/auth/" + way + "?" + _encode(
			{"app": _redirect_uri, "state": _state, "code_challenge": challenge})
	if open_browser:
		Outside.open_link(url)
	return url


## Stop listening, answered as cancelled when it was.
func cancel() -> void:
	if _server != null:
		_finish({"reason": "cancelled"})


func _exit_tree() -> void:
	_stop()


func _process(_delta: float) -> void:
	if _server == null:
		return
	if Time.get_ticks_msec() > _deadline_ms:
		_finish({"reason": "timeout"})
		return
	while _server != null and _server.is_connection_available():
		_peers.append(_server.take_connection())
	for peer: StreamPeerTCP in _peers.duplicate():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(peer)
			_heads.erase(peer)
			continue
		var available: int = peer.get_available_bytes()
		if available <= 0:
			continue
		var head: PackedByteArray = _heads.get(peer, PackedByteArray())
		head.append_array(peer.get_data(available)[1])
		var text: String = head.get_string_from_utf8()
		if not text.contains("\r\n\r\n") and head.size() < MOST_BYTES:
			_heads[peer] = head
			continue
		_peers.erase(peer)
		_heads.erase(peer)
		_answer(peer, text)
		if _server == null:
			return


func _answer(peer: StreamPeerTCP, head: String) -> void:
	# The request line: GET /oc/callback?code=…&state=… HTTP/1.1
	var target: String = head.get_slice("\r\n", 0).get_slice(" ", 1)
	var path: String = target.get_slice("?", 0)
	var params: Dictionary = _decode(target.get_slice("?", 1) if target.contains("?") else "")
	# Anything else on this port, or another state, is not this sign-in:
	# keep waiting.
	if path != CALLBACK_PATH or str(params.get("state", "")) != _state:
		_reply(peer, 404, "Not found.")
		return
	if params.has("code"):
		_reply(peer, 200, "Back to Brickworks to finish signing in. You can close this tab.")
		_finish({"code": str(params["code"]), "code_verifier": _verifier, "redirect_uri": _redirect_uri})
	else:
		_reply(peer, 200, "Signing in was cancelled. You can close this tab.")
		_finish({"reason": str(params.get("error", "access_denied"))})


func _finish(answer: Dictionary) -> void:
	_stop()
	answered.emit(answer)


func _stop() -> void:
	set_process(false)
	for peer: StreamPeerTCP in _peers:
		peer.disconnect_from_host()
	_peers.clear()
	_heads.clear()
	if _server != null:
		_server.stop()
		_server = null


## The page the browser shows once it has come back here (ocbutton,
## 2026-12-05): one card in the site's colours, light or dark as the
## browser is, its words, and for orangecheck's sign-in orangecheck's tile
## over them (assets/ui/orangecheck-mark-tile.svg, @orangecheck/mark 0.4.0,
## as the sign-in's button draws it): it was a bare line of system type.
const PAGE_STYLE := ("<style>:root{color-scheme:light dark}body{margin:0;min-height:100vh;display:grid;"
	+ "place-items:center;font:16px/1.5 system-ui,-apple-system,'Segoe UI',sans-serif;background:#f4f4f2;color:#111317}"
	+ "main{box-sizing:border-box;width:min(24rem,calc(100vw - 2rem));padding:2rem 1.5rem;text-align:center;"
	+ "background:#fff;border:1px solid rgba(17,19,23,.2);border-radius:14px}"
	+ "b{display:block;font-size:1.25rem;margin:0 0 .5rem}p{margin:0;color:#454a54}svg{display:block;margin:0 auto 1rem}"
	+ "@media (prefers-color-scheme:dark){body{background:#0e1013;color:#f3f4f6}"
	+ "main{background:#15171b;border-color:rgba(255,255,255,.16)}p{color:#b4b9c2}}</style>")
const TILE_SVG := ("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 24 24\" width=\"40\" height=\"40\" "
	+ "aria-hidden=\"true\"><rect width=\"24\" height=\"24\" rx=\"6.25\" fill=\"#0A0A0A\"/>"
	+ "<g transform=\"translate(4.25 7.15) scale(0.97)\"><polygon points=\"0,3 6,6 6,10 0,7\" fill=\"#FB933C\"/>"
	+ "<polygon points=\"6,6 16,1 16,5 6,10\" fill=\"#EA580B\"/>"
	+ "<polygon points=\"0,3 2,2 6,4 14,0 16,1 6,6\" fill=\"#F5F2EF\"/></g></svg>")


func _reply(peer: StreamPeerTCP, status: int, text: String) -> void:
	var body: String = ("<!doctype html><html lang=en><meta charset=utf-8>"
		+ "<meta name=viewport content=\"width=device-width,initial-scale=1\"><title>Brickworks</title>" + PAGE_STYLE
		+ "<main>%s<b>Brickworks</b><p>%s</p></main>" % [TILE_SVG if way.is_empty() else "", text.xml_escape()])
	var bytes: PackedByteArray = body.to_utf8_buffer()
	var head: String = ("HTTP/1.1 %d %s\r\nContent-Type: text/html; charset=utf-8\r\n"
		+ "Content-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n") % [
		status, "OK" if status == 200 else "Not Found", bytes.size()]
	peer.put_data(head.to_utf8_buffer())
	peer.put_data(bytes)
	peer.disconnect_from_host()


static func _b64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")


static func _encode(query: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in query:
		parts.append("%s=%s" % [key, str(query[key]).uri_encode()])
	return "&".join(parts)


static func _decode(query: String) -> Dictionary:
	var out := {}
	for pair: String in query.split("&", false):
		out[pair.get_slice("=", 0).uri_decode()] = pair.get_slice("=", 1).uri_decode() if pair.contains("=") else ""
	return out
