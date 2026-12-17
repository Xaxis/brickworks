## A signed-in person's saved models, kept with their account as well as in
## this browser or on this computer (api/models.js,
## supabase/account_models.sql; walk180's A4, 2026-10-23).
##
## On the web a saved model was in the site's storage in that browser and
## nowhere else: another device or browser had none of them, and a browser
## that cleared the site's storage took them. Mecabricks keeps every model
## with the account. Now, signed in, each save is sent to the account once
## it is made, and every browser and desktop app the person signs in to
## puts the account's models in File, Open, beside the ones it has. Its own
## copy is kept as it always was (ModelStore), so the app works as before
## offline and signed out; a save made then is sent at the next sign-in.
## The desktop app keeps its models in step the same way (lib219,
## 2026-10-24): a model saved in a browser is in its Open, and one saved in
## it is in every browser's.
##
## In step ([method sync]): asked as somebody signs in, after each save,
## when the window is come back to, and every few minutes. The account's
## list says each model's version and the sum of its file, and what this
## browser last had of each from the account is kept beside its models,
## one small file a model (a record, below), so:
##
##   a model here that the account has as it is      nothing to do
##   one here changed since the account had it      sent, from that version
##   one the account has newer, unchanged here      fetched over it
##   one only the account has                       fetched
##   one here the account never had                 sent, as new
##   one the account says it deleted (its list's    deleted here too
##     ended), unchanged here
##   one the account deleted, changed here since    kept: sent as new
##   one deleted here                                deleted with the
##                                                    account, from the
##                                                    version it had
##
## Never a save lost to another. A save is sent with the version it was
## made from, and only a save of the version there replaces it; one made
## from an older version, in another browser or device, is kept beside it
## by the account under a name of its own ("Castle 2"). This browser's
## copy then takes that name too, the model on the baseplate with it, the
## account's model comes here under its own, and both are in Open.
## Nothing is fetched over a model changed here and not sent.
##
## Nor a save lost to a delete. A delete is sent with the version deleted,
## and the account deletes only that one: a newer save, from another
## browser, is kept and comes back here as a saved model. And a model
## changed here after another browser deleted it is sent again as new. A
## delete made offline or signed out waits in a file of its own for each
## account that had the model, and is sent at the next look, so a model
## deleted is never fetched back unasked. A rename is a delete of the old
## name and a save under the new; another browser with the old name open
## has it called the new one (its file, renamed, is the new one's).
##
## One record a model (clouddesign, 2026-12-17). Until then what this
## browser had of the account was one file, user://cloud/<account>.json,
## which every tab wrote whole from its own copy; shell.html copies a file
## to the other tabs 1 to 52 s after it is stored, so a tab's write dropped
## another's newest entry. The next save of that model went as new and was
## kept beside ("Tabs House 2", tabs_flow's "70 of 69"); a waiting delete
## dropped so was undone. Now, per account, user://cloud/<account>/:
##
##   models/<name>.json   {v, sum}: the account's version v has these bytes,
##                        and the file here was last those. While a save is
##                        on its way, pending {sum, base, from}: written in
##                        the same frame as the model's file (ModelStore's
##                        kept_save), before any request, so the file and the
##                        version it was made from reach another tab in one
##                        copy, and an answer lost on the way leaves the fact
##                        behind rather than a hole
##   deleted/<name>.json  a delete waiting to go, its own file: writing a
##                        model's record never touches it
##   migrated             the old file's sum when it was moved here
##
## Only a tab that acts on a model writes that model's record, so a stale
## write can reach only the model both tabs were working on. And a model
## here is deleted only on the account's word: its list's ended, at or past
## the version this browser had, with the file unchanged since. A model
## merely missing from a list is looked at again; ended: null (the account
## could not say just now) is not known, never "deleted". Where the list has
## no ended at all (a deployment before account_model_lineage.sql), a model
## missing from it counts as deleted, as before.
##
## The old file is moved here once, per account, read back and compared
## before migrated is written, and never changed or deleted, so a build
## before this one still reads it. A tab of that build open beside this one
## after a deploy goes on writing it until it reloads: a model only it has
## a record of is read from it, and a delete it is waiting to send is never
## fetched back here, and sent from here too ([method _old_of]).
##
## A model of another account signed in in this browser before is never
## sent to this one: what each account has had here is in its own folder.
##
## Off for a run nobody is sitting at ([member keeps]). The one test
## account every browser flow signs in as is kept out by the deployment
## (api/models.js), which answers it as one without the table does: a list
## that says off.
class_name CloudModels
extends Node

const MANIFEST := "user://cloud/"
## Within an account's folder ([method _folder_of]): its records, its
## waiting deletes, and the marks of the copies of its old file moved here.
const RECORDS := "models/"
const WAITING := "deleted/"
const MIGRATED := "migrated/"
## Written after a record is removed: on the web a file written is what
## makes the browser store user:// again, the removal with it.
const STAMP := "stamp"
## How often to look again while signed in, and how soon after a return to
## the window: another device's save is here within this.
const EVERY := 300.0
const AGAIN_AFTER_MS := 20000
## Most a model fetched may come to, as api/models.js keeps them.
const MOST_RAW := 32 * 1024 * 1024
## How full the account is when Save says so: of its models, or of its bytes.
const NEAR := 0.9

var account: Account
var store: ModelStore
## Whether this run keeps the person's models with their account: off for a
## probe, a command-line run and a shared model's viewer, as Account.keeps.
var keeps: bool = true
## A check's dry run of the move from the old file: counted, nothing written
## (page_state's migrated, with dry).
static var migrate_dry: bool = false

## Something to tell the person, on the status bar.
signal said(text: String)
## The model called [param from] here is called [param to] now: a save of
## it made from an older version than the account's, kept beside that one;
## or a rename made elsewhere.
signal kept_as(from: String, to: String)
## The saved model called [param name] was deleted in another browser or on
## another device, and so here.
signal deleted_elsewhere(name: String)
## The account is full or nearly, said after a save: [param words] say
## how full, plainly, for an offer to delete old models (AccountFullOffer);
## [param pro] is where Pro is when it is the plan that is full, else "".
signal short_of_room(words: String, pro: String)
## A look at the account ended, its models here as it keeps them: [member
## newest] names the one saved last. Or it ended with none of them, and
## [member state] says why: the account keeps none here ("not_here") or could
## not be reached ("away"). Told either way: the studio's first screen waits
## for the look (Main._maybe_start), and with only the kept models' look
## telling it, a list answered "off" (the checks' shared account, every time)
## after the account's last change left Welcome back waiting for good
## (rel-m460, rel-m466: never up in 5 to 8 minutes).
signal looked
## The account's list answered, before any model is fetched: [member newest]
## says already whether it keeps any (the studio's first screen, StudioStart).
signal list_answered

## The account's model saved last, as its list said at the last look; ""
## when it keeps none. What a returning person opens on (Main._open_theirs).
var newest: String = ""
## The account's models as its list last said, newest first: {name, parts,
## saved_at, ...} (api/models.js), before any is fetched (StudioStart's
## Continue on a device they have not come to yet).
var account_list: Array = []
## How the last look went: "" not yet, "off", "kept" (in step with the
## account), "away" (could not reach it), "not_here" (this deployment keeps
## no models: account_models.sql not applied).
var state: String = ""
## The models the account refused, by name, and why in words.
var refused: Dictionary = {}
## How much the account keeps, as its list last said: {models, bytes,
## most_models, most_bytes}, bytes left out by a deployment without
## account_models_delete.sql, and both totals by a plan that keeps any
## number (Pro, api/models.js).
var room: Dictionary = {}
## The plan's words when it keeps no more models (Free keeps 25: the
## deployment's, api/models.js full "plan"), and where Pro is.
var plan_words: String = ""
var pro_page: String = ""
## Whether the models here are all kept with the account too, as the last
## look found.
static var keeping: bool = false
## How the models here stand with the account, for what StorageKeep says of
## them in Account and whether it warns: "out" (signed out, or a run that
## keeps none), "looking" (signed in, not yet looked), "kept" (all of them),
## "full" (all but those it had no room for), "refused" (all but some it
## would not take), "offline", "away" (it could not be reached), "none" (this
## deployment keeps no models). Each said true in every one, where "Your
## account keeps no copy" was said of a full account that had all but two.
static var standing: String = "out"
## How many models here the account would not take, for "full" and "refused".
static var left_out: int = 0

var _syncing: bool = false
var _again: bool = false
var _looked_at: int = -1000000
var _clock: Timer
## A save was made since the last look: that look says whether the account
## is near full ([signal short_of_room]).
var _saved: bool = false
## What the last look did, for a browser check: {sent, fetched, names,
## deleted, waiting}, names those of the account's models this browser has.
var last: Dictionary = {}
## Each saved model's sum as last read, by path: [modified, size, sum,
## when read]. A look reads only the files changed since; a person with a
## hundred models hashed them all every few minutes. Trusted only for a file
## last changed a second or more before it was read (git's racy-clean rule):
## a same-length edit in the same second has the same time and size.
var _sums: Dictionary = {}
## The old file of the account signed in, as a tab of an older build has
## written it since it was moved here: {models, deleted}; {} when none has
## ([method _old_of]). Read at each look and save.
var _old: Dictionary = {}
## The old file's sum last said to have moved, so the log says it once.
var _old_told: String = ""
## Accounts whose old file was looked at this run ([method _migrate_all]).
var _migrated_now: Dictionary = {}
## How the move from the old file went for the account signed in: {models,
## deleted, mismatched} (and dry for a dry run), for the checks.
var migrated: Dictionary = {}
## How long the last save's record took in the save's own frame, in ms (a
## browser check of a big model's save, page_state's save_ms).
var save_ms: float = 0.0


func _ready() -> void:
	_clock = Timer.new()
	_clock.wait_time = EVERY
	_clock.autostart = true
	_clock.timeout.connect(sync)
	add_child(_clock)
	if account != null:
		account.changed.connect(_on_account)
	if store != null:
		store.kept_save.connect(func(path: String) -> void:
			var at: int = Time.get_ticks_usec()
			_saved_here(path)
			save_ms = (Time.get_ticks_usec() - at) / 1000.0
			_saved = true
			sync())
		store.removed_save.connect(func(name: String) -> void:
			_deleted_here(name)
			sync())
		# A rename is the old name deleted and the new one saved, as new.
		store.renamed_save.connect(func(from: String, _to: String) -> void:
			_deleted_here(from)
			sync())
		store.put_back_save.connect(func(name: String) -> void:
			_put_back_here(name)
			sync())
	_on_account()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN) \
			and Time.get_ticks_msec() - _looked_at > AGAIN_AFTER_MS:
		sync()


func _on_account() -> void:
	_adopt_links()
	if not _on():
		keeping = false
		standing = "offline" if keeps and account != null and account.signed_in() \
			and account.offline else "out"
		if account != null and account.state != Account.State.CHECKING:
			state = "off"
		return
	if state != "kept" and state != "":
		state = ""
	if standing == "out" or standing == "offline":
		standing = "looking"
	sync()


## The account adopted, once a sign-in, the links this browser shared with no
## account (uxfixW, api/share.js ?op=adopt): their owner is the account from
## now, in its My models, and the next Share of each updates it. Asked only
## where this browser ever shared one (SharedModels.has_claim_key), as the
## models kept on the device go up to it at sign-in. [member adopted]: the
## links adopted at the last sign-in, for a check.
var adopted: Array = []
var _adopted_for: String = ""


func _adopt_links() -> void:
	if account == null or not account.signed_in() or account.offline or account.user_id.is_empty():
		return
	if _adopted_for == account.user_id:
		return
	var claim: String = SharedModels.has_claim_key()
	if claim.is_empty():
		return
	_adopted_for = account.user_id
	var answer: Dictionary = await _ask("POST", "/api/share?op=adopt", JSON.stringify({"claim": claim}))
	if int(answer["code"]) != 200 or not answer["body"] is Dictionary:
		# Asked again at the next sign-in or renewal.
		_adopted_for = ""
		return
	adopted = (answer["body"] as Dictionary).get("adopted", []) if (answer["body"] as Dictionary).get("adopted") is Array \
		else []
	if not adopted.is_empty():
		said.emit(tr("Your shared link is in your account now.") if adopted.size() == 1
			else tr("Your %d shared links are in your account now.") % adopted.size())


## Whether models are kept with the account here and now.
func _on() -> bool:
	if not keeps or account == null or store == null:
		return false
	return account.signed_in() and not account.offline and not account.user_id.is_empty()


## Bring this browser's models and the account's into step. Safe to call at
## any time: a call while one is going makes it look again when it ends.
func sync() -> void:
	if not _on():
		return
	if _syncing:
		_again = true
		return
	_syncing = true
	while true:
		_again = false
		_looked_at = Time.get_ticks_msec()
		await _sync_once()
		if not _again or not _on():
			break
	_syncing = false


func _sync_once() -> void:
	var listed: Dictionary = await _ask("GET", "/api/models")
	if int(listed["code"]) != 200 or not listed["body"] is Dictionary \
			or not (listed["body"] as Dictionary).get("models") is Array:
		state = "not_here" if int(listed["code"]) == 503 else "away"
		keeping = false
		standing = "none" if state == "not_here" else "away"
		looked.emit()
		return
	# This deployment keeps no models for this account (api/models.js off).
	if (listed["body"] as Dictionary).get("off") is String:
		state = "not_here"
		keeping = false
		standing = "none"
		looked.emit()
		return
	var there: Dictionary = {}
	# Listed the one saved last first (api/models.js).
	newest = ""
	account_list = []
	for one: Variant in (listed["body"] as Dictionary)["models"]:
		if one is Dictionary and fits(str((one as Dictionary).get("name", ""))):
			there[str(one["name"])] = one
			account_list.append(one)
			if newest.is_empty():
				newest = str(one["name"])
	var kept: Variant = (listed["body"] as Dictionary).get("kept")
	room = kept if kept is Dictionary else {}
	list_answered.emit()
	# What the account says it deleted, by name and the last version deleted
	# (account_model_lineage.sql): its word for a delete here. A list without
	# it is a deployment from before, whose rule is read as before (absent is
	# deleted); null is the account not able to say just now: no delete here.
	var legacy: bool = not (listed["body"] as Dictionary).has("ended")
	var ended: Dictionary = {}
	var ended_known: bool = (listed["body"] as Dictionary).get("ended") is Array
	if ended_known:
		for one: Variant in (listed["body"] as Dictionary)["ended"]:
			if one is Dictionary:
				var gone: String = str((one as Dictionary).get("name", ""))
				ended[gone] = maxi(int(ended.get(gone, 0)), int((one as Dictionary).get("version", 0)))
	_migrate_all()
	_old = _old_of(account.user_id)
	var sent: int = 0
	var fetched: int = 0
	var gone_here: int = 0
	var trouble: bool = false
	var away: bool = false
	# Deleted here first: the account deletes each as it was, unless it was
	# saved since elsewhere, and then it comes back here below.
	for name: String in _waiting_names(account.user_id):
		var waiting: Dictionary = _read(_file_of(account.user_id, WAITING, name))
		if waiting.is_empty():
			continue
		var mine: Dictionary = _own_record(name)
		# Put back since, in another tab (Undo): its record says it puts back
		# this very delete, and its file is here. The delete's removal
		# reaches this tab after the file and the record do. Any other record
		# beside a delete (an answer another tab had, written late) is not.
		if not mine.is_empty() and int(mine.get("back", -1)) == int(waiting.get("at", -2)) \
				and FileAccess.file_exists(_path(name)):
			_drop(_file_of(account.user_id, WAITING, name))
			continue
		var on_way: Variant = waiting.get("pending")
		if on_way is Dictionary and not bool((on_way as Dictionary).get("sent", false)):
			# A save of it never sent: nothing of it can be with the account.
			waiting.erase("pending")
			on_way = null
			_write(_file_of(account.user_id, WAITING, name), JSON.stringify(waiting))
		if not there.has(name):
			# Nothing to delete now. A save of it sent with its answer not yet
			# back may still land: the delete waits for that save alone (a
			# model made again under the name goes meanwhile), an hour at most.
			if on_way is Dictionary and _now_ms() - int((on_way as Dictionary).get("at", 0)) < 3600000:
				if int(waiting.get("v", 0)) > 0:
					waiting["v"] = 0
					waiting["sum"] = ""
					_write(_file_of(account.user_id, WAITING, name), JSON.stringify(waiting))
			else:
				_drop(_file_of(account.user_id, WAITING, name))
				_old_entry(name, null, {})
			continue
		var theirs: Dictionary = there[name]
		var version: int = _deleted_version(waiting, theirs)
		if version < 1:
			# Never with the account as far as this browser knows, and the
			# model it has under the name is not the one deleted here.
			_drop(_file_of(account.user_id, WAITING, name))
			_old_entry(name, null, {})
			continue
		var reply: Dictionary = await _ask("DELETE", "/api/models?name=%s&version=%d" % [name.uri_encode(), version])
		var body: Variant = reply["body"]
		if int(reply["code"]) != 200 or not body is Dictionary:
			# Asked again at the next look; until then not fetched back.
			trouble = trouble or int(reply["code"]) != 503
			continue
		# Changed while the delete was on its way (put back, or told the
		# version its save landed as): left for the next look as it is now.
		if _read(_file_of(account.user_id, WAITING, name)) == waiting:
			_drop(_file_of(account.user_id, WAITING, name))
			_old_entry(name, null, {})
		if (body as Dictionary).has("kept"):
			said.emit("“%s” was saved elsewhere after it was deleted here: kept in File › Open" % name)
		else:
			there.erase(name)
	# A tab of an older build open beside this one deleted it: its old file
	# says so, and the account's model is the one this browser had. Not
	# fetched back, and its delete sent from here too (that tab may be
	# offline, or closed before it could).
	var held: Dictionary = {}
	var old_waiting: Dictionary = _old.get("deleted", {}) if _old.get("deleted") is Dictionary else {}
	for name: String in old_waiting:
		if not there.has(name) or FileAccess.file_exists(_path(name)) \
				or FileAccess.file_exists(_file_of(account.user_id, WAITING, name)):
			continue
		var theirs: Dictionary = there[name]
		var said_gone: Dictionary = old_waiting[name] if old_waiting[name] is Dictionary else {}
		var mine: Dictionary = _own_record(name)
		if not (_is_row(said_gone, theirs) or _is_row(mine, theirs)):
			continue
		held[name] = true
		var reply: Dictionary = await _ask("DELETE", "/api/models?name=%s&version=%d"
			% [name.uri_encode(), int(theirs.get("version", 0))])
		if int(reply["code"]) != 200 or not reply["body"] is Dictionary:
			trouble = trouble or int(reply["code"]) != 503
			continue
		# Its record dropped only as it was when the delete went: a save of it
		# made meanwhile is a change made here, and stays.
		if _own_record(name) == mine and not FileAccess.file_exists(_path(name)):
			_drop(_file_of(account.user_id, RECORDS, name))
		if (reply["body"] as Dictionary).has("kept"):
			held.erase(name)
		else:
			there.erase(name)
	# What is here: sent where it changed, fetched over where only the
	# account's changed, deleted where the account deleted it.
	for name: String in _local_names():
		# Made again under the name of one deleted here whose delete has not
		# gone yet: sent once the account has no row of that name (the delete
		# then takes only what the old save on its way lands as, by its sum),
		# never beside the one deleted.
		if there.has(name) and FileAccess.file_exists(_file_of(account.user_id, WAITING, name)):
			continue
		var path: String = _path(name)
		var sum: String = _sum_of(path)
		var had: Dictionary = _record_of(name)
		var pending: Dictionary = had.get("pending", {}) if had.get("pending") is Dictionary else {}
		var theirs: Dictionary = there.get(name, {})
		var had_v: int = int(had.get("v", 0))
		if not theirs.is_empty() and str(theirs.get("sum", "")) == sum:
			if had_v != int(theirs["version"]) or str(had.get("sum", "")) != sum or not pending.is_empty() \
					or had.has("beside") or had.has("old"):
				_keep_record(name, {"v": int(theirs["version"]), "sum": sum})
			continue
		# Kept beside under a name of its own from here (_send): the
		# account's model of this name comes over this copy.
		if had.get("beside") is Dictionary and str((had["beside"] as Dictionary).get("sum", "")) == sum:
			if not theirs.is_empty():
				var got_back: int = await _fetch_model(name, sum)
				fetched += maxi(got_back, 0)
				trouble = trouble or got_back < 0
				away = got_back == AWAY
				if away:
					break
			continue
		var unchanged: bool = had_v > 0 and str(had.get("sum", "")) == sum and pending.is_empty()
		if unchanged:
			if not theirs.is_empty():
				if int(theirs["version"]) > had_v:
					var got: int = await _fetch_model(name, sum)
					fetched += maxi(got, 0)
					trouble = trouble or got < 0
					away = got == AWAY
					if away:
						break
					continue
				# An older version: a list read before a save landed that
				# another tab has the answer of already. Looked at again.
				if int(theirs["version"]) < had_v:
					continue
				# The very version this browser had, with other bytes: not its
				# model (a name deleted and made again before versions went
				# on, 2026-12-17). Neither is taken for the other: this one is
				# sent as new, so kept beside.
				had = {}
				had_v = 0
			elif legacy:
				gone_here += 1 if await _gone_elsewhere(name, there) else 0
				continue
			elif ended_known and int(ended.get(name, 0)) >= had_v:
				gone_here += 1 if await _gone_elsewhere(name, there) else 0
				continue
			else:
				# Missing from the list without the account's word that it
				# was deleted: looked at again, never deleted here.
				continue
		var base: int = _base_of(had, sum, theirs)
		if theirs.is_empty() and had_v > 0 and (legacy or int(ended.get(name, 0)) >= had_v):
			# Changed here since it was deleted elsewhere: kept, and sent as a
			# model of its own. A model put back here (Undo) is said nothing of:
			# the delete was the person's own.
			base = 0
			if not had.has("back"):
				said.emit("“%s” was deleted elsewhere after it was changed here: this one is kept" % name)
		if had.is_empty() and _claimed_elsewhere(name):
			continue
		var went: String = await _send(name, FileAccess.get_file_as_string(path), base)
		sent += 1 if went == "kept" else 0
		trouble = trouble or went == "away"
		# Out of reach: the rest waits for the next look, not a request each.
		away = went == "away"
		if away:
			break
	# Then what only the account has, but for what was deleted here and has
	# not reached it yet.
	for name: String in there:
		if away:
			break
		if FileAccess.file_exists(_path(name)) or held.has(name) \
				or FileAccess.file_exists(_file_of(account.user_id, WAITING, name)):
			continue
		var got: int = await _fetch_model(name, "")
		fetched += maxi(got, 0)
		trouble = trouble or got < 0
		away = got == AWAY
	state = "away" if trouble else "kept"
	keeping = not trouble and refused.is_empty()
	left_out = refused.size()
	standing = "away" if trouble else "kept" if refused.is_empty() else "full" \
		if refused.values().any(func(why: Variant) -> bool: return str(why).begins_with(FULL)) \
		else "refused"
	last = {"sent": sent, "fetched": fetched, "deleted": gone_here, "names": _kept_names(),
		"waiting": _waiting_names(account.user_id).size()}
	looked.emit()
	if fetched > 0:
		said.emit(("%d model from your account is in File › Open" if fetched == 1
			else "%d models from your account are in File › Open") % fetched)
	if _saved:
		_saved = false
		# How full the account is now, with what was just sent.
		if sent > 0:
			var now: Dictionary = await _ask("GET", "/api/models")
			if int(now["code"]) == 200 and now["body"] is Dictionary \
					and (now["body"] as Dictionary).get("kept") is Dictionary:
				room = (now["body"] as Dictionary)["kept"]
		var words: String = short_words()
		if not words.is_empty():
			short_of_room.emit(words, pro_page if _plan_full() else "")


## The version a save of the file here (its sum [param sum]) goes from, by
## its record [param had] and the account's row [param theirs]: the version
## it was made from, as written with the save (pending's base), or the one
## this browser had. When the account's row is the very bytes the file was
## made from (pending's from: the save before this one, which may have
## landed with its answer lost), that row's version: the file is that row
## changed. Never by any other bytes, and never from the versions folder
## (tabsreview F1-F3).
static func _base_of(had: Dictionary, sum: String, theirs: Dictionary) -> int:
	var pending: Dictionary = had.get("pending", {}) if had.get("pending") is Dictionary else {}
	var base: int = int(had.get("v", 0))
	var from: String = str(had.get("sum", ""))
	if not pending.is_empty():
		base = int(pending.get("base", base))
		# The file is the pending save, or one made on it since (a save of
		# another build's tab, which writes no pending).
		from = str(pending.get("from", "")) if str(pending.get("sum", "")) == sum \
			else str(pending.get("sum", ""))
	if not theirs.is_empty() and not from.is_empty() and str(theirs.get("sum", "")) == from:
		return int(theirs.get("version", base))
	# The account's row at that very version is not the bytes this browser
	# had of it (a name deleted and made again before versions went on): not
	# this model's line, so sent as new and kept beside, never over it.
	if not theirs.is_empty() and base > 0 and int(theirs.get("version", 0)) == base \
			and not str(had.get("sum", "")).is_empty() and str(theirs.get("sum", "")) != str(had.get("sum", "")):
		return 0
	return base


## The version of the account's row [param theirs] a waiting delete
## [param waiting] is to delete: the version this browser had, or, where it
## had a save on its way (pending) that the row is, landed with its answer
## lost (its bytes, made from its base: the list's base, or the one version
## after it), that one. Never a row by equal bytes alone: a revert elsewhere
## to the bytes deleted here is a save of its own, kept, and the account
## says so ({kept}).
static func _deleted_version(waiting: Dictionary, theirs: Dictionary) -> int:
	var pending: Dictionary = waiting.get("pending", {}) if waiting.get("pending") is Dictionary else {}
	if not pending.is_empty() and str(pending.get("sum", "")) == str(theirs.get("sum", "")):
		var made_from: Variant = theirs.get("base")
		if int(theirs.get("version", 0)) == int(pending.get("base", 0)) + 1 \
				or ((made_from is int or made_from is float) and int(made_from) == int(pending.get("base", 0))):
			return int(theirs.get("version", 0))
	# The very version deleted here with other bytes: another model under
	# the name (made again before versions went on), never deleted for it.
	if int(theirs.get("version", 0)) == int(waiting.get("v", 0)) and not str(waiting.get("sum", "")).is_empty() \
			and str(waiting.get("sum", "")) != str(theirs.get("sum", "")):
		return 0
	return int(waiting.get("v", 0))


## Whether [param record] ({v, sum}) is the account's row [param theirs].
static func _is_row(record: Dictionary, theirs: Dictionary) -> bool:
	return int(record.get("v", 0)) > 0 and int(record.get("v", 0)) == int(theirs.get("version", -1)) \
		and str(record.get("sum", "")) == str(theirs.get("sum", ""))


## How full the account is, plainly, when it is full or nearly: "" when it
## has room. From its list, as the last look had it, and what it refused.
func short_words() -> String:
	if _plan_full():
		return plan_words
	# No totals: a plan that keeps any number is never full.
	if room.is_empty() or not room.has("most_models"):
		return ""
	var models: int = int(room.get("models", 0))
	var most: int = int(room.get("most_models", 500))
	var bytes: float = float(room.get("bytes", 0))
	var most_bytes: float = float(room.get("most_bytes", 64 * 1024 * 1024))
	var refusal: String = ""
	for name: String in refused:
		if str(refused[name]).begins_with(FULL):
			refusal = str(refused[name]).trim_prefix(FULL)
	var full: bool = not refusal.is_empty() or models >= most or bytes >= most_bytes
	if not full and models < int(most * NEAR) and bytes < most_bytes * NEAR:
		return ""
	var by_bytes: bool = refusal == "too big" \
		or (refusal.is_empty() and models < int(most * NEAR))
	var which: String = ("%.1f MB of the %d MB of models it keeps" % [bytes / 1048576.0,
		int(most_bytes / 1048576.0)]) if by_bytes and room.has("bytes") \
		else ("the %d MB of models it keeps" % int(most_bytes / 1048576.0)) if by_bytes \
		else ("%d of the %d models it keeps" % [models, most])
	if full:
		return ("Your account is full: it has %s, so new saves are kept only %s. "
			+ "Delete models you no longer need to make room.") % [which, here()]
	return ("Your account is nearly full: it has %s. Delete models you no longer need, "
		+ "or new saves will be kept only %s.") % [which, here()]


## Whether the account's plan refused a model here for keeping no more.
func _plan_full() -> bool:
	return not plan_words.is_empty() and refused.values().has(FULL + PLAN)


## Where a model is kept when not with the account, in words.
static func here() -> String:
	return "in this browser" if OS.has_feature("web") else "on this computer"


## The model called [param name], unchanged here, was deleted with the
## account elsewhere: deleted here too, the model on the baseplate kept. A
## rename when the account has a model it had not that is this one called
## something else ([method ModelStore.retitled]): that one is fetched first,
## then the model on the baseplate takes its name, so it knows the file
## under it as fetched (ModelStore.know) and does not take it for a save
## made elsewhere. Whether it was deleted.
func _gone_elsewhere(name: String, there: Dictionary) -> bool:
	var path: String = _path(name)
	if not NewerBuild.may_write(path):
		return false
	var text: String = FileAccess.get_file_as_string(path)
	var renamed: String = ""
	for other: String in there:
		if not _record_of(other).is_empty() or FileAccess.file_exists(_path(other)):
			continue
		if ModelStore.retitled(text, other).sha256_text() == str((there[other] as Dictionary).get("sum", "")):
			renamed = other
			break
	var record: Dictionary = _own_record(name)
	if not renamed.is_empty() and await _fetch_model(renamed, "") != 1:
		return false
	# Checked again in the frame it is removed: a save of it while the
	# renamed one was fetched (its file, or its record's pending) is kept.
	if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path).sha256_text() != text.sha256_text() \
			or _own_record(name) != record:
		return false
	if DirAccess.remove_absolute(path) != OK:
		return false
	_sums.erase(path)
	# Removed, and something written: on the web, what makes the browser
	# store the delete too.
	_drop(_file_of(account.user_id, RECORDS, name))
	_old_entry(name, {}, null)
	if not renamed.is_empty():
		var versions: String = ModelVersions.folder(name)
		if DirAccess.dir_exists_absolute(versions) and not DirAccess.dir_exists_absolute(ModelVersions.folder(renamed)):
			DirAccess.rename_absolute(versions, ModelVersions.folder(renamed))
		kept_as.emit(name, renamed)
		return true
	deleted_elsewhere.emit(name)
	return true


## The sum of the file at [param path], read again only when it changed.
func _sum_of(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var stamp: Array = [FileAccess.get_modified_time(path), file.get_length()]
	var had: Array = _sums.get(path, [])
	if had.size() == 4 and had[0] == stamp[0] and had[1] == stamp[1] and int(stamp[0]) < int(had[3]) - 1:
		return str(had[2])
	var sum: String = file.get_as_text().sha256_text()
	_sums[path] = [stamp[0], stamp[1], sum, int(Time.get_unix_time_from_system())]
	return sum


## A saved model's file, by its name: as the file is called, and not
## ModelStore.saved_path, which a name a session gave (save_model's
## "tug.v2.ldr") does not come back from.
static func _path(name: String) -> String:
	return ModelStore.SAVE_DIR + name + ".ldr"


## Whether [param name] can be a saved model's file here, as api/models.js
## takes one: one line of 1 to 60 characters, none a file name may not have.
static func fits(name: String) -> bool:
	if name.is_empty() or name.length() > 60 or name != name.strip_edges() or name in [".", ".."]:
		return false
	for character: String in name:
		if character in "/\\:*?\"<>|" or character.unicode_at(0) < 32 or character.unicode_at(0) == 127:
			return false
	return true


## This browser's saved models, by name.
func _local_names() -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(ModelStore.SAVE_DIR):
		return out
	for file: String in DirAccess.get_files_at(ModelStore.SAVE_DIR):
		if file.ends_with(".ldr") and fits(file.get_basename()):
			out.append(file.get_basename())
	return out


## What the account says when it is full (api/models.js), the start of
## what [member refused] holds for a model it would not keep for that; and
## what it says when the plan keeps no more.
const FULL := "full: "
const PLAN := "plan"


## Send the model called [param name], made from [param base]: "kept" when
## the account keeps it, "refused" when it will not (too big, or the
## account full: said, and in [member refused]), "away" when it could not be
## asked.
func _send(name: String, text: String, base: int) -> String:
	var zipped: PackedByteArray = text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	# The save on its way marked sent, in the frame its request goes: until
	# then nothing of it can be with the account, and a delete of it waits
	# for nothing ([method _sync_once]).
	var mine: Dictionary = _own_record(name)
	var on_way: Variant = mine.get("pending")
	if on_way is Dictionary and str((on_way as Dictionary).get("sum", "")) == text.sha256_text() \
			and not bool((on_way as Dictionary).get("sent", false)):
		(on_way as Dictionary)["sent"] = true
		_keep_record(name, mine)
	var reply: Dictionary = await _ask("POST", "/api/models", JSON.stringify({
		"name": name, "base": base, "model": Marshalls.raw_to_base64(zipped)}))
	var body: Variant = reply["body"]
	if int(reply["code"]) == 413 or int(reply["code"]) == 422:
		var why: String = str((body as Dictionary).get("error", "")) if body is Dictionary else ""
		var full: String = str((body as Dictionary).get("full", "")) if body is Dictionary else ""
		if not full.is_empty():
			if full == PLAN:
				plan_words = why
				pro_page = str((body as Dictionary).get("pro", "/plans"))
			why = FULL + full
			if str(refused.get(name, "")) != why:
				_saved = true
		elif str(refused.get(name, "")) != why:
			said.emit("“%s” is not kept with your account: %s" % [name, why])
		refused[name] = why
		return "refused"
	if int(reply["code"]) != 200 or not body is Dictionary:
		return "away"
	refused.erase(name)
	var kept: String = str((body as Dictionary).get("name", name))
	var version: int = int((body as Dictionary).get("version", 1))
	var sum: String = text.sha256_text()
	if kept == name or not fits(kept):
		_landed(name, sum, version)
		return "kept"
	# Made from an older version than the account's, and kept beside it: this
	# copy takes the name it is kept under, in its file too, so it opens and
	# saves under that one (its record's pending, written with it, sends it
	# so at the next look), and the account's comes here as it is there.
	var path: String = _path(kept)
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).sha256_text() != sum:
		return "kept"
	var titled: String = ModelStore.retitled(text, kept)
	if not _write(path, titled, _held_now(path)):
		return "away"
	_keep_record(kept, {"v": version, "sum": sum, "pending": {"sum": titled.sha256_text(), "base": version,
		"from": sum, "at": _now_ms()}})
	_again = true
	kept_as.emit(name, kept)
	if FileAccess.get_file_as_string(_path(name)).sha256_text() == sum:
		# This copy is kept under that name: the account's of this one comes
		# over it, now or at the next look.
		var had: Dictionary = _record_of(name)
		_keep_record(name, {"v": int(had.get("v", 0)), "sum": str(had.get("sum", "")),
			"beside": {"sum": sum, "as": kept}})
		await _fetch_model(name, sum)
	said.emit("“%s” was saved elsewhere too: this one is kept as “%s” in File › Open" % [name, kept])
	return "kept"


## The account keeps the bytes [param sum] of the model called [param name]
## as [param version]: its record says so, unless a save made here since
## goes on its way (it then goes from this version when it was made on these
## bytes, else as it was), or a newer version is known here already.
func _landed(name: String, sum: String, version: int) -> void:
	# Deleted here while it was on its way: the delete waiting to go now
	# knows the version to delete, and no record comes back for it.
	var waiting_path: String = _file_of(account.user_id, WAITING, name)
	if FileAccess.file_exists(waiting_path):
		var waiting: Dictionary = _read(waiting_path)
		var on_way: Variant = waiting.get("pending")
		if on_way is Dictionary and str((on_way as Dictionary).get("sum", "")) == sum:
			waiting["v"] = version
			waiting["sum"] = sum
			waiting.erase("pending")
			_write(waiting_path, JSON.stringify(waiting))
		return
	var had: Dictionary = _record_of(name)
	var pending: Dictionary = had.get("pending", {}) if had.get("pending") is Dictionary else {}
	if not pending.is_empty() and str(pending.get("sum", "")) != sum:
		if str(pending.get("from", "")) == sum:
			pending["base"] = version
			_keep_record(name, {"v": version, "sum": sum, "pending": pending})
		return
	if pending.is_empty() and int(had.get("v", 0)) > version:
		return
	if pending.is_empty() and int(had.get("v", 0)) == version and str(had.get("sum", "")) == sum \
			and not had.has("beside") and not had.has("old"):
		return
	_keep_record(name, {"v": version, "sum": sum})


## What [method _fetch_model] answers when the account could not be reached.
const AWAY := -2


## Fetch the account's model called [param name] here, over the file of that
## name only while it is still [param was] (its sum, "" for none): how many
## were fetched, 0 or 1; -1 when it could not be, and [constant AWAY] when
## nothing answered.
func _fetch_model(name: String, was: String) -> int:
	var reply: Dictionary = await _ask("GET", "/api/models?name=" + name.uri_encode())
	var body: Variant = reply["body"]
	if int(reply["code"]) == 0:
		return AWAY
	if int(reply["code"]) != 200 or not body is Dictionary:
		return -1
	var zipped: PackedByteArray = Marshalls.base64_to_raw(str((body as Dictionary).get("model", "")))
	var text: String = zipped.decompress_dynamic(MOST_RAW, FileAccess.COMPRESSION_GZIP) \
		.get_string_from_utf8()
	var sum: String = str((body as Dictionary).get("sum", ""))
	if text.is_empty() or text.sha256_text() != sum:
		return -1
	var path: String = _path(name)
	# Changed here while it was on its way: kept, and sent at the next look.
	# Or deleted here meanwhile, in another tab: not brought back.
	var now: String = FileAccess.get_file_as_string(path).sha256_text() \
		if FileAccess.file_exists(path) else ""
	if now != was:
		_again = true
		return 0
	if FileAccess.file_exists(_file_of(account.user_id, WAITING, name)):
		return 0
	if not _write(path, text, _held_now(path)):
		return -1
	# Its record in the same frame as its file.
	_keep_record(name, {"v": int((body as Dictionary).get("version", 1)), "sum": sum})
	# Kept as a version too, as a save is (File, Versions…).
	var version: String = ModelVersions.keep(name, text)
	if not version.is_empty():
		ModelStore._tell_page_wrote(version, FileAccess.get_file_as_bytes(version))
	return 1


## [param text] written at [param path] through the gate ([WriteGate]) while
## the file holds [param expect] (its SHA-256, WriteGate.NONE for none there,
## WriteGate.ANY for this browser's own records): a model is written only
## over the bytes it was checked against, in the frame it is written.
func _write(path: String, text: String, expect: String = WriteGate.ANY) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var bytes: PackedByteArray = text.to_utf8_buffer()
	# A newer build is live: this tab writes nothing the tabs share (NewerBuild).
	if WriteGate.write(path, bytes, expect) != WriteGate.WRITTEN:
		return false
	ModelStore._tell_page_wrote(path, bytes)
	return true


## What a model's file at [param path] holds now, as [method _write] expects
## it: its SHA-256, or WriteGate.NONE for none there.
static func _held_now(path: String) -> String:
	return FileBinding.sha_now(path) if FileAccess.file_exists(path) else WriteGate.NONE


static func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


# -- The records ------------------------------------------------------------


## The folder of the records of the account [param id].
static func _folder_of(id: String) -> String:
	return MANIFEST + id + "/"


## The file of [param kind] (RECORDS or WAITING) for the model [param name]
## of the account [param id].
static func _file_of(id: String, kind: String, name: String) -> String:
	return _folder_of(id) + kind + name + ".json"


## A record's file as kept: {} for none, or one that is not a record.
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## The record of the model [param name] this browser keeps for the account
## signed in, read from its file: {} for none.
func _own_record(name: String) -> Dictionary:
	return _read(_file_of(account.user_id, RECORDS, name))


## What this browser knows of the account's model [param name]: its record
## ({v, sum, pending: {sum, base, from, at}, beside: {sum, as}, at}), read
## from its file each time; or, where it has none and a tab of an older build
## has written the old file since it was moved here, that file's entry
## ({v, sum, old}); {} for neither.
func _record_of(name: String) -> Dictionary:
	var own: Dictionary = _own_record(name)
	if not own.is_empty():
		return own
	var models: Dictionary = _old.get("models", {}) if _old.get("models") is Dictionary else {}
	if models.get(name) is Dictionary:
		var entry: Dictionary = (models[name] as Dictionary).duplicate()
		entry["old"] = true
		return entry
	return {}


## [param record] kept as the model [param name]'s, for the account signed
## in, stamped with when.
func _keep_record(name: String, record: Dictionary) -> void:
	record["at"] = _now_ms()
	_write(_file_of(account.user_id, RECORDS, name), JSON.stringify(record))
	# The account's version as this browser has it: a tab of v0.20.5 beside
	# this one reads it so too ([method _old_entry]).
	if int(record.get("v", 0)) > 0 and not record.has("pending") and not record.has("beside"):
		_old_entry(name, {"v": int(record["v"]), "sum": str(record.get("sum", ""))}, {})


## While a tab of v0.20.5 is seen writing the old file of the account signed
## in (it changed since it was moved here), the model [param name]'s entries
## in it are kept as v0.20.5 keeps them: [param models] (its {v, sum} from
## the account, after a save's answer or a fetch) and [param deleted] (a
## delete waiting to go), each a {v, sum} to set, {} to take away, or null
## to leave. Without it such a tab took every model this build saved since
## the move for one changed since its entry, and sent it back when it left
## the account (clientreview F2: deletes undone). Its worst case now is the
## copy two tabs of v0.20.5 make, kept beside (DESIGN section 3). When no
## such tab is seen, the old file is never written.
func _old_entry(name: String, models: Variant, deleted: Variant) -> void:
	if account == null or account.user_id.is_empty() or not _old_live(account.user_id):
		return
	var path: String = MANIFEST + account.user_id + ".json"
	var manifest: Dictionary = _manifest_of(FileAccess.get_file_as_string(path))
	var changed: bool = false
	for part: String in ["models", "deleted"]:
		var want: Variant = models if part == "models" else deleted
		if not want is Dictionary:
			continue
		var held: Dictionary = manifest[part]
		if (want as Dictionary).is_empty():
			changed = held.erase(name) or changed
			continue
		var was: Variant = held.get(name)
		if not (was is Dictionary and int((was as Dictionary).get("v", -1)) == int((want as Dictionary)["v"])
				and str((was as Dictionary).get("sum", "")) == str((want as Dictionary)["sum"])):
			held[name] = want
			changed = true
	if changed:
		_write(path, JSON.stringify(manifest))


## The record or waiting delete at [param path] removed, and the browser
## told to store that.
func _drop(path: String) -> void:
	if not FileAccess.file_exists(path) or not NewerBuild.may_write(path):
		return
	DirAccess.remove_absolute(path)
	_write(MANIFEST + STAMP, str(_now_ms()))


## The names of the waiting deletes of the account [param id].
static func _waiting_names(id: String) -> PackedStringArray:
	return _names_in(_folder_of(id) + WAITING)


static func _names_in(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".json") and fits(file.get_basename()):
				out.append(file.get_basename())
	return out


## The account's models this browser has a version of, by name (last.names).
func _kept_names() -> Array:
	var out: Array = []
	for name: String in _names_in(_folder_of(account.user_id) + RECORDS):
		if int(_own_record(name).get("v", 0)) > 0:
			out.append(name)
	return out


## Every account whose models this browser has kept: by its folder, or by
## its old file.
static func _accounts() -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(MANIFEST):
		return out
	for folder: String in DirAccess.get_directories_at(MANIFEST):
		out.append(folder)
	for file: String in DirAccess.get_files_at(MANIFEST):
		if file.ends_with(".json") and not out.has(file.get_basename()):
			out.append(file.get_basename())
	return out


## The person saved the model at [param path]: its record says, in the same
## frame as the file was written, what the save is ({sum}) and the version
## it was made from ({base}, and the bytes it was made from, {from}), before
## anything is asked of the account. Every tab then knows which version the
## saved file was made from with the file, and an answer lost on the way
## leaves this behind rather than nothing.
func _saved_here(path: String) -> void:
	_sums.erase(path)
	var name: String = path.get_file().get_basename()
	if not keeps or account == null or account.user_id.is_empty() or path != _path(name) or not fits(name):
		return
	_migrate_all()
	_old = _old_of(account.user_id)
	var sum: String = _sum_of(path)
	if sum.is_empty():
		return
	var had: Dictionary = _record_of(name)
	# Another account's model, signed in here before: never this one's.
	if had.is_empty() and _claimed_elsewhere(name):
		return
	var pending: Dictionary = had.get("pending", {}) if had.get("pending") is Dictionary else {}
	if str(pending.get("sum", "")) == sum:
		return
	if pending.is_empty() and int(had.get("v", 0)) > 0 and str(had.get("sum", "")) == sum \
			and not had.has("old"):
		return
	var made: Dictionary = {"sum": sum, "at": _now_ms(),
		"base": int(pending.get("base", 0)) if not pending.is_empty() else int(had.get("v", 0)),
		"from": str(pending.get("sum", "")) if not pending.is_empty() else str(had.get("sum", ""))}
	var record: Dictionary = {"v": int(had.get("v", 0)), "sum": str(had.get("sum", "")), "pending": made}
	# Put back here before: still a model the person kept after a delete.
	if had.has("back"):
		record["back"] = had["back"]
	_keep_record(name, record)


## The person deleted the model called [param name] here: each account that
## had it is to delete it too, from the version it had (its record, moved
## to its waiting deletes).
func _deleted_here(name: String) -> void:
	_sums.erase(_path(name))
	if not fits(name):
		return
	_migrate_all()
	for id: String in _accounts():
		var had: Dictionary = _read(_file_of(id, RECORDS, name))
		var own: bool = not had.is_empty()
		if had.is_empty():
			var models: Dictionary = _old_of(id).get("models", {})
			had = (models[name] as Dictionary).duplicate() if models.get(name) is Dictionary else {}
		if had.is_empty():
			continue
		had.erase("old")
		had.erase("beside")
		had.erase("back")
		# A save of it never sent: nothing of it can be with the account
		# (clientreview F3), so the delete waits for nothing of it.
		var on_way: Variant = had.get("pending")
		if on_way is Dictionary and not bool((on_way as Dictionary).get("sent", false)):
			had.erase("pending")
		if int(had.get("v", 0)) <= 0 and not had.has("pending"):
			# Never with the account: nothing there to delete.
			if own:
				_drop(_file_of(id, RECORDS, name))
			continue
		had["at"] = _now_ms()
		if _write(_file_of(id, WAITING, name), JSON.stringify(had)):
			_drop(_file_of(id, RECORDS, name))
		if account != null and id == account.user_id:
			_old_entry(name, {}, {"v": int(had["v"]), "sum": str(had.get("sum", ""))} if int(had["v"]) > 0 else null)


## The model called [param name] is back (Undo): not to be deleted with an
## account it has not reached yet. A change made here after a delete, never
## the account's version as before (clientreview F1: a second tab sent the
## delete first, and the model put back was then taken for deleted there and
## removed from every tab): its record has a save on its way from the
## version it had, so the account answers "same" where the delete never went,
## and keeps it anew where it did.
func _put_back_here(name: String) -> void:
	if not fits(name):
		return
	_migrate_all()
	var path: String = _path(name)
	_sums.erase(path)
	var sum: String = FileAccess.get_file_as_string(path).sha256_text() if FileAccess.file_exists(path) else ""
	for id: String in _accounts():
		var waiting: Dictionary = _read(_file_of(id, WAITING, name))
		if waiting.is_empty():
			continue
		var on_way: Variant = waiting.get("pending")
		var pending: Dictionary = (on_way as Dictionary).duplicate() if on_way is Dictionary \
			and str((on_way as Dictionary).get("sum", "")) == sum \
			else {"sum": sum, "base": int(waiting.get("v", 0)), "from": str(waiting.get("sum", ""))}
		pending["at"] = _now_ms()
		# Which delete it puts back, for a tab whose copy still has it.
		var record: Dictionary = {"v": int(waiting.get("v", 0)), "sum": str(waiting.get("sum", "")),
			"pending": pending, "back": int(waiting.get("at", 0))}
		if _write(_file_of(id, RECORDS, name), JSON.stringify(record)):
			_drop(_file_of(id, WAITING, name))
		if account != null and id == account.user_id:
			_old_entry(name, null, {})


## Whether another account signed in here has had [param name] from its own
## models: then it is that account's, and never sent to this one.
func _claimed_elsewhere(name: String) -> bool:
	for id: String in _accounts():
		if id == account.user_id:
			continue
		if FileAccess.file_exists(_file_of(id, RECORDS, name)):
			return true
		var models: Variant = _old_of(id).get("models")
		if models is Dictionary and (models as Dictionary).has(name):
			return true
	return false


# -- The old file -----------------------------------------------------------


## The old file of the account [param id] (user://cloud/<id>.json, what
## every build before 2026-12-17 kept, rewritten whole by each tab) as
## {models: name -> {v, sum}, deleted: name -> {v, sum}}.
static func _manifest_of(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	var out: Dictionary = {"models": {}, "deleted": {}}
	if parsed is Dictionary:
		for part: String in out:
			if (parsed as Dictionary).get(part) is Dictionary:
				out[part] = (parsed as Dictionary)[part]
	return out


## The old file of the account [param id] as a tab of an older build has
## written it since it was moved here (its sum not the one [constant
## MIGRATED] marks), or before it was: {models, deleted}. {} when it is as
## it was moved, or there is none. Such a tab runs until it reloads, and
## NewerBuild offers that within minutes of a deploy; until then a model
## only it has a record of is read from here ([method _record_of]), and a
## delete it waits to send is not fetched back ([method _sync_once]).
func _old_of(id: String) -> Dictionary:
	var path: String = MANIFEST + id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var sum: String = text.sha256_text()
	var marks: PackedStringArray = _marks(id)
	if marks.has(sum):
		_merge_moved(id, text, sum)
		return {}
	if not marks.is_empty() and _old_told != sum:
		_old_told = sum
		print("cloud: a tab of an older build wrote %s since it was moved; its entries are read beside the records" % path)
	return _manifest_of(text)


## Whether a tab of v0.20.5 is seen writing the old file of the account
## [param id]: it was moved here, and has changed since (no copy of it that
## any tab moved is it now). From then on this build keeps that file's
## entries in step too ([method _old_entry]).
func _old_live(id: String) -> bool:
	var path: String = MANIFEST + id + ".json"
	if not FileAccess.file_exists(path):
		return false
	var marks: PackedStringArray = _marks(id)
	return not marks.is_empty() and not marks.has(FileAccess.get_file_as_string(path).sha256_text())


## The sums of the copies of the old file of the account [param id] that a
## tab moved here: one file each, [constant MIGRATED]<sum>.json ("none" for
## no old file), so two tabs moving from different copies each mark theirs,
## and neither copy reads as an older build's write after (clientreview L1).
static func _marks(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var folder: String = _folder_of(id) + MIGRATED
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".json"):
				out.append(file.get_basename())
	return out


## Copies moved into records this run: "account:sum" -> true.
var _merged_now: Dictionary = {}


## The copy [param text] of the old file of the account [param id], one a tab
## moved (its sum [param sum]), merged once a run into the records that the
## move wrote: an entry newer than the moved record of its model is the one
## kept. Two tabs moving from different copies each wrote their own; the copy
## a tab reads now is the one the browser keeps.
func _merge_moved(id: String, text: String, sum: String) -> void:
	if _merged_now.has(id + ":" + sum) or migrate_dry:
		return
	_merged_now[id + ":" + sum] = true
	var models: Dictionary = _manifest_of(text)["models"]
	for name: String in models:
		var entry: Variant = models[name]
		if not entry is Dictionary or not fits(name):
			continue
		var record_path: String = _file_of(id, RECORDS, name)
		var record: Dictionary = _read(record_path)
		if not record.is_empty() and int(record.get("at", -1)) == 0 \
				and int(record.get("v", 0)) < int((entry as Dictionary).get("v", 0)):
			_write(record_path, JSON.stringify({"v": int((entry as Dictionary)["v"]),
				"sum": str((entry as Dictionary).get("sum", "")), "at": 0}))


## Every account's old file moved into records, once ([method _migrate]).
func _migrate_all() -> void:
	if DirAccess.dir_exists_absolute(MANIFEST):
		for file: String in DirAccess.get_files_at(MANIFEST):
			if file.ends_with(".json") and not _migrated_now.has(file.get_basename()):
				_migrate(file.get_basename())
	# The account signed in, with no old file: marked too, so a tab of an
	# older build that writes one later is read beside the records.
	if account != null and not account.user_id.is_empty() and not _migrated_now.has(account.user_id):
		_migrate(account.user_id)


## The old file of the account [param id] moved into one record a model and
## one file a waiting delete, once: each written where none is yet, every one
## read back and compared with the old entry, and only when all agree is
## its mark written in [constant MIGRATED], by the old file's sum. Until then the old
## file is read beside the records, and the next run tries again. The old
## file is never changed or deleted: a build before this one still reads it.
## A dry run ([member migrate_dry]) counts, and writes nothing.
func _migrate(id: String) -> void:
	_migrated_now[id] = true
	var folder: String = _folder_of(id)
	var counts: Dictionary = {"models": 0, "deleted": 0, "mismatched": 0}
	var marks: PackedStringArray = _marks(id)
	if not marks.is_empty():
		if account != null and id == account.user_id:
			var mark: Dictionary = _read(folder + MIGRATED + marks[0] + ".json")
			for key: String in counts:
				counts[key] = int(mark.get(key, 0))
			migrated = counts
		return
	var path: String = MANIFEST + id + ".json"
	var text: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var old: Dictionary = _manifest_of(text)
	var wanted: Array = []
	for part: String in ["models", "deleted"]:
		for name: String in (old[part] as Dictionary):
			var entry: Variant = (old[part] as Dictionary)[name]
			if not entry is Dictionary or not fits(name):
				continue
			counts[part] = int(counts[part]) + 1
			wanted.append([_file_of(id, RECORDS if part == "models" else WAITING, name),
				int((entry as Dictionary).get("v", 0)), str((entry as Dictionary).get("sum", ""))])
	if migrate_dry:
		counts["dry"] = true
		if account != null and id == account.user_id:
			migrated = counts
		return
	for one: Array in wanted:
		# Written by this build already (a save, a fetch, a delete): newer.
		if not FileAccess.file_exists(str(one[0])) and not FileAccess.file_exists(_twin(str(one[0]))):
			_write(str(one[0]), JSON.stringify({"v": one[1], "sum": one[2], "at": 0}))
	for one: Array in wanted:
		var back: Dictionary = _read(str(one[0]))
		if back.is_empty() and FileAccess.file_exists(_twin(str(one[0]))):
			continue
		if back.is_empty() or (int(back.get("at", 0)) == 0
				and (int(back.get("v", -1)) != int(one[1]) or str(back.get("sum", "")) != str(one[2]))):
			counts["mismatched"] = int(counts["mismatched"]) + 1
	if int(counts["mismatched"]) == 0:
		_write(folder + MIGRATED + (text.sha256_text() if not text.is_empty() else "none") + ".json",
			JSON.stringify(counts))
	if account != null and id == account.user_id:
		migrated = counts


## A record's twin: the waiting delete of the same model, or the record of a
## waiting delete. A model has one or the other.
static func _twin(path: String) -> String:
	if path.contains("/" + RECORDS):
		return path.replace("/" + RECORDS, "/" + WAITING)
	return path.replace("/" + WAITING, "/" + RECORDS)


## What a check reads of the records of the account [param id]: {models:
## name -> record, deleted: name -> waiting delete}.
static func records_of(id: String) -> Dictionary:
	var out: Dictionary = {"models": {}, "deleted": {}}
	for name: String in _names_in(_folder_of(id) + RECORDS):
		out["models"][name] = _read(_file_of(id, RECORDS, name))
	for name: String in _waiting_names(id):
		out["deleted"][name] = _read(_file_of(id, WAITING, name))
	return out


## A dry run of the move from the old file of the account [param id]:
## {models, deleted} as it would write them, nothing written.
static func migration_dry(id: String) -> Dictionary:
	var path: String = MANIFEST + id + ".json"
	var old: Dictionary = _manifest_of(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")
	return {"models": (old["models"] as Dictionary).size(), "deleted": (old["deleted"] as Dictionary).size()}


## What a browser check reads (Main's page state).
func page_state() -> Dictionary:
	return {"state": state, "keeping": keeping, "refused": refused, "last": last,
		"syncing": _syncing, "room": room, "short": short_words(), "adopted": adopted,
		"migrated": migrated, "save_ms": save_ms}


## One request as the person: {code, body}, code 0 when nothing came back.
func _ask(method: String, route: String, body: String = "") -> Dictionary:
	var token: String = await account.access_token()
	if token.is_empty():
		return {"code": 401, "body": null}
	var headers := PackedStringArray(["authorization: Bearer " + token])
	if method == "POST":
		headers.append("content-type: application/json")
	var how: int = {"POST": HTTPClient.METHOD_POST, "DELETE": HTTPClient.METHOD_DELETE}.get(
		method, HTTPClient.METHOD_GET)
	var result: Array = await PageFetch.ask(self, Deployment.api_base() + route, headers, how, body, 60.0,
		8 * 1024 * 1024)
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "body": null}
	var json := JSON.new()
	var text: String = (result[3] as PackedByteArray).get_string_from_utf8()
	return {"code": int(result[1]), "body": json.data if json.parse(text) == OK else null}
