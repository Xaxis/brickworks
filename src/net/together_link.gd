## A Build together link, read without the session itself (Together, which
## Later loads the first time a session is joined or Build together… is
## opened): the secret in a page's address or a pasted link, and the session
## this tab was in before a reload, which every start asks after
## (Main._maybe_join_together).
class_name TogetherLink
extends RefCounted

## Where the session this tab is in is kept with the tab (TabSession.path),
## so a reload or a restart goes back into it by itself.
const KEPT_FILE := "together.txt"


## The secret from a Build together link (its page, …/together/SECRET, or the
## studio's, …/app?together=SECRET), or the secret itself; "" when it is
## none of them.
static func secret_in(address: String) -> String:
	var said: String = address.strip_edges()
	for mark: String in ["together=", "/together/"]:
		var at: int = said.find(mark)
		if at >= 0:
			said = said.substr(at + mark.length())
			for stop: String in ["&", "#", " ", "?", "/"]:
				if said.find(stop) >= 0:
					said = said.substr(0, said.find(stop))
			break
	return said if RegEx.create_from_string("^[A-Za-z0-9_-]{32}$").search(said) != null else ""


## What a link's own page is told of its session, asked by somebody not
## signed in yet (api/together.js op=invite, invitepage 2026-12-09):
## {code, title, by, parts}. [code] the answer's status (200, 404 for a
## link nobody made, 410 for an ended session), 0 when nothing answered;
## [by] the designer's shown name, "" for one a visitor may not be shown.
static func invitation(host: Node, base_url: String, secret: String) -> Dictionary:
	var out: Dictionary = {"code": 0, "title": "", "by": "", "parts": 0, "off": false}
	if secret_in(secret).is_empty():
		return out
	var got: Array = await PageFetch.ask(host, "%s/api/together?op=invite" % base_url,
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST,
		JSON.stringify({"s": secret}), 20.0)
	out["code"] = int(got[1]) if int(got[0]) == HTTPRequest.RESULT_SUCCESS else 0
	var body: Variant = JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8()) \
		if out["code"] == 200 else null
	if body is Dictionary:
		out["title"] = str((body as Dictionary).get("title", "")).strip_edges().left(120)
		out["by"] = str((body as Dictionary).get("by", "")).strip_edges().left(40)
		out["parts"] = int((body as Dictionary).get("parts", 0))
		# The owner turned the link off (togetherguest): nobody new joins.
		out["off"] = (body as Dictionary).get("off") == true
	return out


## What the session's tab asks somebody signed out who opened a Build together
## link (togetherguest; Main._together_guest_ask): whose build of what, and
## that a name is all it takes.
static func guest_words(by: String, title: String) -> String:
	if not by.is_empty() and not title.is_empty():
		return _said("%s invites you to build “%s” with them, live. No account needed: tell them your name.") \
			% [by, title]
	if not title.is_empty():
		return _said("You are invited to build “%s”, live. No account needed: tell the others your name.") % title
	return _said("You are invited to build with them, live. No account needed: tell the others your name.")


## A device's own random name for joining as a guest (api/together.js keys it,
## so a guest the owner took out stays out from this device): made once, never
## anything of the person. In a browser it is the site's localStorage, written
## at once: user:// reaches the browser's storage on its own schedule, and a
## reload a moment after the first join made a name of its own again.
const DEVICE_KEY := "brickworks.guest_device"


static func guest_device() -> String:
	var shape := RegEx.create_from_string("^[a-z0-9]{8,32}$")
	var kept: String = ""
	if OS.has_feature("web"):
		var got: Variant = JavaScriptBridge.eval("(() => { try { return localStorage.getItem(%s) || ''; }"
			% JSON.stringify(DEVICE_KEY) + " catch (e) { return ''; } })()", true)
		kept = str(got) if got != null else ""
	else:
		kept = str(ShellPrefs.value("guest_device"))
	if shape.search(kept) != null:
		return kept
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(10)
	var made: String = ""
	for b: int in bytes:
		made += "%02x" % b
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(() => { try { localStorage.setItem(%s, %s); } catch (e) {} })()"
			% [JSON.stringify(DEVICE_KEY), JSON.stringify(made)], true)
	else:
		ShellPrefs.put("guest_device", made)
	return made


## What the way in says to somebody signed out who opened a Build together
## link (Main._together_door): whose build of what, in the app's language;
## the parts of it the page was not told left out.
static func door_words(by: String, title: String) -> String:
	if not by.is_empty() and not title.is_empty():
		return _said("Sign in to join %s’s build of “%s”") % [by, title]
	if not by.is_empty():
		return _said("Sign in to join %s’s build") % by
	if not title.is_empty():
		return _said("Sign in to join the build of “%s”") % title
	return _said("Sign in to join the build")


## The line under [method door_words]: what signing in then does.
static func door_reason() -> String:
	return _said("You join as soon as you are in: every part either of you puts down shows for both.")


## [param english] in the app's language (no lambda in a static: TreeKept).
static func _said(english: String) -> String:
	return String(TranslationServer.translate(english))


## Where a browser keeps this tab's changes on their way: by its session's
## id, which the next page to take the session up reads.
static func page_key() -> String:
	return "brickworks.together_pending." + TabSession.id()


## What a browser kept of this tab's changes on their way, or "".
static func page_kept() -> String:
	var got: Variant = JavaScriptBridge.eval(("(() => { const key = %s; try { return localStorage.getItem(key)"
		+ " || sessionStorage.getItem(key) || ''; } catch (e) { return ''; } })()") % JSON.stringify(page_key()),
		true)
	return str(got) if got != null else ""


## The session this tab was in when it was reloaded or closed, or "".
static func kept_secret() -> String:
	var path: String = TabSession.path(KEPT_FILE)
	if FileAccess.file_exists(path):
		return secret_in(FileAccess.get_file_as_string(path))
	# A browser stores user:// on its own schedule, half a minute and more
	# on a loaded machine (ModelStore._tell_page_wrote): a tab closed sooner
	# has not this file, but its changes on their way, kept at once, name
	# the session too.
	if OS.has_feature("web"):
		var words: String = page_kept()
		var kept: Variant = JSON.parse_string(words) if not words.is_empty() else null
		if kept is Dictionary:
			return secret_in(str((kept as Dictionary).get("s", "")))
	return ""
