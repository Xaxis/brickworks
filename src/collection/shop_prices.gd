## What a model's parts cost at BrickLink, asked with the builder's own keys
## (buyparts, 12-10; beatall's AHEAD #4). Studio and Rebrickable price a
## model's parts; we showed no price anywhere.
##
## The builder brings their own keys, as they bring their own AI: BrickLink's
## API gives a consumer key and secret and a token and its secret (Settings ›
## Shops, ShopSettings). Without them there is no price anywhere in the app:
## quiet, as AI is. With them:
##
##   - each lot (a part in a colour, by BrickLink's item and colour numbers,
##     ShopLists' own) is asked once: its price guide's sales of the last six
##     months, new or used, in the builder's currency (GET
##     /items/PART/{no}/price, guide_type=sold), and its quantity-weighted
##     average kept as its price; a lot with no sale in six months is "no
##     sales", one BrickLink has no item for "not sold";
##   - every call is signed here (OAuth 1.0, HMAC-SHA1), so the secrets never
##     leave the device: the desktop sends it to BrickLink itself; a browser,
##     which BrickLink refuses, through api/_shops.js, which only forwards it;
##   - what comes back is kept on this device alone (CACHE), keyed by shop,
##     item, colour, condition and currency, with the day it was asked, and
##     asked again after [constant FRESH_DAYS]: BrickLink's API terms give a
##     key's data to that key's holder, so it is never sent to our server or
##     shown to anyone else;
##   - asked [constant PER_SECOND] a second at most (Brick Owl publishes 600 a
##     minute; BrickLink publishes none a second), and never past BrickLink's
##     [constant PER_DAY] a day for a key, counted here by the day (UTC).
##
## One per app ([method of]): its HTTP requests are its children.
class_name ShopPrices
extends Node

const SHOP := "bricklink"
const ORIGIN := "https://api.bricklink.com"
const BASE := "/api/store/v1"
## Where the keys are kept (KeyStore: the keychain where one answers).
const KEY_FILE := "user://shop-bricklink.key"
## The prices asked, kept on this device only.
const CACHE := "user://shop_prices.json"
const FRESH_DAYS := 7
const PER_SECOND := 10
const PER_DAY := 5000
## How many a browser sends in one request to the relay: a second's worth.
const BATCH := PER_SECOND
## How long one call is waited for.
const CALL_SECONDS := 15.0
## The four values BrickLink gives a builder for its API, by their names there.
const KEY_NAMES: Array = [["consumer_key", "Consumer key"], ["consumer_secret", "Consumer secret"],
	["token", "Token value"], ["token_secret", "Token secret"]]
## A key's shape: BrickLink's are 32 letters and digits.
const KEY_SHAPE := "^[A-Za-z0-9]{8,64}$"
## An item number BrickLink's paths take as it is.
const ITEM_SHAPE := "^[A-Za-z0-9][A-Za-z0-9._-]{0,39}$"
## The currencies offered, and how each is written.
const CURRENCIES: Dictionary = {"USD": "$", "EUR": "€", "GBP": "£", "CAD": "CA$", "AUD": "A$",
	"NZD": "NZ$", "CHF": "CHF ", "SEK": "SEK ", "DKK": "DKK ", "NOK": "NOK ", "PLN": "PLN ", "JPY": "¥"}

## A check's own BrickLink (tools/web/shops_stand_in.mjs), in place of
## ORIGIN as where calls go; every call is still signed for ORIGIN. "" for
## BrickLink itself. Set by a probe; nothing in the app sets it.
static var origin_for_checks: String = ""
## A check's relay in a browser in place of this site's own.
static var relay_for_checks: String = ""

## Said when the keys, the currency or the condition changed, and as each
## batch of prices comes in: the parts list and the colours show them.
signal priced

## The keys this run read (read once: a keychain may ask for a password).
static var _keys: Dictionary = {}
static var _keys_read: bool = false
static var _one: ShopPrices = null

var _cache: Dictionary = {}
var _loaded: bool = false
## Lots being asked now, so two asks of the same never both go.
var _asking: Dictionary = {}
## The last time [method _pace] let a second's calls go.
var _last_batch_ms: int = -100000
## A second's calls are out: the next waits for them.
var _sending: bool = false


## The app's one.
static func of(tree: SceneTree) -> ShopPrices:
	if _one == null or not is_instance_valid(_one):
		_one = ShopPrices.new()
		_one.name = "ShopPrices"
		tree.root.add_child.call_deferred(_one)
	return _one


## Whether the builder gave keys, without reading them.
static func has_keys() -> bool:
	if _keys_read:
		return not _keys.is_empty()
	# Asked once a run (every row of a parts list asks it).
	if _kept < 0:
		_kept = 1 if KeyStore.kept(KEY_FILE) else 0
	return _kept == 1


## Whether KeyStore holds keys, as first asked (-1 not yet).
static var _kept: int = -1


## The keys as kept, or {}.
static func keys() -> Dictionary:
	if not _keys_read:
		_keys_read = true
		# None kept is nothing to read: parsed, "" printed "Parse JSON failed"
		# at every first Settings of a builder with no keys (reds21).
		var text: String = KeyStore.read(KEY_FILE)
		var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
		_keys = parsed if parsed is Dictionary and problem_with(parsed).is_empty() else {}
	return _keys


## What is wrong with [param given] (KEY_NAMES' four), in words, or "".
static func problem_with(given: Dictionary) -> String:
	var shape := RegEx.create_from_string(KEY_SHAPE)
	for pair: Array in KEY_NAMES:
		var value: String = str(given.get(pair[0], "")).strip_edges()
		if value.is_empty():
			return "%s is missing." % pair[1]
		if shape.search(value) == null:
			return "%s is letters and digits only, as BrickLink shows it (8 to 64 of them)." % pair[1]
	return ""


## Keep [param given] on this device. "" when kept, else why not.
static func keep_keys(given: Dictionary) -> String:
	var problem: String = problem_with(given)
	if not problem.is_empty():
		return problem
	var tidy: Dictionary = {}
	for pair: Array in KEY_NAMES:
		tidy[pair[0]] = str(given[pair[0]]).strip_edges()
	if KeyStore.write(KEY_FILE, JSON.stringify(tidy)).is_empty():
		return "The keys could not be kept on this device."
	_keys = tidy
	_keys_read = true
	if _one != null and is_instance_valid(_one):
		_one.priced.emit()
	return ""


## No copy of the keys left on this device. The prices asked with them stay
## (they are this device's), and show again when keys are given again.
static func forget_keys() -> void:
	KeyStore.remove(KEY_FILE)
	_keys = {}
	_keys_read = true
	if _one != null and is_instance_valid(_one):
		_one.priced.emit()


## The currency prices are asked in: the builder's choice, USD at first.
static func currency() -> String:
	var said: String = str(ShellPrefs.value("shop_currency"))
	return said if CURRENCIES.has(said) else "USD"


## "N" for new parts' prices, "U" for used.
static func condition() -> String:
	return "U" if str(ShellPrefs.value("shop_condition")) == "U" else "N"


## [param amount] in [param code] as a person reads it: "$1.24", "€0.08".
static func money(amount: float, code: String = "") -> String:
	if code.is_empty():
		code = currency()
	var sign: String = str(CURRENCIES.get(code, code + " "))
	var digits: String = Working.comma(int(round(amount))) if code == "JPY" else _two(amount)
	return sign + digits


static func _two(amount: float) -> String:
	var cents: int = int(round(amount * 100.0))
	return "%s.%02d" % [Working.comma(cents / 100), cents % 100]


## The item and colour BrickLink knows [param lot] by, as its wanted lists
## name it (ShopLists.bricklink_xml): [item, colour], or [] for a part made
## here, a colour BrickLink has no number for, or a number its paths do not
## take.
static func item_of(lot: Inventory.Lot, library: PartLibrary) -> Array:
	if lot.custom:
		return []
	var colour: int = library.bricklink_colour(lot.stand_in if lot.stand_in >= 0 else lot.color_code)
	var item: String = lot.bricklink_id if not lot.bricklink_id.is_empty() else lot.part_id
	if colour < 0 or RegEx.create_from_string(ITEM_SHAPE).search(item) == null:
		return []
	return [item, colour]


## A part's price at BrickLink in [param colour] (BrickLink's number), as
## kept on this device and still fresh: {"each": the average price of one,
## "sold": how many sold in six months (0: no sales), "currency", "day"},
## {"missing": true} where BrickLink has no such item, or {} not asked yet.
func price(item: String, colour: int) -> Dictionary:
	_load()
	var kept: Variant = _cache.get("prices", {}).get(_key(item, colour))
	if not kept is Array or (kept as Array).size() < 3:
		return {}
	if _days_since(str(kept[2])) > FRESH_DAYS:
		return {}
	if float(kept[0]) < 0.0:
		return {"missing": true, "day": str(kept[2])}
	return {"each": float(kept[0]), "sold": int(kept[1]), "currency": currency(), "day": str(kept[2])}


## [param stock] priced from what is kept: {"total", "priced" (lots),
## "none" (lots with no sales or not sold), "unpriced" (lots not asked yet),
## "cannot" (lots BrickLink has no number for: made parts and colours),
## "per_lot": lot key "part/colour" -> its lot's price (count x each), or
## -1.0 with no sales}.
func priced_stock(stock: Inventory, library: PartLibrary) -> Dictionary:
	var out: Dictionary = {"total": 0.0, "priced": 0, "none": 0, "unpriced": 0, "cannot": 0, "per_lot": {}}
	for lot: Inventory.Lot in stock.lots:
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		var item: Array = item_of(lot, library)
		if item.is_empty():
			out["cannot"] = int(out["cannot"]) + 1
			continue
		var found: Dictionary = price(str(item[0]), int(item[1]))
		if found.is_empty():
			out["unpriced"] = int(out["unpriced"]) + 1
		elif found.has("missing") or int(found["sold"]) == 0:
			out["none"] = int(out["none"]) + 1
			out["per_lot"][key] = -1.0
		else:
			var cost: float = float(found["each"]) * lot.count
			out["total"] = float(out["total"]) + cost
			out["priced"] = int(out["priced"]) + 1
			out["per_lot"][key] = cost
	return out


## Ask BrickLink for each of [param items] ([item, colour]) not kept yet, a
## second's worth at a time, [param progress] told (done, of) after each.
## {"asked", "failed", "why"}: why is said where it stopped (keys refused,
## the day's calls used, no answer).
func ask(items: Array, progress: Callable = Callable()) -> Dictionary:
	_load()
	var wanted: Array = []
	var seen: Dictionary = {}
	for pair: Array in items:
		var key: String = _key(str(pair[0]), int(pair[1]))
		if seen.has(key) or _asking.has(key) or not price(str(pair[0]), int(pair[1])).is_empty():
			continue
		seen[key] = true
		wanted.append(pair)
	var out: Dictionary = {"asked": 0, "failed": 0, "why": ""}
	if wanted.is_empty() or keys().is_empty():
		return out
	for pair: Array in wanted:
		_asking[_key(str(pair[0]), int(pair[1]))] = true
	var at: int = 0
	while at < wanted.size():
		if keys().is_empty():
			out["why"] = "The keys were forgotten: no more prices are asked"
			break
		if _calls_today() + mini(BATCH, wanted.size() - at) > PER_DAY:
			out["why"] = ("BrickLink allows %s price lookups a day for a key, and today's are used: "
				+ "the rest are asked tomorrow") % Working.comma(PER_DAY)
			break
		var batch: Array = wanted.slice(at, at + BATCH)
		var answers: Array = await send(batch)
		var refused: bool = false
		var again: Array = []
		for n: int in batch.size():
			var answer: Dictionary = answers[n] if n < answers.size() else {}
			var status: int = int(answer.get("status", 0))
			if status == 429:
				again.append(batch[n])
				continue
			if status == 401 or status == 403:
				refused = true
			if not _take(batch[n], answer):
				out["failed"] = int(out["failed"]) + 1
			else:
				out["asked"] = int(out["asked"]) + 1
		# Past the limit: those asked again a second later, once.
		if not again.is_empty():
			var second: Array = await send(again)
			for n: int in again.size():
				if _take(again[n], second[n] if n < second.size() else {}):
					out["asked"] = int(out["asked"]) + 1
				else:
					out["failed"] = int(out["failed"]) + 1
		at += batch.size()
		_save()
		priced.emit()
		if progress.is_valid():
			progress.call(at, wanted.size())
		if refused:
			out["why"] = "BrickLink refused the keys: check them in Settings › Shops"
			break
	for pair: Array in wanted:
		_asking.erase(_key(str(pair[0]), int(pair[1])))
	_save()
	return out


## The price guide's path for [param item] in [param colour], its
## parameters sorted as OAuth signs them (api/_shops.js PATH).
static func path_of(item: String, colour: int) -> String:
	return "/items/PART/%s/price?color_id=%d&currency_code=%s&guide_type=sold&new_or_used=%s" % [
		item, colour, currency(), condition()]


## OAuth 1.0's Authorization header for GET [param path] at BrickLink,
## signed with HMAC-SHA1 and [param with] (KEY_NAMES' four) here, so no
## secret leaves the device. [param nonce] and [param at] for a check.
static func signed(path: String, with: Dictionary, nonce: String = "", at: int = 0) -> String:
	if nonce.is_empty():
		nonce = Crypto.new().generate_random_bytes(12).hex_encode()
	if at <= 0:
		at = int(Time.get_unix_time_from_system())
	var address: String = path.get_slice("?", 0)
	var params: Array = []
	if path.contains("?"):
		for pair: String in path.get_slice("?", 1).split("&"):
			params.append([pair.get_slice("=", 0).uri_decode().uri_encode(),
				pair.get_slice("=", 1).uri_decode().uri_encode()])
	var oauth: Dictionary = {"oauth_consumer_key": str(with["consumer_key"]), "oauth_nonce": nonce,
		"oauth_signature_method": "HMAC-SHA1", "oauth_timestamp": str(at),
		"oauth_token": str(with["token"]), "oauth_version": "1.0"}
	for name: String in oauth:
		params.append([name, str(oauth[name]).uri_encode()])
	params.sort_custom(func(a: Array, b: Array) -> bool:
		return str(a[1]) < str(b[1]) if a[0] == b[0] else str(a[0]) < str(b[0]))
	var joined := PackedStringArray()
	for pair: Array in params:
		joined.append("%s=%s" % [pair[0], pair[1]])
	var base: String = "GET&%s&%s" % [(ORIGIN + BASE + address).uri_encode(), "&".join(joined).uri_encode()]
	var key: String = "%s&%s" % [str(with["consumer_secret"]).uri_encode(), str(with["token_secret"]).uri_encode()]
	var signature: String = Marshalls.raw_to_base64(Crypto.new().hmac_digest(HashingContext.HASH_SHA1,
		key.to_utf8_buffer(), base.to_utf8_buffer()))
	return ("OAuth realm=\"\", oauth_consumer_key=\"%s\", oauth_token=\"%s\", oauth_signature_method=\"HMAC-SHA1\", "
		+ "oauth_signature=\"%s\", oauth_timestamp=\"%s\", oauth_nonce=\"%s\", oauth_version=\"1.0\"") % [
		oauth["oauth_consumer_key"], oauth["oauth_token"], signature.uri_encode(), str(at), nonce]


# -- asking --------------------------------------------------------------------


## Wait until a second has passed since the last batch went.
## Wait until a second has passed since the last batch was answered whole:
## counted from its start, one of its calls held up on the way arrived in
## the next one's second, and a shop counting arrivals refused 150 of 270
## (buyparts_probe, the first run).
func _pace() -> void:
	var wait_ms: int = _last_batch_ms + 1000 - Time.get_ticks_msec()
	if wait_ms > 0:
		await get_tree().create_timer(wait_ms / 1000.0).timeout


## [param batch]'s calls ([item, colour], [constant BATCH] at most) made at
## once, a second after the last went and never beside another's: each
## {status, body} in its order. Counted against the day's calls.
func send(batch: Array) -> Array:
	# Made by of() a frame ago at most: its requests go once it is in the tree.
	while not is_inside_tree():
		await (Engine.get_main_loop() as SceneTree).process_frame
	while _sending:
		await get_tree().process_frame
	_sending = true
	await _pace()
	var out: Array = []
	# The keys forgotten meanwhile: nothing is sent, and nothing signed.
	if keys().is_empty():
		for _n: int in batch.size():
			out.append({"status": 0, "body": null})
	else:
		out = await _send(batch)
		_count_calls(batch.size())
	_last_batch_ms = Time.get_ticks_msec()
	_sending = false
	return out


func _send(batch: Array) -> Array:
	var with: Dictionary = keys()
	var calls: Array = []
	for pair: Array in batch:
		var path: String = path_of(str(pair[0]), int(pair[1]))
		calls.append({"path": path, "auth": signed(path, with)})
	if OS.has_feature("web") or not relay_for_checks.is_empty():
		return await _through_relay(calls)
	var out: Array = []
	out.resize(calls.size())
	var left: Array = [calls.size()]
	var done := func(n: int, status: int, body: Variant) -> void:
		out[n] = {"status": status, "body": body}
		left[0] -= 1
	for n: int in calls.size():
		_direct(calls[n], n, done)
	while left[0] > 0:
		await get_tree().process_frame
	return out


## One call straight to BrickLink (the desktop), through PageFetch as every
## request of the app's goes.
func _direct(call: Dictionary, n: int, done: Callable) -> void:
	var origin: String = origin_for_checks if not origin_for_checks.is_empty() else ORIGIN
	var got: Array = await PageFetch.ask(self, origin + BASE + str(call["path"]),
		PackedStringArray(["Authorization: " + str(call["auth"]), "Accept: application/json"]),
		HTTPClient.METHOD_GET, "", CALL_SECONDS)
	var status: int = int(got[1]) if int(got[0]) == HTTPRequest.RESULT_SUCCESS else 0
	done.call(n, status, JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8()) if status > 0 else null)


## A second's calls through this deployment's relay (a browser, which
## BrickLink answers no page from), each answered in its order.
func _through_relay(calls: Array) -> Array:
	var at: String = relay_for_checks if not relay_for_checks.is_empty() else Deployment.api_base()
	var got: Array = await PageFetch.ask(self, at + "/api/collection?op=shops",
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST,
		JSON.stringify({"shop": SHOP, "calls": calls}), CALL_SECONDS + 5.0)
	var out: Array = []
	var read: Variant = JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8()) \
		if int(got[0]) == HTTPRequest.RESULT_SUCCESS and int(got[1]) == 200 else null
	if read is Dictionary and read.get("answers") is Array:
		out = read["answers"]
	while out.size() < calls.size():
		out.append({"status": 0, "body": null})
	return out


## [param answer] to [param pair] kept: whether it said anything.
func _take(pair: Array, answer: Dictionary) -> bool:
	var status: int = int(answer.get("status", 0))
	var body: Variant = answer.get("body")
	var key: String = _key(str(pair[0]), int(pair[1]))
	var prices: Dictionary = _cache.get_or_add("prices", {})
	if status == 404:
		prices[key] = [-1.0, 0, _today()]
		return true
	if status != 200 or not body is Dictionary or not (body as Dictionary).get("data") is Dictionary:
		return false
	var data: Dictionary = body["data"]
	var sold: int = int(data.get("total_quantity", 0))
	var each: float = float(str(data.get("qty_avg_price", "0")))
	if each <= 0.0:
		each = float(str(data.get("avg_price", "0")))
	prices[key] = [each if sold > 0 else 0.0, sold if each > 0.0 else 0, _today()]
	return true


# -- the device's own keeping ---------------------------------------------------


static func _key(item: String, colour: int) -> String:
	return "%s|PART|%s|%d|%s|%s" % [SHOP, item, colour, condition(), currency()]


func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var text: String = FileAccess.get_file_as_string(CACHE) if FileAccess.file_exists(CACHE) else ""
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	_cache = parsed if parsed is Dictionary else {}


func _save() -> void:
	var file := FileAccess.open(CACHE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_cache))
		file.close()


func _calls_today() -> int:
	return int(_cache.get("calls", 0)) if str(_cache.get("day", "")) == _today() else 0


func _count_calls(count: int) -> void:
	_cache["calls"] = _calls_today() + count
	_cache["day"] = _today()


static func _today() -> String:
	return Time.get_date_string_from_system(true)


static func _days_since(day: String) -> int:
	var then: int = Time.get_unix_time_from_datetime_string(day + "T00:00:00")
	var now: int = Time.get_unix_time_from_datetime_string(_today() + "T00:00:00")
	return int((now - then) / 86400) if then > 0 else 9999


## Everything this device kept of prices gone (Settings › Shops' Forget
## prices), the keys kept.
func forget_prices() -> void:
	_load()
	_cache["prices"] = {}
	_save()
	priced.emit()
