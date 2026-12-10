## A Build together link's way in for somebody signed out (invitepage,
## 2026-12-09): the link read in both its shapes, the door's words, and the
## sign-in screen asked for them and put back.
##
##   godot --headless --path . --script src/dev/invitedoor_probe.gd
##
## The link Start a session gives is its own page's now, /together/<s>, and
## the studio's /app?together=<s> still works; the desktop's paste-a-link
## field reads both (TogetherLink.secret_in), and nothing else is a link.
## Signed out, the studio's way in says whose build of what they are
## joining (TogetherLink.door_words): with the inviter's shown name and the
## build's title, either one alone, or neither; in German too, a name and
## title in their places. The sign-in screen asked for it (SignInGate.ask_for)
## is up with those words as its title, the line under it, the form and Not
## now; signing in lets the visitor in (let_in), and put back with "" it is
## the plain way in again, "Sign in to start building", no line under it.
extends SceneTree

const SECRET := "wv5o99Qwfl4hqfTR8LtPSRVz36un66No"

var _failures: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	print("the link, in both its shapes")
	for said: String in ["https://brickworks.diy/together/" + SECRET, "https://brickworks.diy/together/" + SECRET + "/",
			"https://brickworks.diy/de/together/" + SECRET, "https://brickworks.diy/app?together=" + SECRET,
			"https://brickworks.diy/app?together=" + SECRET + "&lang=de", "  " + SECRET + " "]:
		_check("\"%s\" is the session's link" % said.strip_edges(), TogetherLink.secret_in(said) == SECRET)
	for said: String in ["https://brickworks.diy/together/short", "https://brickworks.diy/live/abcdefghijkl",
			"https://brickworks.diy/m/DesignAbc1", ""]:
		_check("\"%s\" is no link" % said, TogetherLink.secret_in(said).is_empty())

	print("the door's words")
	_check("name and title", TogetherLink.door_words("Ann", "Kingfisher Lock")
		== "Sign in to join Ann’s build of “Kingfisher Lock”")
	_check("a name alone", TogetherLink.door_words("Ann", "") == "Sign in to join Ann’s build")
	_check("a title alone (an inviter not shown)", TogetherLink.door_words("", "Kingfisher Lock")
		== "Sign in to join the build of “Kingfisher Lock”")
	_check("neither", TogetherLink.door_words("", "") == "Sign in to join the build")
	_check("what joining does, under it", TogetherLink.door_reason().contains("as soon as you are in"))
	var was: String = TranslationServer.get_locale()
	for code: String in ["de", "fr", "es"]:
		var po: Translation = load("res://locale/%s.po" % code)
		if po != null:
			TranslationServer.add_translation(po)
	TranslationServer.set_locale("de")
	var german: String = TogetherLink.door_words("Ann", "Kingfisher Lock")
	_check("in German, the name and the title in their places: \"%s\"" % german,
		german.begins_with("Melde dich an") and german.contains("Ann") and german.contains("Kingfisher Lock"))
	TranslationServer.set_locale(was)

	print("the sign-in screen asked for it")
	var account := Account.new()
	account.keeps = false
	root.add_child(account)
	await process_frame
	account.state = Account.State.SIGNED_OUT
	var gate := SignInGate.new()
	gate.setup(account)
	root.add_child(gate)
	await process_frame
	_check("signed out, the way in is up: \"%s\"" % gate.said()["title"],
		gate.visible and gate.said()["title"] == "Sign in to start building")
	var let_in: Array = [0]
	gate.let_in.connect(func() -> void: let_in[0] += 1)
	var words: String = TogetherLink.door_words("Ann", "Kingfisher Lock")
	gate.ask_for(words, TogetherLink.door_reason())
	await process_frame
	var named: Dictionary = gate.controls_by_name()
	_check("asked: its title is the link's words, the line under it says what joining does",
		gate.visible and gate.said()["title"] == words and str(gate.said()["line"]).contains("as soon as you are in"))
	_check("...with the form and Not now", named.has("signin_email") and named.has("signin_not_now"))
	account.state = Account.State.SIGNED_IN
	account.changed.emit()
	await process_frame
	await process_frame
	_check("signed in: let in, the screen down", let_in[0] == 1 and not gate.visible)
	account.state = Account.State.SIGNED_OUT
	account.changed.emit()
	gate.ask_for("")
	await process_frame
	_check("put back: the plain way in, no line under it: \"%s\"" % gate.said()["title"],
		gate.visible and gate.said()["title"] == "Sign in to start building" and str(gate.said()["line"]).is_empty()
		and not gate.controls_by_name().has("signin_not_now"))

	print("")
	print("invitedoor: %s" % ("all checks passed" if _failures == 0 else "%d check(s) FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
