## Who is using Brickworks: signing in, staying signed in, signing out.
##
## The studio is anybody's (trystudio, 2026-12-09, retiring the 2026-10-11
## rule that everyone signs in first: 34 of 49 studio visits left without a
## part, every sign-in press came before any part): a stranger builds at
## once, signed out, their models saved on the device. The account is asked
## for in place, saying what it gives, only at an act that needs one
## (publishing, Build together, comments, Ask the builders, Talk, the
## connector, keeping models with it): one door, [method ask], which the
## app answers with the sign-in screen's purpose mode ([SignInGate]). Signed
## in, the models saved here go up to the account by its own sync
## ([CloudModels]: one here the account never had is sent as new). An
## account is an email address and nothing else. There is no password: the person asks
## for a code ([method request_code], api/otp.js emails it) and types it
## in ([method verify_code], redeemed with Supabase directly, so the
## session is between them and Supabase and passes through nothing of
## ours). There is no separate sign-up either: a code for an address
## nobody has used makes the account when it is redeemed.
##
## Supabase issues a short-lived access token and a long-lived refresh
## token. Only the refresh token is kept, with the address it belongs to
## and where to redeem it: in the browser's storage for this site on the
## web (localStorage, so it is there the moment the page reloads), and in
## the app's data directory on the desktop. Either is readable by anything
## else running as the person, which is what it is — the models saved
## beside it are too. It holds nothing but a token for this one service,
## and signing out revokes it.
##
## Signed in stays signed in. A reload, or a restart of the desktop app,
## renews the kept session with Supabase, behind the model the person left:
## they are let in at once ([member renewing]), and only what needs the
## account itself waits for the renewal. And the desktop works offline
## once signed in: if Supabase cannot be reached at all, the person kept on
## this device is trusted until it can be, and the account panel says so.
## Only Supabase saying no — the session was revoked, or ran out — signs
## anyone out.
##
## On the desktop, orangecheck too (2026-10-24, [method
## sign_in_with_orangecheck]): its sign-in opens in the person's own
## browser and hands a one-time code back to this app on 127.0.0.1
## ([OrangecheckSignIn]); the deployment trades it for a session like the
## site's own orangecheck sign-in gives, which is kept as a code's is.
##
## Accounts are for 13 and over (2026-11-03): an answer under 13 to the age
## question deletes the account just made, on the deployment (api/account.js),
## and this device keeps that it was told, nothing about the person
## ([member refused]), so the sign-in screen says so at once from then on and
## a new account signed in here is not asked again but deleted the same way
## ([method _refuse_again]). An account that answered 13 or over, a parent's,
## signs in here as anywhere.
##
## What the account is for, so far: the platform asks for one, and a Claude
## connector belongs to one (api/mcp.js records the owner when a signed-in
## tab switches it on). The assistant still runs on the person's own key or
## their own Claude plan; nothing here is billed.
class_name Account
extends Node

## Where the session is kept on the desktop, and under what name in the
## browser's storage. A probe points these elsewhere so it never touches
## the session this machine uses.
static var where: String = "user://session.json"
static var web_key: String = "brickworks.session"
## Where this device keeps that it was told accounts are for 13 and over:
## a file holding "1" on the desktop, and the site's own key in the
## browser's storage (web/account.js REFUSED), so the site and the app say
## it alike. A probe points these elsewhere too.
static var refused_where: String = "user://age_refused"
static var refused_key: String = "brickworks.age_refused"
## Whether Sign in with orangecheck opens the person's browser. Off in a
## probe, which opens [member orangecheck_link] in a browser of its own.
static var opens_browser: bool = true

## Renew this far before the access token runs out, so a request that
## starts just under the wire does not fail halfway through.
const REFRESH_MARGIN := 120.0

## CHECKING: the deployment, or a kept session, is still being asked.
## SIGNED_OUT: nobody; the gate asks for an address. SIGNED_IN: somebody,
## confirmed by Supabase or, offline, kept on this device. UNREACHABLE:
## nobody, and nowhere to sign in either — offline on a first run.
## NOT_NEEDED: this deployment has no accounts, so nobody is asked.
enum State { CHECKING, SIGNED_OUT, SIGNED_IN, UNREACHABLE, NOT_NEEDED }

var state: int = State.CHECKING
var email: String = ""
var user_id: String = ""
## Whether this is the owner's account (MASTER_EMAIL on the deployment),
## which can open the admin page. The deployment says; the app only shows.
var master: bool = false
## Whether this account is a beta tester (its beta application approved),
## and the early features it may use before everyone (api/_early.js): the
## deployment says, the app only shows ([method early_on]).
var tester: bool = false
var early: Array[String] = []
## The beta (betajoin, 2026-11-09), as the deployment said at sign-in:
## whether it is open (Account's Beta row), and whether this account's
## welcome is due (a new account, not yet asked whether to join its
## testers), which the sign-in screen shows once the age question is
## answered ([method join_beta], [method leave_beta]).
## The top bar's Report a bug and the error notices' Report this show
## while it is open (bugreport). The deployment says, the app only shows.
var beta_open: bool = false
var beta_welcome: bool = false
## Signed in from what this device kept, because Supabase could not be
## reached to confirm it.
var offline: bool = false
## Signed in from what this device kept while Supabase is asked to renew
## it, at start-up: a returning person is let in at once, their model in
## front of them, rather than waiting on "Signing you in…" (walk256's A17:
## about 18 s at every load on the web). What needs the account itself
## (saving to it, sharing, Claude) waits for the answer in [method
## access_token], and says so where it waits. Refused, they are signed out
## and the sign-in screen says why, as before.
var renewing: bool = false
## Why the last session ended, in words, for the gate to say. Empty when
## nothing ended — a first visit, or a sign-out the person asked for.
var ended: String = ""
## The age question (2026-10-18, supabase/trust.sql), asked once: whether
## the deployment wants it answered, and the answer as it keeps it — true
## for 13 or over, null when not said or not known (false only for a row
## from before 2026-11-03: an answer under 13 now deletes the account).
## Only the deployment decides; the app asks and shows.
var age_ask: bool = false
var over_13: Variant = null
## Asking the deployment who this is, just after somebody typed their
## code: the sign-in screen stays up for that one request, so the age
## question, when there is one, comes before the builder rather than over
## it. Not at a start with a kept session, which lets them in at once and
## puts the screen back up only if there is a question (an account from
## before it, asked once at its next visit): a returning visitor waits for
## nothing.
var asking_who: bool = false
## This device was told accounts are for 13 and over (kept where
## [member refused_where] says), and the account it was told for deleted
## just now, this run: the screen says the account is gone too.
var refused: bool = false
var refused_now: bool = false

## What the deployment said about itself: whether it has accounts, and
## where to sign in. Set before this is added to the tree.
var deployment: Deployment
## Whether the session kept on this device is read and written. Off for a
## run nobody is sitting at — a probe, a headless or command-line run —
## which starts signed out and leaves the person's own session alone:
## renewing it replaces it, and two runs renewing the same one at once can
## end it. Set before this is added to the tree.
var keeps: bool = true
## How many digits the code just emailed has, as the deployment says
## (api/otp.js `digits`, since signinux 2026-11-13): the sign-in form draws
## a box for each. Supabase's mailer_otp_length, eight on this project; a
## deployment from before says nothing, and eight it is.
var code_digits: int = 8

var _url: String = ""
var _key: String = ""
var _access: String = ""
var _refresh: String = ""
var _expires_at: float = 0.0
var _renewing: bool = false
## The orangecheck sign-in waiting on the browser, if one is, and the link
## it opened there.
var _orangecheck: OrangecheckSignIn
var orangecheck_link: String = ""
## How the last renewal went, for a caller that waited on one in flight.
var _last_renewal: String = "unreachable"

## Emitted whenever any of the above changes, so the UI can redraw
## without polling.
signal changed
## A new account's sign-up finished here: its age question answered 13 or
## over, as the page is told (SIGNED_UP_EVENT). KeepAsk counts its own.
signal signed_up
## A renewal finished, so anyone waiting on one can go on.
signal _renewed
## The start-up renewal of a kept session ([member renewing]) is answered,
## one way or the other.
signal _confirmed


func _ready() -> void:
	if keeps:
		_load()
		refused = _read_refused()
	boot()
	# In a browser, the site's other tabs; on the desktop, the app's other
	# windows, which keep the session in the same file (desktopparity: a
	# signed-out window stayed so until it was started again).
	if keeps:
		var looking := Timer.new()
		looking.wait_time = LOOK_ELSEWHERE_S
		looking.timeout.connect(_look_elsewhere)
		add_child(looking)
		looking.start()


## How often a tab signed out looks for a sign-in made in another of this
## site's tabs (on the desktop, another of the app's windows), in seconds.
const LOOK_ELSEWHERE_S := 1.5


## Signed out in a browser tab, a sign-in made in another tab of this site
## (the model's page, /profile, another studio tab) is taken up here: its
## session is kept where every tab keeps it, so this tab renews it as at
## start and the sign-in screen goes, with what it was waiting on carried
## on (a stranger's Open in Brickworks, signed in on the model's page in a
## second tab: firstminute, 2026-11-23). Before, the screen stayed until
## the tab was reloaded. A device told accounts are for 13 and over is left
## as it is.
func _look_elsewhere() -> void:
	# Signed in and asking the age question another window has answered:
	# asked again, and closed when the deployment says it is answered.
	if _age_answered_elsewhere():
		_ask_who()
		return
	if state != State.SIGNED_OUT or refused or not _refresh.is_empty():
		return
	var kept: Dictionary = _read()
	if str(kept.get("refresh_token", "")).is_empty() or str(kept.get("email", "")).is_empty():
		return
	_load()
	ended = ""
	boot()


func signed_in() -> bool:
	return state == State.SIGNED_IN


## Signed in with nothing of signing up left to do: who this is answered
## ([member asking_who]), the age question answered ([member age_ask]) and
## the beta's welcome said ([member beta_welcome]). An act that asked for the
## account ([method ask]) goes on only then. It went on at [method
## signed_in], the instant the code was taken: Share's Publish came back
## over a new account's age question, which stood under it answering every
## press while nothing on screen did (uxaudit7 #1).
func wholly_in() -> bool:
	return signed_in() and not asking_who and not age_ask and not beta_welcome


## Whether [param address] is an orangecheck account's made-up one
## (web/account.js madeUp), never shown as theirs.
static func made_up(address: String) -> bool:
	return address.to_lower().ends_with("@oc.brickworks.diy")


## Whether what needs an account may go on: somebody is signed in, or this
## deployment has no accounts to sign in to.
func lets_in() -> bool:
	return state == State.SIGNED_IN or state == State.NOT_NEEDED


## Whether who is here is known: anything but still asking the deployment.
## The studio is anybody's, so what waited on a sign-in at start (a copy
## asked for by a link, Share or Settings asked by the address) waits only
## on this now (trystudio).
func known() -> bool:
	return state != State.CHECKING


## The account asked for one act ([param purpose], the sign-in screen's
## title: "Sign in to publish"), with what it gives ([param gives], the line
## under it): the one door every act that needs an account goes through
## (trystudio). The app puts it up in place ([signal ask_wanted], Main's
## SignInGate in its purpose mode) and answers [method answer]. True once
## somebody is wholly in ([method wholly_in]: signed in, and the age question
## and the beta's welcome answered), at once when they are already; false at
## Not now, on a deployment with no accounts. With nobody to show the screen
## (a probe, a command line), whether somebody is signed in.
func ask(purpose: String, gives: String = "") -> bool:
	if wholly_in():
		return true
	if state == State.NOT_NEEDED or ask_wanted.get_connections().is_empty():
		return signed_in()
	asked_for = purpose
	ask_wanted.emit(purpose, gives)
	var yes: bool = await _answered
	asked_for = ""
	return yes


## The sign-in screen asked by [method ask] answered: let in ([param yes]),
## or put away with Not now.
func answer(yes: bool) -> void:
	_answered.emit(yes)


## Each act that needs an account, with the door's title and what the
## account gives for it ([method ask_for]): said in place, never "sign in"
## alone (growth1's walk: every ask said what the press does, none what the
## account gives).
const DOORS := {
	"account": ["Sign in to Brickworks", "Keep your models on every device you sign in on, share them "
		+ "with a link and build with friends. Building needs no account."],
	"keep": ["Keep your models with an account", "What you saved on this device goes up to your account "
		+ "and opens wherever you sign in. Nothing here is lost."],
	"publish": ["Sign in to publish", "A link anyone can open, with your name on it."],
	# The first build's Put it in the village (village, api/_village.js).
	"village": ["Sign in to put your house in the Brickworks village", "It goes on the next plot of one shared "
		+ "village, beside everyone else's first house. Building needs no account."],
	# Share's line under a link made with no account (uxfixW).
	"list": ["Sign in to list it in the gallery", "Anyone can find it there, with your name on it. "
		+ "The link you made stays the same, and becomes yours."],
	"together": ["Sign in to build together", "Build this model live with someone else, each on your own "
		+ "device, and see their parts go down as they place them."],
	"join": ["Sign in to join the build", "Someone sent you a link to build with them, live. You join as "
		+ "soon as you are in."],
	# In a build as a guest (reds10): signing in keeps them in it as themselves.
	"chat": ["Sign in to chat", "You stay in this build, and every part you put down stays yours. "
		+ "Chat opens once you are in and have answered one question."],
	"ask": ["Sign in to ask the builders", "Your question goes to Talk's Help with your name on it, and "
		+ "the answers come to your bell."],
	"connector": ["Sign in to connect Claude", "A Claude connector belongs to an account: Claude builds in "
		+ "this tab while you are signed in."],
	"comment": ["Sign in to comment", "Your comment goes on the model's page with your name, and replies "
		+ "come to your bell."],
	# Share's line under a made link (growthA, uxaudit14 #1): the address typed
	# there is the account's, its code already on its way.
	"watch": ["Sign in to hear when someone opens your link", "We email you when someone opens it or makes "
		+ "their own version, at most once a day. The link becomes yours."],
}


## [method ask] for one of [constant DOORS]' acts, in its words. With
## [param address] (typed where the act was asked: Share's "Email me when
## someone opens it"), the door sends that address its code at once and
## opens on the code ([member asked_email], SignInGate.ask), as its own
## Email me a code would: the address is never typed twice.
func ask_for(act: String, address: String = "") -> bool:
	var words: Array = DOORS.get(act, DOORS["account"])
	asked_email = address.strip_edges().to_lower()
	asked_act = act
	var yes: bool = await ask(tr(str(words[0])), tr(str(words[1])))
	asked_email = ""
	asked_act = ""
	return yes


## [method ask] for [param act] (one of [constant DOORS]' names) in words of
## its own, with [param picture] over them: what the account is for, shown
## before it is asked (villagedoor: the village's street with the person's
## house on its next free plot, "Plot no. 3 is free: sign in to put your
## house there"; docs/APP_UX16.md F3, the door asked and showed nothing).
func ask_showing(act: String, picture: Texture2D, purpose: String, gives: String) -> bool:
	asked_picture = picture
	asked_act = act
	var yes: bool = await ask(purpose, gives)
	asked_picture = null
	asked_act = ""
	return yes


## The address the act asking now was given ([method ask_for]), "" for none:
## the door sends it a code as it comes up.
var asked_email: String = ""
## What the door shows over its title for the act asking now ([method
## ask_showing]), null for nothing (SignInGate).
var asked_picture: Texture2D = null
## Which of [constant DOORS]' acts the door is up for now, "" for none or an
## act of no name: a sign-in that takes the page away ([method leaving]) keeps
## it, so the act goes on once the page is back, signed in.
var asked_act: String = ""


## The key a page keeps, for its tab alone, the act a sign-in that left the
## page was asked for ([method leaving], [method taken_back]).
const AFTER_KEY := "brickworks.after_sign_in"
## How long an act kept so is still the person's: a sign-in with orangecheck
## or the site takes a minute or two; one come back to the next day is not
## the same press.
const AFTER_MS := 30 * 60 * 1000


## The page is about to go to a sign-in elsewhere (orangecheck and Google and
## GitHub on the web: SignInForm), which brings it back here signed in: the
## act the door is up for kept in the tab's own storage, as Account.came
## keeps how the visit came, so the studio can take it up again once it is
## back ([method taken_back]). Nothing for a door up for no named act.
func leaving() -> void:
	if not OS.has_feature("web") or asked_act.is_empty():
		return
	JavaScriptBridge.eval("try { sessionStorage.setItem(%s, %s); } catch (e) {}" % [JSON.stringify(AFTER_KEY),
		JSON.stringify(JSON.stringify({"act": asked_act, "at": int(Time.get_unix_time_from_system() * 1000.0)}))], true)


## The act a sign-in that left the page was asked for ([method leaving]),
## taken (never twice): "" for none, or one kept longer ago than AFTER_MS.
static func taken_back() -> String:
	if not OS.has_feature("web"):
		return ""
	var kept: Variant = JavaScriptBridge.eval(("(() => { try { const k = %s; const v = sessionStorage.getItem(k);"
		+ " sessionStorage.removeItem(k); return v || ''; } catch (e) { return ''; } })()") % JSON.stringify(AFTER_KEY), true)
	var json := JSON.new()
	if typeof(kept) != TYPE_STRING or json.parse(str(kept)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return ""
	var said: Dictionary = json.data
	var age: float = Time.get_unix_time_from_system() * 1000.0 - float(said.get("at", 0))
	return str(said.get("act", "")) if age >= 0.0 and age <= AFTER_MS else ""


## What the door is up for now ([method ask]), "" while it is not: the page
## is told, for the browser checks (Main: brickworksAccount.asked).
var asked_for: String = ""
## An act asked for the account (see [method ask]): the screen to put up.
signal ask_wanted(purpose: String, gives: String)
signal _answered(yes: bool)


## Work out who is here: wait for the deployment's answer, then renew any
## session kept on this device. Run at start-up and by "Try again". A
## session kept here, with whose it is, lets them in at once and is renewed
## behind the model ([member renewing]).
func boot() -> void:
	renewing = not _refresh.is_empty() and not email.is_empty()
	# A sign-in taken up while an act waits on the account ([method
	# _look_elsewhere]: made in another tab): who it is is asked before the
	# act hears it is in, as after a code ([method _signed_in_with]). A start
	# waits for nothing.
	var held: bool = renewing and not asked_for.is_empty()
	asking_who = held
	state = State.SIGNED_IN if renewing else State.CHECKING
	changed.emit()
	if deployment != null:
		await deployment.wait()
		if deployment.answered:
			if not deployment.accounts:
				state = State.NOT_NEEDED
				asking_who = false
				_confirm()
				changed.emit()
				return
			_url = deployment.accounts_url
			_key = deployment.accounts_key

	if _refresh.is_empty():
		# Nothing kept. Whether there is somewhere to sign in decides
		# between the form and "cannot reach Brickworks".
		state = State.SIGNED_OUT if not _url.is_empty() \
			and (deployment == null or deployment.answered) else State.UNREACHABLE
		changed.emit()
		return

	var outcome: String = await _renew()
	match outcome:
		"ok":
			state = State.SIGNED_IN
			offline = false
		"refused":
			_forget("Your sign-in has ended. Sign in again to carry on.")
			state = State.SIGNED_OUT
		_:
			# Kept on this device and not refused: trusted until Supabase
			# can be asked. This is what lets the desktop work offline.
			state = State.SIGNED_IN if not email.is_empty() else State.UNREACHABLE
			offline = state == State.SIGNED_IN
	_confirm()
	var who: bool = state == State.SIGNED_IN and not offline
	if not who:
		asking_who = false
	changed.emit()
	if who:
		_ask_who(held)


## The start-up renewal answered: whoever waits on it goes on.
func _confirm() -> void:
	if renewing:
		renewing = false
		_confirmed.emit()


## Words for where something that needs the account waits on the
## start-up renewal: [param what] goes on once it is done.
static func waiting_words(what: String) -> String:
	return "Signing you in… %s once that is done." % what


## Ask for a code by email. Empty when the request was accepted, or
## something to show.
##
## "Accepted" is not "an email was sent" and cannot be: the server answers
## the same way whether or not the address has an account, because a
## sign-in form that tells them apart is a way of asking whether somebody
## is a member. It does say when the email could not be sent.
func request_code(with_email: String) -> String:
	var asked := {"email": with_email.strip_edges().to_lower()}
	var how: Variant = came()
	if how is Dictionary:
		asked["came"] = how
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/otp",
		PackedStringArray(["content-type: application/json"]),
		HTTPClient.METHOD_POST,
		JSON.stringify(asked))
	var body: Variant = reply.get("body")
	var code: int = int(reply.get("code", 0))
	if code == 200:
		var digits: int = int((body as Dictionary).get("digits", 8)) if typeof(body) == TYPE_DICTIONARY else 8
		code_digits = digits if digits >= 4 and digits <= 12 else 8
		return ""
	# Locked for asking too often (four codes an address in fifteen
	# minutes): when it may ask again, by this computer's clock.
	var until: String = local_clock(str((body as Dictionary).get("retry_at", ""))) \
		if code == 429 and typeof(body) == TYPE_DICTIONARY else ""
	if not until.is_empty():
		return "Too many codes asked for. Try again after %s." % until
	if typeof(body) == TYPE_DICTIONARY and (body as Dictionary).has("error"):
		return str((body as Dictionary)["error"])
	if code == 0:
		return "Could not reach Brickworks to send a code. Check your connection."
	return "Could not send a code just now (%d). Try again in a minute." % code


## How this visit came (the site that sent it, a link's utm_ tags), for the
## owner's mail of a new sign-up (api/_notify.js); null off the web, or when
## nothing is known. The server checks each field (cameOf).
##
## The site's pages keep the visit's first touch for the tab (web/theme.js,
## sessionStorage "brickworks.came"). The studio's own page loads no
## theme.js (src/boot/shell.html), so it reads that keep; a visit that began
## here works it out by the same rule from this page's address and
## referrer, and keeps it, so the site's sign-in it goes on to (orangecheck,
## sign_in_form.gd) knows it too. onfix's preview found the studio sending
## none.
const _CAME_JS := """(() => {
	try { const kept = sessionStorage.getItem("brickworks.came"); if (kept) return kept; } catch (e) {}
	const came = {};
	try {
		const params = new URLSearchParams(location.search);
		for (const name of ["source", "medium", "campaign"]) {
			const value = String(params.get("utm_" + name) || "").trim();
			if (/^[A-Za-z0-9 ._+-]{1,60}$/.test(value)) came[name] = value;
		}
		const from = document.referrer ? new URL(document.referrer).hostname.toLowerCase() : "";
		if (from && from !== location.hostname && from !== "brickworks.diy" && !from.endsWith(".brickworks.diy")) {
			came.referrer = from.slice(0, 100);
		}
	} catch (e) {}
	if (!Object.keys(came).length) return "null";
	try { sessionStorage.setItem("brickworks.came", JSON.stringify(came)); } catch (e) {}
	return JSON.stringify(came);
})()"""


static func came() -> Variant:
	if not OS.has_feature("web"):
		return null
	var said: Variant = JavaScriptBridge.eval(_CAME_JS, true)
	if typeof(said) != TYPE_STRING:
		return null
	var json := JSON.new()
	if json.parse(str(said)) != OK or typeof(json.data) != TYPE_DICTIONARY or (json.data as Dictionary).is_empty():
		return null
	return json.data


## [param iso] (a UTC time, api/otp.js retry_at) as this computer's clock
## says it, "14:32"; empty when it is not a time.
static func local_clock(iso: String) -> String:
	if not iso.begins_with("20") or iso.length() < 19:
		return ""
	var utc: int = Time.get_unix_time_from_datetime_string(iso.left(19))
	if utc <= 0:
		return ""
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_time_string_from_unix_time(utc + bias * 60).left(5)


## Redeem a code. Empty on success.
##
## Sent straight to Supabase rather than through our own server, so the
## session and the token it mints are between the person and Supabase.
func verify_code(with_email: String, code: String) -> String:
	if _url.is_empty() or _key.is_empty():
		return "Could not reach Brickworks to sign in. Try again in a moment."
	var tidy: String = code.strip_edges().replace(" ", "").replace("-", "")
	if tidy.is_empty():
		return "Enter the code from the email."

	var reply: Dictionary = await _fetch(_url + "/auth/v1/verify",
		PackedStringArray(["content-type: application/json", "apikey: " + _key]),
		HTTPClient.METHOD_POST,
		# type is "email", not "magiclink" and not "signup" — even when the
		# code was minted as a magiclink. The other two are accepted as
		# well-formed and answer "Token has expired or is invalid", which
		# reads as a wrong code rather than as a wrong request.
		JSON.stringify({
			"type": "email",
			"email": with_email.strip_edges().to_lower(),
			"token": tidy,
		}))
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 0 or typeof(body) != TYPE_DICTIONARY:
		return "Could not reach Brickworks to sign in. Check your connection."
	if int(reply.get("code", 0)) >= 400 or not (body as Dictionary).has("access_token"):
		return _readable(body as Dictionary)

	_signed_in_with(body as Dictionary)
	return ""


## What a sign-in to wait for in the browser answered when another started,
## or one by email finished: nothing to show.
const SUPERSEDED := "superseded"

## What [method verify_code] says of a code Supabase refused as wrong or
## expired, as against a limit or no connection: the form clears its boxes
## for this one alone, and keeps the digits for the others.
const WRONG_CODE := "That code is wrong or has expired. Check it, or ask for a new one."

## Google and GitHub by their names, as the sign-in's buttons say them.
const WAY_NAMES := {"google": "Google", "github": "GitHub"}


## Sign in with orangecheck, on the desktop: orangecheck opens in the
## person's browser ([OrangecheckSignIn]), and the code it sends back here
## goes to the deployment with the verifier only this run knows
## (api/orangecheck.js ?op=native), which answers with a session as
## Supabase's verify does. Empty on success, [constant SUPERSEDED] when a
## newer sign-in took over, or something to show.
func sign_in_with_orangecheck() -> String:
	var offer: Dictionary = deployment.orangecheck_native if deployment != null else {}
	if offer.is_empty():
		return "Signing in with orangecheck is not offered here. Sign in with your email instead."
	_stop_orangecheck()
	var listener := OrangecheckSignIn.new()
	listener.project_key = str(offer["project"])
	listener.auth_host = str(offer["auth"])
	listener.audience = str(offer["audience"])
	listener.open_browser = opens_browser
	add_child(listener)
	_orangecheck = listener
	orangecheck_link = listener.start()
	if orangecheck_link.is_empty():
		_stop_orangecheck()
		return "Brickworks could not wait for orangecheck on this computer. Sign in with your email instead."
	var answer: Dictionary = await listener.answered
	if _orangecheck == listener:
		_orangecheck = null
		orangecheck_link = ""
	listener.queue_free()
	match str(answer.get("reason", "")):
		"":
			pass
		"cancelled":
			return SUPERSEDED
		"timeout":
			return "orangecheck did not answer in time. Sign in with orangecheck again."
		_:
			return "Signing in with orangecheck was cancelled."

	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/orangecheck?op=native",
		PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST,
		JSON.stringify({"code": answer["code"], "code_verifier": answer["code_verifier"],
			"redirect_uri": answer["redirect_uri"]}))
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 0:
		return "Could not reach Brickworks to sign in. Check your connection."
	if int(reply.get("code", 0)) != 200 or typeof(body) != TYPE_DICTIONARY \
			or not (body as Dictionary).has("access_token"):
		if typeof(body) == TYPE_DICTIONARY and (body as Dictionary).has("error"):
			return str((body as Dictionary)["error"])
		return "Could not sign in with orangecheck just now (%d). Try again in a minute." % int(reply.get("code", 0))
	_signed_in_with(body as Dictionary)
	return ""


## Sign in with Google or GitHub ([param name] "google" or "github"), on the
## desktop: the deployment's own sign-in with it opens in the person's
## browser ([OrangecheckSignIn] with its way), which comes back here with a
## code sealed for this run's verifier; the deployment opens it for that
## verifier alone (api/_ways.js ?op=way_app) and answers with the session.
## Their orangecheck account is made on the server, as for any sign-in.
## Empty on success, [constant SUPERSEDED] when a newer sign-in took over,
## or something to show.
func sign_in_with_way(name: String) -> String:
	var said: String = WAY_NAMES.get(name, "")
	if said.is_empty() or deployment == null or not bool(deployment.ways_offered.get(name, false)):
		return "Signing in with %s is not offered here. Sign in with your email instead." % (said if not said.is_empty() else name)
	_stop_orangecheck()
	var listener := OrangecheckSignIn.new()
	listener.way = name
	listener.way_base = Deployment.api_base()
	listener.open_browser = opens_browser
	add_child(listener)
	_orangecheck = listener
	orangecheck_link = listener.start()
	if orangecheck_link.is_empty():
		_stop_orangecheck()
		return "Brickworks could not wait for %s on this computer. Sign in with your email instead." % said
	var answer: Dictionary = await listener.answered
	if _orangecheck == listener:
		_orangecheck = null
		orangecheck_link = ""
	listener.queue_free()
	match str(answer.get("reason", "")):
		"":
			pass
		"cancelled":
			return SUPERSEDED
		"timeout":
			return "%s did not answer in time. Sign in with %s again." % [said, said]
		"denied", "access_denied":
			return "Signing in with %s was cancelled there." % said
		"unverified":
			return "%s gave no verified email address of yours. Sign in with a code we email you instead." % said
		"vouch":
			return "Google vouches only for Gmail and Google Workspace addresses. Sign in with a code we email you instead."
		"confirm":
			return ("This address has a Brickworks account already. Sign in with a code we email you. To sign in "
				+ "with %s here from then on, sign in with it once on the Brickworks website.") % said
		"unlinked":
			return ("%s is unlinked from your account. Sign in with a code we email you, "
				+ "then link it again in Settings.") % said
		"off":
			return "Signing in with %s is not offered here just now. Sign in with a code we email you." % said
		"busy":
			return "A lot of people are signing in just now. Try again in a minute."
		"code_only":
			return "This account signs in only with a code we email you."
		"often":
			return ("Too many sign-ins with %s just now. Try again in a few minutes, "
				+ "or sign in with a code we email you.") % said
		_:
			return "%s did not sign you in just now. Try again in a minute, or sign in with a code we email you." % said

	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/otp?op=way_app",
		PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST,
		JSON.stringify({"code": answer["code"], "code_verifier": answer["code_verifier"]}))
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 0:
		return "Could not reach Brickworks to sign in. Check your connection."
	if int(reply.get("code", 0)) != 200 or typeof(body) != TYPE_DICTIONARY \
			or not (body as Dictionary).has("access_token"):
		if typeof(body) == TYPE_DICTIONARY and (body as Dictionary).has("error"):
			return str((body as Dictionary)["error"])
		return "Could not sign in with %s just now (%d). Try again in a minute." % [said, int(reply.get("code", 0))]
	_signed_in_with(body as Dictionary)
	return ""


## The person gave up waiting for orangecheck in their browser (the sign-in
## screen's Cancel): the wait ends as a newer sign-in would end it, and
## [method sign_in_with_orangecheck] answers [constant SUPERSEDED].
func cancel_orangecheck() -> void:
	_stop_orangecheck()


## The orangecheck sign-in waiting on the browser, given up.
func _stop_orangecheck() -> void:
	if _orangecheck != null:
		var waiting: OrangecheckSignIn = _orangecheck
		_orangecheck = null
		orangecheck_link = ""
		waiting.cancel()


## A session just handed out (Supabase's verify, or the deployment's
## orangecheck exchange), taken: kept, and the person signed in.
func _signed_in_with(body: Dictionary) -> void:
	_stop_orangecheck()
	_keep(body)
	ended = ""
	refused_now = false
	offline = false
	# Who this is asked before anybody hears they are in: told SIGNED_IN with
	# nothing yet owed, the sign-in screen let the act that asked go on, and
	# the age question the answer then owed came up after it, under its panel
	# (uxaudit7 #1).
	asking_who = not _access.is_empty()
	state = State.SIGNED_IN
	changed.emit()
	tell_page(SIGNED_IN_EVENT)
	_ask_who(true)


## What the page is told of a sign-in made here, as the site's pages tell
## theirs (web/account.js), so the visit counts it (web/tally.js:
## account.signed_in); and of a new account's sign-up finished, its age
## question answered 13 or over (account.signed_up), which the site's
## pages tell too. The studio's own sign-in went uncounted: 37 accounts made
## in 28 days, most at the studio's door, and 5 visits counted as signing
## in (funnel, 2026-12-10).
const SIGNED_IN_EVENT := "brickworks:signed-in"
const SIGNED_UP_EVENT := "brickworks:signed-up"


## [param event] dispatched on the page's window, in a browser.
static func tell_page(event: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("dispatchEvent(new Event(%s))" % JSON.stringify(event), true)


## [param act] told to the page's counter by name (web/tally.js STUDIO_ACTS),
## kept in window.brickworksActs until the counter has loaded: an event
## dispatched before then was heard by nobody, and a link's copy, made in the
## studio's first seconds, went uncounted (loop2).
static func tell_act(act: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(window.brickworksActs = window.brickworksActs || []).push(%s)" % JSON.stringify(act), true)


## Sign out of this device. This session is revoked with Supabase (other
## devices stay signed in), then forgotten here whatever Supabase said:
## a sign-out that leaves the token behind because the network was down
## is not a sign-out.
func sign_out() -> void:
	# A session still being renewed is revoked once it is: signed out
	# before then, the renewal wrote it back.
	if renewing:
		await _confirmed
	if not _access.is_empty() and not _url.is_empty():
		await _fetch(_url + "/auth/v1/logout?scope=local", PackedStringArray([
			"content-type: application/json",
			"apikey: " + _key,
			"authorization: Bearer " + _access,
		]), HTTPClient.METHOD_POST, "{}")
	_forget("")
	state = State.SIGNED_OUT if not _url.is_empty() else State.UNREACHABLE
	changed.emit()


## The access token, renewed if it is close to running out, for a request
## that has to say who is making it (the connector's switching on). Empty
## means nobody is signed in, or the session could not be renewed: the
## caller should not send the request as anyone.
func access_token() -> String:
	# Let in from what this device kept: the renewal's answer first, which
	# may be that the session has ended.
	if renewing:
		await _confirmed
	if state != State.SIGNED_IN:
		return ""
	if _access.is_empty() or _expires_at - Time.get_unix_time_from_system() < REFRESH_MARGIN:
		var outcome: String = await _renew()
		if outcome == "refused":
			_forget("Your sign-in has ended. Sign in again to carry on.")
			state = State.SIGNED_OUT
			changed.emit()
			return ""
		if outcome == "ok" and offline:
			offline = false
			changed.emit()
	return _access


## Renew the session with Supabase: "ok", "refused" (Supabase says the
## session is over) or "unreachable" (nothing was settled either way).
##
## Another tab or window on this device may have renewed it since this one
## read it: renewing replaces the refresh token, and the old one stops
## working. So the kept one is read again first, and a session another tab
## has signed out of is over here too.
func _renew() -> String:
	if _renewing:
		await _renewed
		return _last_renewal
	var kept: Dictionary = _read() if keeps else {"refresh_token": _refresh}
	var kept_token: String = str(kept.get("refresh_token", ""))
	if kept_token.is_empty() and not _refresh.is_empty() and state == State.SIGNED_IN:
		return "refused"
	if not kept_token.is_empty():
		_refresh = kept_token
	if _refresh.is_empty():
		return "refused"
	if _url.is_empty():
		return "unreachable"
	_renewing = true
	var reply: Dictionary = await _fetch(_url + "/auth/v1/token?grant_type=refresh_token",
		PackedStringArray(["content-type: application/json", "apikey: " + _key]),
		HTTPClient.METHOD_POST, JSON.stringify({"refresh_token": _refresh}))
	_renewing = false
	var code: int = int(reply.get("code", 0))
	var body: Variant = reply.get("body")
	var outcome: String = "unreachable"
	if code == 200 and typeof(body) == TYPE_DICTIONARY \
			and (body as Dictionary).has("access_token"):
		_keep(body as Dictionary)
		outcome = "ok"
	elif code >= 400 and code < 500 and code != 429:
		outcome = "refused"
	_last_renewal = outcome
	_renewed.emit()
	return outcome


## Who this is, asked of the deployment, which checks the token the way
## the relay does: whether it is the owner's account (the account panel's
## admin link) and whether to ask the age question. A failure leaves both
## as they were and lets them in: an offline start, or a deployment from
## before the question, asks nothing.
func _ask_who(hold: bool = false) -> void:
	if _access.is_empty():
		return
	asking_who = hold
	if hold:
		changed.emit()
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/account",
		PackedStringArray(["authorization: Bearer " + _access]),
		HTTPClient.METHOD_GET, "")
	asking_who = false
	# Signed out while it was asked (a sign-out just after a start's
	# renewal): the answer is about nobody here now.
	if state != State.SIGNED_IN or _refresh.is_empty():
		changed.emit()
		return
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 200 and typeof(body) == TYPE_DICTIONARY \
			and bool((body as Dictionary).get("signed_in", false)):
		var said: Dictionary = body
		master = bool(said.get("master", false))
		_take_age(said.get("age"))
		# Told here before: a new account is not asked, but goes as an
		# answer under 13 does.
		if age_ask and refused:
			await _refuse_again()
			if state != State.SIGNED_IN:
				return
		var beta: Variant = said.get("beta")
		tester = beta is Dictionary and bool((beta as Dictionary).get("tester", false))
		beta_open = beta is Dictionary and bool((beta as Dictionary).get("open", false))
		beta_welcome = beta_open and bool((beta as Dictionary).get("welcome", false))
		early.clear()
		if beta is Dictionary and (beta as Dictionary).get("early") is Array:
			for key: Variant in (beta as Dictionary)["early"]:
				early.append(str(key))
	changed.emit()


## Join the beta's testers, at once (POST /api/plans?op=beta_join):
## [param via] is where the press was ("app" for the welcome, "app_settings"
## for Account), as the owner's list counts it. Empty when the account is a
## tester now, or something to show. The early features follow from the
## deployment's next word on who this is.
func join_beta(via: String) -> String:
	return await _beta("beta_join", {"via": via})


## Not a tester: a tester leaves, anybody else said Not now to the welcome
## (POST /api/plans?op=beta_leave). Either way the welcome is not asked
## again. Empty when it was taken, or something to show.
func leave_beta() -> String:
	return await _beta("beta_leave", {})


func _beta(op: String, body: Dictionary) -> String:
	var token: String = await access_token()
	if token.is_empty():
		return "Sign in again to carry on."
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/plans?op=" + op,
		PackedStringArray(["content-type: application/json", "authorization: Bearer " + token]),
		HTTPClient.METHOD_POST, JSON.stringify(body))
	var said: Variant = reply.get("body")
	var code: int = int(reply.get("code", 0))
	if code == 200 and said is Dictionary:
		tester = bool((said as Dictionary).get("tester", false))
		beta_welcome = false
		changed.emit()
		# The early features a tester may use, as the deployment says them.
		_ask_who()
		return ""
	if said is Dictionary and (said as Dictionary).has("error"):
		return str((said as Dictionary)["error"])
	if code == 0:
		return "Could not reach Brickworks. Check your connection and try again."
	return "Brickworks could not take that just now (%d). Try again in a minute." % code


## Whether the early feature [param key] is on for this account: a beta
## tester's, as the deployment said (api/_early.js EARLY). A gate is one
## line where the feature is drawn.
func early_on(key: String) -> bool:
	return signed_in() and key in early


## The age as the deployment said it: {ask, over_13}, or nothing.
func _take_age(age: Variant) -> void:
	if not age is Dictionary:
		return
	age_ask = bool((age as Dictionary).get("ask", false))
	var said: Variant = (age as Dictionary).get("over_13")
	over_13 = bool(said) if said is bool else null


## Answer the age question: the month (1 to 12) and the year of birth, sent
## once to the deployment, which keeps only that it is 13 or over
## (api/account.js) and never the date; under 13 it deletes the account,
## and this device is signed out and keeps that it was told ([member
## refused]). Empty when it took the answer, or something to show.
func answer_age(month: int, year: int) -> String:
	var token: String = await access_token()
	if token.is_empty():
		return "Sign in again to carry on."
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/account?op=age",
		PackedStringArray(["content-type: application/json", "authorization: Bearer " + token]),
		HTTPClient.METHOD_POST, JSON.stringify({"month": month, "year": year}))
	var body: Variant = reply.get("body")
	var code: int = int(reply.get("code", 0))
	if code == 200 and body is Dictionary:
		_take_age((body as Dictionary).get("age"))
		if over_13 is bool and over_13:
			tell_page(SIGNED_UP_EVENT)
			signed_up.emit()
		if not age_ask:
			_say_age_answered()
		changed.emit()
		return ""
	if code == 403 and body is Dictionary and (body as Dictionary).get("deleted") == true:
		_refused_now()
		return ""
	if body is Dictionary and (body as Dictionary).has("error"):
		return str((body as Dictionary)["error"])
	if code == 0:
		return "Could not reach Brickworks. Check your connection and try again."
	return "Brickworks could not take that just now (%d). Try again in a minute." % code


## Brickworks' news by email, on or off (POST /api/people?op=news), as
## Settings › Email's News from Brickworks keeps it: what the box beside the
## age question asks at sign-up (weekly, 2026-12-09), only once the answer
## let them in. Empty when it was taken, or something to show.
func choose_news(on: bool) -> String:
	var token: String = await access_token()
	if token.is_empty():
		return "Sign in again to carry on."
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/people?op=news",
		PackedStringArray(["content-type: application/json", "authorization: Bearer " + token]),
		HTTPClient.METHOD_POST, JSON.stringify({"news": on}))
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 200:
		return ""
	if body is Dictionary and (body as Dictionary).has("error"):
		return str((body as Dictionary)["error"])
	return "Brickworks could not take that just now (%d). Try again in Settings." % int(reply.get("code", 0))


## A new account signed in on a device told before: deleted on the
## deployment without the question, and signed out here, as after an answer
## under 13. Anything else (the deployment out of reach) leaves it asked.
func _refuse_again() -> void:
	var reply: Dictionary = await _fetch(Deployment.api_base() + "/api/account?op=age",
		PackedStringArray(["content-type: application/json", "authorization: Bearer " + _access]),
		HTTPClient.METHOD_POST, JSON.stringify({"again": true}))
	var body: Variant = reply.get("body")
	if int(reply.get("code", 0)) == 200 and body is Dictionary:
		_take_age((body as Dictionary).get("age"))
	elif int(reply.get("code", 0)) == 403 and body is Dictionary and (body as Dictionary).get("deleted") == true:
		_refused_now()
		return
	changed.emit()


## The account is gone on the deployment, for an answer under 13: this
## device keeps that it was told, and forgets the sign-in, which is over.
func _refused_now() -> void:
	refused = true
	refused_now = true
	if keeps:
		_write_refused()
	_forget("")
	state = State.SIGNED_OUT if not _url.is_empty() else State.UNREACHABLE
	changed.emit()


static func _read_refused() -> bool:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval(
			"(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()"
			% JSON.stringify(refused_key), true)) == "1"
	return FileAccess.file_exists(refused_where)


static func _write_refused() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,'1')}catch(e){}})()"
			% JSON.stringify(refused_key), true)
		return
	var file: FileAccess = FileAccess.open(refused_where, FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()


func _keep(body: Dictionary) -> void:
	_access = str(body.get("access_token", ""))
	_refresh = str(body.get("refresh_token", _refresh))
	_expires_at = Time.get_unix_time_from_system() + float(body.get("expires_in", 3600))
	var user: Variant = body.get("user")
	if user is Dictionary:
		email = str((user as Dictionary).get("email", email))
		user_id = str((user as Dictionary).get("id", user_id))
	# The refresh token, whose it is and where to redeem it — enough to
	# renew on the next start and to say who is signed in offline. Not the
	# access token, which is stale within the hour.
	if keeps:
		var kept: Dictionary = {"refresh_token": _refresh, "email": email, "user_id": user_id,
			"url": _url, "key": _key}
		# Another window's answer to the age question, kept for the windows
		# still asking it ([method _age_answered_elsewhere]).
		var answered: String = str(_read().get(AGE_ANSWERED, ""))
		if not answered.is_empty() and answered == user_id:
			kept[AGE_ANSWERED] = answered
		_write(kept)


## The kept session's word that the age question was answered for this
## user, by one window or tab, so every other one asking it asks the
## deployment again and closes it ([method _look_elsewhere]): desktopwalk's
## second window had asked /api/account in the same second as the first's
## sign-in, before its answer, and put the same question up again (12-15).
const AGE_ANSWERED := "age_answered"


## The age question answered here: said in the kept session for the others.
func _say_age_answered() -> void:
	if not keeps or user_id.is_empty():
		return
	var kept: Dictionary = _read()
	if str(kept.get("user_id", "")) != user_id:
		return
	kept[AGE_ANSWERED] = user_id
	_write(kept)


## Whether another window answered the age question this one is asking:
## asked once for each answer, the deployment's word deciding.
func _age_answered_elsewhere() -> bool:
	if state != State.SIGNED_IN or not age_ask or refused or asking_who or user_id.is_empty() \
			or _age_rechecked == user_id:
		return false
	if str(_read().get(AGE_ANSWERED, "")) != user_id:
		return false
	_age_rechecked = user_id
	return true


## The user whose answer elsewhere this window has asked the deployment
## about already ([method _age_answered_elsewhere]).
var _age_rechecked: String = ""


func _load() -> void:
	var kept: Dictionary = _read()
	_refresh = str(kept.get("refresh_token", ""))
	email = str(kept.get("email", ""))
	user_id = str(kept.get("user_id", ""))
	# Where to redeem it, for a start with the deployment out of reach.
	# The deployment's own answer replaces these when it comes.
	_url = str(kept.get("url", ""))
	_key = str(kept.get("key", ""))


func _forget(why: String) -> void:
	_access = ""
	_refresh = ""
	_expires_at = 0.0
	email = ""
	user_id = ""
	master = false
	tester = false
	beta_open = false
	early.clear()
	beta_open = false
	beta_welcome = false
	offline = false
	age_ask = false
	over_13 = null
	asking_who = false
	_age_rechecked = ""
	ended = why
	if keeps:
		_clear()


## The kept session, from the browser's storage or the data directory.
static func _read() -> Dictionary:
	var text: String = ""
	if OS.has_feature("web"):
		var got: Variant = JavaScriptBridge.eval(
			"(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()"
			% JSON.stringify(web_key), true)
		text = str(got) if got != null else ""
	elif FileAccess.file_exists(where):
		text = FileAccess.get_file_as_string(where)
	if text.is_empty():
		return {}
	var json := JSON.new()
	return json.data if json.parse(text) == OK and json.data is Dictionary else {}


static func _write(kept: Dictionary) -> void:
	var text: String = JSON.stringify(kept)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			"(function(){try{localStorage.setItem(%s,%s)}catch(e){}})()"
			% [JSON.stringify(web_key), JSON.stringify(text)], true)
		return
	var file: FileAccess = FileAccess.open(where, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


static func _clear() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			"(function(){try{localStorage.removeItem(%s)}catch(e){}})()"
			% JSON.stringify(web_key), true)
		return
	if FileAccess.file_exists(where):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(where))


## Supabase reports failures under several keys depending on which part of
## it refused, and the raw ones read like stack traces ("otp_expired").
## The ones people actually meet, as sentences.
static func _readable(body: Dictionary) -> String:
	var raw: String = str(body.get("msg",
		body.get("error_description", body.get("message", body.get("error", "")))))
	match str(body.get("error_code", "")):
		"otp_expired", "invalid_credentials", "otp_disabled":
			return WRONG_CODE
		"over_email_send_rate_limit", "over_request_rate_limit":
			return "Too many attempts just now. Wait a minute and try again."
		"validation_failed", "email_address_invalid":
			return "That does not look like an email address."
	if raw.is_empty():
		return "Could not sign in. Try again."
	return raw.substr(0, 1).to_upper() + raw.substr(1)


## One request, one throwaway node. An HTTPRequest takes one call at a
## time, and a shared one would let a renewal land in the middle of a
## sign-in and one of them get the other's answer.
func _fetch(url: String, headers: PackedStringArray, method: int, body: String) -> Dictionary:
	var result: Array = await PageFetch.ask(self, url, headers, method, body, 15.0)
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "body": null}
	# Parsed through an instance rather than JSON.parse_string, which
	# pushes an engine error when the body is not JSON. It often is not:
	# a sign-out replies 204 with nothing in it.
	var json := JSON.new()
	var text: String = (result[3] as PackedByteArray).get_string_from_utf8()
	return {"code": int(result[1]), "body": json.data if json.parse(text) == OK else null}
