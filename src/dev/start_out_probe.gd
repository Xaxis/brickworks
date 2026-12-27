## Welcome back for somebody signed out, a saved model's name as its file
## holds it, and the storage warning's one line (loopfixC, uxaudit11 #2, #10
## and the file-name comma).
##
##   godot --headless --path . --script src/dev/start_out_probe.gd
##
## No network: OutShared answers as api/people.js ?op=studio_start answers
## with no session (api/_notifications.js studioStart): the week's quick build
## and the counts of the links asked for. Signed out, the screen was never
## asked and said "Brickworks could not be reached just now" twice, with
## Retry, on every signed-out return.
##
## (a) Signed out with this browser's links (AskedCopy: two its Share made,
##     one taken down since, and one it made a version of): asked once, for
##     all of them; no failure and no Retry; the week's quick build; What came
##     back's rows, the links it made first, each with its views and remixes,
##     the one taken down left out.
## (b) Its counts not read (links_read false): the rows all the same, with no
##     counts; nothing failed.
## (c) No link in this browser: one quiet line, nothing failed; with no week's
##     build either, Continue leads and the week's box is not shown (returnnext).
## (d) The server away while signed out: said so, with Retry (a real failure
##     is still said).
## (g) Signed in while the signed-out ask is on its way (run after (d)): their
##     links (Shared by you) asked at once, and the signed-out answer set
##     aside for one asked as them.
## (e) A model saved as "My first house, my version" is listed by that name,
##     its comma kept (list_saved, recent_saved, describe, Continue); a file
##     whose title is some other file's keeps its own name.
## (f) The storage warning in one short line (StorageKeep.short_warning):
##     signed out, an account that keeps none, and nothing at risk.
## (h) The week's quick build in the person's language (personfixB, uxaudit12
##     #4): its German words given, Welcome back draws them in German; French
##     with none given, as it was set; the copy's notice and Share's entry
##     line the same, only real languages' words read.
## (i) The first house the guide saved here and not in the village
##     (uxaudit14 #2): What came back leads with "Your house is not in the
##     village yet" and Put it in, which asks for that house opened and put
##     in; once it is in, not offered.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const MADE := "Pr0beMade1"
const MADE_GONE := "Pr0beGone1"
const MADE_TOO := "Pr0beMade2"
const COPIED := "Pr0beCopy1"
const COPY_NAME := "My first house, my version"

var _failures: int = 0


class OutShared extends SharedModels:
	var answer: Dictionary = {}
	var code: int = 200
	var asked: int = 0
	var asked_token: String = ""
	var asked_links: PackedStringArray = PackedStringArray()

	## Held until let go, as an answer on a slow line.
	signal let_go
	var holding: bool = false
	var mine_asked: int = 0

	func studio_start(token: String, _lang: String = "en", links: PackedStringArray = PackedStringArray()) -> Dictionary:
		asked += 1
		asked_token = token
		asked_links = links
		await (Engine.get_main_loop() as SceneTree).process_frame
		while holding:
			await let_go
		return {"code": code, "body": answer.duplicate(true) if code == 200 else null}

	func mine(_token: String) -> Dictionary:
		mine_asked += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"shared": []}}

	func gallery(_words: String, _token: String = "") -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"code": 200, "body": {"models": [], "more": false}}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


## Every line of words drawn under [param node].
static func _words(node: Node) -> Array[String]:
	var out: Array[String] = []
	for child: Node in node.find_children("*", "Label", true, false):
		if (child as Label).is_visible_in_tree() and not (child as Label).text.is_empty():
			out.append((child as Label).text)
	return out


static func _retries(node: Node) -> int:
	return node.find_children("*", "Button", true, false).filter(func(button: Node) -> bool:
		return (button as Button).text == "Retry" and (button as Button).is_visible_in_tree()).size()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	AskedCopy.forget()
	var shared := OutShared.new()
	root.add_child(shared)
	var start := StudioStart.new()
	start.shared = shared
	start.size = Vector2(1280, 800)
	root.add_child(start)
	await _frames(2)
	var week := {"id": 7, "title": "A tiny workshop", "brief": "Build a workshop in under 40 parts.",
		"ends_on": "2026-12-19", "entries": 3, "start": "/app?copy=Pr0beTempl", "page": "/challenge/7"}

	print("\n(a) signed out, with this browser's links")
	AskedCopy.mark_shared(MADE_GONE, "Old shed", "Old shed")
	AskedCopy.mark_shared(MADE_TOO, "Garden wall", "Garden wall")
	AskedCopy.mark_made(COPIED, "here", COPY_NAME, "My first house", false)
	AskedCopy.mark_shared(MADE, COPY_NAME, COPY_NAME)
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": week, "links_read": true,
		"links": [{"id": MADE, "name": COPY_NAME, "parts": 9, "views": 2, "remixes": 1, "builds": 0},
			{"id": MADE_TOO, "name": "Garden wall", "parts": 12, "views": 0, "remixes": 0, "builds": 0},
			{"id": COPIED, "name": "My first house", "parts": 8, "views": 1, "remixes": 3, "builds": 0}]}
	start.open([])
	await _frames(20)
	var words: Array[String] = _words(start)
	var asked: PackedStringArray = shared.asked_links
	_check(shared.asked == 1 and shared.asked_token.is_empty(), "asked once, with no session (%d asks)" % shared.asked)
	_check(asked.has(MADE) and asked.has(MADE_TOO) and asked.has(MADE_GONE) and asked.has(COPIED),
		"...for this browser's links, made and copied (%s)" % ",".join(asked))
	_check(str(start.asked) == "out", "answered as signed out (asked: %s)" % start.asked)
	_check(not words.any(func(w: String) -> bool: return w.contains("could not be reached")) and _retries(start) == 0,
		"no failure said and no Retry (%d Retry)" % _retries(start))
	var named: Dictionary = start.controls_by_name()
	_check(named.has("start_prompt") and words.has("A tiny workshop"),
		"the week's quick build, with its Start (%s)" % ("start_prompt" if named.has("start_prompt") else "none"))
	var rows: Array = start.links
	print("    rows: %s" % JSON.stringify(rows))
	_check(rows.size() == 3, "What came back lists three links, the one taken down left out (%d)" % rows.size())
	if rows.size() == 3:
		_check(str(rows[0]["id"]) == MADE and str(rows[0]["how"]) == "made"
			and str(rows[1]["id"]) == MADE_TOO and str(rows[2]["id"]) == COPIED and str(rows[2]["how"]) == "copied",
			"...the links it made first, newest first, then the one it made a version of")
	_check(named.has("start_link_0") and named.has("start_link_2") and not named.has("start_link_3"),
		"...each a row of its own, named for a check")
	var row0: Array[String] = _words(named["start_link_0"] as Node) if named.has("start_link_0") else []
	var row1: Array[String] = _words(named["start_link_1"] as Node) if named.has("start_link_1") else []
	var row2: Array[String] = _words(named["start_link_2"] as Node) if named.has("start_link_2") else []
	print("    %s | %s | %s" % [" / ".join(row0), " / ".join(row1), " / ".join(row2)])
	# A browser's words on the web, a computer's on the desktop, where this runs.
	var here: String = "Shared from this browser" if OS.has_feature("web") else "Shared from this computer"
	_check(row0.has(COPY_NAME) and row0.has(here + " · 2 views · 1 remix"),
		"the link it shared: its name, its views and its remixes")
	_check(row1.has(here + " · No views yet"), "...one nobody has opened yet says so")
	_check(row2.has("My first house") and row2.has("You made your version of it · 1 view · 3 remixes"),
		"the link it made a version of: the link's own name, its counts")

	print("\n(b) the counts not read")
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": week, "links_read": false, "links": []}
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	named = start.controls_by_name()
	words = _words(start)
	_check(str(start.asked) == "out" and (start.links as Array).size() == 4 and named.has("start_link_3"),
		"every link of this browser's listed (%d)" % (start.links as Array).size())
	_check((start.links as Array).all(func(one: Dictionary) -> bool: return not bool(one["counted"])),
		"...with no counts, none being read")
	_check(not words.any(func(w: String) -> bool: return w.contains("could not be reached")) and _retries(start) == 0,
		"...and nothing said to have failed")

	print("\n(c) no link in this browser")
	AskedCopy.forget()
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": null, "links_read": true, "links": []}
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	words = _words(start)
	_check(words.has(StudioStart.OUT_NONE) and (start.links as Array).is_empty(), "one quiet line: %s" % StudioStart.OUT_NONE)
	# No week's build: Continue leads, and the week's box is not shown at all
	# (returnnext: one next thing, never a menu), rather than said empty.
	var week_box: Control = start.get("_prompt_box")
	_check(str(start.get("lead_is")) == "continue" and not week_box.is_visible_in_tree()
		and not words.has("No quick build this week: the month's challenge is on its page."),
		"no week's build this week: Continue leads and the week's box is not shown (lead %s)" % start.get("lead_is"))
	_check(_retries(start) == 0 and not words.any(func(w: String) -> bool: return w.contains("could not be reached")),
		"...and nothing failed")

	print("\n(d) the server away, signed out")
	shared.code = 0
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	words = _words(start)
	_check(str(start.asked) == "away" and words.has("Brickworks could not be reached just now.") and _retries(start) >= 1,
		"a real failure is said, with Retry (asked: %s, %d Retry)" % [start.asked, _retries(start)])
	shared.code = 200

	print("\n(g) signed in while the signed-out ask is on its way")
	var account := Account.new()
	start.account = account
	shared.holding = true
	shared.asked = 0
	start.set("answer", {})
	start.call("_ask")
	await _frames(4)
	account.email = "delivered+startout@resend.dev"
	account._access = "probe.out.token"
	account._expires_at = Time.get_unix_time_from_system() + 3600.0
	account.state = Account.State.SIGNED_IN
	start.signed_in()
	await _frames(4)
	_check(shared.mine_asked == 1, "their links (Shared by you) asked at once (%d asks)" % shared.mine_asked)
	shared.answer = {"ready": true, "came": [], "prompt": week}
	shared.holding = false
	shared.let_go.emit()
	await _frames(20)
	_check(str(start.asked) == "ok" and shared.asked == 2 and shared.asked_token == "probe.out.token",
		"the signed-out answer set aside, asked again as them (asked: %s, %d asks)" % [start.asked, shared.asked])
	start.account = null
	account.free()
	start.set("answer", {})
	start.set("asked", "")

	print("\n(e) a saved model's name as its file holds it")
	var store := ModelStore.new()
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	# As the app saves a model whose name is not its file's: the TITLE line.
	var text: String = "0 Untitled\n%s%s\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" % [ModelStore.TITLE_META, COPY_NAME]
	var path: String = ModelStore.saved_path(COPY_NAME)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var other: String = ModelStore.SAVE_DIR + "Castle.ldr"
	file = FileAccess.open(other, FileAccess.WRITE)
	file.store_string("0 FILE main.ldr\n0 Harbour Tug\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
	file.close()
	# Its comma in the file's name too since keepA (5a584d09f, 12-18): a name
	# keeps ' ’ & , ! ( ), and Save dropped them from the file before.
	_check(path.get_file() == "My first house, my version.ldr", "saved under the file name %s" % path.get_file())
	var names: Array = store.list_saved().map(func(e: ModelStore.Entry) -> String: return e.name)
	_check(names.has(COPY_NAME), "File › Open lists it with its comma (%s)" % ", ".join(names))
	_check(names.has("Castle"), "...a file whose title is another file's keeps its own name")
	var recent: Array = store.recent_saved(8).map(func(e: ModelStore.Entry) -> String: return e.describe())
	_check(recent.any(func(said: String) -> bool: return said.begins_with(COPY_NAME + " — ")),
		"Open recent says it so (%s)" % " | ".join(recent))
	start.set_models(store.list_saved())
	await _frames(4)
	var continued: Array = start.models.map(func(one: Dictionary) -> String: return str(one["name"]))
	_check(continued.has(COPY_NAME), "Welcome back's Continue names it so (%s)" % ", ".join(continued))
	_check(ModelStore.saved_path(COPY_NAME) == path, "...and its name still reaches its file")

	print("\n(f) the storage warning in one short line")
	StorageKeep.pretend({"answered": true, "kept": false})
	var out: String = StorageKeep.short_warning()
	_check(out == "Kept in this browser only: download a copy, or sign in", "signed out: %s" % out)
	StorageKeep.pretend({"answered": true, "kept": false, "account": "none"})
	_check(StorageKeep.short_warning() == "Kept in this browser only: download a copy",
		"an account that keeps none: %s" % StorageKeep.short_warning())
	StorageKeep.pretend({"answered": true, "kept": true})
	_check(StorageKeep.short_warning().is_empty(), "nothing at risk: nothing said")
	StorageKeep.pretend({})

	print("\n(h) the week's quick build in the person's language")
	# As api/_prompts.js promptNow names it since personfixB: its words in the
	# languages the console gave (uxaudit12 #4: German Welcome back said
	# "Tiny workshop" while its page said "Werkstatt").
	var worded: Dictionary = week.duplicate()
	worded["words"] = {"de": {"title": "Eine kleine Werkstatt", "brief": "Baue eine Werkstatt aus unter 40 Teilen."},
		"xx": {"title": "Not a language"}, "fr": {"title": 3}}
	AskedCopy.forget()
	Language.apply("de")
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": worded, "links_read": true, "links": []}
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	words = _words(start)
	_check(words.has("Eine kleine Werkstatt") and words.has("Baue eine Werkstatt aus unter 40 Teilen.")
		and not words.has("A tiny workshop") and str(start.page_state().get("prompt", "")) == "Eine kleine Werkstatt",
		"German: the week's title and brief in German (%s)" % " / ".join(words.filter(func(w: String) -> bool:
			return w.contains("Werkstatt") or w.contains("workshop"))))
	Language.apply("fr")
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	_check(_words(start).has("A tiny workshop"), "French with no French words given: the title as it was set")
	# The copy's notice, Share's box and the challenge's line read it the same way.
	Language.apply("de")
	var copy_of: Dictionary = SharedModels.prompt_in({"code": 200, "body": {"prompt": worded.merged(
		{"template": "Pr0beTempl", "starts_on": "2026-12-13"})}}, "Pr0beTempl")
	var line: String = SharedModels.prompt_line(copy_of)
	_check((copy_of.get("words", {}) as Dictionary).keys() == ["de"] and line.contains("Eine kleine Werkstatt")
		and line.contains("Baue eine Werkstatt") and not line.contains("A tiny workshop"),
		"the copy's notice in German, only real languages' words kept: %s" % line)
	_check(SharePanel.entry_words({"entered": true, "title": "A tiny workshop", "words": worded["words"]})
		.contains("Eine kleine Werkstatt"), "Share's entry line names it in German")
	Language.apply("en")
	_check(SharedModels.prompt_line(copy_of).contains("A tiny workshop"), "...and in English as it was set")

	print("\n(i) a first house saved here and not in the village")
	# uxaudit14 #2: a stranger who pressed Share it on the end card first lost
	# the village, and nothing brought it back. The guide's Save keeps the
	# house's path (FirstBuild._save_it), its plot 0 till it is in.
	AskedCopy.forget()
	ShellPrefs.put("first_house", path)
	ShellPrefs.put("first_house_village", 0)
	var wanted: Array[String] = []
	start.village_wanted = func(asked_for: String) -> void: wanted.append(asked_for)
	shared.answer = {"ready": false, "signed_in": false, "came": [], "prompt": null, "links_read": true, "links": []}
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	named = start.controls_by_name()
	words = _words(start)
	var offer: Button = named.get("start_village_offer") as Button
	_check(offer != null and bool(start.page_state().get("village_offer", false))
		and words.has("Your house is not in the village yet") and words.has("“%s” · Put it in" % path.get_file().get_basename())
		and (offer.get_parent().get_child(0) == offer),
		"signed out, What came back leads with \"Your house is not in the village yet\", Put it in (%s)"
		% " / ".join(words.filter(func(w: String) -> bool: return w.contains("village") or w.contains("Put it in"))))
	if offer != null:
		offer.pressed.emit()
		await _frames(4)
	_check(wanted == [path] and str(start.chosen.get("what", "")) == "village" and not start.visible,
		"...pressed: the house asked opened and put in (%s), the screen put away" % [wanted])
	ShellPrefs.put("first_house_village", 3)
	start.open([])
	start.set("answer", {})
	start.call("_ask")
	await _frames(20)
	_check(not start.controls_by_name().has("start_village_offer") and not bool(start.page_state().get("village_offer", true)),
		"...once it is in (plot 3), not offered")
	ShellPrefs.put("first_house", "")
	ShellPrefs.put("first_house_village", 0)

	start.queue_free()
	shared.queue_free()
	AskedCopy.forget()
	await _frames(2)
	print("\n%s" % ("ALL PASS" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
