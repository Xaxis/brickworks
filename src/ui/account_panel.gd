## Who is signed in, and the way out.
##
## Opened from Account on the toolbar. Says which address this is, whether
## Brickworks could confirm it just now (the desktop keeps working offline
## once signed in, and says so here rather than pretending), what the
## account holds — the address, not the models — and signs out. Signing
## out switches off this tab's Claude connector, because the connector
## belongs to the account. On the web it says whether the browser agreed to
## keep the models, which live only there (StorageKeep).
##
## And whether Claude is connected to the account (2026-10-11): which of
## its apps, since when and when last used, with Disconnect Claude, which
## ends every connection at once — Claude's tokens stop working that
## moment, on every device. Or, not connected, a way to connect it.
##
## While the beta is open, its testers (betajoin, 2026-11-09): whether this
## account is one, and Join the beta testers or Leave the beta in one press
## (Account.join_beta, Account.leave_beta).
##
## The owner's account (MASTER_EMAIL) also gets a link to the admin page,
## on the web, where the page is.
##
## And what came into the account's feed since it was last opened
## (2026-10-18, api/people.js ?op=feed_count, supabase/follows.sql): new
## models and versions from people it follows, photos, comments and remixes
## of its models. Asked when somebody signs in, when the panel opens, when
## the window comes back to the front, and every five minutes; the count is
## on Account in the bar (feed_counted) and here, with Open your feed,
## which is the site's /feed. Opening the feed there clears it.
class_name AccountPanel
extends PanelContainer

## How big it would like to be, before the window has its say.
const WIDE := 420.0
const TALL := 480.0

var account: Account

var _who: Label
var _state: Label
var _kept: Label
var _admin: LinkButton
var _sign_out: Button
var _claude_box: VBoxContainer
var _claude_state: Label
var _claude_connect: LinkButton
var _claude_disconnect: Button
var _beta_box: VBoxContainer
var _beta_said: Label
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
var _feed_line: Label
var _feed_link: LinkButton
var _feed_asking := false
var _feed_asked_at := -INF

## Who is signed in, as the site's header draws them (api/_notifications.js
## feedCount's me): {handle, name, picture}; {} for an account with no
## profile (or none to be had: the address's letter); null while nobody has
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
	# A dialog's body (BwPanel): its title, "Your account", and its × are
	# the dialog's; every look a role of the theme (panels, 12-06).
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)

	_who = Label.new()
	_who.theme_type_variation = &"DialogBody"
	_who.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	column.add_child(_who)

	_state = _line("", 12, 0.7)
	column.add_child(_state)

	column.add_child(_line("Your account is your email address.", 12, 0.7))
	# Where the models are, and on the web whether the browser agreed to
	# keep them (StorageKeep): read again while the panel is open (_process).
	_kept = _line(StorageKeep.words(), 12, 0.7)
	column.add_child(_kept)

	# Your AI (Claude, ChatGPT, ...), connected to this account: shown once a
	# connector is given.
	_claude_box = VBoxContainer.new()
	_claude_box.theme_type_variation = &"FieldColumn"
	_claude_box.visible = false
	column.add_child(_claude_box)
	var claude_title := Label.new()
	claude_title.text = "Your AI"
	claude_title.theme_type_variation = &"SectionHeader"
	claude_title.uppercase = true
	_claude_box.add_child(claude_title)
	_claude_state = _line("", 12, 0.8)
	_claude_box.add_child(_claude_state)
	_claude_connect = LinkButton.new()
	_claude_connect.text = "Connect Claude"
	_claude_connect.tooltip_text = "Opens claude.ai with Brickworks filled in"
	_claude_connect.pressed.connect(func() -> void:
		if connector.connected() and connector.assistant == Assistants.CLAUDE:
			connector.open_in_claude()
			return
		connector.connect_assistant()
		_claude_state.text = connector.connect_words())
	# One row, side by side: stacked, the link's tooltip opened over
	# Disconnect Claude below it and took the click meant for it.
	var claude_row := HBoxContainer.new()
	claude_row.theme_type_variation = &"ButtonRow"
	_claude_box.add_child(claude_row)
	_claude_connect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	claude_row.add_child(_claude_connect)
	_claude_disconnect = Button.new()
	_claude_disconnect.text = "Disconnect Claude"
	_claude_disconnect.theme_type_variation = &"QuietButton"
	_claude_disconnect.focus_mode = Control.FOCUS_NONE
	_claude_disconnect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_claude_disconnect.tooltip_text = ("Every AI app connected to your Brickworks "
		+ "account loses it until you connect it again.")
	_claude_disconnect.pressed.connect(func() -> void:
		var ended: int = await connector.disconnect_claude()
		if ended < 0:
			_claude_state.text = "Could not reach Brickworks to disconnect. Try again.")
	claude_row.add_child(_claude_disconnect)

	# What came into the feed since it was last opened, and the way to it.
	_feed_line = _line("", 12, 0.85)
	_feed_line.visible = false
	column.add_child(_feed_line)
	_feed_link = LinkButton.new()
	_feed_link.text = "Open your feed"
	_feed_link.tooltip_text = ("New models from people you follow, and photos, comments "
		+ "and remixes of yours, on brickworks.diy")
	_feed_link.visible = false
	column.add_child(_feed_link)
	var every := Timer.new()
	every.wait_time = FEED_EVERY
	every.autostart = true
	every.timeout.connect(ask_feed)
	add_child(every)

	# The beta's testers: shown while the beta is open (_follow).
	_beta_box = VBoxContainer.new()
	_beta_box.theme_type_variation = &"FieldColumn"
	_beta_box.visible = false
	column.add_child(_beta_box)
	var beta_title := Label.new()
	beta_title.text = "Beta"
	beta_title.theme_type_variation = &"SectionHeader"
	beta_title.uppercase = true
	_beta_box.add_child(beta_title)
	_beta_said = _line("", 12, 0.8)
	_beta_box.add_child(_beta_said)
	_beta_press = Button.new()
	_beta_press.theme_type_variation = &"SecondaryButton"
	_beta_press.focus_mode = Control.FOCUS_NONE
	_beta_press.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_beta_press.pressed.connect(_beta_pressed)
	_beta_box.add_child(_beta_press)

	_admin = LinkButton.new()
	_admin.text = "Accounts and connectors (admin)"
	_admin.uri = "/admin"
	column.add_child(_admin)

	# Its one act at its foot, on the left as a secondary is: it only shows
	# who is signed in, so it has no primary, and its × closes it.
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	column.add_child(row)
	_sign_out = Button.new()
	_sign_out.text = "Sign out"
	_sign_out.theme_type_variation = &"SecondaryButton"
	_sign_out.focus_mode = Control.FOCUS_NONE
	_sign_out.tooltip_text = ("Sign out of Brickworks on this device. Your "
		+ "models stay here. Claude stops building in this tab, and stays "
		+ "connected to your account until you disconnect it.")
	_sign_out.pressed.connect(func() -> void:
		visible = false
		sign_out_wanted.emit())
	row.add_child(_sign_out)

	account.changed.connect(_follow)
	_follow()


func open() -> void:
	# Opened again, the row says where the account stands, not the last press.
	_beta_after = ""
	_follow()
	_kept.text = StorageKeep.words()
	visible = not visible
	if visible and connector != null and account.signed_in():
		connector.refresh_connections()
	if visible:
		ask_feed(true)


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


func _show_feed(count: int) -> void:
	feed_count = maxi(count, 0)
	var shown: String = "99+" if feed_count > 98 else str(feed_count)
	_feed_line.text = ("Nothing new in your feed." if feed_count == 0
		else "%s new in your feed since you last opened it." % shown)
	_feed_line.visible = account.signed_in()
	_feed_link.visible = account.signed_in()
	_feed_link.uri = (Origin.here() if OS.has_feature("web") else Deployment.api_base()) + "/feed"
	feed_counted.emit(feed_count)


## What it says of the feed, for probes and the browser flows.
func feed_words() -> String:
	return _feed_line.text if _feed_line != null and _feed_line.visible else ""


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
	if not visible or _kept == null:
		if not visible:
			Wake.rest(self)
		return
	var now: String = StorageKeep.words()
	if _kept.text != now:
		_kept.text = now


## Its controls, for the page to find.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	# Its close is its dialog's × (BwPanel), by the name a check pressed it by.
	var held: BwPanel = BwPanel.of(self)
	var named: Dictionary = {"sign_out": _sign_out}
	if held != null:
		named["account_done"] = held.dialog.close_button()
	if _feed_link.is_visible_in_tree():
		named["account_feed"] = _feed_link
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
	return _kept.text if _kept != null else ""


## Claude's half: the connector whose connections this shows, and this tab
## as Claude knows it, with the chats working in it (ClaudeTabView).
func use_connector(with: Node) -> void:
	connector = with
	_claude_box.visible = claude_shown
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
	var lines := PackedStringArray()
	for one: Variant in connector.connections:
		var it: Dictionary = one
		var line: String = "%s, connected %s" % [str(it.get("client", "Claude")),
			when(str(it.get("since", "")))]
		if it.get("last_used") != null:
			line += ", last used %s" % when(str(it.get("last_used", "")))
		lines.append(line)
	var names := PackedStringArray()
	for one: Variant in connector.connections:
		var client: String = str((one as Dictionary).get("client", "Claude"))
		if not names.has(client):
			names.append(client)
	var connected: String = ", ".join(names.slice(0, names.size() - 1)) + " and " + names[names.size() - 1] \
		if names.size() > 1 else "".join(names)
	if lines.is_empty() and connector.had_claude and claude:
		_claude_state.text = ("Not connected now. Connect Claude opens claude.ai "
			+ "with Brickworks filled in. " + ConnectorForm.ALREADY)
	elif lines.is_empty():
		_claude_state.text = ("Not connected. Connect %s once and it can build in any "
			% name + "Brickworks tab you have open, on your plan with it."
			if connector.connections_known else "Checking…")
	else:
		_claude_state.text = "Connected — %s can build in your open Brickworks tabs.\n" \
			% connected + "\n".join(lines)
	# Always one click to your AI: Connect while it is not connected, and
	# while Claude is, Open in Claude for the connector's tools and
	# permissions. Another app is connected again, or as well, with Connect.
	_claude_connect.text = ("Open in Claude" if claude and not lines.is_empty()
		else "Connect %s" % name)
	_claude_connect.tooltip_text = ("Opens your connectors in Claude, where Brickworks is"
		if claude and not lines.is_empty() else "Opens claude.ai with Brickworks filled in"
		if claude else "Adds Brickworks to %s, as Connect your AI in the assistant's column does" % name)
	_claude_disconnect.visible = not lines.is_empty()
	_claude_disconnect.text = "Disconnect %s" % connected if not connected.is_empty() else "Disconnect"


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


## A line of words in the role its size was: the dialog's words, or a quiet
## line of help.
func _line(text: String, size: int, _alpha: float) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = &"DialogBody" if size >= 13 else &"FieldHelp"
	return label


func _follow() -> void:
	if not account.signed_in():
		visible = false
	# Somebody new (signed in, or in as somebody else): asked at once, not
	# after the twenty seconds the last one's ask holds it.
	var someone_new: bool = account.signed_in() and _person_for != account.user_id
	_follow_person()
	if _feed_line != null:
		if account.signed_in():
			ask_feed(someone_new)
		elif feed_count != 0 or _feed_line.visible:
			_show_feed(0)
	_who.text = "Signed in as %s" % account.email if not account.email.is_empty() \
		else "Signed in"
	# Let in from what this device kept while it is renewed: what waits on
	# it says so (Account.renewing).
	_state.text = (Account.waiting_words("Saving to your account, sharing and Claude go on"
			if claude_shown else "Saving to your account and sharing go on")
		if account.renewing
		else "Brickworks could not be reached just now, so this is "
		+ "the account kept on this device. It is checked again when "
		+ "Brickworks can be reached." if account.offline
		else "Signed in on this device until you sign out.")
	_beta_box.visible = account.signed_in() and account.beta_open
	if not account.signed_in() or account.tester != _beta_after_tester:
		_beta_after = ""
	if not _beta_busy:
		_beta_said.text = (_beta_after if not _beta_after.is_empty()
			else "You are a beta tester. Thank you." if account.tester
			else "Brickworks is in open beta. Testers try new features first and tell us what is "
			+ "wrong; the first 100 we pick get a month of Pro.")
	_beta_press.text = "Leave the beta" if account.tester else "Join the beta testers"
	_beta_press.theme_type_variation = &"" if account.tester else &"DefaultButton"
	# The admin page is a page of the site, so only where the site is.
	_admin.visible = account.master and OS.has_feature("web")
	if _admin.visible:
		_admin.uri = Origin.here() + "/admin"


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
