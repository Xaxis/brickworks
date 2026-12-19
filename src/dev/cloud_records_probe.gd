## One record a model for a signed-in person's cloud models (cloudclient,
## 2026-12-17; bench/results/clouddesign-2026-12-17/DESIGN.md): the cases
## that made "X 2" copies, undid deletes or lost a model, run against a
## stand-in of the account as the live server keeps it now
## (supabase/account_model_lineage.sql: versions never start again, a save
## kept already is answered as that save, the list says what ended), with
## the client of this build as one or two tabs, the client of v0.20.5 (the
## build before, src/dev/fixtures/cloud_models_v0205.gd.txt) as a tab beside
## it in the same storage, and the move from the old shared file.
##
##   godot --headless --path . --script src/dev/cloud_records_probe.gd
##
## The bar in every case: nothing lost (each save's bytes with the account,
## or here under a name), no surprise copy (a copy only where each side holds
## a change the other lacks), no undone delete. With v0.20.5's client as both
## tabs (CLOUD_RECORDS_CLIENT=old, the old file shared by every tab) A0a, A0b,
## A1b, A4 and E0 fail, with three surprise copies and a delete fetched back;
## its A3, A6 and A7 pass there too, the server's lineage keeping it safe.
##
##   A0a another tab writes the old shared file whole from an older copy, then
##       the next save here
##   A0b a save's answer lost, then another save
##   A0c two tabs: one's look reads the list before the other's save lands,
##       and goes on after that save's record has reached it
##   A1  another device reverts; this one, offline, saves on the later save
##   A1b another device undoes a change; unchanged here
##   A2  a name deleted here made again here, and saved again elsewhere
##   A3  a save's answer lost, and another device builds on that save
##   A4  a delete waiting to go under another tab's stale writes
##   A5  two tabs save one model a moment apart
##   A6  deleted and made again elsewhere while this device slept
##   A7  an old delete brought back by a stale copy, the name made again
##   A8  ten models, one record written back from an older copy
##   A9  one save on its way sent by two tabs
##   T2  tabs_flow's two tabs: one saves twice, the other reopens
##   E0  the list's ended null (the account could not say): nothing deleted
##   M1-M8 a tab of v0.20.5 beside one of this build, in one storage
##   MIG the old file of 50 models and 3 deletes moved, read back, run again,
##       and read by v0.20.5 after (a rollback)
extends SceneTree


## The account, in memory, as api/models.js answers with
## account_model_lineage.sql applied ([member lineage]), or as before it.
class Server extends RefCounted:
	## name -> {version, sum, text, at}
	var rows: Dictionary = {}
	## name -> the last version deleted (account_model_ends)
	var ends: Dictionary = {}
	## name -> [{version, base, sum}] (account_model_saves, the newest 50)
	var saves: Dictionary = {}
	var lineage: bool = true
	## Off the network: nothing answers.
	var away: bool = false
	## The next save of the model of this name is kept, and its answer lost.
	var lose_next: String = ""
	## The next list answers this, read earlier.
	var stale: Dictionary = {}
	## The next lists say ended: null (could not be read).
	var unread: bool = false
	var posts: int = 0
	## Called as the next DELETE is kept, before it is answered: what the
	## person does while it is on its way.
	var while_deleting: Callable = Callable()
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
			return {"code": 200, "body": {"name": name, "version": rows[name]["version"], "parts": 0,
				"sum": rows[name]["sum"], "model": Marshalls.raw_to_base64(zipped)}}
		if method == "DELETE":
			var name: String = route.get_slice("name=", 1).get_slice("&", 0).uri_decode()
			var answer: Dictionary = delete(name, int(route.get_slice("version=", 1)))
			if while_deleting.is_valid():
				var then: Callable = while_deleting
				while_deleting = Callable()
				then.call()
			return {"code": 200, "body": answer}
		var sent: Dictionary = JSON.parse_string(body)
		var text: String = Marshalls.base64_to_raw(str(sent["model"])).decompress_dynamic(
			1 << 24, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
		posts += 1
		var kept: Dictionary = save(str(sent["name"]), int(sent.get("base", 0)), text)
		if lose_next == str(sent["name"]):
			lose_next = ""
			return {"code": 0, "body": null}
		return {"code": 200, "body": kept}

	## The list, as api/models.js gives it.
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

	## save_account_model, as account_model_lineage.sql has it (or
	## account_models.sql's, without [member lineage]).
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

	## delete_account_model, as account_model_lineage.sql has it.
	func delete(name: String, version: int) -> Dictionary:
		if not rows.has(name):
			return {"name": name, "gone": true}
		if int(rows[name]["version"]) != version:
			return {"name": name, "kept": rows[name]["version"]}
		rows.erase(name)
		if lineage:
			ends[name] = maxi(int(ends.get(name, 0)), version)
		return {"name": name, "deleted": true}


## A tab of this build: CloudModels asking [member server].
class Tab extends CloudModels:
	var server: Server

	func _ask(method: String, route: String, body: String = "") -> Dictionary:
		return server.answer(method, route, body)


const ACCOUNT := "cloudrecords-probe"
const OLD_SOURCE := "res://src/dev/fixtures/cloud_models_v0205.gd.txt"

var _failures: int = 0
var _server: Server
var _account: Account
## The tabs the cases act as: this build's two (Tab), or with
## CLOUD_RECORDS_CLIENT=old two of v0.20.5's, for the table before.
var _a: Node
var _b: Node
var _before: bool = OS.get_environment("CLOUD_RECORDS_CLIENT") == "old"
var _renamed: Array = []
var _said: Array = []
## The copies each case may make (real forks), by name.
var _forks: Dictionary = {}
var _house: String = ""
var _kart: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	_house = FileAccess.get_file_as_string("res://models/house.ldr")
	_kart = FileAccess.get_file_as_string("res://models/kart.ldr")
	_account = Account.new()
	_account.user_id = ACCOUNT
	_server = Server.new()
	_a = _old_tab() if _before else _tab()
	_b = _old_tab() if _before else _tab()
	if _before:
		print("THE TABLE BEFORE: both tabs v0.20.5's client (the records' own cases left out)")
	var only: String = OS.get_environment("CLOUD_RECORDS_CASES")
	for case: String in ["mig", "a0a", "a0b", "a0c", "a1", "a1b", "a2", "a3", "a4", "a5", "a6", "a7", "a8",
			"a9", "t2", "e0", "s1", "s2", "s3", "s4", "s5", "s6", "s7", "o1", "m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8"]:
		if _before and (case in ["mig", "a8", "o1"] or case.begins_with("m") or case.begins_with("s")):
			continue
		if only.is_empty() or case in only.split(","):
			await call("_case_" + case)
	print("\nSURPRISE COPIES: rows named “<model> <n>” no case made as a real fork")
	var surprise: int = 0
	for name: String in _server.rows:
		if name.right(2) in [" 2", " 3", " 4"] and not _forks.has(name):
			print("    %s v%d" % [name, int(_server.rows[name]["version"])])
			surprise += 1
	_check("no surprise copy with the account (%d)" % surprise, surprise == 0)
	print("\ncloud_records probe: %s" % ("all good" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _tab() -> Tab:
	var tab := Tab.new()
	tab.account = _account
	tab.server = _server
	tab.kept_as.connect(func(from: String, to: String) -> void: _renamed.append([from, to]))
	tab.renamed_elsewhere.connect(func(from: String, to: String, _sha: String) -> void: _renamed.append([from, to]))
	tab.said.connect(func(words: String) -> void: _said.append(words))
	return tab


## A tab of v0.20.5 in the same storage: its source, with its requests asked
## of [member _server].
func _old_tab() -> Node:
	var source: String = FileAccess.get_file_as_string(OLD_SOURCE)
	source = source.replace("class_name CloudModels\n", "")
	source = source.replace("func _ask(method: String, route: String, body: String = \"\") -> Dictionary:",
		"var server: Object\n\n\nfunc _ask(method: String, route: String, body: String = \"\") -> Dictionary:\n"
		+ "\treturn server.answer(method, route, body)\n\n\nfunc _ask_before(method: String, route: String, "
		+ "body: String = \"\") -> Dictionary:")
	var script := GDScript.new()
	script.source_code = source
	if script.reload() != OK:
		_check("v0.20.5's cloud_models.gd loads as a tab beside this build's", false)
		return null
	var old: Node = script.new()
	old.set("account", _account)
	old.set("server", _server)
	old.connect("kept_as", func(from: String, to: String) -> void: _renamed.append([from, to]))
	return old


# -- Cases ------------------------------------------------------------------


func _case_a0a() -> void:
	print("\nA0a. another tab writes the old shared file whole from an older copy, then the next save here")
	var t1: String = _titled(_house, "Tabs House")
	await _save(_a, "Tabs House", t1)
	_write_old_manifest({"models": {}, "deleted": {}})
	var t2: String = _moved(t1, 1)
	_renamed.clear()
	await _save(_a, "Tabs House", t2)
	await _look(_a)
	print("    account: %s; renamed here: %s" % [_summary("Tabs House"), str(_renamed)])
	_check("...the next save replaces the first: “Tabs House” v2 with its bytes, no copy, nothing renamed",
		_sum_of_row("Tabs House") == t2.sha256_text() and _version("Tabs House") == 2
		and not _server.rows.has("Tabs House 2") and _renamed.is_empty())


func _case_a0b() -> void:
	print("\nA0b. a save's answer lost, then another save")
	var s1: String = _titled(_house, "Lost Answer")
	await _save(_a, "Lost Answer", s1)
	var s2: String = _moved(s1, 1)
	_server.lose_next = "Lost Answer"
	await _save(_a, "Lost Answer", s2)
	_check("set up: the second save is kept (v%d) and its answer lost" % _version("Lost Answer"),
		_version("Lost Answer") == 2 and _sum_of_row("Lost Answer") == s2.sha256_text())
	var s3: String = _moved(s2, 2)
	_renamed.clear()
	await _save(_a, "Lost Answer", s3)
	await _look(_a)
	print("    account: %s; record %s" % [_summary("Lost Answer"), _record("Lost Answer")])
	_check("...the third replaces it: v3 with its bytes, no copy, nothing renamed",
		_version("Lost Answer") == 3 and _sum_of_row("Lost Answer") == s3.sha256_text()
		and not _server.rows.has("Lost Answer 2") and _renamed.is_empty())


func _case_a0c() -> void:
	print("\nA0c. two tabs: B's look reads the list before A's save lands, and goes on after A's record reached it")
	var r1: String = _titled(_house, "Two Tabs")
	await _save(_a, "Two Tabs", r1)
	var before: Dictionary = _server.list()
	var r2: String = _moved(r1, 1)
	await _save(_a, "Two Tabs", r2)
	var posts: int = _server.posts
	_server.stale = before
	_renamed.clear()
	await _look(_b)
	await _look(_b)
	print("    account: %s; B sent %d; renamed: %s" % [_summary("Two Tabs"), _server.posts - posts, str(_renamed)])
	_check("...B sends nothing and fetches nothing over A's save: v2 is A's, here A's, no copy",
		_version("Two Tabs") == 2 and _sum_of_row("Two Tabs") == r2.sha256_text()
		and _file("Two Tabs") == r2 and not _server.rows.has("Two Tabs 2") and _server.posts == posts)


func _case_a1() -> void:
	print("\nA1. another device reverts to the first save; this one, on the second, saves offline")
	var first: String = _titled(_house, "Revert Me")
	await _save(_a, "Revert Me", first)
	var second: String = _moved(first, 1)
	await _save(_a, "Revert Me", second)
	var reverted: Dictionary = _server.save("Revert Me", 2, first)
	_check("another device puts the first save back, from v2: v%d" % int(reverted.get("version", 0)),
		int(reverted.get("version", 0)) == 3)
	_server.away = true
	var mine: String = _moved(second, 2)
	await _save(_a, "Revert Me", mine)
	_server.away = false
	_forks["Revert Me 2"] = true
	await _look(_a)
	await _look(_a)
	print("    account: %s" % _summary("Revert Me"))
	_check("...the revert is still with the account, and this one's offline save too (a real fork)",
		_has_sum(first.sha256_text()) and (_has_sum(mine.sha256_text())
		or _has_sum(ModelStore.retitled(mine, "Revert Me 2").sha256_text())))


func _case_a1b() -> void:
	print("\nA1b. another device undoes a change and saves; unchanged here, the old file written back")
	var u1: String = _titled(_house, "Undo Me")
	await _save(_a, "Undo Me", u1)
	var u2: String = _moved(u1, 1)
	await _save(_a, "Undo Me", u2)
	_server.save("Undo Me", 2, u1)
	_write_old_manifest({"models": {}, "deleted": {}})
	await _look(_a)
	await _look(_a)
	print("    account: %s" % _summary("Undo Me"))
	_check("...the account's is the undo, here the undo, and no copy",
		_sum_of_row("Undo Me") == u1.sha256_text() and _file("Undo Me") == u1 and not _server.rows.has("Undo Me 2"))


func _case_a2() -> void:
	print("\nA2. a model made here under the name of one deleted here; another device saves the old one again")
	var fort: String = _titled(_house, "Fort")
	await _save(_a, "Fort", fort)
	_delete(_a, "Fort")
	await _look(_a)
	_check("set up: “Fort” deleted here and with the account", not _server.rows.has("Fort") and not _exists("Fort"))
	var again: Dictionary = _server.save("Fort", 0, fort)
	_check("another device, its “Fort” still open, saves it again: v%d (never v1 again)"
		% int(again.get("version", 0)), int(again.get("version", 0)) == 2)
	var other: String = _titled(_kart, "Fort")
	_forks["Fort 2"] = true
	await _save(_a, "Fort", other)
	await _look(_a)
	print("    account: %s" % _summary("Fort"))
	_check("...both with the account (two different models wanting one name)",
		_has_sum(fort.sha256_text()) and (_has_sum(other.sha256_text())
		or _has_sum(ModelStore.retitled(other, "Fort 2").sha256_text())))


func _case_a3() -> void:
	print("\nA3. a save's answer lost here, and another device builds on that save")
	var l1: String = _titled(_house, "Lost Base")
	await _save(_a, "Lost Base", l1)
	var l2: String = _moved(l1, 1)
	_server.lose_next = "Lost Base"
	await _save(_a, "Lost Base", l2)
	var d3: String = _moved(l2, 2)
	var built: Dictionary = _server.save("Lost Base", 2, d3)
	_check("set up: another device builds on the second save: v%d" % int(built.get("version", 0)),
		int(built.get("version", 0)) == 3)
	_renamed.clear()
	await _look(_a)
	await _look(_a)
	print("    account: %s; renamed here: %s" % [_summary("Lost Base"), str(_renamed)])
	_check("...no copy of a save the account had (no “Lost Base 2”), nothing renamed, here the newer save",
		not _server.rows.has("Lost Base 2") and _renamed.is_empty() and _file("Lost Base") == d3)


func _case_a4() -> void:
	print("\nA4. a delete waiting to go, under another tab's stale writes")
	var doomed: String = _titled(_house, "Gone Model")
	await _save(_a, "Gone Model", doomed)
	var stale_record: String = _record_text("Gone Model")
	_server.away = true
	_delete(_a, "Gone Model")
	await _look(_a)
	var waiting: bool = FileAccess.file_exists(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Gone Model"))
	# Tab B, its copy older: the old shared file whole, and the model's record
	# as it had it (an answer of a send it made before).
	_write_old_manifest({"models": {"Gone Model": {"v": 1, "sum": doomed.sha256_text()}}, "deleted": {}})
	_write_file(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, "Gone Model"), stale_record)
	_server.away = false
	await _look(_a)
	await _look(_b)
	await _look(_a)
	_check("...(waiting: %s) it stays deleted: here %s, with the account %s" % [waiting, _exists("Gone Model"),
		_server.rows.has("Gone Model")], waiting and not _exists("Gone Model") and not _server.rows.has("Gone Model"))


func _case_a5() -> void:
	print("\nA5. two tabs save one model a moment apart: the other's save landed, its file not yet here")
	var r1: String = _titled(_house, "Race")
	await _save(_a, "Race", r1)
	var ra: String = _moved(r1, 1)
	var theirs: Dictionary = _server.save("Race", 1, ra)
	_check("set up: the other tab's save, from v1, is v%d" % int(theirs.get("version", 0)),
		int(theirs.get("version", 0)) == 2)
	var rb: String = _moved(r1, 2)
	_forks["Race 2"] = true
	await _save(_a, "Race", rb)
	await _look(_a)
	print("    account: %s" % _summary("Race"))
	_check("...both with the account (a real fork)", _has_sum(ra.sha256_text())
		and (_has_sum(rb.sha256_text()) or _has_sum(ModelStore.retitled(rb, "Race 2").sha256_text())))


func _case_a6() -> void:
	print("\nA6. a name deleted and saved anew elsewhere while this device was closed")
	var house6: String = _titled(_house, "Fort6")
	await _save(_a, "Fort6", house6)
	var gone6: Dictionary = _server.delete("Fort6", 1)
	var kart6: String = _titled(_kart, "Fort6")
	var new6: Dictionary = _server.save("Fort6", 0, kart6)
	_check("another device deletes it (%s) and saves a new “Fort6”: v%d"
		% [str(gone6.has("deleted")), int(new6.get("version", 0))], int(new6.get("version", 0)) == 2)
	await _look(_a)
	var after: String = _file("Fort6")
	print("    after the look here “Fort6” is the %s" % ("kart" if after == kart6 else "house" if after == house6 else "?"))
	if after == house6:
		await _save(_a, "Fort6", _moved(house6, 1))
		await _look(_a)
	print("    account: %s" % _summary("Fort6"))
	_check("...the other device's new “Fort6” is with the account, and here, no copy",
		_sum_of_row("Fort6") == kart6.sha256_text() and after == kart6 and not _server.rows.has("Fort6 2"))


func _case_a7() -> void:
	print("\nA7. an old delete brought back by a stale copy, the name made again elsewhere")
	var old7: String = _titled(_house, "Shed")
	await _save(_a, "Shed", old7)
	var stale_delete: String = ""
	_delete(_a, "Shed")
	stale_delete = FileAccess.get_file_as_string(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Shed"))
	await _look(_a)
	var new7: String = _titled(_kart, "Shed")
	var made: Dictionary = _server.save("Shed", 0, new7)
	if not stale_delete.is_empty():
		_write_file(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Shed"), stale_delete)
	# And the old shared file's form of it, as a tab of v0.20.5 brings it back.
	_write_old_manifest({"models": {}, "deleted": {"Shed": {"v": 1, "sum": old7.sha256_text()}}})
	await _look(_a)
	await _look(_a)
	print("    made again: v%d; account: %s" % [int(made.get("version", 0)), _summary("Shed")])
	_check("...the newer “Shed” is never deleted by the old delete: with the account, and here",
		_sum_of_row("Shed") == new7.sha256_text() and _file("Shed") == new7)


func _case_a8() -> void:
	print("\nA8. ten models; one record written back from an older copy, and the old shared file")
	var texts: Dictionary = {}
	for n: int in 10:
		var name: String = "Ten-%d" % n
		texts[name] = _titled(_house, name)
		await _save(_a, name, texts[name])
	var older: String = _record_text("Ten-4")
	var newer: String = _moved(texts["Ten-4"], 1)
	await _save(_a, "Ten-4", newer)
	var records: Dictionary = {}
	for name: String in texts:
		records[name] = _record_text(name)
	_write_file(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, "Ten-4"), older)
	_write_old_manifest({"models": {}, "deleted": {}})
	var posts: int = _server.posts
	await _look(_a)
	await _look(_b)
	var untouched: int = 0
	for name: String in texts:
		if name != "Ten-4" and _record_text(name) == records[name]:
			untouched += 1
	var copies: int = 0
	for name: String in _server.rows:
		if name.begins_with("Ten-") and name.contains(" "):
			copies += 1
	print("    untouched %d of 9; sent %d; account Ten 4: v%d" % [untouched, _server.posts - posts, _version("Ten-4")])
	_check("...the other nine records untouched, nothing sent, no copy, “Ten 4” v2 the newer save here and there",
		untouched == 9 and copies == 0 and _version("Ten-4") == 2 and _sum_of_row("Ten-4") == newer.sha256_text()
		and _file("Ten-4") == newer)


func _case_a9() -> void:
	print("\nA9. one save on its way sent by two tabs")
	var p1: String = _titled(_house, "Twice Sent")
	await _save(_a, "Twice Sent", p1)
	var p2: String = _moved(p1, 1)
	_write_model("Twice Sent", p2)
	_saved(_a, "Twice Sent")
	# B sends it, and its answer is lost; then A sends it too.
	_server.lose_next = "Twice Sent"
	await _look(_b)
	await _look(_a)
	await _look(_b)
	print("    account: %s; record %s" % [_summary("Twice Sent"), _record("Twice Sent")])
	_check("...one version (v2), no copy", _version("Twice Sent") == 2
		and _sum_of_row("Twice Sent") == p2.sha256_text() and not _server.rows.has("Twice Sent 2"))


func _case_t2() -> void:
	print("\nT2. tabs_flow's two tabs: A saves the house, C opens it; A deletes a part and saves; C reopens")
	var h1: String = _titled(_house, "Tabs Home")
	await _save(_a, "Tabs Home", h1)
	await _look(_b)
	var before: Dictionary = _server.list()
	var lines: PackedStringArray = h1.split("\n")
	for n: int in range(lines.size() - 1, -1, -1):
		if lines[n].begins_with("1 "):
			lines.remove_at(n)
			break
	var h2: String = "\n".join(lines)
	_write_model("Tabs Home", h2)
	_saved(_a, "Tabs Home")
	# C's look reads the list as A's save goes, A's look after.
	_server.stale = before
	await _look(_b)
	await _look(_a)
	await _look(_b)
	print("    account: %s; parts here %d, saved %d" % [_summary("Tabs Home"), _parts(_file("Tabs Home")), _parts(h2)])
	_check("...C has A's model part for part (%d of %d), the account v2, no copy"
		% [_parts(_file("Tabs Home")), _parts(h2)], _file("Tabs Home") == h2 and _version("Tabs Home") == 2
		and not _server.rows.has("Tabs Home 2"))


func _case_s1() -> void:
	print("\nS1. A deletes a model; B, its copy late (the file still there), writes the model's record from an answer it had")
	var x1: String = _titled(_house, "Late Answer")
	await _save(_a, "Late Answer", x1)
	var answer: String = _record_text("Late Answer")
	_server.away = true
	_delete(_a, "Late Answer")
	_server.away = false
	# B: the delete's file reached it, the model's removal not yet; and it
	# writes the record again (its look's answer), stamped now.
	_write_model("Late Answer", x1)
	var late: Dictionary = JSON.parse_string(answer)
	late["at"] = CloudModels._now_ms() + 1000
	_write_file(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, "Late Answer"), JSON.stringify(late))
	await _look(_b)
	DirAccess.remove_absolute(_path("Late Answer"))
	await _look(_a)
	await _look(_b)
	_check("...the delete goes all the same: here %s, with the account %s" % [_exists("Late Answer"),
		_server.rows.has("Late Answer")], not _exists("Late Answer") and not _server.rows.has("Late Answer"))


func _case_s2() -> void:
	print("\nS2. A deletes a model offline and puts it back (Undo); B still has the delete's file")
	var y1: String = _titled(_house, "Put Back")
	await _save(_a, "Put Back", y1)
	_server.away = true
	_delete(_a, "Put Back")
	var waiting: String = FileAccess.get_file_as_string(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Put Back"))
	_write_model("Put Back", y1)
	_a.call("_put_back_here", "Put Back")
	_server.away = false
	# B: the put back's file and record reached it, the delete's removal not yet.
	_write_file(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Put Back"), waiting)
	await _look(_b)
	await _look(_a)
	_check("...it stays: here %s, with the account %s" % [_exists("Put Back"), _server.rows.has("Put Back")],
		_exists("Put Back") and _server.rows.has("Put Back") and _file("Put Back") == y1)


func _case_s3() -> void:
	print("\nS3. a model another account signed in here had, saved while this one is signed in")
	var z1: String = _titled(_house, "Theirs Only")
	_write_model("Theirs Only", z1)
	_write_file(CloudModels._file_of("someone-else", CloudModels.RECORDS, "Theirs Only"),
		JSON.stringify({"v": 1, "sum": z1.sha256_text(), "at": 0}))
	var z2: String = _moved(z1, 1)
	await _save(_a, "Theirs Only", z2)
	_check("...never sent to this account, and no record of it here", not _server.rows.has("Theirs Only")
		and _record_text("Theirs Only").is_empty())
	DirAccess.remove_absolute(_path("Theirs Only"))
	_a._deleted_here("Theirs Only")


func _case_s4() -> void:
	print("\nS4. a name deleted and made again before versions went on (v1 again), this device asleep")
	_server.lineage = false
	var house4: String = _titled(_house, "Old Lineage")
	await _save(_a, "Old Lineage", house4)
	_server.delete("Old Lineage", 1)
	var kart4: String = _titled(_kart, "Old Lineage")
	var made: Dictionary = _server.save("Old Lineage", 0, kart4)
	_check("set up: made again as v%d, the version this device has" % int(made.get("version", 0)),
		int(made.get("version", 0)) == 1)
	# This device edits the house it has and saves, then deletes it, offline.
	var edit4: String = _moved(house4, 1)
	_forks["Old Lineage 2"] = true
	await _save(_a, "Old Lineage", edit4)
	print("    account: %s" % _summary("Old Lineage"))
	_check("...its edit never replaces the other model: both with the account",
		_has_sum(kart4.sha256_text()) and (_has_sum(edit4.sha256_text())
		or _has_sum(ModelStore.retitled(edit4, "Old Lineage 2").sha256_text())))
	var wipe: String = _titled(_house, "Old Wipe")
	await _save(_a, "Old Wipe", wipe)
	_server.delete("Old Wipe", 1)
	var other: String = _titled(_kart, "Old Wipe")
	_server.save("Old Wipe", 0, other)
	_server.away = true
	_delete(_a, "Old Wipe")
	_server.away = false
	await _look(_a)
	await _look(_a)
	_check("...and its delete of its v1 never deletes the other model's v1: with the account, and here",
		_sum_of_row("Old Wipe") == other.sha256_text() and _file("Old Wipe") == other)
	_server.lineage = true


func _case_s5() -> void:
	print("\nS5. deleted here offline; elsewhere changed, then put back to the very bytes deleted here")
	var r1: String = _titled(_house, "Reverted")
	await _save(_a, "Reverted", r1)
	_server.away = true
	_delete(_a, "Reverted")
	_server.away = false
	_server.save("Reverted", 1, _moved(r1, 1))
	_server.save("Reverted", 2, r1)
	await _look(_a)
	await _look(_a)
	_check("...the save made elsewhere after the delete is kept (v%d), and comes back here" % _version("Reverted"),
		_version("Reverted") == 3 and _file("Reverted") == r1)


func _case_s6() -> void:
	print("\nS6. a new model deleted here while its first save is on its way")
	var f1: String = _titled(_house, "In Flight")
	_write_model("In Flight", f1)
	_saved(_a, "In Flight")
	var before: Dictionary = _server.list()
	_server.lose_next = "In Flight"
	await _look(_a)
	_delete(_a, "In Flight")
	# A list read before the save landed, then the true one.
	_server.stale = before
	await _look(_a)
	var waits: bool = FileAccess.file_exists(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "In Flight"))
	await _look(_a)
	await _look(_b)
	_check("...its delete waits out the list from before (%s) and takes the save that landed: here %s, with the account %s"
		% [waits, _exists("In Flight"), _server.rows.has("In Flight")],
		waits and not _exists("In Flight") and not _server.rows.has("In Flight"))
	var g1: String = _titled(_house, "Late Land")
	_write_model("Late Land", g1)
	_saved(_a, "Late Land")
	# Its request gone out, as _send marks it in the frame it goes.
	var going: Dictionary = _record_dict("Late Land")
	(going["pending"] as Dictionary)["sent"] = true
	_write_file(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, "Late Land"), JSON.stringify(going))
	_delete(_a, "Late Land")
	# Its save reached the account, and the answer comes after the delete.
	var landed: Dictionary = _server.save("Late Land", 0, g1)
	_a._landed("Late Land", g1.sha256_text(), int(landed["version"]))
	var waiting: Dictionary = CloudModels._read(CloudModels._file_of(ACCOUNT, CloudModels.WAITING, "Late Land"))
	_check("...an answer after the delete brings no record back, and tells the delete its version (v%d)"
		% int(waiting.get("v", 0)), _record_text("Late Land").is_empty() and int(waiting.get("v", 0)) == 1)
	await _look(_a)
	_check("...and the delete takes it: with the account %s" % _server.rows.has("Late Land"),
		not _server.rows.has("Late Land") and not _exists("Late Land"))


func _case_s7() -> void:
	print("\nS7. a model deleted, and put back (Undo) while its delete is on its way")
	var u1: String = _titled(_house, "Undo In Flight")
	await _save(_a, "Undo In Flight", u1)
	_delete(_a, "Undo In Flight")
	_server.while_deleting = func() -> void:
		_write_model("Undo In Flight", u1)
		_a.call("_put_back_here", "Undo In Flight")
	await _look(_a)
	await _look(_a)
	await _look(_b)
	_check("...it is here (%s) and with the account again (%s), as it was" % [_exists("Undo In Flight"),
		_server.rows.has("Undo In Flight")], _exists("Undo In Flight") and _server.rows.has("Undo In Flight")
		and _file("Undo In Flight") == u1 and _sum_of_row("Undo In Flight") == u1.sha256_text())


func _case_o1() -> void:
	print("\nO1. the save's record for Orthanc (663 KB) is written in the save's own frame: how long it takes")
	var text: String = _titled(FileAccess.get_file_as_string("res://models/orthanc.ldr"), "Orthanc Here")
	_write_model("Orthanc Here", text)
	var start: int = Time.get_ticks_usec()
	_a._saved_here(_path("Orthanc Here"))
	var spent: float = (Time.get_ticks_usec() - start) / 1000.0
	var pending: Variant = _record_dict("Orthanc Here").get("pending")
	print("    %.1f ms" % spent)
	_check("...its pending is the file's sum, in %.1f ms (under 16)" % spent, pending is Dictionary
		and str((pending as Dictionary).get("sum", "")) == text.sha256_text() and spent < 16.0)
	await _look(_a)


func _case_e0() -> void:
	print("\nE0. the list says ended: null (it could not be read): nothing deleted here")
	var e1: String = _titled(_house, "Not Known")
	await _save(_a, "Not Known", e1)
	_server.delete("Not Known", 1)
	_server.unread = true
	await _look(_a)
	var kept: bool = _exists("Not Known")
	_server.unread = false
	await _look(_a)
	_check("...kept while not known (%s), deleted on the account's word after (%s)" % [kept, not _exists("Not Known")],
		kept and not _exists("Not Known"))


func _case_m1() -> void:
	print("\nM1. a v0.20.5 tab beside: it saves, this build's tab looks")
	var old: Node = _old_tab()
	if old == null:
		return
	var o1: String = _titled(_house, "Old Saves")
	await _old_save(old, "Old Saves", o1)
	var o2: String = _moved(o1, 1)
	await _old_save(old, "Old Saves", o2)
	var posts: int = _server.posts
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	print("    account: %s; record %s" % [_summary("Old Saves"), _record("Old Saves")])
	_check("...v2 the old tab's, no copy, this build's record of it v2",
		_version("Old Saves") == 2 and not _server.rows.has("Old Saves 2")
		and int(_record_dict("Old Saves").get("v", 0)) == 2 and _server.posts == posts)
	old.free()


func _case_m2() -> void:
	print("\nM2. a v0.20.5 tab beside: this build's tab saves twice, the old tab looks between")
	var old: Node = _old_tab()
	if old == null:
		return
	var n1: String = _titled(_house, "New Saves")
	await _save(_a, "New Saves", n1)
	await _old_look(old)
	var n2: String = _moved(n1, 1)
	await _save(_a, "New Saves", n2)
	await _old_look(old)
	await _look(_a)
	print("    account: %s" % _summary("New Saves"))
	_check("...v2 this build's save, no copy", _version("New Saves") == 2
		and _sum_of_row("New Saves") == n2.sha256_text() and not _server.rows.has("New Saves 2"))
	old.free()


func _case_m3() -> void:
	print("\nM3. a v0.20.5 tab deletes a model offline; this build's tab, online, looks")
	var old: Node = _old_tab()
	if old == null:
		return
	var d1: String = _titled(_house, "Old Deletes")
	await _save(_a, "Old Deletes", d1)
	await _old_look(old)
	_server.away = true
	DirAccess.remove_absolute(_path("Old Deletes"))
	old.call("_deleted_here", "Old Deletes")
	await _old_look(old)
	_server.away = false
	await _look(_a)
	await _look(_a)
	# Accepted (round 3): this build never reads the old tab's file, so the
	# old tab's delete may come back here once, nothing lost.
	_check("...(accepted: it may come back here once) nothing lost: here %s, with the account %s"
		% [_exists("Old Deletes"), _server.rows.has("Old Deletes")], _exists("Old Deletes") or _server.rows.has("Old Deletes"))
	await _old_look(old)
	await _look(_a)
	await _look(_a)
	_check("...and with the old tab back online, still nothing lost (here %s, with the account %s)"
		% [_exists("Old Deletes"), _server.rows.has("Old Deletes")], _file("Old Deletes") == d1
		or _sum_of_row("Old Deletes") == d1.sha256_text() or not _has_sum(d1.sha256_text()) and not _exists("Old Deletes"))
	old.free()


func _case_m4() -> void:
	print("\nM4. a v0.20.5 tab deletes a model, its file gone here before its delete is sent")
	var old: Node = _old_tab()
	if old == null:
		return
	var d1: String = _titled(_house, "Quick Delete")
	await _save(_a, "Quick Delete", d1)
	await _old_look(old)
	DirAccess.remove_absolute(_path("Quick Delete"))
	old.call("_deleted_here", "Quick Delete")
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	# Accepted (round 3): it may come back here once; the old tab's delete,
	# sent, then takes it everywhere.
	_check("...(accepted: it may come back once) nothing lost: here %s, with the account %s"
		% [_exists("Quick Delete"), _server.rows.has("Quick Delete")], _file("Quick Delete") == d1
		or _sum_of_row("Quick Delete") == d1.sha256_text() or (not _exists("Quick Delete")
		and not _server.rows.has("Quick Delete")))
	old.free()


func _case_m5() -> void:
	print("\nM5. this build's tab deletes a model; a v0.20.5 tab looks before the delete is sent")
	var old: Node = _old_tab()
	if old == null:
		return
	var d1: String = _titled(_house, "New Deletes")
	await _save(_a, "New Deletes", d1)
	await _old_look(old)
	_delete(_a, "New Deletes")
	await _old_look(old)
	await _look(_a)
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	# Accepted (round 3): the old tab fetched it back before the delete went,
	# so it may come back once; nothing is lost either way.
	_check("...(accepted: it may come back once) nothing lost: here %s, with the account %s" % [_exists("New Deletes"),
		_server.rows.has("New Deletes")], (not _exists("New Deletes") and not _server.rows.has("New Deletes"))
		or _file("New Deletes") == d1 or _sum_of_row("New Deletes") == d1.sha256_text())
	old.free()


func _case_m6() -> void:
	print("\nM6. a v0.20.5 tab and this build's both save one model from v1")
	var old: Node = _old_tab()
	if old == null:
		return
	var b1: String = _titled(_house, "Both Edit")
	await _save(_a, "Both Edit", b1)
	await _old_look(old)
	var mine: String = _moved(b1, 1)
	var theirs: String = _moved(b1, 2)
	_server.away = true
	await _save(_a, "Both Edit", mine)
	_write_model("Both Edit", theirs)
	old.get("_sums").erase(_path("Both Edit"))
	_server.away = false
	_forks["Both Edit 2"] = true
	await _old_look(old)
	await _look(_a)
	print("    account: %s" % _summary("Both Edit"))
	_check("...the save the file holds is with the account (the other was written over in the shared file, "
		+ "as two tabs of one build do), nothing deleted", _has_sum(theirs.sha256_text())
		or _has_sum(ModelStore.retitled(theirs, "Both Edit 2").sha256_text()))
	old.free()


func _case_m7() -> void:
	print("\nM7. a v0.20.5 tab writes its shared file from an older copy (it drops entries), then saves")
	var old: Node = _old_tab()
	if old == null:
		return
	var k1: String = _titled(_house, "Old Drop")
	await _save(_a, "Old Drop", k1)
	await _old_look(old)
	var path: String = CloudModels.MANIFEST + ACCOUNT + ".json"
	var with_it: Dictionary = CloudModels._manifest_of(FileAccess.get_file_as_string(path))
	(with_it["models"] as Dictionary).erase("Old Drop")
	_write_old_manifest(with_it)
	var k2: String = _moved(k1, 1)
	_forks["Old Drop 2"] = true
	await _old_save(old, "Old Drop", k2)
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	print("    account: %s" % _summary("Old Drop"))
	_check("...the old tab's save is with the account (at most a copy), the first save too, nothing lost",
		_has_sum(k2.sha256_text()) or _has_sum(ModelStore.retitled(k2, "Old Drop 2").sha256_text()))
	old.free()


func _case_m8() -> void:
	print("\nM8. a v0.20.5 tab deletes a model offline and puts it back (Undo); this build's tab looks between")
	var old: Node = _old_tab()
	if old == null:
		return
	var u1: String = _titled(_house, "Old Undo")
	await _save(_a, "Old Undo", u1)
	await _old_look(old)
	_server.away = true
	DirAccess.remove_absolute(_path("Old Undo"))
	old.call("_deleted_here", "Old Undo")
	_server.away = false
	_write_model("Old Undo", u1)
	old.call("_put_back_here", "Old Undo")
	await _look(_a)
	await _old_look(old)
	await _look(_a)
	_check("...it is here (%s) and with the account (%s)" % [_exists("Old Undo"), _server.rows.has("Old Undo")],
		_exists("Old Undo") and _server.rows.has("Old Undo") and _file("Old Undo") == u1)
	old.free()


func _case_mig() -> void:
	print("\nMIG. the old shared file of 50 models and 3 waiting deletes, moved into one record a model")
	var path: String = CloudModels.MANIFEST + ACCOUNT + ".json"
	var manifest: Dictionary = {"models": {}, "deleted": {}}
	for n: int in 50:
		var name: String = "Moved-%d" % n
		var text: String = _titled(_house, name)
		_write_model(name, text)
		var kept: Dictionary = _server.save(name, 0, text)
		manifest["models"][name] = {"v": int(kept["version"]), "sum": text.sha256_text()}
	for n: int in 3:
		var name: String = "Moved-gone-%d" % n
		var text: String = _titled(_kart, name)
		var kept: Dictionary = _server.save(name, 0, text)
		manifest["deleted"][name] = {"v": int(kept["version"]), "sum": text.sha256_text()}
	var bytes: String = JSON.stringify(manifest)
	_write_file(path, bytes)
	CloudModels.migrate_dry = true
	var dry: Tab = _tab()
	dry._migrate_all()
	CloudModels.migrate_dry = false
	_check("a dry run counts %s and writes nothing" % str(dry.migrated), int(dry.migrated.get("models", 0)) == 50
		and int(dry.migrated.get("deleted", 0)) == 3 and not DirAccess.dir_exists_absolute(CloudModels._folder_of(ACCOUNT)))
	var tab: Tab = _tab()
	tab._migrate_all()
	var records: Dictionary = CloudModels.records_of(ACCOUNT)
	var matched: int = 0
	for name: String in manifest["models"]:
		var one: Dictionary = (records["models"] as Dictionary).get(name, {})
		if int(one.get("v", -1)) == int(manifest["models"][name]["v"]) and str(one.get("sum", "")) == str(manifest["models"][name]["sum"]):
			matched += 1
	var waiting: int = 0
	for name: String in manifest["deleted"]:
		if int(((records["deleted"] as Dictionary).get(name, {}) as Dictionary).get("v", -1)) == int(manifest["deleted"][name]["v"]):
			waiting += 1
	_check("moved: %d of 50 records match, %d of 3 deletes wait, %s" % [matched, waiting, str(tab.migrated)],
		matched == 50 and waiting == 3 and int(tab.migrated.get("mismatched", -1)) == 0
		and not CloudModels._marks(ACCOUNT).is_empty())
	_check("the old file is byte for byte as it was", FileAccess.get_file_as_string(path) == bytes)
	var again: Tab = _tab()
	var snapshot: Dictionary = CloudModels.records_of(ACCOUNT)
	again._migrate_all()
	_check("a second run changes nothing", CloudModels.records_of(ACCOUNT) == snapshot)
	# A rollback: v0.20.5 reads its old file after the move, before this build looks.
	var old: Node = _old_tab()
	if old != null:
		var rows: int = _server.rows.size()
		await _old_look(old)
		var kept_all: bool = true
		for name: String in manifest["models"]:
			kept_all = kept_all and _exists(name) and _server.rows.has(name)
		_check("v0.20.5 reading the old file after the move loses nothing and copies nothing (%d rows, were %d)"
			% [_server.rows.size(), rows], kept_all and _server.rows.size() <= rows)
		old.free()
	await _look(_a)
	var gone: int = 0
	for name: String in manifest["deleted"]:
		gone += 0 if _server.rows.has(name) else 1
	var models_kept: bool = true
	for name: String in manifest["models"]:
		models_kept = models_kept and _exists(name) and _server.rows.has(name)
	_check("this build's look after: the 3 deletes gone from the account (%d), the 50 here and there" % gone,
		gone == 3 and models_kept)


# -- Steps ------------------------------------------------------------------


## Saved here as Save writes the file, then the record as kept_save writes
## it in the same frame, then the look the save asks for.
func _save(tab: Node, name: String, text: String) -> void:
	_write_model(name, text)
	_saved(tab, name)
	await _look(tab)


## What kept_save does in [param tab] for the model called [param name]: this
## build's writes the save's record; v0.20.5's forgets the file's sum.
func _saved(tab: Node, name: String) -> void:
	if tab is Tab:
		(tab as Tab)._saved_here(_path(name))
	else:
		tab.get("_sums").erase(_path(name))


func _old_save(old: Node, name: String, text: String) -> void:
	_write_model(name, text)
	old.get("_sums").erase(_path(name))
	await _old_look(old)


func _look(tab: Node) -> void:
	await tab.call("_sync_once")


func _old_look(old: Node) -> void:
	await old.call("_sync_once")


## Deleted here, as File › Open deletes one (ModelStore.delete_saved, then
## its removed_save).
func _delete(tab: Node, name: String) -> void:
	DirAccess.remove_absolute(_path(name))
	tab.call("_deleted_here", name)


func _write_model(name: String, text: String) -> void:
	_write_file(_path(name), text)


func _write_file(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The old shared file of the account, written whole as a tab of v0.20.5
## writes it.
func _write_old_manifest(manifest: Dictionary) -> void:
	_write_file(CloudModels.MANIFEST + ACCOUNT + ".json", JSON.stringify(manifest))


static func _path(name: String) -> String:
	return ModelStore.SAVE_DIR + name + ".ldr"


static func _titled(text: String, name: String) -> String:
	return "0 " + name + text.substr(text.find("\n"))


## [param text] with its [param n]th placing line's colour changed: a change
## of the same length, as a person's often is.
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


static func _parts(text: String) -> int:
	var count: int = 0
	for line: String in text.split("\n"):
		count += 1 if line.begins_with("1 ") else 0
	return count


func _exists(name: String) -> bool:
	return FileAccess.file_exists(_path(name))


func _file(name: String) -> String:
	return FileAccess.get_file_as_string(_path(name)) if _exists(name) else ""


func _record_text(name: String) -> String:
	var path: String = CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, name)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _record_dict(name: String) -> Dictionary:
	return CloudModels._read(CloudModels._file_of(ACCOUNT, CloudModels.RECORDS, name))


func _record(name: String) -> String:
	var one: Dictionary = _record_dict(name)
	return "{v%d %s%s}" % [int(one.get("v", 0)), str(one.get("sum", "")).left(8),
		" pending" if one.has("pending") else ""]


func _version(name: String) -> int:
	return int((_server.rows.get(name, {}) as Dictionary).get("version", 0))


func _sum_of_row(name: String) -> String:
	return str((_server.rows.get(name, {}) as Dictionary).get("sum", ""))


func _has_sum(sum: String) -> bool:
	for name: String in _server.rows:
		if str(_server.rows[name]["sum"]) == sum:
			return true
	return false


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
