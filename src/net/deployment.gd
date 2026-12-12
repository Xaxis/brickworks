## What the deployment says about itself, asked once at start-up.
##
## Two things: where the part geometry this build did not ship is served
## from — the library is larger than a deployment can hold as files, so
## most of it lives somewhere else, and only the deployment knows where —
## and whether it has accounts, with where to sign in if it does. Since
## 2026-10-11 everyone who uses Brickworks signs in; [Account] reads that
## half of the answer.
##
## The question goes to /api/account, which is where builds already out
## ask it, accounts or not.
class_name Deployment
extends Node

## Where the endpoint lives when the app is not itself being served from
## there. The web build asks its own origin.
const HOSTED := "https://brickworks.diy"

## What a probe's, a check's or an agent's run asks in place of [constant
## HOSTED] when BRICKWORKS_API names nothing: a port on this machine nobody
## listens on (the one probes already name for "no deployment"), so
## every question fails at once and here. Two probes run without
## BRICKWORKS_API made accounts on the live site (startdrops' account
## probe, a tabs run at 20:37Z, 2026-12-12).
const REFUSED := "http://127.0.0.1:9"

## Whether the run has been told once that the live site is refused.
static var _refusal_said: bool = false

## Where the geometry this build did not ship is served from, as the
## deployment reports it. Empty means beside the app.
var parts_url: String = ""
## Whether the deployment actually replied. False while the question is
## still out and false if it failed, which are not the same thing as a
## reply that named nothing.
var answered: bool = false
## True once the question is over, answered or not. [signal settled] is
## emitted once; anyone arriving later reads this instead of waiting.
var finished: bool = false
## [member finished], for what has no deployment to hand: a file that waits
## to learn where to fetch what its own parts are drawn from stops waiting
## then (CustomParts._fetch_until).
static var over: bool = false
## Whether this deployment has accounts, so everyone signs in. A
## deployment without them (a local server, somebody's own copy) has
## nothing to sign in to.
var accounts: bool = false
## Where sign-in is: the Supabase project and its publishable key, which
## is meant to be in a client. Served rather than compiled in, so a
## rotated key reaches a desktop build without anyone reinstalling.
var accounts_url: String = ""
var accounts_key: String = ""
## Whether everybody is offered Sign in with orangecheck (api/_oc_config.js):
## off, nobody is (SignInForm).
var orangecheck_for_everyone: bool = false
## Where the desktop opens orangecheck in the person's browser, when the
## deployment offers it (api/_oc_config.js orangecheckOffer): {project,
## auth, audience}, all public. Empty, and the desktop offers no button.
var orangecheck_native: Dictionary = {}
## Which of Google and GitHub sign people in here (api/_ways.js waysOffered):
## {google, github}, each true or false.
var ways_offered: Dictionary = {"google": false, "github": false}
## Whether signing in here also makes the person's orangecheck account
## (api/_oc_config.js: Connect's key is here), which the sign-in says.
var orangecheck_made: bool = false

## Emitted once, when the question is over, whether or not anything
## answered. Anyone waiting on it needs to hear that it failed, too.
signal settled


func _ready() -> void:
	_ask()


## The base the endpoint hangs off. The deployment itself on the web, so
## a preview asks itself rather than production; on desktop the hosted
## one, unless pointed somewhere else — which is how a local `vercel dev`
## gets exercised by the real client rather than by curl. A run that is
## not the person's own app ([method live_allowed]) is never given the
## hosted one: [constant REFUSED], said once.
static func api_base() -> String:
	if OS.has_feature("web"):
		# Absolute, not "/api/…". HTTPRequest refuses a relative URL.
		return Origin.here()
	var override: String = OS.get_environment("BRICKWORKS_API")
	if not override.is_empty():
		return override.rstrip("/")
	if not refused():
		return HOSTED
	if not _refusal_said:
		_refusal_said = true
		print("probe: the live site is refused; set BRICKWORKS_API")
	return REFUSED


## Whether this run may ask the live site: the person's own app may, and a
## probe's, a check's or an agent's run (Outside.held: a script's main loop,
## a run under probe.sh or check.sh, one a Claude Code session started) only
## when BRICKWORKS_ALLOW_LIVE=1 says so.
static func live_allowed() -> bool:
	return OS.get_environment("BRICKWORKS_ALLOW_LIVE") == "1" or not Outside.held()


## Whether [method api_base] gives [constant REFUSED] for want of anywhere
## allowed: a desktop run not let ask the live site, and named nowhere else.
static func refused() -> bool:
	return not OS.has_feature("web") and OS.get_environment("BRICKWORKS_API").is_empty() and not live_allowed()


## Wait for the answer if it is still out; at once if it is in.
func wait() -> void:
	if not finished:
		await settled


## Seconds to wait before asking again when the question went unanswered in
## a way that may pass (PartLibrary.may_pass: a timeout, a cut connection, the
## server's fault): three more tries, as a part's fetch is asked again. Asked
## once until 2026-10-20: a phone whose start-up outlasted the timeout never
## learned where the parts it did not ship live, and fetched none of them for
## the session (m127's preview: the shared racer opened without the 25 parts
## of its steering, and said only "Parts of it move"). A page answered in
## place of the endpoint is an answer, and not asked again.
const RETRY_AFTER: Array[float] = [2.0, 6.0, 12.0]


func _ask() -> void:
	# Refused (a probe's run named nowhere): nothing is there to ask, so it
	# is over at once, about when the live site's answer came before it was
	# refused, with this machine's stand-in for that answer ([method
	# _stand_in]). Settled 20 s in, after RETRY_AFTER's tries of nobody, it
	# would undo an account state a probe set meanwhile (Account.boot).
	if refused():
		api_base()
		_stand_in()
		_finish.call_deferred()
		return
	for tries: int in RETRY_AFTER.size() + 1:
		if tries > 0:
			await get_tree().create_timer(RETRY_AFTER[tries - 1], true, false, true).timeout
		var result: Array = await PageFetch.ask(self, api_base() + "/api/account", PackedStringArray(),
			HTTPClient.METHOD_GET, "", 20.0)
		if _read(result) or not PartLibrary.may_pass(int(result[0]), int(result[1])):
			break
	_finish()


## A refused run's answer, asked of nobody: the live site's as it is made
## (api/account.js), from this machine's .env or environment, the public
## names only: accounts at SUPABASE_URL with SUPABASE_PUBLISHABLE_KEY, parts
## at PARTS_URL. 452 probes in the suite read these from brickworks.diy's
## answer before it was refused (a throwaway's sign-in, a signed-out door);
## the API itself stays [constant REFUSED]. No .env, no answer.
func _stand_in() -> void:
	var url: String = _local("SUPABASE_URL").rstrip("/")
	var key: String = _local("SUPABASE_PUBLISHABLE_KEY")
	accounts = not url.is_empty() and not key.is_empty()
	answered = accounts
	if accounts:
		accounts_url = url
		accounts_key = key
		parts_url = _local("PARTS_URL")


## [param name] from the environment, else from res://.env (quoted or not).
static func _local(name: String) -> String:
	if OS.has_environment(name):
		return OS.get_environment(name)
	var file: FileAccess = FileAccess.open("res://.env", FileAccess.READ)
	if file == null:
		return ""
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if line.begins_with(name + "="):
			return line.substr(name.length() + 1).strip_edges().lstrip("\"'").rstrip("\"'")
	return ""


## Take in the answer to one ask ([param result], as
## [signal HTTPRequest.request_completed] gives it). Whether it was one.
func _read(result: Array) -> bool:
	# Parsed through an instance rather than JSON.parse_string, which
	# pushes an engine error when the body is not JSON. It often is not:
	# a deployment with no functions behind it answers every path with
	# the page. Offline is not worth a red line either.
	var json := JSON.new()
	var text: String = (result[3] as PackedByteArray).get_string_from_utf8()
	if int(result[1]) == 200 and json.parse(text) == OK \
			and typeof(json.data) == TYPE_DICTIONARY:
		var body: Dictionary = json.data
		answered = true
		var named: Variant = body.get("parts_url")
		parts_url = str(named) if named != null else ""
		accounts = bool(body.get("enabled", false))
		if accounts:
			accounts_url = str(body.get("url", "")).rstrip("/")
			accounts_key = str(body.get("key", ""))
			# Enabled with nowhere to sign in is no accounts at all.
			accounts = not accounts_url.is_empty() and not accounts_key.is_empty()
		var orangecheck: Variant = body.get("orangecheck")
		orangecheck_for_everyone = typeof(orangecheck) == TYPE_DICTIONARY \
			and bool((orangecheck as Dictionary).get("everyone", false))
		orangecheck_native = _native_of((orangecheck as Dictionary).get("native") \
			if typeof(orangecheck) == TYPE_DICTIONARY else null)
		orangecheck_made = typeof(orangecheck) == TYPE_DICTIONARY \
			and bool((orangecheck as Dictionary).get("connect", false))
		var ways: Variant = body.get("ways")
		for name: String in ["google", "github"]:
			ways_offered[name] = typeof(ways) == TYPE_DICTIONARY and (ways as Dictionary).get(name) == true
	return answered


## The desktop's orangecheck offer, taken only whole: a project key, an
## https host, and an audience that is an origin.
static func _native_of(said: Variant) -> Dictionary:
	if typeof(said) != TYPE_DICTIONARY:
		return {}
	var project: String = str((said as Dictionary).get("project", ""))
	var auth: String = str((said as Dictionary).get("auth", ""))
	var audience: String = str((said as Dictionary).get("audience", ""))
	var whole: bool = project.begins_with("pk_") and auth.begins_with("https://") \
		and (audience.begins_with("https://") or audience.begins_with("http://127.0.0.1:"))
	return {"project": project, "auth": auth, "audience": audience} if whole else {}


func _finish() -> void:
	finished = true
	over = true
	settled.emit()
