## A probe's run never reaches the live site's API by default, and the
## person's own app still does (liveguard, 2026-12-12).
##
## Deployment.api_base() answered HOSTED (brickworks.diy) on the desktop
## whenever BRICKWORKS_API named nothing, so two probes run without it made
## real accounts on the live site in one day (startdrops' account probe, a
## tabs run at 20:37Z). Now a run that is not the person's own app
## (Outside.held: a script's main loop, a run under probe.sh or check.sh,
## one a Claude Code session started) is given Deployment.REFUSED, a port
## here nobody listens on, and told so once; BRICKWORKS_ALLOW_LIVE=1 lets
## it ask the live site.
##
## This run, a script's, with BRICKWORKS_API and BRICKWORKS_ALLOW_LIVE taken
## away: the base is REFUSED, never HOSTED, and the account question and a
## sign-in code's ask (what made those accounts) go there and fail at once,
## unanswered. Then runs of their own, each one's whole output read, none of
## which asks anything (each reads api_base() and quits):
## - the person's kind of run: the project's own main loop (BrickworksLoop)
##   on liveguard_app.tscn, with no probe or session variable set: HOSTED,
##   and nothing said;
## - the same started from a Claude Code session (CLAUDECODE): refused;
## - a script's run (this file, --child) with nothing set: refused, and said
##   once for three asks;
## - a script's run with BRICKWORKS_ALLOW_LIVE=1: HOSTED.
##
##   godot --headless --path . --script src/dev/liveguard_probe.gd
extends SceneTree

const SAID := "probe: the live site is refused; set BRICKWORKS_API"
## The variables that make a run not the person's, or point it somewhere.
const NAMES: Array[String] = ["BRICKWORKS_API", "BRICKWORKS_ALLOW_LIVE", "CLAUDECODE", "BRICKWORKS_OPEN_NOTHING"]

var _failures: int = 0


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--child"):
		_child()
	else:
		_parent()


func _parent() -> void:
	var kept: Dictionary = {}
	for name: String in NAMES:
		if OS.has_environment(name):
			kept[name] = OS.get_environment(name)
	OS.unset_environment("BRICKWORKS_API")
	OS.unset_environment("BRICKWORKS_ALLOW_LIVE")

	var base: String = Deployment.api_base()
	_check(base == Deployment.REFUSED and base != Deployment.HOSTED,
		"this probe's run, with no BRICKWORKS_API, asks %s, not %s" % [base, Deployment.HOSTED])
	_check(not Deployment.live_allowed(), "...and is not allowed the live site")
	# The root is in the tree from the first frame: an HTTPRequest added to
	# it before then is refused unsent (ERR_UNCONFIGURED), which reads the same.
	await process_frame
	for ask: Array in [["the account question", "/api/account", HTTPClient.METHOD_GET, ""],
			["a sign-in code's ask", "/api/otp", HTTPClient.METHOD_POST, JSON.stringify({"email": "nobody@example.com"})]]:
		var began: int = Time.get_ticks_msec()
		var result: Array = await PageFetch.ask(root, Deployment.api_base() + str(ask[1]),
			PackedStringArray(["Content-Type: application/json"]), int(ask[2]), str(ask[3]), 10.0)
		var took: int = Time.get_ticks_msec() - began
		_check(root.is_inside_tree() and int(result[0]) in [HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR]
			and int(result[1]) == 0 and took < 5000,
			"...%s, sent, goes nowhere: result %d (cannot connect), HTTP %d, in %d ms" % [ask[0], int(result[0]), int(result[1]), took])

	# The app's own question at start, as Main asks it: over at once, not
	# after RETRY_AFTER's 20 s of asking nobody, with this machine's stand-in
	# for the live site's answer (.env's Supabase project and parts), so a
	# probe signs a throwaway in as it did; none without a .env.
	var url: String = SignInHelper.env("SUPABASE_URL").rstrip("/")
	var key: String = SignInHelper.env("SUPABASE_PUBLISHABLE_KEY")
	var local: bool = not url.is_empty() and not key.is_empty()
	var deployment := Deployment.new()
	var began_asking: int = Time.get_ticks_msec()
	root.add_child(deployment)
	while not deployment.finished and Time.get_ticks_msec() - began_asking < 30_000:
		await process_frame
	var settled_in: int = Time.get_ticks_msec() - began_asking
	_check(deployment.finished and settled_in < 2000 and deployment.answered == local and deployment.accounts == local
		and deployment.accounts_url == (url if local else "") and deployment.accounts_key == (key if local else ""),
		"...the app's start question is over at once (%d ms), answered by this machine's .env (%s): accounts %s, %s"
		% [settled_in, "has one" if local else "none", deployment.accounts,
			"at its project" if deployment.accounts_url == url else "not at its project"])
	deployment.queue_free()

	for name: String in ["CLAUDECODE", "BRICKWORKS_OPEN_NOTHING"]:
		OS.unset_environment(name)
	var app: Array = _run(["res://src/dev/liveguard_app.tscn"])
	_check(app[0] == 0 and _base_of(app[1], "liveguard app:") == Deployment.HOSTED and _said(app[1]) == 0,
		"the person's app (the project's main loop, nothing set) asks %s and says nothing (exit %d, said %d)"
		% [_base_of(app[1], "liveguard app:"), app[0], _said(app[1])])
	OS.set_environment("CLAUDECODE", "1")
	var agent: Array = _run(["res://src/dev/liveguard_app.tscn"])
	_check(agent[0] == 0 and _base_of(agent[1], "liveguard app:") == Deployment.REFUSED and _said(agent[1]) == 1,
		"...started from a Claude Code session it asks %s, said %d time(s)"
		% [_base_of(agent[1], "liveguard app:"), _said(agent[1])])
	OS.unset_environment("CLAUDECODE")
	var script: Array = _run(["--script", "res://src/dev/liveguard_probe.gd", "--", "--child"])
	_check(script[0] == 0 and _base_of(script[1], "liveguard child:") == Deployment.REFUSED and _said(script[1]) == 1,
		"a script's run with nothing set asks %s, and says so once for three asks (said %d, exit %d)"
		% [_base_of(script[1], "liveguard child:"), _said(script[1]), script[0]])
	OS.set_environment("BRICKWORKS_ALLOW_LIVE", "1")
	var allowed: Array = _run(["--script", "res://src/dev/liveguard_probe.gd", "--", "--child"])
	_check(allowed[0] == 0 and _base_of(allowed[1], "liveguard child:") == Deployment.HOSTED and _said(allowed[1]) == 0,
		"...with BRICKWORKS_ALLOW_LIVE=1 it asks %s (said %d)" % [_base_of(allowed[1], "liveguard child:"), _said(allowed[1])])

	for name: String in NAMES:
		if kept.has(name):
			OS.set_environment(name, str(kept[name]))
		else:
			OS.unset_environment(name)
	print("")
	print("%d FAILED" % _failures if _failures else "liveguard: every check passed")
	quit(1 if _failures else 0)


## A run of its own: [exit code, its whole output].
func _run(args: Array[String]) -> Array:
	var output: Array = []
	var all: PackedStringArray = PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://")])
	all.append_array(PackedStringArray(args))
	var code: int = OS.execute(OS.get_executable_path(), all, output, true)
	return [code, "\n".join(output)]


## The base a run said after [param mark], or "" when it said none.
func _base_of(output: String, mark: String) -> String:
	for line: String in output.split("\n"):
		if line.begins_with(mark):
			return line.trim_prefix(mark).strip_edges()
	return ""


## How many times a run said the live site is refused.
func _said(output: String) -> int:
	return output.count(SAID)


## Three asks, as an app's start makes several; the base said once.
func _child() -> void:
	var base: String = Deployment.api_base()
	Deployment.api_base()
	Deployment.api_base()
	print("liveguard child: %s" % base)
	quit(0)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
