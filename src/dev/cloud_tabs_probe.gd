## Several tabs of one browser keeping a signed-in person's models with the
## account, each tab with a user:// of its own, as on the web (shell.html:
## every tab holds its own copy, stores only the files it changed, deletes
## only a file it knew and nobody changed since, and gets another tab's stored
## files later, when the page copies them in, batch by batch). The cases are
## clientreview's (2026-12-17), the independent review of cloudclient's one
## record a model, which found F1-F3 and L1 with them where
## cloud_records_probe, its tabs sharing one user://, could not; the stand-in
## account is the records probe's, as the live lineage server answers.
##
##   godot --headless --path . --script src/dev/cloud_tabs_probe.gd
##   CLOUD_TABS_CLIENT=old ... the table before: every tab v0.20.5's
##     (src/dev/fixtures/cloud_models_v0205.gd.txt); W9-W11, which read this
##     build's records, left out
##   CLIENTREVIEW_CASES=w5,w6 ... some cases only
##
## The ...old cases (W5old-W20old, X1old-X4bold) run the case with every tab
## v0.20.5's, as the review ran them. The X cases are clientreview2's (round
## 2), with X2c beside them: R3's accepted residual, which comes back once
## with nothing lost.
extends SceneTree


class Server extends RefCounted:
	var rows: Dictionary = {}
	var ends: Dictionary = {}
	var saves: Dictionary = {}
	var lineage: bool = true
	var away: bool = false
	var lose_next: String = ""
	var stale: Dictionary = {}
	var unread: bool = false
	var posts: int = 0
	var deletes: int = 0
	## Most models a plan keeps (Free 25); 0 for any number.
	var most: int = 0
	var while_deleting: Callable = Callable()
	var while_posting: Callable = Callable()
	var while_getting: Callable = Callable()
	var _tick: int = 0

	func answer(method: String, route: String, body: String = "") -> Dictionary:
		if away:
			return {"code": 0, "body": null}
		if method == "GET" and route == "/api/models":
			if not stale.is_empty():
				var was: Dictionary = stale
				stale = {}
				return {"code": 200, "body": was}
			return {"code": 200, "body": list()}
		if method == "GET":
			var name: String = route.get_slice("name=", 1).uri_decode()
			if not rows.has(name):
				return {"code": 404, "body": {"error": "no such model"}}
			var zipped: PackedByteArray = str(rows[name]["text"]).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
			var got: Dictionary = {"code": 200, "body": {"name": name, "version": rows[name]["version"], "parts": 0,
				"sum": rows[name]["sum"], "model": Marshalls.raw_to_base64(zipped)}}
			if while_getting.is_valid():
				var then: Callable = while_getting
				while_getting = Callable()
				await then.call()
			return got
		if method == "DELETE":
			deletes += 1
			var name: String = route.get_slice("name=", 1).get_slice("&", 0).uri_decode()
			var answer: Dictionary = delete(name, int(route.get_slice("version=", 1)))
			if while_deleting.is_valid():
				var then: Callable = while_deleting
				while_deleting = Callable()
				await then.call()
			return {"code": 200, "body": answer}
		var sent: Dictionary = JSON.parse_string(body)
		var text: String = Marshalls.base64_to_raw(str(sent["model"])).decompress_dynamic(
			1 << 24, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		posts += 1
		if most > 0 and not rows.has(str(sent["name"])) and rows.size() >= most:
			return {"code": 413, "body": {"full": "plan", "pro": "/plans", "error": "Free keeps %d models." % most}}
		var kept: Dictionary = save(str(sent["name"]), int(sent.get("base", 0)), text)
		if while_posting.is_valid():
			var then: Callable = while_posting
			while_posting = Callable()
			await then.call()
		if lose_next == str(sent["name"]):
			lose_next = ""
			return {"code": 0, "body": null}
		return {"code": 200, "body": kept}

	func list() -> Dictionary:
		var names: Array = rows.keys()
		names.sort_custom(func(a: String, b: String) -> bool: return int(rows[a]["at"]) > int(rows[b]["at"]))
		var models: Array = []
		for name: String in names:
			var one: Dictionary = {"name": name, "version": rows[name]["version"], "sum": rows[name]["sum"],
				"parts": 0, "saved_at": ""}
			if lineage:
				one["base"] = null
				for kept: Dictionary in saves.get(name, []):
					if int(kept["version"]) == int(rows[name]["version"]):
						one["base"] = kept["base"]
			models.append(one)
		var out: Dictionary = {"models": models, "kept": {"models": rows.size(), "bytes": 0,
			"most_models": 500, "most_bytes": 64 * 1024 * 1024}}
		if lineage and unread:
			out["ended"] = null
			out["ended_why"] = "What the account deleted could not be read just now."
		elif lineage:
			var ended: Array = []
			for name: String in ends:
				ended.append({"name": name, "version": ends[name], "at": ""})
			out["ended"] = ended
		return out

	func save(name: String, base: int, text: String) -> Dictionary:
		var sum: String = text.sha256_text()
		_tick += 1
		var had: bool = rows.has(name)
		if had and str(rows[name]["sum"]) == sum:
			return {"name": name, "version": rows[name]["version"], "same": true}
		if had and lineage:
			var best: int = 0
			for kept: Dictionary in saves.get(name, []):
				if str(kept["sum"]) == sum and int(kept["base"]) == base and int(kept["version"]) > int(ends.get(name, 0)):
					best = maxi(best, int(kept["version"]))
			if best > 0:
				return {"name": name, "version": best, "same": true}
		if had and int(rows[name]["version"]) == base:
			var next: int = int(rows[name]["version"]) + 1
			rows[name] = {"version": next, "sum": sum, "text": text, "at": _tick}
			_kept(name, next, base, sum)
			return {"name": name, "version": next}
		var free: String = name
		if had:
			var best: String = ""
			for other: String in rows:
				if str(rows[other]["sum"]) == sum and other.begins_with(name + " ") \
						and (best.is_empty() or int(rows[other]["at"]) > int(rows[best]["at"])):
					best = other
			if not best.is_empty():
				return {"name": best, "version": rows[best]["version"], "same": true, "conflict": best}
			var n: int = 2
			while true:
				var tail: String = " %d" % n
				free = name.left(60 - tail.length()) + tail
				if not rows.has(free):
					break
				n += 1
		var version: int = int(ends.get(free, 0)) + 1 if lineage else 1
		rows[free] = {"version": version, "sum": sum, "text": text, "at": _tick}
		_kept(free, version, 0 if had else base, sum)
		var out: Dictionary = {"name": free, "version": version, "inserted": true}
		if had:
			out["conflict"] = free
		return out

	func _kept(name: String, version: int, base: int, sum: String) -> void:
		if not lineage:
			return
		var list: Array = saves.get(name, [])
		list.append({"version": version, "base": base, "sum": sum})
		while list.size() > 50:
			list.pop_front()
		saves[name] = list

	func delete(name: String, version: int) -> Dictionary:
		if not rows.has(name):
			return {"name": name, "gone": true}
		if int(rows[name]["version"]) != version:
			return {"name": name, "kept": rows[name]["version"]}
		rows.erase(name)
		if lineage:
			ends[name] = maxi(int(ends.get(name, 0)), version)
		return {"name": name, "deleted": true}


class Tab extends CloudModels:
	var server: Server

	func _ask(method: String, route: String, body: String = "") -> Dictionary:
		return await server.answer(method, route, body)


## One tab's own user:// (the engine's copy in memory): every file under
## ROOTS by path, the stored version each is, and what other tabs stored
## that the page has not copied in yet.
class View extends RefCounted:
	var node: Node
	var label: String = ""
	var old: bool = false
	var mem: Dictionary = {}
	var seen: Dictionary = {}
	var inbox: Array = []


const ACCOUNT := "clientreview-probe"
const OTHER := "clientreview-other"
const OLD_SOURCE := "res://src/dev/fixtures/cloud_models_v0205.gd.txt"
const ROOTS := ["user://models/", "user://cloud/"]

var _failures: int = 0
var _server: Server
var _account: Account
## The browser's IndexedDB: path -> [text, version].
var _store: Dictionary = {}
var _clock: int = 0
var _views: Array = []
var _active: View = null
var _said: Array = []
var _renamed: Array = []
var _deleted_told: Array = []
var _house: String = ""
var _kart: String = ""
## Tab A is v0.20.5's too (the cases' "old" runs).
var _first_old: bool = false
## Every tab v0.20.5's: the table before (CLOUD_TABS_CLIENT=old).
var _before: bool = OS.get_environment("CLOUD_TABS_CLIENT") == "old"


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_house = FileAccess.get_file_as_string("res://models/house.ldr")
	_kart = FileAccess.get_file_as_string("res://models/kart.ldr")
	_account = Account.new()
	_account.user_id = ACCOUNT
	var only: String = OS.get_environment("CLIENTREVIEW_CASES")
	if _before:
		print("THE TABLE BEFORE: every tab v0.20.5's client")
	for case: String in ["w1", "w2", "w3", "w4", "w5", "w5old", "w6", "w7", "w8", "w9", "w10", "w11", "w12", "w13",
			"w14", "w15", "w16", "w17", "w18", "w19", "w20", "w21", "w6old", "w7old", "w13old", "w20old",
			"x1", "x2", "x2b", "x2c", "x4a", "x4b", "x7", "x9", "x1old", "x2old", "x2bold", "x4aold", "x4bold",
			"x10", "x11", "x12", "x13"]:
		# The ...old runs are the table before: CLOUD_TABS_CLIENT=old runs every
		# case so (and leaves out W9-W11, which read this build's records).
		if case.ends_with("old") or (_before and case in ["w9", "w10", "w11"]):
			continue
		if only.is_empty() or case in only.split(","):
			_fresh()
			# The same case with tab A of v0.20.5 too: the table before.
			_first_old = case.ends_with("old") and case != "w5old"
			if _first_old:
				print("\n(%s: tab A of v0.20.5 too, the table before)" % case.to_upper())
			await call("_case_" + (case.trim_suffix("old") if _first_old else case))
			_first_old = false
	print("\nclientreview probe: %s" % ("all good" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## A new browser, a new account stand-in, nothing kept anywhere.
func _fresh() -> void:
	for v: View in _views:
		if v.node != null:
			v.node.free()
	_views.clear()
	_active = null
	_store = {}
	_wipe()
	_server = Server.new()
	_account.user_id = ACCOUNT
	_said.clear()
	_renamed.clear()
	_deleted_told.clear()


# -- One browser, several tabs ------------------------------------------------


func _tab() -> Tab:
	var tab := Tab.new()
	tab.account = _account
	tab.server = _server
	tab.said.connect(func(words: String) -> void: _said.append(words))
	tab.kept_as.connect(func(from: String, to: String) -> void: _renamed.append([from, to]))
	tab.renamed_elsewhere.connect(func(from: String, to: String, _sha: String) -> void: _renamed.append([from, to]))
	tab.deleted_elsewhere.connect(func(name: String) -> void: _deleted_told.append(name))
	return tab


func _old_tab() -> Node:
	var source: String = FileAccess.get_file_as_string(OLD_SOURCE)
	source = source.replace("class_name CloudModels\n", "")
	source = source.replace("func _ask(method: String, route: String, body: String = \"\") -> Dictionary:",
		"var server: Object\n\n\nfunc _ask(method: String, route: String, body: String = \"\") -> Dictionary:\n"
		+ "\treturn await server.answer(method, route, body)\n\n\nfunc _ask_before(method: String, route: String, "
		+ "body: String = \"\") -> Dictionary:")
	var script := GDScript.new()
	script.source_code = source
	if script.reload() != OK:
		_check("v0.20.5's cloud_models.gd loads", false)
		return null
	var old: Node = script.new()
	old.set("account", _account)
	old.set("server", _server)
	old.connect("kept_as", func(from: String, to: String) -> void: _renamed.append([from, to]))
	return old


## A tab opened now: its copy is what the browser has stored.
func _open(label: String, old: bool = false) -> View:
	var v := View.new()
	v.label = label
	old = old or _before
	v.old = old
	for path: String in _store:
		v.mem[path] = _store[path][0]
		v.seen[path] = _store[path][1]
	v.node = _old_tab() if old else _tab()
	_views.append(v)
	return v


## The tab closes, or crashes: what it had not stored is gone with it
## ([param stored] false), else stored first.
func _close(v: View, stored: bool = true) -> void:
	if _active == v:
		if stored:
			_commit(v)
		_active = null
	_views.erase(v)
	v.node.free()
	v.node = null


func _enter(v: View) -> void:
	if _active == v:
		return
	if _active != null:
		_commit(_active)
	_load(v.mem)
	_active = v
	# Its files written again just now: a copy the page put in has a time
	# of its own, so no sum kept by time and size is the file's (v0.20.5
	# trusts any same-size file of the same second).
	(v.node.get("_sums") as Dictionary).clear()


## What the tab changed since it last stored, stored as shell.html does.
func _commit(v: View) -> void:
	var now: Dictionary = _files()
	for path: String in now:
		if not v.mem.has(path) or str(v.mem[path]) != str(now[path]):
			_clock += 1
			_store[path] = [now[path], _clock]
			v.seen[path] = _clock
			_tell(v, path)
	for path: String in v.mem:
		if not now.has(path):
			if v.seen.has(path) and _store.has(path) and int(_store[path][1]) == int(v.seen[path]):
				_store.erase(path)
				_tell(v, path)
			v.seen.erase(path)
	v.mem = now


func _tell(from: View, path: String) -> void:
	for other: View in _views:
		if other != from and not other.inbox.has(path):
			other.inbox.append(path)


## The page copies in what other tabs stored (and removes what they deleted).
func _deliver(v: View) -> void:
	if _active == v:
		_commit(v)
	for path: String in v.inbox:
		if _store.has(path):
			v.mem[path] = _store[path][0]
			v.seen[path] = _store[path][1]
		else:
			v.mem.erase(path)
	v.inbox.clear()
	if _active == v:
		_load(v.mem)


## [param act] run in the tab [param v], its own files in place.
func _in(v: View, act: Callable) -> void:
	var was: View = _active
	_enter(v)
	await act.call()
	_commit(v)
	if was != null and was != v and _views.has(was):
		_enter(was)


func _look(v: View) -> void:
	await _in(v, func() -> void: await v.node.call("_sync_once"))


func _save(v: View, name: String, text: String, look: bool = true) -> void:
	await _in(v, func() -> void:
		_write_file(_path(name), text)
		if v.old:
			v.node.get("_sums").erase(_path(name))
		else:
			v.node.call("_saved_here", _path(name))
		if look:
			await v.node.call("_sync_once"))


func _delete(v: View, name: String, look: bool = true) -> void:
	await _in(v, func() -> void:
		DirAccess.remove_absolute(_path(name))
		v.node.call("_deleted_here", name)
		if look:
			await v.node.call("_sync_once"))


## Every tab gets every copy and looks, [param rounds] times.
func _settle(rounds: int = 3) -> void:
	for n: int in rounds:
		for v: View in _views.duplicate():
			_deliver(v)
			await _look(v)
	for v: View in _views:
		_deliver(v)


func _files() -> Dictionary:
	var out: Dictionary = {}
	for root: String in ROOTS:
		_walk(root, out)
	return out


func _walk(dir: String, out: Dictionary) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var d: DirAccess = DirAccess.open(dir)
	d.include_hidden = true
	for f: String in d.get_files():
		out[dir + f] = FileAccess.get_file_as_string(dir + f)
	for sub: String in d.get_directories():
		_walk(dir + sub + "/", out)


func _wipe() -> void:
	for root: String in ROOTS:
		_rm(root)


func _rm(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var d: DirAccess = DirAccess.open(dir)
	d.include_hidden = true
	for f: String in d.get_files():
		DirAccess.remove_absolute(dir + f)
	for sub: String in d.get_directories():
		_rm(dir + sub + "/")
	DirAccess.remove_absolute(dir)


func _load(mem: Dictionary) -> void:
	_wipe()
	for path: String in mem:
		_write_file(path, str(mem[path]))


# -- Cases --------------------------------------------------------------------


func _case_w1() -> void:
	print("\nW1. two tabs, own copies: A saves one model three times; B, its copy behind, looks between")
	var a: View = _open("A")
	var b: View = _open("B")
	var t1: String = _titled(_house, "Thrice")
	await _save(a, "Thrice", t1)
	_deliver(b)
	var t2: String = _moved(t1, 1)
	await _save(a, "Thrice", t2)
	await _look(b)
	var t3: String = _moved(t2, 2)
	await _save(a, "Thrice", t3)
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Thrice"), _which(_in_view(a, "Thrice"), [t1, t2, t3]),
		_which(_in_view(b, "Thrice"), [t1, t2, t3])])
	_check("...the account has the third save as v3, both tabs have it, no copy",
		_version("Thrice") == 3 and _sum_of_row("Thrice") == t3.sha256_text() and _in_view(a, "Thrice") == t3
		and _in_view(b, "Thrice") == t3 and _copies("Thrice") == 0)


func _case_w2() -> void:
	print("\nW2. two tabs, own copies: A saves one model and B another at the same moment, neither has the other's yet")
	var a: View = _open("A")
	var b: View = _open("B")
	var x: String = _titled(_house, "Left One")
	var y: String = _titled(_kart, "Right One")
	await _save(a, "Left One", x)
	await _save(b, "Right One", y)
	var x2: String = _moved(x, 1)
	var y2: String = _moved(y, 1)
	await _save(a, "Left One", x2)
	await _save(b, "Right One", y2)
	await _settle()
	_check("...each with the account as v2, both in both tabs, no copy",
		_version("Left One") == 2 and _version("Right One") == 2 and _sum_of_row("Left One") == x2.sha256_text()
		and _sum_of_row("Right One") == y2.sha256_text() and _in_view(a, "Right One") == y2
		and _in_view(b, "Left One") == x2 and _copies("Left One") == 0 and _copies("Right One") == 0)


func _case_w3() -> void:
	print("\nW3. A deletes a model; B, its copy behind (the model and its record still there), saves another and looks")
	var a: View = _open("A")
	var b: View = _open("B")
	var x: String = _titled(_house, "Doomed")
	await _save(a, "Doomed", x)
	_deliver(b)
	await _delete(a, "Doomed")
	var y: String = _titled(_kart, "Bystander")
	await _save(b, "Bystander", y)
	await _settle()
	_check("...deleted everywhere (A %s, B %s, account %s), the other model kept, nothing sent twice"
		% [_has(a, "Doomed"), _has(b, "Doomed"), _server.rows.has("Doomed")],
		not _has(a, "Doomed") and not _has(b, "Doomed") and not _server.rows.has("Doomed")
		and _server.rows.has("Bystander") and _has(a, "Bystander"))


func _case_w4() -> void:
	print("\nW4. A deletes a model; B, its copy behind, has it open and saves an edit of it")
	var a: View = _open("A")
	var b: View = _open("B")
	var x: String = _titled(_house, "Edit Wins")
	await _save(a, "Edit Wins", x)
	_deliver(b)
	await _delete(a, "Edit Wins")
	var e: String = _moved(x, 1)
	await _save(b, "Edit Wins", e)
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Edit Wins"), _has(a, "Edit Wins"), _has(b, "Edit Wins")])
	_check("...the edit is kept: with the account, and in both tabs, no copy",
		_sum_of_row("Edit Wins") == e.sha256_text() and _in_view(a, "Edit Wins") == e and _in_view(b, "Edit Wins") == e
		and _copies("Edit Wins") == 0)


func _case_w5() -> void:
	print("\nW5. A deletes a model and puts it back (Undo) at once; B, holding A's delete but not yet the Undo, looks")
	await _w5(false)


func _case_w5old() -> void:
	print("\nW5old. the same with both tabs v0.20.5's (the table before)")
	await _w5(true)


func _w5(old: bool) -> void:
	var a: View = _open("A", old)
	var b: View = _open("B", old)
	var x: String = _titled(_house, "Undone Undo")
	await _save(a, "Undone Undo", x)
	_deliver(b)
	# A's delete stored, its look's list on the way; the Undo comes before A sends the delete.
	await _delete(a, "Undone Undo", false)
	_deliver(b)
	await _in(a, func() -> void:
		_write_file(_path("Undone Undo"), x)
		a.node.call("_put_back_here", "Undone Undo"))
	# B looks with A's delete and not yet A's Undo (another stored batch).
	await _look(b)
	await _settle()
	print("    account: %s; A %s, B %s; said %s" % [_summary("Undone Undo"), _has(a, "Undone Undo"),
		_has(b, "Undone Undo"), str(_said)])
	_check("...the model put back stays: in A (%s), in B (%s), with the account (%s)" % [_has(a, "Undone Undo"),
		_has(b, "Undone Undo"), _server.rows.has("Undone Undo")],
		_in_view(a, "Undone Undo") == x and _in_view(b, "Undone Undo") == x and _server.rows.has("Undone Undo"))


func _case_w6() -> void:
	print("\nW6. a v0.20.5 tab beside a new one: the new tab saves; another device deletes it; the old tab looks")
	var a: View = _open("A", _first_old)
	var x: String = _titled(_house, "Old Brings Back")
	await _save(a, "Old Brings Back", x)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var x2: String = _moved(x, 1)
	await _save(a, "Old Brings Back", x2)
	_deliver(old)
	# Another device deletes it, as it is now (v2).
	_server.delete("Old Brings Back", 2)
	_old_sees(old, "Old Brings Back")
	await _look(old)
	await _settle()
	print("    account: %s; A %s, old %s" % [_summary("Old Brings Back"), _has(a, "Old Brings Back"),
		_has(old, "Old Brings Back")])
	if a.old:
		_check("...the other device's delete stands: not with the account, nor in either tab",
			not _server.rows.has("Old Brings Back") and not _has(a, "Old Brings Back") and not _has(old, "Old Brings Back"))
	else:
		_accepted_f2("Old Brings Back", x2, [a, old])


func _case_w7() -> void:
	print("\nW7. a v0.20.5 tab beside a new one: the new tab saves a model; the old tab, its copy behind, looks; then the new tab deletes it")
	var a: View = _open("A", _first_old)
	var x: String = _titled(_house, "Quick Gone")
	await _save(a, "Quick Gone", x)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var x2: String = _moved(x, 1)
	await _save(a, "Quick Gone", x2)
	_deliver(old)
	await _delete(a, "Quick Gone")
	# The old tab looks before the delete's removal of the file reaches it.
	_old_sees(old, "Quick Gone")
	await _look(old)
	await _settle()
	print("    account: %s; A %s, old %s" % [_summary("Quick Gone"), _has(a, "Quick Gone"), _has(old, "Quick Gone")])
	if a.old:
		_check("...the delete stands: not with the account, nor in either tab",
			not _server.rows.has("Quick Gone") and not _has(a, "Quick Gone") and not _has(old, "Quick Gone"))
	else:
		_accepted_f2("Quick Gone", x2, [a, old])


func _case_w8() -> void:
	print("\nW8. names: dots, unicode, 60 characters, one ending .json, House and house (two models on the web)")
	var a: View = _open("A")
	var b: View = _open("B")
	var names: Array = ["tug.v2", "Café 城堡 ☕", "a.json", "house.", "Ünïcødé-%s" % "x".repeat(51), "House", "house"]
	var texts: Dictionary = {}
	for n: int in names.size():
		var name: String = names[n]
		texts[name] = _titled(_house if n % 2 == 0 else _kart, name)
		await _save(a, name, texts[name])
	await _settle()
	var right: int = 0
	for name: String in names:
		var ok: bool = _sum_of_row(name) == str(texts[name]).sha256_text() and _in_view(b, name) == texts[name]
		right += 1 if ok else 0
		if not ok:
			print("    %s: account %s, B %s" % [name, _server.rows.has(name), _has(b, name)])
	_check("...each with the account and in B (%d of %d), no copy (%d rows)" % [right, names.size(), _server.rows.size()],
		right == names.size() and _server.rows.size() == names.size())
	for name: String in names:
		await _delete(b, name)
	await _settle()
	var gone: int = 0
	for name: String in names:
		gone += 1 if not _server.rows.has(name) and not _has(a, name) and not _has(b, name) else 0
	_check("...each deleted in B goes from the account and A (%d of %d)" % [gone, names.size()], gone == names.size())


func _case_w9() -> void:
	print("\nW9. another account signs in in the same browser: whose records are read, and nothing goes to the wrong one")
	var a: View = _open("A")
	var mine: String = _titled(_house, "First Person")
	await _save(a, "First Person", mine)
	var posts: int = _server.posts
	# Signed out; the other account signs in here. Its own account is another stand-in.
	var first: Server = _server
	_server = Server.new()
	a.node.set("server", _server)
	_account.user_id = OTHER
	var theirs: String = _titled(_kart, "Second Person")
	_server.save("Second Person", 0, theirs)
	_server.save("First Person", 0, _titled(_kart, "First Person"))
	await _look(a)
	var edit: String = _moved(mine, 1)
	await _save(a, "First Person", edit)
	await _look(a)
	print("    the other account: %s" % str(_server.rows.keys()))
	_check("...the first person's model never sent to the other account, and not written over by its own model of that name",
		_server.posts == 0 and _in_view(a, "First Person") == edit and _sum_of_row("First Person") != edit.sha256_text())
	# Back to the first person: the edit goes to their account.
	_server = first
	a.node.set("server", _server)
	_account.user_id = ACCOUNT
	await _look(a)
	_check("...and the first person, signed in again, gets the edit made while the other was signed in (v%d)"
		% _version("First Person"), _sum_of_row("First Person") == edit.sha256_text() and _server.posts > posts)
	_account.user_id = ACCOUNT


func _case_w10() -> void:
	print("\nW10. start cost: 200 models with records, and a look with nothing to do; another account's 200 beside")
	var a: View = _open("A")
	await _in(a, func() -> void:
		var manifest: Dictionary = {"models": {}, "deleted": {}}
		for n: int in 200:
			var name: String = "Many-%03d" % n
			var text: String = _titled(_house, name)
			_write_file(_path(name), text)
			var kept: Dictionary = _server.save(name, 0, text)
			manifest["models"][name] = {"v": int(kept["version"]), "sum": text.sha256_text()}
		_write_file(CloudModels.MANIFEST + ACCOUNT + ".json", JSON.stringify(manifest))
		var other: Dictionary = {"models": {}, "deleted": {}}
		for n: int in 200:
			var name: String = "Theirs-%03d" % n
			var text: String = _titled(_kart, name)
			_write_file(_path(name), text)
			other["models"][name] = {"v": 1, "sum": text.sha256_text()}
		_write_file(CloudModels.MANIFEST + OTHER + ".json", JSON.stringify(other)))
	# The files a second and more old, as a person's are: sums kept by time.
	await create_timer(2.2).timeout
	var old_ms: Array = []
	var new_ms: Array = []
	await _in(a, func() -> void:
		var old: Node = _old_tab()
		await old.call("_sync_once")
		for n: int in 3:
			var at: int = Time.get_ticks_usec()
			await old.call("_sync_once")
			old_ms.append((Time.get_ticks_usec() - at) / 1000.0)
		old.free()
		var tab: Tab = a.node as Tab
		var start: int = Time.get_ticks_usec()
		tab._migrate_all()
		var moved: float = (Time.get_ticks_usec() - start) / 1000.0
		await tab._sync_once()
		for n: int in 3:
			var at: int = Time.get_ticks_usec()
			await tab._sync_once()
			new_ms.append((Time.get_ticks_usec() - at) / 1000.0)
		# Where a look's time goes.
		start = Time.get_ticks_usec()
		for name: String in tab._local_names():
			tab._record_of(name)
		var records: float = (Time.get_ticks_usec() - start) / 1000.0
		start = Time.get_ticks_usec()
		for name: String in tab._local_names():
			tab._sum_of(_path(name))
		var sums: float = (Time.get_ticks_usec() - start) / 1000.0
		start = Time.get_ticks_usec()
		for n: int in 200:
			tab._claimed_elsewhere("Theirs-%03d" % n)
		var claimed: float = (Time.get_ticks_usec() - start) / 1000.0
		start = Time.get_ticks_usec()
		tab._kept_names()
		var kept_names: float = (Time.get_ticks_usec() - start) / 1000.0
		start = Time.get_ticks_usec()
		tab._saved_here(_path("Many-007"))
		var saved: float = (Time.get_ticks_usec() - start) / 1000.0
		print("    v0.20.5: a look with nothing to do %s ms; this build: %s ms (move of 400 entries %.1f ms)"
			% [str(old_ms), str(new_ms), moved])
		print("    of a look: 400 records read %.1f ms, 400 sums %.1f ms, 200 claimed-elsewhere %.1f ms, last.names %.1f ms; a save's record %.1f ms"
			% [records, sums, claimed, kept_names, saved])
		var best_new: float = new_ms.min()
		var best_old: float = old_ms.min()
		_check("...a look with nothing to do within 3x v0.20.5's (%.1f vs %.1f ms), nothing sent"
			% [best_new, best_old], best_new < 3.0 * best_old + 5.0 and _server.posts == 0))


func _case_w11() -> void:
	print("\nW11. the move from the old file, cut off half way (a crash), then run by two tabs at once from different copies")
	var x: Array = []
	var manifest: Dictionary = {"models": {}, "deleted": {}}
	for n: int in 6:
		var name: String = "Half-%d" % n
		var text: String = _titled(_house, name)
		x.append(text)
		var kept: Dictionary = _server.save(name, 0, text)
		manifest["models"][name] = {"v": int(kept["version"]), "sum": text.sha256_text()}
	var gone: Dictionary = _server.save("Half-gone", 0, _titled(_kart, "Half-gone"))
	manifest["deleted"]["Half-gone"] = {"v": int(gone["version"]), "sum": _titled(_kart, "Half-gone").sha256_text()}
	# Stored by the old build: models and its file.
	var seed: View = _open("SEED")
	await _in(seed, func() -> void:
		for n: int in 6:
			_write_file(_path("Half-%d" % n), x[n])
		_write_file(CloudModels.MANIFEST + ACCOUNT + ".json", JSON.stringify(manifest))
		# Cut off half way: three records written, no mark.
		for n: int in 3:
			_write_file(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, "Half-%d" % n),
				JSON.stringify({"v": 1, "sum": str(x[n]).sha256_text(), "at": 0})))
	_close(seed)
	var a: View = _open("A")
	var b: View = _open("B")
	# B's copy of the old file is older: Half-5 not yet in it, and Half-4 an older version.
	var older: Dictionary = manifest.duplicate(true)
	(older["models"] as Dictionary).erase("Half-5")
	b.mem[CloudModels.MANIFEST + ACCOUNT + ".json"] = JSON.stringify(older)
	await _look(a)
	await _look(b)
	await _settle()
	var right: int = 0
	for n: int in 6:
		right += 1 if _in_view(a, "Half-%d" % n) == x[n] and _in_view(b, "Half-%d" % n) == x[n] \
			and _server.rows.has("Half-%d" % n) else 0
	print("    A migrated %s, B migrated %s; rows %s" % [str(a.node.get("migrated")), str(b.node.get("migrated")),
		str(_server.rows.keys())])
	_check("...the six models here and with the account (%d), the waiting delete sent, no copy" % right,
		right == 6 and not _server.rows.has("Half-gone") and _server.rows.size() == 6)
	# Each copy moved is marked (L1): both tabs' marks, kept apart.
	var marks: Array = []
	for v: View in [a, b]:
		await _in(v, func() -> void: marks.append(CloudModels._marks(ACCOUNT).size()))
	_check("...and both copies moved are marked, in each tab (%s)" % str(marks), marks == [2, 2])


func _case_w12() -> void:
	print("\nW12. a delete waiting while offline, then a new model made under the same name, then online")
	var a: View = _open("A")
	var b: View = _open("B")
	var x: String = _titled(_house, "Made Again")
	await _save(a, "Made Again", x)
	_server.away = true
	await _delete(a, "Made Again")
	var y: String = _titled(_kart, "Made Again")
	await _save(a, "Made Again", y)
	_server.away = false
	await _settle()
	print("    account: %s" % _summary("Made Again"))
	_check("...the new one with the account (v%d), here and in B, the old one deleted, no copy" % _version("Made Again"),
		_sum_of_row("Made Again") == y.sha256_text() and _in_view(a, "Made Again") == y
		and _in_view(b, "Made Again") == y and _copies("Made Again") == 0)


func _case_w13() -> void:
	print("\nW13. a model saved offline, never sent, deleted; then online; then a new one under that name")
	var a: View = _open("A", _first_old)
	_server.away = true
	var x: String = _titled(_house, "Never Sent")
	await _save(a, "Never Sent", x)
	await _delete(a, "Never Sent")
	_server.away = false
	await _look(a)
	var y: String = _titled(_kart, "Never Sent")
	await _save(a, "Never Sent", y)
	await _look(a)
	print("    account: %s; waiting %s; standing %s, keeping %s" % [_summary("Never Sent"),
		str(CloudModels._waiting_names(ACCOUNT)), CloudModels.standing, CloudModels.keeping])
	_check("...nothing sent for the deleted one, the new one with the account at once",
		_sum_of_row("Never Sent") == y.sha256_text())


func _case_w14() -> void:
	print("\nW14. rename in A (a delete of the old name, a save of the new); B, its copy behind, has the old name and looks, then saves it")
	var a: View = _open("A")
	var b: View = _open("B")
	var x: String = _titled(_house, "Before Name")
	await _save(a, "Before Name", x)
	_deliver(b)
	await _in(a, func() -> void:
		_write_file(_path("After Name"), ModelStore.retitled(x, "After Name"))
		DirAccess.remove_absolute(_path("Before Name"))
		a.node.call("_deleted_here", "Before Name")
		await a.node.call("_sync_once"))
	await _look(b)
	await _settle()
	print("    account: %s / %s; A %s %s, B %s %s; renamed %s" % [_summary("Before Name"), _summary("After Name"),
		_has(a, "Before Name"), _has(a, "After Name"), _has(b, "Before Name"), _has(b, "After Name"), str(_renamed)])
	_check("...one model, called the new name, with the account and in both tabs",
		not _server.rows.has("Before Name") and _server.rows.has("After Name") and not _has(a, "Before Name")
		and not _has(b, "Before Name") and _has(a, "After Name") and _has(b, "After Name"))


func _case_w15() -> void:
	print("\nW15. Free keeps 25: thirty here; then one kept deleted, so one more goes")
	_server.most = 25
	var a: View = _open("A")
	for n: int in 30:
		await _save(a, "Free-%02d" % n, _titled(_house if n % 2 == 0 else _kart, "Free-%02d" % n), false)
	await _look(a)
	var posts: int = _server.posts
	await _look(a)
	var resent: int = _server.posts - posts
	var refused: int = (a.node.get("refused") as Dictionary).size()
	# The tab's own class's word: v0.20.5's keeps its standing apart.
	var standing: String = CloudModels.standing if a.node is Tab else str(a.node.get_script().get("standing"))
	print("    kept %d, refused here %d, standing %s; a second look sends %d again" % [_server.rows.size(), refused,
		standing, resent])
	var kept_all: bool = true
	for n: int in 30:
		kept_all = kept_all and _has(a, "Free-%02d" % n)
	_check("...25 with the account, all 30 here, 5 refused, said full", _server.rows.size() == 25 and kept_all
		and refused == 5 and standing == "full")
	var first_kept: String = ""
	for name: String in _server.rows:
		first_kept = name
		break
	await _delete(a, first_kept)
	await _look(a)
	_check("...one deleted, one of the five goes: 25 with the account, 29 here, 4 refused (%d, %d)"
		% [_server.rows.size(), (a.node.get("refused") as Dictionary).size()], _server.rows.size() == 25
		and (a.node.get("refused") as Dictionary).size() == 4 and not _server.rows.has(first_kept) and _copies("Free-") == 0)


func _case_w16() -> void:
	print("\nW16. B sends A's save on its way (A's answer lost); A saves again meanwhile; then both look")
	var a: View = _open("A")
	var b: View = _open("B")
	var s1: String = _titled(_house, "Overlap")
	await _save(a, "Overlap", s1)
	_deliver(b)
	var s2: String = _moved(s1, 1)
	# A's save written with its record, A's look still waiting on the list.
	await _save(a, "Overlap", s2, false)
	_deliver(b)
	var s3: String = _moved(s2, 2)
	# B sends A's save on its way; A saves again while B's send is answered.
	_server.while_posting = func() -> void:
		await _save(a, "Overlap", s3, false)
	await _look(b)
	# B's record of the answer reaches A before A's look.
	_deliver(a)
	await _look(a)
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Overlap"), _which(_in_view(a, "Overlap"), [s1, s2, s3]),
		_which(_in_view(b, "Overlap"), [s1, s2, s3])])
	_check("...the third save with the account as v3, in both tabs, no copy",
		_version("Overlap") == 3 and _sum_of_row("Overlap") == s3.sha256_text() and _in_view(a, "Overlap") == s3
		and _in_view(b, "Overlap") == s3 and _copies("Overlap") == 0)


func _case_w17() -> void:
	print("\nW17. A saves twice offline; B, its copy with A's first save only, comes online first and looks")
	var a: View = _open("A")
	var b: View = _open("B")
	var s1: String = _titled(_house, "Offline Twice")
	await _save(a, "Offline Twice", s1)
	_deliver(b)
	_server.away = true
	var s2: String = _moved(s1, 1)
	await _save(a, "Offline Twice", s2)
	_deliver(b)
	var s3: String = _moved(s2, 2)
	await _save(a, "Offline Twice", s3)
	_server.away = false
	await _look(b)
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Offline Twice"), _which(_in_view(a, "Offline Twice"), [s1, s2, s3]),
		_which(_in_view(b, "Offline Twice"), [s1, s2, s3])])
	_check("...the last save with the account, in both tabs, no copy",
		_sum_of_row("Offline Twice") == s3.sha256_text() and _in_view(a, "Offline Twice") == s3
		and _in_view(b, "Offline Twice") == s3 and _copies("Offline Twice") == 0)


func _case_w19() -> void:
	print("\nW19. a save sent and kept, its answer lost, and the tab closed before the browser stored the save or its record")
	var a: View = _open("A")
	var s1: String = _titled(_house, "Crashed")
	await _save(a, "Crashed", s1)
	var s2: String = _moved(s1, 1)
	_enter(a)
	_write_file(_path("Crashed"), s2)
	if a.old:
		a.node.get("_sums").erase(_path("Crashed"))
	else:
		a.node.call("_saved_here", _path("Crashed"))
	_server.lose_next = "Crashed"
	await a.node.call("_sync_once")
	_close(a, false)
	var c: View = _open("C")
	await _look(c)
	await _look(c)
	print("    account: %s; C %s" % [_summary("Crashed"), _which(_in_view(c, "Crashed"), [s1, s2])])
	_check("...the reopened tab has the save from the account, no copy", _in_view(c, "Crashed") == s2
		and _version("Crashed") == 2 and _copies("Crashed") == 0)


func _case_w20() -> void:
	print("\nW20. a v0.20.5 tab beside a new one: a model new since the move, saved in the new tab, deleted on another device")
	var a: View = _open("A", _first_old)
	var seed: String = _titled(_house, "Seed Model")
	await _save(a, "Seed Model", seed)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var y: String = _titled(_kart, "Born After")
	await _save(a, "Born After", y)
	_deliver(old)
	_server.delete("Born After", 1)
	_old_sees(old, "Born After")
	await _look(old)
	await _settle()
	print("    account: %s; A %s, old %s" % [_summary("Born After"), _has(a, "Born After"), _has(old, "Born After")])
	if a.old:
		_check("...the other device's delete stands", not _server.rows.has("Born After") and not _has(a, "Born After"))
	else:
		_accepted_f2("Born After", y, [a, old])


func _case_w21() -> void:
	print("\nW21. a v0.20.5 tab beside a new one, both kept in step; the new tab saves twice while the old one is hidden; then it looks")
	var a: View = _open("A")
	var x: String = _titled(_house, "Hidden Old")
	await _save(a, "Hidden Old", x)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var x2: String = _moved(x, 1)
	await _save(a, "Hidden Old", x2)
	var x3: String = _moved(x2, 2)
	await _save(a, "Hidden Old", x3)
	_deliver(old)
	await _look(old)
	await _settle()
	print("    account: %s; A %s, old %s" % [_summary("Hidden Old"), _which(_in_view(a, "Hidden Old"), [x, x2, x3]),
		_which(_in_view(old, "Hidden Old"), [x, x2, x3])])
	_check("...v3 the new tab's last save, in both tabs, no copy", _version("Hidden Old") == 3
		and _sum_of_row("Hidden Old") == x3.sha256_text() and _in_view(a, "Hidden Old") == x3
		and _in_view(old, "Hidden Old") == x3 and _copies("Hidden Old") == 0)


func _case_x1() -> void:
	print("\nX1. deleted here offline; another device edits it (v2); put back here (Undo); then online")
	var a: View = _open("A", _first_old)
	var x: String = _titled(_house, "Back Behind")
	await _save(a, "Back Behind", x)
	_server.away = true
	await _delete(a, "Back Behind")
	_server.away = false
	var e: String = _moved(x, 1)
	_server.save("Back Behind", 1, e)
	_server.away = true
	await _in(a, func() -> void:
		_write_file(_path("Back Behind"), x)
		a.node.call("_put_back_here", "Back Behind")
		await a.node.call("_sync_once"))
	_server.away = false
	await _settle()
	print("    account: %s; A %s" % [_summary("Back Behind"), _which(_in_view(a, "Back Behind"), [x, e])])
	_check("...the other device's edit (made on the very bytes put back) is with the account and here, no copy",
		_sum_of_row("Back Behind") == e.sha256_text() and _in_view(a, "Back Behind") == e and _copies("Back Behind") == 0)


func _case_x2() -> void:
	print("\nX2. B sends A's save on its way; A, its copy without B's sent mark, deletes the model")
	var a: View = _open("A", _first_old)
	var b: View = _open("B", _first_old)
	var s1: String = _titled(_house, "Sent By B")
	await _save(a, "Sent By B", s1)
	_deliver(b)
	var s2: String = _moved(s1, 1)
	await _save(a, "Sent By B", s2, false)
	_deliver(b)
	await _look(b)
	await _delete(a, "Sent By B")
	await _settle()
	print("    account: %s; A %s, B %s; said %s" % [_summary("Sent By B"), _has(a, "Sent By B"), _has(b, "Sent By B"),
		str(_said)])
	_check("...the delete stands: not with the account, nor in either tab", not _server.rows.has("Sent By B")
		and not _has(a, "Sent By B") and not _has(b, "Sent By B"))


func _case_x2b() -> void:
	print("\nX2b. a new model: B sends A's first save; A, its copy without B's sent mark, deletes it")
	var a: View = _open("A", _first_old)
	var b: View = _open("B", _first_old)
	var y: String = _titled(_kart, "First Sent By B")
	await _save(a, "First Sent By B", y, false)
	_deliver(b)
	await _look(b)
	await _delete(a, "First Sent By B")
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("First Sent By B"), _has(a, "First Sent By B"), _has(b, "First Sent By B")])
	_check("...the delete stands", not _server.rows.has("First Sent By B") and not _has(a, "First Sent By B")
		and not _has(b, "First Sent By B"))


func _case_x4a() -> void:
	print("\nX4a. beside a v0.20.5 tab: it saves, then reverts to the first save while the account is out of reach; this build, its copy of the old file behind, writes that file")
	var a: View = _open("A", _first_old)
	var x1: String = _titled(_house, "Reverted Old")
	await _save(a, "Reverted Old", x1)
	var y1: String = _titled(_kart, "Other One")
	await _save(a, "Other One", y1)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var x2: String = _moved(x1, 1)
	await _save(old, "Reverted Old", x2)
	_server.away = true
	await _save(old, "Reverted Old", x1)
	await _delete(a, "Other One")
	_deliver(old)
	_server.away = false
	await _look(old)
	await _settle()
	print("    account: %s; old tab %s, A %s" % [_summary("Reverted Old"), _which(_in_view(old, "Reverted Old"), [x1, x2]),
		_which(_in_view(a, "Reverted Old"), [x1, x2])])
	_check("...the old tab's last save (the revert) is with the account or in a tab",
		_sum_of_row("Reverted Old") == x1.sha256_text() or _in_view(old, "Reverted Old") == x1 or _in_view(a, "Reverted Old") == x1)


func _case_x4b() -> void:
	print("\nX4b. beside a v0.20.5 tab: it deletes a model (sent); this build, its copy of the old file behind, writes that file; the old tab puts the model back (Undo)")
	var a: View = _open("A", _first_old)
	var x1: String = _titled(_house, "Old Put Back")
	await _save(a, "Old Put Back", x1)
	var y1: String = _titled(_kart, "Other Two")
	await _save(a, "Other Two", y1)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var before: Dictionary = _server.list()
	await _delete(old, "Old Put Back")
	# A's look read its list before the old tab's delete landed; A saves another model.
	_server.stale = before
	await _save(a, "Other Two", _moved(y1, 1))
	_deliver(old)
	await _in(old, func() -> void:
		_write_file(_path("Old Put Back"), x1)
		old.node.call("_put_back_here", "Old Put Back")
		await old.node.call("_sync_once"))
	await _settle()
	print("    account: %s; old tab %s, A %s" % [_summary("Old Put Back"), _has(old, "Old Put Back"), _has(a, "Old Put Back")])
	_check("...the model put back is somewhere: in a tab or with the account",
		_server.rows.has("Old Put Back") or _has(old, "Old Put Back") or _has(a, "Old Put Back"))


func _case_x7() -> void:
	print("\nX7. renamed elsewhere; here, unchanged, it is saved again while the renamed one is fetched")
	var a: View = _open("A")
	var x1: String = _titled(_house, "Was Called")
	await _save(a, "Was Called", x1)
	_server.delete("Was Called", 1)
	_server.save("Now Called", 0, ModelStore.retitled(x1, "Now Called"))
	var edit: String = _moved(x1, 1)
	_server.while_getting = func() -> void:
		await _save(a, "Was Called", edit, false)
	await _look(a)
	await _settle()
	var kept: bool = _in_view(a, "Was Called") == edit
	for name: String in _server.rows:
		kept = kept or str(_server.rows[name]["sum"]) == edit.sha256_text()
	print("    account: %s / %s; here %s %s" % [_summary("Was Called"), _summary("Now Called"), _has(a, "Was Called"),
		_has(a, "Now Called")])
	_check("...the save made meanwhile is kept, here or with the account", kept)


func _case_x9() -> void:
	print("\nX9. a save sent (its answer lost) then deleted elsewhere; deleted here; a new model made under the name")
	var a: View = _open("A")
	var s1: String = _titled(_house, "Lands Late")
	await _save(a, "Lands Late", s1)
	var s2: String = _moved(s1, 1)
	_server.lose_next = "Lands Late"
	await _save(a, "Lands Late", s2)
	_server.delete("Lands Late", 2)
	_server.away = true
	await _delete(a, "Lands Late")
	var k: String = _titled(_kart, "Lands Late")
	await _save(a, "Lands Late", k)
	_server.away = false
	await _look(a)
	var at_once: bool = _sum_of_row("Lands Late") == k.sha256_text()
	await _settle()
	print("    account: %s; waiting %s; said %s" % [_summary("Lands Late"), str(CloudModels._waiting_names(ACCOUNT)), str(_said)])
	_check("...the new one with the account at once (%s), here, no copy, the old delete gone" % at_once,
		at_once and _sum_of_row("Lands Late") == k.sha256_text() and _in_view(a, "Lands Late") == k
		and _copies("Lands Late") == 0 and CloudModels._waiting_names(ACCOUNT).is_empty())


## R3's accepted residual (the round-3 brief): A's look reads a list from
## before B's send of A's save landed, and A deletes the model meanwhile. The
## delete is of the version A had; the account keeps the newer save, so it
## comes back once, nothing lost, as with two tabs of v0.20.5.
func _case_x2c() -> void:
	print("\nX2c. B sends A's save on its way; A deletes it, its look reading a list from before B's save landed")
	var a: View = _open("A", _first_old)
	var b: View = _open("B", _first_old)
	var s1: String = _titled(_house, "Comes Back")
	await _save(a, "Comes Back", s1)
	_deliver(b)
	var s2: String = _moved(s1, 1)
	await _save(a, "Comes Back", s2, false)
	_deliver(b)
	var before: Dictionary = _server.list()
	await _look(b)
	_server.stale = before
	await _delete(a, "Comes Back")
	await _settle()
	print("    account: %s; A %s, B %s; said %s" % [_summary("Comes Back"), _which(_in_view(a, "Comes Back"), [s1, s2]),
		_which(_in_view(b, "Comes Back"), [s1, s2]), str(_said)])
	_check("...comes back, nothing lost: B's save of A's model with the account, and in both tabs, no copy",
		_sum_of_row("Comes Back") == s2.sha256_text() and _in_view(a, "Comes Back") == s2
		and _in_view(b, "Comes Back") == s2 and _copies("Comes Back") == 0)

func _kept_anywhere(text: String) -> bool:
	var want: String = ModelStore.retitled(text, "Kept")
	for name: String in _server.rows:
		if ModelStore.retitled(str(_server.rows[name]["text"]), "Kept") == want:
			return true
	for v: View in _views:
		if _active == v:
			_commit(v)
		for path: String in v.mem:
			if str(path).begins_with(ModelStore.SAVE_DIR) and ModelStore.retitled(str(v.mem[path]), "Kept") == want:
				return true
	return false


func _case_x10() -> void:
	print("\nX10. deleted here offline; on another device deleted too, and a new model made under the name; put back here (Undo); online")
	var a: View = _open("A", _first_old)
	var house: String = _titled(_house, "Made Twice")
	await _save(a, "Made Twice", house)
	_server.away = true
	await _delete(a, "Made Twice")
	_server.away = false
	_server.delete("Made Twice", 1)
	var kart: String = _titled(_kart, "Made Twice")
	_server.save("Made Twice", 0, kart)
	_server.away = true
	await _in(a, func() -> void:
		_write_file(_path("Made Twice"), house)
		a.node.call("_put_back_here", "Made Twice")
		await a.node.call("_sync_once"))
	_server.away = false
	await _settle()
	print("    account: %s; A %s" % [_summary("Made Twice"), _which(_in_view(a, "Made Twice"), [house, kart])])
	_check("...both kept: the house put back here (%s) and the other device's new model (%s)"
		% [_kept_anywhere(house), _kept_anywhere(kart)], _kept_anywhere(house) and _kept_anywhere(kart))


func _case_x11() -> void:
	print("\nX11. A saves, then reverts to the first save's bytes; B, its look's list read before A's second save landed, records the first version over A's revert")
	var a: View = _open("A", _first_old)
	var b: View = _open("B", _first_old)
	var s1: String = _titled(_house, "Stale Record")
	await _save(a, "Stale Record", s1)
	_deliver(b)
	var before: Dictionary = _server.list()
	var s2: String = _moved(s1, 1)
	await _save(a, "Stale Record", s2)
	await _save(a, "Stale Record", s1, false)
	_deliver(b)
	_server.stale = before
	await _look(b)
	_deliver(a)
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Stale Record"), _which(_in_view(a, "Stale Record"), [s1, s2]),
		_which(_in_view(b, "Stale Record"), [s1, s2])])
	_check("...A's last save (the revert) is with the account and in both tabs",
		_sum_of_row("Stale Record") == s1.sha256_text() and _in_view(a, "Stale Record") == s1
		and _in_view(b, "Stale Record") == s1)


func _case_x12() -> void:
	print("\nX12. beside a tab opened before the update: this build's tab saves, then reverts to the first save's bytes offline; online, the old tab looks first")
	var a: View = _open("A", _first_old)
	var s1: String = _titled(_house, "Old Looks First")
	await _save(a, "Old Looks First", s1)
	var old: View = _open("OLD", true)
	await _look(old)
	_deliver(a)
	var s2: String = _moved(s1, 1)
	await _save(a, "Old Looks First", s2)
	_deliver(old)
	_server.away = true
	await _save(a, "Old Looks First", s1)
	# Kept as a version, as every Save keeps one (ModelStore._store, File › Versions).
	ModelVersions.keep("Old Looks First", s1)
	_server.away = false
	_deliver(old)
	await _look(old)
	await _settle()
	print("    account: %s; A %s, old %s" % [_summary("Old Looks First"), _which(_in_view(a, "Old Looks First"), [s1, s2]),
		_which(_in_view(old, "Old Looks First"), [s1, s2])])
	if a.old:
		_check("...the revert (the last save) is with the account and in both tabs",
			_sum_of_row("Old Looks First") == s1.sha256_text() and _in_view(a, "Old Looks First") == s1
			and _in_view(old, "Old Looks First") == s1)
		return
	# Accepted (the lead, round 4): beside a tab opened before the update, a
	# revert made offline may be replaced by the newer save; it stays in
	# File › Versions.
	var in_versions: bool = false
	var folder: String = ModelVersions.folder("Old Looks First")
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			# Versions are kept gzipped (<when>-<parts>-<n>.ldr.gz).
			var kept: PackedByteArray = FileAccess.get_file_as_bytes(folder.path_join(file))
			in_versions = in_versions or kept.decompress_dynamic(1 << 26, FileAccess.COMPRESSION_GZIP) \
				.get_string_from_utf8() == s1
	var replaced: bool = _sum_of_row("Old Looks First") == s2.sha256_text()
	_check("...(accepted) the revert %s, kept in Versions (%s)" % ["replaced" if replaced else "kept", in_versions],
		(not replaced and _kept_anywhere(s1)) or in_versions)


func _case_x13() -> void:
	print("\nX13. B sends A's save on its way; A, not knowing, deletes it (the review's bar, round 3: the delete stands)")
	var a: View = _open("A", _first_old)
	var b: View = _open("B", _first_old)
	var s1: String = _titled(_house, "Residual")
	await _save(a, "Residual", s1)
	_deliver(b)
	var s2: String = _moved(s1, 1)
	await _save(a, "Residual", s2, false)
	_deliver(b)
	await _look(b)
	await _delete(a, "Residual")
	await _settle()
	print("    account: %s; A %s, B %s" % [_summary("Residual"), _has(a, "Residual"), _has(b, "Residual")])
	_check("...the delete stands: not with the account, nor in either tab, no copy",
		not _server.rows.has("Residual") and not _has(a, "Residual") and not _has(b, "Residual")
		and _copies("Residual") == 0)




func _case_w18() -> void:
	print("\nW18. A deletes a model; another device puts the same bytes back after; A's delete is sent late")
	var a: View = _open("A")
	var x: String = _titled(_house, "Same Bytes")
	await _save(a, "Same Bytes", x)
	_server.away = true
	await _delete(a, "Same Bytes")
	_server.away = false
	# Another device edits and then reverts: v3 holds the bytes A deleted.
	_server.save("Same Bytes", 1, _moved(x, 1))
	_server.save("Same Bytes", 2, x)
	await _settle()
	_check("...the other device's later save is kept (v%d) and comes back here" % _version("Same Bytes"),
		_version("Same Bytes") == 3 and _in_view(a, "Same Bytes") == x)


# -- Reading --------------------------------------------------------------------


## Round 1's F2, accepted (round 3): beside a tab of v0.20.5 still open after
## an update, a model deleted elsewhere may come back once, as two tabs of
## v0.20.5 did, until that tab reloads. The check is that nothing is lost:
## [param text], the last save, with the account or in one of [param views].
func _accepted_f2(name: String, text: String, views: Array) -> void:
	var kept: bool = _sum_of_row(name) == text.sha256_text()
	for v: View in views:
		kept = kept or _in_view(v, name) == text
	_check("...(accepted: beside a tab of v0.20.5, deleted elsewhere, it may come back once) nothing lost: "
		+ "the last save with the account (%s) or in a tab" % _server.rows.has(name), kept)


## What a tab of v0.20.5 sees of [param name] as it is about to look: its
## file, and its entry in the old file (what it takes the account to have).
func _old_sees(old: View, name: String) -> void:
	var manifest: Dictionary = CloudModels._manifest_of(str(old.mem.get(CloudModels.MANIFEST + ACCOUNT + ".json", "")))
	var file: String = str(old.mem.get(_path(name), ""))
	var entry: Variant = (manifest["models"] as Dictionary).get(name)
	var gone: Variant = (manifest["deleted"] as Dictionary).get(name)
	print("    the old tab sees: file %s, its entry %s%s" % [("%s" % file.sha256_text().left(8)) if not file.is_empty()
		else "none", ("v%d %s" % [int((entry as Dictionary).get("v", 0)), str((entry as Dictionary).get("sum", "")).left(8)])
		if entry is Dictionary else "none", (", a delete waiting of v%d" % int((gone as Dictionary).get("v", 0)))
		if gone is Dictionary else ""])


func _in_view(v: View, name: String) -> String:
	if _active == v:
		_commit(v)
	return str(v.mem.get(_path(name), ""))


func _has(v: View, name: String) -> bool:
	if _active == v:
		_commit(v)
	return v.mem.has(_path(name))


func _which(text: String, options: Array) -> String:
	for n: int in options.size():
		if text == options[n]:
			return "save %d" % (n + 1)
	return "none" if text.is_empty() else "other"


func _copies(prefix: String) -> int:
	var count: int = 0
	for name: String in _server.rows:
		if name.begins_with(prefix) and (name.right(2) in [" 2", " 3", " 4"]):
			count += 1
	return count


static func _path(name: String) -> String:
	return ModelStore.SAVE_DIR + name + ".ldr"


static func _titled(text: String, name: String) -> String:
	return "0 " + name + text.substr(text.find("\n"))


static func _moved(text: String, n: int) -> String:
	var lines: PackedStringArray = text.split("\n")
	var seen: int = 0
	for at: int in lines.size():
		if lines[at].begins_with("1 "):
			seen += 1
			if seen == n:
				var words: PackedStringArray = lines[at].split(" ")
				words[1] = "4" if words[1] != "4" else "1"
				lines[at] = " ".join(words)
				break
	return "\n".join(lines)


func _write_file(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _version(name: String) -> int:
	return int((_server.rows.get(name, {}) as Dictionary).get("version", 0))


func _sum_of_row(name: String) -> String:
	return str((_server.rows.get(name, {}) as Dictionary).get("sum", ""))


func _summary(prefix: String) -> String:
	var out: PackedStringArray = []
	for name: String in _server.rows:
		if name.begins_with(prefix):
			out.append("%s v%d %s" % [name, int(_server.rows[name]["version"]), str(_server.rows[name]["sum"]).left(8)])
	return ", ".join(out) if not out.is_empty() else "(none)"


func _check(what: String, ok: bool) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
