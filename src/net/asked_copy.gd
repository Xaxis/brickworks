## This browser's own record of the links it copied and the links it made,
## kept only in the browser and read by the studio (Main._open_asked,
## Main._maybe_copy) and by a link's page (web/model-page.js yours): so the
## model a copy link asked for is what the studio shows from its first frame
## to the copy made, is copied once, and is the person's own version from
## then on (firstminute, 2026-11-23; loopfixA, 2026-12-12).
##
## Three marks, none of them sent anywhere:
##   - this tab's (sessionStorage "brickworks.asked"): the link whose model
##     it opened behind the sign-in screen and has not made the person's yet.
##     A reload in the middle of signing in brings that model back as the
##     tab's working model, known for it by this mark and the link it says
##     it came from (ModelStore.remixed_from), never kept as work of the
##     person's own and copied a second time.
##   - the device's copies (localStorage "brickworks.copied"): each link
##     copied here, by whom, the name the copy was saved under, when, the
##     link's own name and whether the link was listed in the gallery. The
##     same link opened again, a minute or a month later, opens that copy,
##     the one they changed, never a fresh one over it; and the link's page
##     offers it as Open your version. Before, a copy was known for 30
##     minutes: a day on, the page's yellow made a second, unchanged copy and
##     Welcome back listed it first, their changes looking lost and their
##     Share sending the original again (uxaudit11 #1).
##   - the device's links (localStorage "brickworks.shared"): each link this
##     browser's Share made or updated, and the name of the model it shared.
##     Its page tells its maker it is theirs ("Yours": Open in the studio,
##     Share it) where it told them to make a version of their own model
##     (uxaudit11 #6); the studio opens that model for the link, not a copy.
## The address itself carries the link through the site's sign-in
## (/profile?then=/app?copy=…, which web/profile.js follows only to the
## app's own address). Off the web (a probe, the desktop) all three are kept
## in memory for the run.
class_name AskedCopy
extends RefCounted

const SHOWN_KEY := "brickworks.asked"
const MADE_KEY := "brickworks.copied"
const SHARED_KEY := "brickworks.shared"
## The most links each record keeps, the newest: a few kilobytes at most.
const KEPT := 200

static var _shown: String = ""
static var _made: Dictionary = {}
static var _shared: Dictionary = {}


## This tab opened [param id]'s model behind the sign-in screen.
static func mark_shown(id: String) -> void:
	_shown = id
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{sessionStorage.setItem(%s,%s)}catch(e){}})()"
			% [JSON.stringify(SHOWN_KEY), JSON.stringify(id)], true)


## Whether this tab opened [param id]'s model and has not made it theirs.
static func shown_here(id: String) -> bool:
	if OS.has_feature("web"):
		var kept: Variant = JavaScriptBridge.eval(
			"(function(){try{return sessionStorage.getItem(%s)||''}catch(e){return ''}})()"
			% JSON.stringify(SHOWN_KEY), true)
		return not id.is_empty() and str(kept) == id
	return not id.is_empty() and _shown == id


## The name [param person]'s copy of [param id] was saved under on this
## device, or "".
static func made(id: String, person: String) -> String:
	var one: Array = _made_entry(id, person)
	return str(one[0]) if not one.is_empty() else ""


## What this device knows of [param person]'s copy of [param id]: {name (the
## copy's), of (the link's own name), listed}, or {} for none.
static func copy_of(id: String, person: String) -> Dictionary:
	var one: Array = _made_entry(id, person)
	if one.is_empty():
		return {}
	return {"name": str(one[0]), "of": str(one[2]) if one.size() > 2 else "",
		"listed": one.size() > 3 and bool(one[3])}


static func _made_entry(id: String, person: String) -> Array:
	var theirs: Variant = _read(MADE_KEY).get(person, {})
	if not theirs is Dictionary or not (theirs as Dictionary).has(id):
		return []
	var one: Variant = (theirs as Dictionary)[id]
	if not one is Array or (one as Array).size() < 2 or str((one as Array)[0]).is_empty():
		return []
	return one


## [param person]'s copy of [param id] is saved, as [param name], from the
## link named [param of] ([param listed] in the gallery, or by link only):
## this tab's mark goes, and the device's says so.
static func mark_made(id: String, person: String, name: String, of: String = "", listed: bool = false) -> void:
	_shown = ""
	var copied: Dictionary = _read(MADE_KEY)
	var theirs: Dictionary = (copied.get(person) as Dictionary).duplicate() if copied.get(person) is Dictionary else {}
	theirs.erase(id)
	theirs[id] = [name, int(Time.get_unix_time_from_system()), of, 1 if listed else 0]
	copied[person] = _newest(theirs)
	if not OS.has_feature("web"):
		_made = copied
		return
	JavaScriptBridge.eval(("(function(){try{sessionStorage.removeItem(%s);"
		+ "localStorage.setItem(%s,%s)}catch(e){}})()") % [JSON.stringify(SHOWN_KEY),
		JSON.stringify(MADE_KEY), JSON.stringify(JSON.stringify(copied))], true)


## The name of the model this browser shared at [param id] (its file's), or
## "" when it made no such link or the model had no name of its own.
static func shared(id: String) -> String:
	var one: Variant = _read(SHARED_KEY).get(id)
	return str((one as Array)[0]) if one is Array and not (one as Array).is_empty() else ""


## This browser's Share made or updated [param id], for its model [param name]
## ("" for a build never named), shared as [param said] (the link's name).
static func mark_shared(id: String, name: String, said: String = "") -> void:
	if id.is_empty():
		return
	var links: Dictionary = _read(SHARED_KEY)
	links.erase(id)
	links[id] = [name, int(Time.get_unix_time_from_system()), said if not said.is_empty() else name]
	links = _newest(links)
	if not OS.has_feature("web"):
		_shared = links
		return
	JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,%s)}catch(e){}})()"
		% [JSON.stringify(SHARED_KEY), JSON.stringify(JSON.stringify(links))], true)


## The links this browser's Share made, newest first, at most [param most]:
## {id, name (its model's here), said (the link's name), at (unix s)}.
## Welcome back lists them signed out, with their views and remixes
## (StudioStart), where it said only that Brickworks could not be reached.
static func links_made(most: int = KEPT) -> Array:
	var out: Array = []
	var links: Dictionary = _read(SHARED_KEY)
	for id: Variant in links:
		var one: Variant = links[id]
		if not one is Array or (one as Array).size() < 2 or not SharedModels.is_id(str(id)):
			continue
		var name: String = str((one as Array)[0])
		var said: String = str((one as Array)[2]) if (one as Array).size() > 2 else ""
		out.append({"id": str(id), "name": name, "said": said if not said.is_empty() else name,
			"at": int((one as Array)[1]) if (one as Array)[1] is float or (one as Array)[1] is int else 0})
	return _newest_first(out, most)


## The links this browser made a version of, by anybody here, newest first,
## each once, at most [param most]: {id, name (the copy's), of (the link's own
## name), at (unix s)}.
static func links_copied(most: int = KEPT) -> Array:
	var by_id: Dictionary = {}
	var copied: Dictionary = _read(MADE_KEY)
	for person: Variant in copied:
		if not copied[person] is Dictionary:
			continue
		var theirs: Dictionary = copied[person]
		for id: Variant in theirs:
			var one: Variant = theirs[id]
			if not one is Array or (one as Array).size() < 2 or str((one as Array)[0]).is_empty() \
					or not SharedModels.is_id(str(id)):
				continue
			var at: int = int((one as Array)[1]) if (one as Array)[1] is float or (one as Array)[1] is int else 0
			if by_id.has(id) and int((by_id[id] as Dictionary)["at"]) >= at:
				continue
			by_id[id] = {"id": str(id), "name": str((one as Array)[0]),
				"of": str((one as Array)[2]) if (one as Array).size() > 2 else "", "at": at}
	return _newest_first(by_id.values(), most)


## [param listed] newest first, at most [param most]: by when, and within one
## second by the order written (each is put last as it is written).
static func _newest_first(listed: Array, most: int) -> Array:
	for n: int in listed.size():
		(listed[n] as Dictionary)["n"] = n
	listed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["at"]) > int(b["at"]) or (int(a["at"]) == int(b["at"]) and int(a["n"]) > int(b["n"])))
	for one: Dictionary in listed:
		one.erase("n")
	return listed.slice(0, most)


## [param kept]'s newest KEPT entries (each is put last as it is written).
static func _newest(kept: Dictionary) -> Dictionary:
	while kept.size() > KEPT:
		kept.erase(kept.keys()[0])
	return kept


static func _read(key: String) -> Dictionary:
	if not OS.has_feature("web"):
		return (_made if key == MADE_KEY else _shared).duplicate(true)
	var text: Variant = JavaScriptBridge.eval(
		"(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()"
		% JSON.stringify(key), true)
	var json := JSON.new()
	if text == null or str(text).is_empty() or json.parse(str(text)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## Forgotten, for a probe that walks the way in more than once in a run.
static func forget() -> void:
	_shown = ""
	_made = {}
	_shared = {}
