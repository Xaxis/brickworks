## Your account: the menu on the face at the app bar's right (uxfixF,
## uxaudit4: a centred dialog of sentences with no face, profile, models or
## Settings), as GitHub's, Figma's and the site's own header menu
## (web/follow.js accountPart) are.
##
## Its head is who is signed in: their face (BwFace, as Account wears it),
## their name over @handle, or the address for an account with no profile.
## Then Your profile (the site's page of them, in the browser), Your models
## (File › Open, which lists the models kept here; where they are kept, and
## whether the browser agreed to keep them, is its tooltip: StorageKeep),
## Settings, and Sign out. Signing out switches off this tab's Claude
## connector, because the connector belongs to the account. A line under the
## head only while the account is the one kept on this device (the desktop
## works offline once signed in, and says so rather than pretending).
##
## Only where they apply, between Settings and Sign out: the owner's admin
## page (MASTER_EMAIL, on the web, where the page is); while the beta is open
## (betajoin, 2026-11-09), Join the beta testers or Leave the beta in one row
## (Account.join_beta, Account.leave_beta); and while the assistant is on
## (Settings, AI: off by default, the owner 12-06), whether your AI is
## connected to the account: which apps, since when and when last used, with
## Disconnect, which ends every connection at once (2026-10-11).
##
## On the face it is the design system's popover (BwPopover): this node, moved
## into it as it opens and home again as it shuts. A phone's More opens it as
## a sheet (BwPanel), the same rows.
##
## What came into the account's feed since it was last opened (2026-10-18,
## api/people.js ?op=feed_count, supabase/follows.sql) is asked here: when
## somebody signs in, when the menu opens, when the window comes back to the
## front, and every five minutes. News has one place, the bell: its count
## (feed_counted, ModelBar.show_feed_count) and a line in its list with Open,
## which is the site's /feed. Opening the feed there clears it.
class_name AccountPanel
extends PanelContainer

## How big it would like to be as a sheet, before the window has its say.
const WIDE := 420.0
const TALL := 480.0
## How wide the menu is on the face, as the site's account menu.
const MENU_WIDE := 280.0
## The face in its head.
const FACE := 36.0

var account: Account

## The face it opens under (ModelBar's Account), given by Main: the menu
## while it is in sight, else a sheet.
var anchor: Control = null

## A row asked for one of the app's commands (Shell.run): Your models is
## "open", Settings "settings".
signal command_wanted(command: String)

var _face: BwFace
var _who: Label
var _handle: Label
var _state: Label
var _profile: Button
var _models: Button
var _settings: Button
var _extras: HSeparator
var _admin: Button
var _sign_out: Button
var _claude_box: VBoxContainer
var _claude_state: Label
var _claude_connect: Button
var _claude_disconnect: Button
var _beta_box: VBoxContainer
var _beta_said: Label
## The popover it is in while it is the face's menu, and where it waits
## while shut (the sheet BwPanel keeps it in).
var _popover: BwPopover = null
var _home: Node = null
var _home_at: int = -1
# What the last press said, kept while the account is as it left it: the
# account's own refresh after joining or leaving redraws the row, and
# took the words away before they were read.
var _beta_after: String = ""
var _beta_after_tester: bool = false
var _beta_press: Button
var _beta_busy: bool = false
## Claude connected to this tab (ClaudeConnector, a Later class): set
## once the assistant's panel is made (Main._make_chat).
var connector: Node

## The person asked to sign out; the app switches the connector off and
## the sign-in screen comes back.
signal sign_out_wanted()

## How many things came into the feed since it was last opened: 0 when
## none, or nobody is signed in.
signal feed_counted(count: int)

## How often the count is asked again while signed in.
const FEED_EVERY := 300.0

var feed_count: int = 0
var _feed_asking := false
var _feed_asked_at := -INF

## Who is signed in, as the site's header draws them (api/_notifications.js
## feedCount's me): {handle, name, picture}; {} for an account with no
## profile (or none to be had: the minifigure made from the address, as the
## site draws it, BwFace.picture_of); null while nobody has
## said. Told with the feed's count, at sign-in, at the window's return, and
## every five minutes, so a picture saved on the site's Edit profile shows at
## the next telling; the account button and More's Account wear it (BwFace).
signal person_told(person: Variant)
var person: Variant = null
## Whose [member person] is (Account.user_id): a new account asks at once.
var _person_for: String = ""
## Where the last telling is kept for the next start: this browser's site
## keeps its header's (web/follow.js KEPT), the app its own (ShellPrefs).
const SITE_KEPT := "brickworks.me"
const KEPT := "account_face"


func setup(with_account: Account) -> void:
	account = with_account
	visible = false
	# On the ground of what holds it (the popover's, a sheet's), edge to edge,
	# as a side panel's page is; every look a role of the theme.
	theme_type_variation = &"FramePage"
	var column := VBoxContainer.new()
	column.theme_type_variation = &"PopoverColumn"
	column.custom_minimum_size.x = MENU_WIDE
	add_child(column)

	# Who: their face, and their name over @handle, as the site's menu.
	var head := HBoxContainer.new()
	head.name = "account_head"
	head.theme_type_variation = &"TitleRow"
	column.add_child(head)
	_face = BwFace.made(FACE)
	_face.name = "account_menu_face"
	head.add_child(_face)
	var names := VBoxContainer.new()
	names.theme_type_variation = &"FieldColumn"
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	_who = Label.new()
	_who.theme_type_variation = &"PanelTitle"
	_who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(_who)
	_handle = Label.new()
	_handle.theme_type_variation = &"FieldHelp"
	_handle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(_handle)
	# Only while the account is the one kept here, or being renewed.
	_state = _line("")
	column.add_child(_state)

	column.add_child(_rule())
	_profile = _row(column, "Your profile", "Your page on brickworks.diy, in your browser", _open_profile)
	_profile.name = "account_profile"
	# Where the models are, and on the web whether the browser agreed to keep
	# them (StorageKeep): its tooltip, read again while the menu is open.
	_models = _row(column, "Your models", StorageKeep.words(), func() -> void: _run("open"))
	_models.name = "account_models"
	_settings = _row(column, "Settings", "", func() -> void: _run("settings"))
	_settings.name = "account_settings"

	# What applies to this account alone, under a line of its own.
	_extras = _rule()
	column.add_child(_extras)
	# "Admin", the site's menu's word for the same row (web/follow.js adminPart).
	_admin = _row(column, "Admin", "Accounts and connectors, in your browser", func() -> void:
		Outside.open_link(Origin.here() + "/admin"))
	# The beta's testers: one row while the beta is open (_follow), what a
	# press said under it.
	_beta_box = VBoxContainer.new()
	_beta_box.theme_type_variation = &"FieldColumn"
	_beta_box.visible = false
	column.add_child(_beta_box)
	_beta_press = _row(_beta_box, "", "", _beta_pressed)
	_beta_said = _line("")
	_beta_box.add_child(_beta_said)

	# Your AI (Claude, ChatGPT, ...), connected to this account: only while
	# the assistant is on, and a connector given.
	_claude_box = VBoxContainer.new()
	_claude_box.theme_type_variation = &"FieldColumn"
	_claude_box.visible = false
	column.add_child(_claude_box)
	var claude_title := Label.new()
	claude_title.text = "Your AI"
	claude_title.theme_type_variation = &"SectionHeader"
	claude_title.uppercase = true
	_claude_box.add_child(claude_title)
	_claude_state = _line("")
	_claude_box.add_child(_claude_state)
	_claude_connect = _row(_claude_box, "Connect Claude", "Opens claude.ai with Brickworks filled in",
		func() -> void:
			if connector.connected() and connector.assistant == Assistants.CLAUDE:
				connector.open_in_claude()
				return
			connector.connect_assistant()
			_claude_state.text = connector.connect_words())
	_claude_disconnect = _row(_claude_box, "Disconnect Claude", "Every AI app connected to your Brickworks "
		+ "account loses it until you connect it again.", func() -> void:
			var ended: int = await connector.disconnect_claude()
			if ended < 0:
				_claude_state.text = "Could not reach Brickworks to disconnect. Try again.")

	var every := Timer.new()
	every.wait_time = FEED_EVERY
	every.autostart = true
	every.timeout.connect(ask_feed)
	add_child(every)

	column.add_child(_rule())
	_sign_out = _row(column, "Sign out", "Sign out of Brickworks on this device. Your models stay here.",
		func() -> void:
			visible = false
			sign_out_wanted.emit())
	_sign_out.name = "account_sign_out"

	# Shut by anything (Sign out, the account gone, a check): the popover too.
	visibility_changed.connect(func() -> void:
		if not visible and is_instance_valid(_popover):
			_popover.close())
	person_told.connect(func(_who_now: Variant) -> void: _say_person())
	account.changed.connect(_follow)
	_follow()


## Opened from the face, or More's Account on a phone; opened, shut. A menu
## is shut by a press beside it too (BwPopover), the face's among them.
func open() -> void:
	if visible:
		visible = false
		return
	# Opened again, the row says where the account stands, not the last press.
	_beta_after = ""
	_follow()
	_models.tooltip_text = StorageKeep.words()
	if _on_face():
		_into_popover()
	else:
		visible = true
	if connector != null and account.signed_in():
		connector.refresh_connections()
	ask_feed(true)


## Whether it is open now, as a menu or a sheet.
func is_open() -> bool:
	return visible


## The face's menu while the face is in sight and the window is not a
## phone's; else the sheet BwPanel keeps it in.
func _on_face() -> bool:
	if anchor == null or not anchor.is_visible_in_tree():
		return false
	if BwPanel.of(self) == null:
		return true
	var points: float = get_viewport().get_visible_rect().size.x / BwTheme.surface_scale_now()
	return not BwTheme.narrow(points)


## Into a popover under the face: moved out of its sheet's dialog, shown, and
## handed over. Its sheet's dialog leaves it be while it is out (BwPanel
## follows only a panel it holds).
func _into_popover() -> void:
	_home = get_parent()
	_home_at = get_index() if _home != null else -1
	if _home != null:
		_home.remove_child(self)
	visible = true
	_popover = BwPopover.open_at(anchor, self, tr("Your account"))
	_popover.closed.connect(_out_of_popover)


## The popover shut (a press beside it, Escape, another popover, a dialog):
## put away at once and this node home before the popover frees what it
## holds as it goes. Hidden first, so the popover going tells it nothing.
func _out_of_popover() -> void:
	var shown: BwPopover = _popover
	_popover = null
	visible = false
	if is_instance_valid(shown):
		shown.visible = false
	if get_parent() != null:
		get_parent().remove_child(self)
	if is_instance_valid(_home):
		_home.add_child(self)
		if _home_at >= 0:
			_home.move_child(self, mini(_home_at, _home.get_child_count() - 1))


## Your profile: the site's page of them, in the browser (a tab of its own on
## the web): /u/<handle>, which anyone can open, else /profile, the site's own.
func _open_profile() -> void:
	var handle: String = str((person as Dictionary).get("handle", "")) if person is Dictionary else ""
	var base: String = Origin.here() if OS.has_feature("web") else Deployment.api_base()
	visible = false
	Outside.open_link(base + ("/u/" + handle.uri_encode() if not handle.is_empty() else "/profile"))


## One of the app's commands, the menu put away first.
func _run(command: String) -> void:
	visible = false
	command_wanted.emit(command)


## Ask how many things came into the feed since it was last opened, and
## say it. Not more than once in 20 seconds unless [now]; never as nobody.
func ask_feed(now: bool = false) -> void:
	if not account.signed_in():
		_show_feed(0)
		return
	var at: float = Time.get_ticks_msec() / 1000.0
	if _feed_asking or (not now and at - _feed_asked_at < 20.0):
		return
	_feed_asking = true
	_feed_asked_at = at
	var asked_for: String = account.user_id
	var token: String = await account.access_token()
	if token.is_empty():
		_feed_asking = false
		_show_feed(0)
		_tell_person(null, asked_for)
		return
	var headers := PackedStringArray(["authorization: Bearer " + token])
	var result: Array = await PageFetch.ask(self, Deployment.api_base() + "/api/people?op=feed_count", headers,
		HTTPClient.METHOD_GET, "", 20.0)
	_feed_asking = false
	if account.user_id != asked_for:
		# Somebody else signed in while it was asked: about nobody here now.
		if account.signed_in():
			ask_feed.call_deferred(true)
		return
	var said: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) \
		if int(result[0]) == HTTPRequest.RESULT_SUCCESS and int(result[1]) == 200 else null
	if said is Dictionary and bool((said as Dictionary).get("signed_in", true)):
		# null: an account with no profile, drawn from its address.
		var me: Variant = (said as Dictionary).get("me")
		_tell_person(me if me is Dictionary else {}, asked_for)
		_show_feed(int((said as Dictionary).get("count", 0)))
		var notices: Variant = (said as Dictionary).get("notifications")
		if notices is float or notices is int:
			_ask_honours(int(notices), token, asked_for)
	else:
		_tell_person(null, asked_for)


## [param me] as the deployment said it ({handle, name, picture}, {} for no
## profile; null when it could not be asked) for [param whose] account: kept
## and shown. Not asked, an account told nothing yet is drawn from its
## address ({}, kept nowhere) rather than left waiting; one told before
## keeps what it was told.
func _tell_person(me: Variant, whose: String) -> void:
	if whose != account.user_id or not account.signed_in():
		return
	_person_for = whose
	if me == null:
		if person != null:
			return
		person = {}
		person_told.emit(person)
		return
	var told: Dictionary = {}
	for key: String in ["handle", "name", "picture"]:
		if (me as Dictionary).get(key) is String and not str((me as Dictionary)[key]).is_empty():
			told[key] = str((me as Dictionary)[key])
	ShellPrefs.put(KEPT, {"user_id": whose, "person": told})
	if person is Dictionary and person == told:
		return
	person = told
	person_told.emit(person)


## Who the account signed in was last told to be, kept on this device (the
## site's header's, in a browser, when it is this account's), or null.
func kept_person() -> Variant:
	if not account.signed_in() or account.user_id.is_empty():
		return null
	if OS.has_feature("web"):
		var text: Variant = JavaScriptBridge.eval(
			"(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()"
			% JSON.stringify(SITE_KEPT), true)
		var kept: Variant = JSON.parse_string(str(text)) if not str(text).is_empty() else null
		if kept is Dictionary and str((kept as Dictionary).get("email", "")) == account.email \
				and (kept as Dictionary).has("me"):
			var me: Variant = (kept as Dictionary)["me"]
			return me if me is Dictionary else {}
	var own: Variant = ShellPrefs.value(KEPT)
	if own is Dictionary and str((own as Dictionary).get("user_id", "")) == account.user_id \
			and (own as Dictionary).get("person") is Dictionary:
		return (own as Dictionary)["person"]
	return null


## The account changed: whoever it is now, from what was kept for them until
## the deployment says; nobody, and nothing kept.
func _follow_person() -> void:
	if not account.signed_in():
		if person != null or not _person_for.is_empty():
			person = null
			_person_for = ""
			ShellPrefs.put(KEPT, {})
			person_told.emit(null)
		return
	if _person_for == account.user_id:
		return
	_person_for = account.user_id
	person = kept_person()
	person_told.emit(person)


var _feed_told: bool = false


## The count told: the bell says it (feed_counted, ModelBar.show_feed_count).
func _show_feed(count: int) -> void:
	feed_count = maxi(count, 0)
	_feed_told = account.signed_in()
	feed_counted.emit(feed_count)
	if not account.signed_in():
		_honours_for = -1
		tell_honours({})


## The bell's honours (featuredtell, docs/APP_UX16.md F7): a level reached,
## and a model of theirs the gallery featured today or made this week's pick,
## each a line of the bell's list in the words the site's bell says it
## (api/_notifications.js noticeSaid, in the studio's language), with Open:
## its page, read there as the site's bell reads it. The newest five groups
## (op=notifications&most=5, which marks nothing seen) are asked only when the
## count of notifications moved, never on a clock of their own.
const HONOUR := "honour_"
var _honours_for: int = -1


func _ask_honours(notices: int, token: String, asked_for: String) -> void:
	if notices == _honours_for:
		return
	_honours_for = notices
	if notices <= 0:
		tell_honours({})
		return
	var headers := PackedStringArray(["authorization: Bearer " + token])
	var result: Array = await PageFetch.ask(self, Deployment.api_base() + "/api/people?op=notifications&most=5&lang="
		+ Language.current().uri_encode(), headers, HTTPClient.METHOD_GET, "", 20.0)
	if account.user_id != asked_for or not account.signed_in():
		return
	var said: Variant = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8()) \
		if int(result[0]) == HTTPRequest.RESULT_SUCCESS and int(result[1]) == 200 else null
	if said is Dictionary:
		tell_honours(said as Dictionary)
	else:
		# Asked again at the next telling of the count.
		_honours_for = -1


## What the bell says of [param answer] (op=notifications&most=5's): each
## unread group whose newest line is a level reached or a model featured or
## picked, as {id, words, detail, link, read}: the line, its group's name (the
## model, "Your achievements") in the muted ink under it as the site's bell has
## it over it, and [read] the body of op=notifications_read that marks it read.
## Pure, for the probe.
static func honours_of(answer: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var groups: Variant = answer.get("groups")
	for one: Variant in (groups if groups is Array else []):
		if not one is Dictionary or not bool((one as Dictionary).get("unread", false)):
			continue
		var group: Dictionary = one
		var rows: Variant = group.get("rows")
		if not rows is Array or (rows as Array).is_empty() or not (rows as Array)[0] is Dictionary:
			continue
		var row: Dictionary = (rows as Array)[0]
		var kind: String = str(row.get("kind", ""))
		var model: String = str(group.get("model", ""))
		var levelled: bool = bool(group.get("achievements", false)) and kind == "achievement"
		if not levelled and not (kind == "featured" and model.length() == 10):
			continue
		var link: String = str(row.get("link", group.get("link", "")))
		if not link.begins_with("https://") and not link.begins_with("http://"):
			continue
		var who: Variant = row.get("who")
		var words: String = str(row.get("line", "")).replace("{who}", str(who) if who != null else "")
		out.append({"id": HONOUR + ("achievements" if levelled else model), "words": words.strip_edges(),
			"detail": str(group.get("name", "")).strip_edges(), "link": link,
			"read": {"achievements": true} if levelled else {"model": model}})
	return out


## [param answer]'s honours in the bell, each once (an id a group): one listed
## already in the same words is left as it is, seen or not, so a count that
## moves never lights the bell again for it; those no longer unread go.
func tell_honours(answer: Dictionary) -> void:
	var told: Array[Dictionary] = honours_of(answer)
	var ids: Array = told.map(func(one: Dictionary) -> String: return str(one["id"]))
	var listed: Dictionary = {}
	for item: Dictionary in Notices.items():
		if str(item["id"]).begins_with(HONOUR) and not ids.has(str(item["id"])):
			Notices.drop(str(item["id"]))
		elif str(item["id"]).begins_with(HONOUR):
			listed[str(item["id"])] = str(item["words"]) + "\n" + str(item["detail"])
	for one: Dictionary in told:
		if str(listed.get(str(one["id"]), "")) == str(one["words"]) + "\n" + str(one["detail"]):
			continue
		var link: String = str(one["link"])
		var body: String = JSON.stringify(one["read"])
		Notices.post(str(one["id"]), str(one["words"]), tr("Open"), func() -> void:
			Outside.open_link(link)
			_read_honour(body), str(one["detail"]), "trophy", false, true)


## An honour opened: read on the server, as the site's bell's row reads it.
func _read_honour(body: String) -> void:
	if not account.signed_in():
		return
	var token: String = await account.access_token()
	if token.is_empty():
		return
	await PageFetch.ask(self, Deployment.api_base() + "/api/people?op=notifications_read",
		PackedStringArray(["authorization: Bearer " + token, "content-type: application/json"]),
		HTTPClient.METHOD_POST, body, 20.0)


## What the bell's list says of the feed, for probes and the browser flows
## (follows_flow): "" until it is told, or while nobody is signed in.
func feed_words() -> String:
	if not _feed_told or not account.signed_in():
		return ""
	if feed_count == 0:
		return "Nothing new in your feed."
	return tr("%s new in your feed") % ("99+" if feed_count > 98 else str(feed_count))


## Back to the front (another tab had the feed open, say): asked again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and account != null:
		ask_feed()


## Where the models are kept, as the browser says it now, for as long as the
## panel is open. It was read once as the panel opened, and the browser can
## answer after that: Firefox asks the person, and the read is up to 400 ms
## old (StorageKeep.state). Opened just as Chromium agreed, the panel said
## the browser had not answered, and went on saying it (keep_flow, 2026-10-14).
func _process(_delta: float) -> void:
	if not visible or _models == null:
		if not visible:
			Wake.rest(self)
		return
	var now: String = StorageKeep.words()
	if _models.tooltip_text != now:
		_models.tooltip_text = now


## Its controls, for the page to find.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var named: Dictionary = {"sign_out": _sign_out, "account_profile": _profile, "account_models": _models,
		"account_settings": _settings}
	# What shuts it, by the name a check pressed it by: on the face, the face
	# again (a press beside the menu, as a person shuts one); in a sheet, its ×.
	var held: BwPanel = BwPanel.of(self)
	if is_instance_valid(_popover) and anchor != null:
		named["account_done"] = anchor
	elif held != null and held.is_open():
		named["account_done"] = held.dialog.close_button()
	if _admin.is_visible_in_tree():
		named["account_admin"] = _admin
	if _claude_disconnect.is_visible_in_tree():
		named["account_disconnect_claude"] = _claude_disconnect
	if _claude_connect.is_visible_in_tree():
		named["account_connect_claude"] = _claude_connect
	if _beta_press.is_visible_in_tree():
		named["account_beta"] = _beta_press
	if _tab_view != null:
		named.merge(_tab_view.controls_by_name())
	return named


## What it says about where the models are kept, as it says it now.
func storage_words() -> String:
	return _models.tooltip_text if _models != null else ""


## Claude's half: the connector whose connections this shows, and this tab
## as Claude knows it, with the chats working in it (ClaudeTabView).
func use_connector(with: Node) -> void:
	connector = with
	_claude_box.visible = claude_shown
	_fit_extras()
	_tab_view = ClaudeTabView.new()
	_tab_view.prefix = "account_"
	_claude_box.add_child(_tab_view)
	_claude_box.move_child(_tab_view, _claude_state.get_index() + 1)
	_tab_view.setup(connector)
	connector.connections_changed.connect(func(_now: Array) -> void: _show_claude())
	connector.assistant_chosen.connect(func(_id: String) -> void: _show_claude())
	_show_claude()


var _tab_view: ClaudeTabView = null


## What this tab's Claude part says, for probes.
func tab_words() -> String:
	return _tab_view.words() if _tab_view != null and _tab_view.is_visible_in_tree() else ""


## Settings, Assistant (AI): off, nothing here speaks of Claude.
var claude_shown: bool = true


func show_claude(on: bool) -> void:
	claude_shown = on
	_claude_box.visible = on and connector != null
	_fit_extras()
	_sign_out.tooltip_text = "Sign out of Brickworks on this device. Your models stay here." \
		+ (" Your AI stops building in this tab, and stays connected to your account "
			+ "until you disconnect it." if on else "")


## Which AI apps are connected to this account, since when and when last
## used; or that none is. Connect is the chosen one's (Connect your AI).
func _show_claude() -> void:
	if connector == null:
		return
	var name: String = connector.assistant_name()
	var claude: bool = connector.assistant == Assistants.CLAUDE
	var lines: PackedStringArray = connection_lines(connector.connections)
	var names := PackedStringArray()
	for one: Variant in connector.connections:
		var client: String = str((one as Dictionary).get("client", "Claude"))
		if not names.has(client):
			names.append(client)
	if lines.is_empty() and connector.had_claude and claude:
		_claude_state.text = ("Not connected now. Connect Claude opens claude.ai "
			+ "with Brickworks filled in. " + ConnectorForm.ALREADY)
	elif lines.is_empty():
		_claude_state.text = ("Not connected. Connect %s once and it can build in any "
			% name + "Brickworks tab you have open, on your plan with it."
			if connector.connections_known else "Checking…")
	else:
		_claude_state.text = Language.named("Connected — %s can build in your open Brickworks tabs.",
			"Connected — %s and %s can build in your open Brickworks tabs.", names) + "\n" + "\n".join(lines)
	# Always one click to your AI: Connect while it is not connected, and
	# while Claude is, Open in Claude for the connector's tools and
	# permissions. Another app is connected again, or as well, with Connect.
	_claude_connect.text = ("Open in Claude" if claude and not lines.is_empty()
		else "Connect %s" % name)
	_claude_connect.tooltip_text = ("Opens your connectors in Claude, where Brickworks is"
		if claude and not lines.is_empty() else "Opens claude.ai with Brickworks filled in"
		if claude else "Adds Brickworks to %s, as Connect your AI in the assistant's column does" % name)
	_claude_disconnect.visible = not lines.is_empty()
	_claude_disconnect.text = Language.named("Disconnect %s", "Disconnect %s and %s", names) \
		if not names.is_empty() else "Disconnect"


## A line for each app connected, never one repeated: a connection is told
## by its app alone (a grant keeps the app's name, its address and what it
## called itself, the same for each of one person's Claude connections, and
## no device), so an app's several are one line, how many and when one was
## last used ("Claude, 3 connections, last used today at 14:05"). Three
## grants read as three identical lines before (reds6, 12-22).
static func connection_lines(connections: Array) -> PackedStringArray:
	var order := PackedStringArray()
	var by_app: Dictionary = {}
	for one: Variant in connections:
		var it: Dictionary = one
		var app: String = str(it.get("client", "Claude"))
		if not by_app.has(app):
			order.append(app)
			by_app[app] = []
		(by_app[app] as Array).append(it)
	var lines := PackedStringArray()
	for app: String in order:
		var its: Array = by_app[app]
		var used: String = ""
		for it: Dictionary in its:
			if it.get("last_used") != null and _later(str(it["last_used"]), used):
				used = str(it["last_used"])
		if its.size() == 1:
			var line: String = "%s, connected %s" % [app, when(str((its[0] as Dictionary).get("since", "")))]
			lines.append(line + (", last used %s" % when(used) if not used.is_empty() else ""))
		elif used.is_empty():
			lines.append(Language.count(its.size(), "%s, %d connection, none used yet",
				"%s, %d connections, none used yet") % [app, its.size()])
		else:
			lines.append(Language.count(its.size(), "%s, %d connection, last used %s",
				"%s, %d connections, last used %s") % [app, its.size(), when(used)])
	return lines


## Whether ISO time [param iso] is after [param than] ("" is before any). One
## too short to read is "just now", as [method when] says it.
static func _later(iso: String, than: String) -> bool:
	if than.is_empty() or iso.length() < 19:
		return true
	if than.length() < 19:
		return false
	return Time.get_unix_time_from_datetime_string(iso.substr(0, 19)) \
		> Time.get_unix_time_from_datetime_string(than.substr(0, 19))


## An ISO time from the deployment, in words: "today at 14:05", or "11 Oct".
static func when(iso: String) -> String:
	if iso.length() < 19:
		return "just now"
	var utc: int = Time.get_unix_time_from_datetime_string(iso.substr(0, 19))
	var local: int = utc + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var then: Dictionary = Time.get_datetime_dict_from_unix_time(local)
	var now: Dictionary = Time.get_datetime_dict_from_system()
	if then.year == now.year and then.month == now.month and then.day == now.day:
		return "today at %02d:%02d" % [then.hour, then.minute]
	var months: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
		"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s" % [then.day, months[int(then.month) - 1]]


## A quiet line of words, wrapped at the menu's width: measured at none, a
## wrapping line is a letter wide and the menu as tall as the window.
func _line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = &"FieldHelp"
	label.custom_minimum_size.x = MENU_WIDE
	return label


## A row of the menu (ListRow, as every list's and menu's row: the whole row
## the target, lit under the pointer), in [param into].
func _row(into: Container, words: String, tip: String, pressed: Callable) -> Button:
	var row := Button.new()
	row.text = words
	row.tooltip_text = tip
	row.theme_type_variation = &"ListRow"
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.pressed.connect(pressed)
	into.add_child(row)
	return row


## A line between the menu's groups (FrameLine, the one line role).
func _rule() -> HSeparator:
	var rule := HSeparator.new()
	rule.theme_type_variation = &"FrameLine"
	return rule


## The line over the rows for this account alone, only while one shows.
func _fit_extras() -> void:
	if _extras != null:
		_extras.visible = _admin.visible or _beta_box.visible or _claude_box.visible


## Who it is in its head, as the site's menu draws them: their face, their
## name (or "Signed in") over @handle (or the address, never a made-up one).
## The address in full in the head's tooltip.
func _say_person() -> void:
	var me: Dictionary = person if person is Dictionary else {}
	_who.text = str(me.get("name", "")) if not str(me.get("name", "")).is_empty() else tr("Signed in")
	var handle: String = str(me.get("handle", ""))
	_handle.text = "@" + handle if not handle.is_empty() \
		else "" if Account.made_up(account.email) else account.email
	_handle.visible = not _handle.text.is_empty()
	var head: Control = _who.get_parent().get_parent() as Control
	head.tooltip_text = tr("Signed in as %s") % account.email if not account.email.is_empty() \
		and not Account.made_up(account.email) else ""
	# The face the account button wears (ModelBar.dress_face: their picture
	# or minifigure over their letter on their colour), and until the
	# deployment has said who, or with no profile, the minifigure made from
	# the address, as the site's menu draws it (web/follow.js avatarOf,
	# minifigOf), its letter on its colour only while it comes: never a
	# blank circle (uxfixF). Breathing only with no address at all.
	if person is Dictionary or not account.email.is_empty():
		_face.show_person(me, account.email)
	else:
		_face.show_waiting()


func _follow() -> void:
	if not account.signed_in():
		visible = false
	# Somebody new (signed in, or in as somebody else): asked at once, not
	# after the twenty seconds the last one's ask holds it.
	var someone_new: bool = account.signed_in() and _person_for != account.user_id
	_follow_person()
	if account.signed_in():
		ask_feed(someone_new)
	elif feed_count != 0 or _feed_told:
		_show_feed(0)
	_say_person()
	# Let in from what this device kept while it is renewed: what waits on
	# it says so (Account.renewing). Signed in as usual, nothing.
	_state.text = (Account.waiting_words("Saving to your account, sharing and Claude go on"
			if claude_shown else "Saving to your account and sharing go on")
		if account.renewing
		else "Brickworks could not be reached just now, so this is "
		+ "the account kept on this device. It is checked again when "
		+ "Brickworks can be reached." if account.offline
		else "")
	_state.visible = not _state.text.is_empty()
	_beta_box.visible = account.signed_in() and account.beta_open
	if not account.signed_in() or account.tester != _beta_after_tester:
		_beta_after = ""
	# One row: what it does, the pitch its tooltip; under it only what a
	# press said, or that they are a tester.
	if not _beta_busy:
		_beta_said.text = (_beta_after if not _beta_after.is_empty()
			else "You are a beta tester. Thank you." if account.tester else "")
		_beta_said.visible = not _beta_said.text.is_empty()
	_beta_press.text = "Leave the beta" if account.tester else "Join the beta testers"
	_beta_press.tooltip_text = ("" if account.tester
		else "Brickworks is in open beta. Testers try new features first and tell us what is "
		+ "wrong; the first 100 we pick get a month of Pro.")
	# The admin page is a page of the site, so only where the site is.
	_admin.visible = account.master and OS.has_feature("web")
	_fit_extras()


## Join the beta's testers, or leave them, in one press.
func _beta_pressed() -> void:
	if _beta_busy:
		return
	_beta_busy = true
	_beta_press.disabled = true
	var leaving: bool = account.tester
	var problem: String = ""
	if leaving:
		problem = await account.leave_beta()
	else:
		problem = await account.join_beta("app_settings")
	_beta_busy = false
	_beta_press.disabled = false
	_beta_after_tester = account.tester
	_beta_after = (problem if not problem.is_empty()
		else "You left the beta. Join again any time." if leaving
		else "Joined. You are a beta tester.")
	_follow()
